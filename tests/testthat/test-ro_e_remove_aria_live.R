chart <- function() {
  data.frame(x = c("A", "B"), y = c(1, 2)) |>
    echarts4r::e_charts(x) |>
    echarts4r::e_bar(y)
}

last_hook <- function(e) {
  hooks <- e$jsHooks$render
  hooks[[length(hooks)]]$code
}

test_that("ro_e_remove_aria_live removes aria-live from the chart element", {
  result <- chart() |> ro_e_remove_aria_live()

  expect_true(inherits(result, "echarts4r"))
  expect_match(
    last_hook(result),
    "el.removeAttribute('aria-live')",
    fixed = TRUE
  )
})

test_that("ro_e_standard removes aria-live", {
  hooks <- vapply(
    (chart() |> ro_e_standard())$jsHooks$render,
    function(h) h$code,
    character(1)
  )

  expect_true(any(grepl(
    "el.removeAttribute('aria-live')",
    hooks,
    fixed = TRUE
  )))
})
