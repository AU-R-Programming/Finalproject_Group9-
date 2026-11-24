#' Inspect a SPIDER search
#'
#' Print an overview, summarize results by model size, or plot how many
#' models were evaluated and retained at each size.
#'
#' @param x A `spider` object for `print()` or `plot()`. The print method for
#'   summaries takes an object returned by `summary()`.
#' @param object A `spider` object returned by [spider()].
#' @param ... Additional arguments passed to [graphics::barplot()] by `plot()`.
#'   The print and summary methods accept these arguments for S3 compatibility.
#' @param main,xlab,ylab Plot title and axis labels.
#' @param col Colors for evaluated and retained bars, in that order.
#' @param legend.text Set to `FALSE` to hide the legend, or supply two labels
#'   for the evaluated and retained bars. The default uses the bar labels.
#' @return `print()` returns its input invisibly. `summary()` returns a
#'   `summary.spider` object with a `by_dimension` data frame, the screening
#'   pool (`id_screening`), and the search metadata (`meta`). `plot()` returns
#'   the `by_dimension` data frame invisibly.
#' @details The table covers evaluated dimensions only. The evaluated count
#'   includes fits with missing scores. The best criterion is the minimum
#'   finite score at each dimension, or `NA` if there are no finite scores.
#' @examples
#' x <- cbind(1:8, c(2, 1, 3, 2, 5, 3, 4, 5))
#' y <- c(3, 2, 5, 4, 8, 7, 8, 10)
#' fit <- spider(y, x, p_max = 2, q = 1)
#' print(fit)
#' summary(fit)
#' plot(fit)
#' @name spider-methods
NULL

#' @rdname spider-methods
#' @export
print.spider <- function(x, ...) {
  by_dimension <- spider_dimension_summary(x)
  cat("SPIDER model search\n")
  cat("Criterion:", x$meta$criterion, "\n")
  cat("Screened predictors:", length(x$id_screening), "of", x$meta$p, "\n")
  cat("Models evaluated:", sum(by_dimension$evaluated),
      "| retained:", sum(by_dimension$retained), "\n")
  cat("Completed depth:", x$meta$completed_depth, "of", x$meta$p_max, "\n")
  cat("Stopping reason:", x$meta$stop_reason, "\n")
  invisible(x)
}

#' @rdname spider-methods
#' @export
summary.spider <- function(object, ...) {
  structure(list(
    by_dimension = spider_dimension_summary(object),
    id_screening = object$id_screening,
    meta = object$meta
  ), class = "summary.spider")
}

#' @rdname spider-methods
#' @export
print.summary.spider <- function(x, ...) {
  cat("SPIDER model search by dimension\n")
  cat("Criterion:", x$meta$criterion, "\n")
  print(x$by_dimension, row.names = FALSE)
  cat("Stopping reason:", x$meta$stop_reason, "\n")
  if (length(x$meta$warnings) > 0L) {
    cat("Recorded warnings:", length(x$meta$warnings), "\n")
  }
  invisible(x)
}

#' @rdname spider-methods
#' @export
plot.spider <- function(x, ..., main = "SPIDER search by model size",
                        xlab = "Number of predictors", ylab = "Number of models",
                        col = c("#A9BDCF", "#25496D"), legend.text = TRUE) {
  by_dimension <- spider_dimension_summary(x)
  counts <- rbind(Evaluated = by_dimension$evaluated, Retained = by_dimension$retained)
  graphics::barplot(counts, beside = TRUE, names.arg = by_dimension$dimension,
                    legend.text = legend.text, main = main, xlab = xlab, ylab = ylab,
                    col = col, ...)
  invisible(by_dimension)
}

spider_dimension_summary <- function(x) {
  dimensions <- seq_len(x$meta$completed_depth)
  scores <- x$criteria[dimensions]
  data.frame(
    dimension = dimensions,
    evaluated = vapply(x$group[dimensions], nrow, integer(1)),
    retained = lengths(x$selected_group[dimensions]),
    failed = vapply(scores, function(values) sum(!is.finite(values)), integer(1)),
    best_criterion = vapply(scores, function(values) {
      finite <- values[is.finite(values)]
      if (length(finite) > 0L) min(finite) else NA_real_
    }, numeric(1)),
    threshold = x$thresholds[dimensions]
  )
}
