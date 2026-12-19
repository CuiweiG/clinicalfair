# clinicalfair: Algorithmic Fairness Assessment for Clinical Prediction Models

Assesses the fairness of a clinical prediction model from its predicted
probabilities, the observed outcomes and the group labels, without
access to the model itself.
[`fairness_metrics()`](https://cuiweig.github.io/clinicalfair/reference/fairness_metrics.md)
computes performance metrics for each group and compares each group with
a reference group by ratios and differences, with bootstrap percentile
intervals from resampling within each group.
[`calibration_metrics()`](https://cuiweig.github.io/clinicalfair/reference/calibration_metrics.md)
assesses calibration by group, and
[`intersectional_fairness()`](https://cuiweig.github.io/clinicalfair/reference/intersectional_fairness.md)
does the same as
[`fairness_metrics()`](https://cuiweig.github.io/clinicalfair/reference/fairness_metrics.md)
for groups defined by several attributes.
[`threshold_optimize()`](https://cuiweig.github.io/clinicalfair/reference/threshold_optimize.md)
searches a grid for group-specific decision thresholds that bring the
true and false positive rates, or the selection rates, of the groups
toward the rates pooled over all groups at the thresholds supplied.
[`fairness_report()`](https://cuiweig.github.io/clinicalfair/reference/fairness_report.md)
flags the ratios outside the band from 0.8 to 1.25, and the plots show
the metrics, the receiver operating characteristic curves and the
calibration curves by group.

## See also

Useful links:

- <https://github.com/CuiweiG/clinicalfair>

- <https://cuiweig.github.io/clinicalfair/>

- Report bugs at <https://github.com/CuiweiG/clinicalfair/issues>

## Author

**Maintainer**: Cuiwei Gao <48gaocuiwei@gmail.com>
([ORCID](https://orcid.org/0009-0002-4896-0601)) \[copyright holder\]
