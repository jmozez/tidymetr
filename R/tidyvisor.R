# nolint start: line_length_linter. Advice strings read better unbroken.
#' Statistical advice and interpretation for meta-analysis
#'
#' `met_advise()` advises on a table of studies before the analysis: which
#' model answers the question, what to check first and the code to run.
#' `met_interpret()` explains a fitted model in plain sentences, says what to
#' do after the overall result (and what not to), and how to report it in a
#' paper.
#'
#' With the tidyvisor package installed, `tidyvisor::tidyvisor()` hands
#' meta-analytic data and results to these functions, so the same
#' statistical advisor covers meta-analysis, community ecology
#' (tidydiversity), spatial ecology (tidymapr) and epidemiology
#' (tidyepidemio). tidymetr does not need tidyvisor.
#'
#' Questions:
#' * `"pool"`: what is the average effect, and how much do studies differ?
#' * `"moderators"`: do study characteristics explain the differences?
#' * `"bias"`: are small studies different (publication bias)?
#' * `"network"`: which of several treatments is best?
#'
#' @param x A data frame of studies (to be advised) or a tidymetr result (to
#'   be interpreted).
#' @param question What is asked (see above), or `"auto"` to guess it.
#' @param study,treatment Names (strings) of the columns in `x` that identify
#'   studies and, for a network, treatments.
#' @param ... Not used.
#' @return A `met_advice` or a `met_interpretation` object, printed as
#'   sentences, with the advice in its `sections`.
#' @examples
#' bcg <- meta_effect_size(bcg_trials, "RR",
#'   event1 = tpos, n1 = tpos + tneg, event2 = cpos, n2 = cpos + cneg,
#'   study = author
#' )
#' met_advise(bcg)
#' met_interpret(meta_pool(bcg, test = "hksj"))
#' @export
met_advise <- function(x, question = c("auto", "pool", "moderators", "bias", "network"),
                       study = NULL, treatment = NULL, ...) {
  question <- rlang::arg_match(question)
  if (!is.data.frame(x)) cli::cli_abort("{.arg x} must be a data frame.")
  if (question == "auto") question <- if (!is.null(treatment)) "network" else "pool"
  has_es <- all(c(".yi", ".vi") %in% names(x))
  k <- nrow(x)
  ck <- new.env()
  ck$rows <- list(met_check("Rows (effect sizes)", k))
  add <- function(check, value, meaning = "") ck$rows[[length(ck$rows) + 1]] <- met_check(check, value, meaning)
  if (!has_es) add("Effect sizes", "not computed yet", "compute them first with meta_effect_size(), which adds .yi and .vi")
  if (!is.null(study) && study %in% names(x)) {
    ns <- length(unique(x[[study]]))
    add("Studies", ns, if (ns < k) "several effect sizes per study: they are not independent; use meta_multilevel() with the study as cluster" else "")
  }
  if (k < 5) {
    add("Number of effects", k, "fewer than 5: tau^2 is poorly estimated; use the Hartung-Knapp-Sidik-Jonkman test and do not test moderators or small-study effects")
  } else if (k < 10) {
    add("Number of effects", k, "fewer than 10: tests of small-study effects (Egger, trim-and-fill) have little power; do not run them")
  }
  if (has_es && any(x$.vi <= 0, na.rm = TRUE)) add("Variances", "some are zero or negative", "check the data; such studies cannot be weighted")
  step <- function(s, rec, why, code = "") tibble::tibble(step = s, recommendation = rec, reason = why, code = code)
  adv <- switch(question,
    pool = rbind(
      step("Pool", "Random-effects model by REML with the Hartung-Knapp-Sidik-Jonkman test", "Studies differ in populations and methods, so a random-effects model is the default; HKSJ keeps the error rate near 5% with few studies.", "fit <- meta_pool(es, method = \"REML\", test = \"hksj\")"),
      step("Heterogeneity", "Report tau^2, I^2 and the prediction interval", "I^2 is a proportion, not an amount: the prediction interval shows where a new study's effect is expected to lie.", "glance(fit)"),
      step("Display", "Forest plot", "Show every study with its interval and weight, and the pooled diamond.", "autoplot(fit)"),
      step("Sensitivity", "Leave one study out", "A result that hinges on one study should be reported with that caveat.", "meta_leave1out(es)")
    ),
    moderators = rbind(
      step("Plan", "Name the moderators before the analysis", "Moderators chosen after seeing the data find patterns that do not replicate; with k studies, test at most about k/10 moderators.", ""),
      step("Test", "Meta-regression for numeric moderators, subgroups for categories", "Report the test of moderators (QM) and how much of tau^2 they explain (R^2).", "meta_regress(es, ~ moderator)\nmeta_subgroup(es, group)"),
      step("Dependence", "Three-level model when studies contribute several effects", "Effects from the same study are correlated; ignoring this narrows the intervals.", "meta_multilevel(es, cluster = study)")
    ),
    bias = rbind(
      step("Display", "Funnel plot", "Asymmetry suggests small-study effects, which may be publication bias, but also real differences between small and large studies.", "autoplot(fit, type = \"funnel\")"),
      step("Test", "Egger's regression test (at least 10 studies)", "With fewer studies the test has little power.", "meta_egger(es)"),
      step("Adjust", "Trim-and-fill and PET-PEESE as sensitivity analyses", "They give an adjusted estimate under assumptions; report them beside the main result, not instead of it.", "meta_trimfill(es)\nmeta_pet_peese(es)")
    ),
    network = rbind(
      step("Check", "Is the network connected, and are the studies similar enough?", "Indirect comparisons assume transitivity: the trials comparing A-B and B-C could have included C or A.", ""),
      step("Fit", "Contrast-based network model", "Say whether larger effects are good or bad (small_values), or the ranking is reversed.", sprintf("pw <- meta_pairwise(data, study, %s, measure = \"OR\", event = <events>, n = <n>)\nnet <- meta_network(pw, study, treat1, treat2, small_values = \"good\"  # or \"bad\")", if (is.null(treatment)) "treatment" else treatment)),
      step("Check", "Inconsistency between direct and indirect evidence", "A significant design-by-treatment test means the network does not hang together; look at the node-splits before ranking.", "net")
    )
  )
  structure(list(question = question, checks = do.call(rbind, ck$rows), advice = adv), class = "met_advice")
}

met_check <- function(check, value, meaning = "") tibble::tibble(check = check, value = as.character(value), meaning = meaning)

#' @export
print.met_advice <- function(x, ...) {
  heading <- switch(x$question,
    pool = "what is the average effect?",
    moderators = "what explains the differences between studies?",
    bias = "are small studies different?",
    network = "which treatment is best?",
    "which analysis?"
  )
  cli::cli_h1(paste("tidyvisor:", heading))
  cli::cli_text("Question: {.strong {x$question}}")
  cli::cli_h2("What the data show")
  for (i in seq_len(nrow(x$checks))) {
    r <- x$checks[i, ]
    note <- if (nzchar(r$meaning)) paste0(" <U+2014> ", r$meaning) else ""
    cli::cli_bullets(c("*" = gsub("([{}])", "\\1\\1", paste0(r$check, ": ", r$value, note))))
  }
  cli::cli_h2("Recommended")
  for (i in seq_len(nrow(x$advice))) {
    r <- x$advice[i, ]
    cli::cli_text("{.strong {r$step}}: {r$recommendation}")
    if (nzchar(r$reason)) cli::cli_text("  {.emph {r$reason}}")
    if (nzchar(r$code)) cli::cli_code(strsplit(r$code, "\n")[[1]])
  }
  invisible(x)
}

#' @rdname met_advise
#' @export
met_interpret <- function(x, ...) UseMethod("met_interpret")

#' @export
met_interpret.default <- function(x, ...) {
  cli::cli_abort(c(
    "tidymetr cannot explain an object of class {.cls {class(x)}}.",
    i = "It explains the results of {.fn meta_pool}, {.fn meta_regress}, {.fn meta_subgroup}, {.fn meta_multilevel}, {.fn meta_trimfill} and {.fn meta_network}."
  ))
}

met_num <- function(x) trimws(formatC(signif(x, 3), digits = 3, format = "fg"))
met_p <- function(p) if (is.na(p)) "p = NA" else if (p < 0.001) "p < 0.001" else sprintf("p = %.3f", p)
met_ratio <- function(measure) measure %in% c("RR", "OR", "IRR", "HR")
met_measure_name <- function(m) {
  switch(m,
    RR = "risk ratio",
    OR = "odds ratio",
    IRR = "incidence rate ratio",
    HR = "hazard ratio",
    SMD = "standardised mean difference (Hedges' g)",
    MD = "mean difference",
    ZCOR = "correlation (Fisher's z)",
    PLO = "proportion (logit)",
    tolower(m)
  )
}
met_back <- function(v, measure) if (met_ratio(measure)) exp(v) else if (identical(measure, "ZCOR")) tanh(v) else if (identical(measure, "PLO")) stats::plogis(v) else v
met_fig_rules <- "Figure style for journals: one column (about 85 mm) or the page (about 180 mm); ratios on a log scale with a line at 1; text at least 8 pt; vector PDF."
met_save <- 'ggplot2::ggsave("forest.pdf", width = 180, height = 120, units = "mm")'
met_methods <- function(what) sprintf("Methods: %s, and the software (R %s, tidymetr %s; citation(\"tidymetr\")).", what, paste(R.version$major, R.version$minor, sep = "."), as.character(utils::packageVersion("tidymetr")))

met_interp <- function(sections, after = NULL, paper = NULL, tables = list()) {
  sections$`After the overall test` <- after
  sections$`For the paper` <- paper
  structure(list(sections = sections, tables = tables), class = "met_interpretation")
}

#' @export
print.met_interpretation <- function(x, ...) {
  cli::cli_h1("tidyvisor: what the results show")
  for (s in names(x$sections)) {
    cli::cli_h2(s)
    for (line in x$sections[[s]]) cli::cli_bullets(c("*" = gsub("([{}])", "\\1\\1", line)))
  }
  invisible(x)
}

#' @export
met_interpret.meta_fit <- function(x, ...) {
  f <- attr(x, "fit", exact = TRUE)
  if (identical(f$model_type, "subgroup")) {
    return(met_interpret_subgroup(x, f))
  }
  m <- f$measure
  nm <- met_measure_name(m)
  k <- f$k
  lvl <- round(100 * f$level)
  het <- sprintf(
    "Between-study variance tau^2 = %s; I^2 = %s%% of the variation is between studies (Q(%d) = %s, %s).",
    met_num(f$tau2), met_num(f$I2), k - f$p, met_num(f$QE), met_p(f$QEp)
  )
  i2_word <- if (is.na(f$I2)) "" else if (f$I2 >= 75) "considerable" else if (f$I2 >= 50) "substantial" else if (f$I2 >= 25) "moderate" else "low"
  small <- k < 10
  if (f$model_type %in% c("pool", "trimfill")) {
    est <- x$estimate[1]
    lo <- x$conf.low[1]
    hi <- x$conf.high[1]
    b <- function(v) met_num(met_back(v, m))
    null <- if (met_ratio(m)) 1 else 0
    clear <- lo > 0 | hi < 0
    lines <- c(
      sprintf("Pooled %s from %d effects: %s (%d%% CI %s to %s), %s.", nm, k, b(est), lvl, b(lo), b(hi), met_p(x$p.value[1])),
      if (met_ratio(m) && clear) sprintf("On average the %s is %s%% %s in the treated group.", sub(" ratio", "", nm), met_num(abs(met_back(est, m) - 1) * 100), if (est < 0) "lower" else "higher"),
      if (!clear) sprintf("The interval includes %s: the studies together do not show an effect.", null),
      paste0(het, if (nzchar(i2_word)) sprintf(" Heterogeneity is %s.", i2_word) else ""),
      if (!is.null(f$pi_low) && !is.na(f$pi_low)) {
        sprintf(
          "%d%% prediction interval: %s to %s. %s", lvl, b(f$pi_low), b(f$pi_high),
          if (f$pi_low < 0 && f$pi_high > 0) "It crosses the null: in some settings the effect may be absent or reversed." else "The effect is expected in the same direction in a new setting."
        )
      },
      if (identical(f$test, "z") && k < 20) "With fewer than 20 studies, z tests are too liberal: refit with test = \"hksj\"."
    )
    after <- c(
      if (!is.na(f$I2) && f$I2 >= 50) "Heterogeneity is large: explain it with moderators named in the protocol (meta_regress(), meta_subgroup()); do not search through characteristics until one is significant." else "Heterogeneity is small: a moderator analysis is unlikely to find much and should only test pre-specified moderators.",
      if (small) "Fewer than 10 studies: do not test for small-study effects (Egger, trim-and-fill); the tests have little power. Show the funnel plot only as a description." else "Check small-study effects: autoplot(fit, type = \"funnel\"), meta_egger() and, as a sensitivity analysis, meta_trimfill().",
      "Check that no single study drives the result: meta_leave1out() and autoplot(fit, type = \"baujat\")."
    )
    paper <- c(
      sprintf(
        "Results: 'Across %d studies the pooled %s was %s (%d%% CI %s to %s; %s), with %s heterogeneity (tau^2 = %s, I^2 = %s%%; %d%% prediction interval %s to %s).'",
        k, nm, b(est), lvl, b(lo), b(hi), met_p(x$p.value[1]), if (nzchar(i2_word)) i2_word else "", met_num(f$tau2), met_num(f$I2), lvl, b(f$pi_low), b(f$pi_high)
      ),
      "Report the prediction interval with the confidence interval: it is the range of effects to expect in practice.",
      "Figure: a forest plot of every study with the pooled estimate and prediction interval:", "autoplot(fit)", met_save, met_fig_rules,
      "Table: the studies with their effect sizes, intervals and weights (augment(fit)); and a summary of findings with the certainty of evidence (GRADE).",
      met_methods(sprintf("the effect measure (%s), the model (%s, %s estimator of tau^2), the test (%s), how dependent effects were handled; follow PRISMA 2020 and register the protocol (PROSPERO or OSF)", nm, if (f$method == "FE") "common effect" else "random effects", f$method, f$test))
    )
    return(met_interp(list(`Pooled effect` = Filter(Negate(is.null), lines)), after, paper, list(fit = x)))
  }
  # moderator models
  terms <- x[x$term != "(Intercept)" & x$term != "intrcpt", ]
  lines <- c(
    sprintf("Test of moderators: QM = %s, %s.", met_num(f$QM), met_p(f$QMp)),
    if (!is.null(f$R2) && !is.na(f$R2)) sprintf("The moderators explain %s%% of the between-study variance (R^2); residual tau^2 = %s, I^2 = %s%%.", met_num(f$R2), met_num(f$tau2), met_num(f$I2)),
    vapply(seq_len(nrow(terms)), function(i) sprintf("%s: %s per unit (%d%% CI %s to %s), %s.", terms$term[i], met_num(terms$estimate[i]), lvl, met_num(terms$conf.low[i]), met_num(terms$conf.high[i]), met_p(terms$p.value[i])), "")
  )
  after <- c(
    "A moderator explains differences between studies, not within them: do not read it as an effect for individuals (ecological fallacy).",
    if (k < 10 * max(1, nrow(terms))) "Few studies per moderator (fewer than 10): treat the result as exploratory.",
    "Report moderators named in the protocol; label any others as post hoc."
  )
  paper <- c(
    sprintf("Results: 'The moderators explained %s%% of the between-study variance (QM = %s, %s).'", met_num(f$R2), met_num(f$QM), met_p(f$QMp)),
    "Figure: a bubble plot of effect size against the moderator, bubbles sized by weight.", met_fig_rules,
    met_methods("the moderators and when they were chosen, the model and the test")
  )
  met_interp(list(Moderators = Filter(Negate(is.null), lines)), after, paper, list(fit = x))
}

# Subgroup analyses: one pooled effect per subgroup and the test of the
# difference between them
met_interpret_subgroup <- function(x, f) {
  m <- f$measure
  nm <- met_measure_name(m)
  lvl <- round(100 * f$level)
  b <- function(v) met_num(met_back(v, m))
  test <- if (identical(f$test_between, "F")) {
    sprintf("F(%d, %d) = %s", f$df_between, f$ddf, met_num(f$Q_between))
  } else {
    sprintf("Q(%d) = %s", f$df_between, met_num(f$Q_between))
  }
  differ <- !is.na(f$p_between) && f$p_between < 0.05
  het <- if ("I2" %in% names(x)) sprintf(", I^2 = %s%%", met_num(x$I2)) else ""
  lines <- c(
    sprintf("Pooled %s in each subgroup of %s:", nm, f$group_name),
    sprintf("%s: %s (%d%% CI %s to %s), %d studies%s.", x$term, b(x$estimate), lvl, b(x$conf.low), b(x$conf.high), x$k, het),
    sprintf(
      "Test of subgroup differences: %s, %s. %s", test, met_p(f$p_between),
      if (differ) "The pooled effect differs between subgroups." else "The subgroups do not differ clearly; this is not evidence that they are the same."
    ),
    if (identical(f$tau2_type, "common")) {
      sprintf("The subgroups share one between-study variance, tau^2 = %s.", met_num(f$tau2))
    } else {
      "Each subgroup has its own between-study variance (tau^2), so its pooled effect and interval come from its own studies."
    }
  )
  few <- x$term[x$k < 5]
  after <- c(
    "Compare the subgroups by the test of differences, not by whether each subgroup's effect is significant on its own.",
    if (length(few)) sprintf("Subgroups with fewer than 5 studies (%s): tau^2 within them is poorly estimated; consider tau2 = \"common\".", paste(few, collapse = ", ")),
    "A subgroup analysis compares studies, not people: the subgroups may differ in other ways (confounding). Treat it as exploratory unless it was named in the protocol."
  )
  paper <- c(
    sprintf("Results: 'The pooled %s did %sdiffer between subgroups of %s (%s, %s).'", nm, if (differ) "" else "not ", f$group_name, test, met_p(f$p_between)),
    "Figure: a forest plot with the studies grouped by subgroup and a pooled estimate for each:", "autoplot(fit)", met_save, met_fig_rules,
    met_methods(sprintf("the subgrouping variable and when it was chosen, the model (%s between-study variance), the test of subgroup differences", if (identical(f$tau2_type, "common")) "a common" else "a separate"))
  )
  met_interp(list(Subgroups = lines), after, paper, list(fit = x))
}

#' @export
met_interpret.meta_nma <- function(x, ...) {
  a <- attr(x, "nma", exact = TRUE)
  best <- x$treatment[which.max(x$pscore)]
  lines <- c(
    sprintf("%d treatments compared in %d studies (%d designs), against %s.", length(a$treatments), a$n_studies, a$n_designs, a$reference),
    sprintf("Ranking by P-score: %s.", paste(sprintf("%s (%s)", x$treatment[order(-x$pscore)], met_num(sort(x$pscore, decreasing = TRUE))), collapse = ", ")),
    sprintf("The ranking assumes %s effects are better (small_values = \"%s\"); check this is right for the outcome.", if (a$small_values == "good") "smaller" else "larger", a$small_values),
    sprintf("Inconsistency between designs: Q(%d) = %s, %s.", a$df_inconsistency, met_num(a$Q_inconsistency), met_p(a$p_inconsistency))
  )
  after <- c(
    if (isTRUE(a$p_inconsistency < 0.05)) "Direct and indirect evidence disagree: look at the node-splits for the comparisons involved and at differences between the trials before trusting the ranking." else "No clear inconsistency: the network hangs together, though the test has little power with few closed loops.",
    "A P-score is the chance a treatment is better than the others on average; small differences in P-score are not differences in effect. Report the effects with their intervals, not the ranking alone.",
    sprintf("%s ranks first, but compare its interval with the others before calling it best.", best)
  )
  paper <- c(
    "Results: report each treatment's effect against the reference with its interval, the league table of all pairs, the P-scores, and the tests of heterogeneity and inconsistency.",
    "Figure: the network graph (autoplot(net, type = \"netgraph\")) and a forest plot against the reference (autoplot(net, type = \"forest\")).", met_fig_rules,
    met_methods("the network model, the reference, how inconsistency was assessed; follow PRISMA-NMA")
  )
  met_interp(list(Network = lines), after, paper, list(network = x))
}
# nolint end
