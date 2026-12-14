# Bayesian random-effects meta-analysis

`meta_bayes()` fits the normal-normal random-effects model in a Bayesian
framework, with a normal (or flat) prior for the mean effect \\\mu\\ and
a weakly informative half-normal or half-Cauchy prior for the
heterogeneity \\\tau\\. The posterior is computed exactly by numerical
integration over \\\tau\\, with \\\mu\\ integrated analytically, as in
the bayesmeta package (Rover 2020), so there is no Markov chain Monte
Carlo and no sampling error. This is particularly useful with few
studies, where \\\tau\\ is poorly estimated and frequentist intervals
can be too narrow (Friede et al. 2017; Rover et al. 2021).

## Usage

``` r
meta_bayes(
  .data,
  yi = .yi,
  vi = .vi,
  mu_mean = 0,
  mu_sd = Inf,
  tau_prior = c("half_normal", "half_cauchy"),
  tau_scale = 0.5,
  level = 0.95
)
```

## Arguments

- .data:

  A data frame,
  [`<meta_es>`](https://tidymetr.in4metrix.dev/reference/new_meta_es.md)
  or
  [`<meta_fit>`](https://tidymetr.in4metrix.dev/reference/new_meta_fit.md)
  from
  [`meta_pool()`](https://tidymetr.in4metrix.dev/reference/meta_pool.md).

- yi, vi:

  \<[`data-masking`](https://rlang.r-lib.org/reference/args_data_masking.html)\>
  Columns holding the effect sizes and sampling variances. Default to
  `.yi` and `.vi`.

- mu_mean, mu_sd:

  Mean and standard deviation of the normal prior for \\\mu\\.
  `mu_sd = Inf` (the default) gives a flat prior.

- tau_prior:

  `"half_normal"` or `"half_cauchy"`.

- tau_scale:

  Scale of the heterogeneity prior.

- level:

  Probability of the equal-tailed credible intervals.

## Value

A tibble with rows `overall` (\\\mu\\), `tau` and `prediction` (the
effect in a new study), giving the posterior `estimate` (median),
`mean`, `sd`, `conf.low` and `conf.high`. The attribute
`"prob_positive"` holds the posterior probability that \\\mu \> 0\\, and
`"posterior"` the marginal posterior density of \\\tau\\ on a grid.

## Details

The scale of the heterogeneity prior must suit the effect measure: a
half-normal prior with scale 0.5 is a common weakly informative choice
for log odds ratios, log risk ratios and standardised mean differences
(Rover et al. 2021).

## References

Rover, C. (2020). Bayesian random-effects meta-analysis using the
bayesmeta R package. *Journal of Statistical Software*, 93(6), 1-51.
[doi:10.18637/jss.v093.i06](https://doi.org/10.18637/jss.v093.i06)

Rover, C., Bender, R., Dias, S., Schmid, C. H., Schmidli, H., Sturtz,
S., Weber, S. and Friede, T. (2021). On weakly informative prior
distributions for the heterogeneity parameter in Bayesian random-effects
meta-analysis. *Research Synthesis Methods*, 12(4), 448-474.
[doi:10.1002/jrsm.1475](https://doi.org/10.1002/jrsm.1475)

Friede, T., Rover, C., Wandel, S. and Neuenschwander, B. (2017).
Meta-analysis of few small studies in orphan diseases. *Research
Synthesis Methods*, 8(1), 79-91.
[doi:10.1002/jrsm.1217](https://doi.org/10.1002/jrsm.1217)

## Examples

``` r
bcg <- meta_effect_size(bcg_trials, "RR",
  event1 = tpos, n1 = tpos + tneg, event2 = cpos, n2 = cpos + cneg
)
meta_bayes(bcg)
#> # A tibble: 3 × 6
#>   term       estimate   mean    sd conf.low conf.high
#>   <chr>         <dbl>  <dbl> <dbl>    <dbl>     <dbl>
#> 1 overall      -0.709 -0.712 0.187   -1.09     -0.347
#> 2 tau           0.554  0.572 0.143    0.346     0.902
#> 3 prediction   -0.708 -0.712 0.619   -1.96      0.517
meta_bayes(bcg, mu_sd = 4, tau_prior = "half_cauchy", tau_scale = 0.5)
#> # A tibble: 3 × 6
#>   term       estimate   mean    sd conf.low conf.high
#>   <chr>         <dbl>  <dbl> <dbl>    <dbl>     <dbl>
#> 1 overall      -0.708 -0.711 0.192   -1.10     -0.337
#> 2 tau           0.563  0.588 0.162    0.346     0.973
#> 3 prediction   -0.708 -0.711 0.639   -2.00      0.561
```
