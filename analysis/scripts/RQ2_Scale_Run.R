# ==================================================
# RQ2 Scale Run
# CHI 2027 Synthetic Audience Analysis
# ==================================================

# Purpose:
# Run RQ2 Experimental Fidelity analysis across
# all processed synthetic model-grounding cells.
#
# Human data are the fixed reference.
#
# For every synthetic cell:
#
# 1. Analyze each replication separately.
#
# 2. Calculate Cohen's d for:
#    - Trust Confirmation
#    - Satisfaction
#    - Continuance Intention
#
# 3. Calculate Risk Difference for:
#    - Block Decision
#
# 4. Summarize the synthetic effects across reps
#    using mean effect and SD.
#
# 5. Compare synthetic effects with the fixed
#    human benchmark on:
#    - Direction
#    - Magnitude
#    - Statistical significance
#
# 6. Save results under:
#
#    results/<cell_id>/rq2Result/
#
# Replications are NEVER pooled as additional
# independent participants.


# --------------------------------------------------
# Step 1: Load packages
# --------------------------------------------------

library(dplyr)
library(effectsize)


# --------------------------------------------------
# Step 2: Load fixed human RQ2 benchmark
# --------------------------------------------------

# This benchmark was calculated once from the
# N = 130 human participants.

human_benchmark <- read.csv(
  "results/RQ2_human_benchmark.csv"
)

human_benchmark

# --------------------------------------------------
# Step 3: Find all processed synthetic cells
# --------------------------------------------------

# Each processed CSV represents one complete
# synthetic model-grounding cell.
#
# Replications are distinguished by the "rep" column
# inside each processed file.

processed_files <- list.files(
  "data/processed",
  pattern = "\\.csv$",
  full.names = TRUE
)


# Extract cell IDs from the filenames.

cell_ids <- tools::file_path_sans_ext(
  basename(processed_files)
)


# Check which cells were found.

cell_ids


# Check total number of cells.

length(cell_ids)

# --------------------------------------------------
# Step 4: Function to calculate Cohen's d
# --------------------------------------------------

# This function calculates the experimental effect
# for one continuous outcome within one replication.
#
# Effect direction is always:
#
# high_cond - low_cond
#
# Negative d:
# high_cond has a lower mean than low_cond.
#
# Positive d:
# high_cond has a higher mean than low_cond.

calculate_d <- function(data, outcome) {
  
  # Create a small temporary dataset.
  # cond is explicitly converted to a factor.
  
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
  
  # Calculate Cohen's d and 95% CI.
  #
  # verbose = FALSE prevents the non-critical
  # warning we encountered when synthetic responses
  # contain only a few unique values.
  
  result <- effectsize::cohens_d(
    value ~ cond,
    data = temp_data,
    pooled_sd = TRUE,
    ci = 0.95,
    verbose = FALSE
  )
  
  
  # Return a normal data frame so that
  # d and CI values can easily be extracted.
  
  as.data.frame(result)
}

# --------------------------------------------------
# Step 5: Function to analyze one complete RQ2 cell
# --------------------------------------------------

# This function:
#
# 1. Loads one processed synthetic cell.
# 2. Analyzes every replication separately.
# 3. Calculates Cohen's d for the three
#    continuous RQ2 outcomes.
# 4. Calculates risk difference for Block Decision.
# 5. Summarizes mean effect and SD across reps.
# 6. Compares the synthetic cell with the
#    fixed human benchmark.
#
# The function RETURNS the results.
# It does not save anything yet.

analyze_one_cell <- function(cell_id) {
  
  # ----------------------------------------------
  # Load processed cell
  # ----------------------------------------------
  
  processed_file <- file.path(
    "data",
    "processed",
    paste0(cell_id, ".csv")
  )
  
  if (!file.exists(processed_file)) {
    stop(
      paste(
        "Processed file not found:",
        cell_id
      )
    )
  }
  
  synthetic_cell <- read.csv(
    processed_file,
    check.names = FALSE
  )
  
  
  # ----------------------------------------------
  # Check required RQ2 variables
  # ----------------------------------------------
  
  required_vars <- c(
    "rep",
    "cond",
    "TrustConfirmation",
    "SatisfactionScore",
    "ContinuanceIntention",
    "BlockDecision"
  )
  
  if (!all(required_vars %in% names(synthetic_cell))) {
    stop(
      paste(
        "Required RQ2 variables missing in:",
        cell_id
      )
    )
  }
  
  
  # Find available replications.
  rep_names <- unique(
    synthetic_cell$rep
  )
  
  
  # ----------------------------------------------
  # Continuous outcomes: Cohen's d by rep
  # ----------------------------------------------
  
  rq2_rep_results <- do.call(
    rbind,
    lapply(
      rep_names,
      function(rep_name) {
        
        rep_data <- synthetic_cell %>%
          filter(rep == rep_name)
        
        
        # Calculate Cohen's d.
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
        
        
        # Combine the three outcomes.
        rep_results <- data.frame(
          
          Cell = cell_id,
          
          rep = rep_name,
          
          Outcome = c(
            "Trust Confirmation",
            "Satisfaction",
            "Continuance Intention"
          ),
          
          Metric = "Cohen's d",
          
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
        
        
        # Determine significance from the 95% CI.
        #
        # If zero is outside the CI:
        # significant at alpha = .05.
        
        rep_results$Significant_05 <- ifelse(
          rep_results$CI_Lower > 0 |
            rep_results$CI_Upper < 0,
          "Yes",
          "No"
        )
        
        
        return(rep_results)
      }
    )
  )
  
  rownames(rq2_rep_results) <- NULL
  
  
  # ----------------------------------------------
  # Summarize continuous effects across reps
  # ----------------------------------------------
  
  continuous_summary <- rq2_rep_results %>%
    group_by(Outcome, Metric) %>%
    summarise(
      Mean_Effect = mean(Effect),
      SD_Effect = sd(Effect),
      N_Reps = n(),
      .groups = "drop"
    )
  
  
  # ----------------------------------------------
  # Block Decision: Risk Difference by rep
  # ----------------------------------------------
  
  block_rep_results <- do.call(
    rbind,
    lapply(
      rep_names,
      function(rep_name) {
        
        rep_data <- synthetic_cell %>%
          filter(rep == rep_name)
        
        
        high_values <- rep_data$BlockDecision[
          rep_data$cond == "high_cond"
        ]
        
        low_values <- rep_data$BlockDecision[
          rep_data$cond == "low_cond"
        ]
        
        
        high_rate <- mean(high_values)
        low_rate <- mean(low_values)
        
        risk_difference <-
          high_rate - low_rate
        
        
        # Check whether everyone gave exactly
        # the same Block Decision in this rep.
        
        saturated <- length(
          unique(
            c(
              high_values,
              low_values
            )
          )
        ) == 1
        
        
        # If completely saturated, there is no
        # observed between-condition variation.
        #
        # Otherwise, use a two-proportion test.
        
        if (saturated) {
          
          ci_lower <- NA_real_
          ci_upper <- NA_real_
          p_value <- 1
          significant <- "No"
          
        } else {
          
          block_test <- suppressWarnings(
            prop.test(
              x = c(
                sum(high_values == 1),
                sum(low_values == 1)
              ),
              n = c(
                length(high_values),
                length(low_values)
              ),
              alternative = "two.sided",
              conf.level = 0.95
            )
          )
          
          ci_lower <- block_test$conf.int[1]
          ci_upper <- block_test$conf.int[2]
          p_value <- block_test$p.value
          
          significant <- ifelse(
            p_value < 0.05,
            "Yes",
            "No"
          )
        }
        
        
        data.frame(
          
          Cell = cell_id,
          
          rep = rep_name,
          
          Outcome = "Block Decision",
          
          Metric = "Risk Difference",
          
          High_Block_Rate = high_rate,
          
          Low_Block_Rate = low_rate,
          
          Effect = risk_difference,
          
          CI_Lower = ci_lower,
          
          CI_Upper = ci_upper,
          
          P_Value = p_value,
          
          Significant_05 = significant,
          
          Saturated = saturated
        )
      }
    )
  )
  
  rownames(block_rep_results) <- NULL
  
  
  # ----------------------------------------------
  # Summarize Block Decision across reps
  # ----------------------------------------------
  
  block_summary <- data.frame(
    
    Outcome = "Block Decision",
    
    Metric = "Risk Difference",
    
    Mean_Effect = mean(
      block_rep_results$Effect
    ),
    
    SD_Effect = sd(
      block_rep_results$Effect
    ),
    
    N_Reps = nrow(
      block_rep_results
    )
  )
  
  
  # ----------------------------------------------
  # Combine all four outcomes
  # ----------------------------------------------
  
  full_cell_summary <- bind_rows(
    continuous_summary,
    block_summary
  )
  
  
  # ----------------------------------------------
  # Compare with human benchmark
  # ----------------------------------------------
  
  final_comparison <- full_cell_summary %>%
    left_join(
      human_benchmark %>%
        select(
          Outcome,
          Human_Effect = Effect
        ),
      by = "Outcome"
    ) %>%
    mutate(
      
      Effect_Difference =
        Mean_Effect - Human_Effect,
      
      Absolute_Difference =
        abs(
          Mean_Effect - Human_Effect
        ),
      
      Direction_Match =
        sign(Mean_Effect) ==
        sign(Human_Effect)
    )
  
  
  # ----------------------------------------------
  # Continuous significance agreement
  # ----------------------------------------------
  
  continuous_significance <- rq2_rep_results %>%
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
        Significant_05 ==
        Human_Significant
    ) %>%
    group_by(Outcome) %>%
    summarise(
      
      Significant_Reps =
        sum(Significant_05 == "Yes"),
      
      Significance_Match_Reps =
        sum(Significance_Match),
      
      Significance_Match_Rate =
        mean(Significance_Match),
      
      .groups = "drop"
    )
  
  
  # ----------------------------------------------
  # Block significance agreement
  # ----------------------------------------------
  
  human_block_significance <-
    human_benchmark$Significant_05[
      human_benchmark$Outcome ==
        "Block Decision"
    ]
  
  
  block_significance <- data.frame(
    
    Outcome = "Block Decision",
    
    Significant_Reps = sum(
      block_rep_results$Significant_05 ==
        "Yes"
    ),
    
    Significance_Match_Reps = sum(
      block_rep_results$Significant_05 ==
        human_block_significance
    ),
    
    Significance_Match_Rate = mean(
      block_rep_results$Significant_05 ==
        human_block_significance
    )
  )
  
  
  # Combine significance results.
  
  significance_summary <- bind_rows(
    continuous_significance,
    block_significance
  )
  
  
  final_comparison <- final_comparison %>%
    left_join(
      significance_summary,
      by = "Outcome"
    )
  
  
  # Add number of saturated block replications.
  
  final_comparison$Saturated_Reps <- ifelse(
    final_comparison$Outcome ==
      "Block Decision",
    sum(block_rep_results$Saturated),
    0
  )
  
  
  # Add cell identifier.
  
  final_comparison$Cell <- cell_id
  
  
  # ----------------------------------------------
  # Return all useful outputs
  # ----------------------------------------------
  
  return(
    list(
      
      continuous_by_rep =
        rq2_rep_results,
      
      block_by_rep =
        block_rep_results,
      
      final_comparison =
        final_comparison
    )
  )
}

# --------------------------------------------------
# Step 6: Test the scale function on one known cell
# --------------------------------------------------

test_result <- analyze_one_cell(
  "M1__flash36__demographic__t1.0"
)

test_result$continuous_by_rep

test_result$block_by_rep

test_result$final_comparison

# --------------------------------------------------
# Step 7: Run RQ2 across all processed cells
# --------------------------------------------------

# Store results from every cell.
all_cell_results <- list()

# Keep a simple status log so that one problematic
# cell does not stop the entire scale run.
run_status <- data.frame(
  Cell = character(),
  Status = character(),
  Message = character(),
  stringsAsFactors = FALSE
)


for (cell_id in cell_ids) {
  
  cat(
    "\n----------------------------------------",
    "\nRunning RQ2:",
    cell_id,
    "\n----------------------------------------\n"
  )
  
  
  tryCatch({
    
    # Run the verified one-cell analysis.
    cell_result <- analyze_one_cell(
      cell_id
    )
    
    
    # ----------------------------------------------
    # Create rq2Result folder
    # ----------------------------------------------
    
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
    
    
    # ----------------------------------------------
    # Save rep-level continuous effects
    # ----------------------------------------------
    
    write.csv(
      cell_result$continuous_by_rep,
      file.path(
        result_dir,
        "rq2_effects_by_rep.csv"
      ),
      row.names = FALSE
    )
    
    
    # ----------------------------------------------
    # Save rep-level Block Decision effects
    # ----------------------------------------------
    
    write.csv(
      cell_result$block_by_rep,
      file.path(
        result_dir,
        "rq2_block_by_rep.csv"
      ),
      row.names = FALSE
    )
    
    
    # ----------------------------------------------
    # Save final human-vs-synthetic comparison
    # ----------------------------------------------
    
    write.csv(
      cell_result$final_comparison,
      file.path(
        result_dir,
        "rq2_final_comparison.csv"
      ),
      row.names = FALSE
    )
    
    
    # Keep result in memory for the master table.
    all_cell_results[[cell_id]] <-
      cell_result$final_comparison
    
    
    # Record successful run.
    run_status <- rbind(
      run_status,
      data.frame(
        Cell = cell_id,
        Status = "Success",
        Message = ""
      )
    )
    
    
    cat(
      "Completed:",
      cell_id,
      "\n"
    )
    
  },
  
  
  error = function(e) {
    
    # Record failure but continue with next cell.
    run_status <<- rbind(
      run_status,
      data.frame(
        Cell = cell_id,
        Status = "Failed",
        Message = conditionMessage(e)
      )
    )
    
    cat(
      "FAILED:",
      cell_id,
      "\nReason:",
      conditionMessage(e),
      "\n"
    )
  })
  
}


# --------------------------------------------------
# Step 8: Check scale-run status
# --------------------------------------------------

run_status

table(run_status$Status)

# --------------------------------------------------
# Step 9: Create master RQ2 comparison table
# --------------------------------------------------

# Combine the final comparison table from every
# successfully analyzed cell into one dataset.

rq2_master_comparison <- bind_rows(
  all_cell_results
)


# Put Cell first for easier reading.

rq2_master_comparison <- rq2_master_comparison %>%
  select(
    Cell,
    everything()
  )


# Inspect dimensions.
dim(rq2_master_comparison)


# Check number of results per outcome.
table(
  rq2_master_comparison$Outcome
)


# Inspect the master table.
rq2_master_comparison

# --------------------------------------------------
# Step 10: Save master RQ2 results
# --------------------------------------------------

write.csv(
  rq2_master_comparison,
  "results/RQ2_master_comparison.csv",
  row.names = FALSE
)


# Save the run-status log as well.

write.csv(
  run_status,
  "results/RQ2_run_status.csv",
  row.names = FALSE
)


# Verify files were created.

file.exists(
  "results/RQ2_master_comparison.csv"
)

file.exists(
  "results/RQ2_run_status.csv"
)



dim(rq2_master_comparison)

table(rq2_master_comparison$Outcome)

# --------------------------------------------------
# Step 11: Separate main matrix from supplementary runs
# --------------------------------------------------

# Main experimental cells begin with:
# M1, M2, or M3.
#
# A-cells and P-cells are supplementary analyses
# and should not be mixed into the main RQ2 result.

rq2_main_matrix <- rq2_master_comparison %>%
  filter(
    grepl("^M[123]__", Cell)
  )


rq2_supplementary <- rq2_master_comparison %>%
  filter(
    !grepl("^M[123]__", Cell)
  )


# Check dimensions.

dim(rq2_main_matrix)

dim(rq2_supplementary)


# Check number of unique cells.

length(
  unique(rq2_main_matrix$Cell)
)

length(
  unique(rq2_supplementary$Cell)
)

# --------------------------------------------------
# Step 12: Create simple RQ2 summary for main cells
# --------------------------------------------------

rq2_main_cell_summary <- rq2_main_matrix %>%
  group_by(Cell) %>%
  summarise(
    
    # Number of the four outcomes whose effect
    # direction matches the human effect.
    Direction_Match_Count =
      sum(Direction_Match),
    
    Direction_Match_Rate =
      mean(Direction_Match),
    
    
    # Magnitude fidelity for the three continuous
    # outcomes only.
    #
    # We keep Block Decision separate because
    # Risk Difference and Cohen's d are not
    # directly comparable scales.
    Mean_Absolute_Difference_d =
      mean(
        Absolute_Difference[
          Metric == "Cohen's d"
        ]
      ),
    
    
    # Magnitude difference for Block Decision.
    Block_Absolute_Difference =
      Absolute_Difference[
        Outcome == "Block Decision"
      ],
    
    
    # Across the four outcomes, how often did
    # synthetic reps reach the same significance
    # conclusion as the human data?
    Mean_Significance_Match_Rate =
      mean(Significance_Match_Rate),
    
    
    # Number of saturated Block Decision reps.
    Saturated_Block_Reps =
      max(Saturated_Reps),
    
    N_Reps =
      max(N_Reps),
    
    .groups = "drop"
  )


rq2_main_cell_summary

# --------------------------------------------------
# Step 13: Create readable RQ2 main-cell table
# --------------------------------------------------

rq2_main_readable <- rq2_main_cell_summary %>%
  mutate(
    
    Model = case_when(
      grepl("^M1__", Cell) ~ "Gemini 3.6 Flash",
      grepl("^M2__", Cell) ~ "Gemini 3.5 Flash-Lite",
      grepl("^M3__deepseek", Cell) ~ "DeepSeek V4",
      grepl("^M3__mistral", Cell) ~ "Mistral 24B",
      grepl("^M3__qwen", Cell) ~ "Qwen 30B",
      TRUE ~ "Other"
    ),
    
    Grounding = case_when(
      grepl("behavioral-short", Cell) ~ "Behavioral",
      grepl("demographic", Cell) ~ "Demographic",
      grepl("theory-driven", Cell) ~ "Theory-Driven",
      TRUE ~ "Other"
    )
  ) %>%
  select(
    Model,
    Grounding,
    Direction_Match_Count,
    Direction_Match_Rate,
    Mean_Absolute_Difference_d,
    Block_Absolute_Difference,
    Mean_Significance_Match_Rate,
    Saturated_Block_Reps,
    N_Reps,
    Cell
  )

rq2_main_readable

# --------------------------------------------------
# Step 14: Save main RQ2 summary tables
# --------------------------------------------------

# Save the detailed 15-cell summary.

write.csv(
  rq2_main_cell_summary,
  "results/RQ2_main_cell_summary.csv",
  row.names = FALSE
)


# Save the readable version with model and
# grounding names separated.

write.csv(
  rq2_main_readable,
  "results/RQ2_main_readable.csv",
  row.names = FALSE
)


# Verify the files.

file.exists(
  "results/RQ2_main_cell_summary.csv"
)

file.exists(
  "results/RQ2_main_readable.csv"
)

# --------------------------------------------------
# Step 15: Create compact RQ2 reporting table
# --------------------------------------------------

rq2_reporting_table <- rq2_main_readable %>%
  select(
    Model,
    Grounding,
    Direction_Match_Count,
    Mean_Absolute_Difference_d,
    Block_Absolute_Difference,
    Mean_Significance_Match_Rate,
    Saturated_Block_Reps
  )

rq2_reporting_table

# --------------------------------------------------
# RQ2 mathematical validation
# --------------------------------------------------

rq2_check <- read.csv(
  "results/RQ2_master_comparison.csv",
  check.names = FALSE
)

dim(rq2_check)

names(rq2_check)

# --------------------------------------------------
# Step 1: Check RQ2 mathematical consistency
# --------------------------------------------------

tolerance <- 1e-10


# 1. Effect difference should equal:
#    Mean Effect - Human Effect

rq2_check$Difference_Error <- abs(
  rq2_check$Effect_Difference -
    (
      rq2_check$Mean_Effect -
        rq2_check$Human_Effect
    )
)

sum(
  rq2_check$Difference_Error > tolerance,
  na.rm = TRUE
)


# 2. Absolute difference should equal:
#    abs(Effect Difference)

rq2_check$Absolute_Error <- abs(
  rq2_check$Absolute_Difference -
    abs(rq2_check$Effect_Difference)
)

sum(
  rq2_check$Absolute_Error > tolerance,
  na.rm = TRUE
)


# 3. Standard deviation cannot be negative

sum(
  rq2_check$SD_Effect < 0,
  na.rm = TRUE
)


# 4. Significant reps cannot exceed total reps

sum(
  rq2_check$Significant_Reps >
    rq2_check$N_Reps,
  na.rm = TRUE
)


# 5. Significance-match reps cannot exceed total reps

sum(
  rq2_check$Significance_Match_Reps >
    rq2_check$N_Reps,
  na.rm = TRUE
)


# 6. Significance match rate should equal:
#    Significance_Match_Reps / N_Reps

rq2_check$Significance_Rate_Error <- abs(
  rq2_check$Significance_Match_Rate -
    (
      rq2_check$Significance_Match_Reps /
        rq2_check$N_Reps
    )
)

sum(
  rq2_check$Significance_Rate_Error > tolerance,
  na.rm = TRUE
)


# 7. Risk Difference must remain between -1 and +1

sum(
  rq2_check$Metric == "Risk Difference" &
    abs(rq2_check$Mean_Effect) > 1,
  na.rm = TRUE
)

# Show tiny scientific-notation values.
# These are usually normal floating-point artifacts.

rq2_check[
  abs(rq2_check$Effect_Difference) < 1e-12 &
    rq2_check$Effect_Difference != 0,
  c(
    "Cell",
    "Outcome",
    "Mean_Effect",
    "Human_Effect",
    "Effect_Difference"
  )
]

# --------------------------------------------------
# Step 2: Verify Direction_Match
# --------------------------------------------------

rq2_check$Expected_Direction_Match <-
  sign(rq2_check$Mean_Effect) ==
  sign(rq2_check$Human_Effect)

sum(
  rq2_check$Direction_Match !=
    rq2_check$Expected_Direction_Match,
  na.rm = TRUE
)

# --------------------------------------------------
# Step 3: Verify fixed human benchmark
# --------------------------------------------------

rq2_check %>%
  group_by(
    Outcome,
    Metric
  ) %>%
  summarise(
    Human_Values =
      paste(
        unique(Human_Effect),
        collapse = ", "
      ),
    N_Unique =
      n_distinct(Human_Effect),
    .groups = "drop"
  )

rq2_check %>%
  count(
    Outcome,
    Metric
  )

rq2_check %>%
  count(
    Outcome,
    Metric
  )
# Saturated reps cannot exceed total reps.

sum(
  rq2_check$Saturated_Reps >
    rq2_check$N_Reps,
  na.rm = TRUE
)


rq2_check$Expected_Significance_Match <-
  rq2_check$N_Reps -
  rq2_check$Significant_Reps
sum(
  rq2_check$Significance_Match_Reps !=
    rq2_check$Expected_Significance_Match,
  na.rm = TRUE
)

range(
  rq2_check$Significance_Match_Rate,
  na.rm = TRUE
)

# Saturation should not appear for continuous outcomes.

rq2_check %>%
  filter(
    Outcome != "Block Decision",
    Saturated_Reps > 0
  ) %>%
  select(
    Cell,
    Outcome,
    Saturated_Reps
  )

rq2_check %>%
  filter(
    Outcome == "Block Decision",
    Saturated_Reps > 0
  ) %>%
  select(
    Cell,
    N_Reps,
    Mean_Effect,
    SD_Effect,
    Significant_Reps,
    Significance_Match_Reps,
    Saturated_Reps
  )


# Significance-match arithmetic

rq2_check$Expected_Significance_Match <-
  rq2_check$N_Reps -
  rq2_check$Significant_Reps

sum(
  rq2_check$Significance_Match_Reps !=
    rq2_check$Expected_Significance_Match,
  na.rm = TRUE
)


# Match rates must be between 0 and 1

range(
  rq2_check$Significance_Match_Rate,
  na.rm = TRUE
)


# Saturation should appear only for Block Decision

rq2_check %>%
  filter(
    Outcome != "Block Decision",
    Saturated_Reps > 0
  )


