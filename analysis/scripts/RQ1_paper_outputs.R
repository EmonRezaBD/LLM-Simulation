# ==================================================
# RQ1 Paper Outputs
# CHI 2027 Synthetic Audience Analysis
# ==================================================

library(dplyr)
library(ggplot2)
library(tidyr)
library(patchwork)

# --------------------------------------------------
# Step 1: Define the 22 RQ1 cells
# --------------------------------------------------

cell_ids <- c(
  "A1__flash36__behavioral-short__t1.0__history-off",
  "A2__flash36__behavioral-short__t1.0__thoughts-replayed",
  "A3__flash36__behavioral-short__t0.0",
  "A4__flash36__behavioral-short__t0.7",
  
  "M1__flash36__behavioral-short__t1.0",
  "M1__flash36__demographic__t1.0",
  "M1__flash36__theory-driven__t1.0",
  
  "M2__flashlite35__behavioral-short__t1.0",
  "M2__flashlite35__demographic__t1.0",
  "M2__flashlite35__theory-driven__t1.0",
  
  "M3__deepseekv4__behavioral-short__t1.0",
  "M3__deepseekv4__demographic__t1.0",
  "M3__deepseekv4__theory-driven__t1.0",
  
  "M3__mistral24b__behavioral-short__t1.0",
  "M3__mistral24b__demographic__t1.0",
  "M3__mistral24b__theory-driven__t1.0",
  
  "M3__qwen30b__behavioral-short__t1.0",
  "M3__qwen30b__demographic__t1.0",
  "M3__qwen30b__theory-driven__t1.0",
  
  "P0__flash35__behavioral-short__t1.0__variance-block",
  "P4__flash36__behavioral-short__t1.0__priors",
  "P4__flash36__demographic__t1.0__priors"
)


# --------------------------------------------------
# Step 2: Read RQ1 summary from every cell
# --------------------------------------------------

# Each cell already contains the validated
# RQ1 analysis results.
#
# We use the results-folder name as the authoritative
# cell identifier because some older rq1_summary.csv
# files contain inconsistent Cell/Model/Grounding
# metadata.

rq1_master <- bind_rows(
  lapply(
    cell_ids,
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
            "Missing RQ1 summary:",
            file_path
          )
        )
      }
      
      cell_result <- read.csv(
        file_path,
        check.names = FALSE
      )
      
      # Replace saved cell metadata with
      # the correct folder identifier.
      cell_result$Cell <- cell_id
      
      cell_result
    }
  )
)


# --------------------------------------------------
# Step 3: Verify the RQ1 master table
# --------------------------------------------------

# Expected:
# 22 cells
# 11 summary columns.

dim(rq1_master)

names(rq1_master)


# Confirm all 22 cells are unique.

length(
  unique(rq1_master$Cell)
)

anyDuplicated(
  rq1_master$Cell
)


# Check for missing values.

colSums(
  is.na(rq1_master)
)


# Stop if the master table is incomplete.

if (nrow(rq1_master) != 22) {
  stop(
    "RQ1 master table should contain exactly 22 cells."
  )
}

if (length(unique(rq1_master$Cell)) != 22) {
  stop(
    "RQ1 master table contains duplicate or missing cells."
  )
}


# --------------------------------------------------
# Step 4: Create the 15 main model-grounding cells
# --------------------------------------------------

# Main-paper analysis includes:
#
# 5 models x 3 grounding strategies = 15 cells.
#
# A* and P* configurations are supplementary
# and will be reported in the appendix.

rq1_main <- rq1_master %>%
  
  filter(
    grepl(
      "^M[123]__",
      Cell
    )
  ) %>%
  
  mutate(
    
    # Derive clean model names directly
    # from the authoritative Cell identifier.
    
    Model = case_when(
      grepl("^M1__", Cell) ~
        "Gemini 3.6 Flash",
      
      grepl("^M2__", Cell) ~
        "Gemini 3.5 Flash-Lite",
      
      grepl("^M3__deepseek", Cell) ~
        "DeepSeek V4",
      
      grepl("^M3__mistral", Cell) ~
        "Mistral 24B",
      
      grepl("^M3__qwen", Cell) ~
        "Qwen 30B",
      
      TRUE ~
        "Other"
    ),
    
    # Derive clean grounding labels.
    
    Grounding = case_when(
      grepl("behavioral-short", Cell) ~
        "Behavioral",
      
      grepl("demographic", Cell) ~
        "Demographic",
      
      grepl("theory-driven", Cell) ~
        "Theory-Driven",
      
      TRUE ~
        "Other"
    )
  )


# Verify exactly 15 main cells.

dim(rq1_main)

table(
  rq1_main$Model,
  rq1_main$Grounding
)


if (nrow(rq1_main) != 15) {
  stop(
    "RQ1 main analysis should contain exactly 15 cells."
  )
}


# --------------------------------------------------
# Step 5: Add number of replications
# --------------------------------------------------

# Replication counts are obtained from the
# saved rep-level W1 output for each cell.

rep_counts <- bind_rows(
  lapply(
    rq1_main$Cell,
    function(cell_id) {
      
      file_path <- file.path(
        "results",
        cell_id,
        "rq1Result",
        "w1_by_rep.csv"
      )
      
      if (!file.exists(file_path)) {
        stop(
          paste(
            "Missing W1 replication file:",
            file_path
          )
        )
      }
      
      rep_data <- read.csv(
        file_path,
        check.names = FALSE
      )
      
      data.frame(
        Cell = cell_id,
        
        N_Reps = length(
          unique(
            rep_data$Rep
          )
        )
      )
    }
  )
)


# Add replication counts to the main data.

rq1_main <- rq1_main %>%
  left_join(
    rep_counts,
    by = "Cell"
  )


# Inspect replication counts.

rq1_main %>%
  select(
    Model,
    Grounding,
    N_Reps
  )


# --------------------------------------------------
# Step 6: Create main-paper RQ1 summary table
# --------------------------------------------------

# Keep the same model and grounding order
# throughout the Results section.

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


rq1_main_table <- rq1_main %>%
  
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
    
    Model =
      as.character(Model),
    
    Grounding =
      as.character(Grounding),
    
    Reps =
      N_Reps,
    
    
    # -----------------------------
    # Population-level fidelity
    # -----------------------------
    
    # Lower W1 = better population
    # distributional fidelity.
    
    Mean_W1 =
      round(
        Mean_W1,
        3
      ),
    
    SD_W1 =
      round(
        SD_W1,
        3
      ),
    
    
    # Lower block-rate difference =
    # closer to the human block rate.
    
    Block_Rate_Diff =
      round(
        Block_Rate_Difference,
        3
      ),
    
    SD_Block_Rate_Diff =
      round(
        SD_Block_Rate_Difference,
        3
      ),
    
    
    # -----------------------------
    # Individual-level fidelity
    # -----------------------------
    
    # Lower MAE = closer to the
    # corresponding human participant.
    
    Mean_MAE =
      round(
        Mean_MAE,
        3
      ),
    
    SD_MAE =
      round(
        SD_MAE,
        3
      ),
    
    
    # Higher exact agreement =
    # better matched Block Decision.
    
    Exact_Agreement =
      round(
        Exact_Agreement,
        3
      ),
    
    SD_Exact_Agreement =
      round(
        SD_Exact_Agreement,
        3
      )
  )


# Inspect main-paper table.

rq1_main_table


# --------------------------------------------------
# Step 7: Save main-paper RQ1 table
# --------------------------------------------------

write.csv(
  rq1_main_table,
  "results/RQ1_main_paper_table.csv",
  row.names = FALSE
)

file.exists(
  "results/RQ1_main_paper_table.csv"
)


# --------------------------------------------------
# Step 8: Validate RQ1 metric ranges
# --------------------------------------------------

# Continuous construct scores range from 1 to 7.
#
# Therefore:
# W1 and MAE must fall within [0, 6].
#
# Block-rate difference and exact agreement
# must fall within [0, 1].
#
# Standard deviations cannot be negative.

rq1_validation <- data.frame(
  
  Check = c(
    "Mean W1 outside [0, 6]",
    "Negative SD W1",
    "Block-rate difference outside [0, 1]",
    "Negative block-rate SD",
    "Mean MAE outside [0, 6]",
    "Negative SD MAE",
    "Exact agreement outside [0, 1]",
    "Negative exact-agreement SD"
  ),
  
  Invalid_Rows = c(
    
    sum(
      rq1_main$Mean_W1 < 0 |
        rq1_main$Mean_W1 > 6
    ),
    
    sum(
      rq1_main$SD_W1 < 0
    ),
    
    sum(
      rq1_main$Block_Rate_Difference < 0 |
        rq1_main$Block_Rate_Difference > 1
    ),
    
    sum(
      rq1_main$SD_Block_Rate_Difference < 0
    ),
    
    sum(
      rq1_main$Mean_MAE < 0 |
        rq1_main$Mean_MAE > 6
    ),
    
    sum(
      rq1_main$SD_MAE < 0
    ),
    
    sum(
      rq1_main$Exact_Agreement < 0 |
        rq1_main$Exact_Agreement > 1
    ),
    
    sum(
      rq1_main$SD_Exact_Agreement < 0
    )
  )
)


rq1_validation


# Stop if any invalid metric values are detected.

if (any(rq1_validation$Invalid_Rows > 0)) {
  stop(
    "One or more RQ1 metrics are mathematically invalid."
  )
}


# --------------------------------------------------
# Step 9: Prepare RQ1 heatmap data
# --------------------------------------------------

# Use the same model-grounding ordering
# as RQ2.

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


rq1_heatmap <- rq1_main %>%
  
  mutate(
    
    Cell_Label = paste(
      Model,
      Grounding,
      sep = " — "
    )
  ) %>%
  
  select(
    Cell_Label,
    Mean_W1,
    Block_Rate_Difference,
    Mean_MAE,
    Exact_Agreement
  ) %>%
  
  pivot_longer(
    cols = -Cell_Label,
    names_to = "Metric",
    values_to = "Value"
  )


# --------------------------------------------------
# Step 10: Prepare raw values for heatmaps
# --------------------------------------------------

rq1_heatmap <- rq1_heatmap %>%
  
  mutate(
    
    Metric_Label = recode(
      Metric,
      
      Mean_W1 =
        "Mean W1 ↓",
      
      Block_Rate_Difference =
        "Block-rate difference ↓",
      
      Mean_MAE =
        "Mean MAE ↓",
      
      Exact_Agreement =
        "Exact agreement ↑"
    ),
    
    
    # Print the original metric value
    # inside each heatmap cell.
    
    Value_Label =
      sprintf(
        "%.3f",
        Value
      )
  )


# Set row order.

rq1_heatmap$Cell_Label <- factor(
  rq1_heatmap$Cell_Label,
  levels = rev(cell_order)
)


# Verify data.

dim(rq1_heatmap)

range(
  rq1_heatmap$Value,
  na.rm = TRUE
)


# --------------------------------------------------
# Step 11: Create separate metric datasets
#          and readable text colors
# --------------------------------------------------

heatmap_w1 <- rq1_heatmap %>%
  filter(
    Metric == "Mean_W1"
  ) %>%
  mutate(
    Darkness =
      1 - (Value - min(Value)) /
      (max(Value) - min(Value)),
    
    Text_Color =
      ifelse(Darkness >= 0.50, "white", "black")
  )


heatmap_block <- rq1_heatmap %>%
  filter(
    Metric == "Block_Rate_Difference"
  ) %>%
  mutate(
    Darkness =
      1 - (Value - min(Value)) /
      (max(Value) - min(Value)),
    
    Text_Color =
      ifelse(Darkness >= 0.50, "white", "black")
  )


heatmap_mae <- rq1_heatmap %>%
  filter(
    Metric == "Mean_MAE"
  ) %>%
  mutate(
    Darkness =
      1 - (Value - min(Value)) /
      (max(Value) - min(Value)),
    
    Text_Color =
      ifelse(Darkness >= 0.50, "white", "black")
  )


heatmap_exact <- rq1_heatmap %>%
  filter(
    Metric == "Exact_Agreement"
  ) %>%
  mutate(
    Darkness =
      (Value - min(Value)) /
      (max(Value) - min(Value)),
    
    Text_Color =
      ifelse(Darkness >= 0.50, "white", "black")
  )


# --------------------------------------------------
# Step 12: Common heatmap theme
# --------------------------------------------------

heatmap_theme <- theme_minimal(
  base_size = 11
) +
  
  theme(
    
    panel.grid =
      element_blank(),
    
    axis.title =
      element_blank(),
    
    axis.text.x =
      element_blank(),
    
    axis.ticks.x =
      element_blank(),
    
    axis.text.y =
      element_text(
        size = 8.5
      ),
    
    plot.title =
      element_text(
        face = "bold",
        size = 10,
        hjust = 0.5
      ),
    
    legend.title =
      element_text(
        size = 8
      ),
    
    legend.text =
      element_text(
        size = 7
      ),
    
    legend.position =
      "bottom"
  )


# --------------------------------------------------
# Step 13A: Population-level Mean W1
# --------------------------------------------------

p_w1 <- ggplot(
  heatmap_w1,
  aes(
    x = 1,
    y = Cell_Label,
    fill = Value
  )
) +
  
  geom_tile(
    color = "white",
    linewidth = 0.5
  ) +
  
  geom_text(
    aes(
      label = Value_Label,
      color = Text_Color
    ),
    size = 3.3
  ) +
  
  scale_color_identity() +
  # Lower W1 is better.
  # Darker cells indicate better observed values.
  #
  # The color scale uses the observed
  # raw W1 range, not a normalized score.
  
  scale_fill_gradient(
    low = "#08306B",
    high = "grey95",
    limits = range(
      heatmap_w1$Value,
      na.rm = TRUE
    ),
    name = "Mean W1",
    guide = guide_colourbar(
      title.position = "bottom",
      title.hjust = 0.5
    )
  ) +
  
  labs(
    title = "Population\nMean W1 ↓"
  ) +
  
  heatmap_theme


# --------------------------------------------------
# Step 13B: Population-level Block-rate difference
# --------------------------------------------------

p_block <- ggplot(
  heatmap_block,
  aes(
    x = 1,
    y = Cell_Label,
    fill = Value
  )
) +
  
  geom_tile(
    color = "white",
    linewidth = 0.5
  ) +
  
  geom_text(
    aes(
      label = Value_Label,
      color = Text_Color
    ),
    size = 3.3
  ) +
  
  scale_color_identity() +
  
  # Lower block-rate difference is better.
  #
  # The color scale uses the observed
  # raw block-rate-difference range.
  
  scale_fill_gradient(
    low = "#08306B",
    high = "grey95",
    limits = range(
      heatmap_block$Value,
      na.rm = TRUE
    ),
    name = "Block-rate\ndifference",
    guide = guide_colourbar(
      title.position = "bottom",
      title.hjust = 0.5
    )
  ) +
  
  labs(
    title = "Population\nBlock-rate difference ↓"
  ) +
  
  heatmap_theme +
  
  theme(
    axis.text.y =
      element_blank()
  )


# --------------------------------------------------
# Step 13C: Individual-level Mean MAE
# --------------------------------------------------

p_mae <- ggplot(
  heatmap_mae,
  aes(
    x = 1,
    y = Cell_Label,
    fill = Value
  )
) +
  
  geom_tile(
    color = "white",
    linewidth = 0.5
  ) +
  
  geom_text(
    aes(
      label = Value_Label,
      color = Text_Color
    ),
    size = 3.3
  ) +
  
  scale_color_identity() +
  
  # Lower MAE is better.
  #
  # The color scale uses the observed
  # raw MAE range.
  
  scale_fill_gradient(
    low = "#08306B",
    high = "grey95",
    limits = range(
      heatmap_mae$Value,
      na.rm = TRUE
    ),
    name = "Mean MAE",
    guide = guide_colourbar(
      title.position = "bottom",
      title.hjust = 0.5
    )
    
  ) +
  
  labs(
    title = "Individual\nMean MAE ↓"
  ) +
  
  heatmap_theme +
  
  theme(
  axis.text.y =
   element_blank()
  )
# theme(
#   axis.text.y = element_text(size = 8.5) #for 2 coumn
# )


# --------------------------------------------------
# Step 13D: Individual-level Exact Agreement
# --------------------------------------------------

p_exact <- ggplot(
  heatmap_exact,
  aes(
    x = 1,
    y = Cell_Label,
    fill = Value
  )
) +
  
  geom_tile(
    color = "white",
    linewidth = 0.5
  ) +
  
  geom_text(
    aes(
      label = Value_Label,
      color = Text_Color
    ),
    size = 3.3
  ) +
  
  scale_color_identity() +
  
  # Higher exact agreement is better.
  #
  # Therefore the color direction is reversed:
  # low agreement = light
  # high agreement = dark.
  
  scale_fill_gradient(
    low = "grey95",
    high = "#08306B",
    limits = range(
      heatmap_exact$Value,
      na.rm = TRUE
    ),
    name = "Exact\nagreement",
    guide = guide_colourbar(
      title.position = "bottom",
      title.hjust = 0.5
    )
  ) +
  
  labs(
    title = "Individual\nExact agreement ↑"
  ) +
  
  heatmap_theme +
  
  theme(
    axis.text.y =
      element_blank()
  )





# --------------------------------------------------
# Step 13E: Combine the four heatmaps: One Column
# --------------------------------------------------

rq1_heatmap_figure <-

  p_w1 +
  p_block +
  p_mae +
  p_exact +

  plot_layout(
    nrow = 1,
    widths = c(
      0.50,
      0.50,
      0.50,
      0.50
    )
  )


# Display final figure.

rq1_heatmap_figure


# --------------------------------------------------
# Step 13E: Combine the four heatmaps
#          for CHI single-column layout
# --------------------------------------------------

# rq1_heatmap_figure <-
#   
#   (p_w1 + p_block) /
#   (p_mae + p_exact) +
#   
#   plot_layout(
#     widths = c(1, 1),
#     heights = c(1, 1)
#   )
# 
# 
# rq1_heatmap_figure

# --------------------------------------------------
# Step 14: Save RQ1 heatmap figure
# --------------------------------------------------

dir.create(
  "figures/RQ1",
  recursive = TRUE,
  showWarnings = FALSE
)


# High-resolution PNG.

ggsave(
  filename =
    "figures/RQ1/RQ1_distributional_fidelity_heatmap.png",
  
  plot =
    rq1_heatmap_figure,
  
  width = 13, #single column
  height = 8,
  
  # width = 3.35, #double column
  # height = 5.2,
  
  dpi = 300
)


# Vector PDF for the paper.

ggsave(
  filename =
    "figures/RQ1/RQ1_distributional_fidelity_heatmap.pdf",
  
  plot =
    rq1_heatmap_figure,
  
  width = 13,
  height = 8,
  
  # width = 3.35,
  # height = 5.2,
  device = cairo_pdf
  
)


# Confirm saved outputs.

file.exists(
  "figures/RQ1/RQ1_distributional_fidelity_heatmap.png"
)

file.exists(
  "figures/RQ1/RQ1_distributional_fidelity_heatmap.pdf"
)