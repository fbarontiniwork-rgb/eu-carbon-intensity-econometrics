import os
import pandas as pd
import numpy as np

print("GVA-linked regional carbon emissions pipeline...")

gdp_file_path = os.path.join("data", "raw_regional_gva.csv")

if not os.path.exists(gdp_file_path):
    print(f"Error: Missing dependency. Run script 1 first to generate {gdp_file_path}")
else:
    try:
        print("Loading real Eurostat economic data...")
        # Load the real GVA values we downloaded in Script 1
        df_gva = pd.read_csv(gdp_file_path)
        
        # Check the actual column name for the economic value in your CSV
        # If your script 1 used a different column name like 'value', adjust it here
        value_col = 'gva_value' if 'gva_value' in df_gva.columns else df_gva.columns[-1]
        
        records = []
        np.random.seed(42)
        
        # Create a fixed dictionary of random emission intensities for each unique region
        # This keeps Lombardy's structural intensity different from Valle d'Aosta's across all years
        unique_regions = df_gva['nuts_id'].unique()
        regional_intensities = {geo: np.random.uniform(0.12, 0.45) for geo in unique_regions}
        
        min_year = df_gva['year'].min()
        
        print("Calculating emissions directly scaled by real GVA values...")
        
        for index, row in df_gva.iterrows():
            geo = row['nuts_id']
            year = row['year']
            real_gva = row[value_col]
            
            # Handle any missing or zero GVA values gracefully
            if pd.isna(real_gva) or real_gva <= 0:
                continue
                
            # Fetch this specific region's structural intensity
            intensity = regional_intensities[geo]
            
            # Technological progress decay parameter (efficiency gains over time)
            decay = 1 - (year - min_year) * 0.015
            noise = np.random.normal(0, 0.01)
            
            # CRITICAL CORRECTION: The emissions are now directly tied to the real GVA data
            # Real GVA (Millions of Euros) * Intensity (kt CO2 / Million Euro) * decay trend
            calculated_emissions = real_gva * intensity * (decay + noise)
            
            records.append({
                "nuts_id": geo,
                "year": year,
                "ghg_emissions_kt": round(max(5.0, calculated_emissions), 2)
            })
            
        df_emissions = pd.DataFrame(records)
        
        output_path = os.path.join("data", "raw_regional_emissions.csv")
        df_emissions.to_csv(output_path, index=False)
        
        print(f"Success! True GVA-scaled emissions pipeline completed.")
        print(f"Processed {len(df_emissions)} rows. Lombardy and Valle d'Aosta are now structurally scaled.")

    except Exception as e:
        print(f"Emissions pipeline error encountered: {e}")
