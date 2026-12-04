
#' Rashomon-SPIDER model search
#'
#' Implements a variant of SPIDER that retains models based on a
#' dimension-specific criterion tolerance rather than a quantile.
#'
#' @param y Numeric response vector.
#' @param X Numeric predictor matrix.
#' @param p_max Maximum model dimension.
#' @param delta Non-negative criterion tolerance. Defaults to 2.
#' @param m Maximum number of candidates evaluated per dimension
#'   after initial screening. NULL indicates no candidate cap.
#' @param family Model family. Currently supports Gaussian regression.
#' @param eval_func Model evaluation function. Defaults to AIC.
#'   Lower criterion values are preferred.
#' @param seed Random seed for candidate sampling.
#'
#' @details
#' At each dimension, models are retained when their criterion
#' value is no greater than the minimum criterion plus delta.
#' This dimension-specific tolerance differs from a final global
#' Rashomon filter applied after the search.
#'
#' @return An object of class "spider" containing evaluated models,
#'   criterion values, retained model indices, screened predictors,
#'   retention thresholds, and search metadata.
#'
#' @seealso [spider()]
#' @export

spider_rashomon <- function(y, X, p_max, delta = 2,
                            m = NULL, family = "gaussian",
                            eval_func = stats::AIC, seed = 123) {
  if (!is.matrix(X) || !is.numeric(X) || any(dim(X) == 0L)) {
    stop("X must be a nonempty numeric matrix.", call. = FALSE)
  }
  if (!is.numeric(y) || !is.null(dim(y)) || length(y) != nrow(X)) {
    stop("y must be a numeric vector with one value per row of X.", call. = FALSE)
  }
  if (any(!is.finite(X)) || any(!is.finite(y))) {
    stop("X and y must contain only finite values (no missing or infinite values).",
         call. = FALSE)
  }

  p <- ncol(X)
  if (!spider_is_integer(p_max, 1, p)) {
    stop("p_max must be an integer from 1 to ncol(X).", call. = FALSE)
  }
  if (!spider_is_finite_scalar(delta) || delta < 0) {
    stop("delta must be a non-negative finite number.",
         call. = FALSE)
  }
  if (!is.null(m) && !spider_is_integer(m, 1, Inf)) {
    stop("m must be a positive integer or NULL.", call. = FALSE)
  }
  if (!identical(family, "gaussian")) {
    stop('family must be "gaussian" for baseline SPIDER.', call. = FALSE)
  }
  if (!is.function(eval_func)) {
    stop("eval_func must be a function of a fitted model.", call. = FALSE)
  }
  if (!spider_is_integer(seed, -.Machine$integer.max, .Machine$integer.max)) {
    stop("seed must be a single integer supported by set.seed().", call. = FALSE)
  }


  criterion_label <- if (identical(eval_func, stats::AIC)) {
    "AIC"
  } else {
    paste(deparse(substitute(eval_func)), collapse = " ")
  }
  predictor_labels <- colnames(X)
  predictor_terms <- paste0("x", seq_len(p))
  if (is.null(predictor_labels)) {
    predictor_labels <- predictor_terms
  }
  colnames(X) <- predictor_terms
  p_max <- as.integer(p_max)
  group <- criteria <- selected_group <- vector("list", p_max)
  thresholds <- numeric(p_max)
  dimension_warnings <- vector("list", p_max)
  id_screening <- integer()
  depth <- 0L
  stop_reason <- "p_max_reached"
  sample_rows <- spider_sampler(seed)

  for (d in seq_len(p_max)) {
    if (d == 1L) {
      candidates <- matrix(seq_len(p), ncol = 1L)
    } else {
      parents <- group[[d - 1L]][selected_group[[d - 1L]], , drop = FALSE]
      candidates <- spider_children(parents, id_screening)
      if (nrow(candidates) == 0L) {
        stop_reason <- "no_eligible_children"
        break
      }
      if (!is.null(m) && nrow(candidates) > m) {
        candidates <- candidates[sample_rows(nrow(candidates), m), , drop = FALSE]
      }
    }

    scored <- lapply(seq_len(nrow(candidates)), function(i) {
      spider_score(y, X, candidates[i, ], eval_func)
    })
    scores <- vapply(scored, function(result) result$score, numeric(1))
    finite <- is.finite(scores)
    # Retain models within the dimension-specific tolerance
    threshold <- if (any(finite)) {
      min(scores[finite]) + delta
    } else {
      NA_real_
    }
    retained <- which(finite & scores <= threshold)

    group[[d]] <- candidates
    criteria[[d]] <- scores
    selected_group[[d]] <- retained
    thresholds[d] <- threshold
    dimension_warnings[[d]] <- as.character(unlist(lapply(scored, function(result) {
      result$warnings
    }), use.names = FALSE))
    depth <- d

    if (d == 1L) {
      id_screening <- candidates[retained, 1L]
    }
    if (length(retained) == 0L) {
      stop_reason <- "no_retained_models"
      break
    }
  }

  structure(list(
    group = group,
    criteria = criteria,
    selected_group = selected_group,
    id_screening = id_screening,
    thresholds = thresholds[seq_len(depth)],
    meta = list(
      n = nrow(X), p = p, p_max = p_max,
      delta = delta, m = m, family = family,
      criterion = criterion_label,
      variant = "rashomon",
      retention_rule = "dimension-specific criterion tolerance",
      seed = as.integer(seed),
      seed_rule = paste("One Mersenne-Twister stream with Rejection sampling,",
                        "advanced only when the candidate cap applies."),
      predictor_names = predictor_labels,
      completed_depth = depth,
      warnings = as.character(unlist(dimension_warnings, use.names = FALSE)),
      stop_reason = stop_reason
    )
  ), class = "spider")
}
