# PS3: robustness and extensions, same sample as Table V
cat("Running PS3 robustness script: standalone ivreg diagnostics\n")
# Base R implementation of 2SLS, HC1 and LIML after partialling out controls.
if (!requireNamespace("ivreg", quietly=TRUE)) install.packages("ivreg")
library(ivreg)
data_path <- "data/processed/AK1991_clean.rds"
if (!file.exists(data_path)) data_path <- file.choose()
output_dir <- file.path(dirname(normalizePath(data_path)), "PS3_robustness_output")
d <- readRDS(data_path)
d <- subset(d, census == 1980 & cohort == 1930)
stopifnot(nrow(d) == 329509)
C <- model.matrix(~ factor(yob), d)
Z30 <- model.matrix(~ factor(yob)*factor(qob), d)
Z3 <- model.matrix(~ factor(qob), d)[,-1,drop=FALSE]
Z1 <- matrix(as.numeric(d$qob == 1), ncol=1)
fit <- function(label, C, Z) {
  cq <- qr(C); n <- nrow(C)
  x <- qr.resid(cq, d$educ); y <- qr.resid(cq, d$lwklywge)
  z <- qr.resid(cq, Z)
  # Remove columns absorbed by controls before determining rank.
  z <- z[,colSums(z^2)>1e-12,drop=FALSE]
  zq <- qr(z, tol=1e-7); L <- zq$rank
  xp <- qr.fitted(zq,x); yp <- qr.fitted(zq,y)
  b <- sum(xp*y)/sum(xp^2); u <- y-b*x
  df <- n-cq$rank-1
  Fstat <- (sum(xp^2)/L)/(sum((x-xp)^2)/(n-cq$rank-L))
  A <- cbind(y,x); M <- cbind(y-yp,x-xp)
  R <- chol(crossprod(M)); Ri <- solve(R)
  lambda <- min(eigen(t(Ri)%*%crossprod(A)%*%Ri, symmetric=TRUE,only.values=TRUE)$values)
  liml <- (sum(x*y)-lambda*sum((x-xp)*(y-yp)))/(sum(x^2)-lambda*sum((x-xp)^2))
  se <- sqrt(sum(u^2)/df/sum(xp^2))
  hc <- sqrt(n/df*sum((xp*u)^2))/sum(xp^2)
  data.frame(model=label,n=n,instruments=L,ols=sum(x*y)/sum(x^2),tsls=b,se=se,hc1=hc,first_stage_F=Fstat,liml=liml,ci_low=b-1.96*hc,ci_high=b+1.96*hc)
}
controls <- model.matrix(~ factor(yob)+race+smsa+married+enocent+esocent+midatl+mt+neweng+soatl+wnocent+wsocent,d)
results <- rbind(fit('Table V (2)',C,Z30),fit('Table V (4)',cbind(C,d$ageq,d$ageqsq),Z30),fit('Table V (6)',controls,Z30),fit('Table V (8)',cbind(controls,d$ageq,d$ageqsq),Z30),fit('Three quarter indicators',C,Z3),fit('First quarter indicator',C,Z1))

# Standalone IV models using the original replication specifications.
# Column (1): OLS estimation
model_ols <- lm(
  lwklywge ~ educ + factor(yob),
  data = d
)


# Column (2): 2SLS estimation
model_2sls <- ivreg(
  lwklywge ~ educ + factor(yob) |
    factor(yob) * factor(qob),
  data = d
)


# Columns (3) and (4): Additional age controls

# Column (3): OLS with age and age squared
model_ols_age <- lm(
  lwklywge ~ educ + factor(yob) + ageq + ageqsq,
  data = d
)

# Create 30 quarter-of-birth and year-of-birth interactions
iv_names <- character()

for (q in 1:3) {
  for (y in 1930:1939) {
    name <- paste0("q", q, "_y", y)

    d[[name]] <- as.integer(
      d$qob == q & d$yob == y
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
  data = d
)


# Columns (5) and (6): Demographic and regional controls

# Column (5): OLS with additional controls
model_ols_controls <- lm(
  lwklywge ~ educ + factor(yob) +
    race + smsa + married +
    enocent + esocent + midatl + mt +
    neweng + soatl + wnocent + wsocent,
  data = d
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
  data = d
)

selected_vars <- c("educ", "race", "smsa", "married")


# Columns (7) and (8): Full model specification

# Column (7): OLS with all controls
model_ols_full <- lm(
  lwklywge ~ educ + factor(yob) +
    race + smsa + married +
    enocent + esocent + midatl + mt +
    neweng + soatl + wnocent + wsocent +
    ageq + ageqsq,
  data = d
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
  data = d
)

selected_vars_full <- c(
  "educ", "race", "smsa", "married",
  "ageq", "ageqsq"
)


baseline_models <- list(model_2sls, model_2sls_age, model_2sls_controls, model_2sls_full)
first_stage <- function(m) unname(summary(m, diagnostics=TRUE)$diagnostics["Weak instruments", "statistic"])
alt3 <- ivreg(lwklywge ~ educ + factor(yob) | factor(yob) + factor(qob), data=d)
d$q1 <- as.integer(d$qob == 1)
alt1 <- ivreg(lwklywge ~ educ + factor(yob) | factor(yob) + q1, data=d)
results$first_stage_F <- vapply(c(baseline_models, list(alt3, alt1)), first_stage, numeric(1))

stopifnot(all(is.finite(results$first_stage_F)))
reported <- c(4.91, 1.56, 4.75, 1.68)
if (!all(round(results$first_stage_F[1:4], 2) == reported)) {
  warning("Current ivreg diagnostics differ from previously reported baseline values; outputs use the actual computed diagnostics.")
}
cat("\nFinal robustness results (standalone ivreg diagnostics):\n")
print(results,digits=7)
dir.create(output_dir, recursive=TRUE, showWarnings=FALSE)
write.csv(results,file.path(output_dir,"robustness_results.csv"),row.names=FALSE)
# Predetermined characteristic balance: conventional partial F test.
balance <- anova(lm(race ~ factor(yob),d),lm(race ~ factor(yob)+factor(qob),d))
print(balance)
write.csv(as.data.frame(balance),file.path(output_dir,"race_balance.csv"))

# Export formatted HTML tables from the estimated results.
header <- "<!doctype html><html lang=\"en\"><head><meta charset=\"utf-8\"><meta name=\"viewport\" content=\"width=device-width, initial-scale=1\"><title>Robustness checks and extensions</title><style>body{font-family:Arial,sans-serif;color:#111;margin:40px auto;max-width:960px;padding:0 20px;font-size:14px}section{margin:0 auto 42px;overflow-x:auto}table{border-collapse:collapse;margin:auto;width:100%;font-variant-numeric:tabular-nums}caption{padding:12px;font-weight:normal;font-size:16px}th,td{padding:7px 12px;text-align:center;font-weight:normal}th:first-child,td:first-child{text-align:left}thead{border-top:2px solid #222;border-bottom:1px solid #222}tbody{border-bottom:2px solid #222}.note{font-size:12px;line-height:1.5;margin-top:9px}h1{font-size:20px;text-align:center;font-weight:normal} .status{font-size:12px;text-align:center;color:#555}@media print{section{break-inside:avoid}body{margin:0}}</style></head><body><h1>Robustness checks and extensions — Angrist and Krueger (1991)</h1><p class=\"status\">PS3 · Generated from R regression results.</p>"
fmt <- function(x, digits=4) formatC(x, digits=digits, format="f")
row_html <- function(label, values) paste0("<tr><td>", label, "</td>", paste0("<td>", values, "</td>", collapse=""), "</tr>")
section_html <- function(title, columns, rows, note) paste0("<section><table><caption>",title,"</caption><thead><tr>",paste0("<th>",columns,"</th>",collapse=""),"</tr></thead><tbody>",paste(rows,collapse=""),"</tbody></table><p class='note'>",note,"</p></section>")
a <- results[1:4,]; b <- results[c(1,5,6),]
t1 <- section_html("Table 1. First-stage instrument diagnostics",c("",a$model),c(row_html("Excluded instruments",a$instruments),row_html("First-stage F-statistic",fmt(a$first_stage_F,2)),row_html("Observations",a$n)),"First-stage F-statistics from ivreg diagnostics; instrument counts are effective ranks.")
t2 <- section_html("Table 2. Alternative instruments and estimators",c("","30 instruments","3 instruments","1 instrument"),c(row_html("OLS",fmt(b$ols)),row_html("TSLS",fmt(b$tsls)),row_html("",paste0("(",fmt(b$hc1),")")),row_html("Conventional TSLS SE",fmt(b$se)),row_html("LIML",fmt(b$liml)),row_html("95% CI (TSLS)",paste0("[",fmt(b$ci_low),", ",fmt(b$ci_high),"]")),row_html("First-stage F-statistic",fmt(b$first_stage_F)),row_html("Year-of-birth fixed effects",rep("Yes",3)),row_html("Observations",b$n)),"Dependent variable: log weekly earnings. HC1 standard errors in parentheses. Confidence intervals are not weak-IV robust.")
t3 <- section_html("Table 3. Quarter-of-birth balance test",c("Outcome","F-statistic","Degrees of freedom","p-value"),row_html("Race",c(fmt(balance$F[2]),paste(balance$Df[2],balance$Res.Df[2],sep=", "),fmt(balance$`Pr(>F)`[2],6))),"Conventional joint partial F-test conditional on birth-year fixed effects.")
writeLines(enc2utf8(c(header,t1,t2,t3,"</body></html>")),file.path(output_dir,"Robustness_checks.html"),useBytes=TRUE)


# Export the same three tables as separate LaTeX files (no extra R packages).
tex_row <- function(label, values) {
  paste0(paste(c(label, values), collapse=" & "), " \\\\")
}
tex_table <- function(filename, caption, label, columns, rows, note) {
  lines <- c("\\begin{table}[htbp]", "\\centering", "\\small",
    paste0("\\caption{", caption, "}"), paste0("\\label{", label, "}"),
    paste0("\\begin{tabular}{l", paste(rep("r", length(columns)-1), collapse=""), "}"),
    "\\hline", tex_row(columns[1], columns[-1]), "\\hline", rows,
    "\\hline", "\\end{tabular}",
    paste0("\\par\\smallskip\\footnotesize Notes: ", note), "\\end{table}")
  writeLines(lines, file.path(output_dir, filename))
}
tex_table("first_stage_diagnostics.tex", "First-stage instrument diagnostics",
  "tab:first-stage", c("", a$model),
  c(tex_row("Excluded instruments", a$instruments),
    tex_row("First-stage $F$-statistic", fmt(a$first_stage_F,2)),
    tex_row("Observations", a$n)),
  "First-stage F-statistics from ivreg diagnostics; instrument counts are effective ranks.")
tex_table("alternative_instruments.tex", "Alternative instruments and estimators",
  "tab:alternative-iv", c("", "30 instruments", "3 instruments", "1 instrument"),
  c(tex_row("OLS", fmt(b$ols)), tex_row("2SLS", fmt(b$tsls)),
    tex_row("HC1 SE (2SLS)", fmt(b$hc1)),
    tex_row("Conventional 2SLS SE", fmt(b$se)), tex_row("LIML", fmt(b$liml)),
    tex_row("95\\% CI lower", fmt(b$ci_low)), tex_row("95\\% CI upper", fmt(b$ci_high)),
    tex_row("First-stage $F$-statistic", fmt(b$first_stage_F)),
    tex_row("Year-of-birth fixed effects", rep("Yes",3)), tex_row("Observations", b$n)),
  "Dependent variable: log weekly earnings. Confidence intervals use HC1 standard errors and are not weak-IV robust.")
tex_table("race_balance.tex", "Quarter-of-birth balance test", "tab:race-balance",
  c("Outcome", "$F$-statistic", "Degrees of freedom", "$p$-value"),
  tex_row("Race", c(fmt(balance$F[2]), paste(balance$Df[2], balance$Res.Df[2], sep=", "),
    fmt(balance$`Pr(>F)`[2],6))),
  "Conventional joint partial F-test conditional on birth-year fixed effects.")

cat("\nOutput folder:", output_dir, "\n")
