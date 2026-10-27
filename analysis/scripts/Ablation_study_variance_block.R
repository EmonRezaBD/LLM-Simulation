# ==================================================
# Ablation Study - Variance Block
# CHI 2027 Synthetic Audience Analysis
# ==================================================
#
# Purpose:
# Examine how stable fidelity metrics are when the
# same synthetic-audience configuration is repeated.
#
# P0 contains five independent replications.


library(dplyr)


# --------------------------------------------------
# Step 1: Define variance-block cell
# --------------------------------------------------

p0_cell <-
  "P0__flash35__behavioral-short__t1.0__variance-block"


p0_results_dir <- file.path(
  "results",
  p0_cell
)


# --------------------------------------------------
# Step 2: Check all existing P0 result files
# --------------------------------------------------

p0_files <- list.files(
  p0_results_dir,
  recursive = TRUE,
  full.names = TRUE
)

p0_files

# --------------------------------------------------
# Step 3: Inspect RQ1 replication-level results
# --------------------------------------------------

p0_rq1_dir <- file.path(
  p0_results_dir,
  "rq1Result"
)


w1_rep <- read.csv(
  file.path(
    p0_rq1_dir,
    "w1_by_rep.csv"
  ),
  check.names = FALSE
)


mae_rep <- read.csv(
  file.path(
    p0_rq1_dir,
    "mae_by_rep.csv"
  ),
  check.names = FALSE
)


behavior_rep <- read.csv(
  file.path(
    p0_rq1_dir,
    "behavior_by_rep.csv"
  ),
  check.names = FALSE
)


cat("\n===== W1 =====\n")
print(w1_rep)
names(w1_rep)


cat("\n===== MAE =====\n")
print(mae_rep)
names(mae_rep)


cat("\n===== BEHAVIOR =====\n")
print(behavior_rep)
names(behavior_rep)

# --------------------------------------------------
# Step 4: Look for replication-level RQ2/RQ3 files
# --------------------------------------------------

list.files(
  p0_results_dir,
  recursive = TRUE
)

rq3_status <- read.csv(
  "results/RQ3_run_status.csv",
  check.names = FALSE
)

p0_rq3_status <- rq3_status %>%
  filter(
    Cell == p0_cell
  )

p0_rq3_status

# --------------------------------------------------
# Step 5: Summarize RQ3 stability
# --------------------------------------------------

p0_rq3_summary <- data.frame(
  
  Total_Reps =
    nrow(p0_rq3_status),
  
  Converged_Reps =
    sum(p0_rq3_status$Converged),
  
  Proper_SEM_Reps =
    sum(p0_rq3_status$Proper_Solution),
  
  Heywood_Reps =
    sum(
      p0_rq3_status$Heywood_Case,
      na.rm = TRUE
    ),
  
  Perfect_Correlation_Reps =
    sum(
      p0_rq3_status$Perfect_Correlation,
      na.rm = TRUE
    )
)

p0_rq3_summary

w1_rep
mae_rep
behavior_rep


# --------------------------------------------------
# Step 6: Calculate mean W1 and MAE for each rep
# --------------------------------------------------

p0_w1_by_rep <- w1_rep %>%
  group_by(Rep) %>%
  summarise(
    Mean_W1 = mean(W1),
    .groups = "drop"
  )


p0_mae_by_rep <- mae_rep %>%
  group_by(Rep) %>%
  summarise(
    Mean_MAE = mean(MAE),
    .groups = "drop"
  )


p0_rep_summary <- p0_w1_by_rep %>%
  
  left_join(
    p0_mae_by_rep,
    by = "Rep"
  ) %>%
  
  left_join(
    behavior_rep %>%
      select(
        Rep,
        Synthetic_Block_Rate,
        Block_Rate_Difference,
        Exact_Agreement
      ),
    by = "Rep"
  )


p0_rep_summary

# --------------------------------------------------
# Step 7: Summarize stability across five reps
# --------------------------------------------------

p0_stability_summary <- data.frame(
  
  Metric = c(
    "Mean W1",
    "Mean MAE",
    "Synthetic Block Rate",
    "Block Rate Difference",
    "Exact Agreement"
  ),
  
  Mean = c(
    mean(p0_rep_summary$Mean_W1),
    mean(p0_rep_summary$Mean_MAE),
    mean(p0_rep_summary$Synthetic_Block_Rate),
    mean(p0_rep_summary$Block_Rate_Difference),
    mean(p0_rep_summary$Exact_Agreement)
  ),
  
  SD = c(
    sd(p0_rep_summary$Mean_W1),
    sd(p0_rep_summary$Mean_MAE),
    sd(p0_rep_summary$Synthetic_Block_Rate),
    sd(p0_rep_summary$Block_Rate_Difference),
    sd(p0_rep_summary$Exact_Agreement)
  ),
  
  Min = c(
    min(p0_rep_summary$Mean_W1),
    min(p0_rep_summary$Mean_MAE),
    min(p0_rep_summary$Synthetic_Block_Rate),
    min(p0_rep_summary$Block_Rate_Difference),
    min(p0_rep_summary$Exact_Agreement)
  ),
  
  Max = c(
    max(p0_rep_summary$Mean_W1),
    max(p0_rep_summary$Mean_MAE),
    max(p0_rep_summary$Synthetic_Block_Rate),
    max(p0_rep_summary$Block_Rate_Difference),
    max(p0_rep_summary$Exact_Agreement)
  )
) %>%
  
  mutate(
    across(
      where(is.numeric),
      ~ round(.x, 3)
    )
  )


p0_stability_summary

# --------------------------------------------------
# Step 8: Inspect available P0 RQ2 files
# --------------------------------------------------

p0_rq2_dir <- file.path(
  "results",
  p0_cell,
  "rq2Result"
)

list.files(
  p0_rq2_dir,
  recursive = TRUE,
  full.names = TRUE
)

# --------------------------------------------------
# Step 9: Load P0 RQ2 replication-level results
# --------------------------------------------------

p0_rq2_effects <- read.csv(
  file.path(
    p0_rq2_dir,
    "rq2_effects_by_rep.csv"
  ),
  check.names = FALSE
)

p0_rq2_block <- read.csv(
  file.path(
    p0_rq2_dir,
    "rq2_block_by_rep.csv"
  ),
  check.names = FALSE
)


cat("\n===== RQ2 CONTINUOUS EFFECTS =====\n")
print(
  p0_rq2_effects,
  row.names = FALSE
)

names(p0_rq2_effects)


cat("\n===== RQ2 BLOCK EFFECT =====\n")
print(
  p0_rq2_block,
  row.names = FALSE
)

names(p0_rq2_block)

# --------------------------------------------------
# Step 10: Summarize RQ2 stability across five reps
# --------------------------------------------------

# Continuous outcomes:
# summarize Cohen's d across replications.

p0_rq2_continuous_summary <- p0_rq2_effects %>%
  
  group_by(Outcome) %>%
  
  summarise(
    
    Mean_Effect = mean(Effect),
    
    SD_Effect = sd(Effect),
    
    Min_Effect = min(Effect),
    
    Max_Effect = max(Effect),
    
    Significant_Reps =
      sum(Significant_05 == "Yes"),
    
    Total_Reps = n(),
    
    .groups = "drop"
  ) %>%
  
  mutate(
    across(
      where(is.numeric),
      ~ round(.x, 3)
    )
  )


p0_rq2_continuous_summary


# Block Decision:
# summarize risk difference across replications.

p0_rq2_block_summary <- p0_rq2_block %>%
  
  summarise(
    
    Outcome = "Block Decision",
    
    Mean_Effect = mean(Effect),
    
    SD_Effect = sd(Effect),
    
    Min_Effect = min(Effect),
    
    Max_Effect = max(Effect),
    
    Significant_Reps =
      sum(Significant_05 == "Yes"),
    
    Total_Reps = n()
  ) %>%
  
  mutate(
    across(
      where(is.numeric),
      ~ round(.x, 3)
    )
  )


p0_rq2_block_summary

p0_rq2_continuous_summary


