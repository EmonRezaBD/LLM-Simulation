# ==================================================
# RQ3 Best Structural Fidelity Figure
# ==================================================
#
# Purpose:
# Compare the human structural model with the two
# strongest synthetic cells.
#
# Synthetic path coefficients and R-squared values
# are averaged across valid replications.
#
# Best cells:
# 1. Mistral 24B - Demographic
# 2. DeepSeek V4 - Demographic


library(dplyr)
library(DiagrammeR)


# --------------------------------------------------
# Step 1: Load RQ3 results
# --------------------------------------------------

human_paths <- read.csv(
  "results/RQ3_human_paths.csv"
)

human_r2 <- read.csv(
  "results/RQ3_human_r2.csv"
)

synthetic_paths <- read.csv(
  "results/RQ3_master_paths.csv"
)

synthetic_r2 <- read.csv(
  "results/RQ3_master_r2.csv"
)


# --------------------------------------------------
# Step 2: Define the two best cells
# --------------------------------------------------

mistral_cell <-
  "M3__mistral24b__demographic__t1.0"

deepseek_cell <-
  "M3__deepseekv4__demographic__t1.0"

# --------------------------------------------------
# Step 3: Average paths across valid replications
# --------------------------------------------------

best_cell_paths <- synthetic_paths %>%
  filter(
    Cell %in% c(
      mistral_cell,
      deepseek_cell
    )
  ) %>%
  group_by(
    Cell,
    Outcome,
    Predictor
  ) %>%
  summarise(
    
    Mean_Beta = mean(
      Standardized_Beta,
      na.rm = TRUE
    ),
    
    Significant_Reps = sum(
      P_Value < .05,
      na.rm = TRUE
    ),
    
    N_Reps = n(),
    
    .groups = "drop"
  )


best_cell_paths

# --------------------------------------------------
# Step 4: Average R-squared across valid replications
# --------------------------------------------------

best_cell_r2 <- synthetic_r2 %>%
  filter(
    Cell %in% c(
      mistral_cell,
      deepseek_cell
    )
  ) %>%
  group_by(
    Cell,
    Outcome
  ) %>%
  summarise(
    
    Mean_R2 = mean(
      R2,
      na.rm = TRUE
    ),
    
    .groups = "drop"
  )


best_cell_r2

best_cell_paths
best_cell_r2

# --------------------------------------------------
# Step 5: Function for drawing one structural model
# --------------------------------------------------

make_structural_diagram <- function(
    title,
    path_data,
    r2_data,
    synthetic = TRUE
) {
  
  # Helper for getting one beta value.
  get_beta <- function(outcome, predictor) {
    
    x <- path_data[
      path_data$Outcome == outcome &
        path_data$Predictor == predictor,
    ]
    
    if (synthetic) {
      return(x$Mean_Beta)
    } else {
      return(x$Standardized_Beta)
    }
  }
  
  
  # Helper for deciding whether an arrow
  # should be solid or dashed.
  get_style <- function(outcome, predictor) {
    
    x <- path_data[
      path_data$Outcome == outcome &
        path_data$Predictor == predictor,
    ]
    
    if (synthetic) {
      
      # Solid only when the path was significant
      # in every valid replication.
      if (x$Significant_Reps == x$N_Reps) {
        return("solid")
      } else {
        return("dashed")
      }
      
    } else {
      
      if (x$P_Value < .05) {
        return("solid")
      } else {
        return("dashed")
      }
    }
  }
  
  
  # Helper for R-squared.
  get_r2 <- function(outcome) {
    
    x <- r2_data[
      r2_data$Outcome == outcome,
    ]
    
    if (synthetic) {
      return(x$Mean_R2)
    } else {
      return(x$R2)
    }
  }
  
  
  # ------------------------------------------------
  # Extract the six focal paths
  # ------------------------------------------------
  
  b_exp_tc <- get_beta(
    "TrustConfirmation",
    "Expectations"
  )
  
  b_tc_sat <- get_beta(
    "Satisfaction",
    "TrustConfirmation"
  )
  
  b_tc_cont <- get_beta(
    "ContinuanceIntention",
    "TrustConfirmation"
  )
  
  b_sat_cont <- get_beta(
    "ContinuanceIntention",
    "Satisfaction"
  )
  
  b_tc_block <- get_beta(
    "BlockDecision",
    "TrustConfirmation"
  )
  
  b_sat_block <- get_beta(
    "BlockDecision",
    "Satisfaction"
  )
  
  
  # ------------------------------------------------
  # Build Graphviz diagram
  # ------------------------------------------------
  
  graph_text <- sprintf(
    '
digraph rq3 {

  graph [
    layout = dot,
    rankdir = LR,
    bgcolor = white,
    label = "%s",
    labelloc = t,
    fontsize = 20
  ]

  node [
    shape = box,
    style = "rounded",
    fontsize = 12
  ]

  edge [
    fontsize = 11
  ]


  Expectations [
    label = "Expectations"
  ]

  TrustConfirmation [
    label = "Trust Confirmation\\nR² = %.3f"
  ]

  Satisfaction [
    label = "Satisfaction\\nR² = %.3f"
  ]

  Continuance [
    label = "Continuance Intention\\nR² = %.3f"
  ]

  Block [
    label = "Block Decision\\nR² = %.3f"
  ]


  Expectations -> TrustConfirmation [
    label = "β = %.3f",
    style = %s
  ]

  TrustConfirmation -> Satisfaction [
    label = "β = %.3f",
    style = %s
  ]

  TrustConfirmation -> Continuance [
    label = "β = %.3f",
    style = %s
  ]

  Satisfaction -> Continuance [
    label = "β = %.3f",
    style = %s
  ]

  TrustConfirmation -> Block [
    label = "β = %.3f",
    style = %s
  ]

  Satisfaction -> Block [
    label = "β = %.3f",
    style = %s
  ]
}
',

title,

get_r2("TrustConfirmation"),
get_r2("Satisfaction"),
get_r2("ContinuanceIntention"),
get_r2("BlockDecision"),

b_exp_tc,
get_style("TrustConfirmation", "Expectations"),

b_tc_sat,
get_style("Satisfaction", "TrustConfirmation"),

b_tc_cont,
get_style("ContinuanceIntention", "TrustConfirmation"),

b_sat_cont,
get_style("ContinuanceIntention", "Satisfaction"),

b_tc_block,
get_style("BlockDecision", "TrustConfirmation"),

b_sat_block,
get_style("BlockDecision", "Satisfaction")
  )
  
  
  grViz(graph_text)
}

mistral_paths <- best_cell_paths %>%
  filter(Cell == mistral_cell)

mistral_r2 <- best_cell_r2 %>%
  filter(Cell == mistral_cell)


mistral_diagram <- make_structural_diagram(
  title = "Mistral 24B - Demographic",
  path_data = mistral_paths,
  r2_data = mistral_r2,
  synthetic = TRUE
)

mistral_diagram

# --------------------------------------------------
# Step 6: Human benchmark diagram
# --------------------------------------------------

human_diagram <- make_structural_diagram(
  title = "Human Benchmark",
  path_data = human_paths,
  r2_data = human_r2,
  synthetic = FALSE
)

human_diagram

# --------------------------------------------------
# Step 7: DeepSeek demographic diagram
# --------------------------------------------------

deepseek_paths <- best_cell_paths %>%
  filter(Cell == deepseek_cell)

deepseek_r2 <- best_cell_r2 %>%
  filter(Cell == deepseek_cell)


deepseek_diagram <- make_structural_diagram(
  title = "DeepSeek V4 - Demographic",
  path_data = deepseek_paths,
  r2_data = deepseek_r2,
  synthetic = TRUE
)

deepseek_diagram

# --------------------------------------------------
# Step 8: Export diagrams as high-resolution PNGs
# --------------------------------------------------

library(DiagrammeRsvg)
library(rsvg)
library(magick)

dir.create(
  "figures/RQ3",
  recursive = TRUE,
  showWarnings = FALSE
)


# Helper function:
# converts a DiagrammeR graph into a high-resolution PNG.

save_diagram <- function(graph, filename) {
  
  svg_text <- export_svg(graph)
  
  rsvg_png(
    charToRaw(svg_text),
    file = filename,
    width = 1800
  )
}


save_diagram(
  human_diagram,
  "figures/RQ3/human_structural_model.png"
)

save_diagram(
  mistral_diagram,
  "figures/RQ3/mistral_demographic_structural_model.png"
)

save_diagram(
  deepseek_diagram,
  "figures/RQ3/deepseek_demographic_structural_model.png"
)

# --------------------------------------------------
# Step 9: Combine into one three-panel figure
# --------------------------------------------------

human_img <- image_read(
  "figures/RQ3/human_structural_model.png"
)

mistral_img <- image_read(
  "figures/RQ3/mistral_demographic_structural_model.png"
)

deepseek_img <- image_read(
  "figures/RQ3/deepseek_demographic_structural_model.png"
)


# Make all panels the same size.

human_img <- image_resize(human_img, "1600x")
mistral_img <- image_resize(mistral_img, "1600x")
deepseek_img <- image_resize(deepseek_img, "1600x")


# Place panels horizontally.

# Stack the three models vertically so that
# coefficients remain readable in the paper.

final_rq3_figure <- image_append(
  c(
    human_img,
    mistral_img,
    deepseek_img
  ),
  stack = TRUE
)

image_write(
  final_rq3_figure,
  path = "figures/RQ3/RQ3_structural_fidelity_comparison.png"
)

final_rq3_figure

# Save publication-quality figure.

image_write(
  final_rq3_figure,
  path = "figures/RQ3/RQ3_structural_fidelity_comparison.png"
)





