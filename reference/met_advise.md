# Statistical advice and interpretation for meta-analysis

`met_advise()` advises on a table of studies before the analysis: which
model answers the question, what to check first and the code to run.
`met_interpret()` explains a fitted model in plain sentences, says what
to do after the overall result (and what not to), and how to report it
in a paper.

## Usage

``` r
met_advise(
  x,
  question = c("auto", "pool", "moderators", "bias", "network"),
  study = NULL,
  treatment = NULL,
  ...
)

met_interpret(x, ...)
```

## Arguments

- x:

  A data frame of studies (to be advised) or a tidymetr result (to be
  interpreted).

- question:

  What is asked (see above), or `"auto"` to guess it.

- study, treatment:

  Names (strings) of the columns in `x` that identify studies and, for a
  network, treatments.

- ...:

  Not used.

## Value

A `met_advice` or a `met_interpretation` object, printed as sentences,
with the advice in its `sections`.

## Details

With the tidyvisor package installed, `tidyvisor::tidyvisor()` hands
meta-analytic data and results to these functions, so the same
statistical advisor covers meta-analysis, community ecology
(tidydiversity), spatial ecology (tidymapr) and epidemiology
(tidyepidemio). tidymetr does not need tidyvisor.

Questions:

- `"pool"`: what is the average effect, and how much do studies differ?

- `"moderators"`: do study characteristics explain the differences?

- `"bias"`: are small studies different (publication bias)?

- `"network"`: which of several treatments is best?

## Examples

``` r
bcg <- meta_effect_size(bcg_trials, "RR",
  event1 = tpos, n1 = tpos + tneg, event2 = cpos, n2 = cpos + cneg,
  study = author
)
met_advise(bcg)
#> 
#> ── tidyvisor: what is the average effect? ──────────────────────────────────────
#> Question: pool
#> 
#> ── What the data show ──
#> 
#> • Rows (effect sizes): 13
#> 
#> ── Recommended ──
#> 
#> Pool: Random-effects model by REML with the Hartung-Knapp-Sidik-Jonkman test
#> Studies differ in populations and methods, so a random-effects model is the
#> default; HKSJ keeps the error rate near 5% with few studies.
#> fit <- meta_pool(es, method = "REML", test = "hksj")
#> Heterogeneity: Report tau^2, I^2 and the prediction interval
#> I^2 is a proportion, not an amount: the prediction interval shows where a new
#> study's effect is expected to lie.
#> glance(fit)
#> Display: Forest plot
#> Show every study with its interval and weight, and the pooled diamond.
#> autoplot(fit)
#> Sensitivity: Leave one study out
#> A result that hinges on one study should be reported with that caveat.
#> meta_leave1out(es)
met_interpret(meta_pool(bcg, test = "hksj"))
#> 
#> ── tidyvisor: what the results show ────────────────────────────────────────────
#> 
#> ── Pooled effect ──
#> 
#> • Pooled risk ratio from 13 effects: 0.489 (95% CI 0.33 to 0.726), p = 0.002.
#> • On average the risk is 51.1% lower in the treated group.
#> • Between-study variance tau^2 = 0.313; I^2 = 92.2% of the variation is between
#>   studies (Q(12) = 152, p < 0.001). Heterogeneity is considerable.
#> • 95% prediction interval: 0.136 to 1.76. It crosses the null: in some settings
#>   the effect may be absent or reversed.
#> 
#> ── After the overall test ──
#> 
#> • Heterogeneity is large: explain it with moderators named in the protocol
#>   (meta_regress(), meta_subgroup()); do not search through characteristics
#>   until one is significant.
#> • Check small-study effects: autoplot(fit, type = "funnel"), meta_egger() and,
#>   as a sensitivity analysis, meta_trimfill().
#> • Check that no single study drives the result: meta_leave1out() and
#>   autoplot(fit, type = "baujat").
#> 
#> ── For the paper ──
#> 
#> • Results: 'Across 13 studies the pooled risk ratio was 0.489 (95% CI 0.33 to
#>   0.726; p = 0.002), with considerable heterogeneity (tau^2 = 0.313, I^2 =
#>   92.2%; 95% prediction interval 0.136 to 1.76).'
#> • Report the prediction interval with the confidence interval: it is the range
#>   of effects to expect in practice.
#> • Figure: a forest plot of every study with the pooled estimate and prediction
#>   interval:
#> • autoplot(fit)
#> • ggplot2::ggsave("forest.pdf", width = 180, height = 120, units = "mm")
#> • Figure style for journals: one column (about 85 mm) or the page (about 180
#>   mm); ratios on a log scale with a line at 1; text at least 8 pt; vector PDF.
#> • Table: the studies with their effect sizes, intervals and weights
#>   (augment(fit)); and a summary of findings with the certainty of evidence
#>   (GRADE).
#> • Methods: the effect measure (risk ratio), the model (random effects, REML
#>   estimator of tau^2), the test (hksj), how dependent effects were handled;
#>   follow PRISMA 2020 and register the protocol (PROSPERO or OSF), and the
#>   software (R 4.6.2, tidymetr 0.1.0; citation("tidymetr")).
```
