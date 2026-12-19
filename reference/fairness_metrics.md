# Compute fairness metrics across groups

Calculates group-wise metrics and comparisons with a reference group
from a `fairness_data` object, with optional bootstrap confidence
intervals for each group's value and for its ratio and difference to the
reference group.

## Usage

``` r
fairness_metrics(
  data,
  metrics = c("selection_rate", "tpr", "fpr", "ppv", "accuracy", "auc", "brier"),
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

  Character vector of metrics to compute. The default is the seven
  metrics `"selection_rate"`, `"tpr"`, `"fpr"`, `"ppv"`, `"accuracy"`,
  `"auc"` and `"brier"`. Four more are computed on request: `"npv"`,
  `"fnr"`, `"specificity"` and `"net_benefit"`. Any other name is an
  error.

- ci:

  Logical; if `TRUE`, compute bootstrap confidence intervals for each
  metric and for its ratio and difference to the reference group.
  Default `FALSE`.

- n_boot:

  Number of bootstrap replicates when `ci = TRUE`. Default 2000. At
  least 1000 replicates are advisable for 95% percentile limits. The
  `n_boot` column of the result gives the number that could be used.

- ci_level:

  Confidence level for the interval. Default 0.95.

- adjust:

  `"none"` (default) or `"bonferroni"`. With `"bonferroni"` the limits
  for ratio and difference are computed at the level
  `1 - (1 - ci_level) / m`, where `m` is the number of comparisons with
  the reference group in the call that get limits: the rows of the other
  groups whose `ratio` or `difference` is not `NA`. Net benefit against
  a reference value at or below zero, for instance, has no ratio but a
  difference, and counts. `m` is counted before the limits of
  comparisons whose bootstrap replicates do not vary are left out (see
  Details), so these count as well. When no comparison counts, `m` is 0
  and the limits keep `ci_level`. The intervals for each group's own
  value keep `ci_level`.

- seed:

  `NULL` (default) or a single whole number. When given, the bootstrap
  starts from this seed with R's default generators, so the result does
  not depend on the state of the caller's random number generator, and
  that state is put back when the function returns or fails. With `NULL`
  the caller's generator is used and advanced. Not used when
  `ci = FALSE`.

## Value

A `fairness_metrics` object (tibble) with columns: `group`, `metric`,
`value`, `ratio` (vs reference group), `difference` (vs reference
group), `n`, `status` and `reason`. When `ci = TRUE`, `ci_lower` and
`ci_upper` follow `value`, `ci_reason` follows `reason`, and `n_boot` is
added as the last column. Before it come the limits for the comparison
with the reference group, `ratio_lower`, `ratio_upper`,
`difference_lower` and `difference_upper`, and the numbers of replicate
pairs behind them, `n_boot_ratio` and `n_boot_difference`. In the rows
of the reference group these six columns are `NA`. `ci_reason` is `NA`
unless limits are left out because the bootstrap replicates do not vary
(see Details), and then says in which group they do not.

`n` counts the records behind the metric: the group size for selection
rate, accuracy, Brier score and net benefit, the observed positives for
TPR and FNR, the observed negatives for FPR and specificity, the
predicted positives for PPV, the predicted negatives for NPV, and the
smaller of the positive and negative counts for AUC. It is zero exactly
when the metric is not estimable, with one exception: net benefit is not
estimable in a group whose threshold is 1, whatever its size. `status`
is `"ok"` or `"not_estimable"`; in the second case `value` is `NA` and
`reason` says which count is zero. `n_boot` is the number of bootstrap
replicates in which the metric could be computed.

With `ci = TRUE` the result also carries the attributes `ci_level`,
`adjust`, `n_comparisons` (the number `m` above) and `comparison_level`,
the level used for the comparison limits.

## Details

Fairness is assessed by comparing metric values across groups. A ratio
of 1 or a difference of 0 means that the group and the reference group
have the same value.
[`fairness_report()`](https://cuiweig.github.io/clinicalfair/reference/fairness_report.md)
screens the ratios against the band \\\[0.8, 1.25\]\\. For selection
rates its lower limit comes from the four-fifths rule of the Uniform
Guidelines on Employee Selection Procedures (1978) of the United States,
29 CFR 1607.4(D): a selection rate below four-fifths of the highest rate
of the groups is generally taken as evidence of adverse impact. The band
applies the rule only when the reference group has the highest selection
rate, as it has by default. Against a reference group named in
[`fairness_data()`](https://cuiweig.github.io/clinicalfair/reference/fairness_data.md),
a group whose rate is below four-fifths of the highest rate may not be
flagged: with rates of 0.50, 0.41 and 0.33 in the groups A, B and C and
the reference group B, the ratios are 1.220 and 0.805 and nothing is
flagged, although the rate of C is 0.66 times that of A. The upper
limit, 1.25 = 1 / 0.8, applies the rule the other way round, to a
reference group whose rate is below four-fifths of that of the group
compared. For the other metrics the band is only a screening convention,
with no comparable source.

A metric whose denominator is zero in a group is not estimable. It is
returned as `NA`, never as zero. `ratio` and `difference` are `NA`
whenever either value is not estimable, and `ratio` is also `NA` when
the reference value is zero.

AUC is the probability that a randomly chosen positive record has a
higher score than a randomly chosen negative one, with tied scores
counted as one half. It does not depend on the order of the rows.

The four metrics outside the default set are the negative predictive
value (`"npv"`, true negatives among the predicted negatives), the false
negative rate (`"fnr"`, one minus TPR), the specificity (one minus FPR)
and the net benefit at the decision threshold \\t\\ the `fairness_data`
object gives the group (Vickers and Elkin 2006), \$\$TP / n - FP / n
\times t / (1 - t),\$\$ with \\n\\ the group size. Net benefit is not
estimable at \\t = 1\\. It can be zero or negative, so its `ratio` is
`NA` unless the reference value is positive; `difference` is the
comparison to read for it.

When `ci = TRUE`, percentile bootstrap confidence intervals are computed
by resampling within each group. This accounts for sampling variability.
`ci_lower` and `ci_upper` describe the metric within one group. They are
not intervals for `ratio` or `difference`, which have their own limits,
described next. In a small group some replicates may hold no positive or
no negative records, or, for PPV, no positive prediction; the interval
then rests on the remaining replicates, whose number is given in
`n_boot`.

The groups are independent samples, so replicate \\b\\ of a group is
paired with replicate \\b\\ of the reference group. The ratio and the
difference of the two replicate values are computed for each pair, and
`ratio_lower`, `ratio_upper`, `difference_lower` and `difference_upper`
are the percentile limits of these. A pair in which either value is not
estimable is left out. A pair whose reference value is zero has an
infinite ratio when the group's value is positive and is left out of the
ratio when that is zero too, so `ratio_upper` can be `Inf`: the data
then do not bound the ratio from above. For net benefit a reference
value at or below zero is treated in this way, with the sign of the
group's value. `n_boot_ratio` and `n_boot_difference` give the number of
pairs used. When `ratio` itself is `NA`, as with a reference value of
zero, it has no limits and `n_boot_ratio` is 0.

With `adjust = "bonferroni"` each comparison limit leaves
`(1 - ci_level) / (2 m)` in its tail, and far more replicates are needed
than for a single 95% interval. A message is given when fewer than 25
replicates are expected beyond each limit, that is when `n_boot` is
below `50 / (1 - comparison_level)`, unless `m` is 0 and nothing is
adjusted. This is the rule behind the advice of 1000 replicates for 95%
limits; the number of replicates beyond a limit then has a relative
standard error of about one fifth.

When every bootstrap replicate of a metric takes the same value in a
group, as for a rate of 0 or 1, the percentile interval would have zero
width and say nothing about the sampling error of the estimate. Such an
interval is left out: `ci_lower` and `ci_upper` are `NA` and `ci_reason`
is "bootstrap replicates do not vary in this group". The limits for
ratio and difference are left out in the same way when the replicates do
not vary in the group, in the reference group ("in the reference group")
or in both ("in either group"), and `n_boot_ratio` and
`n_boot_difference` are then 0.
[`fairness_report()`](https://cuiweig.github.io/clinicalfair/reference/fairness_report.md)
does not classify such a comparison.

Percentile intervals are also too narrow when `n` is small, and the
comparison limits share this weakness.

## References

Equal Employment Opportunity Commission, Civil Service Commission,
Department of Labor and Department of Justice (1978). Uniform Guidelines
on Employee Selection Procedures. 29 CFR 1607.4(D).

Vickers AJ, Elkin EB (2006). Decision curve analysis: a novel method for
evaluating prediction models. *Medical Decision Making*, 26(6):565–574.
[doi:10.1177/0272989X06295361](https://doi.org/10.1177/0272989X06295361)

## Examples

``` r
set.seed(42)
fd <- fairness_data(
  predictions = c(runif(100, 0.2, 0.8), runif(100, 0.3, 0.9)),
  labels = c(rbinom(100, 1, 0.3), rbinom(100, 1, 0.5)),
  protected_attr = rep(c("A", "B"), each = 100)
)
fairness_metrics(fd)
#> 
#> ── Fairness metrics (reference: B) 
#> # A tibble: 14 × 8
#>    group metric         value ratio difference     n status reason
#>  * <chr> <chr>          <dbl> <dbl>      <dbl> <int> <chr>  <chr> 
#>  1 A     selection_rate 0.55  0.797  -0.140      100 ok     NA    
#>  2 A     tpr            0.609 0.903  -0.0652      23 ok     NA    
#>  3 A     fpr            0.532 0.757  -0.171       77 ok     NA    
#>  4 A     ppv            0.255 0.567  -0.195       55 ok     NA    
#>  5 A     accuracy       0.5   1.06    0.0300     100 ok     NA    
#>  6 A     brier          0.294 1.00    0.000532   100 ok     NA    
#>  7 A     auc            0.479 0.904  -0.0508      23 ok     NA    
#>  8 B     selection_rate 0.69  1       0          100 ok     NA    
#>  9 B     tpr            0.674 1       0           46 ok     NA    
#> 10 B     fpr            0.704 1       0           54 ok     NA    
#> 11 B     ppv            0.449 1       0           69 ok     NA    
#> 12 B     accuracy       0.47  1       0          100 ok     NA    
#> 13 B     brier          0.294 1       0          100 ok     NA    
#> 14 B     auc            0.530 1       0           46 ok     NA    

# With bootstrap CIs
fairness_metrics(fd, ci = TRUE, n_boot = 1000)
#> 
#> ── Fairness metrics (reference: B) 
#> # A tibble: 14 × 18
#>    group metric     value ci_lower ci_upper ratio difference     n status reason
#>  * <chr> <chr>      <dbl>    <dbl>    <dbl> <dbl>      <dbl> <int> <chr>  <chr> 
#>  1 A     selection… 0.55     0.45     0.64  0.797  -0.140      100 ok     NA    
#>  2 A     tpr        0.609    0.375    0.810 0.903  -0.0652      23 ok     NA    
#>  3 A     fpr        0.532    0.422    0.639 0.757  -0.171       77 ok     NA    
#>  4 A     ppv        0.255    0.136    0.373 0.567  -0.195       55 ok     NA    
#>  5 A     accuracy   0.5      0.4      0.6   1.06    0.0300     100 ok     NA    
#>  6 A     brier      0.294    0.258    0.331 1.00    0.000532   100 ok     NA    
#>  7 A     auc        0.479    0.338    0.611 0.904  -0.0508      23 ok     NA    
#>  8 B     selection… 0.69     0.6      0.77  1       0          100 ok     NA    
#>  9 B     tpr        0.674    0.537    0.809 1       0           46 ok     NA    
#> 10 B     fpr        0.704    0.58     0.828 1       0           54 ok     NA    
#> 11 B     ppv        0.449    0.329    0.569 1       0           69 ok     NA    
#> 12 B     accuracy   0.47     0.37     0.57  1       0          100 ok     NA    
#> 13 B     brier      0.294    0.253    0.336 1       0          100 ok     NA    
#> 14 B     auc        0.530    0.411    0.647 1       0           46 ok     NA    
#> # ℹ 8 more variables: ci_reason <chr>, ratio_lower <dbl>, ratio_upper <dbl>,
#> #   difference_lower <dbl>, difference_upper <dbl>, n_boot_ratio <int>,
#> #   n_boot_difference <int>, n_boot <int>

# Metrics outside the default set, with a fixed seed
fairness_metrics(fd, metrics = c("npv", "fnr", "net_benefit"),
                 ci = TRUE, n_boot = 1000, seed = 1)
#> 
#> ── Fairness metrics (reference: B) 
#> # A tibble: 6 × 18
#>   group metric      value ci_lower ci_upper ratio difference     n status reason
#> * <chr> <chr>       <dbl>    <dbl>    <dbl> <dbl>      <dbl> <int> <chr>  <chr> 
#> 1 A     npv         0.8      0.683    0.913  1.55     0.284     45 ok     NA    
#> 2 A     fnr         0.391    0.190    0.625  1.2      0.0652    23 ok     NA    
#> 3 A     net_benef… -0.27    -0.4     -0.14  NA       -0.2      100 ok     NA    
#> 4 B     npv         0.516    0.333    0.7    1        0         31 ok     NA    
#> 5 B     fnr         0.326    0.200    0.468  1        0         46 ok     NA    
#> 6 B     net_benef… -0.07    -0.24     0.09  NA        0        100 ok     NA    
#> # ℹ 8 more variables: ci_reason <chr>, ratio_lower <dbl>, ratio_upper <dbl>,
#> #   difference_lower <dbl>, difference_upper <dbl>, n_boot_ratio <int>,
#> #   n_boot_difference <int>, n_boot <int>
```
