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
