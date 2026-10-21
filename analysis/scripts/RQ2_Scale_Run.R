
# ==================================================
# Prepare All Missing Synthetic Cells
# CHI 2027 Synthetic Audience Analysis
# ==================================================

# Purpose:
# Create analysis-ready processed CSV files for
# every synthetic cell that has not yet been processed.
#
# This is preprocessing only.
# It does NOT run RQ1 or RQ2 metrics.


# --------------------------------------------------
# Step 1: Find synthetic cells
# --------------------------------------------------

synthetic_cell_folders <- list.dirs(
  "data/synthetic",
  recursive = FALSE,
  full.names = FALSE
)


# --------------------------------------------------
# Step 2: Find already processed cells
# --------------------------------------------------

processed_files <- list.files(
  "data/processed",
  pattern = "\\.csv$",
  full.names = FALSE
)

processed_cell_ids <- tools::file_path_sans_ext(
  processed_files
)


# --------------------------------------------------
# Step 3: Identify cells still needing preparation
# --------------------------------------------------

cells_to_prepare <- setdiff(
  synthetic_cell_folders,
  processed_cell_ids
)

cells_to_prepare

length(cells_to_prepare)
# --------------------------------------------------
# Step 3: Check available processed synthetic cells
# --------------------------------------------------

processed_files <- list.files(
  "data/processed",
  pattern = "\\.csv$",
  full.names = FALSE
)

processed_cell_ids <- tools::file_path_sans_ext(
  processed_files
)

processed_cell_ids


# --------------------------------------------------
# Step 4: Check raw synthetic cell folders
# --------------------------------------------------

synthetic_cell_folders <- list.dirs(
  "data/synthetic",
  recursive = FALSE,
  full.names = FALSE
)

synthetic_cell_folders


# --------------------------------------------------
# Step 5: Find cells that still need preprocessing
# --------------------------------------------------

missing_processed_cells <- setdiff(
  synthetic_cell_folders,
  processed_cell_ids
)

missing_processed_cells

length(missing_processed_cells)
