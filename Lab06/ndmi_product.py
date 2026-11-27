"""Copy to a name of your choosing and implement your own scientific product.

This is the only supplied Python starter that needs completing. Core code is
shared. Consult docs/PRODUCT_CONTRACT.md and the complete MNDWI implementation.
"""
import numpy as np
from eo_processing.products import ProductResult, normalized_difference


class NdmiProduct:
    name = "ndmi_product"
    version = "0.1.0"
    required_bands = ("nir", "swir16")
    output_roles = ("index", "high_moisture")
    primary_role = "index"
    nominal_range = (-1.0, 1.0)
    default_parameters = {"epsilon": 0.000001, "threshold": 0.15}

    def calculate(self, bands, valid, parameters, pixel_area_m2):
        valid_mask = np.asarray(valid, dtype=bool)
        pixel_area = float(pixel_area_m2)
        epsilon = float(parameters["epsilon"])
        threshold = float(parameters["threshold"])

        index = normalized_difference(bands["nir"], bands["swir16"], epsilon)
        index[~valid_mask] = np.nan

        observed = valid_mask & np.isfinite(index)
        high_moisture = np.full(index.shape, np.nan, dtype="float32")
        high_moisture[observed] = (index[observed] > threshold).astype("float32")

        high_moisture_pixels = int(np.count_nonzero(high_moisture == 1.0))
        observed_pixels = int(np.count_nonzero(observed))

        metrics = {
            "high_moisture_pixels": high_moisture_pixels,
            "high_moisture_area_m2": float(high_moisture_pixels * pixel_area),
            "observed_area_m2": float(observed_pixels * pixel_area),
            "threshold": threshold,
        }
        return ProductResult(
            {"index": index.astype("float32"), "high_moisture": high_moisture},
            metrics,
        )


PRODUCT = NdmiProduct()