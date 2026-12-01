# tidymetr (development version)

* New `meta_robust()` gives cluster-robust standard errors with the CR2
  small-sample correction and Satterthwaite degrees of freedom (Tipton
  2015; Pustejovsky and Tipton 2018) for pooled, meta-regression and
  multilevel fits. Results match `clubSandwich::coef_test()`.
* New `meta_selection()` fits step-function selection models for
  publication bias (Vevea and Hedges 1995), including the three-parameter
  selection model, with a likelihood-ratio test. Results match
  `metafor::selmodel()`.
* New `meta_bayes()` fits Bayesian random-effects meta-analysis with
  half-normal or half-Cauchy heterogeneity priors by exact numerical
  integration (Rover 2020), giving posterior summaries for the mean, the
  heterogeneity and the effect in a new study.
* Much faster on large meta-analyses, with unchanged results:
  - The univariate engine (`meta_pool()`, `meta_regress()`,
    `meta_subgroup()` and the bias and sensitivity functions) no longer
    builds k x k matrices: the REML score, information and Q statistics are
    computed from p x p cross-products. 3,000 effect sizes now pool in 0.01
    seconds instead of 11, and `meta_leave1out()` takes 26 seconds instead
    of more than 4 minutes.
  - `meta_multilevel()` and `meta_rve()` evaluate the likelihood cluster by
    cluster when clusters are independent, instead of factorising the
    whole k x k covariance matrix at every step: 2,000 effects in 400
    clusters take 1.5 seconds instead of 127.
* `meta_selection()`: the random-effects step-function selection model for
  publication bias (Vevea and Hedges 1995), including the three-parameter
  selection model, with moderators and a likelihood-ratio test of
  selection. Results match `metafor::selmodel(type = "stepfun")`.
* `meta_rve()`: robust variance estimation for dependent effect sizes
  (several outcomes per study), with the correlated and hierarchical
  effects working model (Pustejovsky and Tipton 2022), CR2 cluster-robust
  standard errors and Satterthwaite degrees of freedom (Pustejovsky and
  Tipton 2018). Results match `metafor::rma.mv()` with
  `clubSandwich::coef_test(vcov = "CR2")`.
* `meta_network()` now requires `small_values`: whether small effect sizes
  are good (outcomes to avoid) or bad (outcomes to achieve). The old default,
  `"good"`, silently reversed the ranking for outcomes such as quitting
  smoking, where it ranked "no contact" first.
* `met_advise()` and `met_interpret()` advise on and explain meta-analyses,
  for tidyvisor.

# tidymetr 0.1.0

* Initial version: effect sizes, pooled models (FE, REML, ML, DL, PM and SJ)
  with HKSJ tests and prediction intervals, meta-regression, subgroup and
  multilevel models, contrast-based network meta-analysis, small-study
  effect diagnostics, sensitivity analyses and tidymodels integration.
* The package was renamed from tidysynthesis to tidymetr before its first
  release, because the original name is already used on CRAN.
