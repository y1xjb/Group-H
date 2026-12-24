# MTH6134 Week 9 practical (multinomial logit, binary equivalence, Simpson's paradox),
# redone on the Midland Premier League data (league_players.csv).
#
# Practical parts redone here:
#   Part 1  housing satisfaction multinomial model (Q2)  -> training-load band as the response
#   Part 2  Whickham smoking/survival Simpson's paradox (Q4) -> high load x injury, split by age
# (The Poisson log-linear parts of the same practical sheet are in the Week 8 script.)
#
# Run from the folder containing league_players.csv:  Rscript MTH6134-Week9-football.R
# Needs the packages nnet and MASS (both ship with R).

library(nnet)
library(MASS)

d <- read.csv("league_players.csv")
d$position <- factor(d$position, levels = c("DEF", "FWD", "GK", "MID"))
d$load_band <- factor(ifelse(d$training_load <= 2, "Low", ifelse(d$training_load == 3, "Medium", "High")),
                      levels = c("Low", "Medium", "High"))
d$age_band  <- cut(d$age, c(0, 24, 28, 100), labels = c("<=24", "25-28", "29+"))
d$prev_band <- cut(d$prev_injuries, c(-1, 0, 1, 10), labels = c("0", "1", "2+"))
print(table(d$load_band)); print(table(d$age_band)); print(table(d$prev_band))


# =====================================================================================
# PART 1. Multinomial logit: response = training-load band (Low / Medium / High)
#         explanatory = position, age band, previous-injury band
# =====================================================================================
# Aggregate the 620 players into the cells of the covariate table and keep the counts as weights
# (this is how the housing data were laid out: one row per covariate-pattern x response level)
agg <- as.data.frame(table(Load = d$load_band, Pos = d$position, Age = d$age_band, Prev = d$prev_band),
                     responseName = "Freq")
agg <- agg[agg$Freq > 0, ]
cat("Cells with data:", nrow(agg), " total players:", sum(agg$Freq), "\n")

# 1. Saturated model: all interactions between the covariates (the response main effect gets them all)
#    A fully saturated model has far too many parameters for 620 players in 36 covariate cells,
#    so we start from the model with all two-way interactions between response and covariates
#    plus the covariate-by-covariate interactions, as a sensible upper model.
full <- multinom(Load ~ Pos * Age + Pos * Prev + Age * Prev, weights = Freq, data = agg, trace = FALSE)
cat("Full model: residual deviance", deviance(full), " AIC", AIC(full), "\n")

# 2. Backward selection by AIC
step_m <- stepAIC(full, direction = "backward", trace = TRUE)
print(step_m$anova)
cat("Selected model:", deparse(formula(step_m)), "\n")

# 3. Coefficients: each row is a log-odds relative to the baseline response level (Low)
print(summary(step_m))
cf <- summary(step_m)$coefficients; se <- summary(step_m)$standard.errors
z  <- cf / se; pv <- 2 * pnorm(-abs(z))
print(round(pv, 4))                                     # Wald p-values
print(round(exp(cf), 3))                                 # odds ratios vs Low

# 4. Likelihood-ratio test for each term (does the response depend on that covariate?)
for (v in c("Pos", "Age", "Prev")) {
  rhs <- c("Pos", "Age", "Prev")
  small <- multinom(as.formula(paste("Load ~", paste(setdiff(rhs, v), collapse = " + "))),
                    weights = Freq, data = agg, trace = FALSE)
  big   <- multinom(Load ~ Pos + Age + Prev, weights = Freq, data = agg, trace = FALSE)
  lr <- deviance(small) - deviance(big); df <- length(coef(big)) - length(coef(small))
  cat(sprintf("Drop %-5s: LR = %6.2f on %d df, p = %.4f\n", v, lr, df, pchisq(lr, df, lower.tail = FALSE)))
}

# 5. Fitted probabilities for the covariate patterns and a few illustrative players
grid <- expand.grid(Pos = levels(d$position), Age = levels(d$age_band), Prev = levels(d$prev_band))
pr <- predict(step_m, newdata = grid, type = "probs")
out <- cbind(grid, round(pr, 3))
print(head(out, 12))
ex <- data.frame(Pos  = factor(c("GK", "FWD", "DEF"), levels(d$position)),
                 Age  = factor(c("29+", "<=24", "25-28"), levels(d$age_band)),
                 Prev = factor(c("2+", "0", "1"), levels(d$prev_band)))
print(cbind(ex, round(predict(step_m, ex, type = "probs"), 3)))
# Check: probabilities for each pattern sum to one
stopifnot(all(abs(rowSums(pr) - 1) < 1e-8))

# 6. Equivalence with binary logistic regression: P(High) vs P(Low) using only those two outcomes.
#    A multinomial model's j-th set of coefficients equals a logistic regression on the subset
#    of observations with response in {baseline, level j} (here fitted without the interaction terms).
mn <- multinom(Load ~ Pos + Age + Prev, weights = Freq, data = agg, trace = FALSE)
sub <- agg[agg$Load %in% c("Low", "High"), ]
sub$High <- as.numeric(sub$Load == "High")
lg <- glm(High ~ Pos + Age + Prev, family = binomial, weights = Freq, data = sub)
cmp <- data.frame(multinom_High_vs_Low = coef(mn)["High", ], binary_logit = coef(lg))
print(round(cmp, 3))
# The two sets of estimates are close but not identical: the multinomial fit uses all three response
# levels jointly while the binary fit discards the Medium rows. They agree exactly only when the
# model is saturated in the covariates.
cat("Largest absolute difference:", max(abs(cmp[, 1] - cmp[, 2])), "\n")

# Same comparison for Medium vs Low
sub2 <- agg[agg$Load %in% c("Low", "Medium"), ]; sub2$Med <- as.numeric(sub2$Load == "Medium")
lg2 <- glm(Med ~ Pos + Age + Prev, family = binomial, weights = Freq, data = sub2)
print(round(data.frame(multinom_Med_vs_Low = coef(mn)["Medium", ], binary_logit = coef(lg2)), 3))


# =====================================================================================
# PART 2. Simpson's paradox: high training load and injury, split by age (Whickham: smoking x death by age)
# =====================================================================================
d$High <- factor(ifelse(d$training_load >= 4, "High", "Low"),  levels = c("Low", "High"))
d$Inj  <- factor(ifelse(d$injured == 1, "Injured", "Fit"),      levels = c("Fit", "Injured"))
d$Age3 <- cut(d$age, quantile(d$age, c(0, 1/3, 2/3, 1)), include.lowest = TRUE)
print(table(d$Age3))

# 1. Marginal table (ignoring age) and its Poisson log-linear model
mt <- as.data.frame(table(High = d$High, Inj = d$Inj), responseName = "n")
print(mt)
pm0 <- glm(n ~ High + Inj,   family = poisson, data = mt)
pm1 <- glm(n ~ High * Inj,   family = poisson, data = mt)
print(anova(pm0, pm1, test = "Chisq"))
or_marg <- exp(coef(pm1)["HighHigh:InjInjured"])
se_marg <- summary(pm1)$coefficients["HighHigh:InjInjured", 2]
cat(sprintf("Marginal OR (high load, injured) = %.2f  (95%% CI %.2f to %.2f)\n", or_marg,
            exp(log(or_marg) - 1.96 * se_marg), exp(log(or_marg) + 1.96 * se_marg)))
cat("Injury risk, low load :", round(mean(d$injured[d$High == "Low"]), 3), "\n")
cat("Injury risk, high load:", round(mean(d$injured[d$High == "High"]), 3), "\n")

# 2. Age-specific odds ratios from the three-way table
st <- as.data.frame(table(High = d$High, Inj = d$Inj, Age = d$Age3), responseName = "n")
print(st)
strat <- t(sapply(levels(d$Age3), function(a) {
  s <- st[st$Age == a, ]
  tab <- matrix(s$n, 2, 2, dimnames = list(High = levels(d$High), Inj = levels(d$Inj)))
  tab <- tab + 0   # no zero cells here, so no continuity correction is needed
  lor <- log(tab[2, 2] * tab[1, 1] / (tab[1, 2] * tab[2, 1]))
  se  <- sqrt(sum(1 / tab))
  c(OR = exp(lor), lower = exp(lor - 1.96 * se), upper = exp(lor + 1.96 * se),
    Risk_low = tab[1, 2] / sum(tab[1, ]), Risk_high = tab[2, 2] / sum(tab[2, ]))
}))
print(round(strat, 3))

# 3. The same odds ratios from the log-linear model with a three-way interaction
t0 <- glm(n ~ High * Inj + Age,                family = poisson, data = st)   # same OR in every age group
t1 <- glm(n ~ High * Inj + High * Age + Inj * Age, family = poisson, data = st) # homogeneous association
t2 <- glm(n ~ High * Inj * Age,                family = poisson, data = st)   # saturated
print(anova(t0, t1, t2, test = "Chisq"))
cat("Common (Mantel-Haenszel-style) log-linear OR, adjusted for age:",
    round(exp(coef(t1)["HighHigh:InjInjured"]), 2), "\n")
print(mantelhaen.test(xtabs(n ~ High + Inj + Age, st)))

# 4. Is there a paradox?  Compare the direction of the marginal OR with each age-specific OR,
#    and see how age is linked to both load and injury (the usual cause of reversal).
cat("\nAge vs high load:\n");  print(round(prop.table(table(d$Age3, d$High), 1), 3))
cat("\nAge vs injury:\n");     print(round(prop.table(table(d$Age3, d$Inj), 1), 3))
cat("\nMarginal OR:", round(or_marg, 2), " age-specific ORs:", paste(round(strat[, "OR"], 2), collapse = ", "), "\n")
same_dir <- (strat[, "OR"] > 1) == (or_marg > 1)
cat("Age groups whose OR points the same way as the marginal OR:", sum(same_dir), "of", length(same_dir), "\n")
if (all(!same_dir)) {
  cat("Every age-specific OR reverses the marginal OR: full Simpson's paradox.\n")
} else if (!all(same_dir)) {
  cat("The association reverses in at least one age group but not in all of them, so this is a partial\n",
      "reversal plus heterogeneity (age x load interaction), not a textbook Simpson's paradox. Check the\n",
      "confidence intervals: a reversed OR whose interval contains 1 is weak evidence of a real reversal.\n")
} else cat("No reversal: all ORs point the same way, so age is not creating a paradox.\n")
