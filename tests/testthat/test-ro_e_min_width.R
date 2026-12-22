bar <- function() {
  data.frame(sex = c("Women", "Men"), value = c(120, 95)) |>
    echarts4r::e_charts(sex) |>
    echarts4r::e_bar(value)
}

render_hooks <- function(e) e$jsHooks$render
hook_code <- function(e) {
  vapply(render_hooks(e), function(h) as.character(h$code), character(1))
}

test_that("there is no minimum width by default", {
  expect_no_match(hook_code(ro_e_theme(bar())), "ro-scroll-container")
  expect_no_match(hook_code(ro_e_standard(bar())), "ro-scroll-container")
})

test_that("min_width adds the scroll container after the layout hook", {
  for (fn in list(ro_e_theme, ro_e_standard)) {
    result <- fn(bar(), min_width = 766)
    expect_s3_class(result, "htmlwidget")
    code <- hook_code(result)
    scroll <- grep("ro-scroll-container", code, fixed = TRUE)
    expect_length(scroll, 1)
    expect_gt(scroll, grep("doLayout", code, fixed = TRUE))
    expect_equal(render_hooks(result)[[scroll]]$data, 766)
  }
})

test_that("the scroll container only fills a parent that is a fill container", {
  code <- hook_code(ro_e_theme(bar(), min_width = 766))
  scroll <- grep("ro-scroll-container", code, fixed = TRUE, value = TRUE)
  expect_match(
    scroll,
    "el.parentNode.classList.contains('html-fill-container')",
    fixed = TRUE
  )
})

test_that("min_width must be a single positive whole number", {
  expect_error(ro_e_theme(bar(), min_width = "766px"), "min_width")
  expect_error(ro_e_theme(bar(), min_width = c(300, 766)), "min_width")
  expect_error(ro_e_theme(bar(), min_width = 0), "min_width")
  expect_error(ro_e_theme(bar(), min_width = 766.5), "min_width")
})
