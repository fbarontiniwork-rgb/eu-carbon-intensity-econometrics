# ==============================================================================
# Script: 04_run_regression.R
# Objective: Run Pooled OLS, Fixed Effects, and Random Effects models;
#            Perform the Hausman Test to select the consistent estimator.
# ==============================================================================

# 1. Install and load necessary econometric packages
required_packages <- c("tidyverse", "plm", "lmtest", "sandwich")
new_packages <- required_packages[!(required_packages %in% installed.packages()[, "Package"])]
if (length(new_packages)) install.packages(new_packages)

library(tidyverse)
library(plm)
library(lmtest)
library(sandwich)

print("Loading dataset...")
df_panel <- read_csv(file.path("data", "final_panel_matrix.csv"), show_col_types = FALSE)

# 2. Declare the Panel Structure (individual index = nuts_id, time index = year)
# This converts our dataframe into a specialized 'pdata.frame' for panel math
p_df <- pdata.frame(df_panel, index = c("nuts_id", "year"))

# Define our model formula: log(Emissions) = b0 + b1*log(GVA) + b2*(log(GVA))^2
# This quadratic form lets us test for an inverted-U shape (Environmental Kuznets Curve)
eq_formula <- ln_emissions ~ ln_gva + ln_gva_sq

print("Estimating models...")

# Model A: Pooled OLS (Baseline - ignores panel structure)
model_pooled <- plm(eq_formula, data = p_df, model = "pooling")

# Model B: Fixed Effects (Within estimator - controls for time-invariant local traits)
model_fe <- plm(eq_formula, data = p_df, model = "within")

# Model C: Random Effects (GLS estimator)
model_re <- plm(eq_formula, data = p_df, model = "random")

# 3. Diagnostic Testing: The Hausman Test
# Null Hypothesis (H0): Random Effects is consistent and efficient.
# Alternative Hypothesis (H1): Fixed Effects is consistent; Random Effects is biased.
hausman_result <- phtest(model_fe, model_re)

# 4. Print Results
cat("\n================================================================\n")
cat("                     PANEL MODEL ESTIMATION                      \n")
cat("================================================================\n\n")

print("--- FIXED EFFECTS MODEL SUMMARY ---")
print(summary(model_fe))

cat("\n----------------------------------------------------------------\n")
print("--- HAUSMAN DIAGNOSTIC TEST ---")
print(hausman_result)

# Decoupling check: If b1 > 0 and b2 < 0, we have an inverted-U (decoupling occurs at high income)
# If b1 < 0 and b2 is non-significant, we have absolute linear decoupling.