# Internal helpers ---------------------------------------------------------

#' Make every bar and point reachable by keyboard
#'
#' Internal. Every bar or point becomes a focusable element that screen readers
#' read out when it gets focus.
#'
#' What the user gets:
#' - Tab goes to the first bar or point, the next Tab to the legend.
#' - Arrow keys move focus to the next or previous bar or point, one series
#'   after the other: left/right on lines and vertical bars, up/down on
#'   horizontal bars (up is next), all four on dots. Series switched off in the
#'   legend are skipped.
#' - On lines and bars, the other two arrow keys go to the same category in the
#'   previous or next series: up/down on lines and vertical bars, left/right on
#'   horizontal bars. A series without a value there is skipped.
#' - Focus on a bar shows a tooltip with the value of that bar. Focus on a line
#'   point or dot shows the tooltip of the chart. A line point also gets a ring in
#'   its colour, because the line itself doesn't show where the point is.
#' - A line through dots (e.g. a moving average) has no stops of its own when the
#'   chart has a grouped tooltip: the text of each dot then includes the line.
#' - Enter and Space show the tooltip of a bar again.
#' - Escape on a line point or dot hides the tooltip and removes focus.
#' - When focus leaves a bar or point, the axis line and highlight go too.
#' - Any other chart type (e.g. a heatmap, boxplot or map) gets the same
#'   navigation by default: one stop per item, all four arrow keys, and a tooltip
#'   with the values of that item. Error bars only get stops when there is nothing
#'   else in the chart.
#' - Moving the mouse over the chart removes focus from a bar.
#'
#' @param e An echarts4r object.
#' @param axis Character. Arrow keys that move along a series: `"horizontal"`
#' (left/right), `"vertical"` (up/down) or `"both"`. On lines and bars, the pair
#' you don't choose switches between series. With `"both"`, all four keys move
#' along the series, so you can't switch between series. Default `NULL` picks
#' the keys per series type, see above.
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
          '.ro-data-target-ring:focus { background: #ffffff; border: 2px solid var(--ro-target-color); }';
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

      // The box around whatever ECharts drew for an item, for any chart type.
      function getShapeBox(shape) {
        if (!shape) return null;
        var rect = shape.getBoundingRect().clone();
        var transform = shape.getComputedTransform();
        if (transform) rect.applyTransform(transform);
        if (!isFinite(rect.x + rect.y + rect.width + rect.height)) return null;
        return { x: rect.x, y: rect.y, width: rect.width, height: rect.height };
      }

      function isCartesian(series) {
        return !!series.coordinateSystem && series.coordinateSystem.type === 'cartesian2d';
      }

      // Position of a bar or point, or null when ECharts doesn't draw it.
      function getBox(data, i, type) {
        if (type === 'other') return getShapeBox(data.getItemGraphicEl(i));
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

      // Data index per value on the base axis (category or date), per series.
      var indexCache = {};
      function baseIndex(series) {
        if (!indexCache[series.id]) {
          var data = series.getData();
          var dim = data.mapDimension(series.getBaseAxis().dim);
          var map = new Map();
          for (var i = 0; i < data.count(); i++) map.set(data.get(dim, i), i);
          indexCache[series.id] = map;
        }
        return indexCache[series.id];
      }

      // Category name or date of an item. Not the position on the axis: that can
      // differ between two axes.
      function getCategory(series, data, i) {
        var axis = series.getBaseAxis();
        var value = data.get(data.mapDimension(axis.dim), i);
        return axis.type === 'category' ? axis.model.getCategories()[value] : value;
      }

      function isAxisTooltip() {
        var tooltip = chart.getModel().getComponent('tooltip');
        return !!tooltip && tooltip.get('trigger') === 'axis';
      }

      // What ECharts passes to a tooltip formatter for one item.
      function getParams(series, data, i, isAxis) {
        var params = series.getDataParams(i);
        params.marker = echarts.format.getTooltipMarker(params.color);
        if (!isAxis) return params;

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
        return params;
      }

      // The same, for every series with a value at the same place on the axis.
      function getGroupParams(series, data, i) {
        var axis = series.getBaseAxis();
        var value = data.get(data.mapDimension(axis.dim), i);
        var all = [];
        chart.getModel().eachSeries(function(other) {
          if (!other.coordinateSystem || other.coordinateSystem.type !== 'cartesian2d') return;
          if (other.getBaseAxis() !== axis) return;
          var idx = baseIndex(other).get(value);
          if (idx !== undefined) all.push(getParams(other, other.getData(), idx, true));
        });
        return all;
      }

      function runFormatter(formatter, params) {
        var html;
        try {
          if (typeof formatter === 'function') html = formatter(params, '', function() {});
          if (typeof formatter === 'string') html = echarts.format.formatTpl(formatter, params, true);
        } catch (err) {
          return '';
        }
        if (html instanceof Element) html = html.outerHTML;
        return typeof html === 'string' ? html : '';
      }

      // The tooltip content for one item, from the tooltip formatter of the chart.
      // Dots get the whole tooltip: the line drawn through them has no stops of
      // its own (see isCoveredByDots()).
      function tooltipHtml(series, data, i) {
        var tooltip = chart.getModel().getComponent('tooltip');
        var isAxis = isAxisTooltip() && isCartesian(series);
        var single = getParams(series, data, i, isAxis);
        var html = '';

        if (isAxis) {
          var formatter = tooltip.get('formatter');
          if (series.subType !== 'scatter') html = runFormatter(formatter, [single]);
          // A formatter written for several series can fail on one.
          if (!html) html = runFormatter(formatter, getGroupParams(series, data, i));
        } else {
          html = runFormatter(
            data.getItemModel(i).get(['tooltip', 'formatter']) || (tooltip && tooltip.get('formatter')),
            single
          );
        }
        if (html) return html;

        var v = Array.isArray(single.value) ? single.value[single.value.length - 1] : single.value;
        return echarts.format.encodeHTML(single.name) + '<br>' +
          echarts.format.encodeHTML(single.seriesName) + ': ' + echarts.format.encodeHTML(String(v));
      }

      // A line through dots, e.g. a moving average. With a grouped tooltip the
      // dots already give its values, so its points need no stops of their own.
      function isCoveredByDots(series) {
        if (series.subType !== 'line' || !isAxisTooltip()) return false;
        var covered = false;
        chart.getModel().eachSeries(function(other) {
          if (covered || other.subType !== 'scatter' || !other.coordinateSystem) return;
          if (other.coordinateSystem.type !== 'cartesian2d' || other.getBaseAxis() !== series.getBaseAxis()) return;
          var dots = baseIndex(other);
          covered = Array.from(baseIndex(series).keys()).every(function(v) { return dots.has(v); });
        });
        return covered;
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
        if (item.type === 'bar' || item.type === 'other') {
          var isBar = item.type === 'bar';
          chart.dispatchAction({
            type: 'showTip',
            x: item.box.x + item.box.width / (isBar ? 1 : 2),
            y: item.box.y + (isBar ? 0 : item.box.height / 2),
            tooltip: { formatter: function() { return item.html; } }
          });
        } else {
          chart.dispatchAction({
            type: 'showTip', seriesIndex: item.seriesIndex, dataIndex: item.dataIndex
          });
        }
      }

      function hideTooltip() {
        chart.dispatchAction({ type: 'hideTip' });
        // hideTip leaves the axis line and the highlighted points.
        chart.dispatchAction({ type: 'updateAxisPointer', currTrigger: 'leave' });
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
          if (!item || (item.type !== 'bar' && item.type !== 'other') || !tip) return;
          if (htmlToText(tip.innerHTML) !== item.target.getAttribute('aria-label')) showTooltip(item);
        }, 50);
      }

      // On a narrow screen the chart sits in a container that scrolls sideways.
      // Bring the bar or point into view, before the tooltip gets its place.
      function scrollIntoView(item) {
        item.target.scrollIntoView({ block: 'nearest', inline: 'nearest' });

        // A bar can be wider than the screen: show the end, next to the tooltip.
        var parent = el.parentElement;
        while (parent && parent !== document.body) {
          var overflowX = window.getComputedStyle(parent).overflowX;
          if (overflowX === 'auto' || overflowX === 'scroll') break;
          parent = parent.parentElement;
        }
        if (!parent || parent === document.body) return;
        var end = item.target.getBoundingClientRect().right;
        var right = Math.min(parent.getBoundingClientRect().right, window.innerWidth);
        if (end > right) parent.scrollLeft += end - right + 20;
      }

      // Keyboard -----------------------------------------------------------

      function getDirection(item) {
        if (axisArg) return axisArg;
        if (item.type === 'line') return 'horizontal';
        if (item.type === 'bar') return item.horizontal ? 'vertical' : 'horizontal';
        return 'both';
      }

      // 1 for next, -1 for previous, 0 when the key does nothing here.
      function getStep(key, item) {
        var dir = getDirection(item);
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

      function isGrouped(item) {
        return item.type === 'bar' || item.type === 'line';
      }

      // The other arrow pair goes to another group (series): 1, -1 or 0 as above.
      function getGroupStep(key, item) {
        var dir = getDirection(item);
        if (!isGrouped(item) || dir === 'both') return 0;
        var hasOther = items.some(function(d) {
          return isGrouped(d) && d.seriesIndex !== item.seriesIndex;
        });
        if (!hasOther) return 0;
        if (key === (dir === 'horizontal' ? 'ArrowDown' : 'ArrowRight')) return 1;
        if (key === (dir === 'horizontal' ? 'ArrowUp' : 'ArrowLeft')) return -1;
        return 0;
      }

      // The same category in the nearest group that has a value there.
      function findInOtherGroup(item, step) {
        for (var i = items.indexOf(item) + step; items[i]; i += step) {
          var other = items[i];
          if (isGrouped(other) && other.seriesIndex !== item.seriesIndex &&
            other.category === item.category) return other;
        }
        return null;
      }

      function addTarget(item) {
        var target = document.createElement('div');
        var isPoint = item.type === 'line' || item.type === 'scatter';
        target.className = 'ro-data-target' + (isPoint ? ' ro-data-target-point' : '') +
          (item.type === 'line' ? ' ro-data-target-ring' : '');
        target.setAttribute('role', 'img');
        item.target = target;

        target.addEventListener('focus', function() {
          scrollIntoView(item);
          showTooltip(item);
        });
        target.addEventListener('blur', hideTooltip);
        target.addEventListener('keydown', function(ev) {
          var step = getStep(ev.key, item);
          var groupStep = getGroupStep(ev.key, item);
          if (step || groupStep) {
            var next = step ? items[items.indexOf(item) + step] : findInOtherGroup(item, groupStep);
            if (next) next.target.focus();
          } else if ((item.type === 'bar' || item.type === 'other') && (ev.key === 'Enter' || ev.key === ' ')) {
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

      function addItems(series, type, previous, visible) {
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
          if (isGrouped(item)) item.category = getCategory(series, data, i);

          var params = series.getDataParams(i);
          var state = JSON.stringify([
            box, series.name, params.name, params.value, type === 'scatter' ? visible : null
          ]);
          if (state !== item.state) {
            var style = data.getItemVisual(i, 'style') || {};
            item.state = state;
            item.box = box;
            item.html = tooltipHtml(series, data, i);
            item.target.setAttribute('aria-label', htmlToText(item.html));
            item.target.style.left = box.x + 'px';
            item.target.style.top = box.y + 'px';
            item.target.style.width = box.width + 'px';
            item.target.style.height = box.height + 'px';
            item.target.style.setProperty('--ro-target-color', style.stroke || style.fill);
            // Keep the tooltip with the bar or point when the chart moves.
            if (document.activeElement === item.target) showTooltip(item);
          }
          byKey[key] = item;
          items.push(item);
        }
      }

      function update() {
        var previous = byKey;
        items = [];
        byKey = {};
        indexCache = {};
        // The text of a dot includes other series, so it changes with the legend.
        var visible = [];
        chart.getModel().eachSeries(function(series) { visible.push(series.name); });

        // eachSeries() skips series that are switched off in the legend.
        chart.getModel().eachSeries(function(series) {
          if (isCoveredByDots(series) || series.subType === 'custom') return;
          var type = series.subType === 'effectScatter' ? 'scatter' : series.subType;
          var known = isCartesian(series) && ['bar', 'line', 'scatter'].indexOf(type) !== -1;
          addItems(series, known ? type : 'other', previous, visible);
        });

        // Custom series are mostly extras on top of the data, such as error bars.
        // They only get stops when there is nothing else in the chart.
        if (!items.length) {
          chart.getModel().eachSeries(function(series) {
            if (series.subType === 'custom') addItems(series, 'other', previous, visible);
          });
        }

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
      // A chart with an endless animation never finishes, so also check now and
      // then while it is drawing.
      var drawTimer = null;
      chart.on('rendered', function() {
        if (drawTimer) return;
        drawTimer = setTimeout(function() {
          drawTimer = null;
          if (!chart.isDisposed()) update();
        }, 500);
      });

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
