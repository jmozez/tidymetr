#' Robust variance estimation for dependent effect sizes
#'
#' Fits a meta-analysis or meta-regression of effect sizes that are
#' dependent within clusters (several outcomes, time points or groups per
#' study) and tests the coefficients with cluster-robust standard errors.
#' The working model is the correlated and hierarchical effects (CHE) model
#' of Pustejovsky and Tipton (2022): sampling errors are correlated within a
#' cluster with correlation `rho`, and true effects vary between clusters
#' (\eqn{\tau^2}) and within clusters (\eqn{\omega^2}), both estimated by
#' restricted maximum likelihood. `model = "CE"` drops the within-cluster
#' variance (the correlated effects model).
#'
#' Inference does not rely on the working model being right: standard errors
#' use the CR2 bias-reduced sandwich estimator and t tests use
#' Satterthwaite degrees of freedom (Pustejovsky and Tipton 2018), which
#' keep the error rate near its nominal level even with few clusters. When
#' the degrees of freedom of a coefficient are below 4, its test is not
#' trustworthy and a warning says so (Tipton 2015). Because `rho` is rarely
#' known, try a few values (for example 0.4, 0.6, 0.8) as a sensitivity
#' analysis.
#'
#' Results match `metafor::rma.mv()` with `clubSandwich::coef_test(vcov =
#' "CR2")` in the test suite.
#'
#' @param .data A [`<meta_es>`][new_meta_es()] or data frame with effect
#'   sizes and their sampling variances.
#' @param cluster <[`data-masking`][rlang::args_data_masking]> The cluster
#'   (usually the study) within which effect sizes are dependent.
#' @param yi,vi <[`data-masking`][rlang::args_data_masking]> Effect sizes and
#'   sampling variances.
#' @param mods An optional one-sided formula of moderators.
#' @param rho Assumed correlation between the sampling errors of effect
#'   sizes from the same cluster.
#' @param model `"CHE"` (correlated and hierarchical effects) or `"CE"`
#'   (correlated effects).
#' @param level Confidence level.
#' @param study <[`data-masking`][rlang::args_data_masking]> Optional study
#'   labels.
#' @return A [`<meta_fit>`][new_meta_fit()] whose coefficient table has
#'   cluster-robust standard errors, Satterthwaite degrees of freedom
#'   (`df`), t statistics, p-values and confidence intervals.
#' @references
#' Pustejovsky, J. E. and Tipton, E. (2018). Small-sample methods for
#' cluster-robust variance estimation and hypothesis testing in fixed
#' effects models. *Journal of Business & Economic Statistics*, 36(4),
#' 672-683. \doi{10.1080/07350015.2016.1247004}
#'
#' Pustejovsky, J. E. and Tipton, E. (2022). Meta-analysis with robust
#' variance estimation: expanding the range of working models. *Prevention
#' Science*, 23(3), 425-438. \doi{10.1007/s11121-021-01246-3}
#'
#' Tipton, E. (2015). Small sample adjustments for robust variance
#' estimation with meta-regression. *Psychological Methods*, 20(3),
#' 375-393. \doi{10.1037/met0000011}
#' @export
#' @examples
#' # Effects of modified school calendars: 56 schools in 11 districts
#' fit <- meta_rve(school_calendar, cluster = district, yi = yi, vi = vi)
#' fit
#' # sensitivity to the assumed correlation
#' sapply(c(0.4, 0.6, 0.8), function(r) {
#'   meta_rve(school_calendar, district, yi = yi, vi = vi, rho = r)$estimate
#' })
meta_rve <- function(.data, cluster, yi = .yi, vi = .vi, mods = NULL,
                     rho = 0.8, model = c("CHE", "CE"), level = 0.95,
                     study = NULL) {
  model <- arg_match(model)
  check_level(level)
  if (!is.numeric(rho) || length(rho) != 1 || is.na(rho) || rho < 0 ||
        rho > 1) {
    cli::cli_abort("{.arg rho} must be a single number between 0 and 1.")
  }
  cluster_quo <- enquo(cluster)
  input <- resolve_meta_input(.data, enquo(yi), enquo(vi), enquo(study))
  if (is.null(mods)) {
    mods <- ~1
  }
  check_formula(mods)
  design <- build_design(mods, input)
  input <- design$input
  X <- design$X
  if (identical(colnames(X), "(Intercept)")) {
    colnames(X) <- "overall"
  }
  cl <- eval_tidy(cluster_quo, input$data)
  if (anyNA(cl)) {
    cli::cli_abort("{.arg cluster} must not contain missing values.")
  }
  cl <- as.character(cl)
  cl_levels <- unique(cl)
  if (length(cl_levels) < 2) {
    cli::cli_abort("At least two clusters are needed.")
  }
  k <- length(input$yi)
  same <- outer(cl, cl, `==`)
  sd_i <- sqrt(input$vi)
  # sampling covariance: rho * sqrt(v_i v_j) within a cluster
  S <- same * rho * tcrossprod(sd_i)
  diag(S) <- input$vi
  K <- if (model == "CHE") list(same * 1, diag(k)) else list(same * 1)
  res <- mv_engine(input$yi, input$vi, X, K, method = "REML", test = "t",
                   level = level, S = S, blocks = cl)
  lvl <- if (model == "CHE") c(as_label(cluster_quo), "effect") else
    as_label(cluster_quo)
  names(res$sigma2) <- lvl
  names(res$I2_levels) <- lvl
  Phi <- S
  for (l in seq_along(K)) {
    Phi <- Phi + res$sigma2[l] * K[[l]]
  }
  rob <- cr2_inference(input$yi, X, Phi, cl, level)
  res$se <- rob$se
  res$zval <- rob$t
  res$pval <- rob$p
  res$ci_lb <- rob$lower
  res$ci_ub <- rob$upper
  res$vb <- rob$vcov
  coefs <- coef_table(res)
  coefs <- tibble::add_column(coefs, df = rob$df, .after = "statistic")
  low_df <- coefs$term[rob$df < 4]
  if (length(low_df)) {
    cli::cli_warn(c(
      "Fewer than 4 degrees of freedom for {.val {low_df}}.",
      i = paste(
        "The robust test is unreliable there (Tipton 2015);",
        "interpret with care."
      )
    ))
  }
  info <- c(res, list(
    model_type = "multilevel", measure = es_measure(.data),
    study = input$study, data = input$data, cluster = cl,
    within = seq_len(k), n_levels = c(length(cl_levels), k),
    phylogenetic = FALSE, terms = design$terms, xlevels = design$xlevels,
    contrasts = design$contrasts, formula = mods, pi_low = NA_real_,
    pi_high = NA_real_, R2 = NA_real_,
    robust = list(type = "CR2", model = model, rho = rho,
                  n_clusters = length(cl_levels), df = rob$df)
  ))
  new_meta_fit(coefs, fit = info)
}

# CR2 cluster-robust variance with Satterthwaite degrees of freedom
# (Pustejovsky and Tipton 2018), for a working model with marginal
# covariance Phi and weights W = Phi^-1.
cr2_inference <- function(y, X, Phi, cl, level) {
  W <- inv_sym(Phi)
  M <- inv_sym(crossprod(X, W %*% X))
  beta <- c(M %*% crossprod(X, W %*% y))
  e <- c(y - X %*% beta)
  H <- X %*% M %*% crossprod(X, W)
  IH <- diag(length(y)) - H
  groups <- split(seq_along(y), factor(cl, levels = unique(cl)))
  p <- ncol(X)
  meat <- matrix(0, p, p)
  # E_j = A_j W_j X_j M (n_j x p) and G_j = (I - H)_j' E_j (N x p)
  G <- vector("list", length(groups))
  for (j in seq_along(groups)) {
    i <- groups[[j]]
    Pj <- Phi[i, i, drop = FALSE]
    Dj <- chol(Pj) # Pj = Dj' Dj
    Xi <- X[i, , drop = FALSE]
    Bj <- Dj %*% (Pj - Xi %*% M %*% t(Xi)) %*% t(Dj)
    Aj <- t(Dj) %*% sym_pinv_sqrt(Bj) %*% Dj
    Ej <- Aj %*% W[i, i, drop = FALSE] %*% Xi %*% M
    u <- crossprod(Ej, e[i])
    meat <- meat + tcrossprod(u)
    G[[j]] <- crossprod(IH[i, , drop = FALSE], Ej)
  }
  vc <- meat
  se <- sqrt(diag(vc))
  df <- vapply(seq_len(p), function(c) {
    g <- vapply(G, function(Gj) Gj[, c], numeric(length(y)))
    Pg <- Phi %*% g
    cross <- crossprod(g, Pg) # (j, k): g_j' Phi g_k
    sum(diag(cross))^2 / sum(cross^2)
  }, numeric(1))
  tval <- beta / se
  crit <- stats::qt(1 - (1 - level) / 2, df)
  list(beta = beta, se = se, t = tval, df = df,
       p = 2 * stats::pt(abs(tval), df, lower.tail = FALSE),
       lower = beta - crit * se, upper = beta + crit * se, vcov = vc)
}

# Symmetric square root of the Moore-Penrose inverse.
sym_pinv_sqrt <- function(B) {
  ev <- eigen((B + t(B)) / 2, symmetric = TRUE)
  tol <- max(dim(B)) * max(abs(ev$values)) * .Machine$double.eps * 100
  d <- ifelse(ev$values > tol, 1 / sqrt(ev$values), 0)
  ev$vectors %*% (d * t(ev$vectors))
}
