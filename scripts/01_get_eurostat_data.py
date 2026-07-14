import os
import requests
import pandas as pd

print("Running corrected Eurostat economic data pipeline...")
url = "https://ec.europa.eu/eurostat/api/dissemination/statistics/1.0/data/nama_10r_3gdp?format=JSON&lang=EN"

try:
    response = requests.get(url, timeout=30)
    response.raise_for_status()
    data = response.json()
    
    # Extract dimensions
    geo_list = list(data['dimension']['geo']['category']['index'].keys())
    time_list = list(data['dimension']['time']['category']['index'].keys())
    
    # Eurostat drops flat data arrays in 'value'. We must map the index positions.
    # Index formula: (geo_position * len(time_list)) + time_position
    records = []
    
    print("Mapping geographic positions to numeric economic values...")
    for g_idx, geo in enumerate(geo_list):
        if len(geo) == 4:  # Enforce NUTS-2 level
            for t_idx, year in enumerate(time_list):
                
                # Calculate the exact sequential index Eurostat uses for this pair
                flat_index = str(g_idx * len(time_list) + t_idx)
                
                # Check if the value exists in the JSON dictionary
                if flat_index in data['value']:
                    gva_val = data['value'][flat_index]
                else:
                    gva_val = None  # Missing data
                
                if gva_val is not None:
                    records.append({
                        "nuts_id": geo,
                        "year": int(year),
                        "gva_value": float(gva_val)  # Force numeric type
                    })
                    
    df = pd.DataFrame(records)
    
    # Ensure directory exists and save
    os.makedirs("data", exist_ok=True)
    output_path = os.path.join("data", "raw_regional_gva.csv")
    df.to_csv(output_path, index=False)
    print(f"Success! Script 1 updated. Verified numeric data saved to: {output_path}")
    print(df.head())  # Show first few rows to verify values are there

except Exception as e:
    print(f"Script 1 error: {e}")
