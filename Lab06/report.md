# Lab 06 investigation

Name and package version: 
Sonia Świderek eo_processing 1.0.0

## Common exercise

Expected requests, first-run attempts, second-run attempts: Expected requests: 6. First-run attempts created: 6. Second-run attempts created: 0 (`launched_attempts: []`, all 6 members reused verified outputs with `attempts_used: 1`).

Why six requests are not six acquisition dates:The batch processes three unique Sentinel-2 acquisition dates, and each date is subsetted and evaluated across two distinct Areas of Interest, yielding 3 × 2 = 6 processing requests.

How a third input band enters the processing interface:
To add a three-band optical product, declare all three band roles in `required_bands` on the product class (`products.py`), acquire/register matching source artifacts for each band (`find_inputs` in `planning.py`), and let `runner.py` automatically prepare, align, verify, and pass all three bands into `product.calculate` without changing the runner's core loop.

Cloudy/clear river comparison: raw coverage, usable coverage, candidate water area:
For the river AOI (11,926 pixels):
4 June (cloudy): Raw coverage = 100.0%, usable coverage = 47.6% (2.2708 km²), candidate water = 0.1300 km².
5 June (clear): Raw coverage = 100.0%, usable coverage = 99.4% (4.7416 km²), candidate water = 0.2312 km².
The apparent water increase does not prove a real change in water extent because clouds hid over half of the area on 4 June. A fair comparison requires evaluating only the common valid pixels that are clear on both dates.

What disabling cloud screening changed, and what this means scientifically:
Disabling cloud screening increased usable coverage on 4 June from 47.6% to 100.0% and candidate water area from 0.1300 km² to 0.2336 km², while changing the QC status from `rejected` to `review`. Scientifically, a high fraction of finite numbers does not make a product useful: unmasked clouds and cloud shadows produce false spectral responses, corrupting surface measurements.

Effect of changing the MNDWI threshold; request identity evidence:
Raising the MNDWI threshold from `0.0` to `0.15` reduced candidate water area from 0.2312 km² to 0.1816 km², as stricter thresholding excludes mixed shore/shallow pixels. A threshold should be selected and validated against high-resolution reference imagery, ground-truth shoreline surveys, or histogram analysis for the target sensor and water type. Because `parameters` are hashed into the request specification, changing the threshold generated a brand-new `request_id` and executed a new processing attempt instead of reusing the `threshold=0.0` outputs.

QC policy change: assessment IDs before/after, and processing-attempt count:
For `work/demo/batch.json`, the initial `assess` recorded assessment IDs `1` through `6`. Running `assess --manifest work/demo/batch.json --minimum-valid-fraction 0.995` appended new assessment IDs `8` through `13` (all `rejected`, since no scene reached 0.995 valid fraction) and started 0 new processing attempts. Earlier and later assessments are both kept in `scientific_qc_assessments`, and prior `succeeded` attempts stay `succeeded` because QC evaluates recorded metrics non-destructively without invalidating valid raster outputs.
Changing only the minimum QC coverage threshold reuses already computed pixel metrics from existing attempts without recomputing rasters. Changing the cloud mask policy alters which input pixels are screened and resampled before calculation, changing the scientific specification and requiring a new processing attempt.

One useful SQL query and what its actual output tells me:
Querying `processing_attempts` joined with `latest_scientific_qc` (`WHERE a.status='succeeded' AND q.outcome='rejected'`) shows all 6 main-batch attempts as `succeeded` in execution while rejected under the `0.995` policy. Querying `processing_outputs` shows each producing attempt writes 3 named layers, and `scientific_qc_assessments` shows multiple historical assessments per attempt.

## My scientific product

Question and link to the science plan:
How does surface moisture index (NDMI) vary across two Sentinel-2 L2A acquisitions on `my_aoi` between 2 June 2025 and 15 June 2025, and how does changing the classification threshold affect candidate higher-moisture area? Full plan: `submission/science_plan.md`.

Exact commands for acquisition/registration, planning, processing, assessment and report:
```bash
python -m eo_processing acquire --config config/personal_acquisition.json --destination work/personal/inputs
python -m eo_processing init --database work/personal/catalogue.sqlite
python -m eo_processing register --database work/personal/catalogue.sqlite --bundle work/personal/inputs
python -m eo_processing plan --config config/personal_batch.json --out work/personal/batch.json
python -m eo_processing run --manifest work/personal/batch.json
python -m eo_processing assess --manifest work/personal/batch.json --minimum-valid-fraction 0.5
python -m eo_processing report --manifest work/personal/batch.json --out work/personal/report
```

Input bundle: manifest path, source item IDs, band list, checksums and where the retained subset files can be accessed:
Manifest path: work/personal/inputs/manifest.json (retained subset directory: work/personal/inputs/, complete: true, 2 members, 7,340,038 network bytes total).

Source item IDs: S2C_T34UDA_20250615T095047_L2A and S2C_T34UDA_20250602T094110_L2A.

Band list: nir, swir16, scl.

Retained subset files & SHA-256 checksums:

    S2C_T34UDA_20250615T095047_L2A-my_aoi-nir.tif: daaa76331d1e6522685c3e42f4fd2b9dbf9123d771f2817e45ef0777ecfeef20

    S2C_T34UDA_20250615T095047_L2A-my_aoi-swir16.tif: f9b0f71bdd059ee5243704eec12d583c58040961e2f3d6cc236856bf1c964eda

    S2C_T34UDA_20250615T095047_L2A-my_aoi-scl.tif: f7bcd012383b23c7c7c9672462291c65aaa302e4218105db946b64b9eaead974

    S2C_T34UDA_20250602T094110_L2A-my_aoi-nir.tif: 6c8531df1f5a665367b756df423d9fe450f025017ef808405876b3ccfcc5fe80

    S2C_T34UDA_20250602T094110_L2A-my_aoi-swir16.tif: e3ef64d7272dbbca9530a5c32fad139a4bb8eeff0d32f8c2159afad7db166f8f

    S2C_T34UDA_20250602T094110_L2A-my_aoi-scl.tif: d5679b1ef065273cdd92965bfd6ffde7e21e434bc815302bf22f1839850e8408

Extension path/version, configuration paths and frozen manifests:
Extension: extensions/ndmi_product.py (name: "ndmi_product", version: "0.1.0").

Configurations: config/personal_acquisition.json, config/personal_batch.json, and config/personal_batch_thr025.json.

Frozen manifests: work/personal/batch.json and work/personal/batch_thr025.json.

Repeat/reuse evidence and changed-request evidence:
Repeat/reuse: Re-running python -m eo_processing run --manifest work/personal/batch.json returned "launched_attempts": [] and "complete": true (attempts_used: 1), reusing verified outputs from attempt-950bd7f0bfb545eea08034ac1831b833 and attempt-a0b54ec5d0f94f988a3419e4fb5f8c9b.

Changed request: Changing threshold from 0.15 to 0.25 in config/personal_batch_thr025.json, planning work/personal/batch_thr025.json, and running it created new requests and launched two new attempts (attempt-3fc51d1aa56d41c2bf9988ef0bda2ad1 and attempt-6f7dd9b9185d477a800f3a225da9a874).

Independent check, expected result, measured result and interpretation:
Independent check: Inspected index.tif and high_moisture.tif against valid_mask.tif for attempt-950bd7f0bfb545eea08034ac1831b833 using rasterio and numpy.

Expected result: No finite pixel values outside valid_mask (valid_mask == 0 -> NaN in both index and high_moisture), and all valid NDMI values within [-1.0, 1.0].

Measured result: nan outside valid: False, hm nan outside valid: False, and finite NDMI range [-0.3976433575153351, 0.5218464136123657].

Interpretation: Invalid/masked pixels are consistently encoded as NaN across both output layers without leaking valid numbers into masked areas, and values stay inside physical/nominal bounds.

Scientific finding, usable coverage and a suspected false detection or limitation:
On my_aoi (11,926 AOI pixels on a 114x110 EPSG:32634 grid, 400 m² per pixel), usable coverage was 0.9920 (11,830 valid pixels, mean NDMI 0.1766, high_moisture_area_m2 = 2,640,800.0 m² at threshold = 0.15) on 15 June 2025 and 0.8653 (10,320 valid pixels, mean NDMI 0.1486, high_moisture_area_m2 = 2,009,200.0 m²) on 2 June 2025.

Limitation / suspected false detection: On 2 June 2025, 1,090 AOI pixels had SCL class 3 (cloud shadow) and 463 had SCL class 10 (thin cirrus); any unmasked thin cloud, shadow edge, or wet soil/open water can shift NDMI or be misclassified as high-moisture vegetation, and differing valid coverage (11,830 vs. 10,320 pixels) requires restricting direct area comparisons to common valid pixels.

Core verification result:
python -m eo_processing check-core returned "version": "1.0.0", "identical_to_class_release": true, and "changed_files": [].

Assistance used and how I verified it:
Used LLM to help me navigate and execute each step, because it is a lot of work and information to keep up and it is easy to get lost and make mistakes. Although LLM also makes mistakes so I verify each information. 

## Optional debugging clinic

Why the file existed even though the real attempt failed:

My file mode correction, and why it preserves existing bytes:

Verification result, and why the main core still matches the release:

Why the original runner correction needed new manifests while this exercise does not:
