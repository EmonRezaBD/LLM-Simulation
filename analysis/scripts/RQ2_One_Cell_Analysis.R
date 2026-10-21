# ==================================================
# RQ2 One Cell Analysis
# CHI 2027 Synthetic Audience Analysis
# ==================================================

# Purpose:
# Analyze experimental fidelity for one synthetic
# model-grounding cell.
#
# For each replication, calculate:
#
# 1. Trust Confirmation      -> Cohen's d
# 2. Satisfaction            -> Cohen's d
# 3. Continuance Intention   -> Cohen's d
# 4. Block Decision          -> Risk Difference
#
# All effects are defined as:
#
# HighAd - LowAd
#
# Each replication is analyzed separately.
# We do NOT pool replications together.
#
# Afterward, we will summarize the cell using
# the mean effect and SD across replications.


# --------------------------------------------------
# Step 1: Load packages
# --------------------------------------------------

library(readr)
library(dplyr)


# --------------------------------------------------
# Step 2: Load fixed human RQ2 benchmark
# --------------------------------------------------

human_benchmark <- read.csv(
  "results/RQ2_human_benchmark.csv"
)

human_benchmark

# --------------------------------------------------
# Step 3: Select one synthetic cell
# --------------------------------------------------

cell_id <- "M1__flash36__demographic__t1.0"

cell_file <- paste0(
  "data/processed/",
  cell_id,
  ".csv"
)

cell_file

# --------------------------------------------------
# Step 4: Load processed synthetic cell
# --------------------------------------------------

synthetic_cell <- read.csv(
  cell_file
)

# Check dimensions
dim(synthetic_cell)


# --------------------------------------------------
# Step 5: Inspect replication structure
# --------------------------------------------------

# See available columns
names(synthetic_cell)


# Check how many rows belong to each replication
table(synthetic_cell$rep)


# Check experimental condition counts within each rep
table(
  synthetic_cell$rep,
  synthetic_cell$cond
)
dim(synthetic_cell)

table(synthetic_cell$rep)

table(
  synthetic_cell$rep,
  synthetic_cell$cond
)
# --------------------------------------------------
# Step 6: Verify RQ2 outcome variables
# --------------------------------------------------

# These variables should already exist in the
# processed synthetic cell from the RQ1 preparation.

rq2_variables <- c(
  "TrustConfirmation",
  "SatisfactionScore",
  "ContinuanceIntention",
  "BlockDecision"
)

rq2_variables %in% names(synthetic_cell)

# --------------------------------------------------
# Step 7: Check outcome means by rep and condition
# --------------------------------------------------

synthetic_condition_means <- synthetic_cell %>%
  group_by(rep, cond) %>%
  summarise(
    TrustConfirmation = mean(TrustConfirmation),
    Satisfaction = mean(SatisfactionScore),
    ContinuanceIntention = mean(ContinuanceIntention),
    BlockDecision = mean(BlockDecision),
    .groups = "drop"
  )

synthetic_condition_means

rq2_variables %in% names(synthetic_cell)

synthetic_condition_means

# --------------------------------------------------
# Step 8: Create function to calculate Cohen's d
# --------------------------------------------------

# This function calculates Cohen's d for one outcome
# within one replication.
#
# The experimental effect is always defined as:
#
# high_cond - low_cond
#
# We explicitly convert cond to a factor so that
# effectsize correctly recognizes the grouping variable.

calculate_d <- function(data, outcome) {
  
  # Create a temporary data frame containing
  # only the outcome and experimental condition.
  temp_data <- data.frame(
    value = data[[outcome]],
    cond = factor(
      data$cond,
      levels = c(
        "high_cond",
        "low_cond"
      )
    )
  )
  
  
  # Calculate Cohen's d and its 95% confidence interval.
  result <- effectsize::cohens_d(
    value ~ cond,
    data = temp_data,
    pooled_sd = TRUE,
    ci = 0.95
  )
  
  
  # Convert the result to a regular data frame
  # so we can easily extract d and CI values later.
  as.data.frame(result)
}

# --------------------------------------------------
# Step 9: Calculate Cohen's d for all replications
# --------------------------------------------------

# Function to calculate Cohen's d for one outcome
# within one replication.
#
# Effect direction is always:
# high_cond - low_cond

# --------------------------------------------------
# Function: Calculate Cohen's d for one outcome
# --------------------------------------------------

calculate_d <- function(data, outcome) {
  
  temp_data <- data.frame(
    value = data[[outcome]],
    cond = factor(
      data$cond,
      levels = c("high_cond", "low_cond")
    )
  )
  
  result <- effectsize::cohens_d(
    value ~ cond,
    data = temp_data,
    pooled_sd = TRUE,
    ci = 0.95,
    verbose = FALSE
  )
  
  as.data.frame(result)
}
# --------------------------------------------------
# Step 10: Analyze all three replications
# --------------------------------------------------

rep_names <- unique(synthetic_cell$rep)

rq2_rep_results <- data.frame()


for (rep_name in rep_names) {
  
  # Select one replication
  rep_data <- synthetic_cell %>%
    filter(rep == rep_name)
  
  
  # Calculate Cohen's d for each continuous outcome
  d_trust <- calculate_d(
    rep_data,
    "TrustConfirmation"
  )
  
  d_satisfaction <- calculate_d(
    rep_data,
    "SatisfactionScore"
  )
  
  d_continuance <- calculate_d(
    rep_data,
    "ContinuanceIntention"
  )
  
  
  # Combine results for this replication
  rep_results <- data.frame(
    
    rep = rep_name,
    
    Outcome = c(
      "Trust Confirmation",
      "Satisfaction",
      "Continuance Intention"
    ),
    
    Effect = c(
      d_trust$Cohens_d,
      d_satisfaction$Cohens_d,
      d_continuance$Cohens_d
    ),
    
    CI_Lower = c(
      d_trust$CI_low,
      d_satisfaction$CI_low,
      d_continuance$CI_low
    ),
    
    CI_Upper = c(
      d_trust$CI_high,
      d_satisfaction$CI_high,
      d_continuance$CI_high
    )
  )
  
  
  rq2_rep_results <- rbind(
    rq2_rep_results,
    rep_results
  )
}


rq2_rep_results

# --------------------------------------------------
# Step 11: Summarize effects across replications
# --------------------------------------------------

# For each outcome, calculate:
# 1. Mean synthetic effect across reps
# 2. SD across reps
# 3. Number of replications

rq2_cell_summary <- rq2_rep_results %>%
  group_by(Outcome) %>%
  summarise(
    Mean_Effect = mean(Effect),
    SD_Effect = sd(Effect),
    N_Reps = n(),
    .groups = "drop"
  )

rq2_cell_summary

# --------------------------------------------------
# Step 12: Calculate Block Decision risk difference
# --------------------------------------------------

# Risk difference is calculated separately for each
# replication as:
#
# blocking rate in high_cond
# minus
# blocking rate in low_cond

block_rep_results <- synthetic_cell %>%
  group_by(rep) %>%
  summarise(
    
    High_Block_Rate = mean(
      BlockDecision[cond == "high_cond"]
    ),
    
    Low_Block_Rate = mean(
      BlockDecision[cond == "low_cond"]
    ),
    
    Risk_Difference =
      High_Block_Rate - Low_Block_Rate,
    
    .groups = "drop"
  )

block_rep_results

# --------------------------------------------------
# Step 13: Summarize Block Decision across reps
# --------------------------------------------------

block_cell_summary <- block_rep_results %>%
  summarise(
    Mean_Effect = mean(Risk_Difference),
    SD_Effect = sd(Risk_Difference),
    N_Reps = n()
  )

block_cell_summary


# --------------------------------------------------
# Step 14: Combine all four RQ2 outcomes
# --------------------------------------------------

# Add Block Decision to the continuous-outcome summary.

block_row <- data.frame(
  Outcome = "Block Decision",
  Mean_Effect = block_cell_summary$Mean_Effect,
  SD_Effect = block_cell_summary$SD_Effect,
  N_Reps = block_cell_summary$N_Reps
)


rq2_full_cell_summary <- bind_rows(
  rq2_cell_summary,
  block_row
)

rq2_full_cell_summary

# --------------------------------------------------
# Step 15: Compare cell with human benchmark
# --------------------------------------------------

rq2_final_comparison <- rq2_full_cell_summary %>%
  left_join(
    human_benchmark %>%
      select(
        Outcome,
        Metric,
        Human_Effect = Effect
      ),
    by = "Outcome"
  ) %>%
  mutate(
    
    # Difference between synthetic and human effect
    Effect_Difference =
      Mean_Effect - Human_Effect,
    
    # Absolute distance from the human benchmark
    Absolute_Difference =
      abs(Mean_Effect - Human_Effect),
    
    # Check whether effect direction matches
    Direction_Match =
      sign(Mean_Effect) == sign(Human_Effect)
  )

rq2_final_comparison


# --------------------------------------------------
# Step 16: Determine significance for each replication
# --------------------------------------------------

# An effect is statistically significant at alpha = .05
# when its 95% CI does NOT include zero.

rq2_rep_results <- rq2_rep_results %>%
  mutate(
    Significant_05 = ifelse(
      CI_Lower > 0 | CI_Upper < 0,
      "Yes",
      "No"
    )
  )

rq2_rep_results
# --------------------------------------------------
# Step 17: Summarize significance agreement
# --------------------------------------------------

# The human benchmark says all three continuous
# effects are NOT statistically significant.
#
# We check how many synthetic replications make
# the same significance conclusion.

significance_summary <- rq2_rep_results %>%
  left_join(
    human_benchmark %>%
      select(
        Outcome,
        Human_Significant = Significant_05
      ),
    by = "Outcome"
  ) %>%
  mutate(
    Significance_Match =
      Significant_05 == Human_Significant
  ) %>%
  group_by(Outcome) %>%
  summarise(
    Significant_Reps =
      sum(Significant_05 == "Yes"),
    
    Significance_Match_Reps =
      sum(Significance_Match),
    
    N_Reps = n(),
    
    Significance_Match_Rate =
      mean(Significance_Match),
    
    .groups = "drop"
  )

significance_summary

# --------------------------------------------------
# Step 18: Add Block Decision significance
# --------------------------------------------------

# Both conditions have identical blocking rates
# in every replication (100% vs 100%).
#
# Therefore, there is no experimental effect
# and the block result is not significant.

block_significance_summary <- data.frame(
  Outcome = "Block Decision",
  Significant_Reps = 0,
  Significance_Match_Reps = 3,
  N_Reps = 3,
  Significance_Match_Rate = 1
)

block_significance_summary


# --------------------------------------------------
# Step 19: Combine significance results
# --------------------------------------------------

# Combine significance summaries for all four outcomes.

all_significance_summary <- bind_rows(
  significance_summary,
  block_significance_summary
)


# Add significance information to the main
# human-vs-synthetic comparison table.

rq2_final_comparison <- rq2_final_comparison %>%
  left_join(
    all_significance_summary %>%
      select(
        Outcome,
        Significant_Reps,
        Significance_Match_Reps,
        Significance_Match_Rate
      ),
    by = "Outcome"
  )

rq2_final_comparison

# --------------------------------------------------
# Step 20: Flag saturated Block Decision
# --------------------------------------------------

rq2_final_comparison <- rq2_final_comparison %>%
  mutate(
    Saturated = ifelse(
      Outcome == "Block Decision" &
        all(block_rep_results$High_Block_Rate == 1) &
        all(block_rep_results$Low_Block_Rate == 1),
      "Yes",
      "No"
    )
  )

rq2_final_comparison


# --------------------------------------------------
# Step 21: Save RQ2 results for this cell
# --------------------------------------------------

# Store RQ2 outputs inside a dedicated rq2Result
# folder under the current model-grounding cell.

result_dir <- file.path(
  "results",
  cell_id,
  "rq2Result"
)

dir.create(
  result_dir,
  recursive = TRUE,
  showWarnings = FALSE
)


# Save continuous-outcome results for each replication.

write.csv(
  rq2_rep_results,
  file.path(
    result_dir,
    "rq2_effects_by_rep.csv"
  ),
  row.names = FALSE
)


# Save Block Decision results for each replication.

write.csv(
  block_rep_results,
  file.path(
    result_dir,
    "rq2_block_by_rep.csv"
  ),
  row.names = FALSE
)


# Save the final human-vs-synthetic comparison.

write.csv(
  rq2_final_comparison,
  file.path(
    result_dir,
    "rq2_final_comparison.csv"
  ),
  row.names = FALSE
)


# Verify saved RQ2 files.

list.files(result_dir)