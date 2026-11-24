test_that("extract_models and summary preserve the rows and scores of failed fits", {
  X <- cbind(1:8, c(2, 1, 3, 2, 5, 3, 4, 5), c(1, 1, 0, 0, 1, 0, 0, 1))
  y <- c(3, 2, 5, 4, 8, 7, 8, 10)
  score <- function(fit) {
    if ("x3" %in% names(stats::coef(fit))) Inf else stats::AIC(fit)
  }
  fit <- spider(y, X, p_max = 3, q = 1, eval_func = score)
  models <- extract_models(fit)
  expect_named(models, c("dimension", "predictors", "criterion", "selected", "model_key"))
  expect_identical(models$dimension, c(1L, 1L, 1L, 2L))
  expect_identical(models$model_key, c("1", "2", "3", "1,2"))
  expect_identical(models$predictors[[4L]], 1:2)
  expect_identical(models$criterion, unlist(fit$criteria, use.names = FALSE))
  expect_identical(models$selected, c(TRUE, TRUE, FALSE, TRUE))

  result <- summary(fit)
  expect_s3_class(result, "summary.spider")
  expect_identical(result$by_dimension$dimension, 1:2)
  expect_identical(result$by_dimension$evaluated, c(3L, 1L))
  expect_identical(result$by_dimension$retained, c(2L, 1L))
  expect_identical(result$by_dimension$failed, c(1L, 0L))
  expect_identical(result$by_dimension$threshold, fit$thresholds)
  expect_output(print(fit), "Models evaluated: 4")
  expect_output(print(result), "Recorded warnings: 1")
})

test_that("plot lets the caller suppress the legend", {
  X <- cbind(1:8, c(2, 1, 3, 2, 5, 3, 4, 5))
  y <- c(3, 2, 5, 4, 8, 7, 8, 10)
  fit <- spider(y, X, p_max = 2, q = 1)
  grDevices::pdf(file = NULL)
  on.exit(grDevices::dev.off())

  by_dimension <- plot(fit, legend.text = FALSE)
  expect_identical(by_dimension, summary(fit)$by_dimension)
})
