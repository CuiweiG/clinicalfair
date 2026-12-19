# Package index

## Data Preparation

Functions for preparing fairness data objects.

- [`fairness_data()`](https://cuiweig.github.io/clinicalfair/reference/fairness_data.md)
  : Create a fairness evaluation data object

## Fairness Metrics

Compute and evaluate group-wise fairness metrics.

- [`fairness_metrics()`](https://cuiweig.github.io/clinicalfair/reference/fairness_metrics.md)
  : Compute fairness metrics across groups
- [`intersectional_fairness()`](https://cuiweig.github.io/clinicalfair/reference/intersectional_fairness.md)
  : Compute intersectional fairness metrics
- [`calibration_metrics()`](https://cuiweig.github.io/clinicalfair/reference/calibration_metrics.md)
  : Calibration metrics by group

## Visualization

Plot calibration curves, ROC curves, and fairness disparities.

- [`plot_calibration()`](https://cuiweig.github.io/clinicalfair/reference/plot_calibration.md)
  : Plot calibration curves by group
- [`plot_roc()`](https://cuiweig.github.io/clinicalfair/reference/plot_roc.md)
  : Plot ROC curves by group
- [`autoplot(`*`<fairness_metrics>`*`)`](https://cuiweig.github.io/clinicalfair/reference/autoplot.fairness_metrics.md)
  : Plot fairness metrics disparity

## Mitigation

Threshold-based fairness mitigation.

- [`threshold_optimize()`](https://cuiweig.github.io/clinicalfair/reference/threshold_optimize.md)
  : Search group-specific thresholds for fairness

## Reporting

Flag the ratios to the reference group outside \[0.8, 1.25\].

- [`fairness_report()`](https://cuiweig.github.io/clinicalfair/reference/fairness_report.md)
  : Generate a fairness summary report

## Data

Simulated data for the examples.

- [`compas_sim`](https://cuiweig.github.io/clinicalfair/reference/compas_sim.md)
  : Simulated COMPAS-like recidivism prediction data

## Package

- [`clinicalfair`](https://cuiweig.github.io/clinicalfair/reference/clinicalfair-package.md)
  [`clinicalfair-package`](https://cuiweig.github.io/clinicalfair/reference/clinicalfair-package.md)
  : clinicalfair: Algorithmic Fairness Assessment for Clinical
  Prediction Models
- [`reexports`](https://cuiweig.github.io/clinicalfair/reference/reexports.md)
  [`autoplot`](https://cuiweig.github.io/clinicalfair/reference/reexports.md)
  : Objects exported from other packages
