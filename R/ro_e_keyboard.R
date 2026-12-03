# Internal helpers ---------------------------------------------------------

#' Add arrow-key tooltip navigation to an echarts4r chart
#'
#' Internal: called by [ro_e_standard()]. Attaches a keydown listener that
#' moves the tooltip across data points with the arrow keys. Direction is
#' auto-detected from the chart orientation ([echarts4r::e_flip_coords()]
#' gives up/down, otherwise left/right), or set explicitly via `axis`.
#'
#' @param e An echarts4r object.
#' @param axis Character. One of `"horizontal"`, `"vertical"`, or `"both"`.
#' Default `NULL` auto-detects from the chart orientation.
#'
#' @return The modified echarts4r object, with keyboard navigation attached via
#' [htmlwidgets::onRender()].
#' @keywords internal
#' @family echarts4r
#' @importFrom htmlwidgets onRender
ro_e_keyboard_nav <- function(e, axis = NULL) {
  if (!is.null(axis)) {
    axis <- arg_match(axis, c("horizontal", "vertical", "both"))
  }

  # Resolve axis direction: auto-detect if not supplied by the user.
  if (is.null(axis)) {
    axis <- ro_e_detect_axis_orientation(e)
  }

  axis_js <- ro_e_keyboard_nav_axis_js(axis)
  js <- ro_e_build_keyboard_nav_js(axis_js)

  onRender(e, js)
}


#' Generates the JavaScript snippet for arrow-key tooltip navigation.
#'
#' Arrow key direction depends on chart orientation:
#' - "horizontal": ArrowLeft / ArrowRight, reads xAxis
#' - "vertical": ArrowDown / ArrowUp, reads yAxis
#' - "both": all four arrow keys, each bound to the correct axis
#'
#' @keywords internal
#'
#' @param axis One of "horizontal", "vertical", or "both".
#' @family echarts4r
#' @return A character string of JavaScript to be embedded in the onRender body.
ro_e_keyboard_nav_axis_js <- function(axis) {
  horizontal <- "
  if (['ArrowLeft', 'ArrowRight'].includes(pp.code)) {
    if (pp.code == 'ArrowLeft') idx = Math.max(idx - 1, 0);
    if (pp.code == 'ArrowRight') idx = Math.min(idx + 1, myChart.getOption().xAxis[0].data.length - 1);
    myChart.dispatchAction({ type: 'showTip', dataIndex: idx, seriesIndex: sidx });
  }"

  vertical <- "
  if (['ArrowDown', 'ArrowUp'].includes(pp.code)) {
    if (pp.code == 'ArrowDown') idx = Math.max(idx - 1, 0);
    if (pp.code == 'ArrowUp') idx = Math.min(idx + 1, myChart.getOption().yAxis[0].data.length - 1);
    myChart.dispatchAction({ type: 'showTip', dataIndex: idx, seriesIndex: sidx });
  }"

  switch(
    axis,
    horizontal = horizontal,
    vertical = vertical,
    both = paste(horizontal, vertical)
  )
}












#' Title
#'
#' @param fig
#'
#' @returns
#' @export
#'
#' @examples
#' library(echarts4r)
#' df <- data.frame(x = c("A", "B", "C"), y = c(3, 5, 2))
#' fig <- df |> e_charts(x, renderer = "svg") |> e_bar(y) |> e_flip_coords() |> e_tooltip()
#' ro_e_keyboard_nav_barchart(fig)
ro_e_keyboard_nav_barchart <- function(fig){
  # Add comprehensive keyboard accessibility for the chart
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
        var ariaLabel = info.seriesName + ': ' + info.value + ', ' + info.xLabel;
        bar.setAttribute('aria-label', ariaLabel);

        // Focus handler
        bar.onfocus = function(e) {
          var rect = bar.getBoundingClientRect();

          // Build tooltip content
          var tooltipContent = '<div style=\"font-size:14px;color:#6d6e73;' +
            'font-weight:400;line-height:1;\">' + info.xLabel + '</div>';
          tooltipContent += '<div style=\"margin-top:10px;line-height:1;\">';
          tooltipContent += '<span style=\"display:inline-block;' +
            'margin-right:4px;border-radius:10px;width:10px;height:10px;' +
            'background-color:' + bar.getAttribute('fill') + ';\"></span>';
          tooltipContent += '<span style=\"font-size:14px;color:#6d6e73;' +
            'font-weight:400;margin-left:2px\">' + info.seriesName + '</span>';
          tooltipContent += '<span style=\"float:right;margin-left:20px;' +
            'font-size:14px;color:#6d6e73;font-weight:900\">' + info.value + '</span>';
          tooltipContent += '<div style=\"clear:both\"></div></div>';

          tooltip.innerHTML = tooltipContent;
          tooltip.style.left = (rect.right + 10) + 'px';
          tooltip.style.top = (rect.top) + 'px';
          tooltip.style.display = 'block';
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
            var rect = bar.getBoundingClientRect();
            var tooltipContent = '<div style=\"font-size:14px;color:#6d6e73;' +
              'font-weight:400;line-height:1;\">' + info.xLabel + '</div>';
            tooltipContent += '<div style=\"margin-top:10px;line-height:1;\">';
            tooltipContent += '<span style=\"display:inline-block;' +
              'margin-right:4px;border-radius:10px;width:10px;height:10px;' +
              'background-color:' + bar.getAttribute('fill') + ';\"></span>';
            tooltipContent += '<span style=\"font-size:14px;color:#6d6e73;' +
              'font-weight:400;margin-left:2px\">' + info.seriesName + '</span>';
            tooltipContent += '<span style=\"float:right;margin-left:20px;' +
              'font-size:14px;color:#6d6e73;font-weight:900\">' + info.value + '</span>';
            tooltipContent += '<div style=\"clear:both\"></div></div>';

            tooltip.innerHTML = tooltipContent;
            tooltip.style.left = (rect.right + 10) + 'px';
            tooltip.style.top = (rect.top) + 'px';
            tooltip.style.display = 'block';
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

#' Title
#'
#' @param fig
#'
#' @returns
#' @export
#'
#' @examples
#' library(echarts4r)
#' df <- data.frame(x = c("Man", "Vrouw"), y = c(120, 95))
#' fig <- df |> e_charts(x, renderer = "svg") |> e_bar(y) |> e_tooltip()
#' ro_e_keyboard_nav_bargraph(fig)
ro_e_keyboard_nav_bargraph <- function(fig){
  fig2 <- htmlwidgets::onRender(fig, "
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
      tooltip.style.color = '#000000';
      tooltip.style.borderRadius = '4px';
      tooltip.style.fontSize = '13px';
      tooltip.style.fontFamily = 'Arial';
      tooltip.style.border = '1px solid #000000';
      tooltip.style.boxShadow = '1px 2px 10px rgba(0,0,0,0.2)';
      document.body.appendChild(tooltip);
    }
    var tooltip = document.getElementById('custom-echarts-tooltip');

    // Hide keyboard tooltip when mouse is used
    function hideTooltip() {
      tooltip.style.display = 'none';
    }

    // Build tooltip text identical to the mouse-hover tooltip (e_tooltip formatter)
    function buildTooltipContent(info) {
      var num = Number(info.value);
      var formatted = isNaN(num) ? info.value : echarts.format.addCommas(num).replace(/,/g, '.');
      return 'Geslacht: <b>' + info.xLabel + '</b>' +
             '<br>Aantal cases: <b>' + formatted + '</b>';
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
        positionTooltip(bar);
      }, 50);
    }

    // Keep the tooltip anchored to the focused bar while the chart is scrolled
    var currentBar = null;
    function positionTooltip(bar) {
      var rect = bar.getBoundingClientRect();
      var ttWidth = tooltip.offsetWidth;
      var leftPos = (rect.right + 10 + ttWidth > window.innerWidth)
        ? (rect.left - 10 - ttWidth)
        : (rect.right + 10);
      tooltip.style.left = leftPos + 'px';
      tooltip.style.top = rect.top + 'px';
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
                // Pair can be [numericValue, categoryLabel] (flipped charts) or
                // [categoryLabel, numericValue] (category-dimension charts like this
                // one) - detect which element is numeric instead of assuming order.
                var a0 = actualValue[0], a1 = actualValue[1];
                var a0IsNumeric = a0 !== '' && a0 !== null && !isNaN(parseFloat(a0));
                if (a0IsNumeric) {
                  xLabel = a1 || xLabel;
                  actualValue = a0;
                } else {
                  xLabel = a0 || xLabel;
                  actualValue = a1;
                }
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
        var ariaLabel = 'Geslacht: ' + info.xLabel + ', Aantal cases: ' + info.value;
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
          if (e.key === 'ArrowLeft' || e.key === 'ArrowRight') {
            var nextIdx = idx + (e.key === 'ArrowRight' ? 1 : -1);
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

#' Title
#'
#' @param fig
#'
#' @returns
#' @export
#'
#' @examples
#' library(echarts4r)
#' df <- data.frame(x = c("0-9", "10-19", "20-29"), Man = c(10, 15, 8), Vrouw = c(12, 9, 11))
#' fig <- df |> e_charts(x, renderer = "svg") |> e_bar(Man, stack = "grp") |> e_bar(Vrouw, stack = "grp") |> e_tooltip()
#' ro_e_keyboard_nav_stbarchart(fig)
ro_e_keyboard_nav_stbarchart <- function(fig){
  # Add comprehensive keyboard accessibility for the chart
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

    // Build tooltip text identical to the mouse-hover tooltip (e_tooltip formatter)
    function buildTooltipContent(info) {
      var num = Number(info.value);
      var formatted = isNaN(num) ? info.value : echarts.format.addCommas(num).replace(/,/g, '.');
      return 'Geslacht: <b>' + info.seriesName + '</b>' +
             '<br>Leeftijdsgroep: <b>' + info.xLabel + '</b>' +
             '<br>Aantal cases: <b>' + formatted + '</b>';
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
                // Pair can be [numericValue, categoryLabel] (flipped charts) or
                // [categoryLabel, numericValue] (category-dimension charts like this
                // one) - detect which element is numeric instead of assuming order.
                var a0 = actualValue[0], a1 = actualValue[1];
                var a0IsNumeric = a0 !== '' && a0 !== null && !isNaN(Number(a0));
                if (a0IsNumeric) {
                  xLabel = a1 || xLabel;
                  actualValue = a0;
                } else {
                  xLabel = a0 || xLabel;
                  actualValue = a1;
                }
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
        var ariaLabel = buildTooltipContent(info)
          .replace(/<br>/g, ', ')
          .replace(/<[/]?b>/g, '');
        bar.setAttribute('aria-label', ariaLabel);

        // Focus handler
        bar.onfocus = function(e) {
          var rect = bar.getBoundingClientRect();

          tooltip.innerHTML = buildTooltipContent(info);
          tooltip.style.left = (rect.right + 10) + 'px';
          tooltip.style.top = (rect.top) + 'px';
          tooltip.style.display = 'block';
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
          if (e.key === 'ArrowLeft' || e.key === 'ArrowRight') {
            var nextIdx = idx + (e.key === 'ArrowRight' ? 1 : -1);
            if (nextIdx >= 0 && nextIdx < barInfo.length) {
              barInfo[nextIdx].bar.focus();
            }
            e.preventDefault();
            e.stopPropagation();
          }

          // Enter or Space to show tooltip
          if (e.key === 'Enter' || e.key === ' ') {
            var rect = bar.getBoundingClientRect();

            tooltip.innerHTML = buildTooltipContent(info);
            tooltip.style.left = (rect.right + 10) + 'px';
            tooltip.style.top = (rect.top) + 'px';
            tooltip.style.display = 'block';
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

#' Title
#'
#' @param fig
#'
#' @returns
#' @export
#'
#' @examples
#' library(echarts4r)
#' df <- data.frame(x = c("0-9", "10-19", "20-29"), Man = c(40, 55, 48), Vrouw = c(60, 45, 52))
#' fig <- df |> e_charts(x, renderer = "svg") |> e_bar(Man, stack = "grp") |> e_bar(Vrouw, stack = "grp") |> e_tooltip()
#' ro_e_keyboard_nav_prpstbarchart(fig)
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

#' Title
#'
#' @param fig
#'
#' @returns
#' @export
#'
#' @examples
#' library(echarts4r)
#' df <- data.frame(x = c("A", "B", "C"), y = c(3, 5, 2))
#' fig <- df |> e_charts(x, renderer = "svg") |> e_bar(y) |> e_tooltip()
#' ro_e_keyboard_nav_colchart(fig)
ro_e_keyboard_nav_colchart <- function(fig){
  # Add comprehensive keyboard accessibility for the chart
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
                actualValue = actualValue[actualValue.length - 1];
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
        var ariaLabel = info.seriesName + ': ' + info.value + ', ' + info.xLabel;
        bar.setAttribute('aria-label', ariaLabel);

        // Focus handler
        bar.onfocus = function(e) {
          var rect = bar.getBoundingClientRect();

          // Build tooltip content
          var tooltipContent = '<div style=\"font-size:14px;color:#6d6e73;' +
            'font-weight:400;line-height:1;\">' + info.xLabel + '</div>';
          tooltipContent += '<div style=\"margin-top:10px;line-height:1;\">';
          tooltipContent += '<span style=\"display:inline-block;' +
            'margin-right:4px;border-radius:10px;width:10px;height:10px;' +
            'background-color:' + bar.getAttribute('fill') + ';\"></span>';
          tooltipContent += '<span style=\"font-size:14px;color:#6d6e73;' +
            'font-weight:400;margin-left:2px\">' + info.seriesName + '</span>';
          tooltipContent += '<span style=\"float:right;margin-left:20px;' +
            'font-size:14px;color:#6d6e73;font-weight:900\">' + info.value + '</span>';
          tooltipContent += '<div style=\"clear:both\"></div></div>';

          tooltip.innerHTML = tooltipContent;
          tooltip.style.left = (rect.right + 10) + 'px';
          tooltip.style.top = (rect.top) + 'px';
          tooltip.style.display = 'block';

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
          if (e.key === 'ArrowRight' || e.key === 'ArrowLeft') {
            var nextIdx = idx + (e.key === 'ArrowRight' ? 1 : -1);
            if (nextIdx >= 0 && nextIdx < barInfo.length) {
              barInfo[nextIdx].bar.focus();
            }
            e.preventDefault();
            e.stopPropagation();
          }

          // Enter or Space to show tooltip
          if (e.key === 'Enter' || e.key === ' ') {
            var rect = bar.getBoundingClientRect();
            var tooltipContent = '<div style=\"font-size:14px;color:#6d6e73;' +
              'font-weight:400;line-height:1;\">' + info.xLabel + '</div>';
            tooltipContent += '<div style=\"margin-top:10px;line-height:1;\">';
            tooltipContent += '<span style=\"display:inline-block;' +
              'margin-right:4px;border-radius:10px;width:10px;height:10px;' +
              'background-color:' + bar.getAttribute('fill') + ';\"></span>';
            tooltipContent += '<span style=\"font-size:14px;color:#6d6e73;' +
              'font-weight:400;margin-left:2px\">' + info.seriesName + '</span>';
            tooltipContent += '<span style=\"float:right;margin-left:20px;' +
              'font-size:14px;color:#6d6e73;font-weight:900\">' + info.value + '</span>';
            tooltipContent += '<div style=\"clear:both\"></div></div>';

            tooltip.innerHTML = tooltipContent;
            tooltip.style.left = (rect.right + 10) + 'px';
            tooltip.style.top = (rect.top) + 'px';
            tooltip.style.display = 'block';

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

#' Title
#'
#' @param fig
#'
#' @returns
#' @export
#'
#' @examples
#' library(echarts4r)
#' df <- data.frame(date = as.Date("2024-01-01") + 0:2, A = c(3, 5, 4), B = c(2, 4, 6))
#' fig <- df |> e_charts(date, renderer = "svg") |> e_line(A) |> e_line(B) |> e_tooltip()
#' ro_e_keyboard_nav_grtrendline(fig)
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

#' Title
#'
#' @param fig
#'
#' @returns
#' @export
#'
#' @examples
#' library(echarts4r)
#' df <- data.frame(date = as.Date("2024-01-01") + 0:2, value = c(3, 5, 4))
#' fig <- df |> e_charts(date, renderer = "svg") |> e_line(value, symbol = "none") |> e_tooltip(trigger = "axis")
#' ro_e_keyboard_nav_linechart(fig)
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


#' Title
#'
#' @param widget
#' @param build_points_js
#'
#' @returns
#' @export
#'
#' @examples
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

#' Title
#'
#' @param build_points_js
#'
#' @returns
#' @export
#'
#' @examples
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

#' Title
#'
#' @param fig
#'
#' @returns
#' @export
#'
#' @examples
#' library(echarts4r)
#' df <- data.frame(date = as.Date("2024-01-01") + 0:6, value = c(3, 5, 4, 6, 2, 7, 5))
#' fig <- df |> e_charts(date, renderer = "svg") |> e_scatter(value) |> e_line(value) |> e_tooltip()
#' ro_e_keyboard_nav_trendline(fig)
ro_e_keyboard_nav_trendline <- function(fig){
  fig2 <- add_point_keyboard_nav(fig, build_points_js())
  return(fig2)
}

