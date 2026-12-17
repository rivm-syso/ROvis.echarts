# Internal helpers ---------------------------------------------------------

#' Wraps the axis JS snippet in the full onRender callback template.
#'
#' The listener sits on the chart element, not on `window`, so the arrow keys
#' only act on the chart that has focus (not on every chart on the page, and
#' not while typing in an input). The chart gets `tabindex="0"` so Tab reaches
#' it, and a focus outline for keyboard focus only (`:focus-visible`).
#'
#' @keywords internal
#'
#' @param axis_js Character. Output of ro_e_keyboard_nav_axis_js().
#' @param announce Logical. When TRUE (default) the tooltip text is read out
#'   to screen readers after every arrow key, via ro_e_tooltip_announce_js().
#' @family echarts4r
#' @return A single JavaScript string ready for htmlwidgets::onRender().
ro_e_build_keyboard_nav_js <- function(axis_js, announce = TRUE) {
  announce_js <- if (announce) ro_e_tooltip_announce_js() else ""
  announce_call <- if (announce) "announceTooltip();" else ""

  sprintf(
    "function(el) {
      const myChart = echarts.getInstanceByDom(el)
      if (!myChart) return;
      var idx = 0
      var sidx = 0

      if (!document.getElementById('ro-keyboard-nav-style')) {
        var style = document.createElement('style');
        style.id = 'ro-keyboard-nav-style';
        style.textContent =
          '.ro-keyboard-nav:focus { outline: none; }' +
          '.ro-keyboard-nav:focus-visible { outline: 2px solid #333333; outline-offset: 2px; }';
        document.head.appendChild(style);
      }
      el.classList.add('ro-keyboard-nav');
      if (!el.hasAttribute('tabindex')) el.setAttribute('tabindex', '0');
%s
      el.addEventListener('keydown', function(pp) {
        if (pp.code.indexOf('Arrow') !== 0) return;
        pp.preventDefault();
        %s
        %s
      })
    }",
    announce_js,
    axis_js,
    announce_call
  )
}

# onRender helper -----------------------------------------------------------

#' Builds the single onRender JS for the RO theme.
#'
#' Handles legend replacement, tooltip formatter, and axis number formatting in
#' one function so there is only one chart.setOption() call. Multiple separate
#' setOption() calls risk re-applying theme defaults (including re-showing the
#' native legend), because ECharts merges each call against the registered theme.
#'
#' Colors and series names are baked in from R. ECharts theme-registered
#' colors are not returned by chart.getOption(), so we pass them explicitly.
#'
#' @keywords internal
#'
#' @param colors Character vector of hex colors (from ro_color_palette()).
#' @param series_names Character vector of series names from the echarts4r object.
#' @param font_family Font family string resolved by ro_e_theme().
#' @param fixed_aspect Logical. When TRUE the chart enforces a 2:1 width:height
#'   aspect ratio and stays responsive on resize.
#' @param show_legend Logical. When TRUE (default) the HTML legend is drawn for
#'   charts with more than one series. FALSE when the user turned the legend off
#'   with `e_legend(show = FALSE)`.
#' @param legend_a11y Logical. When TRUE (default) the HTML legend gets keyboard
#'   and screen reader support from ro_e_legend_a11y_js().
#' @family echarts4r
#' @return A JavaScript string for htmlwidgets::onRender().
ro_e_build_onrender_js <- function(
  colors,
  series_names,
  font_family,
  name_color,
  fixed_aspect = TRUE,
  show_legend = TRUE,
  legend_a11y = TRUE
) {
  colors_json <- jsonlite::toJSON(colors, auto_unbox = FALSE)
  names_json <- jsonlite::toJSON(series_names, auto_unbox = FALSE)
  font_family_json <- jsonlite::toJSON(font_family, auto_unbox = TRUE)
  name_color_json <- jsonlite::toJSON(name_color, auto_unbox = TRUE)
  fixed_aspect_json <- jsonlite::toJSON(fixed_aspect, auto_unbox = TRUE)
  show_legend_json <- jsonlite::toJSON(show_legend, auto_unbox = TRUE)

  js <- "function(el) {
      var chart = echarts.getInstanceByDom(el);
      if (!chart) return;

      var palette = __COLORS__;
      var seriesNames = __NAMES__;
      var fontFamily = __FONT_FAMILY__;
      var nameColor = __NAME_COLOR__;
      var fixedAspect = __FIXED_ASPECT__;
      var showLegend = __SHOW_LEGEND__;
      var lastW = Math.round(el.getBoundingClientRect().width);

      // Read current options once: used for axis formatter updates and axis title caching.
      var opt0 = chart.getOption();
      var xTitle = (opt0.xAxis && opt0.xAxis[0] && opt0.xAxis[0].name) || '';
      var yTitle = (opt0.yAxis && opt0.yAxis[0] && opt0.yAxis[0].name) || '';

      // opt0.color is the chart's actual resolved color list: the theme palette,
      // unless the user overrode it with e_color(), in which case that wins.
      var resolvedColors = (opt0.color && opt0.color.length) ? opt0.color : palette;

      // ECharts nameTextStyle.padding on a value axis uses a rotated coordinate
      // system, so the label ends up in the wrong place on a horizontal bar chart.
      // We capture the name early, clear it from the axis, and re-draw it as a
      // graphic element in doLayout() where we know the exact grid rect.
      var hBarXName = (function() {
        var ax = opt0.xAxis && opt0.xAxis[0] || {};
        return ((ax.type === 'value' || ax.type === 'log') && ax.name) ? ax.name : '';
      })();

      var nlFmt = function(v) {
        var n = Number(v);
        return isFinite(n) ? n.toLocaleString('nl-NL') : String(v);
      };

      // Square inline marker for tooltip rows: matches legend icon style.
      var marker = function(col) {
        return '<span style=\"display:inline-block;width:6px;height:6px;border-radius:0;' +
          'flex-shrink:0;background-color:' + col + ';margin-right:6px;' +
          'vertical-align:middle;\"></span>';
      };

      // Which axis holds the categories. On a horizontal bar chart
      // (e_flip_coords()) that is y, and the values sit on x.
      var catIsY = !!(opt0.yAxis && opt0.yAxis[0] && opt0.yAxis[0].type === 'category' &&
        !(opt0.xAxis && opt0.xAxis[0] && opt0.xAxis[0].type === 'category'));
      var catTitle = catIsY ? yTitle : xTitle;
      var valTitle = catIsY ? xTitle : yTitle;

      // The value of a data point, read from the value axis dimension.
      var pointValue = function(p) {
        var v = p.value;
        if (!Array.isArray(v)) return v;
        var enc = p.encode && p.encode[catIsY ? 'x' : 'y'];
        return v[enc && enc.length ? enc[0] : v.length - 1];
      };

      // No value at this point: NA in R arrives as null (or '-'). On a time or
      // value axis p.value is [x, y], so check the y value, not p.value.
      var isMissing = function(v) {
        return v == null || v === '-' || v === '';
      };

      // The axis value in the tooltip header: a date on a time axis, the label
      // as is on a category axis, a Dutch number on a value axis.
      var axisHeader = function(p) {
        var type = String(p.axisType || '');
        if (/time$/.test(type)) {
          return new Date(p.axisValue).toLocaleDateString('nl-NL',
            { day: '2-digit', month: '2-digit', year: 'numeric' });
        }
        if (/category$/.test(type)) return String(p.axisValueLabel || p.axisValue);
        return nlFmt(p.axisValue);
      };

      var tooltipFormatter = function(params) {
        var isAxis = Array.isArray(params);
        var out = '';

        if (isAxis) {
          var axVal = params.length ? axisHeader(params[0]) : '';
          out += '<div style=\"margin-bottom:6px;\">' +
            (catTitle ? catTitle + ': ' : '') + '<b>' + axVal + '</b></div>';
          params.forEach(function(p) {
            var v = pointValue(p);
            if (isMissing(v)) return;
            var val = nlFmt(v);
            out += '<div style=\"display:flex;align-items:center;margin:2px 0;\">' +
              marker(p.color) +
              '<span>' + p.seriesName + ': <b>' + val + '</b></span></div>';
          });
        } else {
          var col = params.color || resolvedColors[params.seriesIndex % resolvedColors.length];
          out += '<div style=\"display:flex;align-items:center;margin-bottom:4px;\">' +
            marker(col) + '<b>' + params.seriesName + '</b></div>';
          if (params.name) {
            out += '<div style=\"margin:2px 0;\">' +
              (catTitle ? catTitle + ': ' : '') + '<b>' + params.name + '</b></div>';
          }
          var v = pointValue(params);
          if (!isMissing(v)) {
            out += '<div style=\"margin:2px 0;\">' +
              (valTitle ? valTitle + ': ' : '') + '<b>' + nlFmt(v) + '</b></div>';
          }
        }

        return '<div style=\"font-family:' + fontFamily +
          ';font-size:13px;color:#000000;line-height:1.5;\">' + out + '</div>';
      };

      // A formatter the user set with e_tooltip(formatter = ...) or
      // e_*_axis(axisLabel = list(formatter = ...)) is kept; ours is the default.
      var userTooltipFmt = !!(opt0.tooltip && opt0.tooltip[0] && opt0.tooltip[0].formatter);

      // Build axis label formatter updates from opt0 so we can merge them into
      // the single setOption call below.
      var axisUpd = {};
      ['xAxis', 'yAxis'].forEach(function(k) {
        var axes = opt0[k] || [];
        var upd = axes.map(function(a) {
          var userFmt = a.axisLabel && a.axisLabel.formatter;
          var u = (!userFmt && (a.type === 'value' || a.type === 'log' || !a.type))
            ? { axisLabel: { formatter: nlFmt } } : {};
          // Apply name styles by physical axis position, not axis type.
          // e_flip_coords() moves the value axis to x and the category axis to y,
          // so without this the theme's type-based styles land on the wrong axis.
          if (k === 'xAxis') {
            if (a.type === 'value' || a.type === 'log') {
              // Native name cleared here; re-drawn as a graphic element in doLayout().
              if (hBarXName) u.name = '';
              u.nameGap = 0;
              // Suppress vertical grid lines when a numeric variable is used as x
              // on a regular (non-flipped) chart. On a horizontal bar chart the
              // y-axis is category type; those vertical lines are intentional
              // reference lines and must be kept.
              var yAxes = opt0.yAxis || [];
              var yIsCategory = yAxes.length > 0 && yAxes[0].type === 'category';
              if (!yIsCategory) u.splitLine = { show: false };
            } else {
              // Column / line chart: category or time axis on x.
              // line 1.5 + tick 4 + label margin 8 + label height 12 = 25px vertical offset.
              u.nameGap = 0;
              u.nameTextStyle = { align: 'right', verticalAlign: 'top', padding: [25, 0, 0, 0] };
            }
          } else {
            u.nameGap = 9;
            u.nameRotate = 0;
            // Reset padding and verticalAlign so the category axis theme values
            // do not bleed through when e_flip_coords() moves that axis to y.
            u.nameTextStyle = { align: 'left', verticalAlign: 'middle', padding: [0, 0, 0, 0] };
          }
          return u;
        });
        if (upd.length) axisUpd[k] = upd;
      });

      // Per-series emphasis borderColor using the actual palette colors.
      // Cannot be expressed in the static JSON theme because it must reference
      // the series color dynamically.
      var seriesEmphasis = (opt0.series || []).map(function(s, i) {
        return {
          emphasis: { itemStyle: { borderColor: resolvedColors[i % resolvedColors.length] } },
          blur: { itemStyle: { opacity: s.type === 'line' ? 0 : 0.3 } }
        };
      });

      // With colorBy = 'data' every data point has its own color, so the border
      // color is set per point, from the color ECharts gave it (#63).
      (opt0.series || []).forEach(function(s, i) {
        if (s.colorBy !== 'data' || !Array.isArray(s.data)) return;
        var points = chart.getModel().getSeriesByIndex(i).getData();
        seriesEmphasis[i].data = s.data.map(function(d, di) {
          var style = points.getItemVisual(di, 'style');
          if (!style || !style.fill) return d;
          var item = (d && typeof d === 'object' && !Array.isArray(d)) ? d : { value: d };
          var emphasis = item.emphasis || {};
          return Object.assign({}, item, {
            emphasis: Object.assign({}, emphasis, {
              itemStyle: Object.assign({ borderColor: style.fill }, emphasis.itemStyle)
            })
          });
        });
      });

      // One setOption call: legend hide + tooltip formatter + axis formatters
      // + per-series emphasis borderColor. Keeping this as a single call prevents
      // any subsequent merge from re-showing the native legend via theme defaults.
      chart.setOption(Object.assign(
        {
          legend: { show: false },
          tooltip: userTooltipFmt ? {} : { formatter: tooltipFormatter },
          series: seriesEmphasis,
          stateAnimation: { duration: 0 }
        },
        axisUpd
      ));

      // Read the natural axis area (space below the grid for ticks, labels and
      // axis name) ONCE here, before doLayout() ever sets grid.bottom. ECharts
      // retains whatever grid.bottom we set across resizes, so reading it inside
      // doLayout() would return a stale inflated value after a change from large to small
      // resize and cause the grid to shrink incorrectly on each cycle.
      var naturalAxisAreaH = 60;
      try {
        var r0 = chart.getModel().getComponent('grid', 0).coordinateSystem.getRect();
        naturalAxisAreaH = Math.max(chart.getHeight() - r0.y - r0.height, 30);
      } catch(e) { console.warn('ROvis: could not read initial grid rect, using fallback axis area.', e); }

      // Declared here so doLayout() closes over it; assigned below when the
      // legend container is created (remains null for single-series / no-legend charts).
      var container = null;

      // Value x-axis name, right-aligned to the right edge of the plot area.
      // Positioned with `right`, because `left` places the left edge of the text
      // there, so the name would run off the canvas (#70).
      function xNameGraphic(rect, top) {
        return { type: 'text',
          right: chart.getWidth() - (rect.x + rect.width),
          top: top,
          style: { text: hBarXName, textAlign: 'right',
            fill: nameColor, fontSize: 13, fontFamily: fontFamily } };
      }

      // Enforces aspect ratio targets and aligns the legend + hBarXName label.
      //
      // fixedAspect=true layout:
      //   el (total element) = 1:2 height:width  ->  el.style.height = W/2
      //   ECharts canvas     = el minus legend    ->  chart.resize({ width: W, height: W/2 - legendH })
      //   grid (plot area)   = 1:3 height:width   ->  grid.bottom = chartH - rect.y - rect.width/3
      //
      // chart.resize({ width, height }) is the key: it sets the canvas to exact pixel
      // dimensions without depending on el.style.height being correct first, so the
      // rect read immediately after is always current (no stale-rect problem).
      //
      // fixedAspect=false: chart fills el at whatever height R provided; grid.bottom
      // is adjusted only enough to keep the legend from overlapping the plot area.
      function doLayout() {
        var W = el.offsetWidth;
        if (!W) return;
        var legendH = container ? container.offsetHeight : 0;
        var opts = {};
        var rect;

        if (fixedAspect) {
          var elH = Math.round(W / 2);
          var chartH = Math.max(elH - legendH, 50);
          el.style.height = elH + 'px';
          chart.resize({ width: W, height: chartH });
          try {
            rect = chart.getModel().getComponent('grid', 0).coordinateSystem.getRect();
            var targetGridH = Math.round(rect.width / 3);
            // On a narrow chart the minimum axis area wins, so the plot area ends
            // above its target height. Place the name from the bottom we set (#64).
            var gridBottom = Math.max(chartH - rect.y - targetGridH, naturalAxisAreaH + 3);
            opts.grid = { bottom: gridBottom };
            if (container) container.style.left = rect.x + 'px';
            if (hBarXName) {
              opts.graphic = [xNameGraphic(rect, chartH - gridBottom + 25)];
            }
          } catch(e) { console.warn('ROvis: could not read grid rect in fixed-aspect layout.', e); }
        } else {
          chart.resize();
          try {
            rect = chart.getModel().getComponent('grid', 0).coordinateSystem.getRect();
            if (container) container.style.left = rect.x + 'px';
            // rect is read before grid.bottom is set, so place the name from the
            // bottom we set, not from rect (#64).
            var freeBottom = legendH > 0 ? naturalAxisAreaH + legendH + 3 : null;
            if (freeBottom !== null) opts.grid = { bottom: freeBottom };
            if (hBarXName) {
              var plotEnd = freeBottom !== null ? chart.getHeight() - freeBottom : rect.y + rect.height;
              opts.graphic = [xNameGraphic(rect, plotEnd + 25)];
            }
          } catch(e) { console.warn('ROvis: could not read grid rect in free-height layout.', e); }
        }

        if (Object.keys(opts).length) chart.setOption(opts);
      }

      if (showLegend && seriesNames.length > 1) {
        // Place the legend inside el (absolutely positioned at the bottom).
        // el.style.height = W/2 includes the legend height, so the ECharts canvas
        // is resized to W/2 - legendH, leaving the legend row below without overlap.
        // Inserting outside el fails because htmlwidgets sets overflow:hidden on the
        // parent wrapper.
        container = document.createElement('div');
        container.className = 'ro-legend-container';
        container.style.cssText = 'position:absolute;bottom:0;left:0;right:0;z-index:10;' +
          'display:flex;flex-wrap:wrap;justify-content:flex-start;padding:8px 0 0 0;gap:4px;background:#ffffff;';
        el.style.position = 'relative';
        el.appendChild(container);

        var selected = {};

        function styleNormal(item) {
          item.style.border = '1px solid #aaaaaa';
          item.style.backgroundColor = '';
          item.querySelector('.ro-legend-text').style.cssText =
            'font-size:13px;color:#535353;font-weight:normal;font-family:' + fontFamily + ';';
          item.querySelector('.ro-legend-icon').style.opacity = '1';
        }

        function styleHover(item) {
          item.style.border = '2px solid #00619e';
          item.style.backgroundColor = 'rgba(0,97,158,0.1)';
          item.querySelector('.ro-legend-text').style.cssText =
            'font-size:13px;color:#007bc7;font-weight:bold;font-family:' + fontFamily + ';';
        }

        function styleHidden(item) {
          item.style.border = '1px solid #aaaaaa';
          item.style.backgroundColor = '';
          item.querySelector('.ro-legend-text').style.cssText =
            'font-size:13px;color:#c8c8c8;font-weight:normal;text-decoration:none;font-family:' +
            fontFamily + ';';
          item.querySelector('.ro-legend-icon').style.opacity = '0.4';
        }

        seriesNames.forEach(function(name, i) {
          selected[name] = true;

          var item = document.createElement('span');
          item.className = 'ro-legend-item';
          item.dataset.name = name;
          item.style.cssText = 'display:inline-flex;align-items:center;border:1px solid #aaaaaa;' +
            'border-radius:0;padding:1px 6px 1px 4px;cursor:pointer;gap:6px;';

          var icon = document.createElement('span');
          icon.className = 'ro-legend-icon';
          icon.style.cssText = 'display:inline-block;width:24px;height:12px;flex-shrink:0;border-radius:0;' +
            'background-color:' + resolvedColors[i % resolvedColors.length] + ';';

          var text = document.createElement('span');
          text.className = 'ro-legend-text';
          text.style.cssText = 'font-size:13px;color:#535353;font-weight:normal;font-family:' + fontFamily + ';';
          text.textContent = name;

          item.appendChild(icon);
          item.appendChild(text);
          container.appendChild(item);

          item.addEventListener('mouseenter', function() {
            if (selected[name]) styleHover(item);
          });
          item.addEventListener('mouseleave', function() {
            if (selected[name]) styleNormal(item);
          });
          item.addEventListener('click', function() {
            chart.dispatchAction({ type: 'legendToggleSelect', name: name });
          });
        });

        chart.on('legendselectchanged', function(event) {
          selected = event.selected;
          container.querySelectorAll('.ro-legend-item').forEach(function(item) {
            var isSelected = !!selected[item.dataset.name];
            if (isSelected) styleNormal(item); else styleHidden(item);
          });
        });

        __LEGEND_A11Y__
      }

      // Defer one tick so the browser has painted and offsetHeight is stable.
      setTimeout(doLayout, 0);

      // ResizeObserver fires on width changes. Setting el.style.height inside
      // doLayout() changes contentRect.height but not contentRect.width, so the
      // lastW guard prevents re-entrant calls from our own height assignments.
      new ResizeObserver(function(entries) {
        var w = Math.round(entries[0].contentRect.width);
        if (w > 0 && w !== lastW) {
          lastW = w;
          doLayout();
        }
      }).observe(el);

      chart.on('globalout', function() {
        chart.dispatchAction({ type: 'hideTip' });
        chart.dispatchAction({ type: 'downplay' });
      });
    }"

  js <- gsub("__FIXED_ASPECT__", fixed_aspect_json, js, fixed = TRUE)
  js <- gsub("__SHOW_LEGEND__", show_legend_json, js, fixed = TRUE)
  js <- gsub("__COLORS__", colors_json, js, fixed = TRUE)
  js <- gsub("__NAMES__", names_json, js, fixed = TRUE)
  js <- gsub("__FONT_FAMILY__", font_family_json, js, fixed = TRUE)
  js <- gsub("__NAME_COLOR__", name_color_json, js, fixed = TRUE)
  js <- gsub(
    "__LEGEND_A11Y__",
    if (legend_a11y) ro_e_legend_a11y_js() else "",
    js,
    fixed = TRUE
  )
  js
}
