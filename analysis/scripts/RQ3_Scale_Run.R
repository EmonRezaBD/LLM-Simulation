# ==================================================
# RQ3 Structural Fidelity - Scale Run
# CHI 2027 Synthetic Audience Analysis
# ==================================================

# Purpose:
# Run the same latent-variable SEM across every
# synthetic cell and every available replication.
#
# Each synthetic replication is analyzed separately.
# Replications are NEVER pooled.
#
# Human RQ3 results are the fixed benchmark.
#
# For each synthetic replication, we will later:
#
# 1. Fit the same SEM as the human benchmark
# 2. Check whether the SEM converged
# 3. Detect measurement problems
# 4. Extract six standardized path coefficients
# 5. Extract R-squared values
# 6. Extract mediation results
# 7. Calculate CCC against human paths
#
# Failed SEMs will be recorded rather than removed
# or artificially modified.


# --------------------------------------------------
# Step 1: Load packages
# --------------------------------------------------

library(lavaan)
library(dplyr)


# --------------------------------------------------
# Step 2: Locate all processed synthetic cells
# --------------------------------------------------

processed_dir <- "data/processed"

cell_files <- list.files(
  processed_dir,
  pattern = "\\.csv$",
  full.names = TRUE
)

# Cell IDs are obtained directly from filenames.

cell_ids <- tools::file_path_sans_ext(
  basename(cell_files)
)


# Check number of cells.

length(cell_ids)

cell_ids

# --------------------------------------------------
# Step 3: Load fixed human RQ3 benchmark
# --------------------------------------------------

human_paths <- read.csv(
  "results/RQ3_human_paths.csv"
)

human_r2 <- read.csv(
  "results/RQ3_human_r2.csv"
)

human_mediation <- read.csv(
  "results/RQ3_human_mediation.csv"
)


# Verify the human benchmark.

human_paths

human_r2

human_mediation

# --------------------------------------------------
# Step 4: Define the fixed RQ3 SEM
# --------------------------------------------------

# IMPORTANT:
# This model is identical to the human benchmark.
# It must not change between synthetic cells.

rq3_model <- '

  # Measurement model

  Expectations =~
    Expectation1 +
    Expectation2 +
    Expectation3

  TrustConfirmation =~
    TConfirmation1 +
    TConfirmation3 +
    TConfirmation4 +
    TConfirmation5

  Satisfaction =~
    TValue1 +
    TValue2 +
    TValue3

  ContinuanceIntention =~
    TIntention1 +
    TIntention2 +
    TIntention3


  # Structural model

  TrustConfirmation ~ a * Expectations

  Satisfaction ~ b * TrustConfirmation

  ContinuanceIntention ~
    c_direct * TrustConfirmation +
    c_sat * Satisfaction

  BlockDecision ~
    d_tc * TrustConfirmation +
    d_sat * Satisfaction


  # Mediation

  indirect_TC_Sat_Cont := b * c_sat

  total_TC_Cont := c_direct + b * c_sat
'
length(cell_ids)
cell_ids

# --------------------------------------------------
# Step 5: Define synthetic RQ3 variables
# --------------------------------------------------

# These are the item names stored in the
# processed synthetic datasets.

synthetic_rq3_items <- c(
  "Expectation1.response",
  "Expectation2.response",
  "Expectation3.response",
  
  "TConfirmation1.response",
  "TConfirmation3.response",
  "TConfirmation4.response",
  "TConfirmation5.response",
  
  "TValue1.response",
  "TValue2.response",
  "TValue3.response",
  
  "TIntention1.response",
  "TIntention2.response",
  "TIntention3.response",
  
  "BlockDecision"
)


# These are the corresponding names used
# in the human SEM.

rq3_model_names <- c(
  "Expectation1",
  "Expectation2",
  "Expectation3",
  
  "TConfirmation1",
  "TConfirmation3",
  "TConfirmation4",
  "TConfirmation5",
  
  "TValue1",
  "TValue2",
  "TValue3",
  
  "TIntention1",
  "TIntention2",
  "TIntention3",
  
  "BlockDecision"
)
# --------------------------------------------------
# Step 6: Prepare one synthetic replication
# --------------------------------------------------

# This function:
#
# 1. Selects one replication
# 2. Keeps only the RQ3 variables
# 3. Renames them to match the human SEM
#
# This ensures that every synthetic replication
# uses exactly the same model specification.

prepare_rq3_rep <- function(synthetic, rep_name) {
  
  rep_data <- synthetic[
    synthetic$rep == rep_name,
    synthetic_rq3_items
  ]
  
  names(rep_data) <- rq3_model_names
  
  return(rep_data)
}
# Load one processed cell for validation.

test_file <- file.path(
  processed_dir,
  "M1__flash36__theory-driven__t1.0.csv"
)

test_cell <- read.csv(
  test_file,
  check.names = FALSE
)


# Prepare rep1 automatically.

test_rep <- prepare_rq3_rep(
  test_cell,
  "rep1"
)


dim(test_rep)

names(test_rep)

# --------------------------------------------------
# Step 8: Safely fit RQ3 SEM for one replication
# --------------------------------------------------

# This function attempts to fit the exact same SEM
# used for the human benchmark.
#
# If the model fails, the function records the
# failure instead of stopping the entire scale run.

fit_rq3_rep <- function(rep_data) {
  
  # -----------------------------------------------
  # Basic data checks
  # -----------------------------------------------
  
  # Check whether any variable has zero variance.
  zero_variance <- any(
    sapply(
      rep_data,
      function(x) sd(x, na.rm = TRUE) == 0
    )
  )
  
  
  # Check whether BlockDecision contains both 0 and 1.
  block_saturated <- length(
    unique(rep_data$BlockDecision)
  ) < 2
  
  
  # -----------------------------------------------
  # Try fitting the SEM
  # -----------------------------------------------
  
  fit <- tryCatch(
    
    sem(
      model = rq3_model,
      data = rep_data,
      ordered = "BlockDecision",
      estimator = "WLSMV",
      std.lv = TRUE
    ),
    
    error = function(e) {
      return(NULL)
    }
  )
  
  
  # -----------------------------------------------
  # Determine convergence
  # -----------------------------------------------
  
  if (is.null(fit)) {
    
    converged <- FALSE
    
  } else {
    
    converged <- isTRUE(
      lavInspect(
        fit,
        "converged"
      )
    )
  }
  
  
  # -----------------------------------------------
  # Return results
  # -----------------------------------------------
  
  list(
    fit = fit,
    converged = converged,
    zero_variance = zero_variance,
    block_saturated = block_saturated
  )
}

test_fit_result <- fit_rq3_rep(
  test_rep
)

test_fit_result$converged
test_fit_result$zero_variance
test_fit_result$block_saturated

# --------------------------------------------------
# Step 10: Detect perfect measurement-item correlations
# --------------------------------------------------

# These are the observed indicators used to measure
# the four latent constructs.

measurement_items <- c(
  "Expectation1",
  "Expectation2",
  "Expectation3",
  
  "TConfirmation1",
  "TConfirmation3",
  "TConfirmation4",
  "TConfirmation5",
  
  "TValue1",
  "TValue2",
  "TValue3",
  
  "TIntention1",
  "TIntention2",
  "TIntention3"
)


# This function checks whether any two measurement
# items are perfectly correlated.
#
# Perfect correlation can prevent the latent SEM
# from being estimated properly.

check_perfect_correlations <- function(rep_data) {
  
  cor_matrix <- cor(
    rep_data[, measurement_items],
    use = "pairwise.complete.obs"
  )
  
  # Examine each pair only once.
  perfect_locations <- which(
    abs(cor_matrix) >= 0.999999 &
      upper.tri(cor_matrix),
    arr.ind = TRUE
  )
  
  # If no perfect correlations exist.
  if (nrow(perfect_locations) == 0) {
    
    return(
      list(
        has_perfect_correlation = FALSE,
        pairs = NA_character_
      )
    )
  }
  
  
  # Create readable names of problematic pairs.
  
  perfect_pairs <- apply(
    perfect_locations,
    1,
    function(x) {
      
      paste(
        rownames(cor_matrix)[x[1]],
        colnames(cor_matrix)[x[2]],
        sep = " = "
      )
    }
  )
  
  
  return(
    list(
      has_perfect_correlation = TRUE,
      pairs = paste(
        perfect_pairs,
        collapse = "; "
      )
    )
  )
}

test_correlation_check <- check_perfect_correlations(
  test_rep
)

test_correlation_check

# --------------------------------------------------
# Step 11: Safely fit and diagnose one RQ3 replication
# --------------------------------------------------

fit_rq3_rep <- function(rep_data) {
  
  # -----------------------------------------------
  # 1. Check basic data problems
  # -----------------------------------------------
  
  zero_variance <- any(
    sapply(
      rep_data,
      function(x) sd(x, na.rm = TRUE) == 0
    )
  )
  
  
  # Block Decision must contain both 0 and 1.
  
  block_saturated <- length(
    unique(rep_data$BlockDecision)
  ) < 2
  
  
  # Check for perfectly correlated measurement items.
  
  correlation_check <- check_perfect_correlations(
    rep_data
  )
  
  perfect_correlation <-
    correlation_check$has_perfect_correlation
  
  perfect_pairs <-
    correlation_check$pairs
  
  
  # -----------------------------------------------
  # 2. Fit the SEM safely
  # -----------------------------------------------
  
  warning_messages <- character(0)
  
  error_message <- NA_character_
  
  
  fit <- tryCatch(
    
    withCallingHandlers(
      
      sem(
        model = rq3_model,
        data = rep_data,
        ordered = "BlockDecision",
        estimator = "WLSMV",
        std.lv = TRUE
      ),
      
      # Capture warnings without printing them
      # repeatedly during the scale run.
      
      warning = function(w) {
        
        warning_messages <<- c(
          warning_messages,
          conditionMessage(w)
        )
        
        invokeRestart("muffleWarning")
      }
    ),
    
    error = function(e) {
      
      error_message <<- conditionMessage(e)
      
      return(NULL)
    }
  )
  
  
  # -----------------------------------------------
  # 3. Check model convergence
  # -----------------------------------------------
  
  if (is.null(fit)) {
    
    converged <- FALSE
    
  } else {
    
    converged <- isTRUE(
      lavInspect(
        fit,
        "converged"
      )
    )
  }
  
  
  # -----------------------------------------------
  # 4. Return fit + diagnostics
  # -----------------------------------------------
  
  list(
    
    fit = fit,
    
    converged = converged,
    
    zero_variance = zero_variance,
    
    block_saturated = block_saturated,
    
    perfect_correlation = perfect_correlation,
    
    perfect_pairs = perfect_pairs,
    
    warnings = ifelse(
      length(warning_messages) == 0,
      NA_character_,
      paste(
        unique(warning_messages),
        collapse = " | "
      )
    ),
    
    error = error_message
  )
}
test_fit_result <- fit_rq3_rep(
  test_rep
)

test_fit_result$converged

test_fit_result$zero_variance

test_fit_result$block_saturated

test_fit_result$perfect_correlation

test_fit_result$perfect_pairs

test_fit_result$error

test_fit_result$warnings

# --------------------------------------------------
# Step 13: Check whether the SEM solution is usable
# --------------------------------------------------

# A replication is usable for structural fidelity only if:
#
# 1. The model converged
# 2. No measurement variable has zero variance
# 3. Block Decision is not saturated
# 4. No measurement items are perfectly correlated
# 5. No negative observed-item residual variances
#    (Heywood case)
# 6. All six focal paths have valid SEs and
#    standardized coefficients

assess_rq3_solution <- function(fit_result) {
  
  reasons <- character(0)
  
  # Basic problems already detected before/during fitting.
  
  if (!fit_result$converged) {
    reasons <- c(
      reasons,
      "Model did not converge"
    )
  }
  
  if (fit_result$zero_variance) {
    reasons <- c(
      reasons,
      "Zero-variance variable"
    )
  }
  
  if (fit_result$block_saturated) {
    reasons <- c(
      reasons,
      "Block Decision saturated"
    )
  }
  
  if (fit_result$perfect_correlation) {
    reasons <- c(
      reasons,
      "Perfectly correlated measurement items"
    )
  }
  
  
  # If there is no usable fitted model, stop here.
  
  if (
    is.null(fit_result$fit) ||
    !fit_result$converged
  ) {
    
    return(
      list(
        proper_solution = FALSE,
        heywood_case = NA,
        missing_focal_se = NA,
        invalid_focal_beta = NA,
        reason = paste(
          reasons,
          collapse = "; "
        )
      )
    )
  }
  
  
  # -----------------------------------------------
  # Inspect estimated parameters
  # -----------------------------------------------
  
  params <- parameterEstimates(
    fit_result$fit,
    standardized = TRUE
  )
  
  
  # Check observed measurement-item residual
  # variances for negative values.
  #
  # Negative residual variance is a Heywood case.
  
  residual_variances <- params[
    params$op == "~~" &
      params$lhs == params$rhs &
      params$lhs %in% measurement_items,
  ]
  
  heywood_case <- any(
    residual_variances$est < 0,
    na.rm = TRUE
  )
  
  if (heywood_case) {
    reasons <- c(
      reasons,
      "Negative residual variance (Heywood case)"
    )
  }
  
  
  # -----------------------------------------------
  # Locate the six focal structural paths
  # -----------------------------------------------
  
  focal_paths <- params[
    params$op == "~" &
      (
        (params$lhs == "TrustConfirmation" &
           params$rhs == "Expectations") |
          
          (params$lhs == "Satisfaction" &
             params$rhs == "TrustConfirmation") |
          
          (params$lhs == "ContinuanceIntention" &
             params$rhs == "TrustConfirmation") |
          
          (params$lhs == "ContinuanceIntention" &
             params$rhs == "Satisfaction") |
          
          (params$lhs == "BlockDecision" &
             params$rhs == "TrustConfirmation") |
          
          (params$lhs == "BlockDecision" &
             params$rhs == "Satisfaction")
      ),
  ]
  
  
  # We must recover exactly six paths.
  
  missing_focal_se <-
    nrow(focal_paths) != 6 ||
    any(!is.finite(focal_paths$se))
  
  
  invalid_focal_beta <-
    nrow(focal_paths) != 6 ||
    any(!is.finite(focal_paths$std.all))
  
  
  if (missing_focal_se) {
    reasons <- c(
      reasons,
      "Missing focal-path standard error"
    )
  }
  
  if (invalid_focal_beta) {
    reasons <- c(
      reasons,
      "Invalid standardized path coefficient"
    )
  }
  
  
  # -----------------------------------------------
  # Final decision
  # -----------------------------------------------
  
  proper_solution <-
    length(reasons) == 0
  
  
  list(
    proper_solution = proper_solution,
    heywood_case = heywood_case,
    missing_focal_se = missing_focal_se,
    invalid_focal_beta = invalid_focal_beta,
    
    reason = ifelse(
      proper_solution,
      "Valid SEM solution",
      paste(
        reasons,
        collapse = "; "
      )
    )
  )
}

test_quality <- assess_rq3_solution(
  test_fit_result
)

test_quality

# --------------------------------------------------
# Step 14: Calculate Lin's CCC
# --------------------------------------------------

# CCC compares the six synthetic standardized
# path coefficients with the six human coefficients.
#
# CCC = 1 means perfect agreement.

calculate_ccc <- function(human_beta, synthetic_beta) {
  
  if (
    length(human_beta) != length(synthetic_beta) ||
    any(!is.finite(human_beta)) ||
    any(!is.finite(synthetic_beta))
  ) {
    return(NA_real_)
  }
  
  mean_h <- mean(human_beta)
  mean_s <- mean(synthetic_beta)
  
  var_h <- mean((human_beta - mean_h)^2)
  var_s <- mean((synthetic_beta - mean_s)^2)
  
  cov_hs <- mean(
    (human_beta - mean_h) *
      (synthetic_beta - mean_s)
  )
  
  ccc <- (2 * cov_hs) /
    (
      var_h +
        var_s +
        (mean_h - mean_s)^2
    )
  
  return(ccc)
}
# --------------------------------------------------
# Step 15: Extract structural paths
# --------------------------------------------------

extract_rq3_paths <- function(
    fit_result,
    quality_result,
    human_paths
) {
  
  # Do not calculate structural fidelity for
  # an invalid/non-converged SEM.
  
  if (!quality_result$proper_solution) {
    
    return(
      list(
        paths = NULL,
        ccc = NA_real_
      )
    )
  }
  
  
  params <- parameterEstimates(
    fit_result$fit,
    standardized = TRUE
  )
  
  
  synthetic_paths <- params[
    params$op == "~" &
      (
        (params$lhs == "TrustConfirmation" &
           params$rhs == "Expectations") |
          
          (params$lhs == "Satisfaction" &
             params$rhs == "TrustConfirmation") |
          
          (params$lhs == "ContinuanceIntention" &
             params$rhs == "TrustConfirmation") |
          
          (params$lhs == "ContinuanceIntention" &
             params$rhs == "Satisfaction") |
          
          (params$lhs == "BlockDecision" &
             params$rhs == "TrustConfirmation") |
          
          (params$lhs == "BlockDecision" &
             params$rhs == "Satisfaction")
      ),
    c(
      "lhs",
      "rhs",
      "est",
      "se",
      "pvalue",
      "std.all"
    )
  ]
  
  
  names(synthetic_paths) <- c(
    "Outcome",
    "Predictor",
    "Estimate",
    "SE",
    "P_Value",
    "Standardized_Beta"
  )
  
  
  # -----------------------------------------------
  # Match paths to human benchmark
  # -----------------------------------------------
  
  # Never rely only on row order.
  
  human_key <- paste(
    human_paths$Outcome,
    human_paths$Predictor,
    sep = "<-"
  )
  
  synthetic_key <- paste(
    synthetic_paths$Outcome,
    synthetic_paths$Predictor,
    sep = "<-"
  )
  
  
  matched_order <- match(
    human_key,
    synthetic_key
  )
  
  synthetic_paths <- synthetic_paths[
    matched_order,
  ]
  
  
  # -----------------------------------------------
  # Calculate CCC
  # -----------------------------------------------
  
  ccc <- calculate_ccc(
    human_paths$Standardized_Beta,
    synthetic_paths$Standardized_Beta
  )
  
  
  list(
    paths = synthetic_paths,
    ccc = ccc
  )
}
test_paths <- extract_rq3_paths(
  test_fit_result,
  test_quality,
  human_paths
)

test_paths$paths
test_paths$ccc

# --------------------------------------------------
# Step 16: Extract R-squared and mediation
# --------------------------------------------------

extract_rq3_extra_results <- function(
    fit_result,
    quality_result
) {
  
  # Do not extract results from an invalid SEM.
  
  if (!quality_result$proper_solution) {
    
    return(
      list(
        r2 = NULL,
        mediation = NULL
      )
    )
  }
  
  
  # -----------------------------------------------
  # R-squared
  # -----------------------------------------------
  
  r2_values <- inspect(
    fit_result$fit,
    "r2"
  )
  
  r2_table <- data.frame(
    Outcome = names(r2_values),
    R2 = as.numeric(r2_values)
  )
  
  # Keep only the four structural outcomes.
  
  r2_table <- r2_table[
    r2_table$Outcome %in% c(
      "TrustConfirmation",
      "Satisfaction",
      "ContinuanceIntention",
      "BlockDecision"
    ),
  ]
  
  
  # -----------------------------------------------
  # Mediation
  # -----------------------------------------------
  
  params <- parameterEstimates(
    fit_result$fit,
    standardized = TRUE
  )
  
  mediation <- params[
    params$op == ":=" &
      params$lhs %in% c(
        "indirect_TC_Sat_Cont",
        "total_TC_Cont"
      ),
    c(
      "lhs",
      "est",
      "se",
      "pvalue",
      "std.all"
    )
  ]
  
  names(mediation) <- c(
    "Effect",
    "Estimate",
    "SE",
    "P_Value",
    "Standardized_Effect"
  )
  
  
  return(
    list(
      r2 = r2_table,
      mediation = mediation
    )
  )
}

test_extra <- extract_rq3_extra_results(
  test_fit_result,
  test_quality
)

test_extra$r2
test_extra$mediation

# --------------------------------------------------
# Step 17: Run RQ3 across all cells and replications
# --------------------------------------------------

# These lists collect results across the full analysis.

all_status <- list()
all_paths <- list()
all_r2 <- list()
all_mediation <- list()
all_ccc <- list()


# --------------------------------------------------
# Loop through every processed synthetic cell
# --------------------------------------------------

for (i in seq_along(cell_files)) {
  
  cell_id <- cell_ids[i]
  
  cat(
    "\nRunning cell:",
    cell_id,
    "\n"
  )
  
  
  # Load processed synthetic data.
  
  synthetic <- read.csv(
    cell_files[i],
    check.names = FALSE
  )
  
  
  # Find the replications available for this cell.
  # Most cells have rep1-rep3, but some may have fewer.
  
  rep_names <- sort(
    unique(synthetic$rep)
  )
  
  
  # Containers for this specific cell.
  
  cell_status <- list()
  cell_paths <- list()
  cell_r2 <- list()
  cell_mediation <- list()
  cell_ccc <- list()
  
  
  # ------------------------------------------------
  # Analyze every replication separately
  # ------------------------------------------------
  
  for (rep_name in rep_names) {
    
    cat(
      "  ",
      rep_name,
      "... "
    )
    
    
    # Prepare the same 14 variables used by
    # the human RQ3 SEM.
    
    rep_data <- prepare_rq3_rep(
      synthetic,
      rep_name
    )
    
    
    # Fit the SEM safely.
    
    fit_result <- fit_rq3_rep(
      rep_data
    )
    
    
    # Determine whether the fitted solution
    # is suitable for structural comparison.
    
    quality_result <- assess_rq3_solution(
      fit_result
    )
    
    
    # Extract paths and calculate CCC only
    # when the SEM solution is valid.
    
    path_result <- extract_rq3_paths(
      fit_result,
      quality_result,
      human_paths
    )
    
    
    # Extract R-squared and mediation.
    
    extra_result <- extract_rq3_extra_results(
      fit_result,
      quality_result
    )
    
    
    # ------------------------------------------------
    # Save replication status
    # ------------------------------------------------
    
    status_row <- data.frame(
      
      Cell = cell_id,
      Rep = rep_name,
      N = nrow(rep_data),
      
      Converged =
        fit_result$converged,
      
      Proper_Solution =
        quality_result$proper_solution,
      
      Zero_Variance =
        fit_result$zero_variance,
      
      Block_Saturated =
        fit_result$block_saturated,
      
      Perfect_Correlation =
        fit_result$perfect_correlation,
      
      Perfect_Pairs =
        fit_result$perfect_pairs,
      
      Heywood_Case =
        quality_result$heywood_case,
      
      Missing_Focal_SE =
        quality_result$missing_focal_se,
      
      Invalid_Focal_Beta =
        quality_result$invalid_focal_beta,
      
      CCC =
        path_result$ccc,
      
      Reason =
        quality_result$reason,
      
      Warnings =
        fit_result$warnings,
      
      Error =
        fit_result$error,
      
      stringsAsFactors = FALSE
    )
    
    
    cell_status[[rep_name]] <- status_row
    
    
    # CCC gets its own compact table too.
    
    cell_ccc[[rep_name]] <- data.frame(
      Cell = cell_id,
      Rep = rep_name,
      Proper_Solution =
        quality_result$proper_solution,
      CCC = path_result$ccc
    )
    
    
    # ------------------------------------------------
    # Save paths when SEM is valid
    # ------------------------------------------------
    
    if (!is.null(path_result$paths)) {
      
      paths <- path_result$paths
      
      paths$Significance <- ifelse(
        paths$P_Value < .001,
        "***",
        ifelse(
          paths$P_Value < .01,
          "**",
          ifelse(
            paths$P_Value < .05,
            "*",
            "ns"
          )
        )
      )
      
      paths$Cell <- cell_id
      paths$Rep <- rep_name
      
      cell_paths[[rep_name]] <- paths
    }
    
    
    # ------------------------------------------------
    # Save R-squared when SEM is valid
    # ------------------------------------------------
    
    if (!is.null(extra_result$r2)) {
      
      r2 <- extra_result$r2
      
      r2$Cell <- cell_id
      r2$Rep <- rep_name
      
      cell_r2[[rep_name]] <- r2
    }
    
    
    # ------------------------------------------------
    # Save mediation when SEM is valid
    # ------------------------------------------------
    
    if (!is.null(extra_result$mediation)) {
      
      mediation <- extra_result$mediation
      
      mediation$Significance <- ifelse(
        mediation$P_Value < .001,
        "***",
        ifelse(
          mediation$P_Value < .01,
          "**",
          ifelse(
            mediation$P_Value < .05,
            "*",
            "ns"
          )
        )
      )
      
      mediation$Cell <- cell_id
      mediation$Rep <- rep_name
      
      cell_mediation[[rep_name]] <- mediation
    }
    
    
    # Console message for quick monitoring.
    
    if (quality_result$proper_solution) {
      
      cat(
        "VALID | CCC =",
        round(path_result$ccc, 3),
        "\n"
      )
      
    } else {
      
      cat(
        "FAILED |",
        quality_result$reason,
        "\n"
      )
    }
  }
  
  
  # ------------------------------------------------
  # Combine results for this cell
  # ------------------------------------------------
  
  cell_status_df <- bind_rows(cell_status)
  cell_ccc_df <- bind_rows(cell_ccc)
  
  cell_paths_df <- bind_rows(cell_paths)
  cell_r2_df <- bind_rows(cell_r2)
  cell_mediation_df <- bind_rows(cell_mediation)
  
  
  # ------------------------------------------------
  # Create this cell's rq3Result folder
  # ------------------------------------------------
  
  rq3_results_dir <- file.path(
    "results",
    cell_id,
    "rq3Result"
  )
  
  dir.create(
    rq3_results_dir,
    recursive = TRUE,
    showWarnings = FALSE
  )
  
  
  # Always save status and CCC.
  
  write.csv(
    cell_status_df,
    file.path(
      rq3_results_dir,
      "rq3_rep_status.csv"
    ),
    row.names = FALSE
  )
  
  write.csv(
    cell_ccc_df,
    file.path(
      rq3_results_dir,
      "rq3_ccc.csv"
    ),
    row.names = FALSE
  )
  
  
  # Save structural results only when at least
  # one replication produced a valid SEM.
  
  if (nrow(cell_paths_df) > 0) {
    
    write.csv(
      cell_paths_df,
      file.path(
        rq3_results_dir,
        "rq3_paths.csv"
      ),
      row.names = FALSE
    )
  }
  
  
  if (nrow(cell_r2_df) > 0) {
    
    write.csv(
      cell_r2_df,
      file.path(
        rq3_results_dir,
        "rq3_r2.csv"
      ),
      row.names = FALSE
    )
  }
  
  
  if (nrow(cell_mediation_df) > 0) {
    
    write.csv(
      cell_mediation_df,
      file.path(
        rq3_results_dir,
        "rq3_mediation.csv"
      ),
      row.names = FALSE
    )
  }
  
  
  # ------------------------------------------------
  # Add this cell to master results
  # ------------------------------------------------
  
  all_status[[cell_id]] <- cell_status_df
  all_ccc[[cell_id]] <- cell_ccc_df
  
  if (nrow(cell_paths_df) > 0) {
    all_paths[[cell_id]] <- cell_paths_df
  }
  
  if (nrow(cell_r2_df) > 0) {
    all_r2[[cell_id]] <- cell_r2_df
  }
  
  if (nrow(cell_mediation_df) > 0) {
    all_mediation[[cell_id]] <- cell_mediation_df
  }
}

# --------------------------------------------------
# Step 18: Create master RQ3 result files
# --------------------------------------------------

RQ3_run_status <- bind_rows(all_status)

RQ3_master_ccc <- bind_rows(all_ccc)

RQ3_master_paths <- bind_rows(all_paths)

RQ3_master_r2 <- bind_rows(all_r2)

RQ3_master_mediation <- bind_rows(
  all_mediation
)


write.csv(
  RQ3_run_status,
  "results/RQ3_run_status.csv",
  row.names = FALSE
)

write.csv(
  RQ3_master_ccc,
  "results/RQ3_master_ccc.csv",
  row.names = FALSE
)

write.csv(
  RQ3_master_paths,
  "results/RQ3_master_paths.csv",
  row.names = FALSE
)

write.csv(
  RQ3_master_r2,
  "results/RQ3_master_r2.csv",
  row.names = FALSE
)

write.csv(
  RQ3_master_mediation,
  "results/RQ3_master_mediation.csv",
  row.names = FALSE
)

nrow(RQ3_run_status)

table(RQ3_run_status$Converged)

table(RQ3_run_status$Proper_Solution)

RQ3_run_status[
  RQ3_run_status$Proper_Solution == TRUE,
  c("Cell", "Rep", "CCC")
]

# --------------------------------------------------
# Step 19: Summarize RQ3 results by synthetic cell
# --------------------------------------------------

RQ3_cell_summary <- RQ3_run_status %>%
  group_by(Cell) %>%
  summarise(
    
    # Total replications available for this cell.
    N_Reps = n(),
    
    # Number whose optimizer converged.
    Converged_Reps = sum(Converged),
    
    # Number that passed all validity checks.
    Proper_Reps = sum(Proper_Solution),
    
    # Proportion of replications that produced
    # a usable SEM solution.
    Estimable_Rate = Proper_Reps / N_Reps,
    
    # CCC is summarized only across valid reps.
    Mean_CCC = ifelse(
      sum(!is.na(CCC)) > 0,
      mean(CCC, na.rm = TRUE),
      NA_real_
    ),
    
    SD_CCC = ifelse(
      sum(!is.na(CCC)) > 1,
      sd(CCC, na.rm = TRUE),
      NA_real_
    ),
    
    .groups = "drop"
  )


# Save cell-level summary.

write.csv(
  RQ3_cell_summary,
  "results/RQ3_cell_summary.csv",
  row.names = FALSE
)


# View the summary.

RQ3_cell_summary

RQ3_cell_summary %>%
  filter(Proper_Reps > 0) %>%
  arrange(desc(Mean_CCC))

# --------------------------------------------------
# Step 20: Summarize why synthetic SEMs failed
# --------------------------------------------------

RQ3_run_status %>%
  filter(Proper_Solution == FALSE) %>%
  count(Reason, sort = TRUE)

# Compare convergence versus final validity.

table(
  Converged = RQ3_run_status$Converged,
  Proper = RQ3_run_status$Proper_Solution
)

RQ3_run_status %>%
  filter(Proper_Solution == FALSE) %>%
  count(Reason, sort = TRUE)

# --------------------------------------------------
# Step 21: Overall RQ3 diagnostic summary
# --------------------------------------------------

RQ3_diagnostic_summary <- data.frame(
  
  Total_Reps = nrow(RQ3_run_status),
  
  Nonconverged = sum(
    !RQ3_run_status$Converged
  ),
  
  Zero_Variance = sum(
    RQ3_run_status$Zero_Variance,
    na.rm = TRUE
  ),
  
  Block_Saturated = sum(
    RQ3_run_status$Block_Saturated,
    na.rm = TRUE
  ),
  
  Perfect_Correlation = sum(
    RQ3_run_status$Perfect_Correlation,
    na.rm = TRUE
  ),
  
  Heywood_Case = sum(
    RQ3_run_status$Heywood_Case,
    na.rm = TRUE
  ),
  
  Proper_Solution = sum(
    RQ3_run_status$Proper_Solution
  )
)

RQ3_diagnostic_summary

write.csv(
  RQ3_diagnostic_summary,
  "results/RQ3_diagnostic_summary.csv",
  row.names = FALSE
)

# --------------------------------------------------
# Step 22: Summarize structural paths by cell
# --------------------------------------------------

RQ3_cell_paths <- RQ3_master_paths %>%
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
    
    SD_Beta = sd(
      Standardized_Beta,
      na.rm = TRUE
    ),
    
    Significant_Reps = sum(
      P_Value < .05,
      na.rm = TRUE
    ),
    
    N_Valid_Reps = n(),
    
    .groups = "drop"
  )


# Add the corresponding human coefficient.

RQ3_cell_paths <- RQ3_cell_paths %>%
  left_join(
    human_paths %>%
      select(
        Outcome,
        Predictor,
        Human_Beta = Standardized_Beta,
        Human_P = P_Value
      ),
    by = c(
      "Outcome",
      "Predictor"
    )
  )


# Check the result.

RQ3_cell_paths

# --------------------------------------------------
# Step 23: Compare direction and significance
# --------------------------------------------------

RQ3_cell_paths <- RQ3_cell_paths %>%
  mutate(
    
    # Does the synthetic mean path have the
    # same positive/negative direction as human?
    Direction_Match =
      sign(Mean_Beta) == sign(Human_Beta),
    
    # Was the human path significant?
    Human_Significant =
      Human_P < .05,
    
    # Were BOTH synthetic reps significant?
    Synthetic_Consistent_Significance =
      Significant_Reps == N_Valid_Reps
  )


RQ3_path_agreement <- RQ3_cell_paths %>%
  group_by(Cell) %>%
  summarise(
    
    Direction_Matches =
      sum(Direction_Match),
    
    Direction_Agreement =
      mean(Direction_Match),
    
    .groups = "drop"
  ) %>%
  
  left_join(
    RQ3_cell_summary %>%
      select(
        Cell,
        Proper_Reps,
        Estimable_Rate,
        Mean_CCC,
        SD_CCC
      ),
    by = "Cell"
  ) %>%
  
  arrange(desc(Mean_CCC))


RQ3_path_agreement

# --------------------------------------------------
# Step 24: Summarize R-squared by cell
# --------------------------------------------------

RQ3_cell_r2 <- RQ3_master_r2 %>%
  group_by(
    Cell,
    Outcome
  ) %>%
  summarise(
    
    Mean_R2 = mean(
      R2,
      na.rm = TRUE
    ),
    
    SD_R2 = sd(
      R2,
      na.rm = TRUE
    ),
    
    N_Valid_Reps = n(),
    
    .groups = "drop"
  )


# Add human R-squared benchmark.

RQ3_cell_r2 <- RQ3_cell_r2 %>%
  left_join(
    human_r2 %>%
      select(
        Outcome,
        Human_R2 = R2
      ),
    by = "Outcome"
  ) %>%
  
  mutate(
    Absolute_R2_Difference =
      abs(Mean_R2 - Human_R2)
  )


RQ3_cell_r2


# --------------------------------------------------
# Step 25: Summarize mediation by cell
# --------------------------------------------------

RQ3_cell_mediation <- RQ3_master_mediation %>%
  group_by(
    Cell,
    Effect
  ) %>%
  summarise(
    
    Mean_Standardized_Effect = mean(
      Standardized_Effect,
      na.rm = TRUE
    ),
    
    SD_Standardized_Effect = sd(
      Standardized_Effect,
      na.rm = TRUE
    ),
    
    Significant_Reps = sum(
      P_Value < .05,
      na.rm = TRUE
    ),
    
    N_Valid_Reps = n(),
    
    .groups = "drop"
  )


# Add the human mediation benchmark.

RQ3_cell_mediation <- RQ3_cell_mediation %>%
  left_join(
    human_mediation %>%
      select(
        Effect,
        Human_Standardized_Effect = Standardized_Effect,
        Human_P = P_Value
      ),
    by = "Effect"
  ) %>%
  
  mutate(
    
    Absolute_Effect_Difference =
      abs(
        Mean_Standardized_Effect -
          Human_Standardized_Effect
      ),
    
    Direction_Match =
      sign(Mean_Standardized_Effect) ==
      sign(Human_Standardized_Effect)
  )


RQ3_cell_mediation

write.csv(
  RQ3_cell_r2,
  "results/RQ3_cell_r2.csv",
  row.names = FALSE
)

write.csv(
  RQ3_cell_mediation,
  "results/RQ3_cell_mediation.csv",
  row.names = FALSE
)

RQ3_cell_mediation %>%
  filter(
    Effect == "indirect_TC_Sat_Cont"
  ) %>%
  arrange(
    Absolute_Effect_Difference
  )

RQ3_cell_mediation %>%
  filter(
    Effect == "indirect_TC_Sat_Cont"
  ) %>%
  arrange(
    Absolute_Effect_Difference
  ) %>%
  print(
    n = Inf,
    width = Inf
  )


# --------------------------------------------------
# Step 26: Create final RQ3 comparison table
# --------------------------------------------------

# Main mediation result only:
# Trust Confirmation -> Satisfaction -> Continuance

mediation_summary <- RQ3_cell_mediation %>%
  filter(
    Effect == "indirect_TC_Sat_Cont"
  ) %>%
  select(
    Cell,
    Mediation_Effect = Mean_Standardized_Effect,
    Mediation_SD = SD_Standardized_Effect,
    Mediation_Significant_Reps = Significant_Reps,
    Mediation_Difference = Absolute_Effect_Difference,
    Mediation_Direction_Match = Direction_Match
  )


# Summarize R-squared difference across the
# four structural outcomes.

r2_summary <- RQ3_cell_r2 %>%
  group_by(Cell) %>%
  summarise(
    Mean_Absolute_R2_Difference =
      mean(
        Absolute_R2_Difference,
        na.rm = TRUE
      ),
    .groups = "drop"
  )


# Combine everything.
#
# Start from RQ3_cell_summary so ALL 22 cells
# remain in the final table, including cells
# with zero valid SEM replications.

RQ3_final_summary <- RQ3_cell_summary %>%
  
  left_join(
    RQ3_path_agreement %>%
      select(
        Cell,
        Direction_Matches,
        Direction_Agreement
      ),
    by = "Cell"
  ) %>%
  
  left_join(
    mediation_summary,
    by = "Cell"
  ) %>%
  
  left_join(
    r2_summary,
    by = "Cell"
  ) %>%
  
  arrange(
    desc(Estimable_Rate),
    desc(Mean_CCC)
  )


# Save final table.

write.csv(
  RQ3_final_summary,
  "results/RQ3_final_summary.csv",
  row.names = FALSE
)


# View all 22 cells.

print(
  RQ3_final_summary,
  n = Inf,
  width = Inf
)





