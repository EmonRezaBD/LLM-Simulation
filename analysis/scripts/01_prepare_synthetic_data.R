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
# Each replication will later be compared separately
# with the same human reference dataset.
#
# Replications will NOT be pooled as additional
# independent participants.
#
# Final cell-level results will later be reported as:
# mean(metric across reps) +/- SD


# --------------------------------------------------
# Step 1: Define the synthetic cell
# --------------------------------------------------

# Change only these configuration values when
# preparing another model-grounding cell.

cell_id <- "A1__flash36__behavioral-short__t1.0__history-off"

model_name <- "Gemini 3.6 Flash"

grounding_name <- "Behavioral-short"

temperature_value <- 1.0

ablation_name <- "History off"


# Build the synthetic-data folder path automatically.

cell_root <- file.path(
  "data",
  "synthetic",
  cell_id
)


# Check that the cell folder exists.

if (!dir.exists(cell_root)) {
  stop(
    paste(
      "Synthetic cell folder does not exist:",
      cell_root
    )
  )
}

cell_root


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


# Stop if no replication CSV files were found.

if (length(rep_files) == 0) {
  stop(
    "No replication CSV files were found."
  )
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

names(synthetic_reps)


# --------------------------------------------------
# Step 4: Check dimensions
# --------------------------------------------------

# Each valid replication should contain
# the same 130 synthetic participants.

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

# Replications from the same configuration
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


# Stop if the replications do not have
# the same column structure.

if (!same_columns) {
  stop(
    "Replication files do not have identical columns."
  )
}


# --------------------------------------------------
# Step 6: Validate all replications
# --------------------------------------------------

# Check the basic technical quality of each run.
#
# A replication is technically valid when:
#
# - it contains 130 respondents
# - respondent IDs are unique
# - conditions are balanced: 65 HighAd / 65 LowAd
# - Block Decision is present
# - Block Decision contains only 0/1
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
    function(x) {
      length(
        unique(x$respondent_id)
      )
    }
  ),
  
  DuplicateIDs = sapply(
    synthetic_reps,
    function(x) {
      sum(
        duplicated(x$respondent_id)
      )
    }
  ),
  
  HighAd = sapply(
    synthetic_reps,
    function(x) {
      sum(
        x$cond == "high_cond",
        na.rm = TRUE
      )
    }
  ),
  
  LowAd = sapply(
    synthetic_reps,
    function(x) {
      sum(
        x$cond == "low_cond",
        na.rm = TRUE
      )
    }
  ),
  
  MissingBlock = sapply(
    synthetic_reps,
    function(x) {
      sum(
        is.na(x$BlockDec.response)
      )
    }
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
    function(x) {
      
      mean(
        x$BlockDec.response,
        na.rm = TRUE
      )
      
    }
  ),
  
  AttentionPassRate = sapply(
    synthetic_reps,
    function(x) {
      
      mean(
        x$TCollection3.response == 7,
        na.rm = TRUE
      )
      
    }
  ),
  
  SaturatedBlock = sapply(
    synthetic_reps,
    function(x) {
      
      length(
        unique(
          na.omit(x$BlockDec.response)
        )
      ) == 1
      
    }
  )
)


# Define technical validity.

validation_summary$TechnicalValid <- with(
  validation_summary,
  
  Rows == 130 &
    UniqueRespondents == 130 &
    DuplicateIDs == 0 &
    HighAd == 65 &
    LowAd == 65 &
    MissingBlock == 0 &
    InvalidBlock == 0
)

validation_summary


# Stop if any replication has a technical problem.
#
# Poor behavioral fidelity, attention performance,
# or response saturation does NOT trigger this stop.

if (!all(validation_summary$TechnicalValid)) {
  stop(
    "One or more replications failed technical validation."
  )
}


# --------------------------------------------------
# Step 7: Define items used in the seven constructs
# --------------------------------------------------

# These are the survey items used to calculate
# the seven human-reference constructs.
#
# TConfirmation2 is excluded.
#
# TCollection3 is an attention-check item
# and is excluded from Collection Concern.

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
# Step 8: Check that all required items exist
# --------------------------------------------------

required_items_present <- sapply(
  synthetic_reps,
  function(x) {
    
    all(
      construct_items %in%
        names(x)
    )
    
  }
)

required_items_present


# Stop if any required construct item is missing.

if (!all(required_items_present)) {
  stop(
    "One or more required construct items are missing."
  )
}


# --------------------------------------------------
# Step 9: Check missing and invalid Likert responses
# --------------------------------------------------

likert_validation <- data.frame(
  
  Rep = names(synthetic_reps),
  
  MissingLikert = sapply(
    synthetic_reps,
    function(x) {
      
      sum(
        is.na(
          x[, construct_items]
        )
      )
      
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
        unlist(
          x[, construct_items]
        ),
        na.rm = TRUE
      )
      
    }
  ),
  
  MaxLikert = sapply(
    synthetic_reps,
    function(x) {
      
      max(
        unlist(
          x[, construct_items]
        ),
        na.rm = TRUE
      )
      
    }
  )
)

likert_validation


# Stop if invalid Likert values are found.

if (any(likert_validation$InvalidLikert > 0)) {
  stop(
    "Invalid Likert responses were found."
  )
}


# --------------------------------------------------
# Step 10: Create construct scores
# --------------------------------------------------

# This function calculates the seven construct scores
# for one synthetic replication.
#
# The scoring rules are identical to those
# used for the human dataset.

create_construct_scores <- function(x) {
  
  
  # Trust Confirmation
  # TConfirmation2 excluded.
  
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
  # TCollection3 excluded.
  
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
  
  
  # Standardize Block Decision variable name.
  
  x$BlockDecision <- x$BlockDec.response
  
  
  return(x)
}


# --------------------------------------------------
# Step 11: Apply scoring to every replication
# --------------------------------------------------

synthetic_scored <- lapply(
  synthetic_reps,
  create_construct_scores
)


# --------------------------------------------------
# Step 12: Define construct names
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
# Step 13: Check construct means by replication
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
# Step 14: Check construct SDs by replication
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


# --------------------------------------------------
# Step 15: Add replication identifiers
# --------------------------------------------------

# Add the replication name to every row.
#
# This keeps replications distinguishable after
# they are combined into one processed dataset.

for (rep_name in names(synthetic_scored)) {
  
  synthetic_scored[[rep_name]]$rep <-
    rep_name
}


# --------------------------------------------------
# Step 16: Add configuration information
# --------------------------------------------------

# Use the configuration variables defined
# at the beginning of the script.
#
# Nothing here should be hard-coded for a
# particular model-grounding cell.

for (rep_name in names(synthetic_scored)) {
  
  synthetic_scored[[rep_name]]$model <-
    model_name
  
  synthetic_scored[[rep_name]]$grounding <-
    grounding_name
  
  synthetic_scored[[rep_name]]$temperature <-
    temperature_value
  
  synthetic_scored[[rep_name]]$cell_id <-
    cell_id
  
  synthetic_scored[[rep_name]]$ablation <-
    ablation_name
}


# --------------------------------------------------
# Step 17: Merge reps into one long dataset
# --------------------------------------------------

# Combine all available replications vertically.
#
# The "rep" column keeps them separate.
#
# These rows will NOT be treated as one larger
# independent sample during fidelity analysis.

synthetic_long <- do.call(
  rbind,
  synthetic_scored
)

rownames(synthetic_long) <- NULL


# Check final dimensions and rep sizes.

dim(synthetic_long)

table(
  synthetic_long$rep
)


# --------------------------------------------------
# Step 18: Standardize condition labels
# --------------------------------------------------

# Human data use:
#
# HighAd
# LowAd
#
# Synthetic data use:
#
# high_cond
# low_cond

synthetic_long$Condition <- ifelse(
  synthetic_long$cond == "high_cond",
  "HighAd",
  ifelse(
    synthetic_long$cond == "low_cond",
    "LowAd",
    NA_character_
  )
)


# Verify condition balance inside each replication.

table(
  synthetic_long$rep,
  synthetic_long$Condition
)


# --------------------------------------------------
# Step 19: Save processed synthetic cell
# --------------------------------------------------

# Build the output path automatically from cell_id.
#
# This prevents accidentally overwriting another
# model-grounding configuration.

processed_file <- file.path(
  "data",
  "processed",
  paste0(
    cell_id,
    ".csv"
  )
)


# Make sure the processed-data folder exists.

dir.create(
  dirname(processed_file),
  recursive = TRUE,
  showWarnings = FALSE
)


# Save the processed cell.

write.csv(
  synthetic_long,
  processed_file,
  row.names = FALSE
)


# --------------------------------------------------
# Step 20: Verify saved output
# --------------------------------------------------

processed_file

file.exists(
  processed_file
)

dim(synthetic_long)

table(synthetic_long$rep)

table(
  synthetic_long$rep,
  synthetic_long$Condition
)

file.exists(processed_file)