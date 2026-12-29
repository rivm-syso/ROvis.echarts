# SPIN keyboard navigation: Trendline
# SPIN's first onRender block for this chart, copied unchanged. See dev/spin-keyboard.R.

add_point_keyboard_nav <- function(widget, build_points_js) {
  # Universal part: wires tabindex, focus/blur tooltip handling and arrow-key
  # navigation for a list of points. Identical for every trendline chart;
  # only `build_points_js` (passed in per chart) differs, since that's where
  # the overlay points are built and their aria-labels computed.
  htmlwidgets::onRender(widget, paste0("
    function(el) {
      var myChart = echarts.getInstanceByDom(el);

      // Scroll the chart's horizontal-scroll wrapper so the tooltip stays
      // visible when a focused point's tooltip would otherwise render offscreen.
      function getTooltipEl() {
        var divs = el.querySelectorAll('div');
        for (var i = 0; i < divs.length; i++) {
          var div = divs[i];
          if (div.querySelector('svg')) continue;
          if (window.getComputedStyle(div).position === 'absolute') return div;
        }
        return null;
      }

      function scrollTooltipIntoView() {
        setTimeout(function() {
          var tooltip = getTooltipEl();
          if (!tooltip) return;
          var rect = tooltip.getBoundingClientRect();
          if (rect.width === 0) return;

          var scrollParent = el;
          while (scrollParent && scrollParent !== document.body) {
            var overflowX = window.getComputedStyle(scrollParent).overflowX;
            if (overflowX === 'auto' || overflowX === 'scroll') break;
            scrollParent = scrollParent.parentElement;
          }
          if (!scrollParent || scrollParent === document.body) return;

          if (rect.right > window.innerWidth) {
            scrollParent.scrollLeft += (rect.right - window.innerWidth + rect.width + 20);
          } else if (rect.left < 0) {
            scrollParent.scrollLeft += (rect.left - 20);
          }
        }, 50);
      }

      function setupPointKeyboardNav(points) {
        points.forEach(function(point, idx) {
          var target = point.target;
          target.setAttribute('role', 'img');
          target.setAttribute('aria-label', point.ariaLabel);
          target.setAttribute('tabindex', idx === 0 ? '0' : '-1');

          target.onfocus = function() {
            myChart.dispatchAction({
              type: 'showTip',
              seriesIndex: point.seriesIndex,
              dataIndex: point.dataIndex
            });
            scrollTooltipIntoView();
          };
          target.onblur = function() {
            myChart.dispatchAction({ type: 'hideTip' });
          };
          target.onkeydown = function(event) {
            var currentIndex = points.indexOf(point);
            var nextIndex = currentIndex;
            if (event.key === 'ArrowRight' || event.key === 'ArrowUp') {
              nextIndex = Math.min(currentIndex + 1, points.length - 1);
            } else if (event.key === 'ArrowLeft' || event.key === 'ArrowDown') {
              nextIndex = Math.max(currentIndex - 1, 0);
            } else if (event.key === 'Escape' || event.key === 'Esc') {
              myChart.dispatchAction({ type: 'hideTip' });
              target.blur();
              event.preventDefault();
              return;
            } else {
              return;
            }

            if (nextIndex !== currentIndex) points[nextIndex].target.focus();
            event.preventDefault();
            event.stopPropagation();
          };
        });
      }

      var buildPoints = (", build_points_js, ");

      function run() {
        var points = buildPoints(myChart, el);
        if (!points) return false;
        setupPointKeyboardNav(points);
        return true;
      }

      if (!run()) {
        setTimeout(run, 300);
      }
      window.addEventListener('resize', function() {
        setTimeout(run, 100);
      });
    }
    "))
}

build_points_js <- function(build_points_js){
  # Add keyboard accessibility for the points in the plot. The generic
  # keyboard-nav logic (add_point_keyboard_nav) is shared across trendline
  # charts; only this build-points snippet is specific to this chart
  # (scatter + 7-day moving average line).
  build_points_js <- htmlwidgets::JS("
    function(myChart, el) {
      var svg = el.querySelector('svg');
      if (!svg || !svg.getScreenCTM || !svg.getScreenCTM()) return false;

      // The app-wide '[tabindex]:focus { outline: 2px dotted #000 !important; }'
      // rule also matches these overlays; override it with higher specificity.
      if (!document.getElementById('echarts-point-focus-style')) {
        var styleEl = document.createElement('style');
        styleEl.id = 'echarts-point-focus-style';
        styleEl.textContent = 'svg circle.echarts-point-focus:focus { ' +
          'outline: 0.1px dotted #000 !important; outline-offset: 0.1px !important; }';
        document.head.appendChild(styleEl);
      }

      // Remove overlays from a previous run (e.g. on resize) before rebuilding.
      Array.prototype.forEach.call(svg.querySelectorAll('.echarts-point-focus'), function(o) {
        o.remove();
      });

      function getValue(dataPoint) {
        if (dataPoint && typeof dataPoint === 'object' && dataPoint.value !== undefined) {
          dataPoint = dataPoint.value;
        }
        return Array.isArray(dataPoint) ? dataPoint[dataPoint.length - 1] : dataPoint;
      }

      // Matches the tooltip's week range (start date t/m start date + 7 days).
      function getWeekRangeLabel(dataIndex) {
        var xData = myChart.getOption().xAxis[0].data || [];
        var xValue = xData[dataIndex] || '';
        var d1 = new Date(xValue);
        if (isNaN(d1.getTime())) return xValue;
        var d2 = new Date(d1);
        d2.setDate(d2.getDate() + 7);
        var format = function(d) { return d.getDate() + '-' + (d.getMonth() + 1) + '-' + d.getFullYear(); };
        return format(d1) + ' t/m ' + format(d2);
      }

      var points = [];
      var option = myChart.getOption();
      var series = option.series || [];
      // The real point paths are only read here, once, for their on-screen
      // position. The stable overlay circles below are what users actually
      // tab/navigate through, so later ECharts redraws (triggered by the
      // 'axis' tooltip trigger) never detach the focused element.
      var pointPaths = Array.prototype.filter.call(svg.querySelectorAll('path'), function(path) {
        var pathData = path.getAttribute('d') || '';
        var transform = path.getAttribute('transform') || '';
        return /^M1 0A1 1 0 1 1 1 -0\\.0001$/.test(pathData) &&
          transform.indexOf('matrix(') === 0;
      });
      var pointIndex = 0;
      var movingAverageSeries = series.find(function(s) { return s.type === 'line'; });

      series.forEach(function(currentSeries, seriesIndex) {
        if (currentSeries.type !== 'scatter') return;

        (currentSeries.data || []).forEach(function(value, dataIndex) {
          var realPath = pointPaths[pointIndex++];
          if (!realPath) return;

          var rect = realPath.getBoundingClientRect();
          var svgPoint = svg.createSVGPoint();
          svgPoint.x = rect.left + rect.width / 2;
          svgPoint.y = rect.top + rect.height / 2;
          svgPoint = svgPoint.matrixTransform(svg.getScreenCTM().inverse());

          var overlay = document.createElementNS('http://www.w3.org/2000/svg', 'circle');
          overlay.setAttribute('class', 'echarts-point-focus');
          overlay.setAttribute('cx', svgPoint.x);
          overlay.setAttribute('cy', svgPoint.y);
          overlay.setAttribute('r', 3);
          overlay.setAttribute('fill', 'transparent');
          svg.appendChild(overlay);

          var movingAverageValue = movingAverageSeries ? getValue(movingAverageSeries.data[dataIndex]) : null;
          var ariaLabel = 'Week: ' + getWeekRangeLabel(dataIndex) + ', ' +
            (currentSeries.name || 'Aantal gevallen') + ' ' + getValue(value);
          if (movingAverageValue !== null && movingAverageValue !== undefined) {
            ariaLabel += ', 7-daags gemiddelde: ' + movingAverageValue;
          }

          points.push({
            target: overlay,
            seriesIndex: seriesIndex,
            dataIndex: dataIndex,
            ariaLabel: ariaLabel
          });
        });
      });

      return points;
    }
    ")
  return(build_points_js)
}

# library(echarts4r)
# df <- data.frame(date = as.Date("2024-01-01") + 0:6, value = c(3, 5, 4, 6, 2, 7, 5))
# fig <- df |> e_charts(date, renderer = "svg") |> e_scatter(value) |> e_line(value) |> e_tooltip()
# ro_e_keyboard_nav_trendline(fig)
ro_e_keyboard_nav_trendline <- function(fig){
  fig2 <- add_point_keyboard_nav(fig, build_points_js())
  return(fig2)
}
