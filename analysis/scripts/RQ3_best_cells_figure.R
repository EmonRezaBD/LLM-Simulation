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
# Step 8: Export each diagram as SVG and vector PDF
# --------------------------------------------------

library(DiagrammeRsvg)
library(rsvg)
library(grImport2)
library(grid)

dir.create(
  "figures/RQ3",
  recursive = TRUE,
  showWarnings = FALSE
)

# Helper function:
# save DiagrammeR graph as SVG text file.

save_diagram_svg <- function(graph, filename) {
  
  svg_text <- export_svg(graph)
  
  writeLines(
    text = svg_text,
    con = filename
  )
}

# Save SVG files.
save_diagram_svg(
  human_diagram,
  "figures/RQ3/human_structural_model.svg"
)

save_diagram_svg(
  mistral_diagram,
  "figures/RQ3/mistral_demographic_structural_model.svg"
)

save_diagram_svg(
  deepseek_diagram,
  "figures/RQ3/deepseek_demographic_structural_model.svg"
)

# Also save each one as an individual vector PDF.
rsvg_pdf(
  "figures/RQ3/human_structural_model.svg",
  "figures/RQ3/human_structural_model.pdf"
)

rsvg_pdf(
  "figures/RQ3/mistral_demographic_structural_model.svg",
  "figures/RQ3/mistral_demographic_structural_model.pdf"
)

rsvg_pdf(
  "figures/RQ3/deepseek_demographic_structural_model.svg",
  "figures/RQ3/deepseek_demographic_structural_model.pdf"
)


# --------------------------------------------------
# Step 9: Combine the three SVG diagrams into one
# vector PDF (stacked vertically)
# --------------------------------------------------

# Read the SVG files as vector pictures.
human_pic <- readPicture(
  "figures/RQ3/human_structural_model.svg"
)

mistral_pic <- readPicture(
  "figures/RQ3/mistral_demographic_structural_model.svg"
)

deepseek_pic <- readPicture(
  "figures/RQ3/deepseek_demographic_structural_model.svg"
)

# Helper function:
# draw one panel inside a viewport.

draw_panel <- function(pic, y_center) {
  
  pushViewport(
    viewport(
      x = 0.5,
      y = y_center,
      width = 0.98,
      height = 0.30
    )
  )
  
  grid.picture(pic)
  
  popViewport()
}

# Create one combined vector PDF.
pdf(
  file = "figures/RQ3/RQ3_structural_fidelity_comparison.pdf",
  width = 14,
  height = 16,
  useDingbats = FALSE
)

grid.newpage()

# Top panel
draw_panel(human_pic, 0.84)

# Middle panel
draw_panel(mistral_pic, 0.50)

# Bottom panel
draw_panel(deepseek_pic, 0.16)

dev.off()