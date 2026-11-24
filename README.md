# spider

An R package implementing the SPIDER model-search algorithm for sparse
Gaussian linear regression.

## Installation

```r
# install.packages("remotes")
remotes::install_github("AU-R-Programming/Finalproject_Group9-")
```

## Example

```r
library(spider)
set.seed(1)
X <- matrix(rnorm(100 * 6), 100, 6, dimnames = list(NULL, paste0("x", 1:6)))
y <- X[, 1] - 2 * X[, 3] + rnorm(100)
fit <- spider(y, X, p_max = 3, q = 0.5, m = 20)
print(fit)
head(extract_models(fit))
```

Use `summary(fit)` for counts and criterion cutoffs by model size, and
`plot(fit)` to compare evaluated and retained counts. `extract_models(fit)`
returns one row per evaluated model, with the criterion score, retention flag,
and a model key such as `"1,3"`. Its `predictors` list column stores integer
positions in `X`; the original labels are in `fit$meta$predictor_names`.
