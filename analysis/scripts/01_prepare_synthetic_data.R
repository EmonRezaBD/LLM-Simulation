# ==================================================
# Prepare and Validate Synthetic Response Data
# CHI 2027 Synthetic Audience Analysis
# ==================================================

# Purpose:
# Load and validate synthetic responses from one
# model-grounding configuration.
#
# Each CSV represents one independent replication.
#
# Rep 1 vs Human -> metric
# Rep 2 vs Human -> metric
# Rep 3 vs Human -> metric
#
# Replications will NOT be pooled as additional
# independent participants.
#
# Final cell-level results will later be reported as:
# mean(metric across reps) +/- SD


# --------------------------------------------------
# Step 1: Define the synthetic cell
# --------------------------------------------------

# Change only this path when analyzing another
# model-grounding configuration.

cell_root <- "data/synthetic/M1__flash36__demographic__t1.0"


# --------------------------------------------------
# Step 2: Find all replication CSV files
# --------------------------------------------------

# Find files named:
# rep1.csv
# rep2.csv
# rep3.csv
# etc.

rep_files <- list.files(
  cell_root,
  pattern = "^rep[0-9]+\\.csv$",
  full.names = TRUE,
  ignore.case = TRUE
)

rep_files


# Stop if no replication files were found.

if (length(rep_files) == 0) {
  stop("No replication CSV files were found.")
}


# --------------------------------------------------
# Step 3: Load all replications
# --------------------------------------------------

# Each CSV is loaded as a separate data frame.

synthetic_reps <- lapply(
  rep_files,
  function(file) {
    read.csv(
      file,
      check.names = FALSE
    )
  }
)

# Give each loaded dataset a readable name
# based on the CSV filename.

names(synthetic_reps) <- tools::file_path_sans_ext(
  basename(rep_files)
)


# --------------------------------------------------
# Step 4: Check dimensions
# --------------------------------------------------

# Each valid run should contain 130 respondents.

rep_dimensions <- t(
  sapply(
    synthetic_reps,
    dim
  )
)

colnames(rep_dimensions) <- c(
  "Rows",
  "Columns"
)

rep_dimensions


# --------------------------------------------------
# Step 5: Check column consistency
# --------------------------------------------------

# All replications from the same configuration
# should contain exactly the same variables.

same_columns <- all(
  sapply(
    synthetic_reps,
    function(x) {
      identical(
        names(x),
        names(synthetic_reps[[1]])
      )
    }
  )
)

same_columns


# --------------------------------------------------
# Step 6: Validate all replications
# --------------------------------------------------

# Check the basic technical quality of each run.
#
# A run is technically valid when:
# - it contains 130 respondents
# - respondent IDs are unique
# - conditions are balanced: 65 HighAd / 65 LowAd
# - Block Decision contains only valid 0/1 responses
#
# Attention-check performance and block saturation
# are reported, but they are NOT automatic reasons
# to remove a replication.

validation_summary <- data.frame(
  
  Rep = names(synthetic_reps),
  
  Rows = sapply(
    synthetic_reps,
    nrow
  ),
  
  UniqueRespondents = sapply(
    synthetic_reps,
    function(x) length(unique(x$respondent_id))
  ),
  
  DuplicateIDs = sapply(
    synthetic_reps,
    function(x) sum(duplicated(x$respondent_id))
  ),
  
  HighAd = sapply(
    synthetic_reps,
    function(x) sum(x$cond == "high_cond", na.rm = TRUE)
  ),
  
  LowAd = sapply(
    synthetic_reps,
    function(x) sum(x$cond == "low_cond", na.rm = TRUE)
  ),
  
  MissingBlock = sapply(
    synthetic_reps,
    function(x) sum(is.na(x$BlockDec.response))
  ),
  
  InvalidBlock = sapply(
    synthetic_reps,
    function(x) {
      sum(
        !(x$BlockDec.response %in% c(0, 1)) &
          !is.na(x$BlockDec.response)
      )
    }
  ),
  
  BlockRate = sapply(
    synthetic_reps,
    function(x) mean(
      x$BlockDec.response,
      na.rm = TRUE
    )
  ),
  
  AttentionPassRate = sapply(
    synthetic_reps,
    function(x) mean(
      x$TCollection3.response == 7,
      na.rm = TRUE
    )
  ),
  
  SaturatedBlock = sapply(
    synthetic_reps,
    function(x) {
      length(unique(na.omit(x$BlockDec.response))) == 1
    }
  )
)

validation_summary


# --------------------------------------------------
# Step 8: Define items used in the seven constructs
# --------------------------------------------------

# These are the survey items used to calculate
# the seven human-reference constructs.
#
# TConfirmation2 is excluded.
# TCollection3 is an attention-check item and is excluded.

construct_items <- c(
  # Trust Confirmation
  "TConfirmation1.response",
  "TConfirmation3.response",
  "TConfirmation4.response",
  "TConfirmation5.response",
  
  # Satisfaction
  "TValue1.response",
  "TValue2.response",
  "TValue3.response",
  
  # Continuance Intention
  "TIntention1.response",
  "TIntention2.response",
  "TIntention3.response",
  
  # Self-Efficacy
  "TSlfEfficacy1.response",
  "TSlfEfficacy2.response",
  "TSlfEfficacy3.response",
  
  # Collection Concern
  "TCollection1.response",
  "TCollection2.response",
  "TCollection4.response",
  "TCollection5.response",
  
  # Awareness
  "TAwareness1.response",
  "TAwareness2.response",
  "TAwareness3.response",
  
  # Trust-Based Expectations
  "Expectation1.response",
  "Expectation2.response",
  "Expectation3.response"
)


# --------------------------------------------------
# Step 9: Check that all required items exist
# --------------------------------------------------

required_items_present <- sapply(
  synthetic_reps,
  function(x) {
    all(construct_items %in% names(x))
  }
)

required_items_present


# --------------------------------------------------
# Step 10: Check missing and invalid Likert responses
# --------------------------------------------------

likert_validation <- data.frame(
  
  Rep = names(synthetic_reps),
  
  MissingLikert = sapply(
    synthetic_reps,
    function(x) {
      sum(is.na(x[, construct_items]))
    }
  ),
  
  InvalidLikert = sapply(
    synthetic_reps,
    function(x) {
      
      values <- unlist(
        x[, construct_items]
      )
      
      sum(
        !(values %in% 1:7) &
          !is.na(values)
      )
    }
  ),
  
  MinLikert = sapply(
    synthetic_reps,
    function(x) {
      min(
        unlist(x[, construct_items]),
        na.rm = TRUE
      )
    }
  ),
  
  MaxLikert = sapply(
    synthetic_reps,
    function(x) {
      max(
        unlist(x[, construct_items]),
        na.rm = TRUE
      )
    }
  )
)

likert_validation

# --------------------------------------------------
# Step 11: Create construct scores
# --------------------------------------------------

# This function calculates the seven construct scores
# for one synthetic replication.
#
# The scoring rules are the same as those used
# for the human dataset.
#
# TConfirmation2 is excluded from Trust Confirmation.
# TCollection3 is an attention-check item and is excluded.

create_construct_scores <- function(x) {
  
  # Trust Confirmation
  x$TrustConfirmation <- rowMeans(
    x[, c(
      "TConfirmation1.response",
      "TConfirmation3.response",
      "TConfirmation4.response",
      "TConfirmation5.response"
    )]
  )
  
  
  # Satisfaction
  x$SatisfactionScore <- rowMeans(
    x[, c(
      "TValue1.response",
      "TValue2.response",
      "TValue3.response"
    )]
  )
  
  
  # Continuance Intention
  x$ContinuanceIntention <- rowMeans(
    x[, c(
      "TIntention1.response",
      "TIntention2.response",
      "TIntention3.response"
    )]
  )
  
  
  # Self-Efficacy
  x$SelfEfficacy <- rowMeans(
    x[, c(
      "TSlfEfficacy1.response",
      "TSlfEfficacy2.response",
      "TSlfEfficacy3.response"
    )]
  )
  
  
  # Collection Concern
  x$CollectionConcern <- rowMeans(
    x[, c(
      "TCollection1.response",
      "TCollection2.response",
      "TCollection4.response",
      "TCollection5.response"
    )]
  )
  
  
  # Awareness
  x$Awareness <- rowMeans(
    x[, c(
      "TAwareness1.response",
      "TAwareness2.response",
      "TAwareness3.response"
    )]
  )
  
  
  # Trust-Based Expectations
  x$Expectations <- rowMeans(
    x[, c(
      "Expectation1.response",
      "Expectation2.response",
      "Expectation3.response"
    )]
  )
  
  
  # Standardize the block variable name
  x$BlockDecision <- x$BlockDec.response
  
  
  return(x)
}


# --------------------------------------------------
# Step 12: Apply scoring to every replication
# --------------------------------------------------

synthetic_scored <- lapply(
  synthetic_reps,
  create_construct_scores
)

# --------------------------------------------------
# Step 13: Define construct names
# --------------------------------------------------

construct_names <- c(
  "TrustConfirmation",
  "SatisfactionScore",
  "ContinuanceIntention",
  "SelfEfficacy",
  "CollectionConcern",
  "Awareness",
  "Expectations"
)

# --------------------------------------------------
# Step 14: Check construct means by replication
# --------------------------------------------------

synthetic_construct_means <- sapply(
  synthetic_scored,
  function(x) {
    sapply(
      x[, construct_names],
      mean,
      na.rm = TRUE
    )
  }
)

synthetic_construct_means


# --------------------------------------------------
# Step 15: Check construct SDs by replication
# --------------------------------------------------

synthetic_construct_sds <- sapply(
  synthetic_scored,
  function(x) {
    sapply(
      x[, construct_names],
      sd,
      na.rm = TRUE
    )
  }
)

synthetic_construct_sds

synthetic_construct_means
synthetic_construct_sds


# --------------------------------------------------
# Step 16: Add replication identifiers
# --------------------------------------------------

# Add the replication name to every row.
#
# This is important because the three reps must remain
# distinguishable after they are combined.
#
# We will NOT treat the 390 rows as 390 independent
# participants during the fidelity analysis.

for (rep_name in names(synthetic_scored)) {
  
  synthetic_scored[[rep_name]]$rep <- rep_name
  
}


# --------------------------------------------------
# Step 17: Add configuration information
# --------------------------------------------------

# Add information describing this model-grounding cell.
# These columns will later allow us to combine many
# different cells into one analysis dataset.

for (rep_name in names(synthetic_scored)) {
  
  synthetic_scored[[rep_name]]$model <- "Gemini 3.6 Flash"
  
  synthetic_scored[[rep_name]]$grounding <- "Demographic"
  
  synthetic_scored[[rep_name]]$temperature <- 1.0
  
  synthetic_scored[[rep_name]]$cell_id <-
    "M1_flash36_demographic_t1.0"
  
}

# --------------------------------------------------
# Step 18: Merge reps into one long dataset
# --------------------------------------------------

# Combine Rep 1, Rep 2, and Rep 3 vertically.
#
# 130 participants x 3 reps = 390 rows.
#
# The "rep" column keeps the replications separate
# for all later analyses.

synthetic_long <- do.call(
  rbind,
  synthetic_scored
)

# Remove row names created during rbind.

rownames(synthetic_long) <- NULL


# Check final dimensions.

dim(synthetic_long)

table(synthetic_long$rep)

# --------------------------------------------------
# Step 19: Standardize condition labels
# --------------------------------------------------

# Human data use:
# HighAd
# LowAd
#
# Synthetic data use:
# high_cond
# low_cond
#
# Create one common condition variable.

synthetic_long$Condition <- ifelse(
  synthetic_long$cond == "high_cond",
  "HighAd",
  ifelse(
    synthetic_long$cond == "low_cond",
    "LowAd",
    NA
  )
)

table(
  synthetic_long$rep,
  synthetic_long$Condition
)

# --------------------------------------------------
# Step 20: Save processed synthetic cell
# --------------------------------------------------

# Save the prepared data.
#
# This file contains all three reps, but each row
# remains labeled by replication.

write.csv(
  synthetic_long,
  "data/processed/M1__flash36__demographic__t1.0.csv",
  row.names = FALSE
)

file.exists(
  "data/processed/M1__flash36__demographic__t1.0.csv"
)





