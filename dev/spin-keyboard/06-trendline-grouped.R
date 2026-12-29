# SPIN keyboard navigation: Trendline grouped
# SPIN's first onRender block for this chart, copied unchanged. See dev/spin-keyboard.R.

# library(echarts4r)
# df <- data.frame(date = as.Date("2024-01-01") + 0:2, A = c(3, 5, 4), B = c(2, 4, 6))
# fig <- df |> e_charts(date, renderer = "svg") |> e_line(A) |> e_line(B) |> e_tooltip()
# ro_e_keyboard_nav_grtrendline(fig)
ro_e_keyboard_nav_grtrendline <- function(fig){
  # Add keyboard accessibility for the points in the plot
  fig2 <- onRender(fig, "
  function(el) {
    var myChart = echarts.getInstanceByDom(el);
    var pointTargets = [];

    function getValue(dataPoint) {
      if (dataPoint && typeof dataPoint === 'object' && dataPoint.value !== undefined) {
        dataPoint = dataPoint.value;
      }
      return Array.isArray(dataPoint) ? dataPoint[dataPoint.length - 1] : dataPoint;
    }

    function getLabel(dataPoint, dataIndex) {
      var xData = myChart.getOption().xAxis[0].data || [];
      var xValue = xData[dataIndex] || '';
      var date = new Date(xValue);
      var dateLabel = isNaN(date.getTime()) ? xValue :
        date.getDate() + '-' + (date.getMonth() + 1) + '-' + date.getFullYear();
      return dateLabel + ', ' + getValue(dataPoint);
    }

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

    function addPointAccessibility() {
      var svg = el.querySelector('svg');
      if (!svg) return;

      // The app-wide '[tabindex]:focus { outline: 2px dotted #000 !important; }'
      // rule also matches these points; override it with higher specificity.
      if (!document.getElementById('echarts-point-focus-style')) {
        var styleEl = document.createElement('style');
        styleEl.id = 'echarts-point-focus-style';
        styleEl.textContent = 'svg path.echarts-point-focus:focus { ' +
          'outline: 0.1px dotted #000 !important; outline-offset: 0.1px !important; }';
        document.head.appendChild(styleEl);
      }

      pointTargets = [];
      var option = myChart.getOption();
      var selected = option.legend && option.legend[0] && option.legend[0].selected;
      var series = option.series || [];
      var pointPaths = Array.prototype.filter.call(svg.querySelectorAll('path'), function(path) {
        var pathData = path.getAttribute('d') || '';
        var transform = path.getAttribute('transform') || '';
        return /^M1 0A1 1 0 1 1 1 -0\\.0001$/.test(pathData) &&
          transform.indexOf('matrix(') === 0;
      });
      var pointIndex = 0;

      series.forEach(function(currentSeries, seriesIndex) {
        if (currentSeries.type !== 'line' ||
            (selected && selected[currentSeries.name] === false)) return;

        (currentSeries.data || []).forEach(function(value, dataIndex) {
          var target = pointPaths[pointIndex++];
          if (!target) return;

          var point = {
            target: target,
            seriesIndex: seriesIndex,
            dataIndex: dataIndex,
            value: value
          };
          pointTargets.push(point);
          target.setAttribute('role', 'img');
          target.setAttribute('aria-label', currentSeries.name + ': ' + getLabel(value, dataIndex));
          target.setAttribute('tabindex', pointTargets.length === 1 ? '0' : '-1');
          target.classList.add('echarts-point-focus');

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
            var currentIndex = pointTargets.indexOf(point);
            var nextIndex = currentIndex;
            if (event.key === 'ArrowRight' || event.key === 'ArrowUp') {
              nextIndex = Math.min(currentIndex + 1, pointTargets.length - 1);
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

            if (nextIndex !== currentIndex) pointTargets[nextIndex].target.focus();
            event.preventDefault();
            event.stopPropagation();
          };
        });
      });
    }

    addPointAccessibility();
    myChart.on('legendselectchanged', function() {
      setTimeout(addPointAccessibility, 100);
    });
    window.addEventListener('resize', function() {
      setTimeout(addPointAccessibility, 100);
    });
  }
  ")
  return(fig2)
}
