# ==================================================
# RQ3 Human Structural Benchmark
# CHI 2027 Synthetic Audience Analysis
# ==================================================

# Purpose:
# Estimate the structural relationships found in
# our HUMAN dataset.
#
# This human model will become the fixed benchmark
# for later synthetic-audience comparisons.
#
# Study 2 is used only as a conceptual example
# for organizing and visualizing the path model.
#
# We do NOT use Study 2's reported coefficients,
# significance results, R-squared values,
# or mediation estimates.
#
# Main outputs later:
# 1. Standardized path coefficients
# 2. Path significance
# 3. R-squared values
# 4. Indirect mediation effect
# 5. Human path diagram


# --------------------------------------------------
# Step 1: Load required package
# --------------------------------------------------

library(readxl)


# --------------------------------------------------
# Step 2: Load human data
# --------------------------------------------------

human <- read_excel(
  "data/raw/Merged_IoT_Inspector.xlsx"
)


# Check the complete human dataset.

dim(human)
# --------------------------------------------------
# Step 3: Define RQ3 variables
# --------------------------------------------------

# Trust Confirmation uses the same four items
# used in RQ1 and RQ2.
#
# TConfirmation2 is intentionally excluded.

rq3_items <- c(
  
  # Trust-Based Expectation
  "Expectation1",
  "Expectation2",
  "Expectation3",
  
  # Trust Confirmation
  "TConfirmation1",
  "TConfirmation3",
  "TConfirmation4",
  "TConfirmation5",
  
  # Satisfaction
  "TValue1",
  "TValue2",
  "TValue3",
  
  # Continuance Intention
  "TIntention1",
  "TIntention2",
  "TIntention3",
  
  # Behavioral outcome
  "Block Decision"
)


# Check that every required variable exists.

rq3_variable_check <- data.frame(
  Variable = rq3_items,
  Present = rq3_items %in% names(human)
)

rq3_variable_check

# --------------------------------------------------
# Step 4: Create human RQ3 dataset
# --------------------------------------------------

# Keep only variables required for the
# structural model.

human_rq3 <- human[, rq3_items]


# Rename Block Decision to avoid spaces in
# the variable name during modeling.

names(human_rq3)[
  names(human_rq3) == "Block Decision"
] <- "BlockDecision"


# Check dimensions.

dim(human_rq3)

# --------------------------------------------------
# Step 5: Check missing values
# --------------------------------------------------

colSums(
  is.na(human_rq3)
)
# --------------------------------------------------
# Step 6: Check Block Decision coding
# --------------------------------------------------

table(
  human_rq3$BlockDecision,
  useNA = "ifany"
)

# --------------------------------------------------
# Step 7: Check Likert response range
# --------------------------------------------------

likert_items <- setdiff(
  names(human_rq3),
  "BlockDecision"
)


range(
  unlist(
    human_rq3[, likert_items]
  ),
  na.rm = TRUE
)

dim(human)

dim(human_rq3)

rq3_variable_check

colSums(is.na(human_rq3))

table(human_rq3$BlockDecision)

range(
  unlist(human_rq3[, likert_items]),
  na.rm = TRUE
)

# --------------------------------------------------
# Step 8: Load SEM package
# --------------------------------------------------

library(lavaan)

# --------------------------------------------------
# Step 9: Define the RQ3 structural model
# --------------------------------------------------

# Four constructs are modeled as latent variables
# using their individual survey items.
#
# BlockDecision is an observed binary outcome.
#
# The model contains the same six focal structural
# relationships that we will later estimate for
# every synthetic replication.

rq3_model <- '
# measurement model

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
  
  #Structural Model
  #Path1 
  
    TrustConfirmation ~ a * Expectations
    
  #path2 
    
    Satisfaction ~ b * TrustConfirmation
    
  #Path 3 and 4
      ContinuanceIntention ~
    c_direct * TrustConfirmation +
    c_sat * Satisfaction

  # Paths 5 and 6
  BlockDecision ~
    d_tc * TrustConfirmation +
    d_sat * Satisfaction
  
  #Mediation
  
   # Trust Confirmation ->
  # Satisfaction ->
  # Continuance Intention

  indirect_TC_Sat_Cont := b * c_sat

  # Total effect of Trust Confirmation
  # on Continuance Intention.

  total_TC_Cont := c_direct + (b * c_sat)
      
'
#Fit the human model

human_fit <- sem(
  model = rq3_model,
  data = human_rq3,
  
  #BlockDecision is binary 0/1
  ordered = "BlockDecision",
  
  # WLSMV is appropriate when the model
  # contains a categorical outcome.
  estimator = "WLSMV",
  
  # Standardize the latent-variable scale.
  std.lv = TRUE
)

# --------------------------------------------------
# Step 11: Check model convergence
# --------------------------------------------------

lavInspect(
  human_fit,
  "converged"
)

summary(
  human_fit,
  standardized = TRUE,
  rsquare = TRUE,
  fit.measures = TRUE
)

# --------------------------------------------------
# Step 12: Extract the six focal path coefficients
# --------------------------------------------------

# Get all estimated model parameters.
#
# standardized = TRUE gives us the standardized
# coefficients needed for RQ3 comparison.

human_parameters <- parameterEstimates(
  human_fit,
  standardized = TRUE
)


# Keep only regression paths.

human_paths <- human_parameters[
  human_parameters$op == "~",
  c(
    "lhs",
    "rhs",
    "est",
    "se",
    "pvalue",
    "std.all"
  )
]


# Rename columns for easier interpretation.

names(human_paths) <- c(
  "Outcome",
  "Predictor",
  "Estimate",
  "SE",
  "P_Value",
  "Standardized_Beta"
)


human_paths


# --------------------------------------------------
# Step 13: Add significance labels
# --------------------------------------------------

human_paths$Significance <- ifelse(
  human_paths$P_Value < 0.001,
  "***",
  ifelse(
    human_paths$P_Value < 0.01,
    "**",
    ifelse(
      human_paths$P_Value < 0.05,
      "*",
      "ns"
    )
  )
)


human_paths

# --------------------------------------------------
# Step 14: Extract R-squared values
# --------------------------------------------------

human_r2_all <- lavInspect(
  human_fit,
  "r2"
)


# Keep only the four structural outcomes.
#
# The full output also contains R-squared values
# for individual measurement items, which we do
# not need in the path diagram.

human_r2 <- human_r2_all[
  c(
    "TrustConfirmation",
    "Satisfaction",
    "ContinuanceIntention",
    "BlockDecision"
  )
]


human_r2

human_r2_table <- data.frame(
  Outcome = names(human_r2),
  R2 = as.numeric(human_r2)
)


human_r2_table

# --------------------------------------------------
# Step 15: Extract mediation results
# --------------------------------------------------

# Defined parameters are the quantities created
# with := inside the lavaan model.

human_mediation <- human_parameters[
  human_parameters$op == ":=",
  c(
    "lhs",
    "est",
    "se",
    "pvalue",
    "std.all"
  )
]


names(human_mediation) <- c(
  "Effect",
  "Estimate",
  "SE",
  "P_Value",
  "Standardized_Effect"
)


human_mediation

# --------------------------------------------------
# Step 16: Save human RQ3 benchmark
# --------------------------------------------------

write.csv(
  human_paths,
  "results/RQ3_human_paths.csv",
  row.names = FALSE
)


write.csv(
  human_r2_table,
  "results/RQ3_human_r2.csv",
  row.names = FALSE
)


write.csv(
  human_mediation,
  "results/RQ3_human_mediation.csv",
  row.names = FALSE
)

human_paths

human_r2_table

human_mediation

# --------------------------------------------------
# Step 16: Save human RQ3 benchmark results
# --------------------------------------------------

dir.create(
  "results",
  showWarnings = FALSE
)


# 1. Save the six focal structural paths.
#
# This file contains:
# - predictor
# - outcome
# - standardized beta
# - p-value
# - significance label
#
# Main use later:
# Compare each synthetic replication's six path
# coefficients against the human coefficients.
#
# This is also the file we will use to calculate CCC.

write.csv(
  human_paths,
  "results/RQ3_human_paths.csv",
  row.names = FALSE
)


# 2. Save R-squared values for the four
# dependent variables.
#
# This file tells us how much variance the human
# structural model explains in:
# - Trust Confirmation
# - Satisfaction
# - Continuance Intention
# - Block Decision
#
# Main use later:
# Compare whether synthetic models explain a
# similar amount of variance.

write.csv(
  human_r2_table,
  "results/RQ3_human_r2.csv",
  row.names = FALSE
)


# 3. Save mediation results.
#
# This file contains:
# - indirect effect:
#   Trust Confirmation ->
#   Satisfaction ->
#   Continuance Intention
#
# - total effect of Trust Confirmation
#   on Continuance Intention
#
# Main use later:
# Check whether synthetic audiences reproduce
# the human mediation pattern.

write.csv(
  human_mediation,
  "results/RQ3_human_mediation.csv",
  row.names = FALSE
)

# --------------------------------------------------
# Step 17: Load diagram package
# --------------------------------------------------

library(DiagrammeR)

# --------------------------------------------------
# Step 18: Draw human structural path diagram
# --------------------------------------------------

human_diagram <- grViz("
digraph human_rq3 {

  graph [
    layout = dot,
    rankdir = LR,
    ranksep = 1.0,
    nodesep = 0.7
  ]

  node [
    shape = box,
    style = rounded,
    fontname = Arial,
    fontsize = 12,
    margin = 0.15
  ]

  edge [
    fontname = Arial,
    fontsize = 10,
    arrowsize = 0.8
  ]


  # ---------------------------------------------
  # Structural variables
  # ---------------------------------------------

  Expectations [
    label = 'Trust-Based Expectation'
  ]

  TrustConfirmation [
    label = 'Trust Confirmation\\nR² = 17.8%'
  ]

  Satisfaction [
    label = 'Satisfaction\\nR² = 22.1%'
  ]

  Continuance [
    label = 'Continuance Intention\\nR² = 34.9%'
  ]

  Block [
    label = 'Block Decision\\nR² = 3.3%'
  ]


  # ---------------------------------------------
  # Significant paths
  # ---------------------------------------------

  Expectations -> TrustConfirmation [
    label = 'β = 0.422 ***'
  ]

  TrustConfirmation -> Satisfaction [
    label = 'β = 0.470 ***'
  ]

  Satisfaction -> Continuance [
    label = 'β = 0.618 ***'
  ]


  # ---------------------------------------------
  # Non-significant paths
  # ---------------------------------------------

  TrustConfirmation -> Continuance [
    label = 'β = -0.065 ns',
    style = dashed
  ]

  TrustConfirmation -> Block [
    label = 'β = -0.185 ns',
    style = dashed
  ]

  Satisfaction -> Block [
    label = 'β = 0.003 ns',
    style = dashed
  ]
  # ---------------------------------------------
  # Mediation annotation
  # ---------------------------------------------
  
  #Mediation [
   # shape = plaintext,
    #label = 'Indirect effect: Trust Confirmation → Satisfaction → Continuance Intention\\nβ = 0.291, p < .001'
  #]
}
")

human_diagram


