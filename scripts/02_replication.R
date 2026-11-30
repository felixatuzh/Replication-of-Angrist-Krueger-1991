# Angrist & Krueger (1991) - Replication
# 02 - Replication of Table V
# Reference: Kevin Hu, AK1991 Replication Guide

library(dplyr)
library(ivreg)
library(modelsummary)

# Load cleaned dataset
data_clean <- readRDS("data/processed/AK1991_clean.rds")

# Select estimation sample
data_v <- data_clean %>%
  filter(census == 1980, cohort == 1930)

# Verify sample size
stopifnot(nrow(data_v) == 329509)

# Column (1): OLS estimation
model_ols <- lm(
  lwklywge ~ educ + factor(yob),
  data = data_v
)

# Display education coefficient
summary(model_ols)$coefficients["educ", ]

# Column (2): 2SLS estimation
model_2sls <- ivreg(
  lwklywge ~ educ + factor(yob) |
    factor(yob) * factor(qob),
  data = data_v
)

# Display education coefficient
summary(model_2sls)$coefficients["educ", ]

# Columns (3) and (4): Additional age controls

# Column (3): OLS with age and age squared
model_ols_age <- lm(
  lwklywge ~ educ + factor(yob) + ageq + ageqsq,
  data = data_v
)

# Create 30 quarter-of-birth and year-of-birth interactions
iv_names <- character()

for (q in 1:3) {
  for (y in 1930:1939) {
    name <- paste0("q", q, "_y", y)

    data_v[[name]] <- as.integer(
      data_v$qob == q & data_v$yob == y
    )

    iv_names <- c(iv_names, name)
  }
}

# Define the instrumental variable specification
formula_4 <- as.formula(paste(
  "lwklywge ~ educ + factor(yob) + ageq + ageqsq |",
  "factor(yob) + ageq + ageqsq +",
  paste(iv_names, collapse = " + ")
))

# Collinearity warnings in columns (4) and (8) are expected
# because the age controls are linear combinations of the
# year-of-birth and quarter-of-birth indicators.

# Column (4): 2SLS with age and age squared
model_2sls_age <- ivreg(
  formula_4,
  data = data_v
)

# Display education coefficients
summary(model_ols_age)$coefficients["educ", ]
summary(model_2sls_age)$coefficients["educ", ]

# Columns (5) and (6): Demographic and regional controls

# Column (5): OLS with additional controls
model_ols_controls <- lm(
  lwklywge ~ educ + factor(yob) +
    race + smsa + married +
    enocent + esocent + midatl + mt +
    neweng + soatl + wnocent + wsocent,
  data = data_v
)

# Column (6): 2SLS with additional controls
model_2sls_controls <- ivreg(
  lwklywge ~ educ + factor(yob) +
    race + smsa + married +
    enocent + esocent + midatl + mt +
    neweng + soatl + wnocent + wsocent |
    factor(yob) * factor(qob) +
    race + smsa + married +
    enocent + esocent + midatl + mt +
    neweng + soatl + wnocent + wsocent,
  data = data_v
)

# Display selected coefficients and standard errors
selected_vars <- c("educ", "race", "smsa", "married")

summary(model_ols_controls)$coefficients[selected_vars, ]
summary(model_2sls_controls)$coefficients[selected_vars, ]

# Columns (7) and (8): Full model specification

# Column (7): OLS with all controls
model_ols_full <- lm(
  lwklywge ~ educ + factor(yob) +
    race + smsa + married +
    enocent + esocent + midatl + mt +
    neweng + soatl + wnocent + wsocent +
    ageq + ageqsq,
  data = data_v
)

# Column (8): 2SLS with all controls
model_2sls_full <- ivreg(
  lwklywge ~ educ + factor(yob) +
    race + smsa + married +
    enocent + esocent + midatl + mt +
    neweng + soatl + wnocent + wsocent +
    ageq + ageqsq |
    factor(yob) * factor(qob) +
    race + smsa + married +
    enocent + esocent + midatl + mt +
    neweng + soatl + wnocent + wsocent +
    ageq + ageqsq,
  data = data_v
)

# Display coefficients and standard errors
selected_vars_full <- c(
  "educ", "race", "smsa", "married",
  "ageq", "ageqsq"
)

summary(model_ols_full)$coefficients[selected_vars_full, ]
summary(model_2sls_full)$coefficients[selected_vars_full, ]

# Overidentification tests for the four 2SLS models

summary(model_2sls, diagnostics = TRUE)$diagnostics

summary(model_2sls_age, diagnostics = TRUE)$diagnostics

summary(model_2sls_controls, diagnostics = TRUE)$diagnostics

summary(model_2sls_full, diagnostics = TRUE)$diagnostics

# Calculate overidentification degrees of freedom
# using the effective matrix ranks

overid_df <- function(model) {
  X <- model.matrix(model, component = "regressors")
  Z <- model.matrix(model, component = "instruments")

  qr(Z)$rank - qr(X)$rank
}

overid_df(model_2sls)
overid_df(model_2sls_age)
overid_df(model_2sls_controls)
overid_df(model_2sls_full)

# Manual verification of the 2SLS standard error in column (8)
# The original paper reports 0.0299, whereas ivreg returns 0.0290.

X <- model.matrix(model_2sls_full, component = "regressors")
Z <- model.matrix(model_2sls_full, component = "instruments")
y <- model.response(model.frame(model_2sls_full))

# Project regressors onto the instrument space
X_hat <- qr.fitted(qr(Z), X)

# Calculate 2SLS coefficients
beta_manual <- qr.solve(X_hat, y)

# Calculate structural residuals
residuals_manual <- y - X %*% beta_manual

# Estimate residual variance
n <- nrow(X)
k <- qr(X)$rank
sigma2 <- sum(residuals_manual^2) / (n - k)

# Calculate conventional 2SLS standard errors
vcov_manual <- sigma2 * solve(crossprod(X_hat))
se_manual <- sqrt(diag(vcov_manual))

# Compare manual results with ivreg
print(c(
  coefficient_ivreg = coef(model_2sls_full)["educ"],
  coefficient_manual = beta_manual["educ"],
  se_ivreg = sqrt(diag(vcov(model_2sls_full)))["educ"],
  se_manual = se_manual["educ"]
))

# Both methods yield a standard error of approximately 0.0290.
# The exact reason for the discrepancy with the original
# paper remains unknown.

# Export the complete replication of Table V

# Collect all eight model specifications
models <- list(
  "(1) OLS" = model_ols,
  "(2) TSLS" = model_2sls,
  "(3) OLS" = model_ols_age,
  "(4) TSLS" = model_2sls_age,
  "(5) OLS" = model_ols_controls,
  "(6) TSLS" = model_2sls_controls,
  "(7) OLS" = model_ols_full,
  "(8) TSLS" = model_2sls_full
)

# Select and label reported coefficients
coef_labels <- c(
  "educ" = "Years of education",
  "race" = "Race (1 = black)",
  "smsa" = "SMSA (1 = center city)",
  "married" = "Married (1 = married)",
  "ageq" = "Age",
  "ageqsq" = "Age-squared"
)

# Add specification details and overidentification tests
additional_rows <- data.frame(
  term = c(
    "Year-of-birth dummies",
    "Region-of-residence dummies",
    "Chi-squared [df]"
  ),
  "(1) OLS" = c("Yes", "No", ""),
  "(2) TSLS" = c("Yes", "No", ""),
  "(3) OLS" = c("Yes", "No", ""),
  "(4) TSLS" = c("Yes", "No", ""),
  "(5) OLS" = c("Yes", "Yes", ""),
  "(6) TSLS" = c("Yes", "Yes", ""),
  "(7) OLS" = c("Yes", "Yes", ""),
  "(8) TSLS" = c("Yes", "Yes", ""),
  check.names = FALSE
)

# Extract Sargan statistics and rank-based degrees of freedom
for (i in c(2, 4, 6, 8)) {
  model <- models[[i]]

  statistic <- summary(
    model, diagnostics = TRUE
  )$diagnostics["Sargan", "statistic"]

  additional_rows[3, i + 1] <- sprintf(
    "%.1f [%d]", statistic, overid_df(model)
  )
}

# Create the output directory
dir.create(
  "output/tables",
  recursive = TRUE,
  showWarnings = FALSE
)

# Export regression table
modelsummary(
  models,
  coef_map = coef_labels,
  estimate = "{estimate}",
  statistic = "({std.error})",
  fmt = 4,
  stars = FALSE,
  gof_map = "nobs",
  add_rows = additional_rows,
  title = "Replication of Table V - Angrist and Krueger (1991)",
  output = "output/tables/Table_V_replication.tex"
)

