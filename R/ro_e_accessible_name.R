# Internal helpers ---------------------------------------------------------

#' Give the chart an accessible name
#'
#' Internal: called by [ro_e_standard()]. Makes the chart element a figure named
#' after the chart title and subtitle, so screen readers announce a chart with a
#' name instead of loose labels and values.
#'
#' The role is `figure`, not `img`: `img` hides everything inside, including the
#' bars and points and the legend buttons.
#'
#' The name is set again on every `finished` event, so it follows a title that
#' changes. Does nothing for charts without a title.
#'
#' Kept in its own function so it can be switched off or changed on its own.
#'
#' @param e An echarts4r object.
#'
#' @return The modified echarts4r object, with an [htmlwidgets::onRender()]
#' hook attached.
#'
#' @family echarts4r
#' @keywords internal
#' @importFrom htmlwidgets onRender
ro_e_accessible_name <- function(e) {
  onRender(
    e,
    "
  function(el) {
    var myChart = echarts.getInstanceByDom(el);
    if (!myChart) return;

    function setName() {
      var title = (myChart.getOption().title || [])[0] || {};
      var name = [title.text, title.subtext].filter(Boolean).join(', ');
      if (!name) return;
      el.setAttribute('role', 'figure');
      el.setAttribute('aria-label', name);
    }

    setName();
    myChart.on('finished', setName);
  }
  "
  )
}
