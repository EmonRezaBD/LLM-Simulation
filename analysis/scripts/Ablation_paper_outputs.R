# ==================================================
# Ablation Study - Paper Outputs
# CHI 2027 Synthetic Audience Analysis
# ==================================================
#
# Purpose:
# Create compact appendix outputs for the ablation
# and sensitivity analyses.
#
# Outputs:
#   Table A1: Replication stability
#   Table A2: Design-choice sensitivity
#   Figure A1: Effect of participant-specific priors
#
# This script uses already validated RQ1-RQ3 outputs.
# It does not recalculate the underlying fidelity
# metrics from raw synthetic responses.
# ==================================================


library(dplyr)
library(tidyr)
library(ggplot2)


# --------------------------------------------------
# Step 1: Output folders
# --------------------------------------------------

dir.create(
  "results/Ablation",
  recursive = TRUE,
  showWarnings = FALSE
)

dir.create(
  "figures/Ablation",
  recursive = TRUE,
  showWarnings = FALSE
)


# ==================================================
# TABLE A1
# Replication Stability
# ==================================================


# --------------------------------------------------
# Step 2: Define P0 variance-block cell
# --------------------------------------------------

p0_cell <-
  "P0__flash35__behavioral-short__t1.0__variance-block"

p0_dir <- file.path(
  "results",
  p0_cell
)


# --------------------------------------------------
# Step 3: Load P0 RQ1 replication results
# --------------------------------------------------

w1_rep <- read.csv(
  file.path(
    p0_dir,
    "rq1Result",
    "w1_by_rep.csv"
  ),
  check.names = FALSE
)


mae_rep <- read.csv(
  file.path(
    p0_dir,
    "rq1Result",
    "mae_by_rep.csv"
  ),
  check.names = FALSE
)


behavior_rep <- read.csv(
  file.path(
    p0_dir,
    "rq1Result",
    "behavior_by_rep.csv"
  ),
  check.names = FALSE
)


# Average continuous metrics within each replication.

p0_w1_by_rep <- w1_rep %>%
  group_by(Rep) %>%
  summarise(
    Mean_W1 = mean(W1),
    .groups = "drop"
  )


p0_mae_by_rep <- mae_rep %>%
  group_by(Rep) %>%
  summarise(
    Mean_MAE = mean(MAE),
    .groups = "drop"
  )


# --------------------------------------------------
# Step 4: Load P0 RQ2 replication results
# --------------------------------------------------

p0_rq2_effects <- read.csv(
  file.path(
    p0_dir,
    "rq2Result",
    "rq2_effects_by_rep.csv"
  ),
  check.names = FALSE
)


p0_rq2_block <- read.csv(
  file.path(
    p0_dir,
    "rq2Result",
    "rq2_block_by_rep.csv"
  ),
  check.names = FALSE
)


p0_rq2_continuous <- p0_rq2_effects %>%
  group_by(Outcome) %>%
  summarise(
    Mean = mean(Effect),
    SD = sd(Effect),
    Significant_Reps =
      sum(Significant_05 == "Yes"),
    Total_Reps = n(),
    .groups = "drop"
  )


p0_rq2_block_summary <- p0_rq2_block %>%
  summarise(
    Mean = mean(Effect),
    SD = sd(Effect),
    Significant_Reps =
      sum(Significant_05 == "Yes"),
    Total_Reps = n()
  )


# --------------------------------------------------
# Step 5: Load P0 RQ3 status
# --------------------------------------------------

rq3_status <- read.csv(
  "results/RQ3_run_status.csv",
  check.names = FALSE
)


p0_rq3 <- rq3_status %>%
  filter(
    Cell == p0_cell
  )


proper_sem_result <- paste0(
  sum(p0_rq3$Proper_Solution),
  "/",
  nrow(p0_rq3)
)


# --------------------------------------------------
# Step 6: Helper for Mean +/- SD
# --------------------------------------------------

format_mean_sd <- function(x) {
  
  paste0(
    sprintf("%.3f", mean(x, na.rm = TRUE)),
    " ± ",
    sprintf("%.3f", sd(x, na.rm = TRUE))
  )
}


format_effect <- function(
    mean_value,
    sd_value,
    sig_reps,
    total_reps
) {
  
  paste0(
    sprintf("%.3f", mean_value),
    " ± ",
    sprintf("%.3f", sd_value),
    "; sig. ",
    sig_reps,
    "/",
    total_reps
  )
}


# --------------------------------------------------
# Step 7: Build Table A1
# --------------------------------------------------

trust_row <- p0_rq2_continuous %>%
  filter(
    Outcome == "Trust Confirmation"
  )

satisfaction_row <- p0_rq2_continuous %>%
  filter(
    Outcome == "Satisfaction"
  )

continuance_row <- p0_rq2_continuous %>%
  filter(
    Outcome == "Continuance Intention"
  )


table_A1 <- data.frame(
  
  Fidelity_Level = c(
    "RQ1: Population attitude",
    "RQ1: Individual attitude",
    "RQ1: Population behavior",
    "RQ1: Population behavior",
    "RQ1: Individual behavior",
    "RQ2: Experimental effect",
    "RQ2: Experimental effect",
    "RQ2: Experimental effect",
    "RQ2: Experimental effect",
    "RQ3: Structural fidelity"
  ),
  
  Metric = c(
    "Mean W1",
    "Mean MAE",
    "Synthetic block rate",
    "Block-rate difference",
    "Exact agreement",
    "Trust Confirmation (d)",
    "Satisfaction (d)",
    "Continuance Intention (d)",
    "Block Decision (Delta p)",
    "Proper SEM solutions"
  ),
  
  Result = c(
    
    format_mean_sd(
      p0_w1_by_rep$Mean_W1
    ),
    
    format_mean_sd(
      p0_mae_by_rep$Mean_MAE
    ),
    
    format_mean_sd(
      behavior_rep$Synthetic_Block_Rate
    ),
    
    format_mean_sd(
      behavior_rep$Block_Rate_Difference
    ),
    
    format_mean_sd(
      behavior_rep$Exact_Agreement
    ),
    
    format_effect(
      trust_row$Mean,
      trust_row$SD,
      trust_row$Significant_Reps,
      trust_row$Total_Reps
    ),
    
    format_effect(
      satisfaction_row$Mean,
      satisfaction_row$SD,
      satisfaction_row$Significant_Reps,
      satisfaction_row$Total_Reps
    ),
    
    format_effect(
      continuance_row$Mean,
      continuance_row$SD,
      continuance_row$Significant_Reps,
      continuance_row$Total_Reps
    ),
    
    format_effect(
      p0_rq2_block_summary$Mean,
      p0_rq2_block_summary$SD,
      p0_rq2_block_summary$Significant_Reps,
      p0_rq2_block_summary$Total_Reps
    ),
    
    proper_sem_result
  ),
  
  stringsAsFactors = FALSE
)


cat("\n===== TABLE A1: REPLICATION STABILITY =====\n")

print(
  as_tibble(table_A1),
  n = Inf,
  width = Inf
)


write.csv(
  table_A1,
  "results/Ablation/Table_A1_replication_stability.csv",
  row.names = FALSE
)


# ==================================================
# TABLE A2
# Design-Choice Sensitivity
# ==================================================


# ==================================================
# TABLE A2
# History + Temperature Sensitivity
# ==================================================


# --------------------------------------------------
# Step 8: Define Table A2 conditions
# --------------------------------------------------

# Priors are excluded from Table A2 because
# they are shown separately in Figure A1.

table_A2_map <- data.frame(
  
  Order = 1:6,
  
  Design_Factor = c(
    "Conversation history",
    "Conversation history",
    "Conversation history",
    "Temperature",
    "Temperature",
    "Temperature"
  ),
  
  Setting = c(
    "History off",
    "Answer-only history",
    "Thought replay",
    "T = 0.0",
    "T = 0.7",
    "T = 1.0"
  ),
  
  Cell = c(
    "A1__flash36__behavioral-short__t1.0__history-off",
    "M1__flash36__behavioral-short__t1.0",
    "A2__flash36__behavioral-short__t1.0__thoughts-replayed",
    "A3__flash36__behavioral-short__t0.0",
    "A4__flash36__behavioral-short__t0.7",
    "M1__flash36__behavioral-short__t1.0"
  ),
  
  stringsAsFactors = FALSE
)


# Priors are kept separately for Figure A1.

prior_figure_map <- data.frame(
  
  Grounding = c(
    "Behavioral",
    "Behavioral",
    "Demographic",
    "Demographic"
  ),
  
  Prior_Status = c(
    "Without priors",
    "With priors",
    "Without priors",
    "With priors"
  ),
  
  Cell = c(
    "M1__flash36__behavioral-short__t1.0",
    "P4__flash36__behavioral-short__t1.0__priors",
    "M1__flash36__demographic__t1.0",
    "P4__flash36__demographic__t1.0__priors"
  ),
  
  stringsAsFactors = FALSE
)


# All cells needed for either Table A2 or Figure A1.

all_design_cells <- unique(
  c(
    table_A2_map$Cell,
    prior_figure_map$Cell
  )
)


# --------------------------------------------------
# Step 9: Load RQ1 summaries
# --------------------------------------------------

design_rq1 <- bind_rows(
  
  lapply(
    
    all_design_cells,
    
    function(cell_id) {
      
      file_path <- file.path(
        "results",
        cell_id,
        "rq1Result",
        "rq1_summary.csv"
      )
      
      
      if (!file.exists(file_path)) {
        
        stop(
          paste(
            "Missing RQ1 result:",
            file_path
          )
        )
      }
      
      
      x <- read.csv(
        file_path,
        check.names = FALSE
      )
      
      x$Cell <- cell_id
      
      x
    }
  )
) %>%
  
  select(
    Cell,
    Mean_W1,
    Mean_MAE,
    Block_Rate_Difference,
    Exact_Agreement
  )


# --------------------------------------------------
# Step 10: Load and summarize RQ2
# --------------------------------------------------

rq2_master <- read.csv(
  "results/RQ2_master_comparison.csv",
  check.names = FALSE
)


design_rq2 <- rq2_master %>%
  
  filter(
    Cell %in% all_design_cells
  ) %>%
  
  group_by(Cell) %>%
  
  summarise(
    
    Mean_Abs_d_Error =
      mean(
        Absolute_Difference[
          Outcome != "Block Decision"
        ],
        na.rm = TRUE
      ),
    
    Block_Effect_Error =
      Absolute_Difference[
        Outcome == "Block Decision"
      ][1],
    
    Significance_Match =
      mean(
        Significance_Match_Rate,
        na.rm = TRUE
      ),
    
    .groups = "drop"
  )


# --------------------------------------------------
# Step 11: Verify RQ3 structural result
# --------------------------------------------------

# We do not repeat Proper SEM in Table A2 because
# all history and temperature settings produced
# zero proper solutions.

rq3_summary <- read.csv(
  "results/RQ3_final_summary.csv",
  check.names = FALSE
)


table_A2_rq3_check <- table_A2_map %>%
  
  left_join(
    
    rq3_summary %>%
      select(
        Cell,
        N_Reps,
        Proper_Reps
      ),
    
    by = "Cell"
  )


cat("\n===== TABLE A2 RQ3 CHECK =====\n")

print(
  as_tibble(table_A2_rq3_check),
  n = Inf,
  width = Inf
)


# Verify that no condition produced a proper SEM.

stopifnot(
  all(
    table_A2_rq3_check$Proper_Reps == 0
  )
)


# ==================================================
# TABLE A2
# ==================================================


# --------------------------------------------------
# Step 12: Build compact Table A2
# --------------------------------------------------

table_A2 <- table_A2_map %>%
  
  left_join(
    design_rq1,
    by = "Cell"
  ) %>%
  
  left_join(
    design_rq2,
    by = "Cell"
  ) %>%
  
  arrange(Order) %>%
  
  transmute(
    
    Design_Factor,
    
    Setting,
    
    Mean_W1 =
      round(Mean_W1, 3),
    
    Mean_MAE =
      round(Mean_MAE, 3),
    
    Block_Rate_Difference =
      round(
        Block_Rate_Difference,
        3
      ),
    
    Exact_Agreement =
      round(
        Exact_Agreement,
        3
      ),
    
    Mean_Absolute_d_Error =
      round(
        Mean_Abs_d_Error,
        3
      ),
    
    Block_Effect_Error =
      round(
        Block_Effect_Error,
        3
      ),
    
    Significance_Match_Percent =
      round(
        100 * Significance_Match,
        1
      )
  )


cat(
  "\n===== TABLE A2: HISTORY + TEMPERATURE =====\n"
)

print(
  as_tibble(table_A2),
  n = Inf,
  width = Inf
)


write.csv(
  table_A2,
  "results/Ablation/Table_A2_design_choice_sensitivity.csv",
  row.names = FALSE
)


# ==================================================
# FIGURE A1
# Participant-Specific Priors
# ==================================================


# --------------------------------------------------
# Step 13: Prepare priors figure data
# --------------------------------------------------

prior_plot_data <- prior_figure_map %>%
  
  left_join(
    design_rq1,
    by = "Cell"
  ) %>%
  
  left_join(
    design_rq2,
    by = "Cell"
  ) %>%
  
  select(
    Grounding,
    Prior_Status,
    Mean_W1,
    Mean_MAE,
    Mean_Abs_d_Error
  ) %>%
  
  pivot_longer(
    
    cols = c(
      Mean_W1,
      Mean_MAE,
      Mean_Abs_d_Error
    ),
    
    names_to = "Metric",
    values_to = "Value"
  ) %>%
  
  mutate(
    
    Prior_Status = factor(
      Prior_Status,
      levels = c(
        "Without priors",
        "With priors"
      )
    ),
    
    Grounding = factor(
      Grounding,
      levels = c(
        "Behavioral",
        "Demographic"
      )
    ),
    
    Metric = factor(
      Metric,
      levels = c(
        "Mean_W1",
        "Mean_MAE",
        "Mean_Abs_d_Error"
      ),
      labels = c(
        "Mean W1",
        "Mean MAE",
        "Mean absolute d error"
      )
    )
  )


# --------------------------------------------------
# Step 14: Create Figure A1
# Grouped bar chart
# --------------------------------------------------

figure_A1 <- ggplot(
  prior_plot_data,
  aes(
    x = Grounding,
    y = Value,
    fill = Prior_Status
  )
) +
  
  geom_col(
    position = position_dodge(width = 0.75),
    width = 0.65
  ) +
  
  # Show exact value above each bar
  geom_text(
    aes(
      label = sprintf("%.3f", Value)
    ),
    position = position_dodge(width = 0.75),
    vjust = -0.4,
    size = 3.5
  ) +
  
  scale_fill_manual(
    values = c(
      "Without priors" = "#B0C4DE",
      "With priors" = "#708DAA"
    )
  ) +
  
  facet_wrap(
    ~ Metric,
    nrow = 1,
    scales = "free_y"
  ) +
  
  labs(
    x = NULL,
    y = "Error relative to human data",
    fill = NULL
  ) +
  
  theme_minimal(
    base_size = 11
  ) +
  
  theme(
    
    panel.grid.minor =
      element_blank(),
    
    strip.text =
      element_text(
        face = "bold"
      ),
    
    axis.text.x =
      element_text(
        face = "bold"
      ),
    
    legend.position =
      "bottom"
  ) +
  
  coord_cartesian(
    clip = "off"
  )


figure_A1


# --------------------------------------------------
# Step 15: Save Figure A1
# --------------------------------------------------

ggsave(
  filename =
    "figures/Ablation/Figure_A1_participant_priors.png",
  plot = figure_A1,
  width = 11,
  height = 4,
  dpi = 300
)


ggsave(
  filename =
    "figures/Ablation/Figure_A1_participant_priors.pdf",
  plot = figure_A1,
  width = 11,
  height = 4
)

# --------------------------------------------------
# Step 16: Verify outputs
# --------------------------------------------------

file.exists(
  "results/Ablation/Table_A1_replication_stability.csv"
)

file.exists(
  "results/Ablation/Table_A2_design_choice_sensitivity.csv"
)

file.exists(
  "figures/Ablation/Figure_A1_participant_priors.png"
)

file.exists(
  "figures/Ablation/Figure_A1_participant_priors.pdf"
)