# Plot fairness metrics disparity

Draws each group's value of every metric as a bar, one panel per metric,
with the reference group named in the caption.

## Usage

``` r
# S3 method for class 'fairness_metrics'
autoplot(object, type = "disparity", ...)
```

## Arguments

- object:

  A `fairness_metrics` object.

- type:

  Plot type. `"disparity"` is the default and the only type this method
  draws. A `fairness_metrics` object holds the metric values and not the
  records, so ROC and calibration curves cannot be drawn from it:
  `"roc"` and `"calibration"` are an error that points to
  [`plot_roc()`](https://cuiweig.github.io/clinicalfair/reference/plot_roc.md)
  and
  [`plot_calibration()`](https://cuiweig.github.io/clinicalfair/reference/plot_calibration.md),
  which take the
  [fairness_data](https://cuiweig.github.io/clinicalfair/reference/fairness_data.md)
  object.

- ...:

  Additional arguments (unused).

## Value

A ggplot object.

## Details

The bars show the `value` column. Ratios, differences and intervals are
not drawn. Values that are not estimable have no bar and are counted in
the caption.

## Examples

``` r
# \donttest{
set.seed(42)
fd <- fairness_data(
  predictions = c(runif(100, 0.2, 0.8), runif(100, 0.3, 0.9)),
  labels = c(rbinom(100, 1, 0.3), rbinom(100, 1, 0.5)),
  protected_attr = rep(c("A", "B"), each = 100)
)
fm <- fairness_metrics(fd)
autoplot(fm)

# }
```
