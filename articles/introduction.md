# Algorithmic fairness assessment with clinicalfair

## Overview

clinicalfair evaluates algorithmic fairness of clinical prediction
models across demographic subgroups. From the predicted probabilities,
the observed outcomes and the group labels it computes classification,
discrimination and calibration metrics for each group, compares each
group with a reference group, and searches for group-specific decision
thresholds.

## Example: simulated recidivism scores

``` r

library(clinicalfair)
data(compas_sim)
str(compas_sim)
#> 'data.frame':    1000 obs. of  3 variables:
#>  $ risk_score: num  0.486 0.268 0.168 0.189 0.675 ...
#>  $ recidivism: int  1 0 0 0 1 0 1 0 1 0 ...
#>  $ race      : chr  "Black" "Black" "White" "Black" ...
```

## Create fairness data

``` r

fd <- fairness_data(
  predictions    = compas_sim$risk_score,
  labels         = compas_sim$recidivism,
  protected_attr = compas_sim$race
)
fd
#> 
#> ── Fairness evaluation data
#> n = 1000 | prevalence = 0.457
#> Groups: "Black, White"
#> Reference: "Black" | Threshold: 0.5
```

Predictions must lie between 0 and 1, and labels must be coded 0 and 1
with 1 the event. A factor or character vector is read by its values:
`factor(c("0", "1"))` is accepted, while `c("no", "yes")` is an error
and has to be converted first.

## Compute fairness metrics

``` r

fm <- fairness_metrics(fd)
fm
#> 
#> ── Fairness metrics (reference: Black)
#> # A tibble: 14 × 8
#>    group metric          value ratio difference     n status reason
#>  * <chr> <chr>           <dbl> <dbl>      <dbl> <int> <chr>  <chr> 
#>  1 Black selection_rate 0.571  1        0         608 ok     NA    
#>  2 Black tpr            0.902  1        0         286 ok     NA    
#>  3 Black fpr            0.276  1        0         322 ok     NA    
#>  4 Black ppv            0.744  1        0         347 ok     NA    
#>  5 Black accuracy       0.808  1        0         608 ok     NA    
#>  6 Black brier          0.152  1        0         608 ok     NA    
#>  7 Black auc            0.901  1        0         286 ok     NA    
#>  8 White selection_rate 0.291  0.510   -0.280     392 ok     NA    
#>  9 White tpr            0.573  0.635   -0.329     171 ok     NA    
#> 10 White fpr            0.0724 0.262   -0.204     221 ok     NA    
#> 11 White ppv            0.860  1.16     0.116     114 ok     NA    
#> 12 White accuracy       0.773  0.957   -0.0346    392 ok     NA    
#> 13 White brier          0.156  1.03     0.00381   392 ok     NA    
#> 14 White auc            0.887  0.984   -0.0148    171 ok     NA
```

`n` is the number of records behind each value: the group size, or the
number of positives, negatives or positive predictions in the group,
depending on the metric. When it is zero, as for the TPR of a group with
no positive record, the value is `NA` with `status = "not_estimable"`.
It is never reported as zero, and
[`fairness_report()`](https://cuiweig.github.io/clinicalfair/reference/fairness_report.md)
lists the comparison under `$not_assessed`.

## Generate fairness report

``` r

rpt <- fairness_report(fd)
rpt
#> 
#> ── Fairness Report
#> Reference group: "Black"
#> 
#> ! 3 disparity flag(s):
#> White / selection_rate: ratio = 0.51
#> White / tpr: ratio = 0.635
#> White / fpr: ratio = 0.262
#> 
#> 1 selection-rate ratio to the reference group is below 0.8. 2 ratios of other
#> metrics to the reference group are outside the [0.8, 1.25] band. Rates at the
#> decision threshold (selection rate, TPR and FPR) change with the threshold:
#> threshold_optimize() searches a threshold for each group, and
#> calibration_metrics() shows whether a group needs recalibration instead.
```

## Visualize disparities

``` r

autoplot(fm)
```

![](introduction_files/figure-html/disparity-plot-1.png)

## Group-wise calibration

``` r

plot_calibration(fd)
```

![](introduction_files/figure-html/calibration-1.png)

## Threshold optimization

``` r

mit <- threshold_optimize(fd, objective = "equalized_odds")
mit
#> 
#> ── Threshold optimization (equalized_odds)
#> Black: threshold = 0.58
#> White: threshold = 0.42
#> 
#> Accuracy: 0.794 -> 0.808
mit$status
#> [1] "optimized"
```

`status` is `"optimized"` when the thresholds meet `min_accuracy`,
`"reverted"` when only the thresholds the object carries do, and
`"below_min_accuracy"` when neither does; no thresholds are returned in
the last case, although others that were not tried might do. The
accuracy shown is computed on the records used to choose the thresholds,
so check the thresholds on separate data before use.

## Intersectional analysis

``` r

set.seed(42)
n <- nrow(compas_sim)
intersectional_fairness(
  predictions = compas_sim$risk_score,
  labels      = compas_sim$recidivism,
  race        = compas_sim$race,
  age_group   = sample(c("Young", "Old"), n, replace = TRUE)
)
#> 
#> ── Fairness metrics (reference: Black x Young)
#> # A tibble: 28 × 8
#>    group         metric         value ratio difference     n status reason
#>  * <chr>         <chr>          <dbl> <dbl>      <dbl> <int> <chr>  <chr> 
#>  1 Black x Old   selection_rate 0.565 0.980   -0.0117    308 ok     NA    
#>  2 Black x Old   tpr            0.905 1.01     0.00685   148 ok     NA    
#>  3 Black x Old   fpr            0.25  0.827   -0.0525    160 ok     NA    
#>  4 Black x Old   ppv            0.770 1.07     0.0534    174 ok     NA    
#>  5 Black x Old   accuracy       0.825 1.04     0.0347    308 ok     NA    
#>  6 Black x Old   brier          0.141 0.870   -0.0210    308 ok     NA    
#>  7 Black x Old   auc            0.922 1.05     0.0431    148 ok     NA    
#>  8 Black x Young selection_rate 0.577 1        0         300 ok     NA    
#>  9 Black x Young tpr            0.899 1        0         138 ok     NA    
#> 10 Black x Young fpr            0.302 1        0         162 ok     NA    
#> # ℹ 18 more rows
```
