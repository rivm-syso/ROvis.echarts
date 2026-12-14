# Internal helpers ---------------------------------------------------------

#' Make every bar and point reachable by keyboard
#'
#' Internal. Every bar or point becomes a focusable element that screen readers
#' read out when it gets focus. Works for bar and line series.
#'
#' What the user gets:
#' - Tab goes to the first bar or point, the next Tab to the legend.
#' - Arrow keys move focus to the next or previous bar or point, one series
#'   after the other: left/right on vertical bars, up/down on horizontal bars
#'   (up is next), all four on lines. Series switched off in the legend are
#'   skipped.
#' - Focus on a bar shows a tooltip with the value of that bar. Focus on a line
#'   point shows the tooltip of the chart and a ring in the colour of the line.
#' - Enter and Space show the tooltip of a bar again.
#' - Escape on a line point hides the tooltip and removes focus.
#' - Moving the mouse over the chart removes focus from a bar.
#'
#' @param e An echarts4r object.
#' @param axis Character. Arrow keys to use: `"horizontal"` (left/right),
#' `"vertical"` (up/down) or `"both"`. Default `NULL` picks them per
#' series type, see above.
#'
#' @return The modified echarts4r object.
#' @keywords internal
#' @family echarts4r
#' @importFrom htmlwidgets onRender
ro_e_data_targets <- function(e, axis = NULL) {
  if (!is.null(axis)) {
    axis <- arg_match(axis, c("horizontal", "vertical", "both"))
  }

  onRender(e, ro_e_data_targets_js(axis))
}


#' Generates the JavaScript for ro_e_data_targets().
#'
#' The focusable elements are `div`s in a layer on top of the chart, placed with
#' the layout ECharts calculated. They don't depend on the SVG that ECharts
#' draws, so the same code works for every chart type. The layer sits before the
#' HTML legend, so Tab reaches the data first.
#'
#' The layer is updated on every `finished` event (resize, legend toggle).
#' Existing elements are moved, not replaced: showing a tooltip also triggers
#' `finished`, and replacing the focused element would lose focus.
#'
#' The label of each element is the text of the tooltip for that one item, made
#' with the tooltip formatter of the chart, so a formatter set by the user
#' counts too.
#'
#' @keywords internal
#'
#' @param axis `NULL`, `"horizontal"`, `"vertical"` or `"both"`.
#' @family echarts4r
#' @return A JavaScript string for htmlwidgets::onRender().
ro_e_data_targets_js <- function(axis = NULL) {
  js <- "function(el) {
      var chart = echarts.getInstanceByDom(el);
      if (!chart) return;
      var axisArg = __AXIS__;

      if (!document.getElementById('ro-data-target-style')) {
        var style = document.createElement('style');
        style.id = 'ro-data-target-style';
        style.textContent =
          '.ro-data-layer { position: absolute; top: 0; left: 0; width: 0; height: 0; pointer-events: none; }' +
          '.ro-data-target { position: absolute; box-sizing: border-box; pointer-events: none; }' +
          '.ro-data-target:focus { outline: 2px solid #333333; outline-offset: 2px; }' +
          '.ro-data-target-point { border-radius: 50%; }' +
          '.ro-data-target-point:focus { background: #ffffff; border: 2px solid var(--ro-target-color); }';
        document.head.appendChild(style);
      }

      // Shiny can render the same output again.
      var oldLayer = el.querySelector('.ro-data-layer');
      if (oldLayer) oldLayer.remove();

      var layer = document.createElement('div');
      layer.className = 'ro-data-layer';
      if (window.getComputedStyle(el).position === 'static') el.style.position = 'relative';
      el.insertBefore(layer, el.querySelector('.ro-legend-container'));

      var items = [];    // in navigation order
      var byKey = {};

      // Data ---------------------------------------------------------------

      // Position of a bar or point, or null when ECharts doesn't draw it.
      function getBox(data, i, type) {
        if (type === 'bar') {
          var r = data.getItemLayout(i);
          if (!r || !isFinite(r.x + r.y + r.width + r.height)) return null;
          return {
            x: Math.min(r.x, r.x + r.width), y: Math.min(r.y, r.y + r.height),
            width: Math.abs(r.width), height: Math.abs(r.height)
          };
        }
        var pts = data.getLayout('points');
        var p = pts ? [pts[i * 2], pts[i * 2 + 1]] : data.getItemLayout(i);
        if (!p || !isFinite(p[0] + p[1])) return null;
        return { x: p[0] - 5, y: p[1] - 5, width: 10, height: 10 };
      }

      // The tooltip content for one item, from the tooltip formatter of the chart.
      function tooltipHtml(series, data, i) {
        var params = series.getDataParams(i);
        params.marker = echarts.format.getTooltipMarker(params.color);

        var tooltip = chart.getModel().getComponent('tooltip');
        var isAxis = !!tooltip && tooltip.get('trigger') === 'axis';
        var formatter = isAxis
          ? tooltip.get('formatter')
          : data.getItemModel(i).get(['tooltip', 'formatter']) || (tooltip && tooltip.get('formatter'));

        if (isAxis) {
          // The same extra fields ECharts gives an axis tooltip formatter.
          var axis = series.getBaseAxis();
          var value = data.get(data.mapDimension(axis.dim), i);
          var isCategory = axis.type === 'category';
          params.axisDim = axis.dim;
          params.axisIndex = axis.model.componentIndex;
          params.axisType = axis.model.type;
          params.axisId = axis.model.id;
          params.axisValue = isCategory ? axis.model.getCategories()[value] : value;
          params.axisValueLabel = isCategory
            ? String(params.axisValue) : axis.scale.getLabel({ value: value });
          params = [params];
        }

        var html;
        if (typeof formatter === 'function') html = formatter(params, '', function() {});
        if (typeof formatter === 'string') html = echarts.format.formatTpl(formatter, params, true);
        if (html instanceof Element) html = html.outerHTML;
        if (typeof html === 'string' && html) return html;

        var p = isAxis ? params[0] : params;
        var v = Array.isArray(p.value) ? p.value[p.value.length - 1] : p.value;
        return echarts.format.encodeHTML(p.name) + '<br>' +
          echarts.format.encodeHTML(p.seriesName) + ': ' + echarts.format.encodeHTML(String(v));
      }

      // Tooltip content as one line of text, with a comma between the rows.
      function htmlToText(html) {
        var doc = new DOMParser().parseFromString(
          html.replace(/<br\\s*\\/?>|<\\/(div|p|li|tr)>/gi, '\\n'), 'text/html');
        return doc.body.textContent.split('\\n').map(function(s) {
          return s.replace(/\\s+/g, ' ').trim();
        }).filter(Boolean).join(', ');
      }

      // Tooltip ------------------------------------------------------------

      function showTooltip(item) {
        if (item.type === 'bar') {
          chart.dispatchAction({
            type: 'showTip',
            x: item.box.x + item.box.width,
            y: item.box.y,
            tooltip: { formatter: function() { return item.html; } }
          });
        } else {
          chart.dispatchAction({
            type: 'showTip', seriesIndex: item.seriesIndex, dataIndex: item.dataIndex
          });
        }
        scrollTooltipIntoView();
      }

      function hideTooltip() {
        chart.dispatchAction({ type: 'hideTip' });
      }

      function getTooltipEl() {
        return Array.prototype.find.call(el.children, function(child) {
          return child.style.zIndex === '9999999';
        });
      }

      // After a redraw ECharts shows its last tooltip again, which can be the
      // grouped one. Put the tooltip of the focused bar back.
      var restoreTimer = null;
      function restoreTooltip() {
        clearTimeout(restoreTimer);
        restoreTimer = setTimeout(function() {
          var item = items.find(function(d) { return d.target === document.activeElement; });
          var tip = getTooltipEl();
          if (!item || item.type !== 'bar' || !tip) return;
          if (htmlToText(tip.innerHTML) !== item.target.getAttribute('aria-label')) showTooltip(item);
        }, 50);
      }

      // On a narrow screen the chart sits in a container that scrolls sideways.
      function scrollTooltipIntoView() {
        setTimeout(function() {
          var tip = getTooltipEl();
          if (!tip) return;

          var parent = el.parentElement;
          while (parent && parent !== document.body) {
            var overflowX = window.getComputedStyle(parent).overflowX;
            if (overflowX === 'auto' || overflowX === 'scroll') break;
            parent = parent.parentElement;
          }
          if (!parent || parent === document.body) return;

          // ECharts slides the tooltip to its place, so use its end position.
          var tipLeft = el.getBoundingClientRect().left + (parseFloat(tip.style.left) || 0) +
            new DOMMatrix(tip.style.transform).m41;
          var tipRight = tipLeft + tip.offsetWidth;
          var view = parent.getBoundingClientRect();
          var left = Math.max(view.left, 0);
          var right = Math.min(view.right, window.innerWidth);
          if (tipRight > right) parent.scrollLeft += tipRight - right + 20;
          else if (tipLeft < left) parent.scrollLeft += tipLeft - left - 20;
        }, 50);
      }

      // Keyboard -----------------------------------------------------------

      // 1 for next, -1 for previous, 0 when the key does nothing here.
      function getStep(key, item) {
        var dir = axisArg || (item.type !== 'bar' ? 'both' : item.horizontal ? 'vertical' : 'horizontal');
        if (dir !== 'vertical') {
          if (key === 'ArrowRight') return 1;
          if (key === 'ArrowLeft') return -1;
        }
        if (dir !== 'horizontal') {
          if (key === 'ArrowUp') return 1;
          if (key === 'ArrowDown') return -1;
        }
        return 0;
      }

      function addTarget(item) {
        var target = document.createElement('div');
        target.className = 'ro-data-target' + (item.type === 'bar' ? '' : ' ro-data-target-point');
        target.setAttribute('role', 'img');
        item.target = target;

        target.addEventListener('focus', function() { showTooltip(item); });
        target.addEventListener('blur', hideTooltip);
        target.addEventListener('keydown', function(ev) {
          var step = getStep(ev.key, item);
          if (step) {
            var next = items[items.indexOf(item) + step];
            if (next) next.target.focus();
          } else if (item.type === 'bar' && (ev.key === 'Enter' || ev.key === ' ')) {
            showTooltip(item);
          } else if (item.type !== 'bar' && ev.key === 'Escape') {
            target.blur();
          } else {
            return;
          }
          ev.preventDefault();
          ev.stopPropagation();
        });
      }

      // Layer --------------------------------------------------------------

      function update() {
        var previous = byKey;
        items = [];
        byKey = {};

        // eachSeries() skips series that are switched off in the legend.
        chart.getModel().eachSeries(function(series) {
          var type = series.subType;
          if (type !== 'bar' && type !== 'line') return;
          if (!series.coordinateSystem || series.coordinateSystem.type !== 'cartesian2d') return;
          var data = series.getData();

          for (var i = 0; i < data.count(); i++) {
            var box = getBox(data, i, type);
            if (!box) continue;

            var dataIndex = data.getRawIndex(i);
            var key = series.id + '|' + type + '|' + dataIndex;
            var item = previous[key] || { type: type };
            if (!item.target) addTarget(item);
            item.seriesIndex = series.seriesIndex;
            item.dataIndex = dataIndex;
            item.horizontal = type === 'bar' && series.getBaseAxis().dim === 'y';

            var state = JSON.stringify([box, series.name, data.getRawDataItem(i)]);
            if (state !== item.state) {
              item.state = state;
              item.box = box;
              item.html = tooltipHtml(series, data, i);
              item.target.setAttribute('aria-label', htmlToText(item.html));
              item.target.style.left = box.x + 'px';
              item.target.style.top = box.y + 'px';
              item.target.style.width = box.width + 'px';
              item.target.style.height = box.height + 'px';
              item.target.style.setProperty('--ro-target-color', data.getItemVisual(i, 'style').stroke ||
                data.getItemVisual(i, 'style').fill);
              // Keep the tooltip with the bar or point when the chart moves.
              if (document.activeElement === item.target) showTooltip(item);
            }
            byKey[key] = item;
            items.push(item);
          }
        });

        Object.keys(previous).forEach(function(key) {
          if (!byKey[key]) previous[key].target.remove();
        });
        items.forEach(function(item, idx) {
          var tabindex = idx === 0 ? '0' : '-1';
          if (item.target.getAttribute('tabindex') !== tabindex) item.target.setAttribute('tabindex', tabindex);
          // Only move elements that are out of place: moving the focused one loses focus.
          if (layer.children[idx] !== item.target) layer.insertBefore(item.target, layer.children[idx] || null);
        });
        restoreTooltip();
      }

      update();
      chart.on('finished', update);

      // Using the mouse on a bar chart ends keyboard navigation.
      el.addEventListener('mousemove', function() {
        var active = document.activeElement;
        if (layer.contains(active) && !active.classList.contains('ro-data-target-point')) active.blur();
      });
    }"

  gsub(
    "__AXIS__",
    if (is.null(axis)) "null" else paste0("'", axis, "'"),
    js,
    fixed = TRUE
  )
}
