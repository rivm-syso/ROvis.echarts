# Internal helpers ---------------------------------------------------------

#' Give a chart a minimum width with horizontal scroll
#'
#' Internal: called by [ro_e_theme()]. On a small screen or at high zoom the
#' axis labels of a shrinking chart overlap. This keeps the chart at least
#' `min_width` pixels wide and puts it in a container that scrolls sideways.
#'
#' The container is added around the chart element in the browser, because an
#' echarts4r object has to stay an htmlwidget. It is added once, also when Shiny
#' renders the chart again.
#'
#' Attach this after the layout hook of [ro_e_theme()]. That hook then sees the
#' chart get wider and redoes its layout, also after Shiny has resized the chart
#' for the new width. The other way around, Shiny's resize comes last and the
#' legend overlaps the chart.
#'
#' @param e An echarts4r object.
#' @param min_width Minimum width in pixels, or `NULL` for no minimum.
#'
#' @return The modified echarts4r object, with an [htmlwidgets::onRender()]
#' hook attached. Unchanged when `min_width` is `NULL`.
#'
#' @family echarts4r
#' @keywords internal
#' @importFrom htmlwidgets onRender
ro_e_min_width <- function(e, min_width = NULL) {
  if (is.null(min_width)) {
    return(e)
  }

  onRender(
    e,
    "
  function(el, x, minWidth) {
    var scroller = el.parentNode;
    if (!scroller.classList.contains('ro-scroll-container')) {
      scroller = document.createElement('div');
      scroller.className = 'ro-scroll-container';
      scroller.style.cssText = 'overflow-x:auto;width:100%;';
      // A height in % refers to the parent, so the container has to pass it on.
      if (/%$/.test(el.style.height)) scroller.style.height = el.style.height;
      // Likewise for a chart that fills its parent, e.g. a bslib card. Only when
      // that parent is a fill container. Elsewhere the chart would stretch to the
      // height of the page, with the legend far below the plot.
      if (el.classList.contains('html-fill-item') &&
          el.parentNode.classList.contains('html-fill-container')) {
        scroller.classList.add('html-fill-item', 'html-fill-container');
      }
      el.parentNode.insertBefore(scroller, el);
      scroller.appendChild(el);
    }
    el.style.minWidth = minWidth + 'px';
  }
  ",
    data = min_width
  )
}
