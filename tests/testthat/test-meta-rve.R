test_that("meta_rve() matches rma.mv() with clubSandwich CR2 tests", {
  skip_if_not_installed("metafor")
  skip_if_not_installed("clubSandwich")
  d <- as.data.frame(school_calendar)
  d$x <- d$year - 1990
  for (rho in c(0.6, 0.8)) {
    V <- metafor::vcalc(vi,
      cluster = district, obs = study, rho = rho, data = d
    )
    for (model in c("CHE", "CE")) {
      # With few districts some tests have under 4 degrees of freedom, which
      # meta_rve() rightly warns about; the comparison with clubSandwich holds
      f <- suppressWarnings(meta_rve(d,
        cluster = district, yi = yi, vi = vi, mods = ~x,
        rho = rho, model = model
      ))
      random <- if (model == "CHE") ~ 1 | district / study else ~ 1 | district
      m <- metafor::rma.mv(yi, V, mods = ~x, random = random, data = d)
      ct <- clubSandwich::coef_test(m, vcov = "CR2", cluster = d$district)
      expect_equal(f$estimate, unname(ct$beta), tolerance = 1e-5)
      expect_equal(f$std.error, unname(ct$SE), tolerance = 1e-5)
      expect_equal(f$df, unname(ct$df_Satt), tolerance = 1e-4)
      expect_equal(f$p.value, unname(ct$p_Satt), tolerance = 1e-5)
    }
  }
})

test_that("meta_rve() checks its input and warns on few degrees of freedom", {
  d <- as.data.frame(school_calendar)
  expect_error(
    meta_rve(d, district, yi = yi, vi = vi, rho = 2), "between 0 and 1"
  )
  one <- d[d$district == d$district[1], ]
  expect_error(meta_rve(one, district, yi = yi, vi = vi), "two clusters")
  d$x <- d$year - 1990
  expect_warning(
    meta_rve(d, district, yi = yi, vi = vi, mods = ~x), "Fewer than 4"
  )
  f <- meta_rve(d, district, yi = yi, vi = vi)
  expect_s3_class(f, "meta_fit")
  expect_true("df" %in% names(f))
  expect_output(print(f), "CR2")
})
