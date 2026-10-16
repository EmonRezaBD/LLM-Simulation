# Human Data Exploration
# CHI 2027 Synthetic Audience Analysis

library(readxl)

# Load human dataset
human <- read_excel("data/raw/Merged_IoT_inspector.xlsx")

# Basic dimensions
dim(human)
names(human)

#Data quality checks

#Number of missing values in each columns
missing_by_column <- sort(
  colSums(is.na(human)),
  decreasing = TRUE
)

# Show only columns that contain missing values
missing_by_column[missing_by_column>0]

# Check for completely duplicated rows
sum(duplicated(human))

#Check survey response ranges
numeric_columns <- sapply(human, is.numeric)

survey_ranges <- sapply(
  human[, numeric_columns],
  range,
  na.rm = TRUE
)
survey_ranges


# Basic descriptive statistics


# Experimental condition
table(human$Cond)

#Blocking Behavior
table(human$'Block Decision')

# Blocking rate
mean(human$'Block Decision')

# Age
summary(human$Age)
sd(human$Age)

# Device types
table(human$SmartDevice)

# Gender
table(human$Gender_Label)


# Blocking behavior by experimental condition
block_by_condition <- table(
  human$Cond,
  human$'Block Decision'
)
block_by_condition

# Blocking proportions within each condition

prop.table(block_by_condition, margin = 1)


# Visualization: Blocking by condition

block_rates <- tapply(
  human$`Block Decision`,
  human$Cond,
  mean
)

barplot(
  block_rates,
  ylim = c(0,1),
  main = "Blocking Rate by  Experimental Condition",
  xlab = "Condititon",
  ylab = "Proportion Blocking"
)






