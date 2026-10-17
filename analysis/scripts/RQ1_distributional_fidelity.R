#RQ1: RQ1 (Distributional Fidelity). Do LLM-based synthetic participants reproduce the distributions of key constructs observed in the human sample?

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






















