## Submission

This is an update of clinicalfair from 0.1.0 to 0.2.0. Version 0.1.1
was not released on CRAN, so its changes are part of this update.

`fairness_data()` read factor labels by their level codes, so
`factor(c(0, 1))` became 1 and 2 and the metrics were computed on the
wrong labels. Labels are now read by value, and predictions and
thresholds are range-checked. The update adds the new
`calibration_metrics()` and bootstrap intervals for the comparisons with
the reference group. The Description has been rewritten to say what the
package computes. NEWS.md lists all changes.

## Test environments

* local Windows 11, R 4.5.3, with all suggested packages
* local Windows 11, R 4.6.1, without the suggested package yardstick,
  so the tests that compare with it were skipped
* win-builder, R-devel (2026-12-17 r91109 ucrt)

## R CMD check results

`R CMD check --as-cran` with the PDF manual:

* R 4.5.3: 0 errors | 0 warnings | 0 notes
* R 4.6.1: 0 errors | 0 warnings | 1 note. V8 is not installed in that
  library, so the math rendering of the HTML manual was not checked.
* win-builder, R-devel: 0 errors | 0 warnings | 1 note, which lists
  Brier, Vickers and Elkin in DESCRIPTION as possibly misspelled. They
  are names: Brier as in the Brier score, and Vickers and Elkin as the
  authors of the cited paper on net benefit.

## Reverse dependencies

There are no reverse dependencies on CRAN.
