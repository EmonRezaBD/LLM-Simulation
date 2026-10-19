#RQ1: RQ1 (Distributional Fidelity). Do LLM-based synthetic participants reproduce the distributions of key constructs observed in the human sample?

# --------------------------------------------------
# Package for Wasserstein-1 distance
# --------------------------------------------------

# The transport package provides the official
# wasserstein1d() implementation used to compare
# human and synthetic empirical distributions.

library(transport)

#lib
library(readxl)

#load human data
human <- read_excel("data/raw/Merged_IoT_Inspector.xlsx")

#Create human construct score 

#TConfirmation2 is excluded from the final measurement model

#Trust Confirmation
human$TrustConfirmation <- rowMeans(
  human[, c(           #all row, c for columns(col1, col2, col3, col4)
    "TConfirmation1",
    "TConfirmation3",
    "TConfirmation4",
    "TConfirmation5"
  )]
)
human$TrustConfirmation

#Satisfaction
human$SatisfactionScore <- rowMeans(
  human[, c(
    "TValue1",
    "TValue2",
    "TValue3"
  )]
)
human$Satisfaction

# Continuance Intention
human$ContinuanceIntention <- rowMeans(
  human[, c(
    "TIntention1",
    "TIntention2",
    "TIntention3"
  )]
)


# Technology Self-Efficacy
human$SelfEfficacy <- rowMeans(
  human[, c(
    "TSlfEfficacy1",
    "TSlfEfficacy2",
    "TSlfEfficacy3"
  )]
)


# Collection Concern
# TCollection3 is an attention-check item.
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


# Trust-based Expectations
human$Expectations <- rowMeans(
  human[, c(
    "Expectation1",
    "Expectation2",
    "Expectation3"
  )]
)

#Check construct summaries
summary(
  human[,c(
    "TrustConfirmation",
    "SatisfactionScore",
    "ContinuanceIntention",
    "SelfEfficacy",
    "CollectionConcern",
    "Awareness",
    "Expectations",
    "Block Decision"
  )]
)

# Human reference descriptive statistics

construct_names <- c(
  "TrustConfirmation",
  "SatisfactionScore",
  "ContinuanceIntention",
  "SelfEfficacy",
  "CollectionConcern",
  "Awareness",
  "Expectations"
)

human_descriptives <- data.frame(
  Construct = construct_names,
  Mean = sapply(human[, construct_names], mean, na.rm = TRUE),
  SD = sapply(human[, construct_names], sd, na.rm = TRUE),
  Min = sapply(human[, construct_names], min, na.rm = TRUE),
  Max = sapply(human[, construct_names], max, na.rm = TRUE)
)

human_descriptives

human_block_rate <- mean(
  human$'Block Decision',
  na.rm = TRUE
)

human_block_rate


#Visualize human construct distributions

par(mfrow=c(3,3))

for(construct in construct_names){
  hist(
    human[[construct]],
    breaks = seq(0.5, 7.5, by=1),
    main = construct,
    xlab = "Score",
    xlim = c(1,7)
  )
}

# Block decision
barplot(
  table(human$`Block Decision`),
  main = "Block Decision",
  xlab = "Decision",
  ylab = "Count",
  names.arg = c("No Block", "Block")
)

# Reset plotting layout
par(mfrow = c(1, 1))

list.files(
  "data/raw",
  recursive = TRUE,
  full.names = TRUE
)

# --------------------------------------------------
# Load processed synthetic data
# --------------------------------------------------

# This file contains all three replications from:
# Gemini 3.6 Flash + Demographic grounding.
#
# Each replication will be compared separately
# against the same 130-person human dataset.

synthetic <- read.csv(
  "data/processed/M1__flash36__demographic__t1.0.csv",
  check.names = FALSE
)

table(synthetic$rep)

# --------------------------------------------------
# Visualize synthetic construct distributions
# --------------------------------------------------

# The purpose of these plots is to understand:
# - where the synthetic responses are centered
# - how much variation exists
# - whether the three reps look similar
# - whether any construct has collapsed to one value
#
# Each construct is plotted separately.
# Rep1, Rep2, and Rep3 remain separate.


# Use a multi-panel plotting layout.
# Seven constructs + Block Decision = 8 plots.

par(mfrow = c(3, 3))


# --------------------------------------------------
# Trust Confirmation
# --------------------------------------------------

boxplot(
  TrustConfirmation ~ rep,
  data = synthetic,
  ylim = c(1, 7),
  main = "Trust Confirmation",
  xlab = "Replication",
  ylab = "Score"
)


# --------------------------------------------------
# Satisfaction
# --------------------------------------------------

boxplot(
  SatisfactionScore ~ rep,
  data = synthetic,
  ylim = c(1, 7),
  main = "Satisfaction",
  xlab = "Replication",
  ylab = "Score"
)


# --------------------------------------------------
# Continuance Intention
# --------------------------------------------------

boxplot(
  ContinuanceIntention ~ rep,
  data = synthetic,
  ylim = c(1, 7),
  main = "Continuance Intention",
  xlab = "Replication",
  ylab = "Score"
)


# --------------------------------------------------
# Self-Efficacy
# --------------------------------------------------

boxplot(
  SelfEfficacy ~ rep,
  data = synthetic,
  ylim = c(1, 7),
  main = "Self-Efficacy",
  xlab = "Replication",
  ylab = "Score"
)


# --------------------------------------------------
# Collection Concern
# --------------------------------------------------

boxplot(
  CollectionConcern ~ rep,
  data = synthetic,
  ylim = c(1, 7),
  main = "Collection Concern",
  xlab = "Replication",
  ylab = "Score"
)


# --------------------------------------------------
# Awareness
# --------------------------------------------------

boxplot(
  Awareness ~ rep,
  data = synthetic,
  ylim = c(1, 7),
  main = "Awareness",
  xlab = "Replication",
  ylab = "Score"
)


# --------------------------------------------------
# Expectations
# --------------------------------------------------

boxplot(
  Expectations ~ rep,
  data = synthetic,
  ylim = c(1, 7),
  main = "Expectations",
  xlab = "Replication",
  ylab = "Score"
)


# --------------------------------------------------
# Block Decision
# --------------------------------------------------

# Calculate the block rate separately for each rep.

synthetic_block_rates <- tapply(
  synthetic$BlockDecision,
  synthetic$rep,
  mean
)

barplot(
  synthetic_block_rates,
  ylim = c(0, 1),
  main = "Block Rate",
  xlab = "Replication",
  ylab = "Proportion Blocking"
)


# --------------------------------------------------
# Reset plot layout
# --------------------------------------------------

par(mfrow = c(1, 1))

# --------------------------------------------------
# Compare human and synthetic distributions
# --------------------------------------------------

# The purpose of these plots is to visually compare
# each synthetic replication directly against the
# same human reference distribution.
#
# Human is always the benchmark.
#
# We keep Rep1, Rep2, and Rep3 separate so that
# replication variability remains visible.


# --------------------------------------------------
# Function to compare one construct
# --------------------------------------------------

plot_human_vs_synthetic <- function(construct, title) {
  
  # Combine the human scores and the three
  # synthetic replications into one vector.
  
  values <- c(
    human[[construct]],
    synthetic[
      synthetic$rep == "rep1",
      construct
    ],
    synthetic[
      synthetic$rep == "rep2",
      construct
    ],
    synthetic[
      synthetic$rep == "rep3",
      construct
    ]
  )
  
  
  # Create labels showing where each score came from.
  
  source <- c(
    rep("Human", nrow(human)),
    rep("Rep1", sum(synthetic$rep == "rep1")),
    rep("Rep2", sum(synthetic$rep == "rep2")),
    rep("Rep3", sum(synthetic$rep == "rep3"))
  )
  
  
  # Draw the comparison.
  
  boxplot(
    values ~ source,
    ylim = c(1, 7),
    main = title,
    xlab = "",
    ylab = "Score"
  )
}

# --------------------------------------------------
# Plot all seven constructs
# --------------------------------------------------

par(mfrow = c(3, 3))


plot_human_vs_synthetic(
  "TrustConfirmation",
  "Trust Confirmation"
)


plot_human_vs_synthetic(
  "SatisfactionScore",
  "Satisfaction"
)


plot_human_vs_synthetic(
  "ContinuanceIntention",
  "Continuance Intention"
)


plot_human_vs_synthetic(
  "SelfEfficacy",
  "Self-Efficacy"
)


plot_human_vs_synthetic(
  "CollectionConcern",
  "Collection Concern"
)


plot_human_vs_synthetic(
  "Awareness",
  "Awareness"
)


plot_human_vs_synthetic(
  "Expectations",
  "Expectations"
)

# --------------------------------------------------
# Human vs synthetic Block Rate
# --------------------------------------------------

block_comparison <- c(
  Human = mean(
    human$`Block Decision`
  ),
  
  Rep1 = mean(
    synthetic$BlockDecision[
      synthetic$rep == "rep1"
    ]
  ),
  
  Rep2 = mean(
    synthetic$BlockDecision[
      synthetic$rep == "rep2"
    ]
  ),
  
  Rep3 = mean(
    synthetic$BlockDecision[
      synthetic$rep == "rep3"
    ]
  )
)


barplot(
  block_comparison,
  ylim = c(0, 1),
  main = "Block Rate",
  ylab = "Proportion Blocking"
)


# Reset plotting layout

par(mfrow = c(1, 1))


 
??wasserstein1d #finding wasserstein package


# --------------------------------------------------
# Test W1 on one construct and one replication
# --------------------------------------------------

# Select Trust Confirmation scores from Rep1.


rep1_trust <- synthetic$TrustConfirmation[
  synthetic$rep == "rep1"
]

# Compare the Rep1 distribution with the
# human Trust Confirmation distribution.
w1_trust_rep1 <- transport::wasserstein1d(
  human$TrustConfirmation,
  rep1_trust,
  p=1
)

w1_trust_rep1

# --------------------------------------------------
# Visualize the W1 comparison
# Trust Confirmation: Human vs Rep1
# --------------------------------------------------

# W1 = 1.811538 for this comparison.
#
# The ECDF plot shows the two empirical
# distributions used to calculate W1.
#
# Greater separation between the curves indicates
# greater distributional difference.

plot(
  ecdf(human$TrustConfirmation),
  main = "Trust Confirmation: Human vs Rep1",
  xlab = "Trust Confirmation Score",
  ylab = "Cumulative Proportion",
  xlim = c(1, 7),
  verticals = TRUE,
  do.points = FALSE
)

lines(
  ecdf(rep1_trust),
  verticals = TRUE,
  do.points = FALSE,
  lty = 2
)

legend(
  "bottomright",
  legend = c(
    "Human",
    "Synthetic Rep1"
  ),
  lty = c(1, 2)
)

# --------------------------------------------------
# Trust Confirmation: Human vs Rep2
# --------------------------------------------------

rep2_trust <- synthetic$TrustConfirmation[
  synthetic$rep == "rep2"
]

w1_trust_rep2 <- transport::wasserstein1d(
  human$TrustConfirmation,
  rep2_trust,
  p = 1
)

w1_trust_rep2

# --------------------------------------------------
# Trust Confirmation: Human vs Rep3
# --------------------------------------------------

rep3_trust <- synthetic$TrustConfirmation[
  synthetic$rep == "rep3"
]

w1_trust_rep3 <- transport::wasserstein1d(
  human$TrustConfirmation,
  rep3_trust,
  p = 1
)

w1_trust_rep3


# --------------------------------------------------
# Summarize Trust Confirmation W1 across reps
# --------------------------------------------------

trust_w1_values <- c(
  w1_trust_rep1,
  w1_trust_rep2,
  w1_trust_rep3
)

trust_w1_mean <- mean(
  trust_w1_values
)

trust_w1_sd <- sd(
  trust_w1_values
)

trust_w1_mean
trust_w1_sd


# --------------------------------------------------
# Satisfaction W1 for each replication
# --------------------------------------------------

w1_satisfaction_rep1 <- transport::wasserstein1d(
  human$SatisfactionScore,
  synthetic$SatisfactionScore[
    synthetic$rep == "rep1"
  ],
  p = 1
)

w1_satisfaction_rep2 <- transport::wasserstein1d(
  human$SatisfactionScore,
  synthetic$SatisfactionScore[
    synthetic$rep == "rep2"
  ],
  p = 1
)

w1_satisfaction_rep3 <- transport::wasserstein1d(
  human$SatisfactionScore,
  synthetic$SatisfactionScore[
    synthetic$rep == "rep3"
  ],
  p = 1
)

w1_satisfaction_rep1
w1_satisfaction_rep2
w1_satisfaction_rep3

# --------------------------------------------------
# Summarize Satisfaction W1 across reps
# --------------------------------------------------

satisfaction_w1_values <- c(
  w1_satisfaction_rep1,
  w1_satisfaction_rep2,
  w1_satisfaction_rep3
)

satisfaction_w1_mean <- mean(
  satisfaction_w1_values
)

satisfaction_w1_sd <- sd(
  satisfaction_w1_values
)

satisfaction_w1_mean
satisfaction_w1_sd

# --------------------------------------------------
# Calculate W1 for all constructs and all reps
# --------------------------------------------------

# This loop:
# 1. goes through each construct
# 2. calculates W1 for every replication
# 3. calculates the mean W1 across reps
# 4. calculates the SD across reps

w1_results <- lapply(
  construct_names,
  function(construct) {
    
    # Calculate W1 separately for each replication.
    rep_w1 <- sapply(
      unique(synthetic$rep),
      function(rep_name) {
        
        synthetic_rep <- synthetic[
          synthetic$rep == rep_name,
        ]
        
        transport::wasserstein1d(
          human[[construct]],
          synthetic_rep[[construct]],
          p = 1
        )
      }
    )
    
    # Return the rep-level values plus summary.
    data.frame(
      Construct = construct,
      Rep1 = rep_w1["rep1"],
      Rep2 = rep_w1["rep2"],
      Rep3 = rep_w1["rep3"],
      Mean_W1 = mean(rep_w1),
      SD_W1 = sd(rep_w1)
    )
  }
)

# --------------------------------------------------
# Combine all construct results into one table
# --------------------------------------------------

w1_summary <- do.call(
  rbind,
  w1_results
)

rownames(w1_summary) <- NULL

w1_summary

# --------------------------------------------------
# Overall W1 for this model-grounding cell
# --------------------------------------------------

# Average the seven construct W1 values
# separately within each replication.

overall_w1_by_rep <- c(
  Rep1 = mean(w1_summary$Rep1),
  Rep2 = mean(w1_summary$Rep2),
  Rep3 = mean(w1_summary$Rep3)
)

overall_w1_by_rep

# Mean and SD across replications

overall_w1_mean <- mean(
  overall_w1_by_rep
)

overall_w1_sd <- sd(
  overall_w1_by_rep
)

overall_w1_mean
overall_w1_sd

# --------------------------------------------------
# RQ1: Absolute Block-Rate Difference
# --------------------------------------------------

# First calculate the human block rate.
#
# Block Decision:
# 0 = No Block
# 1 = Block
#
# Because the variable is binary, its mean is
# equal to the proportion of participants who block.

human_block_rate <- mean(
  human$`Block Decision`
)

human_block_rate

# Calculate the block rate separately
# for each synthetic replication.

synthetic_block_rates <- tapply(
  synthetic$BlockDecision,
  synthetic$rep,
  mean
)

synthetic_block_rates

# --------------------------------------------------
# Absolute Block-Rate Difference
# --------------------------------------------------

# Compare each synthetic block rate with
# the same human block rate.
#
# Lower difference = better behavioral fidelity.
# 0 = perfect match.

block_rate_difference <- abs(
  synthetic_block_rates - human_block_rate
)

block_rate_difference

# --------------------------------------------------
# Summarize Block-Rate Difference across reps
# --------------------------------------------------

block_diff_mean <- mean(
  block_rate_difference
)

block_diff_sd <- sd(
  block_rate_difference
)

block_diff_mean
block_diff_sd


# --------------------------------------------------
# Create explicit human-synthetic participant pairing
# --------------------------------------------------

# According to the study design:
# Human row 1 = Person 1
# Human row 2 = Person 2
# ...
# Human row 130 = Person 130
#
# Each synthetic replication preserves the same order:
# Synthetic row 1 = synthetic version of Person 1,
# Synthetic row 2 = synthetic version of Person 2,
# etc.

human$person_index <- seq_len(
  nrow(human)
)


# Create the same 1-130 index separately
# inside each synthetic replication.

synthetic$person_index <- ave(
  seq_len(nrow(synthetic)),
  synthetic$rep,
  FUN = seq_along
)

# Check pairing index for each replication

tapply(
  synthetic$person_index,
  synthetic$rep,
  range
)

# --------------------------------------------------
# Test MAE on one construct and one replication
# --------------------------------------------------

# Select Rep1 while preserving participant order.

rep1 <- synthetic[
  synthetic$rep == "rep1",
]

# MAE compares each matched synthetic participant
# directly with the corresponding human participant.
#
# actual    = human score
# predicted = synthetic score

mae_trust_rep1 <- Metrics::mae(
  actual = human$TrustConfirmation,
  predicted = rep1$TrustConfirmation
)

mae_trust_rep1

# --------------------------------------------------
# Manually verify Trust Confirmation MAE
# --------------------------------------------------

# Calculate the absolute error for each
# matched human-synthetic participant.

trust_absolute_errors <- abs(
  human$TrustConfirmation -
    rep1$TrustConfirmation
)

# Inspect the first few participant-level errors.

head(
  trust_absolute_errors,
  10
)

# Average the 130 absolute errors.

manual_mae_trust_rep1 <- mean(
  trust_absolute_errors
)

manual_mae_trust_rep1

mae_trust_rep1
manual_mae_trust_rep1

# --------------------------------------------------
# Calculate MAE for all constructs and all reps
# --------------------------------------------------

# This loop:
# 1. goes through each construct
# 2. compares matched human and synthetic participants
# 3. calculates MAE separately for each replication
# 4. summarizes the rep-level MAE values

mae_results <- lapply(
  construct_names,
  function(construct) {
    
    rep_mae <- sapply(
      unique(synthetic$rep),
      function(rep_name) {
        
        synthetic_rep <- synthetic[
          synthetic$rep == rep_name,
        ]
        
        Metrics::mae(
          actual = human[[construct]],
          predicted = synthetic_rep[[construct]]
        )
      }
    )
    
    data.frame(
      Construct = construct,
      Rep1 = rep_mae["rep1"],
      Rep2 = rep_mae["rep2"],
      Rep3 = rep_mae["rep3"],
      Mean_MAE = mean(rep_mae),
      SD_MAE = sd(rep_mae)
    )
  }
)

# --------------------------------------------------
# Combine MAE results into one table
# --------------------------------------------------

mae_summary <- do.call(
  rbind,
  mae_results
)

rownames(mae_summary) <- NULL

mae_summary


# --------------------------------------------------
# Overall MAE for this model-grounding cell
# --------------------------------------------------

# Average the seven construct MAE values
# separately within each replication.

overall_mae_by_rep <- c(
  Rep1 = mean(mae_summary$Rep1),
  Rep2 = mean(mae_summary$Rep2),
  Rep3 = mean(mae_summary$Rep3)
)

overall_mae_by_rep

overall_mae_mean <- mean(
  overall_mae_by_rep
)

overall_mae_sd <- sd(
  overall_mae_by_rep
)

overall_mae_mean
overall_mae_sd



# --------------------------------------------------
# Exact Agreement for Block Decision
# Rep1 only
# --------------------------------------------------

# Compare each synthetic participant's block decision
# with the matched human participant's decision.

exact_agreement_rep1 <- mean(
  human$`Block Decision` ==
    rep1$BlockDecision
)

exact_agreement_rep1


# --------------------------------------------------
# Manually verify Exact Agreement for Rep1
# --------------------------------------------------

# Count how many paired human-synthetic decisions match.

rep1_matches <- sum(
  human$`Block Decision` ==
    rep1$BlockDecision
)

rep1_matches


# Convert the number of matches into a proportion.

manual_exact_agreement_rep1 <- rep1_matches / nrow(human)

manual_exact_agreement_rep1

# --------------------------------------------------
# Exact Agreement for all replications
# --------------------------------------------------

exact_agreement_by_rep <- sapply(
  unique(synthetic$rep),
  function(rep_name) {
    
    synthetic_rep <- synthetic[
      synthetic$rep == rep_name,
    ]
    
    mean(
      human$`Block Decision` ==
        synthetic_rep$BlockDecision
    )
  }
)

exact_agreement_by_rep


# --------------------------------------------------
# Summarize Exact Agreement across reps
# --------------------------------------------------

exact_agreement_mean <- mean(
  exact_agreement_by_rep
)

exact_agreement_sd <- sd(
  exact_agreement_by_rep
)

exact_agreement_mean
exact_agreement_sd

# --------------------------------------------------
# Final RQ1 summary for this cell
# --------------------------------------------------

# Combine the four headline RQ1 metrics into
# one compact row for later comparison with
# other model-grounding cells.

rq1_cell_summary <- data.frame(
  
  Cell = "M1_flash36_demographic_t1.0",
  
  Model = "Gemini 3.6 Flash",
  
  Grounding = "Demographic",
  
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
# Save RQ1 headline result for this cell
# --------------------------------------------------

# Save the four main RQ1 metrics so this row can
# later be combined with results from all other
# model-grounding configurations.

write.csv(
  rq1_cell_summary,
  "results/RQ1_M1_flash36_demographic_summary.csv",
  row.names = FALSE
)
file.exists(
  "results/RQ1_M1_flash36_demographic_summary.csv"
)

# --------------------------------------------------
# Create results folder for this cell
# --------------------------------------------------

cell_results_dir <- file.path(
  "results",
  "M1_flash36_demographic_t1.0"
)

dir.create(
  cell_results_dir,
  recursive = TRUE,
  showWarnings = FALSE
)

dir.exists(cell_results_dir)

write.csv(
  rq1_cell_summary,
  file.path(
    cell_results_dir,
    "rq1_summary.csv"
  ),
  row.names = FALSE
)

# --------------------------------------------------
# Save construct-level W1 results
# --------------------------------------------------

write.csv(
  w1_summary,
  file.path(
    cell_results_dir,
    "w1_by_construct.csv"
  ),
  row.names = FALSE
)
file.exists(
  file.path(
    cell_results_dir,
    "w1_by_construct.csv"
  )
)

# --------------------------------------------------
# Save construct-level MAE results
# --------------------------------------------------

write.csv(
  mae_summary,
  file.path(
    cell_results_dir,
    "mae_by_construct.csv"
  ),
  row.names = FALSE
)

file.exists(
  file.path(
    cell_results_dir,
    "mae_by_construct.csv"
  )
)


# --------------------------------------------------
# Save rep-level behavioral RQ1 results
# --------------------------------------------------

behavior_summary <- data.frame(
  Rep = names(synthetic_block_rates),
  
  Synthetic_Block_Rate = as.numeric(
    synthetic_block_rates
  ),
  
  Block_Rate_Difference = as.numeric(
    block_rate_difference
  ),
  
  Exact_Agreement = as.numeric(
    exact_agreement_by_rep
  )
)

behavior_summary

write.csv(
  behavior_summary,
  file.path(
    cell_results_dir,
    "behavior_by_rep.csv"
  ),
  row.names = FALSE
)
