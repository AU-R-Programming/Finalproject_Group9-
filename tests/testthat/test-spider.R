spider_fixture <- function(p = 6L) {
  t <- seq_len(24L)
  X <- vapply(seq_len(p), function(j) sin(t * j / 7) + cos(t / (j + 1)),
              numeric(length(t)))
  list(X = X, y = X[, 1L] - 2 * X[, 2L] + sin(t / 3))
}

constant_score <- function(fit) 1

fit_positions <- function(fit) {
  as.integer(sub("^x", "", attr(stats::terms(fit), "term.labels")))
}

test_that("stored rows are canonical, scored, aligned, and descend from retained parents", {
  data <- spider_fixture()
  score <- function(fit) sum(fit_positions(fit))
  result <- spider(data$y, data$X, p_max = 3, q = 0.75, eval_func = score)

  expect_s3_class(result, "spider")
  expect_named(result, c("group", "criteria", "selected_group", "id_screening",
                         "thresholds", "meta"))
  expect_length(result$group, 3L)
  expect_length(result$criteria, 3L)
  expect_length(result$selected_group, 3L)
  expect_identical(result$meta$completed_depth, 3L)
  expect_identical(result$group[[1L]], matrix(1:6, ncol = 1L))
  expect_identical(result$id_screening, 1:5)
  for (d in seq_len(result$meta$completed_depth)) {
    models <- result$group[[d]]
    scores <- result$criteria[[d]]
    retained <- result$selected_group[[d]]
    expect_true(is.matrix(models) && is.integer(models))
    expect_identical(ncol(models), d)
    expect_length(scores, nrow(models))
    expect_true(all(apply(models, 1L, function(row) all(diff(row) > 0L))))
    expect_identical(anyDuplicated(models), 0L)
    expect_equal(scores, rowSums(models))
    expect_true(all(retained >= 1L & retained <= nrow(models)))
    expect_identical(retained, which(scores <= result$thresholds[d]))
    expect_identical(result$thresholds[d],
                     stats::quantile(scores, 0.75, type = 1, names = FALSE))
    if (d > 1L) {
      expect_true(all(models %in% result$id_screening))
      parents <- result$group[[d - 1L]][result$selected_group[[d - 1L]], , drop = FALSE]
      has_parent <- apply(models, 1L, function(child) {
        any(apply(parents, 1L, function(parent) all(parent %in% child)))
      })
      expect_true(all(has_parent))
    }
  }
})

test_that("the cap is applied after deduplication and never caps singletons", {
  data <- spider_fixture(4L)
  run <- function(cap, seed) {
    spider(data$y, data$X, 3, 1, m = cap, seed = seed, eval_func = constant_score)
  }
  all <- run(NULL, 11L)
  expect_equal(vapply(all$group, nrow, integer(1)), choose(4, 1:3))
  expect_identical(run(6L, 11L)$group, all$group)
  expect_identical(run(99L, 12L)$group, all$group)
  capped <- run(1L, 11L)
  expect_identical(dim(capped$group[[1L]]), c(4L, 1L))
  expect_identical(dim(capped$group[[2L]]), c(1L, 2L))
  expect_identical(dim(capped$group[[3L]]), c(1L, 3L))
  expect_identical(capped$selected_group[[2L]], 1L)
  expect_identical(capped$selected_group[[3L]], 1L)
})

test_that("seeds reproduce capped searches and have no effect without the cap", {
  data <- spider_fixture()
  run <- function(seed, m) {
    spider(data$y, data$X, 4, 1, m = m, seed = seed, eval_func = constant_score)
  }
  had_seed <- exists(".Random.seed", envir = .GlobalEnv, inherits = FALSE)
  if (had_seed) before_seed <- get(".Random.seed", envir = .GlobalEnv)
  before_kind <- RNGkind()
  first <- run(11L, 3L)
  expect_identical(first, run(11L, 3L))
  other <- run(12L, 3L)
  expect_identical(first$group[[1L]], other$group[[1L]])
  expect_false(identical(first$group[[2L]], other$group[[2L]]))
  expect_identical(vapply(first$group, nrow, integer(1)), c(6L, 3L, 3L, 3L))
  expect_identical(run(11L, NULL)$group, run(12L, NULL)$group)
  expect_identical(run(11L, NULL)$criteria, run(12L, NULL)$criteria)
  expect_identical(RNGkind(), before_kind)
  expect_identical(exists(".Random.seed", envir = .GlobalEnv, inherits = FALSE), had_seed)
  if (had_seed) expect_identical(get(".Random.seed", envir = .GlobalEnv), before_seed)
})

test_that("ties stay in the search and a single screened predictor cannot grow", {
  data <- spider_fixture(5L)
  tied_score <- function(fit) sum(c(2, 1, 1, 4, 5)[fit_positions(fit)])
  tied <- spider(data$y, data$X, 3, 0.2, eval_func = tied_score)
  expect_identical(tied$thresholds, c(1, 2))
  expect_identical(tied$id_screening, c(2L, 3L))
  expect_identical(tied$selected_group[[1L]], c(2L, 3L))
  expect_identical(tied$group[[2L]], matrix(c(2L, 3L), nrow = 1L))
  expect_identical(tied$meta$stop_reason, "no_eligible_children")

  single <- spider(data$y, data$X, 3, 0.2, eval_func = function(fit) fit_positions(fit)[1L])
  expect_identical(single$id_screening, 1L)
  expect_identical(single$meta$completed_depth, 1L)
  expect_identical(single$meta$stop_reason, "no_eligible_children")
  expect_identical(single$group[2:3], list(NULL, NULL))
  expect_identical(single$criteria[2:3], list(NULL, NULL))
  expect_identical(single$selected_group[2:3], list(NULL, NULL))
  expect_length(single$thresholds, 1L)
})

test_that("failed and nonfinite scores preserve alignment and do not enter retention", {
  data <- spider_fixture(5L)
  scored <- function(fit) {
    indices <- fit_positions(fit)
    if (length(indices) == 2L) return(numeric())
    if (indices == 1L) stop("criterion could not evaluate this fit")
    if (indices == 2L) return(Inf)
    if (indices == 3L) return(NaN)
    if (indices == 4L) warning("criterion warning with a valid score")
    indices
  }
  result <- spider(data$y, data$X, 3, 1, eval_func = scored)
  expect_identical(result$criteria[[1L]], c(NA_real_, NA_real_, NA_real_, 4, 5))
  expect_identical(result$id_screening, 4:5)
  expect_identical(result$group[[2L]], matrix(4:5, nrow = 1L))
  expect_identical(result$criteria[[2L]], NA_real_)
  expect_identical(result$selected_group[[2L]], integer())
  expect_identical(result$thresholds, c(5, NA_real_))
  expect_identical(result$meta$completed_depth, 2L)
  expect_identical(result$meta$stop_reason, "no_retained_models")
  expect_null(result$group[[3L]])
  expect_true(any(grepl("criterion could not evaluate", result$meta$warnings)))
  expect_true(any(grepl("warning with a valid score", result$meta$warnings)))
  expect_true(any(grepl("one finite numeric score", result$meta$warnings)))
})

test_that("unnamed predictors match separately fitted AIC models and use the requested quantile", {
  data <- spider_fixture()
  expect_null(colnames(data$X))
  result <- spider(data$y, data$X, 1, 0.32, quantile_type = 7)
  expected <- vapply(seq_len(ncol(data$X)), function(j) {
    stats::AIC(stats::lm(data$y ~ data$X[, j]))
  }, numeric(1))
  expect_equal(result$criteria[[1L]], expected)
  expect_equal(result$thresholds, stats::quantile(expected, 0.32, type = 7, names = FALSE))
  expect_identical(result$meta$predictor_names, paste0("x", seq_len(ncol(data$X))))
})

test_that("invalid inputs produce useful errors", {
  data <- spider_fixture()
  y <- data$y
  X <- data$X
  expect_error(spider(y, X, 7, 0.5), "p_max")
  expect_error(spider(y, X, 1.5, 0.5), "p_max")
  expect_error(spider(y, X, 2, 0), "q must")
  expect_error(spider(y, X, 2, 1.01), "q must")
  expect_error(spider(y, X, 2, 0.5, m = 0), "m must")
  expect_error(spider(y, X, 2, 0.5, m = -1), "m must")
  expect_error(spider(y, X, 2, 0.5, m = 1.5), "m must")
  expect_error(spider(y[-1], X, 2, 0.5), "one value per row")
  expect_error(spider(y, as.data.frame(X), 2, 0.5), "numeric matrix")
  expect_error(spider(replace(y, 1, NA_real_), X, 2, 0.5), "finite values")
  expect_error(spider(y, replace(X, 1, Inf), 2, 0.5), "finite values")
  expect_error(spider(y, X, 2, 0.5, family = "binomial"), "family must")
  expect_error(spider(y, X, 2, 0.5, seed = NA_integer_), "seed must")
  expect_error(spider(y, X, 2, 0.5, quantile_type = 10), "quantile_type")
  expect_error(spider(y, X, 2, 0.5, eval_func = "AIC"), "eval_func must")
})
