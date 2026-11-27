# My scientific product

# My scientific product

Name:
Sonia Świderek

Scientific question:
How does surface moisture index (NDMI) vary across two Sentinel-2 L2A acquisitions and a small area of interest between drier and wetter/more vegetated conditions, and how does a classification threshold affect candidate higher-moisture area?

Product name, method/equation and authoritative source:
Product name: `ndmi` (Normalized Difference Moisture Index with optional moisture threshold layer).
Equation:
NDMI = (nir - swir16) / (nir + swir16 + epsilon)
where nir is Sentinel-2 B08 reflectance, swir16 is Sentinel-2 B11 reflectance, and epsilon is a small positive guard against division by zero.

Required bands and why they measure the relevant property:
- `nir` (Sentinel-2 B08): strongly reflected by internal leaf cellular structure and vegetation canopies.
- `swir16` (Sentinel-2 B11): sensitive to leaf/surface water content and soil moisture (water absorbs short-wave infrared radiation, lowering reflectance as moisture increases).
Together, their normalized difference contrasts structural reflectance against water absorption.

AOI name(s), exact bbox(es), and reason for selecting them:
- AOI `my_aoi`: exact bbox `[19.91, 50.04, 19.94, 50.06]` in `EPSG:4326`. Selected as a compact multi-cover area with vegetated, non-vegetated/soil, and water/moisture contrast within processing limits.

Acquisition IDs and dates; why these dates are appropriate:
- `S2C_T34UDA_20250602T094110_L2A` (2 June 2025) and `S2C_T34UDA_20250615T095047_L2A` (15 June 2025) from Sentinel-2 Collection 1 L2A (`sentinel-2-c1-l2a`). Both acquisitions fall within the active early-summer growing period in the same tile and AOI, allowing comparison of moisture conditions and cloud/shadow screening effects across two distinct dates while keeping each request single-scene.

Preparation choices: calibration source, target grid, SCL exclusions, domain restrictions:
- Calibration source: Sentinel-2 L2A raster metadata converted to reflectance in `preparation.py`.
- Target grid: projected metric grid `EPSG:32634` at `20 m` resolution.
- SCL exclusions: `mask_policy = "scl"` excluding `[0, 1, 2, 3, 7, 8, 9, 10, 11]`.
- Domain restrictions: denominator guard with `epsilon` and `NaN` assigned to invalid or non-finite pixels across all output layers.

Output layers, metric(s), and their units:
- Layers: `index` and `high_moisture`, alongside `valid_mask`.
- Summary metrics: `high_moisture_pixels`, `high_moisture_area_m2`, `observed_area_m2`, and `threshold`.

One scientifically meaningful parameter to vary:
- `threshold` applied to NDMI to separate higher-moisture pixels from drier or non-vegetated pixels.

What observation or reference could reveal a wrong implementation?
- Checking `index.tif` and `high_moisture.tif` against `valid_mask.tif` to confirm no finite values appear outside valid pixels, verifying hand-calculated `(nir - swir16) / (nir + swir16 + epsilon)` on known pixels from calibrated inputs, and confirming physical sign behavior across vegetation, soil/dry surfaces, and open water.

Main limitation or confounding factor:
- Residual thin clouds, cloud shadows, soil background exposure, and open/standing water can confound NDMI: surface water and wet soil have different physical/radiometric meanings than plant canopy water content, and partial cloud/shadow cover reduces valid pixel counts, requiring common valid coverage for direct area comparisons.