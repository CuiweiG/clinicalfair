# A worked example: low birth weight

## The question

[`MASS::birthwt`](https://rdrr.io/pkg/MASS/man/birthwt.html) records 189
births at a hospital in Massachusetts in 1986, with an indicator `low`
for a birth weight below 2500 grams and the mother’s race as recorded at
the time. This vignette fits a plain logistic model for `low`, audits it
with clinicalfair, and reports what the audit does and does not
establish. The cohort is small, which is the point: most of the
comparisons come out inconclusive, and the package says so rather than
declaring the model fair.

``` r

library(clinicalfair)
set.seed(2026)

bw <- MASS::birthwt
bw$race <- factor(bw$race, levels = 1:3,
                  labels = c("White", "Black", "Other"))
table(bw$race)
#> 
#> White Black Other 
#>    96    26    67
round(tapply(bw$low, bw$race, mean), 3)
#> White Black Other 
#> 0.240 0.423 0.373
```

The three groups hold 96, 26 and 67 mothers. Low birth weight was
recorded for 24.0% of the White group, 42.3% of the Black group and
37.3% of the Other group. Race is not a predictor in the model below; it
is the attribute the model is audited against.

## Predictions the model has not seen

A model scored on the records it was fitted to looks better than it is,
and so does an audit of those scores. The risks below come from 10-fold
cross-validation: each record is scored by a model fitted without the
fold it belongs to.

``` r

form <- low ~ age + lwt + smoke + ht + ui
folds <- sample(rep_len(1:10, nrow(bw)))

risk <- numeric(nrow(bw))
for (f in 1:10) {
  fit <- glm(form, family = binomial, data = bw[folds != f, ])
  risk[folds == f] <- predict(fit, newdata = bw[folds == f, ],
                              type = "response")
}
round(range(risk), 3)
#> [1] 0.041 0.883
```

## Choosing a decision threshold

The default threshold of 0.5 does not suit this cohort. The event occurs
in about a third of the births, so few predicted risks reach one half.

``` r

c(at_0.5 = sum(risk >= 0.5), at_0.3 = sum(risk >= 0.3))
#> at_0.5 at_0.3 
#>     22     84
tapply(risk >= 0.5, bw$race, sum)
#> White Black Other 
#>    14     0     8
```

Only 22 of the 189 risks reach 0.5, and none of the 26 in the Black
group. At that threshold the group has no positive prediction, so its
PPV is not estimable and its selection rate, and the ratio built from
it, are zero. A threshold of 0.3, close to the prevalence of 0.312,
leaves every group with positive and negative predictions. The choice is
a decision about how many false positives are worth one false negative;
it is not read off the data.

``` r

fd <- fairness_data(predictions = risk, labels = bw$low,
                    protected_attr = bw$race, threshold = 0.3)
fd
#> 
#> ── Fairness evaluation data
#> n = 189 | prevalence = 0.312
#> Groups: "Black, Other, White"
#> Reference: "White" | Threshold: 0.3
```

The reference group is the one with the highest selection rate, here
White, and every ratio below is to that group.

## Metrics with intervals

``` r

fm <- fairness_metrics(fd, ci = TRUE, n_boot = 2000, seed = 2026)
print(as.data.frame(fm)[, c("group", "metric", "value", "ci_lower",
                            "ci_upper", "n")], digits = 3)
#>    group         metric value ci_lower ci_upper  n
#> 1  Black selection_rate 0.462    0.269    0.654 26
#> 2  Black            tpr 0.636    0.333    0.909 11
#> 3  Black            fpr 0.333    0.111    0.583 15
#> 4  Black            ppv 0.583    0.300    0.857 12
#> 5  Black       accuracy 0.654    0.462    0.808 26
#> 6  Black          brier 0.243    0.160    0.339 26
#> 7  Black            auc 0.697    0.451    0.911 11
#> 8  Other selection_rate 0.388    0.269    0.507 67
#> 9  Other            tpr 0.520    0.320    0.720 25
#> 10 Other            fpr 0.310    0.179    0.445 42
#> 11 Other            ppv 0.500    0.310    0.690 26
#> 12 Other       accuracy 0.627    0.507    0.746 67
#> 13 Other          brier 0.220    0.170    0.271 67
#> 14 Other            auc 0.672    0.529    0.803 25
#> 15 White selection_rate 0.479    0.375    0.583 96
#> 16 White            tpr 0.696    0.500    0.875 23
#> 17 White            fpr 0.411    0.304    0.534 73
#> 18 White            ppv 0.348    0.213    0.488 46
#> 19 White       accuracy 0.615    0.510    0.708 96
#> 20 White          brier 0.186    0.148    0.225 96
#> 21 White            auc 0.681    0.565    0.786 23
```

`n` is the number of records behind each value, and it is the number to
read first. The TPR of the Black group rests on its 11 low-birth-weight
births, its FPR on 15 births, and its PPV on the 12 records it predicts
positive. An interval that runs from 0.33 to 0.91, as the TPR of that
group does, also holds the TPR of each of the other two groups.

``` r

print(as.data.frame(fm)[fm$group != "White",
                        c("group", "metric", "ratio", "ratio_lower",
                          "ratio_upper", "difference_lower",
                          "difference_upper")], digits = 3)
#>    group         metric ratio ratio_lower ratio_upper difference_lower
#> 1  Black selection_rate 0.963       0.573        1.46          -0.2236
#> 2  Black            tpr 0.915       0.468        1.48          -0.4000
#> 3  Black            fpr 0.811       0.265        1.55          -0.3311
#> 4  Black            ppv 1.677       0.789        3.20          -0.0813
#> 5  Black       accuracy 1.064       0.728        1.43          -0.1803
#> 6  Black          brier 1.303       0.838        1.96          -0.0318
#> 7  Black            auc 1.024       0.657        1.43          -0.2399
#> 8  Other selection_rate 0.810       0.549        1.14          -0.2387
#> 9  Other            tpr 0.748       0.433        1.16          -0.4420
#> 10 Other            fpr 0.753       0.409        1.22          -0.2794
#> 11 Other            ppv 1.438       0.807        2.57          -0.0867
#> 12 Other       accuracy 1.020       0.789        1.30          -0.1398
#> 13 Other          brier 1.181       0.871        1.61          -0.0283
#> 14 Other            auc 0.988       0.747        1.28          -0.1883
#>    difference_upper
#> 1            0.1955
#> 2            0.2778
#> 3            0.1953
#> 4            0.5415
#> 5            0.2348
#> 6            0.1624
#> 7            0.2658
#> 8            0.0637
#> 9            0.0913
#> 10           0.0752
#> 11           0.3983
#> 12           0.1643
#> 13           0.0976
#> 14           0.1650
```

Some point ratios are far from 1: the Black group has a PPV 1.68 times
that of the White group, and the Other group a TPR 0.75 times as high.
Every one of these intervals crosses 0.8 or 1.25, so none of them
settles on which side of the band \[0.8, 1.25\] the ratio lies.

## The report

``` r

fairness_report(fd, ci = TRUE, n_boot = 2000, seed = 2026)
#> 
#> ── Fairness Report
#> Reference group: "White"
#> 
#> ! 5 disparity flag(s):
#> Black / ppv: ratio = 1.677
#> Black / brier: ratio = 1.303
#> Other / tpr: ratio = 0.748
#> Other / fpr: ratio = 0.753
#> Other / ppv: ratio = 1.438
#> 
#> Ratio intervals at level 0.95
#> ℹ 14 comparison(s) inconclusive (interval crosses a band limit):
#> Black / selection_rate: ratio = 0.963 [0.573, 1.46]
#> Black / tpr: ratio = 0.915 [0.468, 1.481]
#> Black / fpr: ratio = 0.811 [0.265, 1.551]
#> Black / ppv: ratio = 1.677 [0.789, 3.2]
#> Black / accuracy: ratio = 1.064 [0.728, 1.432]
#> Black / brier: ratio = 1.303 [0.838, 1.961]
#> Black / auc: ratio = 1.024 [0.657, 1.43]
#> Other / selection_rate: ratio = 0.81 [0.549, 1.14]
#> Other / tpr: ratio = 0.748 [0.433, 1.161]
#> Other / fpr: ratio = 0.753 [0.409, 1.219]
#> Other / ppv: ratio = 1.438 [0.807, 2.574]
#> Other / accuracy: ratio = 1.02 [0.789, 1.303]
#> Other / brier: ratio = 1.181 [0.871, 1.61]
#> Other / auc: ratio = 0.988 [0.747, 1.283]
#> 
#> 5 ratios of other metrics to the reference group are outside the [0.8, 1.25]
#> band. Rates at the decision threshold (TPR and FPR) change with the threshold:
#> threshold_optimize() searches a threshold for each group, and
#> calibration_metrics() shows whether a group needs recalibration instead.
#> Predictive values (PPV) also depend on how common the outcome is in each group;
#> calibration_metrics() shows whether the predicted risks match the observed
#> outcomes. The Brier score reflects calibration and discrimination, and how
#> common the outcome is; no threshold changes it, and calibration_metrics() shows
#> the calibration part. Of the 14 ratio intervals, 0 lie wholly outside [0.8,
#> 1.25], 14 cross a band limit and are inconclusive, and 0 lie wholly within it.
```

The report flags five comparisons, those whose point ratio lies outside
\[0.8, 1.25\]: the PPV and the Brier score of the Black group, and the
TPR, the FPR and the PPV of the Other group. `fairness_report(fd)`
without intervals flags the same five. The intervals classify all 14
comparisons as inconclusive, the five flagged ones included. The reading
to take away is that this cohort cannot resolve a ratio of 0.8 or 1.25
for any of these seven metrics.

## Calibration

Threshold metrics depend on the threshold; calibration does not.
[`calibration_metrics()`](https://cuiweig.github.io/clinicalfair/reference/calibration_metrics.md)
compares observed with expected events in each group.

``` r

cal <- calibration_metrics(fd)
oe <- cal$metric == "oe_ratio"
print(as.data.frame(cal)[oe, c("group", "value", "ci_lower", "ci_upper",
                               "events", "expected", "ratio",
                               "ratio_lower", "ratio_upper")], digits = 3)
#>   group value ci_lower ci_upper events expected ratio ratio_lower ratio_upper
#> 1 Black 1.530    0.976     2.40     11     7.19  2.04       1.151        3.62
#> 4 Other 1.191    0.874     1.63     25    20.98  1.59       0.991        2.55
#> 7 White 0.749    0.525     1.07     23    30.69  1.00          NA          NA
```

Here the audit does find something. The model expects 30.7 low-birth-
weight births in the White group and 23 occurred, an observed-to-
expected ratio of 0.75; in the Black group it expects 7.19 and 11
occurred, a ratio of 1.53. The interval of each of these two ratios
includes 1, so on its own neither group’s count of events is shown to
differ from the expected count. The ratio of the two ratios is 2.04,
with an interval from 1.15 to 3.62 that excludes 1: compared with the
White group, the model puts the Black group’s risk too low.

``` r

print(as.data.frame(cal)[!oe, c("group", "metric", "value", "ci_lower",
                                "ci_upper", "difference",
                                "difference_lower", "difference_upper")],
      digits = 3)
#>   group                metric  value ci_lower ci_upper difference
#> 2 Black calibration_intercept  0.707  -0.1082   1.5221      1.175
#> 3 Black     calibration_slope  0.896  -0.4295   2.2218      0.280
#> 5 Other calibration_intercept  0.298  -0.2254   0.8218      0.766
#> 6 Other     calibration_slope  0.770   0.0254   1.5153      0.155
#> 8 White calibration_intercept -0.468  -0.9731   0.0376      0.000
#> 9 White     calibration_slope  0.616   0.0819   1.1497      0.000
#>   difference_lower difference_upper
#> 2           0.2156             2.13
#> 3          -1.1488             1.71
#> 5           0.0382             1.49
#> 6          -0.7620             1.07
#> 8               NA               NA
#> 9               NA               NA
```

The calibration intercept says the same thing on the log-odds scale:
0.71 in the Black group against -0.47 in the White group, a difference
of 1.17 with an interval from 0.22 to 2.13 that excludes zero. The Black
group, however, has 11 events, just above the limit of 10 below which
[`calibration_metrics()`](https://cuiweig.github.io/clinicalfair/reference/calibration_metrics.md)
gives no interval for intercept and slope. Its Wald intervals, and the
intervals of the comparisons that involve it, are therefore rough, and
the conclusion that the model puts its risk too low is tentative. The
Other group is a borderline case. Its intercept exceeds that of the
White group by 0.77, with an interval from 0.04 to 1.49 that only just
excludes zero, while the ratio of its observed-to-expected ratio to that
of the White group is 1.59, with an interval from 0.99 to 2.55 that only
just includes 1. The slopes are all below 1 and their intervals are
wide, so the cohort does not say whether the risks are too spread out in
one group more than in another.

## Plots

``` r

autoplot(fm)
```

![](low-birth-weight_files/figure-html/plot-disparity-1.png)

``` r

plot_roc(fd)
```

![](low-birth-weight_files/figure-html/plot-roc-1.png)

The curves cross one another, and that of the Black group, drawn from 11
positive and 15 negative records, moves in large steps. The three AUC
values lie between 0.67 and 0.70, and every one of their intervals
overlaps the other two.

``` r

plot_calibration(fd, n_bins = 4, binning = "quantile", ci = TRUE)
```

![](low-birth-weight_files/figure-html/plot-calibration-1.png)

Four quantile bins put about a quarter of each group in each bin, which
for the 26 records of the Black group means six or seven. Four
equal-width bins leave that group two bins, both below a predicted risk
of 0.5. The Wilson intervals show how little one bin of this cohort
carries: in the Black group each spans at least 0.48 of the scale and
three of the four span more than half of it, against a widest span of
0.36 in the White group, whose bins hold 24 records each.

## Thresholds chosen on one half, judged on the other

[`threshold_optimize()`](https://cuiweig.github.io/clinicalfair/reference/threshold_optimize.md)
searches a grid of thresholds for the one that brings each group closest
to a pooled target. Choosing and judging thresholds on the same records
overstates how well they work, and so does choosing them on risks from a
model that was fitted with the records they are then judged on. The
cross-validated risks above are of that kind: the model that scored a
record in folds 1 to 5 was fitted with all of folds 6 to 10. So folds 1
to 5 form a development half and folds 6 to 10 a held-out half, and the
held-out half plays no part in the model or in the search. The search
runs on risks from 5-fold cross-validation within the development half.

``` r

dev <- folds <= 5
bw_dev <- bw[dev, ]
risk_dev <- numeric(nrow(bw_dev))
for (f in 1:5) {
  in_f <- folds[dev] == f
  fit <- glm(form, family = binomial, data = bw_dev[!in_f, ])
  risk_dev[in_f] <- predict(fit, newdata = bw_dev[in_f, ],
                            type = "response")
}
mit <- threshold_optimize(
  fairness_data(risk_dev, bw_dev$low, bw_dev$race, threshold = 0.3)
)
mit$thresholds
#> Black Other White 
#>  0.38  0.25  0.30
```

The search raises the threshold of the Black group from 0.3 to 0.38,
lowers that of the Other group to 0.25, and leaves the White group at
0.3. The held-out records are scored by one model fitted on the whole
development half, and passing the thresholds to
[`fairness_data()`](https://cuiweig.github.io/clinicalfair/reference/fairness_data.md)
evaluates them on those records.

``` r

fit_dev <- glm(form, family = binomial, data = bw_dev)
risk_held <- predict(fit_dev, newdata = bw[!dev, ], type = "response")

at_one <- fairness_data(risk_held, bw$low[!dev], bw$race[!dev],
                        threshold = 0.3)
by_group <- fairness_data(risk_held, bw$low[!dev], bw$race[!dev],
                          threshold = mit$thresholds)

rates <- function(x) {
  m <- fairness_metrics(x, metrics = c("selection_rate", "tpr", "fpr"))
  as.data.frame(m)[, c("group", "metric", "value", "ratio")]
}
print(rates(at_one), digits = 3)
#>   group         metric value ratio
#> 1 Black selection_rate 0.545 1.000
#> 2 Black            tpr 0.500 1.000
#> 3 Black            fpr 0.571 1.000
#> 4 Other selection_rate 0.265 0.485
#> 5 Other            tpr 0.250 0.500
#> 6 Other            fpr 0.273 0.477
#> 7 White selection_rate 0.388 0.711
#> 8 White            tpr 0.500 1.000
#> 9 White            fpr 0.343 0.600
print(rates(by_group), digits = 3)
#>   group         metric value ratio
#> 1 Black selection_rate 0.364 0.589
#> 2 Black            tpr 0.500 0.750
#> 3 Black            fpr 0.286 0.484
#> 4 Other selection_rate 0.618 1.000
#> 5 Other            tpr 0.667 1.000
#> 6 Other            fpr 0.591 1.000
#> 7 White selection_rate 0.388 0.628
#> 8 White            tpr 0.500 0.750
#> 9 White            fpr 0.343 0.580
```

At the one threshold of 0.3 the Black group has the highest selection
rate on these 94 records, 0.545, and is the reference; the Other group
has the lowest, 0.265. At the group-specific thresholds the order is
reversed. The Other group is selected most often, at 0.618, and becomes
the reference, and the Black group least often, at 0.364. The ratios in
the two tables are therefore to different groups.

The search aims at the TPR and the FPR pooled over all groups at 0.3. On
the held-out half these are 0.4 and 0.344. The higher threshold brings
the Black group closer to them: its FPR falls from 0.571 to 0.286 and
its TPR stays at 0.5. The lower threshold carries the Other group past
them: its TPR rises from 0.25 to 0.667 and its FPR from 0.273 to 0.591.
On the development half the same change moved that group’s FPR only from
0.2 to 0.35 and left its TPR as it was. Twelve of the 34 held-out risks
of the Other group lie from 0.25 up to 0.3, against 3 of its 33
development risks. Summed over the two rates, the gap between the Black
group and the pooled rates falls from 0.33 to 0.16, and that of the
Other group grows from 0.22 to 0.51. On the development half both gaps
fell, which is what the search was asked to do.

Thresholds chosen on 95 records follow the chance features of those
records, which is why they have to be judged on others. The same holds
for a model fitted on them. All four mothers with hypertension in the
development half had a low-birth-weight baby, so the model fitted there
gives every mother with hypertension a risk close to 1; five of the
eight in the held-out half did not have one. A threshold which differs
by group also means treating two people with the same predicted risk
differently because of the attribute they were grouped by. That is a
legal and ethical question as much as a statistical one, and better
numbers would not answer it.

## What this does not settle

The audit measures how the fitted risks behave across three recorded
groups in one hospital’s 189 births; it does not establish why the
calibration differs, whether the groups are comparable in anything other
than the five predictors, or what decision the risks should feed into.
