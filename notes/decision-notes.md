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


3 Dec 2026 – Choosing the three questions

Proposed by: Shadman
Agreed by group on: [date / where – e.g. group chat, PC session]

Questions chosen:

Injury risk (all 620 league players). Which player characteristics are associated with a player being injured during the season?
Ashford's match results (46 matches). How do playing at home and the opponent's league rank affect the number of goals Ashford score and concede?
Playing time (all 620 league players). What explains how many minutes a player plays across the season?

Why these three:

Between them they use every variable in both datasets.
Each question needs a different kind of model: logistic regression for a binary outcome, Poisson regression for counts, and a linear model for a continuous outcome. That gives more scope to show model choice and selection than three questions all answered with the same model.
Each one is useful to the club: Q1 covers player welfare and squad availability, Q2 covers match performance, and Q3 covers squad rotation.

Options we considered and dropped:

Number of previous injuries as a count outcome (Poisson). None of the predictors were significant at the 5% level (training load came closest, p ≈ 0.07). It would have been an analysis with no finding, so we used prev_injuries as a predictor in Q1 instead.
Splitting goals scored and goals conceded into two separate questions. They use the same predictors and the same model, so having both would mean less variety in the report. We kept them together as one question (Q2).
Is Ashford different from the rest of the league? We added an Ashford indicator to the injury model and it made almost no difference (p ≈ 0.91). It's not big enough to be a question by itself, but it gets one line in Q1 because the client is Ashford.
Match result (win/draw/loss) as an outcome. With only 46 matches split three ways, there's too little information. Goals counts keep more detail.
3 Dec 2026 – Q1 Injury risk: modelling decisions
Model: logistic regression (binomial GLM), because injured is 0/1.
Starting model: age, minutes_played, training_load, prev_injuries, bmi and position.
Selection: compared models by AIC and checked each step with a likelihood ratio test.
Full model AIC ≈ 554.
Dropping minutes_played, bmi and position gives a final model of injured ~ prev_injuries + training_load + age with AIC ≈ 547 (the lowest of the models tried).
Also tested: age² (AIC went up, so not kept), training_load as a factor rather than numeric (AIC went up, so kept it numeric), a prev_injuries × training_load interaction (no improvement), team as a factor (AIC ≈ 579, much worse), and an Ashford indicator (not significant).
Early results (odds ratios, 95% CI):
Each extra previous injury: OR ≈ 1.67 (1.39 to 1.99)
Each extra training load level: OR ≈ 1.38 (1.11 to 1.71)
Each extra year of age: OR ≈ 1.11 (1.05 to 1.18)
Still to do: binned residual plot, Hosmer–Lemeshow test, ROC curve/AUC, check for influential points. [owner: ___]
3 Dec 2026 – Q2 Ashford goals: modelling decisions
Model: Poisson GLM, because goals are counts. Two models with the same predictors, one for goals scored and one for goals conceded.
Selection: compared the null model, home_away only, opponent_rank only, both, and both with an interaction.
Goals scored: home_away + opponent_rank has the lowest AIC (≈ 133). The interaction doesn't help (AIC ≈ 135).
Goals conceded: same result (AIC ≈ 102, compared with ≈ 104 with the interaction).
Early results (rate ratios):
Scored: about 2× as many goals at home (RR ≈ 2.0, p ≈ 0.01), and about 5% more goals for each place lower the opponent sits in the table (RR ≈ 1.06, p ≈ 0.005).
Conceded: about half as many at home (RR ≈ 0.52, p ≈ 0.056, borderline) and about 5% fewer for each place lower the opponent sits (RR ≈ 0.95, p ≈ 0.03).
Issues found:
The 8–0 home win against rank 24 is very influential (Cook's distance ≈ 0.64). Without it, the goals-scored effects get weaker (home p ≈ 0.06, rank p ≈ 0.11). We will report both fits and discuss this rather than quietly removing the match.
Goals scored: dispersion ≈ 0.99, so Poisson is fine. Goals conceded: dispersion ≈ 0.57 (underdispersed), which makes the standard errors conservative. Mention this in the limitations.
Only 46 matches, so the confidence intervals are wide. Say so in the report.
Still to do: residual plots, deviance goodness-of-fit test, decide whether to show the with/without 8–0 comparison as a table. [owner: ___]
3 Dec 2026 – Q3 Playing time: modelling decisions
Model: linear regression, with minutes_played as the response (continuous, roughly symmetric).
Selection:
Position only: adj R² ≈ 0.24
Position + training_load: adj R² ≈ 0.28, lowest AIC → chosen model
Adding age, bmi, prev_injuries and injured: none significant, and AIC went up
position × training_load interaction: no improvement
Team as a factor: small gain in R² but higher AIC, so not kept
Early results (compared with defenders): goalkeepers play about 580 more minutes, midfielders about 320 fewer and forwards about 620 fewer. Each extra training load level adds about 144 minutes (95% CI 96 to 191).
Interesting point for the report: injury history and being injured are not associated with fewer minutes (injured p ≈ 0.90).
Diagnostics so far: residuals look normal (Shapiro p ≈ 0.51, skew ≈ 0) and there's no clear sign of unequal variance (Breusch–Pagan p ≈ 0.17).
Limitation: training load and minutes may affect each other in either direction (players who play more may also train harder), so we describe this as an association, not cause and effect.
Still to do: residual vs fitted and QQ plots in R, check high-leverage points. [owner: ___]
3 Dec 2026 – Status of the numbers
Numbers above come from a first-pass check and are provisional. The final analysis and every number in the report will be rerun in R in the repo's code/ folder.
