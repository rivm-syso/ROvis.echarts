# SPIN keyboard navigation: Bar graph proportional stacked
# SPIN's first onRender block for this chart, copied unchanged. See dev/spin-keyboard.R.

# library(echarts4r)
# df <- data.frame(x = c("0-9", "10-19", "20-29"), Man = c(40, 55, 48), Vrouw = c(60, 45, 52))
# fig <- df |> e_charts(x, renderer = "svg") |> e_bar(Man, stack = "grp") |> e_bar(Vrouw, stack = "grp") |> e_tooltip()
# ro_e_keyboard_nav_prpstbarchart(fig)
ro_e_keyboard_nav_prpstbarchart <- function(fig){
  fig2 <- onRender(fig, "
  function(el) {
    var myChart = echarts.getInstanceByDom(el);

    // Track keyboard vs mouse mode
    var keyboardMode = false;
    document.addEventListener('keydown', function(e) {
      if (e.key === 'Tab' || e.key === 'Enter' || e.key === ' ') keyboardMode = true;
    }, true);
    document.addEventListener('mouseup', function(e) { keyboardMode = false; }, true);

    // Create a custom keyboard tooltip if not already present
    if (!document.getElementById('custom-echarts-tooltip')) {
      var tooltip = document.createElement('div');
      tooltip.id = 'custom-echarts-tooltip';
      tooltip.style.position = 'fixed';
      tooltip.style.lineHeight = '1.3';
      tooltip.style.pointerEvents = 'none';
      tooltip.style.zIndex = 99999;
      tooltip.style.display = 'none';
      tooltip.style.transition = 'none';
      tooltip.style.padding = '10px';
      // RIVM huisstijl
      tooltip.style.background = '#ffffff';
      tooltip.style.color = '#6d6e73';
      tooltip.style.borderRadius = '4px';
      tooltip.style.fontSize = '14px';
      tooltip.style.fontFamily = 'Microsoft YaHei, Arial, sans-serif';
      tooltip.style.border = '1px solid #b7b9be';
      tooltip.style.boxShadow = '1px 2px 10px rgba(0,0,0,0.2)';
      document.body.appendChild(tooltip);
    }
    var tooltip = document.getElementById('custom-echarts-tooltip');

    // Hide keyboard tooltip when mouse is used
    function hideTooltip() {
      tooltip.style.display = 'none';
    }

    // Scroll the chart's horizontal-scroll wrapper so the tooltip stays
    // visible when a focused bar's tooltip would otherwise render offscreen.
    // Tooltip is position:fixed (appended to body), so after scrolling we
    // also need to reposition it against the bar's new on-screen location.
    function scrollTooltipIntoView(bar) {
      var tooltipRect = tooltip.getBoundingClientRect();
      var scrollParent = el;
      while (scrollParent && scrollParent !== document.body) {
        var overflowX = window.getComputedStyle(scrollParent).overflowX;
        if (overflowX === 'auto' || overflowX === 'scroll') break;
        scrollParent = scrollParent.parentElement;
      }
      if (!scrollParent || scrollParent === document.body) return;

      if (tooltipRect.right > window.innerWidth) {
        scrollParent.scrollLeft += (tooltipRect.right - window.innerWidth + tooltipRect.width + 20);
      } else if (tooltipRect.left < 0) {
        scrollParent.scrollLeft += (tooltipRect.left - 20);
      } else {
        return;
      }

      setTimeout(function() {
        var newRect = bar.getBoundingClientRect();
        tooltip.style.left = (newRect.right + 10) + 'px';
        tooltip.style.top = newRect.top + 'px';
      }, 50);
    }

    // Keep the tooltip anchored to the focused bar while the chart is scrolled
    var currentBar = null;
    function positionTooltip(bar) {
      var rect = bar.getBoundingClientRect();
      var ttWidth = tooltip.offsetWidth;
      var rightPos = rect.right + 10;
      var leftPos = rect.left - 10 - ttWidth;
      var chosen;
      if (rightPos + ttWidth <= window.innerWidth) {
        chosen = rightPos;
      } else if (leftPos >= 0) {
        chosen = leftPos;
      } else {
        // Neither side fully fits (e.g. zoomed in near the left edge) -
        // clamp within the viewport instead of letting it run off either side.
        chosen = Math.max(10, Math.min(rightPos, window.innerWidth - ttWidth - 10));
      }
      tooltip.style.left = chosen + 'px';
      tooltip.style.top = rect.top + 'px';
    }
    // Build tooltip text identical to the mouse-hover tooltip (e_tooltip formatter)
    function buildTooltipContent(info) {
      var perc = (parseFloat(info.value) * 100).toFixed(1).replace('.', ',') + '%';
      return 'Leeftijdsgroep: <b>' + info.xLabel + '</b><br>' +
             'Geslacht: <b>' + info.seriesName + '</b><br>' +
             'Percentage: <b>' + perc + '</b>';
    }
    (function() {
      var scrollParent = el;
      while (scrollParent && scrollParent !== document.body) {
        var overflowX = window.getComputedStyle(scrollParent).overflowX;
        if (overflowX === 'auto' || overflowX === 'scroll') break;
        scrollParent = scrollParent.parentElement;
      }
      if (scrollParent && scrollParent !== document.body) {
        scrollParent.addEventListener('scroll', function() {
          if (currentBar && tooltip.style.display !== 'none') {
            positionTooltip(currentBar);
          }
        });
      }
    })();

    // Function to add accessibility to all bars
    function addBarAccessibility() {
      // Set tabindex=-1 on chart container, SVG, and parent containers to prevent focus
      el.setAttribute('tabindex', '-1');
      var svg = el.querySelector('svg');
      if (svg) svg.setAttribute('tabindex', '-1');

      // Set tabindex=-1 on inner container divs
      var innerDivs = el.querySelectorAll('div');
      innerDivs.forEach(function(div) {
        div.setAttribute('tabindex', '-1');
      });

      // Set tabindex=-1 on parent containers (overflow wrapper)
      if (el.parentElement) el.parentElement.setAttribute('tabindex', '-1');
      if (el.parentElement && el.parentElement.parentElement) {
        el.parentElement.parentElement.setAttribute('tabindex', '-1');
      }

      // Remove tabindex from ALL SVG group elements to prevent them from being focusable
      var allGroups = el.querySelectorAll('svg g');
      allGroups.forEach(function(g) {
        g.setAttribute('tabindex', '-1');
      });

      // Find all bar paths in the chart
      var allBars = [];
      var barPaths = el.querySelectorAll('svg > g > path[d]');

      // Filter to get only the bar rectangles (exclude legend items)
      barPaths.forEach(function(path) {
        var d = path.getAttribute('d');
        var fill = path.getAttribute('fill');
        var transform = path.getAttribute('transform');

        // Exclude paths with transform attribute (legend items have transforms)
        // Bars have fill color and specific path patterns, but no transform
        if (d && fill && fill !== 'none' && fill !== 'rgb(0,0,0)' &&
            !transform && // Legend items have transform attributes
            d.match(/^M[0-9. ]+/) && !d.includes('c') && d.split('l').length >= 3) {
          // Mark as bar element to distinguish from legend
          path.setAttribute('data-bar-element', 'true');
          allBars.push(path);
        }
      });

      // Get chart option to extract data
      var option = myChart.getOption();
      var seriesData = option.series || [];
      var xAxisData = (option.xAxis && option.xAxis[0] && option.xAxis[0].data) || [];
      var legendSelected = option.legend && option.legend[0] && option.legend[0].selected;

      // Map bars to their series and data indices
      var barInfo = [];
      var barIndex = 0;
      for (var si = 0; si < seriesData.length; si++) {
        var series = seriesData[si];
        var seriesName = series.name || '';
        var isSeriesVisible = !legendSelected || legendSelected[seriesName] !== false;

        if (series.type === 'bar' && series.data && isSeriesVisible) {
          for (var di = 0; di < series.data.length; di++) {
            if (barIndex < allBars.length) {
              // Extract actual value (handle both simple numbers and objects)
              var rawValue = series.data[di];
              var actualValue = typeof rawValue === 'object' && rawValue !== null ? rawValue.value : rawValue;
              var xLabel = xAxisData[di] || '';
              if (Array.isArray(actualValue)) {
                // value is stored as [numericValue, categoryLabel]; option.xAxis[0].data
                // is empty here (flipped coords), so take the category from the pair too.
                xLabel = actualValue[1] || xLabel;
                actualValue = actualValue[0];
              }
              if (typeof actualValue === 'string' && xLabel && actualValue.indexOf(xLabel + ',') === 0) {
                actualValue = actualValue.slice((xLabel + ',').length).trim();
              }

              barInfo.push({
                bar: allBars[barIndex],
                seriesIndex: si,
                dataIndex: di,
                seriesName: seriesName,
                value: actualValue,
                xLabel: xLabel
              });
            }
            barIndex++;
          }
        } else if (series.type === 'bar' && series.data && !isSeriesVisible) {
          barIndex += series.data.length;
        }
      }

      // Set up keyboard accessibility for each bar
      barInfo.forEach(function(info, idx) {
        var bar = info.bar;

        // Tabindex: only first visible bar is tabbable
        if (idx === 0) {
          bar.setAttribute('tabindex', '0');
        } else {
          bar.setAttribute('tabindex', '-1');
        }

        // ARIA attributes
        bar.setAttribute('role', 'img');
        var perc = (parseFloat(info.value) * 100).toFixed(1).replace('.', ',') + '%';
        var ariaLabel = 'Leeftijdsgroep: ' + info.xLabel + ', ' +
                         'Geslacht: ' + info.seriesName + ', ' +
                         'Percentage: ' + perc;
        bar.setAttribute('aria-label', ariaLabel);

        // Focus handler
        bar.onfocus = function(e) {
          currentBar = bar;
          tooltip.innerHTML = buildTooltipContent(info);
          tooltip.style.display = 'block';
          positionTooltip(bar);
          scrollTooltipIntoView(bar);

          // Don't show ECharts tooltip - we have our custom one
          // myChart.dispatchAction({
          //   type: 'showTip',
          //   seriesIndex: info.seriesIndex,
          //   dataIndex: info.dataIndex
          // });
        };

        // Keydown handler for navigation and interaction
        bar.onkeydown = function(e) {
          // Arrow key navigation ONLY for bars
          if (e.key === 'ArrowUp' || e.key === 'ArrowDown') {
            var nextIdx = idx + (e.key === 'ArrowUp' ? 1 : -1);
            if (nextIdx >= 0 && nextIdx < barInfo.length) {
              barInfo[nextIdx].bar.focus();
            }
            e.preventDefault();
            e.stopPropagation();
          }

          // Enter or Space to show tooltip
          if (e.key === 'Enter' || e.key === ' ') {
            currentBar = bar;
            tooltip.innerHTML = buildTooltipContent(info);
            tooltip.style.display = 'block';
            positionTooltip(bar);
            scrollTooltipIntoView(bar);

            // Don't show ECharts tooltip - we have our custom one
            // myChart.dispatchAction({
            //   type: 'showTip',
            //   seriesIndex: info.seriesIndex,
            //   dataIndex: info.dataIndex
            // });
            e.preventDefault();
          }
        };

        // Blur handler
        bar.onblur = function(e) {
          currentBar = null;
          hideTooltip();
          // Don't call hideTip since we're not showing ECharts tooltip
          // myChart.dispatchAction({ type: 'hideTip' });
        };
      });
    }

    // Initialize bar accessibility
    addBarAccessibility();

    // ECharts may set tabindex=0 on grid container after initialization
    // Force cleanup again after a short delay to ensure grid stays non-focusable
    // BUT preserve bars that should be focusable
    setTimeout(function() {
      var allGroups = el.querySelectorAll('svg g');
      allGroups.forEach(function(g) {
        // Don't override tabindex on bars
        var hasBar = g.querySelector('[data-bar-element]');

        // Only remove tabindex if it's not a bar
        if (!hasBar) {
          g.setAttribute('tabindex', '-1');
        }
      });
    }, 500);

    // Re-apply bar accessibility when legend is toggled
    myChart.on('legendselectchanged', function() {
      setTimeout(function() {
        addBarAccessibility();
      }, 100);
    });

    // Hide keyboard tooltip and blur focused bar when mouse is used
    document.addEventListener('mouseup', hideTooltip);
    el.addEventListener('mousemove', function(e) {
      var focused = el.querySelector('[data-bar-element]:focus');
      if (focused) {
        focused.blur();
      }
    });
  }
  ")
  return(fig2)
}
