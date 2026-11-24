# AI usage

## Baseline implementation, November 24, 2026

- Tool: OpenAI Codex. Faraz requested implementation of the first baseline
  commit against the course assignment and SPIDER algorithm specification.
- Codex drafted the baseline search, input validation, score handling, and
  function documentation in this commit.
- Codex checked the generated implementation in R 4.3.3 using synthetic
  inputs. With tied scores and six predictors, the uncapped search was checked
  against `choose(6, d)` and retained-parent membership. Capped searches were
  checked for reproducibility and preservation of the caller's random seed.
  Deliberate errors and nonfinite scores were checked for alignment with model
  rows and exclusion from retention. Singleton AIC scores were compared with
  separately fitted `lm()` models.
- Add the chat link or export and the team's own review and validation evidence
  before submission.

## Methods and model extraction, November 24, 2026

- Codex drafted the S3 methods, the model extraction table, and their help
  pages. Codex ran the README example from the installed package in R 4.3.3.
- Extraction was checked against the stored model matrices, scores, and
  retained row indices. Additional checks covered early stopping, all failed
  fits, and plotting evaluated and retained counts to a PDF device.

## Invariants and regression tests, November 24, 2026

- Codex drafted the permanent tests and the implementation bug vignette.
- The legend regression test failed against the code in `1b882ec`: the caller's
  setting and a hard-coded default were both passed to `barplot()`. Codex
  changed the method to take `legend.text` explicitly and verified the same
  test against the corrected code.
- The baseline tests compare independently fitted AIC scores and known model
  counts, and check that rejected or failed candidates remain aligned with
  their original rows.
