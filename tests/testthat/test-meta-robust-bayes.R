# Reference values from clubSandwich 0.6 (coef_test, vcov = "CR2") and
# bayesmeta 3.5.

test_that("meta_rve(fit) matches clubSandwich for a multilevel model", {
  fit <- meta_multilevel(school_calendar, yi = yi, vi = vi,
                         cluster = district, within = school)
  res <- meta_rve(fit)
  expect_s3_class(res, "meta_fit")
  expect_equal(res$estimate, 0.1847131637, tolerance = 1e-6)
  expect_equal(res$std.error, 0.08445799544, tolerance = 1e-5)
  expect_equal(res$df, 9.863156233, tolerance = 1e-5)
  expect_equal(res$p.value, 0.05396674247, tolerance = 1e-4)
  expect_identical(names(res)[4:5], c("statistic", "df"))
  rob <- fit_info(res)$robust
  expect_identical(rob$model, "fitted")
  expect_identical(rob$n_clusters, 11L)
  expect_true(is.na(rob$rho))
  expect_equal(rob$df, res$df)
  expect_output(print(res), "working model from the fit, 11 clusters")
  # the outer level is the default cluster
  expect_equal(meta_rve(fit, cluster = district)$std.error, res$std.error)
})

test_that("meta_rve(fit) matches clubSandwich for meta-regression", {
  fit <- meta_regress(school_calendar, ~year, yi = yi, vi = vi)
  expect_warning(res <- meta_rve(fit, cluster = district), "Fewer than 4")
  expect_equal(res$std.error, c(17.95196201878, 0.00901070775),
               tolerance = 1e-5)
  expect_equal(res$df, c(3.269288028, 3.301626466), tolerance = 1e-5)
  expect_equal(res$estimate, fit$estimate, tolerance = 1e-8)
  ml <- meta_multilevel(school_calendar, yi = yi, vi = vi,
                        cluster = district, within = school, mods = ~year)
  res2 <- meta_rve(ml)
  expect_equal(res2$std.error, c(19.91892886272, 0.01000342432),
               tolerance = 1e-5)
  expect_equal(res2$df, c(4.154730055, 4.188998651), tolerance = 1e-5)
})

test_that("meta_rve(fit) checks its input", {
  fit <- meta_pool(school_calendar, yi = yi, vi = vi)
  expect_error(meta_rve(fit), "cluster")
  expect_error(meta_rve(fit, cluster = c(1, 2)), "one non-missing")
  expect_error(meta_rve(fit, cluster = district, rho = 0.5), "rho")
  expect_error(meta_rve(fit, cluster = district, mods = ~year), "mods")
})

bcg_es <- function() {
  meta_effect_size(bcg_trials, "RR",
    event1 = tpos, n1 = tpos + tneg, event2 = cpos, n2 = cpos + cneg
  )
}

test_that("meta_bayes() matches bayesmeta and direct quadrature", {
  res <- meta_bayes(bcg_es())
  tau <- res[res$term == "tau", ]
  expect_equal(c(tau$estimate, tau$mean, tau$sd),
               c(0.5537537973, 0.5719096716, 0.1430049490), tolerance = 1e-5)
  expect_equal(c(tau$conf.low, tau$conf.high), c(0.3455038200, 0.9018950856),
               tolerance = 1e-4)
  mu <- res[res$term == "overall", ]
  # Adaptive quadrature with stats::integrate(); bayesmeta agrees to 1e-3
  expect_equal(mu$mean, -0.7118600082, tolerance = 1e-6)
  expect_equal(mu$conf.low, -1.091196874, tolerance = 1e-5)
  expect_equal(mu$mean, -0.7118214, tolerance = 1e-3)
  pred <- res[res$term == "prediction", ]
  expect_equal(pred$mean, mu$mean)
  expect_gt(pred$sd, mu$sd)
  expect_lt(attr(res, "prob_positive"), 0.001)
  post <- attr(res, "posterior")
  d <- post$density
  area <- sum(diff(post$tau) * (d[-1] + d[-length(d)]) / 2)
  expect_equal(area, 1, tolerance = 1e-8)
})

test_that("meta_bayes() handles priors and few studies", {
  es <- bcg_es()
  r2 <- meta_bayes(es, mu_sd = 4, tau_prior = "half_cauchy")
  expect_equal(r2$mean[2], 0.5879780, tolerance = 1e-5)
  few <- meta_bayes(es[1:3, ])
  expect_equal(few$estimate[2], 0.2609205, tolerance = 1e-5)
  expect_true(all(few$conf.low < few$conf.high))
  expect_error(meta_bayes(es, tau_scale = 0), "tau_scale")
  expect_error(meta_bayes(es, mu_sd = -1), "mu_sd")
})
