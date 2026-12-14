# Get started with tidymetr

A meta-analysis has the same steps whatever the field: compute an effect
size for each study, pool them, ask how much they disagree and why,
check for small-study effects, and test how much the answer depends on
single studies. tidymetr does each step with one verb, and every result
is a tibble that works with dplyr, ggplot2 and the tidymodels.

``` r

library(tidymetr)
library(dplyr)
library(ggplot2)
```

## 1. Effect sizes

The `bcg_trials` data hold the 13 trials of the BCG vaccine against
tuberculosis (Colditz et al. 1994). Each row is a trial with the number
of cases in the vaccinated and control arms.
[`meta_effect_size()`](https://tidymetr.in4metrix.dev/reference/meta_effect_size.md)
turns them into log risk ratios (`.yi`) with their sampling variances
(`.vi`):

``` r

bcg <- meta_effect_size(
  bcg_trials, "RR",
  event1 = tpos, n1 = tpos + tneg,
  event2 = cpos, n2 = cpos + cneg,
  study = author
)
bcg |> select(author, year, ablat, .yi, .vi)
#> # A meta_es: 13 rows x 5 columns
#> # Measure:   log risk ratio
#>    author                year ablat     .yi     .vi
#>    <chr>                <int> <int>   <dbl>   <dbl>
#>  1 Aronson               1948    44 -0.889  0.326  
#>  2 Ferguson & Simes      1949    55 -1.59   0.195  
#>  3 Rosenthal et al       1960    42 -1.35   0.415  
#>  4 Hart & Sutherland     1977    52 -1.44   0.0200 
#>  5 Frimodt-Moller et al  1973    13 -0.218  0.0512 
#>  6 Stein & Aronson       1953    44 -0.786  0.00691
#>  7 Vandiviere et al      1973    19 -1.62   0.223  
#>  8 TPT Madras            1980    13  0.0120 0.00396
#>  9 Coetzee & Berjak      1968    27 -0.469  0.0564 
#> 10 Rosenthal et al       1961    42 -1.37   0.0730 
#> 11 Comstock et al        1974    18 -0.339  0.0124 
#> 12 Comstock & Webster    1969    33  0.446  0.533  
#> 13 Comstock et al        1976    33 -0.0173 0.0714
```

Other measures use the same call: `"SMD"` (Hedges’ g) and `"MD"` from
means and standard deviations, `"OR"` and `"IRR"` from counts, `"ZCOR"`
from correlations and `"PLO"` for proportions.

## 2. Pool the studies

[`meta_pool()`](https://tidymetr.in4metrix.dev/reference/meta_pool.md)
fits a random-effects model by restricted maximum likelihood. The
Hartung-Knapp-Sidik-Jonkman adjustment (`test = "hksj"`) gives better
coverage when there are few studies, and the prediction interval shows
where the effect of a new study is expected to lie:

``` r

fit <- meta_pool(bcg, method = "REML", test = "hksj")
fit
#> # Meta-analysis <meta_fit>
#> # Model: random effects, restricted maximum likelihood
#> # Measure: log risk ratio; k = 13
#> # tau^2 = 0.3132; I^2 = 92.22%; H^2 = 12.86
#> # Q(12) = 152.23, p < 0.0001
#> # 95% prediction interval: [-1.9960, 0.5670]
#> # Inference: Hartung-Knapp-Sidik-Jonkman t tests (df = 12)
#> # A tibble: 1 × 7
#>   term    estimate std.error statistic p.value conf.low conf.high
#>   <chr>      <dbl>     <dbl>     <dbl>   <dbl>    <dbl>     <dbl>
#> 1 overall   -0.715     0.181     -3.95 0.00192    -1.11    -0.321
```

Back on the risk-ratio scale:

``` r

tidy(fit) |>
  mutate(across(c(estimate, conf.low, conf.high), exp))
#> # A tibble: 1 × 7
#>   term    estimate std.error statistic p.value conf.low conf.high
#>   <chr>      <dbl>     <dbl>     <dbl>   <dbl>    <dbl>     <dbl>
#> 1 overall    0.489     0.181     -3.95 0.00192    0.330     0.726
```

The vaccine lowers the risk of tuberculosis by about half (RR 0.49), but
the studies disagree strongly (I² = 92%), and the prediction interval
crosses 1: in some settings the vaccine may not work.

``` r

autoplot(fit)
```

![](tidymetr_files/figure-html/forest-1.png)

## 3. Explain the heterogeneity

Trials far from the equator found larger effects. A meta-regression on
absolute latitude tests this:

``` r

reg <- meta_regress(bcg, ~ ablat)
tidy(reg)
#> # A tibble: 2 × 7
#>   term        estimate std.error statistic   p.value conf.low conf.high
#>   <chr>          <dbl>     <dbl>     <dbl>     <dbl>    <dbl>     <dbl>
#> 1 (Intercept)   0.251    0.249        1.01 0.313      -0.237     0.740 
#> 2 ablat        -0.0291   0.00720     -4.04 0.0000524  -0.0432   -0.0150
glance(reg) |> select(tau2, I2, R2, QM, p.QM)
#> # A tibble: 1 × 5
#>     tau2    I2    R2    QM      p.QM
#>    <dbl> <dbl> <dbl> <dbl>     <dbl>
#> 1 0.0763  68.4  75.6  16.4 0.0000524
```

Latitude explains most of the between-trial variance (R²). Categorical
moderators are compared with
[`meta_subgroup()`](https://tidymetr.in4metrix.dev/reference/meta_subgroup.md):

``` r

bcg |>
  mutate(allocation = alloc) |>
  meta_subgroup(allocation) |>
  tidy()
#> # A tibble: 3 × 10
#>   term       estimate std.error statistic p.value conf.low conf.high     k  tau2
#>   <chr>         <dbl>     <dbl>     <dbl>   <dbl>    <dbl>     <dbl> <int> <dbl>
#> 1 alternate    -0.541     0.282     -1.92 5.48e-2    -1.09    0.0111     2 0.133
#> 2 random       -0.971     0.276     -3.52 4.34e-4    -1.51   -0.430      7 0.393
#> 3 systematic   -0.424     0.360     -1.18 2.38e-1    -1.13    0.281      4 0.400
#> # ℹ 1 more variable: I2 <dbl>
```

## 4. Small-study effects

``` r

meta_egger(fit)
#> # A tibble: 1 × 11
#>   test  predictor model estimate std.error statistic    df p.value
#>   <chr> <chr>     <chr>    <dbl>     <dbl>     <dbl> <int>   <dbl>
#> 1 Egger sei       lm       -2.11      1.51     -1.40    11   0.189
#> # ℹ 3 more variables: limit_estimate <dbl>, limit_conf.low <dbl>,
#> #   limit_conf.high <dbl>
meta_trimfill(fit) |> tidy()
#> # A tibble: 1 × 7
#>   term    estimate std.error statistic p.value conf.low conf.high
#>   <chr>      <dbl>     <dbl>     <dbl>   <dbl>    <dbl>     <dbl>
#> 1 overall   -0.657     0.182     -3.62 0.00311    -1.05    -0.265
```

``` r

autoplot(meta_trimfill(fit), type = "funnel")
```

![](tidymetr_files/figure-html/funnel-1.png)

## 5. Sensitivity

Does any single trial drive the result?

``` r

meta_leave1out(bcg) |> arrange(estimate) |> head()
#> # A tibble: 6 × 12
#>   study      estimate std.error statistic p.value conf.low conf.high  tau2    I2
#>   <chr>         <dbl>     <dbl>     <dbl>   <dbl>    <dbl>     <dbl> <dbl> <dbl>
#> 1 TPT Madras   -0.795     0.180     -4.42 9.94e-6    -1.15    -0.442 0.273  87.0
#> 2 Comstock …   -0.778     0.186     -4.19 2.78e-5    -1.14    -0.414 0.304  92.3
#> 3 Frimodt-M…   -0.764     0.192     -3.98 6.76e-5    -1.14    -0.388 0.328  92.8
#> 4 Comstock …   -0.760     0.182     -4.17 3.01e-5    -1.12    -0.403 0.308  92.7
#> 5 Comstock …   -0.758     0.196     -3.87 1.08e-4    -1.14    -0.374 0.340  91.8
#> 6 Coetzee &…   -0.741     0.197     -3.77 1.64e-4    -1.13    -0.356 0.349  93.2
#> # ℹ 3 more variables: H2 <dbl>, QE <dbl>, p.QE <dbl>
```

## 6. Ask tidyvisor

With [tidyvisor](https://tidyvisor.in4metrix.dev) installed, the fitted
model is explained in plain sentences, with what to do next and how to
report it:

``` r

met_interpret(fit)
```

## Reporting

Report the effect measure, the estimator of between-study variance, the
test (z or Hartung-Knapp), the pooled estimate with its confidence and
prediction intervals, τ² and I², and follow PRISMA 2020 for the review
itself. Cite the package with `citation("tidymetr")`.
