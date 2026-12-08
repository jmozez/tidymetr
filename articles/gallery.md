# Gallery

Every display tidymetr draws, with the code. All are ggplot2 objects, so
`+ theme()`, `+ labs()` and
[`ggsave()`](https://ggplot2.tidyverse.org/reference/ggsave.html) work
as usual.

``` r

library(tidymetr)
library(ggplot2)
bcg <- meta_effect_size(bcg_trials, "RR",
  event1 = tpos, n1 = tpos + tneg, event2 = cpos, n2 = cpos + cneg,
  study = author
)
fit <- meta_pool(bcg, test = "hksj")
```

## Forest plot

Study estimates with confidence intervals, squares sized by weight, and
the pooled estimate as a diamond with the prediction interval.

``` r

autoplot(fit)
```

![](gallery_files/figure-html/forest-1.png)

## Forest plot by subgroup

``` r

autoplot(meta_subgroup(bcg, alloc))
```

![](gallery_files/figure-html/subgroup-1.png)

## Funnel plot with trim-and-fill

Studies imputed by trim-and-fill are drawn as open circles.

``` r

autoplot(meta_trimfill(fit), type = "funnel")
```

![](gallery_files/figure-html/funnel-1.png)

## Baujat plot

Which studies add most to the heterogeneity, and which move the pooled
estimate most.

``` r

autoplot(fit, type = "baujat")
```

![](gallery_files/figure-html/baujat-1.png)

## Radial (Galbraith) plot

``` r

autoplot(fit, type = "radial")
```

![](gallery_files/figure-html/radial-1.png)

## Standardised mean differences

Length of hospital stay after stroke in specialist and general care
(`stroke_los`):

``` r

stroke <- meta_effect_size(stroke_los, "SMD",
  m1 = m1, sd1 = sd1, n1 = n1, m2 = m2, sd2 = sd2, n2 = n2, study = source
)
autoplot(meta_pool(stroke))
```

![](gallery_files/figure-html/smd-1.png)

## Three-level model

Effects of a modified school calendar, with schools nested in districts
(`school_calendar`):

``` r

ml <- meta_multilevel(school_calendar, cluster = district, yi = yi, vi = vi)
tidy(ml)
#> # A tibble: 1 × 7
#>   term    estimate std.error statistic p.value conf.low conf.high
#>   <chr>      <dbl>     <dbl>     <dbl>   <dbl>    <dbl>     <dbl>
#> 1 overall    0.185    0.0846      2.18  0.0289   0.0190     0.350
glance(ml)
#> # A tibble: 1 × 25
#>   model_type  nobs method test   tau2 tau2.low tau2.high   tau    I2    H2    R2
#>   <chr>      <int> <chr>  <chr> <dbl>    <dbl>     <dbl> <dbl> <dbl> <dbl> <dbl>
#> 1 multilevel    56 REML   z        NA       NA        NA    NA  95.2    NA    NA
#> # ℹ 14 more variables: QE <dbl>, df.residual <int>, p.QE <dbl>, QM <dbl>,
#> #   p.QM <dbl>, pred.low <dbl>, pred.high <dbl>, logLik <dbl>, AIC <dbl>,
#> #   BIC <dbl>, sigma2_district <dbl>, I2_district <dbl>, sigma2_effect <dbl>,
#> #   I2_effect <dbl>
```

## Network meta-analysis

Smoking cessation: four interventions compared in 24 trials
(`smoking_cessation`).

``` r

pw <- meta_pairwise(smoking_cessation, study = study, treatment = trt,
  measure = "OR", event = xi, n = ni
)
net <- meta_network(pw, study = study, treat1 = treat1, treat2 = treat2,
  reference = "no_contact",
  small_values = "bad" # quitting: larger odds are better
)
net
#> # Network meta-analysis <meta_nma>
#> # Model: random effects, restricted maximum likelihood; reference: no_contact
#> # Measure: log odds ratio; 24 studies, 4 treatments, 8 designs
#> # tau^2 = 0.4502; Q(23) = 202.62, p < 0.0001
#> # Inconsistency between designs: Q(7) = 15.22, p = 0.0333
#> # A tibble: 4 × 6
#>   treatment      estimate std.error conf.low conf.high pscore
#>   <chr>             <dbl>     <dbl>    <dbl>     <dbl>  <dbl>
#> 1 no_contact        0        NA       NA         NA    0.0411
#> 2 grp_counseling    0.869     0.372    0.139      1.60 0.847 
#> 3 ind_counseling    0.709     0.195    0.326      1.09 0.716 
#> 4 self_help         0.397     0.329   -0.247      1.04 0.396
```

``` r

autoplot(net, type = "netgraph")
```

![](gallery_files/figure-html/netgraph-1.png)

``` r

autoplot(net, type = "forest")
```

![](gallery_files/figure-html/netforest-1.png)
