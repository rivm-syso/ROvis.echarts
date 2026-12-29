# Internal helpers ---------------------------------------------------------

#' Keep the tooltip inside the visible part of a chart that scrolls sideways
#'
#' Internal: called by [ro_e_standard()]. On a small screen, or at high zoom, a
#' chart can sit in a container that scrolls sideways. ECharts then places the
#' tooltip inside the whole chart, also where the user can't see it. This places
#' it inside the visible part. A tooltip that is wider than the visible part
#' wraps its text.
#'
#' Only does something while the chart is wider than its container. Otherwise
#' ECharts places the tooltip itself, inside the chart (`confine = TRUE`, set by
#' [ro_e_theme()]). A `position` or `confine = FALSE` set by the user is kept.
#'
#' @param e An echarts4r object.
#'
#' @return The modified echarts4r object, with an [htmlwidgets::onRender()]
#' hook attached.
#'
#' @family echarts4r
#' @keywords internal
#' @importFrom htmlwidgets onRender
ro_e_tooltip_in_view <- function(e) {
  onRender(
    e,
    "
  function(el) {
    var chart = echarts.getInstanceByDom(el);
    if (!chart) return;

    // Left and right edge of the visible part, in chart pixels.
    function visiblePart() {
      var box = el.getBoundingClientRect();
      var left = Math.max(box.left, 0);
      var right = Math.min(box.right, document.documentElement.clientWidth);
      for (var p = el.parentElement; p && p !== document.body; p = p.parentElement) {
        if (window.getComputedStyle(p).overflowX === 'visible') continue;
        var view = p.getBoundingClientRect();
        left = Math.max(left, view.left);
        right = Math.min(right, view.right);
      }
      return { left: left - box.left, right: right - box.left, width: box.width };
    }

    function position(point, params, dom) {
      var view = visiblePart();
      dom.style.maxWidth = (view.right - view.left) + 'px';
      dom.style.boxSizing = 'border-box';
      dom.style.whiteSpace = 'normal';
      var width = dom.offsetWidth;
      var height = dom.offsetHeight;

      // Right of and below the point, or on the other side when it doesn't fit.
      var x = point[0] + 20;
      if (x + width > view.right) x = point[0] - 20 - width;
      var y = point[1] + 20;
      if (y + height > chart.getHeight()) y = point[1] - 20 - height;
      return [
        Math.max(view.left, Math.min(x, view.right - width)),
        Math.max(0, Math.min(y, chart.getHeight() - height))
      ];
    }

    var given = (chart.getOption().tooltip || [])[0] || {};
    if (given.position || given.confine === false) return;

    // Runs before ECharts shows the tooltip. Set on the component itself,
    // because setOption() would redraw the chart.
    function choosePosition() {
      var tooltip = chart.getModel() && chart.getModel().getComponent('tooltip');
      if (!tooltip) return;
      var view = visiblePart();
      tooltip.option.position = view.right - view.left < view.width - 1 ? position : null;
    }
    el.addEventListener('mousemove', choosePosition, true);
    el.addEventListener('focusin', choosePosition, true);
    el.addEventListener('focus', choosePosition, true);
  }
  "
  )
}
