# Create a fairness evaluation data object

Bundles predictions, labels, and protected attributes into a
standardized container for fairness analysis.

## Usage

``` r
fairness_data(
  predictions,
  labels,
  protected_attr,
  threshold = 0.5,
  reference_group = NULL
)
```

## Arguments

- predictions:

  Numeric vector of predicted probabilities or risk scores (between 0
  and 1). Values outside this range and non-finite values are an error.

- labels:

  True outcomes coded 0 and 1, with 1 the event. A numeric, integer or
  logical vector. A factor or character vector is accepted only if its
  values are `"0"` and `"1"`; it is then converted by value, never by
  the order of the factor levels. Other values, such as `"no"` and
  `"yes"`, are an error.

- protected_attr:

  Character or factor vector identifying the protected group membership
  (e.g., race, sex, age group).

- threshold:

  Decision threshold for converting probabilities to binary predictions.
  Either a single number between 0 and 1, used for every group, or a
  named numeric vector with one such number for every group, named by
  the group it applies to. A record with a prediction at or above the
  threshold of its own group is classified as positive. A group without
  a threshold is an error. Values named for groups that are not in the
  data are dropped with a message, so that thresholds chosen on records
  with more groups can be used on records that lack some of them. A
  single number may carry a name, such as the one
  [`quantile()`](https://rdrr.io/r/stats/quantile.html) gives, and is
  then used for every group; a single number named after a group is an
  error, because the other groups would have no threshold. Default 0.5.

- reference_group:

  Name of the group the other groups are compared with. If `NULL`
  (default), the group with the highest selection rate in these data is
  used; see Details, which advise naming the group instead.

## Value

A `fairness_data` object (list) with standardized components:
`predictions`, `labels` (integer 0/1), `protected`, `threshold`,
`predicted_class`, `reference_group`, `groups`, `n`, `prevalence`.
`threshold` is the single number that was given, or the named vector
sorted into the order of `groups`.

## Details

**Reference group.** Every `ratio` and `difference` that
[`fairness_metrics()`](https://cuiweig.github.io/clinicalfair/reference/fairness_metrics.md),
[`calibration_metrics()`](https://cuiweig.github.io/clinicalfair/reference/calibration_metrics.md)
and
[`fairness_report()`](https://cuiweig.github.io/clinicalfair/reference/fairness_report.md)
give is a comparison with the reference group. With
`reference_group = NULL` it is chosen from the data: the selection rate
of each group, the share of its records with a prediction at or above
the threshold of that group, is computed, and the group with the highest
rate is taken. When several groups share the highest rate, the one whose
name comes first in the sorted order of the group names is taken.
Nothing else enters the choice: not the size of a group, not its
outcomes, and not which group is better or worse off.

The choice therefore depends on the data and on the threshold. Another
sample, another threshold or other records of the same groups can give
another reference group, and with it other ratios and differences. The
reference chosen is stored in `$reference_group` and printed with the
object. It is not necessarily the group that a study would call
privileged: when a positive prediction is adverse, as a flag for a
higher risk of re-offending is, the most-selected group is the one that
carries the adverse decision most often. In the simulated data
`compas_sim` the default reference at a threshold of 0.5 is `"Black"`.

A ratio below 0.8 says only that the value of the metric is lower in the
compared group than in the reference group, by more than a fifth. It
says so in the same way whether a positive prediction is a benefit (an
offer of treatment or of a place in a care program) or a harm (a flag, a
denial), and whether a high value of the metric is good (TPR, PPV) or
bad (FPR, Brier score). The package does not know which of these holds,
and no function turns a ratio around on that account. Against the
default reference every selection-rate ratio is at most 1, so a flag on
selection rate is always a lower rate in the compared group; which of
the two groups this puts at a disadvantage is for the reader to say. Set
`reference_group` to the group that the question at hand compares the
others with, decided before the data are seen, and state it with the
results.

**Thresholds by group.** A threshold that differs by group means that
two people with the same predicted risk are treated differently because
of the protected attribute, which is a legal and ethical question and
not only a statistical one. Thresholds judged on the records they were
chosen from, as those of
[`threshold_optimize()`](https://cuiweig.github.io/clinicalfair/reference/threshold_optimize.md)
are, look better than they are; pass them here with records the search
did not see.

## Examples

``` r
set.seed(42)
fd <- fairness_data(
  predictions = runif(200),
  labels = rbinom(200, 1, 0.3),
  protected_attr = sample(c("GroupA", "GroupB"), 200, replace = TRUE)
)
fd
#> 
#> ── Fairness evaluation data 
#> n = 200 | prevalence = 0.265
#> Groups: "GroupA, GroupB"
#> Reference: "GroupB" | Threshold: 0.5

# A threshold for each group
fairness_data(
  predictions = runif(200),
  labels = rbinom(200, 1, 0.3),
  protected_attr = sample(c("GroupA", "GroupB"), 200, replace = TRUE),
  threshold = c(GroupA = 0.4, GroupB = 0.6)
)
#> 
#> ── Fairness evaluation data 
#> n = 200 | prevalence = 0.28
#> Groups: "GroupA, GroupB"
#> Reference: "GroupA" | Threshold by group:
#> GroupA: 0.4
#> GroupB: 0.6
```
