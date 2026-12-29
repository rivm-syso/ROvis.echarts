data_gender <- data.frame(
  sex = c("Women", "Men"),
  value = c(120, 95)
)

bar_chart <- function(palette = "gender_con") {
  data_gender |>
    dplyr::group_by(sex) |>
    echarts4r::e_charts(sex) |>
    echarts4r::e_bar(value) |>
    ro_e_theme(palette = palette)
}

test_that("ro_e_build_onrender_js bakes in colors, series names and legend markup", {
  js <- ro_e_build_onrender_js(
    colors = c("#aa0000", "#0000aa"),
    series_names = c("Alpha", "Beta"),
    font_family = "Verdana",
    name_color = "#154273"
  )
  expect_match(js, "#aa0000")
  expect_match(js, "Alpha")
  expect_match(js, "ro-legend-container")
  expect_match(js, "legendselectchanged")
})

test_that("ro_e_build_onrender_js includes legend accessibility by default", {
  js <- ro_e_build_onrender_js(
    colors = c("#aa0000", "#0000aa"),
    series_names = c("Alpha", "Beta"),
    font_family = "Verdana",
    name_color = "#154273"
  )
  expect_match(js, "ro_e_legend_a11y_js()", fixed = TRUE)
  expect_no_match(js, "__LEGEND_A11Y__", fixed = TRUE)
})

test_that("ro_e_build_onrender_js can leave legend accessibility out", {
  js <- ro_e_build_onrender_js(
    colors = c("#aa0000", "#0000aa"),
    series_names = c("Alpha", "Beta"),
    font_family = "Verdana",
    name_color = "#154273",
    legend_a11y = FALSE
  )
  expect_no_match(js, "ro_e_legend_a11y_js()", fixed = TRUE)
  expect_no_match(js, "__LEGEND_A11Y__", fixed = TRUE)
})

test_that("ro_e_theme respects e_legend(show = FALSE)", {
  render_js <- function(e) {
    paste(unlist(lapply(e$jsHooks$render, `[[`, "code")), collapse = "\n")
  }
  two_series <- data_gender |>
    dplyr::group_by(sex) |>
    echarts4r::e_charts(sex) |>
    echarts4r::e_bar(value)

  expect_match(
    render_js(ro_e_theme(two_series)),
    "var showLegend = true;",
    fixed = TRUE
  )
  expect_match(
    render_js(ro_e_theme(echarts4r::e_legend(two_series, show = FALSE))),
    "var showLegend = false;",
    fixed = TRUE
  )
})

test_that("ro_e_build_onrender_js keeps a user's axis label formatter (#46)", {
  js <- ro_e_build_onrender_js("#aa0000", "Alpha", "Verdana", "#154273")
  expect_match(
    js,
    "var userFmt = a.axisLabel && a.axisLabel.formatter;",
    fixed = TRUE
  )
})

test_that("ro_e_build_onrender_js keeps a user's tooltip formatter (#45)", {
  js <- ro_e_build_onrender_js("#aa0000", "Alpha", "Verdana", "#154273")
  expect_match(
    js,
    "tooltip: userTooltipFmt ? {} : { formatter: tooltipFormatter }",
    fixed = TRUE
  )
})

test_that("ro_e_build_onrender_js formats the tooltip header by axis type (#23)", {
  js <- ro_e_build_onrender_js("#aa0000", "Alpha", "Verdana", "#154273")
  expect_match(js, "toLocaleDateString('nl-NL'", fixed = TRUE)
  expect_match(js, "var catIsY", fixed = TRUE)
  expect_null(
    ro_e_theme_list("categorical", "Verdana")$tooltip$axisPointer$axis
  )
})

test_that("ro_e_build_onrender_js leaves missing values out of the tooltip (#87)", {
  js <- ro_e_build_onrender_js("#aa0000", "Alpha", "Verdana", "#154273")
  expect_match(js, "var isMissing", fixed = TRUE)
  # The value itself is checked, not p.value: on a time axis p.value is [x, y].
  expect_match(js, "if (isMissing(v)) return;", fixed = TRUE)
  expect_match(js, "if (!isMissing(v)) {", fixed = TRUE)
  expect_no_match(js, "if (p.value == null", fixed = TRUE)
})

test_that("ro_e_build_onrender_js right-aligns the value x-axis name to the plot area", {
  js <- ro_e_build_onrender_js(
    colors = c("#aa0000", "#0000aa"),
    series_names = c("Alpha", "Beta"),
    font_family = "Verdana",
    name_color = "#154273"
  )
  expect_match(
    js,
    "right: chart.getWidth() - (rect.x + rect.width)",
    fixed = TRUE
  )
  expect_no_match(js, "left: rect.x + rect.width", fixed = TRUE)
})

test_that("ro_e_build_onrender_js places the value x-axis name below the actual plot area (#64)", {
  js <- ro_e_build_onrender_js(
    colors = c("#aa0000", "#0000aa"),
    series_names = c("Alpha", "Beta"),
    font_family = "Verdana",
    name_color = "#154273"
  )
  expect_match(js, "xNameGraphic(rect, chartH - gridBottom + 25)", fixed = TRUE)
  expect_match(js, "xNameGraphic(rect, plotEnd + 25)", fixed = TRUE)
  expect_no_match(js, "rect.y + targetGridH + 25", fixed = TRUE)
})

test_that("ro_e_build_onrender_js gives switched-off legend items enough contrast (#59)", {
  js <- ro_e_build_onrender_js("#aa0000", "Alpha", "Verdana", "#154273")
  expect_match(
    js,
    "color:#767676;font-weight:normal;text-decoration:none",
    fixed = TRUE
  )
  expect_match(js, "item.style.border = '1px dashed #767676'", fixed = TRUE)
  expect_match(js, "icon.style.backgroundColor = '#cccccc'", fixed = TRUE)
  expect_no_match(js, "#c8c8c8", fixed = TRUE)
  expect_no_match(js, "style.opacity = '0.4'", fixed = TRUE)
})

test_that("ro_e_build_onrender_js redoes the layout when the page resizes but el doesn't (#62)", {
  js <- ro_e_build_onrender_js(
    colors = c("#aa0000", "#0000aa"),
    series_names = c("Alpha", "Beta"),
    font_family = "Verdana",
    name_color = "#154273"
  )
  expect_match(js, "window.addEventListener('resize'", fixed = TRUE)
  expect_match(js, "current.getWidth() !== el.offsetWidth", fixed = TRUE)
  expect_match(js, "if (!el._roWindowResize)", fixed = TRUE)
  expect_match(
    js,
    "chart.resize({ width: 'auto', height: 'auto' })",
    fixed = TRUE
  )
})

test_that("the hover border follows each data point with colorBy = \"data\"", {
  e <- data_gender |>
    echarts4r::e_charts(sex) |>
    echarts4r::e_bar(value, colorBy = "data") |>
    ro_e_theme(palette = "gender_con")

  expect_equal(e$x$opts$series[[1]]$colorBy, "data")
  js <- as.character(e$jsHooks$render[[1]]$code)
  expect_match(js, "s.colorBy !== 'data'", fixed = TRUE)
  expect_match(js, "getItemVisual(di, 'style')", fixed = TRUE)
})
