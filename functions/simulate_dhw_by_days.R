# ================================================================
# FUNCTION: simulate_dhw_by_days()
# ================================================================
# Runs the DHW simulation step-by-step while preserving the tank
# state across the entire simulation horizon.
# Includes:
# - Robust time reconstruction (CRITICAL FIX)
# - Input/output validation
# ================================================================

simulate_dhw_by_days <- function(df_sim, params) {
  
  n <- nrow(df_sim)
  
  # ================================================================
  # 1) Robust time vector (FIX)
  # ================================================================
  time_vec <- seq(
    from = df_sim$time[1],
    by   = params$dt_sec,
    length.out = n
  )
  
  # Safety checks
  if (any(is.na(time_vec))) {
    stop("Time vector contains NA values")
  }
  
  if (length(unique(time_vec)) < 10) {
    stop("Time vector collapsed (not varying)")
  }
  
  # ================================================================
  # 2) Initialize results
  # ================================================================
  results <- data.frame(
    time       = time_vec,
    T_tank     = NA,
    heater_on  = NA,
    Q_heater   = NA,
    Q_loss     = NA,
    Q_draw     = NA,
    q_dhw      = df_sim$q_dhw
  )
  
  # ================================================================
  # 3) Initial state
  # ================================================================
  state <- list(
    T_tank    = params$T_init,
    heater_on = 0
  )
  
  # ================================================================
  # 4) Simulation loop
  # ================================================================
  for (i in 1:n) {
    
    inputs <- list(
      T_ambient  = df_sim$T_ambient[i],
      q_dhw      = df_sim$q_dhw[i],
      T_set_high = df_sim$T_set_high[i],
      T_set_low  = df_sim$T_set_low[i]
    )
    
    # ================================================================
    # Input checks
    # ================================================================
    if (isTRUE(is.na(inputs$T_ambient)) || 
        isTRUE(is.na(inputs$T_set_high)) || 
        isTRUE(is.na(inputs$T_set_low))) {
      
      print(paste("Critical NA in inputs at step", i))
      print(inputs)
      stop("Stopping due to invalid inputs")
    }
    
    # ================================================================
    # Simulation step
    # ================================================================
    out <- simulate_dhw_step(state, inputs, params)
    
    # ================================================================
    # Output checks
    # ================================================================
    if (any(sapply(out, function(x) length(x) == 0))) {
      print(paste("Empty output at step", i))
      print(out)
      stop("Error: empty output")
    }
    
    if (any(is.na(unlist(out)))) {
      print(paste("NA in output at step", i))
      print(out)
      stop("Error: NA in output")
    }
    
    if (any(!is.finite(unlist(out)))) {
      print(paste("Non-finite output at step", i))
      print(out)
      stop("Error: Inf or NaN in output")
    }
    
    # ================================================================
    # Update state
    # ================================================================
    state$T_tank    <- out$T_tank
    state$heater_on <- out$heater_on
    
    # ================================================================
    # Store results
    # ================================================================
    results$T_tank[i]    <- out$T_tank
    results$heater_on[i] <- out$heater_on
    results$Q_heater[i]  <- out$Q_heater
    results$Q_loss[i]    <- out$Q_loss
    results$Q_draw[i]    <- out$Q_draw
  }
  
  return(results)
}