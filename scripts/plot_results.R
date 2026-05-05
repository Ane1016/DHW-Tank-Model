# ================================================================
# SCRIPT: plot_results.R
# ================================================================
library(ggplot2)
library(dplyr)

plot_results <- function(results, T_comfort_min, save_path) {
  
  # Asegurar que el directorio existe
  if (!dir.exists(save_path)) dir.create(save_path, recursive = TRUE)
  
  # Función auxiliar para crear y guardar los gráficos por periodo
  save_zoomed_plots <- function(df_subset, period_name) {
    
    # 1. Gráfico de Temperatura
    p_temp <- ggplot(df_subset, aes(x = time, y = T_tank)) +
      geom_line(color = "blue", linewidth = 0.5) +
      geom_hline(yintercept = T_comfort_min, color = "red", linetype = "dashed", linewidth = 0.8) +
      theme_light() +
      labs(title = paste("Tank temperature -", period_name),
           x = "Time",
           y = "T [°C]")
    
    # 2. Gráfico de Energía
    p_energy <- ggplot(df_subset, aes(x = time, y = EE)) +
      geom_col(fill = "orange", color = "orange") +
      theme_light() +
      labs(title = paste("Energy consumption [kWh] -", period_name),
           x = "Time",
           y = "EE [kWh]")
    
    # Guardar gráficos individualmente
    ggsave(file.path(save_path, paste0("T_tank_", period_name, ".png")), p_temp, width = 8, height = 4)
    ggsave(file.path(save_path, paste0("Energy_", period_name, ".png")), p_energy, width = 8, height = 4)
  }
  
  # Obtener la fecha de inicio de la simulación
  t_start <- min(results$time, na.rm = TRUE)
  
  # --- 1. AÑO COMPLETO (o periodo total) ---
  save_zoomed_plots(results, "1_Full_Period")
  
  # --- 2. PRIMER MES (30 días) ---
  t_month <- t_start + (30 * 24 * 3600)
  df_month <- results %>% filter(time <= t_month)
  if(nrow(df_month) > 0) save_zoomed_plots(df_month, "2_One_Month")
  
  # --- 3. PRIMERA SEMANA (7 días) ---
  t_week <- t_start + (7 * 24 * 3600)
  df_week <- results %>% filter(time <= t_week)
  if(nrow(df_week) > 0) save_zoomed_plots(df_week, "3_One_Week")
  
  # --- 4. PRIMER DÍA (24 horas) ---
  t_day <- t_start + (1 * 24 * 3600)
  df_day <- results %>% filter(time <= t_day)
  if(nrow(df_day) > 0) save_zoomed_plots(df_day, "4_One_Day")
  
  cat(" - Plots saved successfully for Full Period, Month, Week, and Day subsets.\n")
}