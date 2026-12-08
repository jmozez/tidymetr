# Robust variance estimation for dependent effect sizes

Fits a meta-analysis or meta-regression of effect sizes that are
dependent within clusters (several outcomes, time points or groups per
study) and tests the coefficients with cluster-robust standard errors.
The working model is the correlated and hierarchical effects (CHE) model
of Pustejovsky and Tipton (2022): sampling errors are correlated within
a cluster with correlation `rho`, and true effects vary between clusters
(\\\tau^2\\) and within clusters (\\\omega^2\\), both estimated by
restricted maximum likelihood. `model = "CE"` drops the within-cluster
variance (the correlated effects model).

## Usage

``` r
meta_rve(
  .data,
  cluster,
  yi = .yi,
  vi = .vi,
  mods = NULL,
  rho = 0.8,
  model = c("CHE", "CE"),
  level = 0.95,
  study = NULL
)
```

## Arguments

- .data:

  A
  [`<meta_es>`](https://tidymetr.in4metrix.dev/reference/new_meta_es.md)
  or data frame with effect sizes and their sampling variances, or a
  [`<meta_fit>`](https://tidymetr.in4metrix.dev/reference/new_meta_fit.md)
  to make robust (see "Robust tests for an existing fit").

- cluster:

  \<[`data-masking`](https://rlang.r-lib.org/reference/args_data_masking.html)\>
  The cluster (usually the study) within which effect sizes are
  dependent. Optional when `.data` is a
  [`meta_multilevel()`](https://tidymetr.in4metrix.dev/reference/meta_multilevel.md)
  fit.

- yi, vi:

  \<[`data-masking`](https://rlang.r-lib.org/reference/args_data_masking.html)\>
  Effect sizes and sampling variances.

- mods:

  An optional one-sided formula of moderators.

- rho:

  Assumed correlation between the sampling errors of effect sizes from
  the same cluster.

- model:

  `"CHE"` (correlated and hierarchical effects) or `"CE"` (correlated
  effects).

- level:

  Confidence level.

- study:

  \<[`data-masking`](https://rlang.r-lib.org/reference/args_data_masking.html)\>
  Optional study labels.

## Value

A
[`<meta_fit>`](https://tidymetr.in4metrix.dev/reference/new_meta_fit.md)
whose coefficient table has cluster-robust standard errors,
Satterthwaite degrees of freedom (`df`), t statistics, p-values and
confidence intervals. Details of the robust inference are in `robust` of
the fit information.

## Details

Inference does not rely on the working model being right: standard
errors use the CR2 bias-reduced sandwich estimator and t tests use
Satterthwaite degrees of freedom (Pustejovsky and Tipton 2018), which
keep the error rate near its nominal level even with few clusters. When
the degrees of freedom of a coefficient are below 4, its test is not
trustworthy and a warning says so (Tipton 2015). Because `rho` is rarely
known, try a few values (for example 0.4, 0.6, 0.8) as a sensitivity
analysis.

Results match
[`metafor::rma.mv()`](https://wviechtb.github.io/metafor/reference/rma.mv.html)
with `clubSandwich::coef_test(vcov = "CR2")` in the test suite.

## Robust tests for an existing fit

When `.data` is a
[`<meta_fit>`](https://tidymetr.in4metrix.dev/reference/new_meta_fit.md)
from
[`meta_pool()`](https://tidymetr.in4metrix.dev/reference/meta_pool.md),
[`meta_regress()`](https://tidymetr.in4metrix.dev/reference/meta_regress.md)
or
[`meta_multilevel()`](https://tidymetr.in4metrix.dev/reference/meta_multilevel.md)
(without a phylogenetic correlation matrix), `meta_rve()` does not fit a
new model. It keeps the estimates and uses the fitted model as the
working model (its marginal covariance, or \\v_i + \tau^2\\ for a
univariate model), and replaces the standard errors, tests and
confidence intervals with CR2 cluster-robust ones with Satterthwaite
degrees of freedom, as `clubSandwich::coef_test(vcov = "CR2")` does for
a `metafor` model. This protects inference when the model ignores or
misstates dependence between effect sizes. `cluster` is a column of the
data used for the fit; for
[`meta_multilevel()`](https://tidymetr.in4metrix.dev/reference/meta_multilevel.md)
fits it defaults to the outer level. `yi`, `vi`, `mods`, `rho`, `model`
and `study` do not apply.

## References

Pustejovsky, J. E. and Tipton, E. (2018). Small-sample methods for
cluster-robust variance estimation and hypothesis testing in fixed
effects models. *Journal of Business & Economic Statistics*, 36(4),
672-683.
[doi:10.1080/07350015.2016.1247004](https://doi.org/10.1080/07350015.2016.1247004)

Pustejovsky, J. E. and Tipton, E. (2022). Meta-analysis with robust
variance estimation: expanding the range of working models. *Prevention
Science*, 23(3), 425-438.
[doi:10.1007/s11121-021-01246-3](https://doi.org/10.1007/s11121-021-01246-3)

Tipton, E. (2015). Small sample adjustments for robust variance
estimation with meta-regression. *Psychological Methods*, 20(3),
375-393. [doi:10.1037/met0000011](https://doi.org/10.1037/met0000011)

## See also

[`meta_multilevel()`](https://tidymetr.in4metrix.dev/reference/meta_multilevel.md)
for model-based inference with nested effect sizes;
[`meta_pool()`](https://tidymetr.in4metrix.dev/reference/meta_pool.md)
and
[`meta_regress()`](https://tidymetr.in4metrix.dev/reference/meta_regress.md)
for fits that `meta_rve()` can make robust.

## Examples

``` r
# Effects of modified school calendars: 56 schools in 11 districts
fit <- meta_rve(school_calendar, cluster = district, yi = yi, vi = vi)
fit
#> # Multilevel meta-analysis <meta_fit>
#> # Model: REML with 2 random effect levels
#> # Measure: generic effect size; k = 56
#> # sigma^2 (district) = 0.0534
#> # sigma^2 (effect) = 0.0542
#> # Q(55) = 578.86, p < 0.0001
#> # Inference: cluster-robust (CR2) t tests with Satterthwaite df; CHE working model (rho = 0.8), 11 clusters
#> # A tibble: 1 × 8
#>   term    estimate std.error statistic    df p.value conf.low conf.high
#>   <chr>      <dbl>     <dbl>     <dbl> <dbl>   <dbl>    <dbl>     <dbl>
#> 1 overall    0.191    0.0869      2.20  9.37  0.0539 -0.00398     0.387
# sensitivity to the assumed correlation
sapply(c(0.4, 0.6, 0.8), function(r) {
  meta_rve(school_calendar, district, yi = yi, vi = vi, rho = r)$estimate
})
#> [1] 0.1898253 0.1910110 0.1913848

# Robust tests for an existing fit: the multilevel model as working model
ml <- meta_multilevel(school_calendar, yi = yi, vi = vi,
  cluster = district, within = school)
meta_rve(ml)
#> # Multilevel meta-analysis <meta_fit>
#> # Model: REML with 2 random effect levels
#> # Measure: generic effect size; k = 56
#> # sigma^2 (district) = 0.0651
#> # sigma^2 (school) = 0.0327
#> # Q(55) = 578.86, p < 0.0001
#> # 95% prediction interval: [-0.4502, 0.8197]
#> # Inference: cluster-robust (CR2) t tests with Satterthwaite df; working model from the fit, 11 clusters
#> # A tibble: 1 × 8
#>   term    estimate std.error statistic    df p.value conf.low conf.high
#>   <chr>      <dbl>     <dbl>     <dbl> <dbl>   <dbl>    <dbl>     <dbl>
#> 1 overall    0.185    0.0845      2.19  9.86  0.0540 -0.00383     0.373
# a univariate model that ignores the clustering, made robust
meta_pool(school_calendar, yi = yi, vi = vi) |>
  meta_rve(cluster = district)
#> # Meta-analysis <meta_fit>
#> # Model: random effects, restricted maximum likelihood
#> # Measure: generic effect size; k = 56
#> # tau^2 = 0.0884; I^2 = 94.70%; H^2 = 18.89
#> # Q(55) = 578.86, p < 0.0001
#> # 95% prediction interval: [-0.4612, 0.7171]
#> # Inference: cluster-robust (CR2) t tests with Satterthwaite df; working model from the fit, 11 clusters
#> # A tibble: 1 × 8
#>   term    estimate std.error statistic    df p.value conf.low conf.high
#>   <chr>      <dbl>     <dbl>     <dbl> <dbl>   <dbl>    <dbl>     <dbl>
#> 1 overall    0.128    0.0782      1.64  7.37   0.144  -0.0552     0.311
```
