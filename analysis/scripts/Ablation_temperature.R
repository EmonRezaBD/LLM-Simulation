# ==================================================
# Ablation Study - Temperature
# CHI 2027 Synthetic Audience Analysis
# ==================================================
#
# Purpose:
# Examine how sampling temperature affects
# synthetic-audience fidelity.
#
# Conditions:
# 1. Temperature 0.0
# 2. Temperature 0.7
# 3. Temperature 1.0


library(dplyr)


# --------------------------------------------------
# Step 1: Define temperature conditions
# --------------------------------------------------

temperature_map <- data.frame(
  
  Temperature = c(
    "T = 0.0",
    "T = 0.7",
    "T = 1.0"
  ),
  
  Cell = c(
    "A3__flash36__behavioral-short__t0.0",
    "A4__flash36__behavioral-short__t0.7",
    "M1__flash36__behavioral-short__t1.0"
  ),
  
  stringsAsFactors = FALSE
)


temperature_map


# --------------------------------------------------
# Step 2: Load RQ1 results
# --------------------------------------------------

temperature_rq1_raw <- bind_rows(
  
  lapply(
    
    temperature_map$Cell,
    
    function(cell_id) {
      
      file_path <- file.path(
        "results",
        cell_id,
        "rq1Result",
        "rq1_summary.csv"
      )
      
      
      if (!file.exists(file_path)) {
        
        stop(
          paste(
            "Missing RQ1 result:",
            file_path
          )
        )
      }
      
      
      x <- read.csv(
        file_path,
        check.names = FALSE
      )
      
      
      x$Cell <- cell_id
      
      x
    }
  )
)


# --------------------------------------------------
# Step 3: Keep headline RQ1 metrics
# --------------------------------------------------

temperature_rq1 <- temperature_map %>%
  
  left_join(
    
    temperature_rq1_raw %>%
      select(
        Cell,
        Mean_W1,
        Block_Rate_Difference,
        Mean_MAE,
        Exact_Agreement
      ),
    
    by = "Cell"
  ) %>%
  
  mutate(
    across(
      where(is.numeric),
      ~ round(.x, 3)
    )
  )


cat("\n===== TEMPERATURE ABLATION: RQ1 =====\n")

print(
  as_tibble(temperature_rq1),
  n = Inf,
  width = Inf
)

# --------------------------------------------------
# Step 4: Load RQ2 results
# --------------------------------------------------

rq2_master <- read.csv(
  "results/RQ2_master_comparison.csv",
  check.names = FALSE
)


temperature_rq2_raw <- rq2_master %>%
  filter(
    Cell %in% temperature_map$Cell
  )


# --------------------------------------------------
# Step 5: Summarize RQ2 by temperature
# --------------------------------------------------

temperature_rq2_summary <- temperature_rq2_raw %>%
  
  group_by(Cell) %>%
  
  summarise(
    
    Direction_Matches =
      sum(
        Direction_Match,
        na.rm = TRUE
      ),
    
    Mean_Abs_d_Error =
      mean(
        Absolute_Difference[
          Outcome != "Block Decision"
        ],
        na.rm = TRUE
      ),
    
    Block_Effect_Error =
      Absolute_Difference[
        Outcome == "Block Decision"
      ][1],
    
    Significance_Match =
      mean(
        Significance_Match_Rate,
        na.rm = TRUE
      ),
    
    Saturated_Block_Reps =
      Saturated_Reps[
        Outcome == "Block Decision"
      ][1],
    
    .groups = "drop"
  )


temperature_rq2_summary <- temperature_map %>%
  
  left_join(
    temperature_rq2_summary,
    by = "Cell"
  ) %>%
  
  mutate(
    across(
      where(is.numeric),
      ~ round(.x, 3)
    )
  )


cat("\n===== TEMPERATURE ABLATION: RQ2 =====\n")

print(
  as_tibble(temperature_rq2_summary),
  n = Inf,
  width = Inf
)

# --------------------------------------------------
# Step 6: Inspect RQ3 temperature-ablation results
# --------------------------------------------------

rq3_summary <- read.csv(
  "results/RQ3_final_summary.csv",
  check.names = FALSE
)


temperature_rq3 <- rq3_summary %>%
  
  filter(
    Cell %in% temperature_map$Cell
  )


temperature_rq3 <- temperature_map %>%
  
  left_join(
    temperature_rq3,
    by = "Cell"
  )


cat("\n===== TEMPERATURE ABLATION: RQ3 =====\n")

print(
  as_tibble(temperature_rq3),
  n = Inf,
  width = Inf
)



