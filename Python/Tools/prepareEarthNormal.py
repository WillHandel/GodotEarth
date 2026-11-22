import argparse
from pathlib import Path

import numpy as np
import rasterio
from rasterio.transform import from_bounds
from rasterio.warp import reproject, Resampling
from PIL import Image

EARTH_RADIUS_M = 6_371_008.8


def generate_normal_map(source, destination, width=4096, height=2048):

    elevation = np.full(
        (height, width),
        np.nan,
        dtype=np.float32
    )

    destination_transform = from_bounds(
        -180, -90, 180, 90,
        width, height
    )

    # Read elevation from the source GeoTIFF.
    with rasterio.open(source) as src:

        if src.crs is None:
            raise ValueError("The elevation file has no CRS.")

        reproject(
            source=rasterio.band(src, 1),
            destination=elevation,
            src_transform=src.transform,
            src_crs=src.crs,
            dst_transform=destination_transform,
            dst_crs="EPSG:4326",
            src_nodata=src.nodata,
            dst_nodata=np.nan,
            resampling=Resampling.bilinear
        )

    valid = np.isfinite(elevation)

    # Approximate land relief only. This simple version
    # flattens bathymetry and below-sea-level land.
    heights = np.where(
        valid & (elevation > 0.0),
        elevation,
        0.0
    ).astype(np.float64)

    # Latitude of each output pixel row.
    latitude = (
        90.0 -
        (np.arange(height) + 0.5) * (180.0 / height)
    )

    latitude = np.deg2rad(latitude)

    # Geographic pixel spacing in meters.
    dx = (
        EARTH_RADIUS_M *
        np.cos(latitude) *
        (2.0 * np.pi / width)
    )[:, None]

    dx = np.maximum(dx, 10.0)

    dy = EARTH_RADIUS_M * np.pi / height

    east_gradient = (
        np.roll(heights, -1, axis=1) -
        np.roll(heights, 1, axis=1)
    ) / (2.0 * dx)

    south_gradient = (
        np.roll(heights, -1, axis=0) -
        np.roll(heights, 1, axis=0)
    ) / (2.0 * dy)

    # Avoid wrapping gradients between the poles.
    south_gradient[0] = (
        heights[1] - heights[0]
    ) / dy

    south_gradient[-1] = (
        heights[-1] - heights[-2]
    ) / dy

    # Local normal convention: East, South, Up.
    normals = np.stack(
        (
            -east_gradient,
            -south_gradient,
            np.ones_like(heights)
        ),
        axis=-1
    )

    normals /= np.linalg.norm(
        normals,
        axis=-1,
        keepdims=True
    )

    # Convert [-1,1] normal values into RGB [0,255].
    rgb = np.clip(
        (normals + 1.0) * 127.5,
        0,
        255
    ).astype(np.uint8)

    rgb[~valid] = (128, 128, 255)

    output = Path(destination)
    output.parent.mkdir(
        parents=True,
        exist_ok=True
    )

    Image.fromarray(rgb).save(output)

    print("Saved normal map:", output)


if __name__ == "__main__":

    parser = argparse.ArgumentParser()

    parser.add_argument("--etopo", required=True)

    parser.add_argument(
        "--output",
        default="assets/earth/earth_normal.png"
    )

    args = parser.parse_args()

    generate_normal_map(
        args.etopo,
        args.output
    )
