#' Make screen readers announce the axes before the data
#'
#' Internal: called by [ro_e_standard()]. Even after
#' [ro_e_announce_title_first()] moves the title to the front and
#' [ro_e_sort_axis_labels()] fixes the order within each axis, the y-axis
#' name/labels, x-axis name/labels and the data are still interleaved,
#' because that is how ECharts groups them in the SVG DOM. This moves each
#' into its own SVG group right after the title, in reading order: y-axis
#' name, y-axis labels, x-axis name, x-axis labels - so a screen reader
#' announces the chart title, then both axes, before the data.
#'
#' ECharts restores its own element order whenever it redraws (legend toggle,
#' resize, and the resize [ro_e_theme()] does right after the first render), so
#' the move is re-applied on every `finished` event, not only once. Does nothing
#' for charts without a grid (e.g. pie charts), or with `renderer = "canvas"`
#' (no SVG).
#'
#' @param e An echarts4r object.
#'
#' @return The modified echarts4r object, with an [htmlwidgets::onRender()]
#' hook attached.
#'
#' @family echarts4r
#' @keywords internal
#' @importFrom htmlwidgets onRender
ro_e_group_axis_labels <- function(e) {
  onRender(
    e,
    "
  function(el) {
    var myChart = echarts.getInstanceByDom(el);
    if (!myChart) return;

    function getOrCreateGroup(root, markerValue) {
      var g = root.querySelector('g[data-axis-label-group=\"' + markerValue + '\"]');
      if (!g) {
        g = document.createElementNS('http://www.w3.org/2000/svg', 'g');
        g.setAttribute('data-axis-label-group', markerValue);
      }
      return g;
    }

    function groupAxisLabels() {
      var svg = el.querySelector('svg');
      if (!svg) return;
      var root = svg.querySelector('g');
      if (!root) return;

      var model = myChart.getModel();
      var grid = model.getComponent('grid', 0);
      var xAxisModel = model.getComponent('xAxis', 0);
      var yAxisModel = model.getComponent('yAxis', 0);
      if (!grid || !grid.coordinateSystem || !xAxisModel || !yAxisModel) return;

      var gridRect = grid.coordinateSystem.getRect();
      var xAxisExtent = xAxisModel.axis.getExtent();
      var svgRect = svg.getBoundingClientRect();
      var gridBottom = gridRect.y + gridRect.height;
      var axisLeft = Math.min(xAxisExtent[0], xAxisExtent[1]);
      var axisRight = Math.max(xAxisExtent[0], xAxisExtent[1]);
      var xAxisName = xAxisModel.get('name');
      var yAxisName = yAxisModel.get('name');

      // Exclude legend entries by name, rather than by position, since the
      // legend can sit close to the axis label area.
      var seriesNames = (myChart.getOption().series || [])
        .map(function(s) { return s.name; })
        .filter(Boolean);

      var allTexts = svg.querySelectorAll('text');

      var xAxisTitleNodes = Array.prototype.filter.call(allTexts, function(t) {
        return xAxisName && t.textContent === xAxisName;
      });
      var yAxisTitleNodes = Array.prototype.filter.call(allTexts, function(t) {
        return yAxisName && t.textContent === yAxisName;
      });

      function isAxisTitle(t) {
        return (xAxisName && t.textContent === xAxisName) ||
               (yAxisName && t.textContent === yAxisName);
      }

      var xAxisLabels = Array.prototype.filter.call(allTexts, function(t) {
        if (seriesNames.indexOf(t.textContent) !== -1 || isAxisTitle(t)) return false;
        var r = t.getBoundingClientRect();
        var relTop = r.top - svgRect.top;
        var relLeft = r.left - svgRect.left;
        return relTop >= gridBottom - 2 && relTop <= gridBottom + 40 &&
          relLeft >= axisLeft - 50 && relLeft <= axisRight + 50;
      });

      var yAxisLabels = Array.prototype.filter.call(allTexts, function(t) {
        if (seriesNames.indexOf(t.textContent) !== -1 || isAxisTitle(t)) return false;
        var r = t.getBoundingClientRect();
        var relTop = r.top - svgRect.top;
        var relLeft = r.left - svgRect.left;
        return relLeft < gridRect.x - 2 &&
          relTop >= gridRect.y - 10 && relTop <= gridBottom + 10;
      });

      // Don't assume ro_e_announce_title_first already ran (it may not have,
      // e.g. on a slower/deployed render) - re-locate and move the title
      // ourselves so it's always first, regardless of timing.
      var titleOption = myChart.getOption().title;
      var titleText = titleOption && titleOption[0] && titleOption[0].text;
      if (titleText) {
        var titleEl = null;
        svg.querySelectorAll('text').forEach(function(t) {
          if (t.textContent === titleText) titleEl = t;
        });
        if (titleEl) {
          var titleAncestor = titleEl;
          while (titleAncestor.parentNode && titleAncestor.parentNode !== root) {
            titleAncestor = titleAncestor.parentNode;
          }
          if (titleAncestor.parentNode === root && root.firstChild !== titleAncestor) {
            root.insertBefore(titleAncestor, root.firstChild);
          }
        }
      }

      var titleNode = root.firstChild;
      var insertionPoint = titleNode;

      var yTitleGroup = getOrCreateGroup(root, 'y-title');
      root.insertBefore(yTitleGroup, insertionPoint ? insertionPoint.nextSibling : root.firstChild);
      yAxisTitleNodes.forEach(function(t) { yTitleGroup.appendChild(t); });
      insertionPoint = yTitleGroup;

      var yLabelGroup = getOrCreateGroup(root, 'y-labels');
      root.insertBefore(yLabelGroup, insertionPoint.nextSibling);
      yAxisLabels.forEach(function(label) { yLabelGroup.appendChild(label); });
      insertionPoint = yLabelGroup;

      var xTitleGroup = getOrCreateGroup(root, 'x-title');
      root.insertBefore(xTitleGroup, insertionPoint.nextSibling);
      xAxisTitleNodes.forEach(function(t) { xTitleGroup.appendChild(t); });
      insertionPoint = xTitleGroup;

      var xLabelGroup = getOrCreateGroup(root, 'x-labels');
      root.insertBefore(xLabelGroup, insertionPoint.nextSibling);
      xAxisLabels.forEach(function(label) { xLabelGroup.appendChild(label); });
    }

    groupAxisLabels();
    myChart.on('finished', groupAxisLabels);
  }
  "
  )
}
