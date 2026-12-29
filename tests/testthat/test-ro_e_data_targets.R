column_chart <- function() {
  data.frame(
    age = rep(c("0-9", "10-19"), 2),
    sex = rep(c("Women", "Men"), each = 2),
    n = c(12, 15, 10, 13)
  ) |>
    dplyr::group_by(sex) |>
    echarts4r::e_charts(age) |>
    echarts4r::e_bar(n) |>
    echarts4r::e_tooltip(trigger = "axis")
}

test_that("ro_e_data_targets returns an echarts4r object", {
  result <- column_chart() |>
    ro_e_data_targets()

  expect_s3_class(result, "echarts4r")
  expect_s3_class(result, "htmlwidget")
})

test_that("ro_e_data_targets errors on invalid axis value", {
  expect_error(
    column_chart() |> ro_e_data_targets(axis = "diagonal"),
    "diagonal"
  )
})

test_that("ro_e_data_targets passes the axis choice on to the JavaScript", {
  expect_match(ro_e_data_targets_js(), "var axisArg = null;", fixed = TRUE)
  expect_match(
    ro_e_data_targets_js("both"),
    "var axisArg = 'both';",
    fixed = TRUE
  )
  expect_no_match(ro_e_data_targets_js(), "__AXIS__", fixed = TRUE)
})

test_that("ro_e_data_targets labels every item and uses no live region", {
  js <- ro_e_data_targets_js()

  expect_match(js, "setAttribute('role', 'img')", fixed = TRUE)
  expect_match(js, "setAttribute('aria-label'", fixed = TRUE)
  expect_no_match(js, "aria-live", fixed = TRUE)
})

test_that("ro_e_data_targets has a default for other chart types", {
  js <- ro_e_data_targets_js()

  expect_match(js, "getItemGraphicEl", fixed = TRUE)
  expect_match(js, "known ? type : 'other'", fixed = TRUE)
})

test_that("ro_e_data_targets only draws the ring on line points", {
  js <- ro_e_data_targets_js()

  expect_match(
    js,
    "item.type === 'line' ? ' ro-data-target-ring' : ''",
    fixed = TRUE
  )
  expect_match(js, ".ro-data-target-ring:focus { background", fixed = TRUE)
})

test_that("ro_e_data_targets clears the axis line and highlight on blur", {
  expect_match(
    ro_e_data_targets_js(),
    "{ type: 'updateAxisPointer', currTrigger: 'leave' }",
    fixed = TRUE
  )
})

test_that("ro_e_data_targets uses the other arrow keys to switch series", {
  js <- ro_e_data_targets_js()

  expect_match(js, "function getGroupStep(key, item)", fixed = TRUE)
  expect_match(js, "other.category === item.category", fixed = TRUE)
})
