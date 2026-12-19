# Search group-specific thresholds for fairness

Searches a grid of candidate decision thresholds and gives every group
the candidate that comes closest to a common target, then checks the
result against a minimum overall accuracy.

## Usage

``` r
threshold_optimize(
  data,
  objective = c("equalized_odds", "demographic_parity"),
  min_accuracy = 0.5,
  grid_resolution = 0.01
)
```

## Arguments

- data:

  A
  [fairness_data](https://cuiweig.github.io/clinicalfair/reference/fairness_data.md)
  object.

- objective:

  The target the search aims at. `"equalized_odds"` (default): the TPR
  and the FPR pooled over all groups at the thresholds the
  `fairness_data` object carries. The cost of a candidate threshold for
  a group is the sum of the absolute differences between its own TPR and
  FPR at that candidate and those two numbers. `"demographic_parity"`:
  the selection rate of all records at the thresholds the
  `fairness_data` object carries. The cost is the absolute difference
  between the group's selection rate at the candidate and that rate.

- min_accuracy:

  Minimum acceptable overall accuracy, between 0 and 1. Default 0.5. It
  is checked once the thresholds have been chosen and does not steer the
  search.

- grid_resolution:

  Step of the grid of candidate thresholds, above 0 and at most 0.5. The
  candidates are
  `seq(grid_resolution, 1 - grid_resolution, by = grid_resolution)`
  rounded to ten decimal places, which with the default of 0.01 is 0.01,
  0.02, ..., 0.99, that is 99 values. The rounding makes each candidate
  the decimal it prints as; [`seq()`](https://rdrr.io/r/base/seq.html)
  alone returns values that differ from it in the last bits. A smaller
  step gives a finer grid, at a cost in time proportional to the number
  of candidates.

## Value

A `fairness_mitigation` object (list) with: `$thresholds` (named
numeric, one per group, which
[`fairness_data()`](https://cuiweig.github.io/clinicalfair/reference/fairness_data.md)
takes as its `threshold` argument), `$before` and `$after`
(fairness_metrics objects), `$accuracy_before` and `$accuracy_after`,
`$status`, `$min_accuracy` and `$not_estimable`.

`$status` is one of

- `"optimized"`: the thresholds found meet `min_accuracy`;

- `"reverted"`: they do not, but the threshold the `fairness_data`
  object already carried does, so that one is returned instead, for
  every group or per group as it was given;

- `"below_min_accuracy"`: neither meets `min_accuracy`. `$thresholds`
  and `$accuracy_after` are then `NA` and `$after` is `NULL`. Only these
  two candidates are compared, so other thresholds that meet
  `min_accuracy` may exist.

`$not_estimable` is a tibble (`group`, `metric`, `reason`) of the rates
that could not be used in an equalized-odds search. It has no rows when
every group has both outcome classes.

## Details

This is post-processing: the predictions stay as they are and only the
thresholds change. The search is a grid search over thresholds for each
group: the cost of every candidate threshold is computed for a group and
the candidate with the lowest cost is taken, group by group. No
threshold outside the grid is tried, so a threshold the `fairness_data`
object carries is among the candidates only when some multiple of
`grid_resolution`, rounded to ten decimal places, equals it. For a step
of ten decimal places or fewer, such as the default, that is when
`grid_resolution` divides it. A threshold between two candidates may do
better than either. When several candidates have the same lowest cost,
the lowest of them is used.

For `"equalized_odds"`, the target TPR and FPR are pooled across all
groups at the thresholds the `fairness_data` object carries, one for
every group or one for each group, and every group, the reference group
included, is moved toward that target. This avoids the asymmetry of
fixing the reference group threshold while only adjusting others. A
group with no positive records has no TPR, and a group with no negative
records has no FPR. Such a rate is left out of that group's cost instead
of being counted as zero, with a warning, and is listed in
`$not_estimable`. A group holds at least one record and therefore at
least one of the two rates.

The search is not the equalized-odds post-processing of Hardt, Price and
Srebro (2016), which is cited for the definition of equalized odds only.
Their method chooses for each group a threshold, or a random choice
between two thresholds, such that the true and false positive rates are
the same in every group, at the lowest expected loss. Here every group
gets the one threshold from the grid whose rates come closest to the
pooled rates: the rates need not become equal, no classification loss is
minimized, and accuracy is checked only after the thresholds have been
chosen.

The thresholds are chosen and evaluated on the same records, so `$after`
and `$accuracy_after` are optimistic. Give `$thresholds` to
[`fairness_data()`](https://cuiweig.github.io/clinicalfair/reference/fairness_data.md)
with records the search did not see before relying on them, and read the
caution there on treating groups differently.

For clinical applications, group-specific thresholds are interpretable
and auditable, unlike in-processing methods that modify the model
itself.

## References

Hardt M, Price E, Srebro N (2016). Equality of Opportunity in Supervised
Learning. *NeurIPS*.
[doi:10.48550/arXiv.1610.02413](https://doi.org/10.48550/arXiv.1610.02413)

## Examples

``` r
data(compas_sim)
fd <- fairness_data(compas_sim$risk_score, compas_sim$recidivism,
                    compas_sim$race)
mit <- threshold_optimize(fd)
mit
#> 
#> ── Threshold optimization (equalized_odds) 
#> Black: threshold = 0.58
#> White: threshold = 0.42
#> 
#> Accuracy: 0.794 -> 0.808
```
