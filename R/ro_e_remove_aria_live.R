# Internal helpers ---------------------------------------------------------

#' Remove Shiny's `aria-live` from the chart element
#'
#' Internal: called by [ro_e_standard()]. Shiny gives every output element
#' `aria-live="polite"`, the chart too. Screen readers then read out every
#' change inside the chart: every tooltip (also on mouse hover) and every
#' redraw. DiTo asked to remove it ("Overal aria-live attribuut verwijderen").
#'
#' Shiny only sets the attribute when it binds the output, which happens before
#' the chart is rendered, and it doesn't set it again afterwards. So removing it
#' once on render is enough. Outside Shiny the attribute isn't there and this
#' does nothing. The tooltip live region inside the chart
#' ([ro_e_tooltip_announce_js()]) is a child element and is not affected.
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
ro_e_remove_aria_live <- function(e) {
  onRender(
    e,
    "
  function(el) {
    el.removeAttribute('aria-live');
  }
  "
  )
}
