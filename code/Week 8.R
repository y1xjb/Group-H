# MTH6134 Week 8 practical (contingency tables and log-linear models),
# redone on the Midland Premier League data (league_players.csv).
#
# The practical had four parts. This script redoes the two Poisson log-linear parts:
#   Part 1  two-way table (practical Q1, cakes x bacteria)      -> position x playing-time band
#   Part 2  multi-way table, many binary variables (Q3, drug use) -> five binary player variables
# The multinomial and Simpson's paradox parts are in the Week 9 script.
#
# Run from the folder that contains league_players.csv:  Rscript MTH6134-Week8-football.R
# Base R only.

d <- read.csv("league_players.csv")
d$position <- factor(d$position, levels = c("DEF", "FWD", "GK", "MID"))   # DEF is the baseline

# Playing-time band: terciles of minutes played, so each band has about a third of the players
d$minutes_band <- cut(d$minutes_played,
                      breaks = quantile(d$minutes_played, c(0, 1/3, 2/3, 1)),
                      labels = c("Low", "Medium", "High"), include.lowest = TRUE)
cat("Minutes cut-points:", quantile(d$minutes_played, c(1/3, 2/3)), "\n")


# =====================================================================================
# PART 1. Two-way table: position x playing-time band
# =====================================================================================
tab <- table(Position = d$position, Minutes = d$minutes_band)
print(tab)

# Chi-squared test of association (lectures, Weeks 6 and 8)
ct <- chisq.test(tab)
print(ct)
print(round(ct$expected, 1))                 # expected counts under independence
print(round(ct$stdres, 2))                   # adjusted standardised residuals: where is the association?

cells <- as.data.frame(tab, responseName = "Count")
cells$Position <- factor(cells$Position, levels = levels(d$position))
cells$Minutes  <- factor(cells$Minutes,  levels = c("Low", "Medium", "High"))

# 1. Sequence of Poisson log-linear models and the analysis of deviance table
m0 <- glm(Count ~ 1,                    family = poisson, data = cells)
m1 <- glm(Count ~ Position,             family = poisson, data = cells)
m2 <- glm(Count ~ Position + Minutes,   family = poisson, data = cells)
m3 <- glm(Count ~ Position * Minutes,   family = poisson, data = cells)   # saturated
print(anova(m0, m1, m2, m3, test = "Chisq"))
# The m2 row tests the interaction: a large drop in deviance on 6 df means position and
# playing time are not independent.
cat("Independence model (m2): deviance", deviance(m2), "on", df.residual(m2), "df, p =",
    pchisq(deviance(m2), df.residual(m2), lower.tail = FALSE), "\n")
print(summary(m3))

# 2. Fitted log-means for every cell, and adjusted log-means (minus the intercept)
logmu <- matrix(NA, nrow = 4, ncol = 3,
                dimnames = list(levels(cells$Position), levels(cells$Minutes)))
for (i in rownames(logmu)) for (j in colnames(logmu))
  logmu[i, j] <- predict(m3, newdata = data.frame(Position = factor(i, levels(cells$Position)),
                                                  Minutes  = factor(j, levels(cells$Minutes))),
                         type = "link")
adj_logmu <- logmu - coef(m3)["(Intercept)"]
print(round(adj_logmu, 4))

# 3. Each interaction coefficient is a difference of differences of log-means:
#    u12(r,s) = (log mu_rs - log mu_r1) - (log mu_1s - log mu_11)
dd <- outer(1:4, 1:3, Vectorize(function(r, s)
  (logmu[r, s] - logmu[r, 1]) - (logmu[1, s] - logmu[1, 1])))
dimnames(dd) <- dimnames(logmu)
print(round(dd, 4))
for (r in 2:4) for (s in 2:3) {
  nm <- paste0("Position", rownames(logmu)[r], ":Minutes", colnames(logmu)[s])
  cat(sprintf("%-28s difference of differences = %7.4f, coefficient = %7.4f\n",
              nm, dd[r, s], coef(m3)[nm]))
}
stopifnot(isTRUE(all.equal(unname(dd[2, 2]), unname(coef(m3)["PositionFWD:MinutesMedium"]))))

# 4. Odds of High vs Medium playing time for each position, and relative to DEF
log_odds_HM <- logmu[, "High"] - logmu[, "Medium"]
odds_HM <- exp(log_odds_HM)
print(round(cbind(log_odds = log_odds_HM, odds = odds_HM,
                  ratio_vs_DEF = odds_HM / odds_HM["DEF"]), 3))

# 5. Drop the non-significant interaction terms and refit.
#    R cannot drop single levels of an interaction, so we take the interaction dummy variables
#    from the design matrix of m3 and keep only those with p < 0.05.
X <- as.data.frame(model.matrix(m3))
names(X) <- make.names(names(X))
p3 <- summary(m3)$coefficients[, 4]; names(p3) <- make.names(names(p3))
keep <- names(p3)[grepl("^Position.*\\.Minutes", names(p3)) & p3 < 0.05]   # interaction columns only
cat("Interaction terms kept (p < 0.05 in the saturated model):\n"); print(keep)
cells2 <- cbind(cells, X[, keep, drop = FALSE])
m4 <- glm(reformulate(c("Position", "Minutes", keep), response = "Count"),
          family = poisson, data = cells2)
print(anova(m4, m3, test = "Chisq"))                       # is the reduced model adequate?
print(summary(m4))
fits <- cells
fits$Observed <- cells$Count
fits$Fit_m4   <- round(fitted(m4), 1)
fits$LogObs   <- round(log(cells$Count), 3)
fits$LogFit   <- round(predict(m4, type = "link"), 3)
print(fits[, c("Position", "Minutes", "Observed", "Fit_m4", "LogObs", "LogFit")])


# =====================================================================================
# PART 2. Multi-way table: five binary variables (practical Q3, student drug use)
#   I = injured, L = high training load (4-5), P = any previous injury,
#   A = older player (26 or over), G = goalkeeper
# =====================================================================================
b <- data.frame(
  I = factor(ifelse(d$injured == 1, "Yes", "No"),               levels = c("No", "Yes")),
  L = factor(ifelse(d$training_load >= 4, "Yes", "No"),         levels = c("No", "Yes")),
  P = factor(ifelse(d$prev_injuries >= 1, "Yes", "No"),         levels = c("No", "Yes")),
  A = factor(ifelse(d$age >= 26, "Yes", "No"),                  levels = c("No", "Yes")),
  G = factor(ifelse(d$position == "GK", "Yes", "No"),           levels = c("No", "Yes")))
bt <- as.data.frame(table(b), responseName = "freq")
cat("\nCells:", nrow(bt), " players:", sum(bt$freq), " empty cells:", sum(bt$freq == 0),
    " cells with count < 5:", sum(bt$freq < 5), "\n")

# 1. All two-way interactions and no higher-order terms; use the deviance to assess fit
f2 <- glm(freq ~ (I + L + P + A + G)^2, family = poisson, data = bt)
cat("Deviance", deviance(f2), "on", df.residual(f2), "df, p =",
    pchisq(deviance(f2), df.residual(f2), lower.tail = FALSE), "\n")
cat("Fitted counts below 5:", sum(fitted(f2) < 5), "of", nrow(bt),
    "- with this many small counts the chi-squared approximation is doubtful.\n")
print(summary(f2)$coefficients)

# 2. Backward elimination with drop1: at each step remove the interaction with the
#    largest p-value, as long as dropping it does not significantly worsen the fit (p > 0.05)
cur <- f2
repeat {
  d1 <- drop1(cur, test = "Chisq")
  d1 <- d1[rownames(d1) != "<none>", ]
  cat("\n-- Current model:", deparse(formula(cur)), "\n")
  print(round(d1[, c("Df", "Deviance", "AIC", "LRT", "Pr(>Chi)")], 4))
  worst <- rownames(d1)[which.max(d1[["Pr(>Chi)"]])]
  if (d1[worst, "Pr(>Chi)"] <= 0.05) break
  cat("Dropping", worst, "(p =", round(d1[worst, "Pr(>Chi)"], 3), ")\n")
  cur <- update(cur, as.formula(paste(". ~ . -", worst)))
}
final <- cur
cat("\nFinal model:", deparse(formula(final)), "\n")
cat("Deviance", deviance(final), "on", df.residual(final), "df, p =",
    pchisq(deviance(final), df.residual(final), lower.tail = FALSE), "\n")
print(anova(final, f2, test = "Chisq"))                    # final model vs all-two-way model

# Odds ratios of the interaction terms (each is a conditional odds ratio between two variables)
co <- summary(final)$coefficients
ia <- grep(":", rownames(co))
print(round(exp(cbind(OR = co[ia, 1],
                      lower = co[ia, 1] - 1.96 * co[ia, 2],
                      upper = co[ia, 1] + 1.96 * co[ia, 2])), 2))

# 3. Independence graph of the final model. Two variables are joined by an edge if the model
#    contains their interaction; a missing edge means conditional independence given the rest.
vars <- c("I", "L", "P", "A", "G")
terms2 <- attr(terms(final), "term.labels"); terms2 <- terms2[grepl(":", terms2)]
edges <- do.call(rbind, strsplit(terms2, ":"))
cat("\nEdges in the independence graph:", paste(apply(edges, 1, paste, collapse = "-"), collapse = ", "), "\n")
for (i in 1:4) for (j in (i + 1):5) {
  a <- vars[i]; bb <- vars[j]
  if (!any((edges[, 1] == a & edges[, 2] == bb) | (edges[, 1] == bb & edges[, 2] == a)))
    cat(a, "and", bb, "are conditionally independent given the other three variables\n")
}
ang <- seq(pi / 2, by = 2 * pi / 5, length.out = 5)
xy <- cbind(cos(ang), sin(ang)); rownames(xy) <- vars
plot(NULL, xlim = c(-1.4, 1.4), ylim = c(-1.4, 1.4), asp = 1, axes = FALSE, xlab = "", ylab = "",
     main = "Independence graph of the final log-linear model")
for (k in seq_len(nrow(edges))) segments(xy[edges[k, 1], 1], xy[edges[k, 1], 2],
                                         xy[edges[k, 2], 1], xy[edges[k, 2], 2], lwd = 2)
symbols(xy[, 1], xy[, 2], circles = rep(0.17, 5), inches = FALSE, add = TRUE, bg = "white")
text(xy[, 1], xy[, 2], vars, font = 2)
legend("bottomleft", c("I injured", "L high load", "P previous injury", "A age 26+", "G goalkeeper"),
       bty = "n", cex = 0.8)

# 4. Compare with the three-variable model on the table collapsed over A and G
#    (the lecture analysis used the table collapsed over sex and race)
b3 <- as.data.frame(table(b[, c("I", "L", "P")]), responseName = "freq")
f3 <- glm(freq ~ (I + L + P)^2, family = poisson, data = b3)
cat("\nThree-way model on the collapsed table: deviance", deviance(f3), "on", df.residual(f3), "df\n")
nm3 <- c("IYes:LYes", "IYes:PYes", "LYes:PYes")
cmp <- data.frame(collapsed = coef(f3)[nm3],
                  five_way  = ifelse(nm3 %in% names(coef(final)), coef(final)[nm3], 0))
print(round(cmp, 3))
# Collapsing over A and G changes an association only if they are linked to both variables involved
# (collapsibility, Week 8 notes); compare the two columns above to see whether it matters here.
