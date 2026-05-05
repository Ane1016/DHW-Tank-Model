# ================================================================
# MAIN SCRIPT: DHW simulation
# ================================================================
rm(list = ls())
library(dplyr)
library(ggplot2)

cat("============================================================\n")
cat("DHW TANK SIMULATION STARTED\n")
cat("============================================================\n\n")

# ================================================================
# 0) Generate DHW input
# ================================================================
GENERATE_INPUT <- TRUE

if (GENERATE_INPUT) {
  cat("Generating DHW input...\n")
  source("Scripts/generate_dhw_input.R")
} else {
  cat("Using existing DHW input...\n")
}

# ================================================================
# 1) General configuration
# ================================================================
USE_ADAPTATION <- TRUE
T_comfort_min <- 45
step_min      <- 10

cat("\nSimulation settings:\n")
cat(" - Time step:", step_min, "minutes\n")

# ================================================================
# 2) Load model functions
# ================================================================
source("Functions/setpoint_adaptation.R")
source("Functions/Simulate_dhw_step.R")
source("Functions/Simulate_dhw_by_days.R")
source("Scripts/plot_results.R")

# ================================================================
# 3) Load inputs and parameters
# ================================================================
cat("\nLoading inputs...\n")

df_in <- read.csv("Inputs/input_dhw.csv", stringsAsFactors = FALSE)

# Convert time (raw)
df_in$time <- as.POSIXct(df_in$time, tz = "UTC")

# REBUILD TIME VECTOR (robust)
df_in <- df_in %>%
  arrange(time)
start_time <- df_in$time[1]
df_in$time <- seq(
  from = start_time,
  by   = paste(step_min, "min"),
  length.out = nrow(df_in)
)

# CLEAN DATA (CRITICAL)
df_in <- df_in %>%
  filter(!is.na(time)) %>%
  arrange(time)

# HARD CHECKS
stopifnot(!any(is.na(df_in$time)))
stopifnot(!any(is.na(df_in$q_dhw)))

# CHECK TIME STEP CONSISTENCY
dt_check <- diff(df_in$time)

if (any(abs(as.numeric(dt_check, units = "secs") - step_min*60) > 1)) {
  stop("Time step is not consistent")
}

cat(" - Number of time steps:", nrow(df_in), "\n")
cat(" - Equivalent days:", nrow(df_in) * step_min / (60 * 24), "\n")

# ================================================================
# Parameters
# ================================================================
params <- read.csv("Inputs/params.csv", stringsAsFactors = FALSE)

params$value <- trimws(params$value)
params$value <- gsub("[^0-9eE\\.-]", "", params$value)
params$value <- as.numeric(params$value)

if (any(is.na(params$value))) {
  stop("There are still NA values in params$value.")
}

params <- setNames(as.list(params$value), params$param)
params$dt_sec <- step_min * 60

cat("\nParameters loaded successfully.\n")

# ================================================================
# 4) Define base daily setpoint (24h profile or constant)
# ================================================================
x_base <- params$T_set

# ================================================================
# 5) Setpoint adaptation
# ================================================================
cat("\nApplying setpoint adaptation...\n")

df_sim <- setpoint_adaptation(
  df_in,
  x_base,
  deltaT = params$deadband,
  step_min = step_min
)

# CHECKS
stopifnot(!any(is.na(df_sim$T_set_high)))
stopifnot(!any(is.na(df_sim$T_set_low)))

# ================================================================
# 6) Multi-day simulation
# ================================================================
cat("\nRunning simulation...\n")

results <- simulate_dhw_by_days(df_sim, params)

# CHECK OUTPUT
if (any(is.na(results$T_tank))) {
  stop("NA detected in tank temperature results")
}

# ================================================================
# 7) Compute energy consumption
# ================================================================
results <- results %>%
  mutate(
    EE = Q_heater * params$dt_sec / 3600000   # W*s → kWh
  )

# ENERGY SANITY CHECK
total_energy <- sum(results$EE, na.rm = TRUE)

cat("\nEnergy results:\n")
cat(" - Total energy (kWh):", total_energy, "\n")

# ================================================================
# 8) Create output folders
# ================================================================
if (!dir.exists("Outputs")) dir.create("Outputs")
if (!dir.exists("Outputs/figures")) dir.create("Outputs/figures", recursive = TRUE)

# ================================================================
# 9) Save results
# ================================================================
write.csv(results, "Outputs/results_timeseries.csv", row.names = FALSE)

# ================================================================
# 10) Compute KPIs
# ================================================================
kpis <- results %>%
  summarise(
    total_energy_kWh  = sum(EE, na.rm = TRUE),
    mean_temp_C       = mean(T_tank, na.rm = TRUE),
    min_temp_C        = min(T_tank, na.rm = TRUE),
    max_temp_C        = max(T_tank, na.rm = TRUE),
    perc_time_comfort = mean(T_tank >= T_comfort_min, na.rm = TRUE) * 100,
    heater_duty_cycle = mean(heater_on, na.rm = TRUE)
  )

write.csv(kpis, "Outputs/kpis.csv", row.names = FALSE)

cat("\nKPIs:\n")
print(kpis)

# ================================================================
# 11) Plot results
# ================================================================
cat("\nGenerating plots...\n")

plot_results(
  results,
  T_comfort_min = T_comfort_min,
  save_path = "Outputs/figures"
)

cat("\n============================================================\n")
cat("SIMULATION COMPLETE\n")
cat("Results: Outputs/\n")
cat("Figures: Outputs/figures/\n")
cat("============================================================\n")
