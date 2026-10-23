# ==================================================
# RQ3 Structural Fidelity - One Synthetic Rep
# CHI 2027 Synthetic Audience Analysis
# ==================================================

# Purpose:
# Fit the same structural model used for the human
# benchmark to ONE synthetic replication first.
#
# This is a validation step before scaling RQ3
# across all replications and cells.


# --------------------------------------------------
# Step 1: Load required packages
# --------------------------------------------------

library(lavaan)


# --------------------------------------------------
# Step 2: Choose one synthetic cell
# --------------------------------------------------

cell_id <- "M1__flash36__theory-driven__t1.0"

processed_file <- file.path(
  "data",
  "processed",
  paste0(cell_id, ".csv")
)


# --------------------------------------------------
# Step 3: Load processed synthetic data
# --------------------------------------------------

synthetic <- read.csv(
  processed_file,
  check.names = FALSE
)

dim(synthetic)

table(synthetic$rep)

# --------------------------------------------------
# Step 4: Select one replication
# --------------------------------------------------

synthetic_rep1 <- synthetic[
  synthetic$rep == "rep1",
]

dim(synthetic_rep1)


# --------------------------------------------------
# Step 5: Check RQ3 variables
# --------------------------------------------------

synthetic_rq3_items <- c(
  "Expectation1.response",
  "Expectation2.response",
  "Expectation3.response",
  
  "TConfirmation1.response",
  "TConfirmation3.response",
  "TConfirmation4.response",
  "TConfirmation5.response",
  
  "TValue1.response",
  "TValue2.response",
  "TValue3.response",
  
  "TIntention1.response",
  "TIntention2.response",
  "TIntention3.response",
  
  "BlockDecision"
)


data.frame(
  Variable = synthetic_rq3_items,
  Present = synthetic_rq3_items %in%
    names(synthetic_rep1)
)

dim(synthetic)

table(synthetic$rep)

dim(synthetic_rep1)

data.frame(
  Variable = synthetic_rq3_items,
  Present = synthetic_rq3_items %in%
    names(synthetic_rep1)
)

# --------------------------------------------------
# Step 6: Create synthetic RQ3 dataset
# --------------------------------------------------

# Keep only the variables needed for the
# structural model.

synthetic_rq3 <- synthetic_rep1[
  ,
  synthetic_rq3_items
]

# Rename synthetic item columns so they match
# the human RQ3 variable names exactly.
#
# This allows us to reuse the same lavaan model
# specification without changing the formula.

names(synthetic_rq3) <- c(
  "Expectation1",
  "Expectation2",
  "Expectation3",
  
  "TConfirmation1",
  "TConfirmation3",
  "TConfirmation4",
  "TConfirmation5",
  
  "TValue1",
  "TValue2",
  "TValue3",
  
  "TIntention1",
  "TIntention2",
  "TIntention3",
  
  "BlockDecision"
)


# Check final dimensions and variable names.

dim(synthetic_rq3)

names(synthetic_rq3)

# --------------------------------------------------
# Step 7: Validate synthetic RQ3 data
# --------------------------------------------------

# Check missing values.

colSums(
  is.na(synthetic_rq3)
)


# Check Block Decision.

table(
  synthetic_rq3$BlockDecision,
  useNA = "ifany"
)


# Check Likert response range.

synthetic_likert_items <- setdiff(
  names(synthetic_rq3),
  "BlockDecision"
)

range(
  unlist(
    synthetic_rq3[, synthetic_likert_items]
  ),
  na.rm = TRUE
)

dim(synthetic_rq3)

names(synthetic_rq3)

colSums(is.na(synthetic_rq3))

table(synthetic_rq3$BlockDecision)

range(
  unlist(synthetic_rq3[, synthetic_likert_items]),
  na.rm = TRUE
)

# --------------------------------------------------
# Step 8: Define the same RQ3 structural model
# --------------------------------------------------

# IMPORTANT:
# This specification must remain identical to the
# human benchmark model so that later comparison
# is like-for-like.

rq3_model <- '

  # -----------------------------------------------
  # Measurement model
  # -----------------------------------------------

  Expectations =~
    Expectation1 +
    Expectation2 +
    Expectation3

  TrustConfirmation =~
    TConfirmation1 +
    TConfirmation3 +
    TConfirmation4 +
    TConfirmation5

  Satisfaction =~
    TValue1 +
    TValue2 +
    TValue3

  ContinuanceIntention =~
    TIntention1 +
    TIntention2 +
    TIntention3


  # -----------------------------------------------
  # Structural model
  # -----------------------------------------------

  TrustConfirmation ~ a * Expectations

  Satisfaction ~ b * TrustConfirmation

  ContinuanceIntention ~
    c_direct * TrustConfirmation +
    c_sat * Satisfaction

  BlockDecision ~
    d_tc * TrustConfirmation +
    d_sat * Satisfaction


  # -----------------------------------------------
  # Mediation
  # -----------------------------------------------

  indirect_TC_Sat_Cont := b * c_sat

  total_TC_Cont := c_direct + b * c_sat
'
# --------------------------------------------------
# Step 9: Fit SEM to synthetic rep1
# --------------------------------------------------

synthetic_fit <- sem(
  model = rq3_model,
  data = synthetic_rq3,
  
  # Same treatment of Block Decision as human data.
  ordered = "BlockDecision",
  
  # Same estimator as human benchmark.
  estimator = "WLSMV",
  
  # Same latent-variable scaling.
  std.lv = TRUE
)

lavInspect(
  synthetic_fit,
  "converged"
)

summary(
  synthetic_fit,
  standardized = TRUE,
  rsquare = TRUE,
  fit.measures = TRUE
)

# --------------------------------------------------
# Step 11: Diagnose non-convergence
# --------------------------------------------------

# Check how much variation each observed item has.

item_diagnostics <- data.frame(
  Variable = names(synthetic_rq3),
  
  Unique_Values = sapply(
    synthetic_rq3,
    function(x) length(unique(x))
  ),
  
  SD = sapply(
    synthetic_rq3,
    sd
  )
)

item_diagnostics

# --------------------------------------------------
# Check perfect item duplication
# --------------------------------------------------

all(
  synthetic_rq3$TConfirmation3 ==
    synthetic_rq3$TConfirmation4
)

all(
  synthetic_rq3$TValue1 ==
    synthetic_rq3$TValue2
)

all(
  synthetic_rq3$TValue1 ==
    synthetic_rq3$TValue3
)

all(
  synthetic_rq3$TValue2 ==
    synthetic_rq3$TValue3
)
cor(
  synthetic_rq3[, c(
    "TConfirmation1",
    "TConfirmation3",
    "TConfirmation4",
    "TConfirmation5",
    "TValue1",
    "TValue2",
    "TValue3",
    "TIntention1",
    "TIntention2",
    "TIntention3"
  )]
)

# --------------------------------------------------
# Step 12: Record rep1 model status
# --------------------------------------------------

rep1_status <- data.frame(
  Cell = cell_id,
  Rep = "rep1",
  Converged = lavInspect(synthetic_fit, "converged"),
  Perfect_Item_Correlation = TRUE,
  CCC = NA,
  Note = "SEM did not converge because multiple measurement items were perfectly correlated."
)

rep1_status

synthetic_rep2 <- synthetic[
  synthetic$rep == "rep2",
]

synthetic_rq3_rep2 <- synthetic_rep2[
  ,
  synthetic_rq3_items
]

names(synthetic_rq3_rep2) <- c(
  "Expectation1",
  "Expectation2",
  "Expectation3",
  "TConfirmation1",
  "TConfirmation3",
  "TConfirmation4",
  "TConfirmation5",
  "TValue1",
  "TValue2",
  "TValue3",
  "TIntention1",
  "TIntention2",
  "TIntention3",
  "BlockDecision"
)

all(synthetic_rq3_rep2$TConfirmation3 ==
      synthetic_rq3_rep2$TConfirmation4)

all(synthetic_rq3_rep2$TValue1 ==
      synthetic_rq3_rep2$TValue2)

all(synthetic_rq3_rep2$TValue1 ==
      synthetic_rq3_rep2$TValue3)

all(synthetic_rq3_rep2$TValue2 ==
      synthetic_rq3_rep2$TValue3)

# --------------------------------------------------
# Step 13: Fit the same SEM to rep2
# --------------------------------------------------

synthetic_fit_rep2 <- sem(
  model = rq3_model,
  data = synthetic_rq3_rep2,
  ordered = "BlockDecision",
  estimator = "WLSMV",
  std.lv = TRUE
)

lavInspect(
  synthetic_fit_rep2,
  "converged"
)

# --------------------------------------------------
# Step 14: Record rep2 model status
# --------------------------------------------------

rep2_status <- data.frame(
  Cell = cell_id,
  Rep = "rep2",
  Converged = lavInspect(synthetic_fit_rep2, "converged"),
  Perfect_Item_Correlation = TRUE,
  CCC = NA,
  Note = "SEM did not converge; Satisfaction items were perfectly correlated."
)

rep2_status

# --------------------------------------------------
# Step 15: Prepare rep3
# --------------------------------------------------

synthetic_rep3 <- synthetic[
  synthetic$rep == "rep3",
]

synthetic_rq3_rep3 <- synthetic_rep3[
  ,
  synthetic_rq3_items
]

names(synthetic_rq3_rep3) <- c(
  "Expectation1",
  "Expectation2",
  "Expectation3",
  "TConfirmation1",
  "TConfirmation3",
  "TConfirmation4",
  "TConfirmation5",
  "TValue1",
  "TValue2",
  "TValue3",
  "TIntention1",
  "TIntention2",
  "TIntention3",
  "BlockDecision"
)
all(
  synthetic_rq3_rep3$TConfirmation3 ==
    synthetic_rq3_rep3$TConfirmation4
)

all(
  synthetic_rq3_rep3$TValue1 ==
    synthetic_rq3_rep3$TValue2
)

all(
  synthetic_rq3_rep3$TValue1 ==
    synthetic_rq3_rep3$TValue3
)

all(
  synthetic_rq3_rep3$TValue2 ==
    synthetic_rq3_rep3$TValue3
)

# --------------------------------------------------
# Step 16: Fit the same SEM to rep3
# --------------------------------------------------

synthetic_fit_rep3 <- sem(
  model = rq3_model,
  data = synthetic_rq3_rep3,
  ordered = "BlockDecision",
  estimator = "WLSMV",
  std.lv = TRUE
)
lavInspect(
  synthetic_fit_rep3,
  "converged"
)

# --------------------------------------------------
# Step 17: Record rep3 model status
# --------------------------------------------------

rep3_status <- data.frame(
  Cell = cell_id,
  Rep = "rep3",
  Converged = lavInspect(synthetic_fit_rep3, "converged"),
  Perfect_Item_Correlation = TRUE,
  CCC = NA,
  Note = "SEM did not converge; Trust Confirmation and Satisfaction items contained perfect correlations."
)

rep3_status

# --------------------------------------------------
# Step 18: Create cell-level convergence summary
# --------------------------------------------------

cell_status <- rbind(
  rep1_status,
  rep2_status,
  rep3_status
)

cell_status

# Number of successful SEM replications.

successful_reps <- sum(
  cell_status$Converged
)

successful_reps

# --------------------------------------------------
# Step 19: Create RQ3 results folder for this cell
# --------------------------------------------------

# Each synthetic cell gets its own rq3Result folder.

rq3_results_dir <- file.path(
  "results",
  cell_id,
  "rq3Result"
)

dir.create(
  rq3_results_dir,
  recursive = TRUE,
  showWarnings = FALSE
)

# Verify folder exists.

dir.exists(rq3_results_dir)

# --------------------------------------------------
# Step 20: Save replication status
# --------------------------------------------------

# Contains whether the SEM converged for each
# replication and why a failed replication
# could not be analyzed.

write.csv(
  cell_status,
  file.path(
    rq3_results_dir,
    "rq3_rep_status.csv"
  ),
  row.names = FALSE
)

# Verify saved file.

list.files(rq3_results_dir)


