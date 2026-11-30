# Replication of Figures I and V
# Angrist and Krueger (1991)

library(dplyr)
library(ggplot2)

# Load cleaned data
data_clean <- readRDS("data/processed/AK1991_clean.rds")

# Select the 1980 Census sample
data_figures <- data_clean %>%
  filter(census == 1980, yob >= 1930, yob <= 1949)

# Check sample size and birth cohorts
dim(data_figures)

table(data_figures$cohort)

table(data_figures$qob)

# Figure I: Average years of education by quarter of birth

figure_1_data <- data_figures %>%
  filter(cohort == 1930) %>%
  group_by(yob, qob) %>%
  summarise(
    mean_educ = mean(educ),
    n = n(),
    .groups = "drop"
  ) %>%
  arrange(yob, qob) %>%
  mutate(birth_quarter = yob + (qob - 1) / 4)

# Inspect aggregated data
print(figure_1_data, n = 40)

# Check number of observations
dim(figure_1_data)

sum(figure_1_data$n)

# Replicate Figure I
figure_1 <- ggplot(
  figure_1_data,
  aes(x = birth_quarter, y = mean_educ)
) +
  geom_line(linewidth = 0.5) +
  geom_point(shape = 15, size = 1.8) +
  geom_text(
    aes(label = qob),
    vjust = 1.8,
    size = 3
  ) +
  scale_x_continuous(
    breaks = 1930:1940,
    labels = 30:40
  ) +
  scale_y_continuous(
    breaks = seq(12.2, 13.2, by = 0.2)
  ) +
  labs(
    title = "Figure I: Years of Education and Season of Birth",
    subtitle = "Men Born 1930-1939 with Positive Earnings; 1980 Census",
    x = "Year of Birth",
    y = "Years of Completed Education",
    caption = "Note: Quarter of birth is listed below each observation."
  ) +
  theme_classic()

# Display Figure I
print(figure_1)

# Figure V: Mean log weekly wage by quarter of birth

figure_5_data <- data_figures %>%
  group_by(yob, qob) %>%
  summarise(
    mean_lwklywge = mean(lwklywge),
    n = n(),
    .groups = "drop"
  ) %>%
  arrange(yob, qob) %>%
  mutate(birth_quarter = yob + (qob - 1) / 4)

# Check aggregated data
dim(figure_5_data)

sum(figure_5_data$n)

# Replicate Figure V
figure_5 <- ggplot(
  figure_5_data,
  aes(x = birth_quarter, y = mean_lwklywge)
) +
  geom_line(linewidth = 0.5) +
  geom_point(shape = 15, size = 1.8) +
  geom_text(
    aes(label = qob),
    vjust = 1.8,
    size = 3
  ) +
  scale_x_continuous(
    breaks = seq(1930, 1950, by = 5),
    labels = seq(30, 50, by = 5)
  ) +
  labs(
    title = "Figure V: Mean Log Weekly Wage, by Quarter of Birth",
    subtitle = "All Men Born 1930-1949; 1980 Census",
    x = "Year of Birth",
    y = "Log Weekly Wage",
    caption = "Note: Quarter of birth is listed below each observation."
  ) +
  theme_classic()

# Display Figure V
print(figure_5)

# Create output directory
dir.create(
  "output/figures",
  recursive = TRUE,
  showWarnings = FALSE
)

# Export Figure I
ggsave(
  "output/figures/Figure_I_replication.png",
  plot = figure_1,
  width = 10,
  height = 6,
  dpi = 300,
  bg = "white"
)

ggsave(
  "output/figures/Figure_I_replication.pdf",
  plot = figure_1,
  width = 10,
  height = 6
)

# Export Figure V
ggsave(
  "output/figures/Figure_V_replication.png",
  plot = figure_5,
  width = 12,
  height = 6,
  dpi = 300,
  bg = "white"
)

ggsave(
  "output/figures/Figure_V_replication.pdf",
  plot = figure_5,
  width = 12,
  height = 6
)