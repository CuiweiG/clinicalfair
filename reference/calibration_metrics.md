# Calibration metrics by group

Computes three calibration statistics within each group, the ratio of
observed to expected events, the calibration intercept with the slope
fixed at 1 (calibration-in-the-large) and the calibration slope, with
confidence intervals, and compares each group with the reference group.

## Usage

``` r
calibration_metrics(data, ci_level = 0.95)
```

## Arguments

- data:

  A
  [fairness_data](https://cuiweig.github.io/clinicalfair/reference/fairness_data.md)
  object. The decision threshold plays no part here; the reference group
  is the one of `data`.

- ci_level:

  Confidence level of the intervals. Default 0.95.

## Value

A `calibration_metrics` object (tibble) with three rows per group, for
the metrics `"oe_ratio"`, `"calibration_intercept"` and
`"calibration_slope"`, and the columns

- `group`, `metric`, `value`, `ci_lower`, `ci_upper`;

- `ratio` and `difference`: the comparison with the reference group. O/E
  ratios are compared by their ratio, intercepts and slopes by their
  difference; the other of the two columns is `NA`;

- `n`, the group size, `events`, the number of records with the outcome,
  and `expected`, the sum of the predictions;

- `status`, `"ok"` or `"not_estimable"`, and `reason`;

- `ci_reason`: why the interval of an intercept or slope, or the limits
  of its difference, are left out (see Details), and `NA` otherwise;

- `ratio_lower`, `ratio_upper`, `difference_lower` and
  `difference_upper`: the limits for the comparison. They are `NA` in
  the rows of the reference group, whose ratio is 1 and whose difference
  is 0.

The reference group and `ci_level` are kept as attributes.

## Details

Write \\y_i\\ for the outcome and \\p_i\\ for the prediction of record
\\i\\ in a group of \\n\\ records, \\O = \sum y_i\\ for the observed and
\\E = \sum p_i\\ for the expected number of events, \\l_i = \log(p_i /
(1 - p_i))\\ for the logit of the prediction and \\z\\ for the normal
quantile of `ci_level`.

**O/E ratio.** \\O / E\\ is 1 when as many events occur as were
predicted, above 1 when the predictions are too low in the group and
below 1 when they are too high. Its interval is \$\$\exp\left(\log(O /
E) \pm z \sqrt{(1 - O / n) / O}\right).\$\$ The standard error comes
from taking \\E\\ as fixed and \\O\\ as binomial with variance \\n P
(1 - P)\\, \\P = O / n\\, so that on the log scale it is \\\sqrt{n P
(1 - P)} / O = \sqrt{(1 - O / n) / O}\\ (equation 6 of Debray et al.
2019). When the risks of the records differ, the variance of \\O\\ is
the sum of \\\pi_i (1 - \pi_i)\\ over the records, which is never more
than \\n P (1 - P)\\; the interval is then somewhat wider than its
nominal level requires.

**Calibration intercept.** The calibration intercept with the slope
fixed at 1, also called calibration-in-the-large: the intercept \\a\\ of
the logistic model \\\mathrm{logit}\\ P(y_i = 1) = a + l_i\\, in which
\\l_i\\ enters with a slope fixed at 1 (Cox 1958). It is 0 when the
predictions are right on average, positive when they are too low. Its
standard error is the inverse square root of the information, \\1 /
\sqrt{\sum \hat\pi_i (1 - \hat\pi_i)}\\, with \\\hat\pi_i\\ the fitted
probabilities.

**Calibration slope.** The slope \\b\\ of the logistic model
\\\mathrm{logit}\\ P(y_i = 1) = \alpha + b\\ l_i\\ (Cox 1958): 1 for
calibrated predictions, below 1 when the predictions are too extreme,
above 1 when they are not extreme enough. With \\S_k = \sum \hat\pi_i
(1 - \hat\pi_i)\\ l_i^k\\ the information matrix has the elements
\\S_0\\, \\S_1\\ and \\S_2\\, and the standard error of the slope is
\\\sqrt{S_0 / (S_0 S_2 - S_1^2)}\\.

Both models are fitted with
[`stats::glm()`](https://rdrr.io/r/stats/glm.html), and the intervals
for intercept and slope are the Wald intervals, estimate \\\pm z\\
standard errors. The intercept reported is the one of the first model,
not \\\alpha\\ of the second.

**Comparison with the reference group.** The groups are independent
samples, so the variances add. With \\s\\ and \\s_r\\ the standard
errors in the group and in the reference group (for O/E, those of the
logarithm), the ratio \\R\\ of two O/E ratios has the interval
\\\exp(\log R \pm z \sqrt{s^2 + s_r^2})\\, and the difference \\D\\ of
two intercepts or two slopes has \\D \pm z \sqrt{s^2 + s_r^2}\\. The
intervals are not adjusted for the number of groups compared.

**Few events or non-events.** In a group with fewer than 10 events or
fewer than 10 non-events the Wald intervals of intercept and slope are
not given: `ci_lower` and `ci_upper` are `NA`, and `ci_reason` says
which count is below 10. The limits of the differences of intercepts and
of slopes are then `NA` as well, in the row of that group and, when it
is the reference group, in the rows of the other groups. `ci_reason`
says where the count is below 10: "in this group", "in the reference
group", or "in either group" when it is below 10 in both. The estimates
and the differences themselves are still given, and O/E keeps its
interval.

**Values that cannot be estimated** are `NA` with a `reason`, never a
number:

- with no events or no non-events in a group, all three metrics;

- with predictions of exactly 0 or 1 in a group, whose logit is
  infinite, the intercept and the slope, while O/E is still given;

- the slope when all predictions of the group are equal, or when the
  outcome is separated by the predictions (every record with the outcome
  has a prediction at least as high as every record without it, or the
  reverse), where the estimate is infinite;

- the intercept or the slope when the fit does not converge or has
  fitted probabilities of 0 or 1;

- O/E when the predictions sum to zero.

A comparison is `NA` when either of its two values is.

All intervals rest on large-sample approximations and remain rough in a
group with few events or few non-events, also above the limit of 10. The
predictions are taken as given: uncertainty from fitting the model is
not part of the intervals.

## References

Cox DR (1958). Two further applications of a model for binary
regression. *Biometrika*, 45(3–4):562–565.
[doi:10.1093/biomet/45.3-4.562](https://doi.org/10.1093/biomet/45.3-4.562)

Debray TPA, et al. (2019). A framework for meta-analysis of prediction
model studies with binary and time-to-event outcomes. *Statistical
Methods in Medical Research*, 28(9):2768–2786.
[doi:10.1177/0962280218785504](https://doi.org/10.1177/0962280218785504)

## See also

[`plot_calibration()`](https://cuiweig.github.io/clinicalfair/reference/plot_calibration.md)
for calibration curves by group.

## Examples

``` r
set.seed(42)
risk <- runif(500, 0.05, 0.95)
group <- rep(c("A", "B"), each = 250)
# the predicted risks are right in A and too low in B
true_risk <- plogis(qlogis(risk) + ifelse(group == "B", 1, 0))
fd <- fairness_data(risk, rbinom(500, 1, true_risk), group,
                    reference_group = "A")
calibration_metrics(fd)
#> 
#> ── Calibration metrics (reference: A) 
#> # A tibble: 6 × 17
#>   group metric    value ci_lower ci_upper ratio difference     n events expected
#> * <chr> <chr>     <dbl>    <dbl>    <dbl> <dbl>      <dbl> <int>  <int>    <dbl>
#> 1 A     oe_ratio  1.09    0.971     1.21   1       NA        250    138     127.
#> 2 A     calibrat… 0.242  -0.0505    0.535 NA        0        250    138     127.
#> 3 A     calibrat… 0.932   0.671     1.19  NA        0        250    138     127.
#> 4 B     oe_ratio  1.38    1.26      1.51   1.27    NA        250    163     118.
#> 5 B     calibrat… 1.01    0.707     1.31  NA        0.766    250    163     118.
#> 6 B     calibrat… 0.963   0.683     1.24  NA        0.0308   250    163     118.
#> # ℹ 7 more variables: status <chr>, reason <chr>, ci_reason <chr>,
#> #   ratio_lower <dbl>, ratio_upper <dbl>, difference_lower <dbl>,
#> #   difference_upper <dbl>
```
