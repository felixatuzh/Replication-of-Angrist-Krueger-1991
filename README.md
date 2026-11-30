# Replication of Angrist and Krueger (1991)

## 1. Overview

This repository contains the replication code and data for
Problem Set 3 of the Empirical Methods course at the
University of Zurich (Fall 2026).

The project replicates selected results from:

Angrist, J. D., & Krueger, A. B. (1991).
Does Compulsory School Attendance Affect Schooling and Earnings?
The Quarterly Journal of Economics, 106(4), 979–1014.

## 2. Data Sources

The original dataset (NEW7080.dta) was obtained from
Joshua Angrist's replication data archive.

- Original data archive:
  https://economics.mit.edu/people/faculty/josh-angrist/angrist-data-archive

- Replication reference:
  https://www.huhuaping.com/course/course-emiii/04-topics/rep-ak1991/replication-ak1991-guide.html

The dataset contains observations from the 1970 and 1980
US Censuses, covering the 1920–1929, 1930–1939,
and 1940–1949 birth cohorts.

## 3. Repository Structure

    .
    ├── data/
    │   ├── raw/
    │   │   └── NEW7080.dta
    │   └── processed/
    │       ├── PS3_robustness_output
    │       │   ├── alternative_instruments.tex
    │       │   ├── first_stage_diagnostics.tex
    │       │   ├── race_balance.csv
    │       │   ├── race_balance.tex
    │       │   ├── Robustness_checks.html
    │       │   └── robustness_results.csv
    │       └── AK1991_clean.rds
    ├── scripts/
    │   ├── 01_data_cleaning.R
    │   ├── 02_replication.R
    │   ├── 03_figures.R
    │   ├── 04_robustness_tex.R
    │   └── 05_Master.R
    ├── output/
    │   ├── tables/
    │   │   └── Table_V_replication.tex
    │   └── figures/
    │       ├── Figure_I_replication.png
    │       ├── Figure_I_replication.pdf
    │       ├── Figure_V_replication.png
    │       └── Figure_V_replication.pdf
    └── README.md

## 4. Software Requirements

The replication is implemented in R.

Required R packages:

- haven
- dplyr
- ivreg
- modelsummary
- ggplot2

```r
install.packages(c(
  "haven", "dplyr", "ivreg",
  "modelsummary", "ggplot2"
))
```


## 5. Replication Instructions

Set the working directory to the repository root.

Run the master script, which runs the 4 individual scripts:

01_data_cleaning.R
02_replication.R
03_figures.R
04_robustness_tex.R

Collinearity warnings in columns (4) and (8) are
expected due to the inclusion of age controls.

The script also includes a manual 2SLS calculation
to verify the standard error in column (8).

### 01_data_cleaning.R

Imports the original dataset, renames variables,
harmonizes variable coding, constructs birth cohorts
and saves the cleaned dataset.

### 02_replication.R

Replicates all eight OLS and 2SLS specifications
of Table V, performs diagnostic tests and exports
the regression table.

### 03_figures.R

Replicates Figures I and V by calculating average
educational attainment and log weekly wages by
year and quarter of birth.

Both figures are exported in PNG and PDF format.

### 04_robustness_tex.R

Runs robustness checks and extensions using the same sample as Table V
(men born in 1930–1939 from the 1980 Census).

- Reports first-stage F-statistics and effective instrument counts for the
  four Table V 2SLS specifications.
- Compares 2SLS and LIML estimates across three instrument sets:
  30 quarter-of-birth by birth-year interactions, three quarter-of-birth
  indicators, and a single first-quarter-of-birth indicator. It also reports
  OLS as a benchmark and HC1 standard errors for 2SLS.
- Tests whether quarter of birth jointly predicts race after controlling
  for birth-year fixed effects.

The script reads `data/processed/AK1991_clean.rds` and saves three LaTeX
tables, an HTML summary, and two CSV files in
`data/processed/PS3_robustness_output/`. It runs automatically as the
final step of `run_all.R`.

### 05_Master.R

Runs all 4 prior scripts in one single go. Generates all relevant 
documents noted above in their relevant locations.

## 6. Replication Results

- All eight specifications of Table V are replicated.
- All 28 coefficients and 27 out of 28 standard errors
  match the original paper to four decimal places.
- The standard error of the education coefficient in
  column (8) differs slightly from the original.
  A manual 2SLS calculation confirms the result obtained
  using ivreg. The exact cause remains unknown.
- Figures I and V closely match the original figures
  visually, although exact numerical agreement across
  all data points has not been verified.

## 7. Robustness Checks and Extensions

### 7.1. R script and implementation

`04_robustness_tex.R` is standalone and uses the Table V sample (1980 Census, 1930–1939 birth cohorts, 329,509 observations). It requires ivreg and independently defines the original IV specifications. It estimates OLS, 2SLS and LIML, computes conventional and HC1 standard errors, extracts ivreg first-stage diagnostics, and tests whether quarter of birth predicts race conditional on birth year.

Open the script in RStudio and click Source. If prompted, select `AK1991_clean.rds`. Outputs (`robustness_results.csv`, `race_balance.csv`, `Robustness_checks.html`, `alternative_instruments.tex`, `first_stage_diagnostics.tex`, and `race_balance.tex`) are generated in the folder `PS3_robustness_output` next to the selected dataset. No other R script is required.

### 7.2. Weak instrument diagnostics (Table 1)

First-stage F-statistics are obtained from independently fitted ivreg models. The four baseline values agree with the replication diagnostics to two decimal places.

| Specification | Effective instruments | First-stage F |
|---|---:|---:|
| Table V (2) | 30 | 4.91 |
| Table V (4) | 28 | 1.56 |
| Table V (6) | 30 | 4.75 |
| Table V (8) | 28 | 1.68 |

- All four F statistics are below the conventional heuristic of 10, raising concerns about weak identification and finite-sample bias toward OLS. This threshold is not a formal test.
- Age controls absorb identifying variation: the effective rank falls from 30 to 28 and the F statistic falls to approximately 1.56–1.68.

### 7.3. Alternative instruments (Table 2)

| Specification | Instruments | OLS | 2SLS | Conventional SE | HC1 SE | First-stage F | LIML | 95% CI (2SLS) |
|---|---:|---:|---:|---:|---:|---:|---:|---|
| Table V (2) | 30 | 0.0711 | 0.0891 | 0.0161 | 0.0162 | 4.91 | 0.0929 | [0.0573, 0.1209] |
| Quarter indicators | 3 | 0.0711 | 0.1053 | 0.0201 | 0.0201 | 32.27 | 0.1064 | [0.0658, 0.1447] |
| First-quarter indicator | 1 | 0.0711 | 0.1049 | 0.0246 | 0.0246 | 64.67 | 0.1049 | [0.0565, 0.1532] |

All specifications include birth-year fixed effects and 329,509 observations. The first-quarter instrument compares Q1 with Q2–Q4. Pooling across cohorts increases the conventional F statistic and yields larger positive estimates, but imposes common first-stage effects and may change the weighting of heterogeneous returns. Higher F does not establish validity.

### 7.4. LIML and robust standard errors (Table 2)

- LIML is slightly higher than 2SLS with 30 instruments, consistent with possible many-weak-instrument bias. The exactly identified estimates coincide.
- HC1 standard errors change little. They do not correct weak identification; the normal confidence intervals are not weak-IV robust.

### 7.5. Instrument balance test (Table 3)

| Statistic | Result |
|---|---:|
| Outcome | Race |
| Observations | 329,509 |
| Numerator degrees of freedom | 3 |
| Denominator degrees of freedom | 329,496 |
| F statistic | 5.2973 |
| p-value | 0.001194 |
| Birth-year fixed effects | Yes |

The joint null that quarter indicators do not predict race conditional on birth year is rejected at the 1% level. This raises concerns about birth-season exogeneity but does not establish instrument invalidity or the magnitude of any bias. The large sample may detect small differences in composition.

### 7.6. Interpretation and limitations

The positive schooling coefficient persists across specifications, increasing from approximately 8.9% to 10.5% in log-point percentage approximations when fewer instruments are used. The results challenge a simple interpretation of OLS–IV similarity as evidence of little endogeneity. Differences may also reflect heterogeneous returns and sampling uncertainty; overlapping intervals do not establish equality. The balance test warrants caution about causal interpretation.

### 7.7. Ideal empirical strategy

Exact birth dates, historical school-entry cutoffs and childhood residence would permit a fuzzy regression discontinuity design around entry cutoffs, subject to continuity, no sorting, relevance and exclusion assumptions. The resulting effect would be local to individuals whose schooling responds to the cutoff.
