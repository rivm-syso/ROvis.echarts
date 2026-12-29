bar <- function() {
  data.frame(x = c("A", "B"), y = c(1, 2)) |>
    echarts4r::e_charts(x) |>
    echarts4r::e_bar(y) |>
    echarts4r::e_tooltip()
}

all_hooks <- function(e) {
  paste(unlist(e$jsHooks), collapse = "\n")
}

test_that("ro_e_tooltip_in_view returns an echarts4r object", {
  expect_s3_class(ro_e_tooltip_in_view(bar()), "echarts4r")
})

test_that("ro_e_standard keeps the tooltip in view, ro_e_theme doesn't", {
  expect_match(all_hooks(ro_e_standard(bar())), "visiblePart", fixed = TRUE)
  expect_no_match(all_hooks(ro_e_theme(bar())), "visiblePart", fixed = TRUE)
})

test_that("the RO theme keeps the tooltip inside the chart", {
  theme <- ro_e_theme_list("categorical", "Verdana")

  expect_true(theme$tooltip$confine)
})
