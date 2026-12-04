# AI usage

## Amanda – Sections 7 and 8

- Tool: OpenAI ChatGPT.
- Guidance on data preparation and statistical analysis.
- Understanding and implementing the SPIDER algorithm and its variant.
- Code development, debugging, testing, and validation.
- Model comparison and performance evaluation.
- Assistance with visualization, documentation, and interpretation
  of results.
- Identification of methodological and computational limitations.

- Development: [ChatGPT conversation](https://chatgpt.com/c/6b102c01-8cdc-83ea-92b6-51c78c0063fd)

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
  

## Faraz Ahmad ( https://chatgpt.com/share/6b11da6b-ead4-83ea-8017-7b4eea15e89a )
## Yingjing Zhao (link: https://claude.ai/share/1dd56776-f2d7-44aa-b300-0ed9daaa46f1), November 26, 2026
- Step-by-step guidance for setting up the package skeleton with usethis.
- Drafting the simulation vignette: data-generating function, helper
  functions (Jaccard distance, Rashomon subset, block recovery), and
  pre-specified settings
- Check the reasons of error parts
