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
