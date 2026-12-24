# MTH6134 Week 10 practical (proportional odds, square tables, Bradley-Terry),
# redone on the Midland Premier League data.
#
# Practical parts redone here:
#   Part 1  mental health polr (Q1)        -> ordinal training load (1-5) from age and injury status,
#                                             league_players.csv
#   Part 2  residence mobility (Q2)        -> 3x3 square table: Ashford's result at home vs away against
#                                             the same opponent, ashford_matches.csv
#   Part 3  baseball Bradley-Terry (Q3)    -> Ashford against top / mid / bottom-ranked opponents, with a
#                                             home-advantage term
#
# Run from the folder containing league_players.csv and ashford_matches.csv:
#   Rscript MTH6134-Week10-football.R
# Needs MASS (ships with R). BradleyTerry2 is optional and used only for a cross-check.

library(MASS)

# =====================================================================================
# PART 1. Proportional odds model
# =====================================================================================
d <- read.csv("league_players.csv")
d$load <- factor(d$training_load, levels = 1:5, ordered = TRUE)    # ordinal response Y
d$inj  <- factor(ifelse(d$injured == 1, "Injured", "Fit"), levels = c("Fit", "Injured"))
print(table(d$load))

# 1. Additive and interaction models (age is continuous, injured is the binary x2)
p1 <- polr(load ~ age + inj,  data = d, Hess = TRUE)
p2 <- polr(load ~ age * inj,  data = d, Hess = TRUE)
print(summary(p1))
print(summary(p2))
print(anova(p1, p2))                                  # LR test of the interaction
cat("AIC additive:", AIC(p1), " AIC interaction:", AIC(p2), "\n")

# p-values for the additive model (polr does not print them)
ct <- coef(summary(p1)); ct <- cbind(ct, p = 2 * pnorm(-abs(ct[, "t value"])))
print(round(ct, 4))

# 2. Interpretation: polr uses logit P(Y <= j) = zeta_j - eta, so exp(beta) is the odds ratio
#    for Y being HIGHER (not lower) for a one-unit increase in the variable
orci <- exp(cbind(OR = coef(p1), confint(p1)))
print(round(orci, 3))
cat("Being injured multiplies the odds of a higher training-load category by", round(exp(coef(p1)["injInjured"]), 2), "\n")
cat("Each extra year of age multiplies those odds by", round(exp(coef(p1)["age"]), 3), "\n")

# 3. Check the proportional-odds assumption: fit a separate binary logit for each cut-point
#    (Y > 1, Y > 2, Y > 3, Y > 4). Under proportional odds the slopes are the same for every j.
chk <- sapply(1:4, function(j) {
  g <- glm(I(training_load > j) ~ age + inj, family = binomial, data = d)
  c(cut = j, coef(g), se_age = summary(g)$coefficients["age", 2],
    se_inj = summary(g)$coefficients["injInjured", 2])
})
chk <- t(chk); print(round(chk, 3))
cat("polr slopes for comparison: age", round(coef(p1)["age"], 3), " injured", round(coef(p1)["injInjured"], 3), "\n")
# Compare each binary slope with the polr slope using its standard error: differences within ~2 se
# support the assumption. The cut-points j = 1 and 4 have few cases in one category so are noisy.
z_age <- (chk[, "age"] - coef(p1)["age"]) / chk[, "se_age"]
z_inj <- (chk[, "injInjured"] - coef(p1)["injInjured"]) / chk[, "se_inj"]
print(round(rbind(age = z_age, injured = z_inj), 2))

# 4. Cumulative probabilities and logits for four example players
newd <- data.frame(age = c(20, 20, 30, 30), inj = factor(c("Fit", "Injured", "Fit", "Injured"), levels(d$inj)))
probs <- predict(p1, newd, type = "probs")
cum   <- t(apply(probs, 1, cumsum))
print(cbind(newd, round(probs, 3)))
print(cbind(newd, round(cum, 3)))
print(cbind(newd, round(qlogis(cum[, 1:4]), 3)))              # cumulative logits, linear in the covariates
# Odds ratio for injured vs fit at a given age is the same at every cut-point (the proportional odds property)
odds <- cum[, 1:4] / (1 - cum[, 1:4])
print(round(rbind(age20 = odds[1, ] / odds[2, ], age30 = odds[3, ] / odds[4, ]), 3))

# 5. Plot P(Y > 2) against age for fit and injured players
ages <- 17:36
pg <- function(st) {
  nd <- data.frame(age = ages, inj = factor(st, levels(d$inj)))
  1 - rowSums(predict(p2, nd, type = "probs")[, 1:2])      # interaction model p2 (it fits better, p < 0.001)
}
plot(ages, pg("Fit"), type = "l", lwd = 2, ylim = c(0, 1), xlab = "Age", ylab = "P(training load > 2)",
     main = "Proportional odds model with age x injury interaction")
lines(ages, pg("Injured"), lwd = 2, lty = 2)
legend("bottomright", c("Fit", "Injured"), lty = 1:2, lwd = 2, bty = "n")


# =====================================================================================
# PART 2. Symmetry and quasi-symmetry for a square table
#   Rows = Ashford's result at home, columns = result in the away fixture against the same opponent
# =====================================================================================
a <- read.csv("ashford_matches.csv")
if (!all(c("home_away", "goals_scored", "goals_conceded", "opponent_rank") %in% names(a)))
  stop("ashford_matches.csv needs home_away, goals_scored, goals_conceded, opponent_rank")
a$res <- factor(ifelse(a$goals_scored > a$goals_conceded, "W", ifelse(a$goals_scored < a$goals_conceded, "L", "D")),
                levels = c("W", "D", "L"))
h <- a[a$home_away == "Home", ]; w <- a[a$home_away == "Away", ]
pair <- merge(h[, c("opponent_rank", "res")], w[, c("opponent_rank", "res")],
              by = "opponent_rank", suffixes = c("_home", "_away"))
cat("Opponents played both home and away:", nrow(pair), "\n")
tab <- table(Home = pair$res_home, Away = pair$res_away); print(tab)
print(addmargins(tab))

sq <- as.data.frame(tab, responseName = "Freq")
sq$Home <- factor(sq$Home, levels = c("W", "D", "L")); sq$Away <- factor(sq$Away, levels = c("W", "D", "L"))
ri <- as.integer(sq$Home); ci <- as.integer(sq$Away)
# One factor level per unordered pair {i,j} (including the diagonal): that is the symmetry factor
sq$symm <- factor(paste(pmin(ri, ci), pmax(ri, ci)))

# 1. Independence (rows and columns unrelated) as a reference model
m_ind <- glm(Freq ~ Home + Away, family = poisson, data = sq)
# 2. Symmetry: P(home result = i, away result = j) = P(home = j, away = i)
m_sym <- glm(Freq ~ symm, family = poisson, data = sq)
# 3. Quasi-symmetry: symmetric association, but the home and away marginals may differ
#    (this is where a home advantage shows up). Row factor + symm.
m_qs  <- glm(Freq ~ symm + Home, family = poisson, data = sq)
res <- data.frame(model = c("independence", "symmetry", "quasi-symmetry"),
                  deviance = c(deviance(m_ind), deviance(m_sym), deviance(m_qs)),
                  df = c(df.residual(m_ind), df.residual(m_sym), df.residual(m_qs)))
res$p <- pchisq(res$deviance, res$df, lower.tail = FALSE)
print(res, digits = 4)
cat("Symmetry vs quasi-symmetry (tests equal marginals): LR =", deviance(m_sym) - deviance(m_qs),
    "on", df.residual(m_sym) - df.residual(m_qs), "df, p =",
    pchisq(deviance(m_sym) - deviance(m_qs), df.residual(m_sym) - df.residual(m_qs), lower.tail = FALSE), "\n")
fit <- cbind(sq[, c("Home", "Away", "Freq")], sym = round(fitted(m_sym), 2), qs = round(fitted(m_qs), 2))
print(fit)
# With only 23 pairs, the expected counts are tiny, so the chi-squared reference is only a rough guide.
# Marginal comparison: the home and away results distributions
print(rbind(Home = rowSums(tab), Away = colSums(tab)))


# =====================================================================================
# PART 3. Bradley-Terry model with a home-advantage term
#   "Teams": Ashford (A) and three groups of opponents by league rank (Top 1-8, Mid 9-16, Bottom 17-24).
#   Each match is a contest A v band; draws are excluded because Bradley-Terry needs a winner.
# =====================================================================================
a$band <- cut(a$opponent_rank, c(0, 8, 16, 24), labels = c("Top", "Mid", "Bottom"))
a$win  <- as.numeric(a$goals_scored > a$goals_conceded)
a$loss <- as.numeric(a$goals_scored < a$goals_conceded)
cat("Draws excluded:", sum(a$win == 0 & a$loss == 0), "of", nrow(a), "matches\n")
bt <- aggregate(cbind(win, loss) ~ band + home_away, a, sum)
bt$home <- as.numeric(bt$home_away == "Home")
print(bt)

# Design matrix with +1 for team 1 (Ashford) and -1 for the opponent band; Ashford is the reference
# (ability 0), so each coefficient is a band's ability relative to Ashford.
X <- cbind(Top = -(bt$band == "Top"), Mid = -(bt$band == "Mid"), Bottom = -(bt$band == "Bottom"))
colnames(X) <- c("Top", "Mid", "Bottom")
bt$y <- cbind(bt$win, bt$loss)
b0 <- glm(y ~ 0 + X,           family = binomial, data = bt)            # no home advantage
b1 <- glm(y ~ 0 + X + home,    family = binomial, data = bt)            # with a home-advantage term
print(summary(b1))
print(anova(b0, b1, test = "Chisq"))                                      # is home advantage needed?
cat("Home advantage: odds multiplier", round(exp(coef(b1)["home"]), 2), "\n")

# Interpretation. The opponent columns of X are coded -1, so for a match against band k the linear
# predictor is  -c_k + h*home  where c_k = lambda_k - lambda_Ashford is the band's strength relative to Ashford
# and h is the home-advantage term. Hence logit P(Ashford win) = -c_k (away) or -c_k + h (home).
lam <- coef(b1)[c("XTop", "XMid", "XBottom")]; names(lam) <- c("Top", "Mid", "Bottom")
h_adv <- coef(b1)["home"]
cat("Ability of each band relative to Ashford (lambda_k - lambda_Ashford; positive = stronger than Ashford):\n")
print(round(lam, 3))
p_away <- plogis(-lam); p_home <- plogis(-lam + h_adv)
cat("Model P(Ashford win | match decided), away and home:\n")
print(round(cbind(Away = p_away, Home = p_home), 3))
cat("Observed win proportions among decided matches:\n")
print(round(with(bt, tapply(win / (win + loss), list(band, home_away), I)), 3))
cat("Home advantage: Ashford's odds of winning are multiplied by", round(exp(h_adv), 1),
    "at home (95% CI", round(exp(h_adv - 1.96 * summary(b1)$coefficients["home", 2]), 1), "to",
    round(exp(h_adv + 1.96 * summary(b1)$coefficients["home", 2]), 0), ").\n")
# Cross-check with BradleyTerry2 if it is installed (same model, formula interface as in the practical)
if (requireNamespace("BradleyTerry2", quietly = TRUE)) {
  suppressMessages(library(BradleyTerry2))
  lv <- c("Ashford", "Top", "Mid", "Bottom")
  bd <- data.frame(win1 = bt$win, win2 = bt$loss)
  bd$player1 <- data.frame(player = factor(rep("Ashford", nrow(bt)), levels = lv), at.home = bt$home)
  bd$player2 <- data.frame(player = factor(as.character(bt$band), levels = lv), at.home = 0)
  bt0 <- BTm(cbind(win1, win2), player1, player2, ~ player,            id = "player", data = bd)
  bt1 <- BTm(cbind(win1, win2), player1, player2, ~ player + at.home,  id = "player", data = bd)
  print(summary(bt1)); print(anova(bt0, bt1, test = "Chisq"))
  cat("BradleyTerry2 coefficients are lambda_k - lambda_Ashford, matching 'lam' above:\n"); print(round(coef(bt1), 3))
} else cat("BradleyTerry2 not installed: results above come from glm, which fits the same model.\n")
