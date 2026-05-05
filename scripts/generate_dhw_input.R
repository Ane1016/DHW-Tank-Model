# ================================================================
# SCRIPT: generate_dhw_input.R
# ================================================================
# Generates a realistic DHW demand profile and saves it to CSV
# Includes:
# - Base consumption
# - Shower events with time variability
# - Morning sink usage
# - Lunch and evening usage
# - Random small uses
# ================================================================

rm(list = ls())
library(dplyr)

# ================================================================
# 0) Configuration
# ================================================================
start_date <- as.POSIXct("2024-01-01 00:00:00", tz = "UTC")
n_days     <- 365 # año completo
step_min   <- 10

set.seed(123)

# Time vector
time_seq <- seq(from = start_date,
                by   = paste(step_min, "min"),
                length.out = n_days * 24 * 60 / step_min)

df <- data.frame(time = time_seq)

# ================================================================
# Ambient temperature (constant or simple profile)
# ================================================================
hour_decimal <- as.numeric(format(df$time, "%H")) +
  as.numeric(format(df$time, "%M"))/60

df$T_ambient <- 20 + 2 * sin(2*pi*hour_decimal/24)
# °C (thermally realistic ambient temperature)

# ================================================================
# 1) Base consumption (low continuous usage)
# ================================================================
df$q_dhw <- runif(nrow(df), min = 1e-7, max = 5e-7)

# ================================================================
# 2) SHOWER (morning, high flow, short duration)
# ================================================================
# añadimos probabilidad de ducha...

add_shower <- function(df, day_start_time) {
  
  if(runif(1) > 0.9) return(df)  # 10% días sin ducha
  
  q_shower <- 5e-5
  
  base_hour <- 7
  offset_min <- rnorm(1, mean = 0, sd = 5)
  
  start_time <- day_start_time + base_hour*3600 + offset_min*60
  duration_min <- sample(5:10, 1)
  end_time <- start_time + duration_min*60
  
  df$q_dhw[df$time >= start_time & df$time < end_time] <-
    df$q_dhw[df$time >= start_time & df$time < end_time] + q_shower
  
  return(df)
}

# ================================================================
# 3) MORNING SINK (small pulses)
# ================================================================
add_morning_sink <- function(df, day_start_time) {
  
  n_events <- sample(2:4, 1)
  
  for(i in 1:n_events) {
    
    hour <- runif(1, 7, 9)
    duration_min <- sample(1:2, 1)
    
    start_time <- day_start_time + hour*3600
    end_time   <- start_time + duration_min*60
    
    df$q_dhw[df$time >= start_time & df$time < end_time] <-
      df$q_dhw[df$time >= start_time & df$time < end_time] + 2e-6
  }
  
  return(df)
}

# ================================================================
# 4) LUNCH USE (medium flow)
# ================================================================
add_lunch_use <- function(df, day_start_time) {
  
  q_lunch <- 1e-5
  
  start_hour <- rnorm(1, mean = 14, sd = 0.5)
  duration_min <- sample(10:20, 1)
  
  start_time <- day_start_time + start_hour*3600
  end_time   <- start_time + duration_min*60
  
  df$q_dhw[df$time >= start_time & df$time < end_time] <-
    df$q_dhw[df$time >= start_time & df$time < end_time] + q_lunch
  
  
  return(df)
}

# ================================================================
# 5) EVENING USE (dinner)
# ================================================================
add_evening_use <- function(df, day_start_time) {
  
  q_evening <- 1e-5
  
  start_hour <- rnorm(1, mean = 20, sd = 0.5)
  duration_min <- sample(10:20, 1)
  
  start_time <- day_start_time + start_hour*3600
  end_time   <- start_time + duration_min*60
  
  df$q_dhw[df$time >= start_time & df$time < end_time] <-
    df$q_dhw[df$time >= start_time & df$time < end_time] + q_evening
  
  
  return(df)
}

# ================================================================
# 6) RANDOM SMALL USES (distributed over the day)
# ================================================================
add_random_usage <- function(df, day_start_time) {
  
  n_events <- sample(3:6, 1)
  
  for(i in 1:n_events) {
    
    hour <- runif(1, 9, 22)
    duration_min <- sample(1:3, 1)
    
    start_time <- day_start_time + hour*3600
    end_time   <- start_time + duration_min*60
    
    df$q_dhw[df$time >= start_time & df$time < end_time] <-
      df$q_dhw[df$time >= start_time & df$time < end_time] + 1.5e-5
    
  }
  
  return(df)
}

# ================================================================
# 7) APPLY DAILY EVENTS
# ================================================================
for (d in 0:(n_days-1)) {
  
  day_start <- start_date + d*24*3600
  
  df <- add_shower(df, day_start)
  df <- add_morning_sink(df, day_start)
  df <- add_lunch_use(df, day_start)
  df <- add_evening_use(df, day_start)
  df <- add_random_usage(df, day_start)
}

# ================================================================
# 8) SAVE CSV
# ================================================================
write.csv(df, "inputs/input_dhw.csv", row.names = FALSE)

cat("Generated DHW profile summary:\n")
cat(" - Mean flow (m3/s):", mean(df$q_dhw), "\n")
cat(" - Max flow (m3/s):", max(df$q_dhw), "\n")
cat(" - Total volume (m3):", sum(df$q_dhw) * step_min * 60, "\n")

cat("input_dhw.csv generated successfully.\n")