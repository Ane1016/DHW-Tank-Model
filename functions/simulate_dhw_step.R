# ================================================================
# FUNCTION: simulate_dhw_step()
# (IMPROVED - Implicit Euler & Strict Energy Conservation)
# ================================================================

simulate_dhw_step <- function(state, inputs, params) {
  
  # ======================
  # Initialize
  # ======================
  T_tank <- state$T_tank
  heater <- state$heater_on
  
  # ======================
  # Inputs
  # ======================
  T_amb  <- inputs$T_ambient
  T_in   <- params$T_cold
  
  q_dhw  <- ifelse(is.na(inputs$q_dhw), 0, inputs$q_dhw)
  
  # ======================
  # Parameters
  # ======================
  V   <- params$V
  rho <- params$rho
  cp  <- params$cp
  UA  <- params$UA
  P   <- params$P_el
  dt  <- params$dt_sec
  
  m_tank <- rho * V
  m_dot  <- rho * q_dhw
  C_tank <- m_tank * cp
  
  # ================================================================
  # 1) CONTROL LOGIC (Standard Hysteresis)
  # ================================================================
  
  if (!is.na(inputs$T_set_high) && !is.na(inputs$T_set_low)) {
    # TURN OFF
    if (heater == 1 && T_tank >= inputs$T_set_high) {
      heater <- 0
    }
    # TURN ON
    if (heater == 0 && T_tank <= inputs$T_set_low) {
      heater <- 1
    }
  }
  
  # ================================================================
  # 2) HEATER POWER
  # ================================================================
  heater_eff <- heater * 0.95 # Asume 95% de eficiencia del calentador
  Q_heater <- heater_eff * P
  
  # ================================================================
  # 3) ENERGY BALANCE (IMPLICIT EULER)
  # ================================================================
  # Formula: 
  # m_tank*cp*(T_new - T_tank)/dt = Q_heater - UA*(T_new - T_amb) - m_dot*cp*(T_new - T_in)
  
  UA_eff <- UA * 1.3 # Factor de aumento de pérdidas (si quieres conservarlo)
  
  numerator <- C_tank * T_tank + dt * (Q_heater + UA_eff * T_amb + m_dot * cp * T_in)
  denominator <- C_tank + dt * (UA_eff + m_dot * cp)
  
  T_new <- numerator / denominator
  
  # ================================================================
  # PHYSICAL LIMITS (Safeguard)
  # ================================================================
  T_new <- max(T_new, T_in)
  
  # ================================================================
  # ENERGY FLOWS (For KPI tracking, computed with T_new)
  # ================================================================
  Q_loss <- UA_eff * (T_new - T_amb)
  Q_draw <- m_dot * cp * (T_new - T_in)
  
  # ================================================================
  # RETURN
  # ================================================================
  return(list(
    T_tank    = T_new,
    heater_on = heater,
    Q_heater  = Q_heater,
    Q_loss    = Q_loss,
    Q_draw    = Q_draw
  ))
}