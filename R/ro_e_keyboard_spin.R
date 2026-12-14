#' SPIN keyboard navigation for a chart (approved code)
#'
#' @description
#' Adds the keyboard navigation of the SPIN eCharts templates that DiTo has
#' approved for accessibility. The JavaScript is the SPIN code unchanged: this
#' function only picks the right one for the chart type. Every bar or point
#' gets focus, with arrow keys to move between them and a tooltip on focus.
#'
#' It is an alternative to the ROvis keyboard model in [ro_e_standard()]. Do not
#' use both on the same chart: use `ro_e_standard(keyboard = "<chart>")` to swap
#' the model, or call this function on a chart styled with [ro_e_theme()].
#'
#' The SPIN code finds bars by their SVG shape, so the chart has to be built
#' like the matching SPIN template, with `renderer = "svg"` and an
#' [echarts4r::e_tooltip()].
#'
#' @param e An echarts4r object.
#' @param chart The SPIN chart type. One of `"bargraph"` (bar graph),
#'   `"barchart"` (horizontal bar chart), `"prpstbarchart"` (proportional
#'   stacked), `"stbarchart"` (stacked), `"colchart"` (column chart),
#'   `"grtrendline"` (grouped trendline), `"trendline"` or `"linechart"`.
#'
#' @return The modified echarts4r object, with an [htmlwidgets::onRender()]
#' hook attached.
#'
#' @family echarts4r
#' @export
ro_e_keyboard_spin <- function(e, chart = ro_e_keyboard_spin_charts()) {
  chart <- arg_match(chart, ro_e_keyboard_spin_charts())

  switch(
    chart,
    bargraph = ro_e_keyboard_nav_bargraph(e),
    barchart = ro_e_keyboard_nav_barchart(e),
    prpstbarchart = ro_e_keyboard_nav_prpstbarchart(e),
    stbarchart = ro_e_keyboard_nav_stbarchart(e),
    colchart = ro_e_keyboard_nav_colchart(e),
    grtrendline = ro_e_keyboard_nav_grtrendline(e),
    trendline = ro_e_keyboard_nav_trendline(e),
    linechart = ro_e_keyboard_nav_linechart(e)
  )
}

# The SPIN chart types that ro_e_keyboard_spin() knows.
ro_e_keyboard_spin_charts <- function() {
  c(
    "bargraph",
    "barchart",
    "prpstbarchart",
    "stbarchart",
    "colchart",
    "grtrendline",
    "trendline",
    "linechart"
  )
}
