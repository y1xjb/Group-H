ashdata = read.csv("data/ashford_matches.csv")
summary(ashdata)
ashglm1 = glm(goals_scored~goals_conceded + home_away + opponent_rank,
                 family = poisson(link="log"),data = ashdata )
summary(ashdata1)
ashglm2=glm(goals_scored~home_away+opponent_rank, family=poisson(link="log"),
             data=ashdata)
summary(ashdata2)
1-pchisq(ashglm2$deviance-ashglm1$deviance,1)
#p-value for change in residual deviance is 0.7072889 so goals_conceded is
#not an explanatory variable
1-pchisq(ashglm2$deviance,43)
#ashglm2 model passes goodness of fit test.
plot(fitted(ashglm2), rstandard(ashglm2, type="deviance"),
     xlab = "Fitted", ylab = "Standardised deviance residuals")
#no absolute value of any standardised deviance residual is greater than 3
#so no indications of a misfit.
plot(fitted(ashglm2), resid(ashglm2, type  = "pearson"),
     xlab = "Fitted", ylab = "Pearson residuals")
#one potential outlier, otherwise no indications of a misfit
plot(fitted(ashglm2), rstudent(ashglm2),
     xlab = "Fitted", ylab = "Studentised residuals")
#one potential outlier, otherwise no indications of a misfit
qqnorm(rstandard(ashglm2,type="deviance"), main="QQ-plot of standardised
       deviance residuals")
qqline(rstandard(ashglm2,type="deviance"))
#a lot of points drift from line, normality assumption violated. 
plot(hatvalues(ashglm2),rstandard(ashglm2,type="deviance"),xlab="leverage",
     ylab="Standardised deviance residuals",main="residuals v leverage")
#average leverage = 3/46=0.06. 2 points have more than twice average leverage
#so may require investigation.