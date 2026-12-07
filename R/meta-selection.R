#' Step-function selection model for publication bias
#'
#' Fits the random-effects step-function selection model of Vevea and Hedges
#' (1995). Studies are assumed to be published with a probability that
#' depends on their one-sided p-value: a study with p below the first step
#' (by default 0.025, a significant two-sided result in the expected
#' direction) has relative probability 1, and studies in each later
#' interval have relative probability \eqn{\delta_j}, estimated by maximum
#' likelihood together with the mean effect (or meta-regression
#' coefficients) and \eqn{\tau^2}. With one step this is the
#' three-parameter selection model (3PSM), which performs well among
#' publication-bias adjustments in simulations (Carter et al. 2019) and is
#' one of the two components of robust Bayesian meta-analysis (Bartos et al.
#' 2023). A likelihood-ratio test compares it with the model without
#' selection.
#'
#' With `method = "FE"`, \eqn{\tau^2} is fixed at 0 and the model is a
#' common-effect selection model (Hedges 1992); the model without selection
#' it is compared with is then a common-effect model too.
#'
#' Selection models need p-values in every interval; with few studies
#' (fewer than about 20) estimates are unstable, so report the adjusted
#' estimate as a sensitivity analysis beside the unadjusted one.
#'
#' Results match `metafor::selmodel(type = "stepfun")` in the test suite.
#'
#' @param .data A [`<meta_es>`][new_meta_es()] or data frame with effect
#'   sizes and their sampling variances.
#' @param yi,vi <[`data-masking`][rlang::args_data_masking]> Effect sizes and
#'   sampling variances.
#' @param mods An optional one-sided formula of moderators.
#' @param steps Increasing one-sided p-value cut points between 0 and 1.
#' @param alternative Direction of the expected effect: `"greater"` when
#'   positive effects are the ones authors hope for, `"less"` when negative
#'   effects are (for example a lower risk ratio for a treatment).
#' @param method `"ML"` estimates \eqn{\tau^2} by maximum likelihood (a
#'   random-effects selection model); `"FE"` fixes it at 0 (a common-effect
#'   selection model).
#' @param level Confidence level.
#' @return A tibble of class `meta_selection` with the coefficients
#'   (`term`, `estimate`, `std.error`, `statistic`, `p.value`, `conf.low`,
#'   `conf.high`); the selection weights, \eqn{\tau^2}, the
#'   likelihood-ratio test and the unadjusted estimate are in attribute
#'   `"selection"`, and [glance()] returns them in one row.
#' @references
#' Hedges, L. V. (1992). Modeling publication selection effects in
#' meta-analysis. *Statistical Science*, 7(2), 246-255.
#' \doi{10.1214/ss/1177011364}
#'
#' Vevea, J. L. and Hedges, L. V. (1995). A general linear model for
#' estimating effect size in the presence of publication bias.
#' *Psychometrika*, 60(3), 419-435. \doi{10.1007/BF02294384}
#'
#' Carter, E. C., Schonbrodt, F. D., Gervais, W. M. and Hilgard, J. (2019).
#' Correcting for bias in psychology: a comparison of meta-analytic methods.
#' *Advances in Methods and Practices in Psychological Science*, 2(2),
#' 115-144. \doi{10.1177/2515245919847196}
#'
#' Bartos, F., Maier, M., Wagenmakers, E.-J., Doucouliagos, H. and Stanley,
#' T. D. (2023). Robust Bayesian meta-analysis: model-averaging across
#' complementary publication bias adjustment methods. *Research Synthesis
#' Methods*, 14(1), 99-116. \doi{10.1002/jrsm.1594}
#' @export
#' @examples
#' # Conscientiousness and medication adherence: positive correlations
#' es <- meta_effect_size(adherence_cor, "ZCOR", r = ri, n = ni)
#' sel <- meta_selection(es, alternative = "greater")
#' sel
#' glance(sel)
#' # common-effect selection model
#' meta_selection(es, method = "FE")
meta_selection <- function(.data, yi = .yi, vi = .vi, mods = NULL,
                           steps = 0.025,
                           alternative = c("greater", "less"),
                           method = c("ML", "FE"), level = 0.95) {
  alternative <- arg_match(alternative)
  method <- arg_match(method)
  check_level(level)
  if (!is.numeric(steps) || anyNA(steps) || any(steps <= 0) ||
        any(steps >= 1) || is.unsorted(steps, strictly = TRUE)) {
    cli::cli_abort(
      "{.arg steps} must be increasing p-values strictly between 0 and 1."
    )
  }
  input <- resolve_meta_input(.data, enquo(yi), enquo(vi), quo(NULL))
  if (is.null(mods)) {
    mods <- ~1
  }
  check_formula(mods)
  design <- build_design(mods, input)
  X <- design$X
  if (identical(colnames(X), "(Intercept)")) {
    colnames(X) <- "overall"
  }
  y <- design$input$yi
  v <- design$input$vi
  sei <- sqrt(v)
  cuts <- c(0, steps, 1)
  pv <- if (alternative == "greater") {
    stats::pnorm(y / sei, lower.tail = FALSE)
  } else {
    stats::pnorm(y / sei)
  }
  interval <- findInterval(pv, cuts, rightmost.closed = TRUE,
                           left.open = TRUE)
  counts <- tabulate(interval, nbins = length(cuts) - 1)
  if (any(counts == 0)) {
    cli::cli_warn(c(
      "{sum(counts == 0)} p-value interval{?s} contain{?s/} no studies.",
      i = paste(
        "The selection weights there cannot be estimated; check",
        "{.arg alternative} (the expected direction of the effect)."
      )
    ))
  }
  p <- ncol(X)
  nd <- length(steps)
  # centre and scale the moderators so the optimiser is well conditioned;
  # coefficients and their covariance are transformed back at the end
  Tm <- diag(p)
  has_int <- any(apply(X, 2, function(x) all(x == 1)))
  int_col <- if (has_int) which(apply(X, 2, function(x) all(x == 1)))[1] else 0
  for (j in seq_len(p)) {
    if (j == int_col) next
    sdj <- stats::sd(X[, j])
    if (!is.finite(sdj) || sdj == 0) next
    mj <- if (has_int) mean(X[, j]) else 0
    Tm[j, j] <- 1 / sdj
    if (has_int) Tm[int_col, j] <- -mj / sdj
  }
  X_orig <- X
  X <- X %*% Tm
  # number of variance parameters: tau^2 is estimated by ML, fixed at 0 for FE
  nt <- if (method == "ML") 1L else 0L
  i_tau <- p + seq_len(nt)
  i_delta <- p + nt + seq_len(nd)
  nll <- function(theta, free_delta = TRUE) {
    beta <- theta[seq_len(p)]
    tau2 <- if (nt == 1L) theta[i_tau] else 0
    delta <- if (free_delta) c(1, theta[i_delta]) else rep(1, nd + 1)
    mu <- c(X %*% beta)
    s <- sqrt(v + tau2)
    ll <- stats::dnorm(y, mu, s, log = TRUE) + log(delta[interval])
    A <- 0
    for (j in seq_len(nd + 1)) {
      # probability that the p-value falls in (cuts[j], cuts[j + 1]]
      pr <- if (alternative == "greater") {
        stats::pnorm(stats::qnorm(cuts[j], lower.tail = FALSE) * sei, mu, s) -
          stats::pnorm(stats::qnorm(cuts[j + 1], lower.tail = FALSE) * sei,
                       mu, s)
      } else {
        stats::pnorm(stats::qnorm(cuts[j + 1]) * sei, mu, s) -
          stats::pnorm(stats::qnorm(cuts[j]) * sei, mu, s)
      }
      A <- A + delta[j] * pr
    }
    -sum(ll - log(A))
  }
  b0 <- c(stats::lm.wfit(X, y, 1 / v)$coefficients)
  tau0 <- if (nt == 1L) max(stats::var(y) - mean(v), 0.01) else numeric()
  ctrl <- list(eval.max = 5000, iter.max = 5000, rel.tol = 1e-14)
  fit0 <- stats::nlminb(c(b0, tau0), nll, free_delta = FALSE,
                        lower = c(rep(-Inf, p), rep(0, nt)), control = ctrl)
  fit1 <- stats::nlminb(c(fit0$par, rep(1, nd)), nll,
                        lower = c(rep(-Inf, p), rep(0, nt), rep(1e-8, nd)),
                        control = ctrl)
  if (fit1$convergence != 0 &&
        !grepl("relative|X-convergence|singular", fit1$message)) {
    cli::cli_warn("The optimiser reported a problem: {fit1$message}")
  }
  fit0$value <- fit0$objective
  fit1$value <- fit1$objective
  H <- stats::optimHess(fit1$par, nll)
  vc <- tryCatch(solve(H), error = function(e) {
    matrix(NA_real_, nrow(H), ncol(H))
  })
  # back to the original scale of the moderators
  idx <- seq_len(p)
  beta <- unname(c(Tm %*% fit1$par[idx]))
  vb <- Tm %*% vc[idx, idx, drop = FALSE] %*% t(Tm)
  se_all <- sqrt(pmax(diag(vc), 0))
  se <- sqrt(pmax(diag(vb), 0))
  X <- X_orig
  z <- beta / se
  crit <- stats::qnorm(1 - (1 - level) / 2)
  out <- tibble::tibble(
    term = colnames(X), estimate = unname(beta), std.error = unname(se),
    statistic = unname(z),
    p.value = unname(2 * stats::pnorm(abs(z), lower.tail = FALSE)),
    conf.low = unname(beta - crit * se), conf.high = unname(beta + crit * se)
  )
  lrt <- 2 * (fit0$value - fit1$value)
  lab <- c(sprintf("p <= %s", cuts[2]),
           sprintf("%s < p <= %s", cuts[2:(nd + 1)], cuts[3:(nd + 2)]))
  sel <- list(
    tau2 = if (nt == 1L) unname(fit1$par[i_tau]) else 0,
    se_tau2 = if (nt == 1L) unname(se_all[i_tau]) else NA_real_,
    weights = tibble::tibble(
      interval = lab, k = counts,
      delta = unname(c(1, fit1$par[i_delta])),
      std.error = unname(c(NA_real_, se_all[i_delta]))
    ),
    lrt = max(lrt, 0), lrt_df = nd,
    lrt_p = stats::pchisq(max(lrt, 0), nd, lower.tail = FALSE),
    logLik = -fit1$value, unadjusted = unname(c(Tm %*% fit0$par[idx])),
    tau2_unadjusted = if (nt == 1L) unname(fit0$par[i_tau]) else 0,
    method = method, steps = steps, alternative = alternative,
    k = length(y), measure = es_measure(.data)
  )
  structure(out, selection = sel,
            class = c("meta_selection", class(tibble::tibble())))
}

#' @export
print.meta_selection <- function(x, ...) {
  s <- attr(x, "selection")
  model <- if (identical(s$method, "FE")) "common-effect" else
    "random-effects"
  cli::cat_line("# Step-function selection model <meta_selection>, ", model)
  cli::cat_line("# k = ", s$k, "; steps at one-sided p = ",
                paste(s$steps, collapse = ", "), " (", s$alternative, ")")
  tau2 <- if (identical(s$method, "FE")) "0 (fixed)" else fmt_num(s$tau2)
  cli::cat_line("# tau^2 = ", tau2,
                "; unadjusted estimate ", fmt_num(s$unadjusted[1]))
  cli::cat_line("# Test of selection: LRT(", s$lrt_df, ") = ",
                fmt_num(s$lrt, 2), ", p ", fmt_p(s$lrt_p))
  print(tibble::as_tibble(unclass(x)), ...)
  cli::cat_line("# Selection weights:")
  print(s$weights, ...)
  invisible(x)
}

#' @export
glance.meta_selection <- function(x, ...) {
  s <- attr(x, "selection")
  tibble::tibble(
    nobs = s$k, tau2 = s$tau2, estimate = x$estimate[1],
    unadjusted = s$unadjusted[1], lrt = s$lrt, df = s$lrt_df,
    p.selection = s$lrt_p, logLik = s$logLik
  )
}

#' @export
tidy.meta_selection <- function(x, ...) {
  tibble::as_tibble(unclass(x))
}
