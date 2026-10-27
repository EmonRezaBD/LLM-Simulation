# ==================================================
# Ablation Study - Conversation History
# CHI 2027 Synthetic Audience Analysis
# ==================================================
#
# Purpose:
# Examine how conversation-history design affects
# synthetic-audience fidelity.
#
# Conditions:
# 1. History off
# 2. Answer-only history
# 3. Thought + answer replay


library(dplyr)


# --------------------------------------------------
# Step 1: Define history conditions
# --------------------------------------------------

history_map <- data.frame(
  
  History = c(
    "History off",
    "Answer-only history",
    "Thought replay"
  ),
  
  Cell = c(
    "A1__flash36__behavioral-short__t1.0__history-off",
    "M1__flash36__behavioral-short__t1.0",
    "A2__flash36__behavioral-short__t1.0__thoughts-replayed"
  ),
  
  stringsAsFactors = FALSE
)


history_map


# --------------------------------------------------
# Step 2: Load RQ1 results
# --------------------------------------------------

history_rq1_raw <- bind_rows(
  
  lapply(
    
    history_map$Cell,
    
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
      
      
      # Use folder name as authoritative cell ID.
      x$Cell <- cell_id
      
      x
    }
  )
)


# --------------------------------------------------
# Step 3: Keep headline RQ1 metrics
# --------------------------------------------------

history_rq1 <- history_map %>%
  
  left_join(
    
    history_rq1_raw %>%
      select(
        Cell,
        Mean_W1,
        Block_Rate_Difference,
        Mean_MAE,
        Exact_Agreement
      ),
    
    by = "Cell"
  ) %>%
  
  mutate(
    across(
      where(is.numeric),
      ~ round(.x, 3)
    )
  )


cat("\n===== HISTORY ABLATION: RQ1 =====\n")

print(
  as_tibble(history_rq1),
  n = Inf,
  width = Inf
)


# --------------------------------------------------
# Step 4: Load RQ2 results
# --------------------------------------------------

rq2_master <- read.csv(
  "results/RQ2_master_comparison.csv",
  check.names = FALSE
)


history_rq2_raw <- rq2_master %>%
  filter(
    Cell %in% history_map$Cell
  )


# --------------------------------------------------
# Step 5: Summarize RQ2 by history condition
# --------------------------------------------------

history_rq2_summary <- history_rq2_raw %>%
  
  group_by(Cell) %>%
  
  summarise(
    
    Direction_Matches =
      sum(
        Direction_Match,
        na.rm = TRUE
      ),
    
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
    
    Saturated_Block_Reps =
      Saturated_Reps[
        Outcome == "Block Decision"
      ][1],
    
    .groups = "drop"
  )


history_rq2_summary <- history_map %>%
  
  left_join(
    history_rq2_summary,
    by = "Cell"
  ) %>%
  
  mutate(
    across(
      where(is.numeric),
      ~ round(.x, 3)
    )
  )


cat("\n===== HISTORY ABLATION: RQ2 =====\n")

print(
  as_tibble(history_rq2_summary),
  n = Inf,
  width = Inf
)

# --------------------------------------------------
# Step 6: Inspect RQ3 history-ablation results
# --------------------------------------------------

rq3_summary <- read.csv(
  "results/RQ3_final_summary.csv",
  check.names = FALSE
)


history_rq3 <- rq3_summary %>%
  
  filter(
    Cell %in% history_map$Cell
  )


history_rq3 <- history_map %>%
  
  left_join(
    history_rq3,
    by = "Cell"
  )


cat("\n===== HISTORY ABLATION: RQ3 =====\n")

print(
  as_tibble(history_rq3),
  n = Inf,
  width = Inf
)
