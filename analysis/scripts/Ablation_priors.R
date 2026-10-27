# ==================================================
# Ablation Study - Human Priors
# CHI 2027 Synthetic Audience Analysis
# ==================================================
#
# Purpose:
# Test whether adding matched-human pre-treatment
# information improves synthetic-audience fidelity.
#
# Controlled comparisons:
#
# Behavioral:
#   without priors vs with priors
#
# Demographic:
#   without priors vs with priors


library(dplyr)
library(tidyr)


# --------------------------------------------------
# Step 1: Define prior-ablation cells
# --------------------------------------------------

prior_map <- data.frame(
  
  Grounding = c(
    "Behavioral",
    "Behavioral",
    "Demographic",
    "Demographic"
  ),
  
  Priors = c(
    "Without priors",
    "With priors",
    "Without priors",
    "With priors"
  ),
  
  Cell = c(
    "M1__flash36__behavioral-short__t1.0",
    "P4__flash36__behavioral-short__t1.0__priors",
    "M1__flash36__demographic__t1.0",
    "P4__flash36__demographic__t1.0__priors"
  ),
  
  stringsAsFactors = FALSE
)


prior_map


# --------------------------------------------------
# Step 2: Load RQ1 summaries
# --------------------------------------------------

prior_rq1 <- bind_rows(
  
  lapply(
    
    prior_map$Cell,
    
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
            "Missing RQ1 file:",
            file_path
          )
        )
      }
      
      
      x <- read.csv(
        file_path,
        check.names = FALSE
      )
      
      
      # Use folder name as authoritative ID.
      x$Cell <- cell_id
      
      x
    }
  )
)


# --------------------------------------------------
# Step 3: Keep RQ1 headline metrics
# --------------------------------------------------

prior_rq1 <- prior_map %>%
  
  left_join(
    
    prior_rq1 %>%
      select(
        Cell,
        Mean_W1,
        Block_Rate_Difference,
        Mean_MAE,
        Exact_Agreement
      ),
    
    by = "Cell"
  )


prior_rq1


# --------------------------------------------------
# Step 4: Create with-vs-without comparison
# --------------------------------------------------

prior_rq1_wide <- prior_rq1 %>%
  
  select(
    Grounding,
    Priors,
    Mean_W1,
    Block_Rate_Difference,
    Mean_MAE,
    Exact_Agreement
  ) %>%
  
  pivot_wider(
    names_from = Priors,
    values_from = c(
      Mean_W1,
      Block_Rate_Difference,
      Mean_MAE,
      Exact_Agreement
    )
  )


prior_rq1_wide


# --------------------------------------------------
# Step 5: Calculate change after adding priors
# --------------------------------------------------
#
# Interpretation:
#
# W1:
#   negative change = improvement
#
# Block-rate difference:
#   negative change = improvement
#
# MAE:
#   negative change = improvement
#
# Exact agreement:
#   positive change = improvement


prior_rq1_change <- prior_rq1_wide %>%
  
  transmute(
    
    Grounding,
    
    W1_Without =
      `Mean_W1_Without priors`,
    
    W1_With =
      `Mean_W1_With priors`,
    
    W1_Change =
      `Mean_W1_With priors` -
      `Mean_W1_Without priors`,
    
    
    BlockDiff_Without =
      `Block_Rate_Difference_Without priors`,
    
    BlockDiff_With =
      `Block_Rate_Difference_With priors`,
    
    BlockDiff_Change =
      `Block_Rate_Difference_With priors` -
      `Block_Rate_Difference_Without priors`,
    
    
    MAE_Without =
      `Mean_MAE_Without priors`,
    
    MAE_With =
      `Mean_MAE_With priors`,
    
    MAE_Change =
      `Mean_MAE_With priors` -
      `Mean_MAE_Without priors`,
    
    
    Exact_Without =
      `Exact_Agreement_Without priors`,
    
    Exact_With =
      `Exact_Agreement_With priors`,
    
    Exact_Change =
      `Exact_Agreement_With priors` -
      `Exact_Agreement_Without priors`
  ) %>%
  
  mutate(
    across(
      where(is.numeric),
      ~ round(.x, 3)
    )
  )


cat("\n===== RQ1 PRIOR ABLATION =====\n")

print(
  prior_rq1_change,
  width = Inf
)


# --------------------------------------------------
# Step 6: Inspect RQ2 prior-ablation results
# --------------------------------------------------

rq2_master <- read.csv(
  "results/RQ2_master_comparison.csv",
  check.names = FALSE
)


prior_rq2_raw <- rq2_master %>%
  filter(
    Cell %in% prior_map$Cell
  )


cat("\n===== RQ2 PRIOR ABLATION RAW RESULTS =====\n")

print(
  as_tibble(prior_rq2_raw),
  n = Inf,
  width = Inf
)


cat("\n===== RQ2 COLUMN NAMES =====\n")

names(prior_rq2_raw)

# --------------------------------------------------
# Step 7: Summarize RQ2 fidelity by cell
# --------------------------------------------------

prior_rq2_summary <- prior_rq2_raw %>%
  
  group_by(Cell) %>%
  
  summarise(
    
    # Number of four outcomes whose effect
    # direction matches the human effect.
    Direction_Matches =
      sum(
        Direction_Match,
        na.rm = TRUE
      ),
    
    # Mean absolute Cohen's d error across
    # the three continuous outcomes.
    Mean_Abs_d_Error =
      mean(
        Absolute_Difference[
          Outcome != "Block Decision"
        ],
        na.rm = TRUE
      ),
    
    # Absolute error in Block Decision
    # risk difference.
    Block_Effect_Error =
      Absolute_Difference[
        Outcome == "Block Decision"
      ][1],
    
    # Average agreement with the human
    # significance conclusion.
    Significance_Match =
      mean(
        Significance_Match_Rate,
        na.rm = TRUE
      ),
    
    # Number of saturated Block Decision reps.
    Saturated_Block_Reps =
      Saturated_Reps[
        Outcome == "Block Decision"
      ][1],
    
    .groups = "drop"
  )


# Add grounding and prior labels.

prior_rq2_summary <- prior_map %>%
  left_join(
    prior_rq2_summary,
    by = "Cell"
  )


cat("\n===== RQ2 SUMMARY =====\n")

print(
  prior_rq2_summary,
  width = Inf
)


# --------------------------------------------------
# Step 8: Create with-vs-without prior comparison
# --------------------------------------------------

prior_rq2_wide <- prior_rq2_summary %>%
  
  select(
    Grounding,
    Priors,
    Direction_Matches,
    Mean_Abs_d_Error,
    Block_Effect_Error,
    Significance_Match,
    Saturated_Block_Reps
  ) %>%
  
  pivot_wider(
    names_from = Priors,
    values_from = c(
      Direction_Matches,
      Mean_Abs_d_Error,
      Block_Effect_Error,
      Significance_Match,
      Saturated_Block_Reps
    )
  )


# --------------------------------------------------
# Step 9: Calculate change after adding priors
# --------------------------------------------------

prior_rq2_change <- prior_rq2_wide %>%
  
  transmute(
    
    Grounding,
    
    Direction_Without =
      `Direction_Matches_Without priors`,
    
    Direction_With =
      `Direction_Matches_With priors`,
    
    Direction_Change =
      `Direction_Matches_With priors` -
      `Direction_Matches_Without priors`,
    
    
    dError_Without =
      `Mean_Abs_d_Error_Without priors`,
    
    dError_With =
      `Mean_Abs_d_Error_With priors`,
    
    dError_Change =
      `Mean_Abs_d_Error_With priors` -
      `Mean_Abs_d_Error_Without priors`,
    
    
    BlockError_Without =
      `Block_Effect_Error_Without priors`,
    
    BlockError_With =
      `Block_Effect_Error_With priors`,
    
    BlockError_Change =
      `Block_Effect_Error_With priors` -
      `Block_Effect_Error_Without priors`,
    
    
    SigMatch_Without =
      `Significance_Match_Without priors`,
    
    SigMatch_With =
      `Significance_Match_With priors`,
    
    SigMatch_Change =
      `Significance_Match_With priors` -
      `Significance_Match_Without priors`,
    
    
    Saturated_Without =
      `Saturated_Block_Reps_Without priors`,
    
    Saturated_With =
      `Saturated_Block_Reps_With priors`
    
  ) %>%
  
  mutate(
    across(
      where(is.numeric),
      ~ round(.x, 3)
    )
  )


cat("\n===== RQ2 PRIOR ABLATION =====\n")

print(
  as_tibble(prior_rq2_summary),
  n = Inf,
  width = Inf
)

# --------------------------------------------------
# Step 10: Inspect RQ3 prior-ablation results
# --------------------------------------------------

rq3_summary <- read.csv(
  "results/RQ3_final_summary.csv",
  check.names = FALSE
)


prior_rq3 <- rq3_summary %>%
  filter(
    Cell %in% prior_map$Cell
  )


prior_rq3 <- prior_map %>%
  left_join(
    prior_rq3,
    by = "Cell"
  )


cat("\n===== RQ3 PRIOR ABLATION =====\n")

print(
  as_tibble(prior_rq3),
  n = Inf,
  width = Inf
)








