# SPIDER design

## Search and retention

SPIDER fits Gaussian linear models with an intercept and ranks them by a criterion for which smaller values are better. AIC is the default. The search first fits every one-predictor model. Predictors whose models pass the retention threshold form the screening set used throughout the search.

At each later dimension, every retained model from the previous dimension can grow by adding one screened predictor it does not already contain. The same subset can come from several parents. The search sorts each subset by column index and removes duplicate rows before applying the candidate cap `m`. If the pool exceeds the cap, it samples uniformly without replacement and evaluates only the sampled rows. The seed controls this sampling, and the sampler restores the caller's random-number state.

The baseline computes the configured `q` quantile of the finite scores at each dimension and retains every model at or below it, including ties. Rashomon-SPIDER keeps the same search and replaces the quantile with the best finite score at that dimension plus `delta`. This threshold controls which models can generate children. The analyses can also apply a separate global AIC tolerance to the completed search to compare near-optimal models across sizes.

## Stored results and invariants

- `group[[d]]` is an integer matrix with `d` columns and one row per evaluated subset. The indices refer to the original columns of `X`. Rows are unique and indices in each row are strictly increasing.
- `criteria[[d]][i]` is the score of row `i` in that matrix. A failed fit or invalid score leaves an `NA_real_` in the same position. Every index in `selected_group[[d]]` points to a finite score at or below the threshold.
- `id_screening` stores the retained singleton predictors. Every evaluated model after the singleton stage contains only screened predictors and extends at least one retained model from the preceding dimension.
- `thresholds` records the cutoff for each evaluated dimension. A dimension with no finite score has an `NA_real_` cutoff. `meta` stores the settings, predictor labels, completed depth, fit or scoring messages, and stopping reason. Both searches use the same `spider` class and work with the same methods and `extract_models()`.

## Stopping behavior

The search ends after evaluating dimension `p_max`, when a scored dimension retains no models, or when the retained models have no eligible children. An evaluated dimension stays in the result even if none of its scores is finite. Unvisited dimensions remain `NULL` in the model, score, and retention lists.
