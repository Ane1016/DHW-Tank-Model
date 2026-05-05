
# ============================================================
# download_weather_2024.R
# ============================================================

library(dplyr)
library(lubridate)
library(jsonlite)
library(zoo)
library(readr)

download_weather_2024 <- function(
    year = 2024,
    lat = 43.263,
    lon = -2.935,
    output = "data/weather_2024.csv"
){
  
  cat("Downloading weather data...\n")
  
  # ----------------------------------------------------------
  # 1. TIMESTAMPS (15 MIN)
  # ----------------------------------------------------------
  timestamps <- seq(
    as.POSIXct(paste0(year,"-01-01 00:00:00"), tz="UTC"),
    as.POSIXct(paste0(year,"-12-31 23:45:00"), tz="UTC"),
    by = "15 min"
  )
  
  df <- data.frame(timestamp = timestamps)
  
  # ----------------------------------------------------------
  # 2. TEMPERATURE (Open-Meteo)
  # ----------------------------------------------------------
  cat("Downloading temperature...\n")
  
  url_temp <- paste0(
    "https://archive-api.open-meteo.com/v1/archive?",
    "latitude=",lat,
    "&longitude=",lon,
    "&start_date=",year,"-01-01",
    "&end_date=",year,"-12-31",
    "&hourly=temperature_2m"
  )
  
  temp_data <- fromJSON(url_temp)
  
  temp_df <- data.frame(
    timestamp = as.POSIXct(temp_data$hourly$time, tz="UTC"),
    T_ambient = temp_data$hourly$temperature_2m
  )
  
  df <- df %>% left_join(temp_df, by="timestamp")
  
  # Interpolación a 15 min
  df$T_ambient <- zoo::na.approx(df$T_ambient, na.rm = FALSE)
  
  # ----------------------------------------------------------
  # 3. SOLAR RADIATION (Open-Meteo)
  # ----------------------------------------------------------
  cat("Downloading solar radiation...\n")
  
  url_rad <- paste0(
    "https://archive-api.open-meteo.com/v1/archive?",
    "latitude=",lat,
    "&longitude=",lon,
    "&start_date=",year,"-01-01",
    "&end_date=",year,"-12-31",
    "&hourly=shortwave_radiation"
  )
  
  rad_data <- fromJSON(url_rad)
  
  rad_df <- data.frame(
    timestamp = as.POSIXct(rad_data$hourly$time, tz="UTC"),
    solar_rad = rad_data$hourly$shortwave_radiation
  )
  
  df <- df %>% left_join(rad_df, by="timestamp")
  
  # Interpolación a 15 min
  df$solar_rad <- zoo::na.approx(df$solar_rad, na.rm = FALSE)
  
  # ----------------------------------------------------------
  # 4. VALIDATION
  # ----------------------------------------------------------
  if(all(is.na(df$T_ambient))) stop("Temperature download failed")
  if(all(is.na(df$solar_rad))) stop("Radiation download failed")
  
  cat("Weather data OK\n")
  
  # ----------------------------------------------------------
  # 5. SAVE
  # ----------------------------------------------------------
  write_csv(df, output)
  
  cat("Saved to:", output, "\n")
  
  return(df)
}
