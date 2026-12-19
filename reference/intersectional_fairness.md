# Compute intersectional fairness metrics

Evaluates fairness across combinations of multiple protected attributes
(e.g., race x sex), revealing disparities hidden by single-attribute
analysis.

## Usage

``` r
intersectional_fairness(
  predictions,
  labels,
  ...,
  threshold = 0.5,
  min_group_size = 10L,
  reference_group = NULL,
  metrics = c("selection_rate", "tpr", "fpr", "ppv", "accuracy", "auc", "brier"),
  ci = FALSE,
  n_boot = 2000L,
  ci_level = 0.95,
  adjust = c("none", "bonferroni"),
  seed = NULL
)
```

## Arguments

- predictions:

  Numeric vector of predicted probabilities.

- labels:

  Binary integer vector of true outcomes.

- ...:

  Two or more named vectors of protected attributes. Names become the
  attribute labels.

- threshold:

  Decision threshold. Default 0.5.

- min_group_size:

  Minimum number of observations required per intersectional group.
  Groups below this threshold are dropped with a warning. Default 10.

- reference_group:

  Name of the intersectional group to compare the others with, written
  as the attribute values joined by `" x "` in the order of the
  attributes, for example `"Black x Female"`. If `NULL` (default), the
  group with the highest selection rate among those kept is used.

- metrics:

  Character vector of metrics, passed to
  [`fairness_metrics()`](https://cuiweig.github.io/clinicalfair/reference/fairness_metrics.md).
  The default is the same seven metrics; `"npv"`, `"fnr"`,
  `"specificity"` and `"net_benefit"` are computed on request.

- ci, n_boot, ci_level, adjust, seed:

  Passed to
  [`fairness_metrics()`](https://cuiweig.github.io/clinicalfair/reference/fairness_metrics.md):
  bootstrap intervals for each group's value and for its ratio and
  difference to the reference group, their level, the adjustment for the
  number of comparisons, and the seed.

## Value

A `fairness_metrics` object with intersectional groups. Groups with
fewer than `min_group_size` observations are excluded.

## Details

The default reference group is chosen from the data: it is the group
with the highest selection rate at the threshold, and the first of them
in sorted order when several share that rate. Group size plays no part
in the choice, so a group only just above `min_group_size` can become
the reference. Every ratio and difference then rests on that group's few
records; a rate of 0 or 1 is common in a small group and leaves the
ratios without a value or at an extreme one. Name the reference with
`reference_group` to avoid this, and use `ci = TRUE` to see how much the
comparisons can vary. With many groups the number of comparisons grows
quickly; `adjust = "bonferroni"` accounts for it.

## References

Buolamwini J, Gebru T (2018). Gender Shades: Intersectional Accuracy
Disparities in Commercial Gender Classification. *Conference on
Fairness, Accountability and Transparency*.

## Examples

``` r
set.seed(42)
n <- 400
intersectional_fairness(
  predictions = runif(n),
  labels = rbinom(n, 1, 0.3),
  race = sample(c("White", "Black"), n, replace = TRUE),
  sex = sample(c("Male", "Female"), n, replace = TRUE)
)
#> 
#> ── Fairness metrics (reference: White x Male) 
#> # A tibble: 28 × 8
#>    group          metric         value ratio difference     n status reason
#>  * <chr>          <chr>          <dbl> <dbl>      <dbl> <int> <chr>  <chr> 
#>  1 Black x Female selection_rate 0.463 0.896   -0.0537     95 ok     NA    
#>  2 Black x Female tpr            0.391 1.04     0.0163     23 ok     NA    
#>  3 Black x Female fpr            0.486 0.854   -0.0831     72 ok     NA    
#>  4 Black x Female ppv            0.205 1.05     0.00889    44 ok     NA    
#>  5 Black x Female accuracy       0.484 1.16     0.0685     95 ok     NA    
#>  6 Black x Female brier          0.350 1.03     0.0115     95 ok     NA    
#>  7 Black x Female auc            0.418 0.887   -0.0533     23 ok     NA    
#>  8 Black x Male   selection_rate 0.422 0.817   -0.0948    109 ok     NA    
#>  9 Black x Male   tpr            0.419 1.12     0.0444     31 ok     NA    
#> 10 Black x Male   fpr            0.423 0.743   -0.146      78 ok     NA    
#> # ℹ 18 more rows

# A named reference group, with intervals for the comparisons
intersectional_fairness(
  predictions = runif(n),
  labels = rbinom(n, 1, 0.3),
  race = sample(c("White", "Black"), n, replace = TRUE),
  sex = sample(c("Male", "Female"), n, replace = TRUE),
  reference_group = "White x Male",
  ci = TRUE, n_boot = 500, seed = 1
)
#> 
#> ── Fairness metrics (reference: White x Male) 
#> # A tibble: 28 × 18
#>    group     metric value ci_lower ci_upper ratio difference     n status reason
#>  * <chr>     <chr>  <dbl>    <dbl>    <dbl> <dbl>      <dbl> <int> <chr>  <chr> 
#>  1 Black x … selec… 0.517    0.402    0.621 1.17     0.0769     87 ok     NA    
#>  2 Black x … tpr    0.571    0.387    0.743 1.25     0.114      35 ok     NA    
#>  3 Black x … fpr    0.481    0.343    0.625 1.11     0.0483     52 ok     NA    
#>  4 Black x … ppv    0.444    0.291    0.592 1.33     0.111      45 ok     NA    
#>  5 Black x … accur… 0.540    0.425    0.655 1.02     0.00812    87 ok     NA    
#>  6 Black x … brier  0.289    0.231    0.354 0.884   -0.0380     87 ok     NA    
#>  7 Black x … auc    0.589    0.443    0.720 1.18     0.0913     35 ok     NA    
#>  8 Black x … selec… 0.511    0.409    0.614 1.16     0.0710     88 ok     NA    
#>  9 Black x … tpr    0.444    0.263    0.620 0.972   -0.0127     27 ok     NA    
#> 10 Black x … fpr    0.541    0.419    0.670 1.25     0.109      61 ok     NA    
#> # ℹ 18 more rows
#> # ℹ 8 more variables: ci_reason <chr>, ratio_lower <dbl>, ratio_upper <dbl>,
#> #   difference_lower <dbl>, difference_upper <dbl>, n_boot_ratio <int>,
#> #   n_boot_difference <int>, n_boot <int>
```
