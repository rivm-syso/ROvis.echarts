<!-- badges: start -->
[![CI](https://img.shields.io/endpoint?url=https://rivm-syso.github.io/ROvis.echarts/badges/ci.json)](https://github.com/rivm-syso/ROvis.echarts/actions/workflows/ci.yaml)
[![Lint](https://img.shields.io/endpoint?url=https://rivm-syso.github.io/ROvis.echarts/badges/lint.json)](https://github.com/rivm-syso/ROvis.echarts/actions/workflows/ci.yaml)
[![Coverage](https://img.shields.io/endpoint?url=https://rivm-syso.github.io/ROvis.echarts/badges/coverage.json)](https://github.com/rivm-syso/ROvis.echarts/actions/workflows/ci.yaml)
<!-- badges: end -->

# ROvis.echarts <a href="https://github.com/rivm-syso/ROvis.echarts"><img src="man/figures/logo.png" align="right" height="138" /></a>

## Rijksoverheid Visualisatie - echarts

## Description
A tool to uniformly visualise graphs in 'echarts4r' using standardized Rijksoverheid (Dutch National Government) styling, with accessibility built in: the charts work with a keyboard and a screen reader. This package is part of the [ROvis umbrella package](https://github.com/rivm-syso/ROvis).

## Installation

Install the latest release from [R-universe](https://rivm-syso.r-universe.dev):

```r
install.packages(
  "ROvis.echarts",
  repos = c("https://rivm-syso.r-universe.dev", "https://cloud.r-project.org")
)
```

Install the development version from GitHub:

```r
# install.packages("pak")
pak::pak("rivm-syso/ROvis.echarts")
```

A version number ending in `.9000` is a development version.

## Usage

```r
library(echarts4r)
library(ROvis.echarts)

data.frame(
  agegroup = c("0-19", "20-39", "40-59", "60-79", "80+"),
  n = c(12000, 48000, 61000, 43000, 18000)
) |>
  e_charts(agegroup) |>
  e_bar(n, name = "Cases") |>
  e_title("Cases by age group") |>
  e_x_axis(name = "Age group") |>
  e_y_axis(name = "Cases") |>
  e_tooltip(trigger = "axis") |>
  ro_e_standard()
```

`ro_e_standard()` applies the styling and adds all accessibility features. For the styling only, use `ro_e_theme()`.

Read more:

- [Getting started with ROvis.echarts](https://rivm-syso.github.io/ROvis.echarts/dev/articles/getting-started.html)
- [Accessible charts](https://rivm-syso.github.io/ROvis.echarts/dev/articles/accessible-charts.html): eight charts, with code and when to use them

## Support
First point of contact for questions: ROvisteam (spin@rivm.nl)

## Contributing
We welcome contributions! Before you start, **please read [CONTRIBUTING.md](.github/CONTRIBUTING.md)**.
It explains how to open an issue, our git etiquette (branches, commits, pull requests and reviews)
and our code standards. See [CONTRIBUTORS.md](CONTRIBUTORS.md) for the list of contributors.

## Instructions for developers 

For information about R package development, check the [R Packages book](https://r-pkgs.org/). 
Below we describe the most important guidelines and practicalities.

### Requirements
We use the `testthat`, `lintr` and `roxygen2` package for development of tests, code style 
checks and automatic documentation. We also use the `devtools` and `usethis` package during 
development to adhere to standards for R packages and make developing easier! Install them 
in your Rstudio environment:

```r
install.packages(testthat)
install.packages(lintr)
install.packages(roxygen2)
install.packages(quarto)
install.packages(pkgdown)
install.packages(devtools)
install.packages(usethis)
```

### Guidelines
Type `devtools::load_all()` in your console each time you start developing. This loads 
all dependencies and non-exported functions in the NAMESPACE. This makes developing a lot easier!

To ensure code standardization and quality, follow these guidelines:
- Add tests with `usethis::use_test()`
- Add a new package dependency to the DESCRIPTION file with `usethis::use_package()`. We use 
the `min_version` argument to specify a minimum version. 
- Add a new function dependency to the NAMESPACE with `usethis::use_import_from()`
- Add documentation to new functions by inserting a roxygen skeleton and use `devtools::document()` to
create automatic documentation in the `man` folder

## Authors and acknowledgment
This R package was created by ROvis team (spin@rivm.nl).

## License
The code can be re-used under license [EUPL v.1.2](https://eupl.eu/1.2/en/). See [LICENCE](LICENCE) for details.
