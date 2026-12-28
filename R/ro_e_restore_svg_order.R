#' Put moved SVG elements back before ECharts redraws
#'
#' Internal: called by [ro_e_standard()], before the functions that change the
#' reading order: [ro_e_announce_title_first()], [ro_e_sort_axis_labels()] and
#' [ro_e_group_axis_labels()]. ECharts updates the SVG starting from the order
#' it made itself. When it adds an element next to an axis title that was moved
#' to another group, the browser throws an error and the chart stays empty, for
#' example after switching all legend items off and on again.
#'
#' This remembers the order ECharts made and restores it right before every
#' redraw. The reading order functions run again on the `finished` event after
#' it. Does nothing with `renderer = "canvas"` (no SVG).
#'
#' @param e An echarts4r object.
#'
#' @return The modified echarts4r object, with an [htmlwidgets::onRender()]
#' hook attached.
#'
#' @family echarts4r
#' @keywords internal
#' @importFrom htmlwidgets onRender
ro_e_restore_svg_order <- function(e) {
  onRender(
    e,
    "
  function(el) {
    var myChart = echarts.getInstanceByDom(el);
    if (!myChart) return;
    var painter = myChart.getZr().painter;
    // Once per chart, also when Shiny renders it again.
    if (painter.type !== 'svg' || painter._roRestoresOrder) return;
    painter._roRestoresOrder = true;

    // The children of every SVG group, in the order ECharts made. Empty while
    // nothing has been moved since the last redraw.
    var order = null;

    function rememberOrder() {
      var svg = el.querySelector('svg');
      if (order || !svg) return;
      order = Array.prototype.map.call(svg.querySelectorAll('g'), function(g) {
        return { parent: g, children: Array.prototype.slice.call(g.childNodes) };
      });
    }

    function restoreOrder() {
      if (!order) return;
      order.forEach(function(group) {
        // Back to front, so the next sibling is always in place already.
        // Elements that didn't move are left alone.
        var next = null;
        for (var i = group.children.length - 1; i >= 0; i--) {
          var child = group.children[i];
          if (child.parentNode !== group.parent || child.nextSibling !== next) {
            group.parent.insertBefore(child, next);
          }
          next = child;
        }
      });
      order = null;
      // Empty now. ro_e_group_axis_labels() makes them again after the redraw.
      el.querySelectorAll('svg g[data-axis-label-group]').forEach(function(g) {
        g.parentNode.removeChild(g);
      });
    }

    var refresh = painter.refresh;
    painter.refresh = function() {
      restoreOrder();
      return refresh.apply(this, arguments);
    };

    rememberOrder();
    myChart.on('finished', rememberOrder);
  }
  "
  )
}
