test_that("Rashomon-SPIDER retains models within the tolerance", {
  set.seed(2026)

  X <- matrix(rnorm(100 * 5), nrow = 100, ncol = 5)
  y <- X[, 1] + X[, 2] + rnorm(100)

  delta <- 100

  fit <- spider_rashomon(
    y = y,
    X = X,
    p_max = 3,
    delta = delta,
    seed = 2026
  )

  expect_equal(fit$meta$completed_depth, 3L)

  for (d in seq_len(fit$meta$completed_depth)) {
    scores <- fit$criteria[[d]]

    expected <- which(
      is.finite(scores) &
        scores <= min(scores[is.finite(scores)]) + delta
    )

    expect_equal(fit$selected_group[[d]], expected)
  }
})

test_that("Rashomon-SPIDER retains only minimum-score models when delta is zero", {
  set.seed(2026)

  X <- matrix(rnorm(100 * 5), nrow = 100, ncol = 5)
  y <- X[, 1] + X[, 2] + rnorm(100)

  fit <- spider_rashomon(
    y = y,
    X = X,
    p_max = 3,
    delta = 0,
    seed = 2026
  )

  scores <- fit$criteria[[1]]

  expected <- which(scores == min(scores[is.finite(scores)]))

  expect_equal(fit$selected_group[[1]], expected)
})

test_that("Rashomon-SPIDER rejects invalid delta values", {
  set.seed(2026)

  X <- matrix(rnorm(100 * 5), nrow = 100, ncol = 5)
  y <- X[, 1] + X[, 2] + rnorm(100)

  expect_error(
    spider_rashomon(y, X, p_max = 3, delta = -1),
    "delta must be"
  )

  expect_error(
    spider_rashomon(y, X, p_max = 3, delta = NA),
    "delta must be"
  )

  expect_error(
    spider_rashomon(y, X, p_max = 3, delta = Inf),
    "delta must be"
  )
})

test_that("Rashomon-SPIDER is reproducible with the same seed", {
  set.seed(2026)

  X <- matrix(rnorm(100 * 5), nrow = 100, ncol = 5)
  y <- X[, 1] + X[, 2] + rnorm(100)

  fit1 <- spider_rashomon(
    y, X, p_max = 3, delta = 100,
    m = 3, seed = 2026
  )

  fit2 <- spider_rashomon(
    y, X, p_max = 3, delta = 100,
    m = 3, seed = 2026
  )

  expect_identical(fit1$group, fit2$group)
  expect_identical(fit1$criteria, fit2$criteria)
  expect_identical(fit1$selected_group, fit2$selected_group)
})

test_that("Rashomon-SPIDER stops when no eligible children exist", {
  set.seed(2026)

  X <- matrix(rnorm(100 * 5), nrow = 100, ncol = 5)
  y <- X[, 1] + X[, 2] + rnorm(100)

  fit <- spider_rashomon(
    y, X, p_max = 3, delta = 0,
    seed = 2026
  )

  expect_equal(length(fit$id_screening), 1L)
  expect_equal(fit$meta$completed_depth, 1L)
  expect_equal(fit$meta$stop_reason, "no_eligible_children")
})

test_that("Rashomon-SPIDER respects the candidate cap", {
  set.seed(2026)

  X <- matrix(rnorm(100 * 5), nrow = 100, ncol = 5)
  y <- X[, 1] + X[, 2] + rnorm(100)

  fit <- spider_rashomon(
    y, X, p_max = 3, delta = 100,
    m = 3, seed = 2026
  )

  expect_equal(nrow(fit$group[[1]]), ncol(X))
  expect_equal(nrow(fit$group[[2]]), 3L)
  expect_equal(fit$meta$completed_depth, 3L)

  for (d in 2:fit$meta$completed_depth) {
    expect_true(nrow(fit$group[[d]]) <= 3)
  }
})
