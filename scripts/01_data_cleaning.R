# Angrist & Krueger (1991) - Replication
# 01 - Data preparation

library(haven)
library(dplyr)

# Import original data
data_raw <- read_dta("data/raw/NEW7080.dta")

# Inspect dataset
dim(data_raw)
names(data_raw)
head(data_raw)

# Inspect key variables
summary(data_raw$v4)
summary(data_raw$v9)

# Check census years
table(data_raw$v16, useNA = "ifany")

# Check quarters of birth
table(data_raw$v18, useNA = "ifany")

# Check years of birth
table(data_raw$v27, useNA = "ifany")

library(dplyr)

# Rename relevant variables
data_clean <- data_raw %>%
  rename(
    age = v1,
    ageq = v2,
    educ = v4,
    enocent = v5,
    esocent = v6,
    lwklywge = v9,
    married = v10,
    midatl = v11,
    mt = v12,
    neweng = v13,
    census = v16,
    qob = v18,
    race = v19,
    smsa = v20,
    soatl = v21,
    wnocent = v24,
    wsocent = v25,
    yob = v27
  ) %>%
  mutate(
    yob = if_else(yob < 100, yob + 1900, yob),
    census = census + 1900,
    cohort = floor(yob / 10) * 10
  )

# Verify cleaned variables
table(data_clean$yob)
table(data_clean$census, data_clean$cohort)

# Check age encoding by census year
data_clean %>%
  group_by(census) %>%
  summarise(
    observations = n(),
    min_ageq = min(ageq),
    mean_ageq = mean(ageq),
    max_ageq = max(ageq)
  )

# Check sample sizes by cohort
table(data_clean$census, data_clean$cohort)

# Check sample size for Table V
data_clean %>%
  filter(census == 1980, cohort == 1930) %>%
  summarise(observations = n())

# Harmonize AGEQ encoding
data_clean <- data_clean %>%
  mutate(
    ageq = if_else(census == 1980, ageq - 1900, ageq),
    ageqsq = ageq^2
  )

# Verify corrected AGEQ values
data_clean %>%
  group_by(census) %>%
  summarise(
    min_ageq = min(ageq),
    mean_ageq = mean(ageq),
    max_ageq = max(ageq)
  )

# Check missing values in key variables
colSums(is.na(data_clean[c(
  "educ", "lwklywge", "yob", "qob", "ageq"
)]))

# Verify that no observations were lost
stopifnot(nrow(data_clean) == nrow(data_raw))

# Reverse SMSA coding to match Table V (1 = center city)
data_clean <- data_clean %>%
  mutate(smsa = 1 - smsa)

# Save cleaned dataset
saveRDS(data_clean, "data/processed/AK1991_clean.rds")

