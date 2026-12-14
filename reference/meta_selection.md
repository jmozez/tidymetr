# Step-function selection model for publication bias

Fits the random-effects step-function selection model of Vevea and
Hedges (1995). Studies are assumed to be published with a probability
that depends on their one-sided p-value: a study with p below the first
step (by default 0.025, a significant two-sided result in the expected
direction) has relative probability 1, and studies in each later
interval have relative probability \\\delta_j\\, estimated by maximum
likelihood together with the mean effect (or meta-regression
coefficients) and \\\tau^2\\. With one step this is the three-parameter
selection model (3PSM), which performs well among publication-bias
adjustments in simulations (Carter et al. 2019) and is one of the two
components of robust Bayesian meta-analysis (Bartos et al. 2023). A
likelihood-ratio test compares it with the model without selection.

## Usage

``` r
meta_selection(
  .data,
  yi = .yi,
  vi = .vi,
  mods = NULL,
  steps = 0.025,
  alternative = c("greater", "less"),
  method = c("ML", "FE"),
  level = 0.95
)
```

## Arguments

- .data:

  A
  [`<meta_es>`](https://tidymetr.in4metrix.dev/reference/new_meta_es.md)
  or data frame with effect sizes and their sampling variances.

- yi, vi:

  \<[`data-masking`](https://rlang.r-lib.org/reference/args_data_masking.html)\>
  Effect sizes and sampling variances.

- mods:

  An optional one-sided formula of moderators.

- steps:

  Increasing one-sided p-value cut points between 0 and 1.

- alternative:

  Direction of the expected effect: `"greater"` when positive effects
  are the ones authors hope for, `"less"` when negative effects are (for
  example a lower risk ratio for a treatment).

- method:

  `"ML"` estimates \\\tau^2\\ by maximum likelihood (a random-effects
  selection model); `"FE"` fixes it at 0 (a common-effect selection
  model).

- level:

  Confidence level.

## Value

A tibble of class `meta_selection` with the coefficients (`term`,
`estimate`, `std.error`, `statistic`, `p.value`, `conf.low`,
`conf.high`); the selection weights, \\\tau^2\\, the likelihood-ratio
test and the unadjusted estimate are in attribute `"selection"`, and
[`glance()`](https://generics.r-lib.org/reference/glance.html) returns
them in one row.

## Details

With `method = "FE"`, \\\tau^2\\ is fixed at 0 and the model is a
common-effect selection model (Hedges 1992); the model without selection
it is compared with is then a common-effect model too.

Selection models need p-values in every interval; with few studies
(fewer than about 20) estimates are unstable, so report the adjusted
estimate as a sensitivity analysis beside the unadjusted one.

Results match `metafor::selmodel(type = "stepfun")` in the test suite.

## References

Hedges, L. V. (1992). Modeling publication selection effects in
meta-analysis. *Statistical Science*, 7(2), 246-255.
[doi:10.1214/ss/1177011364](https://doi.org/10.1214/ss/1177011364)

Vevea, J. L. and Hedges, L. V. (1995). A general linear model for
estimating effect size in the presence of publication bias.
*Psychometrika*, 60(3), 419-435.
[doi:10.1007/BF02294384](https://doi.org/10.1007/BF02294384)

Carter, E. C., Schonbrodt, F. D., Gervais, W. M. and Hilgard, J. (2019).
Correcting for bias in psychology: a comparison of meta-analytic
methods. *Advances in Methods and Practices in Psychological Science*,
2(2), 115-144.
[doi:10.1177/2515245919847196](https://doi.org/10.1177/2515245919847196)

Bartos, F., Maier, M., Wagenmakers, E.-J., Doucouliagos, H. and Stanley,
T. D. (2023). Robust Bayesian meta-analysis: model-averaging across
complementary publication bias adjustment methods. *Research Synthesis
Methods*, 14(1), 99-116.
[doi:10.1002/jrsm.1594](https://doi.org/10.1002/jrsm.1594)

## Examples

``` r
# Conscientiousness and medication adherence: positive correlations
es <- meta_effect_size(adherence_cor, "ZCOR", r = ri, n = ni)
sel <- meta_selection(es, alternative = "greater")
sel
#> # Step-function selection model <meta_selection>, random-effects
#> # k = 16; steps at one-sided p = 0.025 (greater)
#> # tau^2 = 0.0056; unadjusted estimate 0.1487
#> # Test of selection: LRT(1) = 2.99, p = 0.0840
#> # A tibble: 1 × 7
#>   term    estimate std.error statistic p.value conf.low conf.high
#>   <chr>      <dbl>     <dbl>     <dbl>   <dbl>    <dbl>     <dbl>
#> 1 overall   0.0915    0.0444      2.06  0.0394  0.00443     0.179
#> # Selection weights:
#> # A tibble: 2 × 4
#>   interval           k delta std.error
#>   <chr>          <int> <dbl>     <dbl>
#> 1 p <= 0.025         9 1        NA    
#> 2 0.025 < p <= 1     7 0.240     0.200
glance(sel)
#> # A tibble: 1 × 8
#>    nobs    tau2 estimate unadjusted   lrt    df p.selection logLik
#>   <int>   <dbl>    <dbl>      <dbl> <dbl> <int>       <dbl>  <dbl>
#> 1    16 0.00556   0.0915      0.149  2.99     1      0.0840   11.3
# common-effect selection model
meta_selection(es, method = "FE")
#> # Step-function selection model <meta_selection>, common-effect
#> # k = 16; steps at one-sided p = 0.025 (greater)
#> # tau^2 = 0 (fixed); unadjusted estimate 0.1252
#> # Test of selection: LRT(1) = 5.08, p = 0.0241
#> # A tibble: 1 × 7
#>   term    estimate std.error statistic   p.value conf.low conf.high
#>   <chr>      <dbl>     <dbl>     <dbl>     <dbl>    <dbl>     <dbl>
#> 1 overall   0.0949    0.0240      3.95 0.0000771   0.0479     0.142
#> # Selection weights:
#> # A tibble: 2 × 4
#>   interval           k delta std.error
#>   <chr>          <int> <dbl>     <dbl>
#> 1 p <= 0.025         9 1        NA    
#> 2 0.025 < p <= 1     7 0.196     0.141
```
