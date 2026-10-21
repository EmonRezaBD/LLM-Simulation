# ==================================================
# Run RQ1 Analysis for One Synthetic Cell
# CHI 2027 Synthetic Audience Analysis
# ==================================================

# Purpose:
# Run the same RQ1 fidelity analysis for one
# model-grounding configuration.
#
# The human dataset is always the reference.
#
# Each replication is analyzed separately.
# Replications are NOT pooled as additional
# independent participants.
#
# The script will later calculate:
#
# 1. Wasserstein-1 (W1)
# 2. Absolute Block-Rate Difference
# 3. Mean Absolute Error (MAE)
# 4. Exact Agreement


library(transport)


# --------------------------------------------------
# Step 1: Cell configuration
# --------------------------------------------------

#cell_id <- "M1_flash36_demographic_t1.0"
#cell_id <- "A1__flash36__behavioral-short__t1.0__history-off" 
#cell_id <- "A2__flash36__behavioral-short__t1.0__thoughts-replayed" 
#cell_id <- "A3__flash36__behavioral-short__t0.0"
#cell_id <- "A4__flash36__behavioral-short__t0.7"
#cell_id <- "M1__flash36__behavioral-short__t1.0" 
#cell_id <- "M1__flash36__theory-driven__t1.0" 
#cell_id <- "M2__flashlite35__behavioral-short__t1.0"  
#cell_id <- "M2__flashlite35__demographic__t1.0"
#cell_id <- "M2__flashlite35__theory-driven__t1.0" 
#cell_id <- "M3__deepseekv4__behavioral-short__t1.0" 
#cell_id <- "M3__deepseekv4__demographic__t1.0" 
#cell_id <- "M3__deepseekv4__theory-driven__t1.0" 
#cell_id <- "M3__mistral24b__behavioral-short__t1.0" 
#cell_id <- "M3__mistral24b__demographic__t1.0" 
#cell_id <- "M3__mistral24b__theory-driven__t1.0" 
#cell_id <- "M3__qwen30b__behavioral-short__t1.0" 
#cell_id <- "M3__qwen30b__demographic__t1.0" 
#cell_id <- "M3__qwen30b__theory-driven__t1.0" 
#cell_id <- "P0__flash35__behavioral-short__t1.0__variance-block" 
#cell_id <- "P4__flash36__behavioral-short__t1.0__priors" 
cell_id <- "P4__flash36__demographic__t1.0__priors"


model_name <- "Flas 3.6"

grounding_name <- "Demographic"

processed_file <- file.path(
  "data",
  "processed",
  paste0(cell_id, ".csv")
)

results_dir <- file.path(
  "results",
  cell_id,
  "rq1Result"
)

file.exists(processed_file)

dim(synthetic)

table(synthetic$rep)
# --------------------------------------------------
# Check that the processed file exists
# --------------------------------------------------

file.exists(
  processed_file
)

# --------------------------------------------------
# Step 2: Load human and synthetic data
# --------------------------------------------------

# Load the human reference dataset.

library(readxl)

human <- read_excel(
  "data/raw/Merged_IoT_Inspector.xlsx"
)


# Load the processed synthetic cell.

synthetic <- read.csv(
  processed_file,
  check.names = FALSE
)
# Check dimensions.

dim(human)
dim(synthetic)


# Check available synthetic replications.

table(
  synthetic$rep
)
dim(human)
dim(synthetic)
table(synthetic$rep)


# --------------------------------------------------
# Step 3: Create human construct scores
# --------------------------------------------------

# Use the same scoring rules that were used
# in the earlier human analysis.


# Trust Confirmation
# TConfirmation2 is excluded.

human$TrustConfirmation <- rowMeans(
  human[, c(
    "TConfirmation1",
    "TConfirmation3",
    "TConfirmation4",
    "TConfirmation5"
  )]
)


# Satisfaction

human$SatisfactionScore <- rowMeans(
  human[, c(
    "TValue1",
    "TValue2",
    "TValue3"
  )]
)


# Continuance Intention

human$ContinuanceIntention <- rowMeans(
  human[, c(
    "TIntention1",
    "TIntention2",
    "TIntention3"
  )]
)


# Self-Efficacy

human$SelfEfficacy <- rowMeans(
  human[, c(
    "TSlfEfficacy1",
    "TSlfEfficacy2",
    "TSlfEfficacy3"
  )]
)


# Collection Concern
# TCollection3 is excluded because it is
# an attention-check item.

human$CollectionConcern <- rowMeans(
  human[, c(
    "TCollection1",
    "TCollection2",
    "TCollection4",
    "TCollection5"
  )]
)


# Awareness

human$Awareness <- rowMeans(
  human[, c(
    "TAwareness1",
    "TAwareness2",
    "TAwareness3"
  )]
)


# Expectations

human$Expectations <- rowMeans(
  human[, c(
    "Expectation1",
    "Expectation2",
    "Expectation3"
  )]
)


# Create a simpler Block Decision variable
# for consistent use later.

human$BlockDecision <- human$`Block Decision`


construct_names <- c(
  "TrustConfirmation",
  "SatisfactionScore",
  "ContinuanceIntention",
  "SelfEfficacy",
  "CollectionConcern",
  "Awareness",
  "Expectations"
)

head(
  human[, construct_names]
)

# --------------------------------------------------
# Step 4: Verify synthetic analysis variables
# --------------------------------------------------

# Required variables for RQ1:
# - the seven construct scores
# - Block Decision
# - replication identifier

required_synthetic_vars <- c(
  construct_names,
  "BlockDecision",
  "rep"
)

required_synthetic_vars

synthetic_vars_present <- required_synthetic_vars %in%
  names(synthetic)

data.frame(
  Variable = required_synthetic_vars,
  Present = synthetic_vars_present
)
if (!all(synthetic_vars_present)) {
  stop(
    "One or more required synthetic variables are missing."
  )
}
summary(
  synthetic[, construct_names]
)

# --------------------------------------------------
# Step 5: Create human-synthetic participant pairing
# --------------------------------------------------

# Study design:
# Human row 1 corresponds to synthetic row 1,
# human row 2 corresponds to synthetic row 2,
# and so on within each replication.

human$person_index <- seq_len(
  nrow(human)
)


# Create the same 1-130 index separately
# inside every synthetic replication.

synthetic$person_index <- ave(
  seq_len(nrow(synthetic)),
  synthetic$rep,
  FUN = seq_along
)

# Check number of participants per replication.

participants_per_rep <- table(
  synthetic$rep
)

participants_per_rep

if (!all(participants_per_rep == nrow(human))) {
  stop(
    "Synthetic replication size does not match the human sample."
  )
}
tapply(
  synthetic$person_index,
  synthetic$rep,
  range
)

# --------------------------------------------------
# Step 6: Calculate W1 for all constructs and reps
# --------------------------------------------------

# W1 compares each synthetic construct distribution
# with the corresponding human distribution.
#
# Lower W1 = closer to the human distribution.
#
# Each replication is analyzed separately.

w1_by_rep <- do.call(
  rbind,
  lapply(
    construct_names,
    function(construct) {
      
      do.call(
        rbind,
        lapply(
          unique(synthetic$rep),
          function(rep_name) {
            
            synthetic_rep <- synthetic[
              synthetic$rep == rep_name,
            ]
            
            data.frame(
              Construct = construct,
              Rep = rep_name,
              
              W1 = transport::wasserstein1d(
                human[[construct]],
                synthetic_rep[[construct]],
                p = 1
              )
            )
          }
        )
      )
    }
  )
)

rownames(w1_by_rep) <- NULL

w1_by_rep

# --------------------------------------------------
# Summarize W1 across reps for each construct
# --------------------------------------------------

w1_summary <- aggregate(
  W1 ~ Construct,
  data = w1_by_rep,
  FUN = function(x) {
    c(
      Mean = mean(x),
      SD = sd(x)
    )
  }
)

w1_summary

w1_by_rep
w1_summary

# --------------------------------------------------
# Step 7: Summarize W1 across available reps
# --------------------------------------------------

# Calculate mean W1 across reps for each construct.

w1_mean <- aggregate(
  W1 ~ Construct,
  data = w1_by_rep,
  FUN = mean
)

names(w1_mean)[2] <- "Mean_W1"


# Calculate SD across reps for each construct.

w1_sd <- aggregate(
  W1 ~ Construct,
  data = w1_by_rep,
  FUN = sd
)

names(w1_sd)[2] <- "SD_W1"


# Combine mean and SD.

w1_summary <- merge(
  w1_mean,
  w1_sd,
  by = "Construct"
)

w1_summary



# --------------------------------------------------
# Step 8: Calculate overall W1 for the cell
# --------------------------------------------------

# First average the seven construct W1 values
# separately within each replication.

overall_w1_by_rep <- aggregate(
  W1 ~ Rep,
  data = w1_by_rep,
  FUN = mean
)

names(overall_w1_by_rep)[2] <- "Mean_W1"

overall_w1_by_rep


# --------------------------------------------------
# Cell-level W1 summary
# --------------------------------------------------

overall_w1_mean <- mean(
  overall_w1_by_rep$Mean_W1
)

overall_w1_sd <- sd(
  overall_w1_by_rep$Mean_W1
)

overall_w1_mean
overall_w1_sd

w1_summary

overall_w1_by_rep

overall_w1_mean

overall_w1_sd
# --------------------------------------------------
# Step 9: Calculate Absolute Block-Rate Difference
# --------------------------------------------------

# Human block rate.
#
# BlockDecision is coded:
# 0 = No Block
# 1 = Block
#
# The mean of a binary variable is the proportion
# of participants who selected Block.

human_block_rate <- mean(
  human$BlockDecision
)

human_block_rate

# Calculate synthetic block rate separately
# for each replication.

synthetic_block_rates <- aggregate(
  BlockDecision ~ rep,
  data = synthetic,
  FUN = mean
)

names(synthetic_block_rates) <- c(
  "Rep",
  "Synthetic_Block_Rate"
)

synthetic_block_rates

# Compare every synthetic replication with
# the same human reference block rate.

synthetic_block_rates$Block_Rate_Difference <- abs(
  synthetic_block_rates$Synthetic_Block_Rate -
    human_block_rate
)

synthetic_block_rates

# --------------------------------------------------
# Step 10: Summarize Block-Rate Difference
# --------------------------------------------------

block_diff_mean <- mean(
  synthetic_block_rates$Block_Rate_Difference
)

block_diff_sd <- sd(
  synthetic_block_rates$Block_Rate_Difference
)
synthetic_block_rates
block_diff_mean
block_diff_sd

# --------------------------------------------------
# Step 11: Calculate MAE for all constructs and reps
# --------------------------------------------------

# MAE compares each synthetic participant with
# the matched human participant.
#
# Lower MAE = better individual-level fidelity.
#
# Pairing is based on row order within each rep.

mae_by_rep <- do.call(
  rbind,
  lapply(
    construct_names,
    function(construct) {
      
      do.call(
        rbind,
        lapply(
          unique(synthetic$rep),
          function(rep_name) {
            
            synthetic_rep <- synthetic[
              synthetic$rep == rep_name,
            ]
            
            data.frame(
              Construct = construct,
              Rep = rep_name,
              
              MAE = Metrics::mae(
                actual = human[[construct]],
                predicted = synthetic_rep[[construct]]
              )
            )
          }
        )
      )
    }
  )
)

rownames(mae_by_rep) <- NULL

mae_by_rep

# --------------------------------------------------
# Summarize MAE across reps for each construct
# --------------------------------------------------

mae_mean <- aggregate(
  MAE ~ Construct,
  data = mae_by_rep,
  FUN = mean
)

names(mae_mean)[2] <- "Mean_MAE"


mae_sd <- aggregate(
  MAE ~ Construct,
  data = mae_by_rep,
  FUN = sd
)

names(mae_sd)[2] <- "SD_MAE"


mae_summary <- merge(
  mae_mean,
  mae_sd,
  by = "Construct"
)

mae_summary

# --------------------------------------------------
# Step 12: Calculate overall MAE for the cell
# --------------------------------------------------

# First average the seven construct MAE values
# separately within each replication.

overall_mae_by_rep <- aggregate(
  MAE ~ Rep,
  data = mae_by_rep,
  FUN = mean
)

names(overall_mae_by_rep)[2] <- "Mean_MAE"

overall_mae_by_rep

# --------------------------------------------------
# Cell-level MAE summary
# --------------------------------------------------

overall_mae_mean <- mean(
  overall_mae_by_rep$Mean_MAE
)

overall_mae_sd <- sd(
  overall_mae_by_rep$Mean_MAE
)

mae_summary

overall_mae_by_rep

overall_mae_mean

overall_mae_sd

# --------------------------------------------------
# Step 13: Calculate Exact Agreement for Block Decision
# --------------------------------------------------

# Exact Agreement compares each synthetic participant's
# binary Block Decision with the matched human decision.
#
# Both of these count as agreement:
# Human 1, Synthetic 1
# Human 0, Synthetic 0
#
# Higher agreement = better individual-level fidelity.

exact_agreement_by_rep <- do.call(
  rbind,
  lapply(
    unique(synthetic$rep),
    function(rep_name) {
      
      synthetic_rep <- synthetic[
        synthetic$rep == rep_name,
      ]
      
      data.frame(
        Rep = rep_name,
        
        Exact_Agreement = mean(
          human$BlockDecision ==
            synthetic_rep$BlockDecision
        )
      )
    }
  )
)

rownames(exact_agreement_by_rep) <- NULL

exact_agreement_by_rep
# --------------------------------------------------
# Summarize Exact Agreement across reps
# --------------------------------------------------

exact_agreement_mean <- mean(
  exact_agreement_by_rep$Exact_Agreement
)

exact_agreement_sd <- sd(
  exact_agreement_by_rep$Exact_Agreement
)

exact_agreement_by_rep

exact_agreement_mean

exact_agreement_sd

# --------------------------------------------------
# Step 14: Create final RQ1 summary for this cell
# --------------------------------------------------

rq1_cell_summary <- data.frame(
  
  Cell = cell_id,
  
  Model = model_name,
  
  Grounding = grounding_name,
  
  Mean_W1 = overall_w1_mean,
  
  SD_W1 = overall_w1_sd,
  
  Block_Rate_Difference = block_diff_mean,
  
  SD_Block_Rate_Difference = block_diff_sd,
  
  Mean_MAE = overall_mae_mean,
  
  SD_MAE = overall_mae_sd,
  
  Exact_Agreement = exact_agreement_mean,
  
  SD_Exact_Agreement = exact_agreement_sd
)

rq1_cell_summary

# --------------------------------------------------
# Step 15: Create cell results folder
# --------------------------------------------------

dir.create(
  results_dir,
  recursive = TRUE,
  showWarnings = FALSE
)

dir.exists(results_dir)
# --------------------------------------------------
# Combine behavioral results by replication
# --------------------------------------------------

behavior_by_rep <- merge(
  synthetic_block_rates,
  exact_agreement_by_rep,
  by = "Rep"
)

# Add the same human reference rate for clarity.

behavior_by_rep$Human_Block_Rate <- human_block_rate

behavior_by_rep

# --------------------------------------------------
# Save RQ1 results
# --------------------------------------------------

write.csv(
  rq1_cell_summary,
  file.path(results_dir, "rq1_summary.csv"),
  row.names = FALSE
)

write.csv(
  w1_summary,
  file.path(results_dir, "w1_by_construct.csv"),
  row.names = FALSE
)

write.csv(
  mae_summary,
  file.path(results_dir, "mae_by_construct.csv"),
  row.names = FALSE
)

write.csv(
  behavior_by_rep,
  file.path(results_dir, "behavior_by_rep.csv"),
  row.names = FALSE
)

list.files(
  results_dir
)
# --------------------------------------------------
# Step 16: Save rep-level W1 and MAE results
# --------------------------------------------------

write.csv(
  w1_by_rep,
  file.path(
    results_dir,
    "w1_by_rep.csv"
  ),
  row.names = FALSE
)

write.csv(
  mae_by_rep,
  file.path(
    results_dir,
    "mae_by_rep.csv"
  ),
  row.names = FALSE
)

list.files(
  results_dir
)
