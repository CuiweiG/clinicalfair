# Generate a fairness summary report

Screens the ratio of each group's metric to the reference group against
the band \\\[0.8, 1.25\]\\ and flags the ratios outside it. With
intervals each comparison is also classified by where the whole interval
of its ratio lies; the flags stay those of the ratios.

## Usage

``` r
fairness_report(
  data,
  metrics = NULL,
  ci = FALSE,
  n_boot = 2000L,
  ci_level = 0.95,
  adjust = c("none", "bonferroni"),
  seed = NULL
)
```

## Arguments

- data:

  A
  [fairness_data](https://cuiweig.github.io/clinicalfair/reference/fairness_data.md)
  object.

- metrics:

  A
  [fairness_metrics](https://cuiweig.github.io/clinicalfair/reference/fairness_metrics.md)
  object with at least one row for a group other than the reference
  group. If `NULL`, computed automatically. If it holds the limits
  `ratio_lower` and `ratio_upper`, as returned by
  `fairness_metrics(ci = TRUE)`, the report classifies them in
  `$comparisons`.

- ci:

  Logical; if `TRUE` and `metrics` is `NULL`, the metrics are computed
  with bootstrap intervals and the comparisons are classified by them.
  With `metrics` supplied, `ci = TRUE` is an error unless it holds the
  limits. Default `FALSE`.

- n_boot, ci_level, adjust, seed:

  Passed to
  [`fairness_metrics()`](https://cuiweig.github.io/clinicalfair/reference/fairness_metrics.md)
  when `metrics` is `NULL`. They matter only with `ci = TRUE`.

## Value

A `fairness_report` (list) with `$summary`, `$flags`, `$recommendation`,
`$reference_group` and `$not_assessed`, and with `$comparisons` when the
metrics hold intervals.

`$flags` holds the comparisons whose ratio to the reference group is
outside \\\[0.8, 1.25\]\\, with or without intervals. For selection rate
the recommendation says how many of these ratios are below 0.8 and how
many above 1.25; for the other metrics, how many are outside the band.
It then says, for each kind of metric flagged, what the metric depends
on and where to look next (see Details).

With intervals, `$comparisons` (`group`, `metric`, `ratio`,
`ratio_lower`, `ratio_upper`, `classification`, `reason`) holds every
comparison that has a ratio, classified by its limits:

- `"outside"`: the whole interval is below 0.8 or above 1.25;

- `"within"`: the whole interval lies in \\\[0.8, 1.25\]\\;

- `"inconclusive"`: the interval crosses a band limit, so the data do
  not settle on which side of it the ratio is.

A ratio without limits has `classification` `NA`, and `reason` says why:
the `ci_reason` of
[`fairness_metrics()`](https://cuiweig.github.io/clinicalfair/reference/fairness_metrics.md)
when it gives one, otherwise "ratio has no interval". The classification
does not change `$flags`: a flagged ratio can be inconclusive, and the
recommendation adds how many intervals fall in each class.

`$not_assessed` (`group`, `metric`, `reason`) holds the comparisons with
no ratio: the metric is not estimable in one or both of the two groups,
or the reference value is zero (for net benefit, zero or negative). When
the group's value is zero too, the reason is "both values are zero".
These comparisons are neither flagged nor cleared, and the
recommendation says how many there are.

## Details

The report is a screen of ratios. When nothing is flagged it says that
no ratio is outside the band, which is not a statement that the model is
fair: differences that leave the ratios inside the band, and calibration
(see
[`calibration_metrics()`](https://cuiweig.github.io/clinicalfair/reference/calibration_metrics.md)),
are not covered.

A ratio or interval limit within a relative tolerance of
`sqrt(.Machine$double.eps)` of 0.8 or 1.25 counts as at that band limit,
and so as inside the band, because a ratio that equals a band limit,
such as that of 4/7 to 5/7, can be computed as slightly outside it.

The band is a screening convention. For selection rates its lower limit
comes from the four-fifths rule of the Uniform Guidelines on Employee
Selection Procedures (1978) of the United States, 29 CFR 1607.4(D),
which compares the rate of each group with the highest rate of the
groups. The band applies the rule only when the reference group has the
highest selection rate, as it has by default. Against a reference group
named in
[`fairness_data()`](https://cuiweig.github.io/clinicalfair/reference/fairness_data.md),
a group whose rate is below four-fifths of the highest rate may not be
flagged: with selection rates of 0.50, 0.41 and 0.33 in the groups A, B
and C and the reference group B, the ratios are 1.220 and 0.805 and
nothing is flagged, although the rate of C is 0.66 times that of A. The
upper limit, 1.25 = 1 / 0.8, applies the rule the other way round, to a
reference group whose rate is below four-fifths of that of the group
compared. For the other metrics no comparable source exists, and the
band only marks ratios worth a closer look.

The recommendation adds one sentence for each kind of metric flagged.
Selection rate, TPR, FPR, FNR and specificity change with the threshold,
which
[`threshold_optimize()`](https://cuiweig.github.io/clinicalfair/reference/threshold_optimize.md)
can set for each group;
[`calibration_metrics()`](https://cuiweig.github.io/clinicalfair/reference/calibration_metrics.md)
shows whether a group needs recalibration instead. PPV and NPV also
depend on how common the outcome is in each group, and accuracy depends
on it as well as on the threshold. AUC and the Brier score do not change
with the threshold. Net benefit depends on discrimination, calibration,
the threshold and how common the outcome is.

A ratio is flagged whatever the size of the groups, so a flag in a small
group may be noise and the absence of one carries little weight. The
classification of the intervals takes the group sizes into account, and
small groups mostly end up as inconclusive. When several comparisons are
classified at once, `adjust = "bonferroni"` widens the intervals
accordingly.

Unless `reference_group` is named in
[`fairness_data()`](https://cuiweig.github.io/clinicalfair/reference/fairness_data.md),
the reference is the group with the highest selection rate in these
data, and the intervals do not allow for that choice. Every
selection-rate ratio to it is then at most 1, even when the true ratios
are all 1, and comparisons are classified as `"outside"` more often than
against a reference fixed in advance. Name `reference_group` when the
comparison group is known before the data are seen, and use
`adjust = "bonferroni"` when many comparisons are classified.

A percentile interval cannot express the uncertainty of a group whose
bootstrap replicates are all equal, which happens when its estimate is 0
or 1: none of 7 negative records selected gives a false positive rate of
0 in every replicate.
[`fairness_metrics()`](https://cuiweig.github.io/clinicalfair/reference/fairness_metrics.md)
leaves out the limits of such a comparison, with the reason in
`ci_reason`, and the comparison is not classified.

## Examples

``` r
set.seed(42)
fd <- fairness_data(
  predictions = c(runif(100, 0.2, 0.8), runif(100, 0.3, 0.9)),
  labels = c(rbinom(100, 1, 0.3), rbinom(100, 1, 0.5)),
  protected_attr = rep(c("A", "B"), each = 100)
)
fairness_report(fd)
#> 
#> ── Fairness Report 
#> Reference group: "B"
#> 
#> ! 3 disparity flag(s):
#> A / selection_rate: ratio = 0.797
#> A / fpr: ratio = 0.757
#> A / ppv: ratio = 0.567
#> 
#> 1 selection-rate ratio to the reference group is below 0.8. 2 ratios of other
#> metrics to the reference group are outside the [0.8, 1.25] band. Rates at the
#> decision threshold (selection rate and FPR) change with the threshold:
#> threshold_optimize() searches a threshold for each group, and
#> calibration_metrics() shows whether a group needs recalibration instead.
#> Predictive values (PPV) also depend on how common the outcome is in each group;
#> calibration_metrics() shows whether the predicted risks match the observed
#> outcomes.

# With bootstrap intervals for the ratios, classified in $comparisons
fairness_report(fd, ci = TRUE, n_boot = 1000, seed = 1)
#> 
#> ── Fairness Report 
#> Reference group: "B"
#> 
#> ! 3 disparity flag(s):
#> A / selection_rate: ratio = 0.797
#> A / fpr: ratio = 0.757
#> A / ppv: ratio = 0.567
#> 
#> Ratio intervals at level 0.95
#> ℹ 6 comparison(s) inconclusive (interval crosses a band limit):
#> A / selection_rate: ratio = 0.797 [0.623, 0.984]
#> A / tpr: ratio = 0.903 [0.538, 1.333]
#> A / fpr: ratio = 0.757 [0.564, 0.991]
#> A / ppv: ratio = 0.567 [0.304, 0.925]
#> A / accuracy: ratio = 1.064 [0.803, 1.433]
#> A / auc: ratio = 0.904 [0.607, 1.293]
#> ✔ 1 comparison(s) within [0.8, 1.25] (whole interval inside).
#> 
#> 1 selection-rate ratio to the reference group is below 0.8. 2 ratios of other
#> metrics to the reference group are outside the [0.8, 1.25] band. Rates at the
#> decision threshold (selection rate and FPR) change with the threshold:
#> threshold_optimize() searches a threshold for each group, and
#> calibration_metrics() shows whether a group needs recalibration instead.
#> Predictive values (PPV) also depend on how common the outcome is in each group;
#> calibration_metrics() shows whether the predicted risks match the observed
#> outcomes. Of the 7 ratio intervals, 0 lie wholly outside [0.8, 1.25], 6 cross a
#> band limit and are inconclusive, and 1 lies wholly within it.
```
