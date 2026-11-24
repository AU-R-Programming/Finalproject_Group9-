#' Extract evaluated models from a SPIDER search
#'
#' Return one row per evaluated candidate, in dimension order and in the
#' stored row order within each dimension. Failed candidates remain in the
#' table with a missing criterion and `selected = FALSE`.
#'
#' @param x A `spider` object returned by [spider()].
#' @return A data frame with `dimension` (number of predictors), `predictors`
#'   (a list column of sorted integer predictor positions), `criterion`
#'   (the score), `selected` (whether the row was retained), and `model_key`
#'   (the sorted positions joined with commas, such as `"1,3"`). Match the
#'   positions to the original labels with `x$meta$predictor_names`.
#' @examples
#' x <- cbind(1:8, c(2, 1, 3, 2, 5, 3, 4, 5))
#' y <- c(3, 2, 5, 4, 8, 7, 8, 10)
#' extract_models(spider(y, x, p_max = 2, q = 1))
#' @export
extract_models <- function(x) {
  if (!inherits(x, "spider")) {
    stop("x must be a spider object returned by spider().", call. = FALSE)
  }

  dimensions <- seq_len(x$meta$completed_depth)
  tables <- lapply(dimensions, function(d) {
    models <- x$group[[d]]
    rows <- seq_len(nrow(models))
    predictors <- lapply(rows, function(i) as.integer(models[i, ]))
    data.frame(
      dimension = rep.int(d, length(rows)),
      predictors = I(predictors),
      criterion = x$criteria[[d]],
      selected = rows %in% x$selected_group[[d]],
      model_key = vapply(predictors, paste, character(1), collapse = ","),
      stringsAsFactors = FALSE
    )
  })
  do.call(rbind, tables)
}
