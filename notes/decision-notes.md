# Decision notes

Record every analytical decision here: what we decided, when, and why. Include alternatives we considered and rejected. Newest entries at the bottom.

Examples of things to log: which model we chose and what else we tried, how we handled an unusual observation, why a variable was included or dropped, which criterion we used for model selection.

---

## Template (copy for each decision)

**Date:**
**Who was involved:**
**Analysis / dataset:**
**Decision:**
**Alternatives considered:**
**Why:**
**Evidence (script / output file):**

---

## Log

### 2026-10-12: Initial data observations (starter entry)
**Analysis / dataset:** Both datasets, first look
**Decision:** Flag for the group to investigate, nothing decided yet.
**Notes:**
- `ashford_matches.csv` contains one very large result (Home, 8 goals scored, 0 conceded, opponent rank 24). Check its influence in any model for goals scored before deciding how to handle it.
- `league_players.csv` has a few players with very low minutes played (e.g. under 600) and several aged 17. Check whether `minutes_played` should be treated as exposure for injury analyses.
- Players are grouped within 24 teams, so independence across rows may not hold (relevant to the week 11 mixed model material).
**Evidence:** code/01_explore_players.R, code/02_explore_ashford.R


## 3 Dec 2026 – Choosing the three questions

- **Proposed by:** Shadman
- **Agreed by group on:** 04/12/26 12:00pm 

**Questions chosen:**

1. **Injury risk (all 620 league players).** Which player characteristics are associated with a player being injured during the season?
2. **Ashford's match results (46 matches).** How do playing at home and the opponent's league rank affect the number of goals Ashford score and concede?
3. **Playing time (all 620 league players).** What explains how many minutes a player plays across the season?

**Why these three:**

- Between them they use every variable in both datasets.
- Each question needs a different kind of model: logistic regression for a binary outcome, Poisson regression for counts, and a linear model for a continuous outcome. That gives more scope to show model choice and selection than three questions all answered with the same model.
- Each one is useful to the club: Q1 covers player welfare and squad availability, Q2 covers match performance, and Q3 covers squad rotation.

**Options considered and dropped:**

| Alternative | Why it was dropped |
|---|---|
| Number of previous injuries as a count outcome (Poisson) | No predictor was significant at the 5% level (training load closest, p ≈ 0.07). Used prev_injuries as a predictor in Q1 instead. |
| Goals scored and goals conceded as two separate questions | Same predictors and same model, so less variety in the report. Kept together as Q2. |
| Is Ashford different from the rest of the league? | Ashford indicator in the injury model made almost no difference (p ≈ 0.91). Reported as one line in Q1. |
| Match result (win/draw/loss) as an outcome | Only 46 matches split three ways, so too little information. Goal counts keep more detail. |

---

## 3 Dec 2026 – Q1 Injury risk: modelling decisions

- **Model:** logistic regression (binomial GLM), because `injured` is 0/1.
- **Starting model:** age, minutes_played, training_load, prev_injuries, bmi and position.
- **Selection:** compared models by AIC and checked each step with a likelihood ratio test.
  - Full model AIC ≈ 554.
  - Final model `injured ~ prev_injuries + training_load + age`, AIC ≈ 547 (lowest of the models tried).
  - Also tested: age² (AIC went up), training_load as a factor (AIC went up), prev_injuries × training_load interaction (no improvement), team as a factor (AIC ≈ 579), Ashford indicator (not significant).

**Early results:**

| Predictor | Odds ratio | 95% CI |
|---|---|---|
| Each previous injury | 1.67 | 1.39 to 1.99 |
| Each training load level | 1.38 | 1.11 to 1.71 |
| Each year of age | 1.11 | 1.05 to 1.18 |

- **Still to do:** binned residual plot, Hosmer–Lemeshow test, ROC curve/AUC, influential points. [owner: ___]

---

## 3 Dec 2026 – Q2 Ashford goals: modelling decisions

- **Model:** Poisson GLM, because goals are counts. Two models with the same predictors, one for goals scored and one for goals conceded.
- **Selection:** compared null, home_away only, opponent_rank only, both, and both with an interaction.
  - Goals scored: home_away + opponent_rank has the lowest AIC (≈ 133). Interaction doesn't help (≈ 135).
  - Goals conceded: same result (≈ 102 vs ≈ 104 with the interaction).

**Early results:**

| Outcome | Home vs away (RR) | Each place lower the opponent ranks (RR) |
|---|---|---|
| Goals scored | 2.0 (p ≈ 0.01) | 1.06 (p ≈ 0.005) |
| Goals conceded | 0.52 (p ≈ 0.056) | 0.95 (p ≈ 0.03) |

**Issues found:**

- The 8–0 home win against rank 24 is very influential (Cook's distance ≈ 0.64). Without it, the goals-scored effects weaken (home p ≈ 0.06, rank p ≈ 0.11). We will report both fits rather than remove the match.
- Goals scored: dispersion ≈ 0.99, so Poisson is fine. Goals conceded: dispersion ≈ 0.57 (underdispersed), so standard errors are conservative. Mention in limitations.
- Only 46 matches, so confidence intervals are wide.
- **Still to do:** residual plots, deviance goodness-of-fit test, with/without 8–0 comparison table. [owner: ___]

---

## 3 Dec 2026 – Q3 Playing time: modelling decisions

- **Model:** linear regression, minutes_played as the response (continuous, roughly symmetric).

**Selection:**

| Model | Result |
|---|---|
| Position only | adj R² ≈ 0.24 |
| Position + training_load | adj R² ≈ 0.28, lowest AIC (**chosen**) |
| + age, bmi, prev_injuries, injured | None significant, AIC went up |
| position × training_load | No improvement |
| + team | Small gain in R² but higher AIC |

**Early results (compared with defenders):**

| Effect | Minutes | 95% CI |
|---|---|---|
| Goalkeeper | +579 | +407 to +750 |
| Midfielder | −322 | −437 to −206 |
| Forward | −622 | −752 to −492 |
| Each training load level | +144 | +96 to +191 |

- Injury history and injury status are not associated with fewer minutes (injured p ≈ 0.90).
- Diagnostics so far: residuals look normal (Shapiro p ≈ 0.51) and there's no clear unequal variance (Breusch–Pagan p ≈ 0.17).
- **Limitation:** training load and minutes may affect each other in either direction, so this is an association, not cause and effect.
- **Still to do:** residual vs fitted and QQ plots in R, high-leverage points. [owner: ___]

---

## 3 Dec 2026 – Status of the numbers

- Numbers above come from a first-pass check and are provisional. The final analysis and every number in the report will be rerun in R in the `code/` folder.
