# ==================================================
# RQ2 Paper Tables and Figures
# CHI 2027 Synthetic Audience Analysis
# ==================================================

# Purpose:
# Create publication-ready tables and figures for
# RQ2 Experimental Fidelity.
#
# This script does NOT recalculate RQ2 metrics.
# It reads the already validated result CSVs produced
# by RQ2_Scale_Run.R.


# --------------------------------------------------
# Step 1: Load packages
# --------------------------------------------------

library(dplyr)
library(ggplot2)


# --------------------------------------------------
# Step 2: Load validated RQ2 results
# --------------------------------------------------

# Fixed human benchmark, including confidence intervals.

human_benchmark <- read.csv(
  "results/RQ2_human_benchmark.csv",
  check.names = FALSE
)


# Full human-vs-synthetic comparison:
# 22 cells x 4 outcomes = 88 rows.

rq2_master <- read.csv(
  "results/RQ2_master_comparison.csv",
  check.names = FALSE
)


# Readable summary for the 15 main cells.

rq2_main_readable <- read.csv(
  "results/RQ2_main_readable.csv",
  check.names = FALSE
)


# --------------------------------------------------
# Step 3: Verify loaded files
# --------------------------------------------------

dim(human_benchmark)

dim(rq2_master)

dim(rq2_main_readable)

# --------------------------------------------------
# Step 4: Create compact RQ2 reporting table
# --------------------------------------------------

# This table contains only the 15 main model x
# grounding configurations.
#
# Direction, magnitude, significance, and saturation
# remain separate rather than being merged into one
# arbitrary overall score.

rq2_reporting_table <- rq2_main_readable %>%
  transmute(
    
    Model = Model,
    
    Grounding = Grounding,
    
    Reps = N_Reps,
    
    Direction_Match = paste0(
      Direction_Match_Count,
      "/4"
    ),
    
    Mean_Absolute_d_Error =
      Mean_Absolute_Difference_d,
    
    Block_Effect_Error =
      Block_Absolute_Difference,
    
    Significance_Match = paste0(
      round(
        100 * Mean_Significance_Match_Rate,
        1
      ),
      "%"
    ),
    
    Saturated_Block_Reps =
      Saturated_Block_Reps
  )


rq2_reporting_table

# --------------------------------------------------
# Step 5: Save compact reporting table
# --------------------------------------------------

write.csv(
  rq2_reporting_table,
  "results/RQ2_reporting_table.csv",
  row.names = FALSE
)


file.exists(
  "results/RQ2_reporting_table.csv"
)


# --------------------------------------------------
# Step 6: Keep only the 15 main experimental cells
# --------------------------------------------------

rq2_main <- rq2_master %>%
  filter(
    grepl("^M[123]__", Cell)
  ) %>%
  mutate(
    
    Model = case_when(
      grepl("^M1__", Cell) ~ "Gemini 3.6 Flash",
      grepl("^M2__", Cell) ~ "Gemini 3.5 Flash-Lite",
      grepl("^M3__deepseek", Cell) ~ "DeepSeek V4",
      grepl("^M3__mistral", Cell) ~ "Mistral 24B",
      grepl("^M3__qwen", Cell) ~ "Qwen 30B",
      TRUE ~ "Other"
    ),
    
    Grounding = case_when(
      grepl("behavioral-short", Cell) ~ "Behavioral",
      grepl("demographic", Cell) ~ "Demographic",
      grepl("theory-driven", Cell) ~ "Theory-Driven",
      TRUE ~ "Other"
    )
  )

# --------------------------------------------------
# Step 7: Create readable cell labels and order
# --------------------------------------------------

rq2_main <- rq2_main %>%
  mutate(
    
    Cell_Label = paste(
      Model,
      Grounding,
      sep = " — "
    )
  )

cell_order <- c(
  "Gemini 3.6 Flash — Demographic",
  "Gemini 3.6 Flash — Behavioral",
  "Gemini 3.6 Flash — Theory-Driven",
  
  "Gemini 3.5 Flash-Lite — Demographic",
  "Gemini 3.5 Flash-Lite — Behavioral",
  "Gemini 3.5 Flash-Lite — Theory-Driven",
  
  "DeepSeek V4 — Demographic",
  "DeepSeek V4 — Behavioral",
  "DeepSeek V4 — Theory-Driven",
  
  "Mistral 24B — Demographic",
  "Mistral 24B — Behavioral",
  "Mistral 24B — Theory-Driven",
  
  "Qwen 30B — Demographic",
  "Qwen 30B — Behavioral",
  "Qwen 30B — Theory-Driven"
)

rq2_main$Cell_Label <- factor(
  rq2_main$Cell_Label,
  levels = rev(cell_order)
)

# --------------------------------------------------
# Step 8: Prepare human reference intervals
# --------------------------------------------------

human_reference <- human_benchmark %>%
  select(
    Outcome,
    Human_Effect = Effect,
    Human_CI_Lower = CI_Lower,
    Human_CI_Upper = CI_Upper
  )
# --------------------------------------------------
# Step 8: Add human CI bounds only
# --------------------------------------------------

# rq2_main already contains Human_Effect.
# Therefore, only join the human CI limits here
# to avoid duplicate Human_Effect columns.

human_reference <- human_benchmark %>%
  select(
    Outcome,
    Human_CI_Lower = CI_Lower,
    Human_CI_Upper = CI_Upper
  )


rq2_plot_data <- rq2_main %>%
  left_join(
    human_reference,
    by = "Outcome"
  )
dim(rq2_plot_data)

rq2_plot_data %>%
  count(Outcome)

names(rq2_plot_data)


# --------------------------------------------------
# Step 9: Create main RQ2 effect-comparison figure
# --------------------------------------------------

# Desired outcome order for the paper.

outcome_order <- c(
  "Trust Confirmation",
  "Satisfaction",
  "Continuance Intention",
  "Block Decision"
)


rq2_plot_data$Outcome <- factor(
  rq2_plot_data$Outcome,
  levels = outcome_order
)


# Create ONE human reference row per outcome.
# This prevents the CI shading from being drawn
# repeatedly for every synthetic cell.

human_plot_reference <- human_benchmark %>%
  transmute(
    Outcome = factor(
      Outcome,
      levels = outcome_order
    ),
    Human_Effect = Effect,
    Human_CI_Lower = CI_Lower,
    Human_CI_Upper = CI_Upper
  )


rq2_main_figure <- ggplot(
  rq2_plot_data,
  aes(
    x = Mean_Effect,
    y = Cell_Label
  )
) +
  
  # -----------------------------------------------
# Human 95% CI
# -----------------------------------------------

geom_rect(
  data = human_plot_reference,
  aes(
    xmin = Human_CI_Lower,
    xmax = Human_CI_Upper,
    ymin = -Inf,
    ymax = Inf
  ),
  inherit.aes = FALSE,
  alpha = 0.06
) +
  
  # Zero-effect reference line.
  
  geom_vline(
    xintercept = 0,
    linetype = "dotted",
    linewidth = 0.5
  ) +
  
  # Human observed effect.
  
  geom_vline(
    data = human_plot_reference,
    aes(
      xintercept = Human_Effect
    ),
    inherit.aes = FALSE,
    linewidth = 0.7
  ) +
  
  # -----------------------------------------------
# Synthetic results
# -----------------------------------------------

# Mean +/- 1 SD across independent replications.

geom_errorbar(
  aes(
    xmin = Mean_Effect - SD_Effect,
    xmax = Mean_Effect + SD_Effect
  ),
  orientation = "y",
  width = 0.18,
  linewidth = 0.5
) +
  
  # Synthetic mean effect.
  
  geom_point(
    size = 2.3
  ) +
  
  # Open circle indicates that at least one
  # Block Decision replication was saturated.
  
  geom_point(
    data = rq2_plot_data %>%
      filter(
        Outcome == "Block Decision",
        Saturated_Reps > 0
      ),
    aes(
      x = Mean_Effect,
      y = Cell_Label
    ),
    inherit.aes = FALSE,
    shape = 1,
    color = "red",
    size = 4,
    stroke = 1.0
  ) +
  
  # -----------------------------------------------
# Four RQ2 outcomes
# -----------------------------------------------

facet_wrap(
  ~ Outcome,
  ncol = 2,
  scales = "free_x"
) +
  
  labs(
    x = NULL,
    y = NULL
  ) +
  
  theme_minimal(
    base_size = 12
  ) +
  
  theme(
    panel.grid.major.y =
      element_blank(),
    
    panel.grid.minor =
      element_blank(),
    
    # Outcome titles
    strip.text =
      element_text(
        face = "bold",
        size = 12
      ),
    
    # Model-grounding labels
    axis.text.y =
      element_text(
        size = 9
      ),
    
    # X-axis values
    axis.text.x =
      element_text(
        size = 9
      ),
    
    # X-axis title
    axis.title.x =
      element_text(
        size = 11
      ),
    
    plot.margin =
      margin(
        10,
        15,
        10,
        10
      )
  )


rq2_main_figure

# --------------------------------------------------
# Step 9b: Save main RQ2 figure as vector PDF
# --------------------------------------------------

# --------------------------------------------------
# Step 9b: Save main RQ2 figure
# --------------------------------------------------

dir.create(
  "figures/RQ2",
  recursive = TRUE,
  showWarnings = FALSE
)


# Vector PDF.

ggsave(
  filename =
    "figures/RQ2/RQ2_experimental_fidelity_main.pdf",
  
  plot =
    rq2_main_figure,
  
  width = 13,
  height = 8,
  
  device = cairo_pdf
)


# High-resolution PNG.

ggsave(
  filename =
    "figures/RQ2/RQ2_experimental_fidelity_main.png",
  
  plot =
    rq2_main_figure,
  
  width = 13,
  height = 8,
  
  dpi = 300
)


# Confirm both files were saved.

file.exists(
  "figures/RQ2/RQ2_experimental_fidelity_main.pdf"
)

file.exists(
  "figures/RQ2/RQ2_experimental_fidelity_main.png"
)



# --------------------------------------------------
# Step 10: Create main-paper RQ2 summary table
# --------------------------------------------------

# Keep cells in a consistent model x grounding order.

model_order <- c(
  "Gemini 3.6 Flash",
  "Gemini 3.5 Flash-Lite",
  "DeepSeek V4",
  "Mistral 24B",
  "Qwen 30B"
)

grounding_order <- c(
  "Demographic",
  "Behavioral",
  "Theory-Driven"
)


rq2_main_table <- rq2_main_readable %>%
  
  mutate(
    
    Model = factor(
      Model,
      levels = model_order
    ),
    
    Grounding = factor(
      Grounding,
      levels = grounding_order
    )
    
  ) %>%
  
  arrange(
    Model,
    Grounding
  ) %>%
  
  transmute(
    
    Model = as.character(Model),
    
    Grounding = as.character(Grounding),
    
    Reps = N_Reps,
    
    # Number of four outcomes whose effect
    # direction matches the human effect.
    Direction_Match = paste0(
      Direction_Match_Count,
      "/4"
    ),
    
    # Average absolute Cohen's d difference
    # across Trust Confirmation, Satisfaction,
    # and Continuance Intention.
    Mean_Absolute_d_Error =
      round(
        Mean_Absolute_Difference_d,
        3
      ),
    
    # Absolute difference between synthetic
    # and human Block Decision risk difference.
    Block_Effect_Error =
      round(
        Block_Absolute_Difference,
        3
      ),
    
    # Average agreement with the human
    # significance conclusion across outcomes.
    Significance_Match =
      paste0(
        round(
          100 *
            Mean_Significance_Match_Rate,
          1
        ),
        "%"
      ),
    
    # Number of Block Decision reps in which
    # every agent gave the same block response.
    Saturated_Block_Reps =
      Saturated_Block_Reps
  )


rq2_main_table

# --------------------------------------------------
# Step 11: Save main-paper table
# --------------------------------------------------

write.csv(
  rq2_main_table,
  "results/RQ2_main_paper_table.csv",
  row.names = FALSE
)

file.exists(
  "results/RQ2_main_paper_table.csv"
)



