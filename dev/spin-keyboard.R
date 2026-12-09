# SPIN keyboard navigation, per chart ------------------------------------------
#
# SPIN's keyboard code for the 8 eCharts templates, copied unchanged (only line
# breaks added). It's the first onRender block of each SPIN chart, the code DiTo
# approved. Kept here as a reference for #41 (which keyboard model ROvis uses),
# outside the package: dev/ is in .Rbuildignore and excluded from air and lintr.
#
# One file per SPIN chart in dev/spin-keyboard/, numbered like the SPIN audit.
# This file loads all of them. Use it on top of the package:
#   library(echarts4r)
#   library(ROvis.echarts)
#   source("dev/spin-keyboard.R")
#   fig |> ro_e_theme() |> ro_e_keyboard_nav_colchart()
#
# Don't combine it with ro_e_standard(): that adds ROvis's own keyboard model,
# and both would run at once.

library(htmlwidgets)

for (f in sort(list.files("dev/spin-keyboard", pattern = "\\.R$", full.names = TRUE))) {
  source(f)
}
