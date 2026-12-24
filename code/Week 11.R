# MTH6134 Week 11 practical (generalised linear mixed models with glmer),
# redone on the Midland Premier League data (league_players.csv).
#
# Practical parts redone here:
#   Part 1  camera traps, Poisson GLMM with (1|Camera)       -> previous-injury COUNT per player, (1|team)
#   Part 2  deer infection, binomial GLMM with (1|Region/Farm) -> injured (0/1), (1|team/position)
#
# Run from the folder containing league_players.csv:  Rscript MTH6134-Week11-football.R
# Needs the package lme4.

library(lme4)

d <- read.csv("league_players.csv")
d$team     <- factor(d$team)
d$position <- factor(d$position, levels = c("DEF", "FWD", "GK", "MID"))
cat("Players:", nrow(d), " teams:", nlevels(d$team), " players per team: min", min(table(d$team)),
    "max", max(table(d$team)), "\n")


# =====================================================================================
# PART 1. Poisson GLMM: number of previous injuries, random intercept for team
# =====================================================================================
cat("mean =", mean(d$prev_injuries), " variance =", var(d$prev_injuries), "(Poisson would need these equal)\n")

# 1. Random-intercept Poisson model:  log(mu_ij) = beta0 + b_i,  b_i ~ N(0, sigma_b^2),  i = team
g0 <- glmer(prev_injuries ~ (1 | team), family = poisson, data = d)
print(summary(g0))
# 2. Interpretation: exp(beta0) is the typical (median-team) expected number of previous injuries.
cat("exp(intercept) =", exp(fixef(g0)), "\n")
vc <- as.data.frame(VarCorr(g0)); print(vc)
sigma_b <- vc$sdcor[1]
cat("Between-team SD of the log-mean:", sigma_b, "\n")
cat("A team one SD above average has an expected count multiplied by exp(sigma_b) =", exp(sigma_b), "\n")
cat("isSingular:", isSingular(g0), "(TRUE means the estimated variance is on the boundary, i.e. zero)\n")
# 3. glmer gives no standard errors for the variance components. Use profile or bootstrap
#    intervals if you need uncertainty for sigma_b.
ci_sd <- tryCatch(confint(g0, parm = ".sig01", method = "profile", quiet = TRUE),
                  error = function(e) NULL)
print(ci_sd)   # a profile interval for a variance at zero is lower-bounded at 0 and often fails: NULL/NA here is expected

# 4. Add the fixed effect of position (the camera-trap habitat)
g1 <- glmer(prev_injuries ~ position + (1 | team), family = poisson, data = d)
print(summary(g1))
print(exp(cbind(RateRatio = fixef(g1), confint(g1, parm = "beta_", method = "Wald"))))

# 5. Compare with the ordinary Poisson GLM (no random effect) by AIC
glm0 <- glm(prev_injuries ~ position, family = poisson, data = d)
print(AIC(glm0, g0, g1))
cat("Likelihood-ratio test for the team effect (boundary: p-value is conservative):\n")
lr <- as.numeric(2 * (logLik(g1) - logLik(glm0))); cat("LR =", lr, " p (chi2_1, halve for boundary) =", pchisq(lr, 1, lower.tail = FALSE) / 2, "\n")

# 6. Model equation (as in the practical write-up)
cat("\nlog(mu_ij) = ", round(fixef(g1)[1], 3), " + position effect + b_i,  b_i ~ N(0, ", round(sigma_b^2, 4), ")\n", sep = "")
cat("GLM vs GLMM: the GLM treats every player as independent; the GLMM allows players from the same team\n",
    "to share a team effect. If the team variance is (near) zero the two give the same fixed effects.\n")
cat("Compare fixed effects:\n"); print(round(cbind(GLM = coef(glm0), GLMM = fixef(g1)), 4))
cat("Compare standard errors:\n"); print(round(cbind(GLM = summary(glm0)$coefficients[, 2], GLMM = summary(g1)$coefficients[, 2]), 4))

# 7. Best linear unbiased predictions (BLUPs) of the team effects
re <- ranef(g1, condVar = TRUE)$team
blup <- data.frame(team = rownames(re), effect = re[, 1], se = sqrt(as.vector(attr(ranef(g1, condVar = TRUE)$team, "postVar"))))
print(head(blup[order(-blup$effect), ], 5)); print(summary(blup$effect))
dotchart(blup$effect[order(blup$effect)], labels = blup$team[order(blup$effect)], cex = 0.7,
         main = "Team effects (BLUPs), previous injuries")
abline(v = 0, lty = 2)
# Shrinkage: a team with few players or little signal is pulled towards 0; compare with raw team means
raw <- tapply(d$prev_injuries, d$team, mean)
cat("Correlation of BLUP with raw team mean:", round(cor(blup$effect, raw[blup$team]), 3), "\n")

# 8. Conditional vs marginal predictions for a goalkeeper
#    Conditional: for a particular team, uses its BLUP. Marginal: random effect set to 0 (a typical team);
#    the true population-average mean is larger than exp(eta) because of the log link: E exp(b) = exp(sigma^2/2).
nd <- data.frame(position = factor(levels(d$position), levels(d$position)))
eta <- predict(g1, nd, re.form = NA)
cat("Fixed-effects-only (typical team) predicted counts:\n"); print(round(setNames(exp(eta), levels(d$position)), 3))
cat("Population-average predicted counts (log-normal correction exp(eta + sigma^2/2)):\n")
print(round(setNames(exp(eta + sigma_b^2 / 2), levels(d$position)), 3))
tm <- levels(d$team)[c(which.max(re[, 1]), which.min(re[, 1]))]
nd2 <- expand.grid(position = levels(d$position), team = tm)
nd2$conditional <- round(predict(g1, nd2, type = "response"), 3)   # includes each team's BLUP
print(nd2)
cat("Observed mean count by position:\n"); print(round(tapply(d$prev_injuries, d$position, mean), 3))


# =====================================================================================
# PART 2. Binomial GLMM with nested random effects (Region/Farm  ->  team/position)
#   Deer: Ecervi ~ Gender + Length + (1 | Region/Farm).  Here: injured ~ position-free fixed effects
#   with random effects for team and for position-within-team ("a squad unit").
# =====================================================================================
d$age_c <- d$age - mean(d$age)                      # centring helps convergence
d$inj   <- d$injured
# 1. Nested model, with two fixed effects as in the deer model (a factor and a continuous covariate).
#    Binary factor: any previous injury; continuous: age (centred). No 'position' fixed effect because
#    position is the grouping level.
d$prev_any <- factor(ifelse(d$prev_injuries >= 1, "Yes", "No"), levels = c("No", "Yes"))
n1 <- glmer(inj ~ prev_any + age_c + (1 | team / position), family = binomial, data = d)
print(summary(n1))
cat("isSingular:", isSingular(n1), "\n")
print(VarCorr(n1))

# 2. Interpretation and model equation:
#    logit P(injured_ijk) = b0 + b1*prev_any + b2*age_c + u_i + v_ij,  u_i ~ N(0, s_team^2), v_ij ~ N(0, s_pos^2)
#    i = team, j = position within team, k = player
fe <- fixef(n1)
se <- sqrt(diag(vcov(n1)))
print(round(cbind(Estimate = fe, SE = se, OddsRatio = exp(fe), lower = exp(fe - 1.96 * se), upper = exp(fe + 1.96 * se)), 3))
cat("Odds of injury are multiplied by", round(exp(fe["prev_anyYes"]), 2), "for a player with a previous injury,\n",
    "and by", round(exp(fe["age_c"]), 3), "per extra year of age, holding team and position-within-team fixed.\n")

# 3. Compare with a plain logistic regression, and with other random-effect structures, by AIC
l0 <- glm(inj ~ prev_any + age_c, family = binomial, data = d)
n_team <- glmer(inj ~ prev_any + age_c + (1 | team),          family = binomial, data = d)
n_pos  <- glmer(inj ~ prev_any + age_c + (1 | team:position), family = binomial, data = d)
print(AIC(l0, n_team, n_pos, n1))
print(anova(n_team, n1))                           # does position-within-team add anything?

# 4. Prediction with the random effects set to 0 (a typical team and unit) and for a specific team
newp <- expand.grid(prev_any = factor(c("No", "Yes"), levels(d$prev_any)), age_c = c(20, 26, 32) - mean(d$age))
newp$prob_typical <- round(predict(n1, newp, re.form = NA, type = "response"), 3)
newp$age <- round(newp$age_c + mean(d$age))
print(newp[, c("age", "prev_any", "prob_typical")])
cat("Compare with the plain logistic fit:\n")
print(round(predict(l0, newp, type = "response"), 3))

# 5. Random-effect predictions (BLUPs) for team and position-within-team
re2 <- ranef(n1)
print(head(re2$team[order(-re2$team[, 1]), , drop = FALSE], 3))
print(head(re2[["position:team"]][order(-re2[["position:team"]][, 1]), , drop = FALSE], 5))
# NOTE: in the deer data farms are nested in regions, which are a bigger unit. In this data the largest
# unit is the team, so (1|team/position) uses position-within-team as the lower level. It is a natural
# nesting but the lower level has only 4 possible units per team and a few players in each.
