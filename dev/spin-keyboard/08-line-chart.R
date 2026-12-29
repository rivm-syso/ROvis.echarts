# SPIN keyboard navigation: Line chart
# SPIN's first onRender block for this chart, copied unchanged. See dev/spin-keyboard.R.

# library(echarts4r)
# df <- data.frame(date = as.Date("2024-01-01") + 0:2, value = c(3, 5, 4))
# fig <- df |> e_charts(date, renderer = "svg") |> e_line(value, symbol = "none") |> e_tooltip(trigger = "axis")
# ro_e_keyboard_nav_linechart(fig)
ro_e_keyboard_nav_linechart <- function(fig){
  # Add keyboard accessibility for the points in the plot. Lines use symbol = "none",
  # so there are no rendered point elements to focus; positions are computed with
  # convertToPixel and given an invisible focusable overlay circle instead.
  fig2 <- onRender(fig, "
  function(el) {
    var myChart = echarts.getInstanceByDom(el);
    var points = [];

    function getValue(dataPoint) {
      if (dataPoint && typeof dataPoint === 'object' && dataPoint.value !== undefined) {
        dataPoint = dataPoint.value;
      }
      return Array.isArray(dataPoint) ? dataPoint[dataPoint.length - 1] : dataPoint;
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

    // A single reusable ring shown at the focused point (colored to match its line).
    function showFocusHighlight(cx, cy, color) {
      var svg = el.querySelector('svg');
      if (!svg) return;
      var highlight = svg.querySelector('#echarts-point-focus-highlight');
      if (!highlight) {
        highlight = document.createElementNS('http://www.w3.org/2000/svg', 'circle');
        highlight.setAttribute('id', 'echarts-point-focus-highlight');
        highlight.setAttribute('r', 5);
        highlight.setAttribute('stroke-width', 2);
        highlight.setAttribute('fill', '#ffffff');
        highlight.setAttribute('pointer-events', 'none');
        svg.appendChild(highlight);
      }
      highlight.setAttribute('cx', cx);
      highlight.setAttribute('cy', cy);
      highlight.setAttribute('stroke', color || '#000000');
      highlight.style.display = '';
    }

    function hideFocusHighlight() {
      var svg = el.querySelector('svg');
      if (!svg) return;
      var highlight = svg.querySelector('#echarts-point-focus-highlight');
      if (highlight) highlight.style.display = 'none';
    }

    function addPointAccessibility() {
      var svg = el.querySelector('svg');
      if (!svg) return;

      // The app-wide '[tabindex]:focus { outline: 2px dotted #000 !important; }'
      // rule also matches these overlays; override it with higher specificity,
      // enlarged so the square sits around the visible focus ring.
      if (!document.getElementById('echarts-point-focus-style')) {
        var styleEl = document.createElement('style');
        styleEl.id = 'echarts-point-focus-style';
        styleEl.textContent = 'svg circle.echarts-point-focus:focus { outline: 1px dotted #000 !important; ' +
          'outline-offset: 3px !important; }';
        document.head.appendChild(styleEl);
      }

      // Remove overlays from a previous run (e.g. on resize) before rebuilding.
      Array.prototype.forEach.call(svg.querySelectorAll('.echarts-point-focus'), function(o) {
        o.remove();
      });

      // Find the legend icon's top-level node within the root <g>, so points
      // can be placed right before it (title/axis labels are earlier in the
      // same group already, handled elsewhere; DOM order drives both the
      // screen-reader reading order and Tab order, not z-index).
      function getLegendAnchor(root) {
        var legendPath = null;
        root.querySelectorAll('path').forEach(function(p) {
          if (!legendPath && (p.getAttribute('d') || '').indexOf('M0 1.75L25 1.75L25 14.25L0 14.25Z') !== -1) {
            legendPath = p;
          }
        });
        if (!legendPath) return null;
        var node = legendPath;
        while (node.parentNode && node.parentNode !== root) {
          node = node.parentNode;
        }
        return node.parentNode === root ? node : null;
      }

      var option = myChart.getOption();
      var selected = option.legend && option.legend[0] && option.legend[0].selected;
      var xData = (option.xAxis && option.xAxis[0] && option.xAxis[0].data) || [];
      var series = option.series || [];
      points = [];
      var fragment = document.createDocumentFragment();

      series.forEach(function(currentSeries, seriesIndex) {
        if (currentSeries.type !== 'line' ||
            (selected && selected[currentSeries.name] === false)) return;

        var color = (option.color && option.color[seriesIndex % option.color.length]) || '#000000';

        (currentSeries.data || []).forEach(function(value, dataIndex) {
          var pixel = myChart.convertToPixel({ seriesIndex: seriesIndex }, [xData[dataIndex], getValue(value)]);
          if (!pixel) return;

          var overlay = document.createElementNS('http://www.w3.org/2000/svg', 'circle');
          overlay.setAttribute('class', 'echarts-point-focus');
          overlay.setAttribute('cx', pixel[0]);
          overlay.setAttribute('cy', pixel[1]);
          overlay.setAttribute('r', 4);
          overlay.setAttribute('fill', 'transparent');
          overlay.setAttribute('role', 'img');
          overlay.setAttribute('aria-label', currentSeries.name + ': ' + getValue(value) + ', ' + xData[dataIndex]);
          overlay.setAttribute('tabindex', points.length === 0 ? '0' : '-1');
          fragment.appendChild(overlay);

          var point = {
            target: overlay, seriesIndex: seriesIndex, dataIndex: dataIndex,
            cx: pixel[0], cy: pixel[1], color: color
          };
          points.push(point);

          overlay.onfocus = function() {
            myChart.dispatchAction({
              type: 'showTip',
              seriesIndex: point.seriesIndex,
              dataIndex: point.dataIndex
            });
            showFocusHighlight(point.cx, point.cy, point.color);
            scrollTooltipIntoView();
          };
          overlay.onblur = function() {
            myChart.dispatchAction({ type: 'hideTip' });
            hideFocusHighlight();
          };
          overlay.onkeydown = function(event) {
            var currentIndex = points.indexOf(point);
            var nextIndex = currentIndex;
            if (event.key === 'ArrowRight' || event.key === 'ArrowUp') {
              nextIndex = Math.min(currentIndex + 1, points.length - 1);
            } else if (event.key === 'ArrowLeft' || event.key === 'ArrowDown') {
              nextIndex = Math.max(currentIndex - 1, 0);
            } else if (event.key === 'Escape' || event.key === 'Esc') {
              myChart.dispatchAction({ type: 'hideTip' });
              overlay.blur();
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
      });

      var root = svg.querySelector('g');
      var legendAnchor = root ? getLegendAnchor(root) : null;
      if (root && legendAnchor) {
        root.insertBefore(fragment, legendAnchor);
      } else if (root) {
        root.appendChild(fragment);
      } else {
        svg.appendChild(fragment);
      }
    }

    addPointAccessibility();
    // The legend's SVG nodes may not exist yet at initial render in every
    // browser (observed in Edge), so the legend-anchor lookup above can
    // miss on the first pass; re-run once the legend is reliably present.
    setTimeout(addPointAccessibility, 700);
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

# Important note: Trendline was the last, and I tried a different approach:
# Split the function into two. First part the keyboard behaviour (tabindex, focus/blur, arrow keys, tooltip show/hide)
# Second part on building the list of focus points
# I am not sure if this is the way to go
