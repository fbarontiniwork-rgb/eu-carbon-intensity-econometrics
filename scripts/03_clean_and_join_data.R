# ==============================================================================
# Script: 03_clean_and_join_data.R
# Objective: Merge real subnational GVA and simulated emissions panels into a
#            clean econometric panel dataset.
# ==============================================================================

# 1. Load required libraries (Install if missing)
if (!require("tidyverse")) install.packages("tidyverse")
library(tidyverse)

print("Initializing R data integration pipeline...")

# 2. Define data paths
gva_path <- file.path("data", "raw_regional_gva.csv")
emissions_path <- file.path("data", "raw_regional_emissions.csv")

# 3. Read raw files
if (!file.exists(gva_path) | !file.exists(emissions_path)) {
  stop("Error: Raw data files are missing. Run python scripts 1 and 2 first!")
}

df_gva <- read_csv(gva_path, show_col_types = FALSE)
df_emissions <- read_csv(emissions_path, show_col_types = FALSE)

print("Integrating economic and environmental datasets...")

# 4. Perform an Inner Join 
# This ensures we only keep rows where both economic output AND emissions exist for a given region-year
df_panel <- df_gva %>%
  inner_join(df_emissions, by = c("nuts_id", "year"))

# 5. Econometric Engineering: Variable Transformations
# In environmental economics (like testing the Environmental Kuznets Curve), 
# we transform variables into natural logs to interpret coefficients as elasticities.
df_panel <- df_panel %>%
  mutate(
    # Log transformations
    ln_gva = log(gva_value),
    ln_emissions = log(ghg_emissions_kt),
    
    # Create a quadratic term to test for non-linear relationships (e.g., inverted-U shapes)
    ln_gva_sq = ln_gva^2
  ) %>%
  # Arrange cleanly as a balanced panel grid
  arrange(nuts_id, year)

# 6. Quality Check & Diagnostic Summary
total_regions <- length(unique(df_panel$nuts_id))
total_obs <- nrow(df_panel)

print(paste("Data Join Successful! Cleaned panel contains", total_obs, "observations."))
print(paste("Total unique NUTS-2 regions captured:", total_regions))

# 7. Export the final model-ready analytical file
output_panel_path <- file.path("data", "final_panel_matrix.csv")
write_csv(df_panel, output_panel_path)
print(paste("Master econometric file saved to:", output_panel_path))

# Display a snapshot of the final panel data matrix
print("First few rows of your final panel matrix:")
print(head(df_panel))