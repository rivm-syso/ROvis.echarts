# ROvis.echarts (development version)

### :sparkles: Added

- `ro_e_standard()` removes Shiny's `aria-live` from the chart element, so screen readers no
  longer read out every tooltip and redraw (#56).
- `ro_e_standard()` gives the chart an accessible name: screen readers announce it as a figure,
  named after its title and subtitle (#34).
- The `ro_e_theme()` legend is announced as a group named "Legenda" by screen readers. The
  legend buttons are now labelled with just the series name, without "Legenda: " (#61).
- `ro_e_theme()` and `ro_e_standard()` get a `min_width` argument, e.g. `min_width = 766`. On a
  narrower screen the chart keeps that width and scrolls sideways, instead of shrinking until
  the axis labels overlap (#62).
- `ro_e_group_axis_labels()`: groups the y-axis name/labels and x-axis name/labels into their
  own SVG groups right after the title, so screen readers announce the title, then both axes,
  before the data.
  
### :hammer_and_wrench: Changed

- Keyboard navigation in `ro_e_standard()` moves focus between the bars and points themselves,
  instead of moving a tooltip while the chart has focus. Tab goes to the first bar or point and
  the arrow keys to the next one, through all series. Other chart types, such as a heatmap or
  map, get the same navigation by default. Screen readers read out the bar or point
  that has focus, so the hidden `aria-live` region is gone (#55).
- The bar or point that has focus gets a visible outline (#52). Escape hides the tooltip and
  removes focus, except on bars (#49).
- The `axis` argument of `ro_e_standard()` now sets which arrow keys move between bars and
  points (#55).
- The other two arrow keys go to the same category in the previous or next series: up and down
  on line and column charts, left and right on horizontal bar charts (#84).

### :bug: Fixed

- A dot that has keyboard focus stays visible and only gets the focus outline. The white circle
  with a ring is now only for points on a line (#90).
- When keyboard focus leaves a line chart or a chart with dots, with Tab or Escape, the axis line
  and the highlighted point disappear together with the tooltip (#91).
- The tooltip stays on screen at 200% zoom and on a phone: inside the chart with `ro_e_theme()`,
  and inside the visible part of a chart that scrolls sideways with `ro_e_standard()` (#48).
- `ro_e_theme()` keeps a value-axis label formatter set by the user, e.g. a percentage axis (#46).
- `ro_e_theme()` keeps a tooltip formatter set with `e_tooltip(formatter = ...)` (#45).
- The default tooltip header shows dates on a time axis and years as `2016` (not `2.016`), and
  no longer swaps header and value on horizontal bar charts (#23).
- The default axis tooltip no longer adds the axis name after each value (`Cases: 400`, not
  `Cases: 400 value`).
- `ro_e_theme()` no longer cuts off the x-axis name on a value x-axis, such as a scatter
  or horizontal bar chart (#70).
- `ro_e_theme()` keeps the x-axis name of a horizontal bar chart visible on narrow charts,
  such as at 200% zoom (#64).
- With a color per category (`e_bar(n, colorBy = "data")`), the border of a hovered bar has
  the color of that bar, not the first palette color (#63).
- `ro_e_theme()` no longer draws its HTML legend when the legend is turned off with
  `e_legend(show = FALSE)` (#60).
- The tooltip markers, legend icons, and emphasis border colors now use the chart's
  actual resolved colors, so they stay correct when the user overrides the palette
  with `e_color()` (#78).
- A switched-off legend item has enough contrast: grey `#767676` text (4.5:1 on white),
  a dashed border in the same grey, and a light grey block instead of a faded colour (#59).
- The default tooltip no longer shows `0` for a series without a value at that point, such
  as the first days of a 7-day average on a time axis. That series is left out (#87).
- `ro_e_standard()` shows the data again when you switch all legend items off and then on. Charts
  with an axis title stayed empty (#94).

# ROvis.echarts 0.1.0

First release since `ROvis.echarts` was split out of the `ROvis` monolith into its own
package, and the repository moved from GitLab to GitHub.

### :sparkles: Added

- Moved the echarts4r functions from ROvis: `ro_e_theme`.
- `ro_e_standard()`: applies `ro_e_theme()` plus all accessibility features. Recommended
  for every chart; `ro_e_theme()` stays available for styling only.
- The `ro_e_theme()` legend is keyboard accessible: Tab focuses items, Enter/Space toggles a
  series, and screen readers announce each item as a button with its on/off state.
- Arrow-key navigation reads the tooltip out to screen readers (via a hidden `aria-live`
  region), so screen reader users hear the values, not only sighted keyboard users.
- `ro_e_standard()` makes screen readers announce the chart title first and the axis
  labels in axis order, also on time axes (SVG renderer only).

### :hammer_and_wrench: Changed

- Migrated the repository from GitLab to GitHub (`rivm-syso/ROvis.echarts`).

### :bug: Fixed 

### :coffin: Deprecated

- `ro_e_keyboard_nav()` is now internal and called by `ro_e_standard()`. Its `series_keys`
  argument (letter keys to toggle series) is removed in favour of the keyboard-accessible
  legend.
