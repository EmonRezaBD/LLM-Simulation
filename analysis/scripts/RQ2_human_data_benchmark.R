# ==================================================
# RQ2 Human Data Benchmark
# CHI 2027 Synthetic Audience Analysis
# ==================================================

# Purpose:
# Create the fixed human benchmark for RQ2
# (Experimental Fidelity).
#
# RQ2 asks whether synthetic audiences reproduce
# the effect of the experimental manipulation:
#
# HighAd vs LowAd
#
# We evaluate four dependent variables:
#
# Attitudinal outcomes:
# 1. Trust Confirmation
# 2. Satisfaction
#
# Behavior proxies:
# 3. Continuance Intention
# 4. Block Decision
#
# Continuance Intention is a behavioral-intention
# measure used as a proxy for later use behavior.
#
# All experimental effects will be defined as:
#
# HighAd - LowAd


# --------------------------------------------------
# Step 1: Load package
# --------------------------------------------------

library(readxl)


# --------------------------------------------------
# Step 2: Load human data
# --------------------------------------------------

human <- read_excel(
  "data/raw/Merged_IoT_Inspector.xlsx"
)

dim(human)

# --------------------------------------------------
# Step 3: Create RQ2 outcome variables
# --------------------------------------------------

# Attitudinal outcome 1:
# Trust Confirmation
#
# TConfirmation2 is excluded according to our
# final construct-scoring rule.

human$TrustConfirmation <- rowMeans(
  human[, c(
    "TConfirmation1",
    "TConfirmation3",
    "TConfirmation4",
    "TConfirmation5"
  )]
)
# Attitudinal outcome 2:
# Satisfaction

human$Satisfaction <- rowMeans(
  human[, c(
    "TValue1",
    "TValue2",
    "TValue3"
  )]
)


# Behavior proxy 1:
# Continuance Intention

human$ContinuanceIntention <- rowMeans(
  human[, c(
    "TIntention1",
    "TIntention2",
    "TIntention3"
  )]
)


# Behavior proxy 2:
# Block Decision

human$BlockDecision <- human$`Block Decision`

# --------------------------------------------------
# Step 4: Check experimental conditions
# --------------------------------------------------

table(
  human$Cond,
  useNA = "ifany"
)
# --------------------------------------------------
# Step 5: Human outcome means by condition
# --------------------------------------------------

human_condition_means <- aggregate(
  cbind(
    TrustConfirmation,
    Satisfaction,
    ContinuanceIntention,
    BlockDecision
  ) ~ Cond,
  data = human,
  FUN = mean
)

human_condition_means

dim(human)

table(human$Cond)

human_condition_means

# --------------------------------------------------
# Step 6: Calculate raw HighAd - LowAd differences
# --------------------------------------------------

# These raw differences help us verify the
# direction of the experimental manipulation
# before calculating standardized effect sizes.

highad_means <- human_condition_means[
  human_condition_means$Cond == "HighAd",
]
lowad_means <- human_condition_means[
  human_condition_means$Cond == "LowAd",
]
human_raw_effects <- data.frame(
  
  Outcome = c(
    "Trust Confirmation",
    "Satisfaction",
    "Continuance Intention",
    "Block Decision"
  ),
  HighAd_Mean = c(
    highad_means$TrustConfirmation,
    highad_means$Satisfaction,
    highad_means$ContinuanceIntention,
    highad_means$BlockDecision
  ),
  LowAd_Mean = c(
    lowad_means$TrustConfirmation,
    lowad_means$Satisfaction,
    lowad_means$ContinuanceIntention,
    lowad_means$BlockDecision
  )
  
)
# Define every effect consistently as:
# HighAd - LowAd

human_raw_effects$Raw_Difference <-
  human_raw_effects$HighAd_Mean -
  human_raw_effects$LowAd_Mean


human_raw_effects

# --------------------------------------------------
# Step 7: Calculate human Cohen's d
# --------------------------------------------------

# Cohen's d measures the standardized difference
# between HighAd and LowAd.
#
# We explicitly provide HighAd first and LowAd second
# so that the direction is always:
#
# HighAd - LowAd
#
# Negative d:
# HighAd has a lower mean than LowAd.
#
# Positive d:
# HighAd has a higher mean than LowAd.


# Trust Confirmation

d_trust <- effectsize::cohens_d(
  human$TrustConfirmation[human$Cond == "HighAd"],
  human$TrustConfirmation[human$Cond == "LowAd"],
  pooled_sd = TRUE,
  ci = 0.95
)

d_trust


# Satisfaction

d_satisfaction <- effectsize::cohens_d(
  human$Satisfaction[human$Cond == "HighAd"],
  human$Satisfaction[human$Cond == "LowAd"],
  pooled_sd = TRUE,
  ci = 0.95
)

d_satisfaction


# Continuance Intention
# This is treated as a behavioral-intention
# proxy for later use behavior.

d_continuance <- effectsize::cohens_d(
  human$ContinuanceIntention[human$Cond == "HighAd"],
  human$ContinuanceIntention[human$Cond == "LowAd"],
  pooled_sd = TRUE,
  ci = 0.95
)

d_continuance

d_trust
d_satisfaction
d_continuance

#Block Decision risk difference

# Count how many participants blocked in each condition
block_high <- sum(
  human$BlockDecision[human$Cond == "HighAd"] == 1
)

block_low <- sum(
  human$BlockDecision[human$Cond == "LowAd"] == 1
)


# Total participants in each condition

n_high <- sum(human$Cond == "HighAd")
n_low  <- sum(human$Cond == "LowAd")

# Blocking proportions

p_high <- block_high / n_high
p_low  <- block_low / n_low


# Risk difference:
# HighAd - LowAd

risk_difference <- p_high - p_low


block_high
block_low

p_high
p_low

risk_difference

#Step 9: 95% CI and p-value for risk difference
block_test <- prop.test(
  x = c(block_high, block_low),
  n = c(n_high, n_low),
  alternative = "two.sided",
  conf.level = 0.95
)
block_test

risk_difference
block_test


# --------------------------------------------------
# Step 10: Create clean human RQ2 benchmark table
# --------------------------------------------------

# Convert Cohen's d results to regular data frames
# so that we can extract the effect and CI values.

d_trust_df <- as.data.frame(d_trust)
d_satisfaction_df <- as.data.frame(d_satisfaction)
d_continuance_df <- as.data.frame(d_continuance)


# Create one benchmark table for all four RQ2 outcomes.

human_rq2_benchmark <- data.frame(
  
  Outcome = c(
    "Trust Confirmation",
    "Satisfaction",
    "Continuance Intention",
    "Block Decision"
  ),
  
  Outcome_Type = c(
    "Attitude",
    "Attitude",
    "Behavior Proxy",
    "Behavior Proxy"
  ),
  
  Metric = c(
    "Cohen's d",
    "Cohen's d",
    "Cohen's d",
    "Risk Difference"
  ),
  
  HighAd_Mean = c(
    highad_means$TrustConfirmation,
    highad_means$Satisfaction,
    highad_means$ContinuanceIntention,
    highad_means$BlockDecision
  ),
  
  LowAd_Mean = c(
    lowad_means$TrustConfirmation,
    lowad_means$Satisfaction,
    lowad_means$ContinuanceIntention,
    lowad_means$BlockDecision
  ),
  
  Effect = c(
    d_trust_df$Cohens_d,
    d_satisfaction_df$Cohens_d,
    d_continuance_df$Cohens_d,
    risk_difference
  ),
  
  CI_Lower = c(
    d_trust_df$CI_low,
    d_satisfaction_df$CI_low,
    d_continuance_df$CI_low,
    block_test$conf.int[1]
  ),
  
  CI_Upper = c(
    d_trust_df$CI_high,
    d_satisfaction_df$CI_high,
    d_continuance_df$CI_high,
    block_test$conf.int[2]
  )
)


# --------------------------------------------------
# Step 11: Add direction and significance
# --------------------------------------------------

# Direction is based on HighAd - LowAd.

human_rq2_benchmark$Direction <- ifelse(
  human_rq2_benchmark$Effect < 0,
  "Negative",
  ifelse(
    human_rq2_benchmark$Effect > 0,
    "Positive",
    "Zero"
  )
)


# If the 95% CI includes zero, the effect is
# not statistically significant at alpha = .05.

human_rq2_benchmark$Significant_05 <- ifelse(
  human_rq2_benchmark$CI_Lower > 0 |
    human_rq2_benchmark$CI_Upper < 0,
  "Yes",
  "No"
)


# Inspect final benchmark

human_rq2_benchmark

# --------------------------------------------------
# Step 12: Save human RQ2 benchmark
# --------------------------------------------------

write.csv(
  human_rq2_benchmark,
  "results/RQ2_human_benchmark.csv",
  row.names = FALSE
)


# Verify that the file was created

file.exists(
  "results/RQ2_human_benchmark.csv"
)
