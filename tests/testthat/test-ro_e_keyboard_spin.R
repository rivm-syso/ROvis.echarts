# The SPIN keyboard code is approved by DiTo and must stay unchanged.
# Each fingerprint is the SHA-1 of the generated JavaScript with all whitespace
# and the line-break string splits ('+') removed. If one of these tests fails,
# the approved JavaScript was edited: check with DiTo before updating a hash.

spin_js_hash <- function(fn) {
  code <- fn(htmlwidgets::createWidget("x", list()))$jsHooks$render[[1]]$code
  code <- gsub("'\\+'", "", gsub("\\s+", "", code))
  digest::digest(code, algo = "sha1", serialize = FALSE)
}

spin_hashes <- c(
  bargraph = "b5bc90f50a0fe4a48fd718098f0c836e799dbea7",
  barchart = "17471595890d9704eae2e90404b3c8089fec2080",
  prpstbarchart = "8c840a0dc3b930786ebc699ff090e9b468f69cec",
  stbarchart = "8c5e45bbbb65029612f61e5f35731a289b1df043",
  colchart = "4b15a2edde5486cb5dd26497f47cc7731fa8d809",
  grtrendline = "caf9891ad0eca65ebc185ac9bfee5ab460cbf9c4",
  linechart = "5bf570dc101220f252d5d1ed6bae8da783931049",
  # Trendline: checked against the approved code by hand (it is built from two
  # pieces), so this hash is of the current code.
  trendline = "f49c7d11204fa86b7a60185f06f7a282f2fb8a6b"
)

spin_fns <- list(
  bargraph = ro_e_keyboard_nav_bargraph,
  barchart = ro_e_keyboard_nav_barchart,
  prpstbarchart = ro_e_keyboard_nav_prpstbarchart,
  stbarchart = ro_e_keyboard_nav_stbarchart,
  colchart = ro_e_keyboard_nav_colchart,
  grtrendline = ro_e_keyboard_nav_grtrendline,
  linechart = ro_e_keyboard_nav_linechart,
  trendline = ro_e_keyboard_nav_trendline
)

test_that("the SPIN JavaScript is unchanged from the approved code", {
  for (chart in names(spin_hashes)) {
    expect_identical(
      spin_js_hash(spin_fns[[chart]]),
      spin_hashes[[chart]],
      info = chart
    )
  }
})

test_that("ro_e_keyboard_spin() runs the function of the chosen chart", {
  w <- htmlwidgets::createWidget("x", list())
  for (chart in names(spin_hashes)) {
    code <- ro_e_keyboard_spin(w, chart = chart)$jsHooks$render[[1]]$code
    code <- gsub("'\\+'", "", gsub("\\s+", "", code))
    expect_identical(
      digest::digest(code, algo = "sha1", serialize = FALSE),
      spin_hashes[[chart]],
      info = chart
    )
  }
})

test_that("ro_e_keyboard_spin() errors on an unknown chart type", {
  w <- htmlwidgets::createWidget("x", list())
  expect_error(ro_e_keyboard_spin(w, chart = "pie"))
})

test_that("ro_e_standard() keeps the ROvis keyboard model by default", {
  expect_identical(eval(formals(ro_e_standard)$keyboard), "ro")
})

test_that("ro_e_standard() rejects an unknown keyboard model", {
  w <- htmlwidgets::createWidget("x", list())
  expect_error(ro_e_standard(w, keyboard = "pie"))
})
