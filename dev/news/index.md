# Changelog

## ROvis.echarts (development version)

#### ✨ Added

- The
  [`ro_e_theme()`](https://rivm-syso.github.io/ROvis.echarts/dev/reference/ro_e_theme.md)
  legend is announced as a group named “Legenda” by screen readers. The
  legend buttons are now labelled with just the series name, without
  “Legenda:”
  ([\#61](https://github.com/rivm-syso/ROvis.echarts/issues/61)).
- [`ro_e_group_axis_labels()`](https://rivm-syso.github.io/ROvis.echarts/dev/reference/ro_e_group_axis_labels.md):
  groups the y-axis name/labels and x-axis name/labels into their own
  SVG groups right after the title, so screen readers announce the
  title, then both axes, before the data.

#### 🐛 Fixed

- [`ro_e_theme()`](https://rivm-syso.github.io/ROvis.echarts/dev/reference/ro_e_theme.md)
  keeps a value-axis label formatter set by the user, e.g. a percentage
  axis ([\#46](https://github.com/rivm-syso/ROvis.echarts/issues/46)).
- [`ro_e_theme()`](https://rivm-syso.github.io/ROvis.echarts/dev/reference/ro_e_theme.md)
  keeps a tooltip formatter set with `e_tooltip(formatter = ...)`
  ([\#45](https://github.com/rivm-syso/ROvis.echarts/issues/45)).
- The default tooltip header shows dates on a time axis and years as
  `2016` (not `2.016`), and no longer swaps header and value on
  horizontal bar charts
  ([\#23](https://github.com/rivm-syso/ROvis.echarts/issues/23)).
- The default axis tooltip no longer adds the axis name after each value
  (`Cases: 400`, not `Cases: 400 value`).
- [`ro_e_theme()`](https://rivm-syso.github.io/ROvis.echarts/dev/reference/ro_e_theme.md)
  no longer cuts off the x-axis name on a value x-axis, such as a
  scatter or horizontal bar chart
  ([\#70](https://github.com/rivm-syso/ROvis.echarts/issues/70)).
- [`ro_e_theme()`](https://rivm-syso.github.io/ROvis.echarts/dev/reference/ro_e_theme.md)
  no longer draws its HTML legend when the legend is turned off with
  `e_legend(show = FALSE)`
  ([\#60](https://github.com/rivm-syso/ROvis.echarts/issues/60)).
- The tooltip markers, legend icons, and emphasis border colors now use
  the chart’s actual resolved colors, so they stay correct when the user
  overrides the palette with
  [`e_color()`](https://echarts4r.john-coene.com/reference/e_color.html)
  ([\#78](https://github.com/rivm-syso/ROvis.echarts/issues/78)).

## ROvis.echarts 0.1.0

First release since `ROvis.echarts` was split out of the `ROvis`
monolith into its own package, and the repository moved from GitLab to
GitHub.

#### ✨ Added

- Moved the echarts4r functions from ROvis: `ro_e_theme`.
- [`ro_e_standard()`](https://rivm-syso.github.io/ROvis.echarts/dev/reference/ro_e_standard.md):
  applies
  [`ro_e_theme()`](https://rivm-syso.github.io/ROvis.echarts/dev/reference/ro_e_theme.md)
  plus all accessibility features. Recommended for every chart;
  [`ro_e_theme()`](https://rivm-syso.github.io/ROvis.echarts/dev/reference/ro_e_theme.md)
  stays available for styling only.
- The
  [`ro_e_theme()`](https://rivm-syso.github.io/ROvis.echarts/dev/reference/ro_e_theme.md)
  legend is keyboard accessible: Tab focuses items, Enter/Space toggles
  a series, and screen readers announce each item as a button with its
  on/off state.
- Arrow-key navigation reads the tooltip out to screen readers (via a
  hidden `aria-live` region), so screen reader users hear the values,
  not only sighted keyboard users.
- [`ro_e_standard()`](https://rivm-syso.github.io/ROvis.echarts/dev/reference/ro_e_standard.md)
  makes screen readers announce the chart title first and the axis
  labels in axis order, also on time axes (SVG renderer only).

#### 🛠️ Changed

- Migrated the repository from GitLab to GitHub
  (`rivm-syso/ROvis.echarts`).

#### 🐛 Fixed

#### ⚰️ Deprecated

- [`ro_e_keyboard_nav()`](https://rivm-syso.github.io/ROvis.echarts/dev/reference/ro_e_keyboard_nav.md)
  is now internal and called by
  [`ro_e_standard()`](https://rivm-syso.github.io/ROvis.echarts/dev/reference/ro_e_standard.md).
  Its `series_keys` argument (letter keys to toggle series) is removed
  in favour of the keyboard-accessible legend.
