line_chart <- function() {
  data.frame(
    week = factor(rep(1:3, 2)),
    sex = rep(c("Women", "Men"), each = 3),
    n = c(12, 15, 11, 10, 13, 14)
  ) |>
    dplyr::group_by(sex) |>
    echarts4r::e_charts(week) |>
    echarts4r::e_line(n)
}

test_that("ro_e_restore_svg_order restores the order before every redraw", {
  result <- line_chart() |> ro_e_restore_svg_order()
  js <- result$jsHooks$render[[1]]$code

  expect_s3_class(result, "echarts4r")
  expect_match(js, "restoreOrder();\n      return refresh.apply", fixed = TRUE)
  expect_match(js, "myChart.on('finished', rememberOrder)", fixed = TRUE)
})

# The order has to be remembered before the other functions change it (#94).
test_that("ro_e_standard remembers the order before it changes the reading order", {
  hooks <- vapply(
    ro_e_standard(line_chart())$jsHooks$render,
    function(hook) as.character(hook$code),
    character(1)
  )
  restore <- grep("rememberOrder", hooks, fixed = TRUE)
  reading_order <- grep("moveTitleFirst|sortAxisLabels|groupAxisLabels", hooks)

  expect_length(restore, 1)
  expect_length(reading_order, 3)
  expect_true(all(restore < reading_order))
})
