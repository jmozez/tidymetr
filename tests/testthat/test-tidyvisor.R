bcg <- meta_effect_size(bcg_trials, "RR",
  event1 = tpos, n1 = tpos + tneg, event2 = cpos, n2 = cpos + cneg,
  study = author
)

test_that("met_advise() checks the data and recommends steps", {
  a <- met_advise(bcg)
  expect_s3_class(a, "met_advice")
  expect_identical(a$question, "pool")
  expect_true(all(c("check", "value", "meaning") %in% names(a$checks)))
  expect_gt(nrow(a$advice), 0)
  expect_identical(met_advise(bcg, treatment = "trt")$question, "network")
  small <- met_advise(bcg[1:4, ])
  expect_true(any(grepl("fewer than 5", small$checks$meaning)))
  expect_error(met_advise(1:3), "data frame")
  expect_message(print(a), "tidyvisor")
})

test_that("met_interpret() explains a pooled model in sentences", {
  fit <- meta_pool(bcg, test = "hksj")
  i <- met_interpret(fit)
  expect_s3_class(i, "met_interpretation")
  sections <- c("Pooled effect", "After the overall test", "For the paper")
  expect_true(all(sections %in% names(i$sections)))
  expect_match(
    i$sections$`Pooled effect`[1], "risk ratio from 13 effects: 0.489"
  )
  expect_true(any(grepl("prediction interval", i$sections$`Pooled effect`)))
  expect_message(print(i), "what the results show")
})

test_that("met_interpret() explains moderators and networks", {
  r <- met_interpret(meta_regress(bcg, ~ablat))
  expect_true(any(grepl("QM", r$sections$Moderators)))
  sg <- meta_subgroup(bcg, group = alloc)
  si <- met_interpret(sg)$sections
  expect_match(si$Subgroups[1], "subgroup of alloc", fixed = TRUE)
  expect_length(si$Subgroups, 6)
  rr <- met_num(exp(sg$estimate[sg$term == "random"]))
  expect_match(si$Subgroups[3], paste0("random: ", rr), fixed = TRUE)
  expect_match(si$Subgroups[5], "Q(2) = 1.86", fixed = TRUE)
  expect_match(si$Subgroups[5], "do not differ clearly")
  expect_true(any(grepl("alternate, systematic", si$`After the overall test`)))
  common <- meta_subgroup(bcg, group = alloc, tau2 = "common")
  sc <- met_interpret(common)$sections
  expect_match(sc$Subgroups[6], "share one between-study variance")
  hksj <- meta_subgroup(bcg, group = alloc, tau2 = "common", test = "hksj")
  sh <- met_interpret(hksj)$sections
  expect_match(sh$Subgroups[5], "F(2, 10) = ", fixed = TRUE)
  pw <- meta_pairwise(smoking_cessation,
    study = study, treatment = trt,
    measure = "OR", event = xi, n = ni
  )
  net <- meta_network(pw,
    study = study, treat1 = treat1, treat2 = treat2,
    reference = "no_contact", small_values = "bad"
  )
  n <- met_interpret(net)
  expect_true(any(grepl("small_values", n$sections$Network)))
  expect_error(met_interpret(1), "cannot explain")
})
