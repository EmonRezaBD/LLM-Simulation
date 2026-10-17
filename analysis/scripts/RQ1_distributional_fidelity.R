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



























