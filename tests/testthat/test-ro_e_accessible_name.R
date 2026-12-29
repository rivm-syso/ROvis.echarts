chart <- function() {
  data.frame(x = c("A", "B"), y = c(1, 2)) |>
    echarts4r::e_charts(x) |>
    echarts4r::e_bar(y) |>
    echarts4r::e_title("Title", "Subtitle")
}

test_that("ro_e_accessible_name makes the chart a named figure", {
  result <- chart() |> ro_e_accessible_name()
  hooks <- result$jsHooks$render
  js <- hooks[[length(hooks)]]$code

  expect_s3_class(result, "echarts4r")
  expect_match(js, "el.setAttribute('role', 'figure')", fixed = TRUE)
  expect_match(js, "el.setAttribute('aria-label', name)", fixed = TRUE)
  expect_match(js, "if (!name) return;", fixed = TRUE)
})

test_that("ro_e_standard gives the chart a name", {
  hooks <- vapply(
    (chart() |> ro_e_standard())$jsHooks$render,
    function(h) h$code,
    character(1)
  )

  expect_true(any(grepl(
    "el.setAttribute('role', 'figure')",
    hooks,
    fixed = TRUE
  )))
})
