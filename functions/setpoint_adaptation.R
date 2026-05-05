# ================================================================
# FUNCTION: setpoint_adaptation()
# ================================================================
# Expands a base setpoint profile (constant or hourly) to the model 
# time resolution and computes upper and lower hysteresis bounds. 
# ================================================================

setpoint_adaptation <- function(df_in, x_base, deltaT, step_min) {
  
  df_sim <- df_in
  
  # Case 1: constant setpoint
  if(length(x_base) == 1){
    df_sim$T_set <- x_base
  } else {
    # Case 2: hourly setpoint profile
    hour_vec <- as.numeric(format(df_sim$time, "%H"))
    df_sim$T_set <- x_base[hour_vec + 1]
  }
  
  # Hysteresis band
  df_sim$T_set_high <- df_sim$T_set + deltaT/2
  df_sim$T_set_low  <- df_sim$T_set - deltaT/2
  
  return(df_sim)
}