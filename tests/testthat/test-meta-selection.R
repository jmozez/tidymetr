test_that("meta_selection() matches metafor::selmodel(type = 'stepfun')", {
  skip_if_not_installed("metafor")
  skip_if_not_installed("metadat")
  d <- metadat::dat.hackshaw1998
  for (steps in list(0.025, c(0.025, 0.5))) {
    ours <- meta_selection(d, yi = yi, vi = vi, steps = steps)
    ref <- metafor::selmodel(metafor::rma(yi, vi, data = d, method = "ML"),
                             type = "stepfun", steps = steps)
    s <- attr(ours, "selection")
    expect_equal(ours$estimate, unname(c(ref$beta)), tolerance = 1e-5)
    expect_equal(s$tau2, ref$tau2, tolerance = 1e-4)
    expect_equal(s$weights$delta, ref$delta, tolerance = 1e-4)
    expect_equal(s$lrt, ref$LRT, tolerance = 1e-4)
    expect_equal(s$logLik, ref$ll, tolerance = 1e-6)
    expect_equal(ours$std.error, unname(ref$se), tolerance = 1e-2)
  }
  ours <- meta_selection(d, yi = yi, vi = vi, mods = ~year)
  ref <- metafor::selmodel(
    metafor::rma(yi, vi, mods = ~year, data = d, method = "ML"),
    type = "stepfun", steps = 0.025
  )
  expect_equal(ours$estimate, unname(c(ref$beta)), tolerance = 1e-4)
  expect_equal(ours$std.error, unname(ref$se), tolerance = 1e-2)
})

test_that("meta_selection() checks its input and warns on empty intervals", {
  d <- data.frame(yi = c(-0.5, -0.4, -0.6, -0.3, -0.45), vi = 0.01)
  expect_warning(meta_selection(d, yi = yi, vi = vi), "no studies")
  expect_error(
    meta_selection(d, yi = yi, vi = vi, steps = c(0.5, 0.1)), "increasing"
  )
  es <- meta_effect_size(adherence_cor, "ZCOR", r = ri, n = ni)
  sel <- meta_selection(es)
  expect_s3_class(sel, "meta_selection")
  g <- glance(sel)
  expect_true(all(c("estimate", "unadjusted", "p.selection") %in% names(g)))
  expect_output(print(sel), "Selection weights")
})
