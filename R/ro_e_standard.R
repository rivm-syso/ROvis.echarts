# Public function ----------------------------------------------------------

#' Apply the RO style and accessibility features to an echarts4r chart
#'
#' @description
#' `ro_e_standard()` is the recommended way to finish an echarts4r chart. It
#' applies the RO visual style with [ro_e_theme()] and adds all accessibility
#' features on top. Use [ro_e_theme()] instead only when you need the styling
#' without the extra accessibility features, for example for a chart type that
#' `ro_e_standard()` does not cover.
#'
#' @section Accessibility features:
#' * **Legend**: Tab focuses legend items, Enter or Space toggles a series.
#'   Screen readers announce each item as a button with its on/off state. This
#'   is part of the legend that [ro_e_theme()] draws, so it is there with
#'   [ro_e_theme()] too.
#' * **Tab** goes to the first bar or point, the next Tab to the legend.
#'   Screen readers read out the category, series and value of the bar or point
#'   that has focus, and its tooltip shows.
#' * **Arrow keys** move focus to the next or previous bar or point, one series
#'   after the other: left/right on line and column charts, up/down on
#'   horizontal bar charts made with [echarts4r::e_flip_coords()]. Set them
#'   explicitly with `axis`.
#'   The other two arrow keys go to the same category in the previous or next
#'   series, e.g. from women aged 0-9 to men aged 0-9. Series switched off in the
#'   legend are skipped.
#'   Other chart types, such as a heatmap or map, work the same way with all
#'   four arrow keys.
#' * **Escape** hides the tooltip and removes focus, except on bars.
#' * **Tooltip in view**: on a small screen or at high zoom, the tooltip stays
#'   inside the visible part of the chart.
#' * **Chart name**: screen readers announce the chart as a figure, named after
#'   its title and subtitle.
#' * **Title first**: screen readers announce the chart title before the axes
#'   and data. Needs `renderer = "svg"` (the default).
#' * **Axis label order**: screen readers announce axis labels in axis order
#'   (left to right on the x-axis, bottom to top on the y-axis), also on time
#'   axes where ECharts draws the year label last. Needs `renderer = "svg"`.
#' * **No `aria-live` on the chart in Shiny**: Shiny marks every output as a
#'   live region, so screen readers would read out every tooltip, also on mouse
#'   hover. `ro_e_standard()` removes that from the chart element.
#'
#' @inheritParams ro_e_theme
#' @param axis Character. Arrow keys that move along a series: `"horizontal"`
#' (left/right), `"vertical"` (up/down), or `"both"`. On line and bar charts, the
#' pair you don't choose switches between series. With `"both"`, all four keys
#' move along the series, so you can't switch between series. Default `NULL`
#' picks the keys per chart type, see Accessibility features.
#'
#' @return The modified echarts4r object.
#'
#' @seealso
#' * [ro_e_theme()] for the styling only.
#' * [ROvis.utils::ro_color_palette()] to inspect the available palettes.
#'
#' @examples
#' \dontrun{
#' library(echarts4r)
#'
#' data.frame(
#'   week = factor(rep(1:5, 2)),
#'   sex = rep(c("Women", "Men"), each = 5),
#'   n = c(12, 15, 11, 18, 20, 10, 13, 14, 16, 17)
#' ) |>
#'   dplyr::group_by(sex) |>
#'   e_charts(week) |>
#'   e_line(n) |>
#'   e_tooltip(trigger = "axis") |>
#'   ro_e_standard(palette = "gender_con")
#' }
#'
#' @family echarts4r
#' @export
ro_e_standard <- function(
  e,
  palette = "categorical",
  fixed_aspect = TRUE,
  font = NULL,
  renderer = "svg",
  axis = NULL,
  min_width = NULL
) {
  if (identical(renderer, "canvas")) {
    cli_warn(c(
      "!" = "The screen reader fixes in {.fn ro_e_standard} need {.code renderer = \"svg\"}.",
      "i" = "With {.code renderer = \"canvas\"} they are skipped."
    ))
  }

  e |>
    ro_e_theme(
      palette = palette,
      fixed_aspect = fixed_aspect,
      font = font,
      renderer = renderer,
      min_width = min_width
    ) |>
    ro_e_data_targets(axis = axis) |>
    ro_e_tooltip_in_view() |>
    ro_e_accessible_name() |>
    ro_e_restore_svg_order() |>
    ro_e_announce_title_first() |>
    ro_e_sort_axis_labels() |>
    ro_e_group_axis_labels() |>
    ro_e_remove_aria_live()
}
