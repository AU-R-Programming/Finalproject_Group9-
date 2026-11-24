#' Search sparse Gaussian linear models with SPIDER
#'
#' Score all singleton models, then extend retained models using screened
#' predictors. Remove duplicate subsets before applying the candidate cap.
#' Smaller criterion values are better, and all ties at the threshold are kept.
#'
#' @param y Finite numeric response vector with one value per row of `X`.
#' @param X Nonempty numeric predictor matrix with finite entries. Predictors
#'   are identified by column position, so names are optional. Missing and
#'   infinite values in `X` or `y` are rejected before fitting.
#' @param p_max Maximum model dimension, an integer from 1 to `ncol(X)`.
#' @param q Retention quantile in `(0, 1]`.
#' @param m Positive integer cap on distinct candidates at dimensions two and
#'   higher, or `NULL` for no cap. Every singleton is evaluated.
#' @param family Model family. The baseline supports `"gaussian"`.
#' @param eval_func Deterministic function of a fitted `lm` object that returns
#'   a single finite numeric score. The default is [stats::AIC()].
#' @param seed Integer seed for uniform sampling without replacement. Only
#'   capped dimensions draw from this stream. The caller's RNG kinds and
#'   `.Random.seed` are restored after each draw.
#' @param quantile_type Integer from 1 to 9 passed to [stats::quantile()].
#'   Type 1 (the inverse empirical distribution function) is the default.
#' @details Models use an intercept and internal predictor names of the form
#'   `x1`, `x2`, and so on, based on the original column positions. A failed
#'   fit or criterion evaluation, or an invalid score, leaves an `NA_real_`
#'   in the corresponding score position. Only finite scores contribute to
#'   thresholds or retention. Fit and criterion warnings are recorded in
#'   `meta$warnings`; a warning alone does not invalidate a finite score.
#' @return An S3 object of class `spider`. `group` holds integer model matrices,
#'   `criteria` holds aligned scores, and `selected_group` holds retained row
#'   indices. Each list has length `p_max` with `NULL` for unvisited dimensions.
#'   `id_screening` holds screened predictor positions and `thresholds` has one
#'   value per evaluated dimension (`NA_real_` if no finite scores). `meta`
#'   records settings, predictor labels, completion depth, warnings, and why
#'   the search stopped.
#' @examples
#' x <- cbind(1:8, c(2, 1, 3, 2, 5, 3, 4, 5))
#' y <- c(3, 2, 5, 4, 8, 7, 8, 10)
#' result <- spider(y, x, p_max = 2, q = 1)
#' result$group[[2]]
#' @export
spider <- function(y, X, p_max, q, m = NULL, family = "gaussian",
                   eval_func = stats::AIC, seed = 123, quantile_type = 1) {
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
  if (!spider_is_finite_scalar(q) || q <= 0 || q > 1) {
    stop("q must be a single number in (0, 1].", call. = FALSE)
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
  if (!spider_is_integer(quantile_type, 1, 9)) {
    stop("quantile_type must be an integer from 1 to 9.", call. = FALSE)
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
    threshold <- if (any(finite)) {
      stats::quantile(scores[finite], probs = q, type = quantile_type, names = FALSE)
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
      n = nrow(X), p = p, p_max = p_max, q = q, m = m, family = family,
      criterion = criterion_label, quantile_type = as.integer(quantile_type),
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

spider_is_finite_scalar <- function(x) {
  is.numeric(x) && is.null(dim(x)) && length(x) == 1L && is.finite(x)
}

spider_is_integer <- function(x, lower, upper) {
  spider_is_finite_scalar(x) && x >= lower && x <= upper && x == trunc(x)
}

spider_children <- function(parents, screening) {
  d <- ncol(parents) + 1L
  children <- lapply(seq_len(nrow(parents)), function(i) {
    parent <- parents[i, ]
    addable <- setdiff(screening, parent)
    if (length(addable) == 0L) {
      return(matrix(integer(), nrow = 0L, ncol = d))
    }
    t(vapply(addable, function(j) sort.int(c(parent, j)), integer(d)))
  })
  unique(do.call(rbind, children))
}

spider_score <- function(y, X, subset, eval_func) {
  messages <- character()
  model_data <- as.data.frame(X[, subset, drop = FALSE])
  model_data$response <- y
  formula <- stats::reformulate(colnames(X)[subset], response = "response")
  score <- tryCatch(
    withCallingHandlers({
      fit <- stats::lm(formula, data = model_data, na.action = stats::na.fail)
      value <- eval_func(fit)
      if (!spider_is_finite_scalar(value)) {
        stop("eval_func must return one finite numeric score.", call. = FALSE)
      }
      as.numeric(value)
    }, warning = function(w) {
      messages <<- c(messages, conditionMessage(w))
      invokeRestart("muffleWarning")
    }),
    error = function(e) {
      messages <<- c(messages, conditionMessage(e))
      NA_real_
    }
  )
  if (length(messages) > 0L) {
    messages <- paste0("Model {", paste(subset, collapse = ", "), "}: ", messages)
  }
  list(score = score, warnings = messages)
}

spider_sampler <- function(seed) {
  stream <- NULL
  function(n, m) {
    had_seed <- exists(".Random.seed", envir = .GlobalEnv, inherits = FALSE)
    if (had_seed) {
      previous_seed <- get(".Random.seed", envir = .GlobalEnv, inherits = FALSE)
    }
    previous_kind <- RNGkind()
    on.exit({
      suppressWarnings(do.call(RNGkind, as.list(previous_kind)))
      if (had_seed) {
        assign(".Random.seed", previous_seed, envir = .GlobalEnv)
      } else if (exists(".Random.seed", envir = .GlobalEnv, inherits = FALSE)) {
        rm(".Random.seed", envir = .GlobalEnv)
      }
    })

    if (is.null(stream)) {
      set.seed(seed, kind = "Mersenne-Twister", normal.kind = "Inversion",
               sample.kind = "Rejection")
    } else {
      assign(".Random.seed", stream, envir = .GlobalEnv)
    }
    rows <- sample.int(n, m, replace = FALSE)
    stream <<- get(".Random.seed", envir = .GlobalEnv, inherits = FALSE)
    rows
  }
}
