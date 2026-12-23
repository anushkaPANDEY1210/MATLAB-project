# MATLAB-project

1. config_project.m — Single source of truth for dimensions, board sizes, distortion bounds, and paths.
2. data/build_corner_heatmap.m — Converts continuous sub-pixel corner coordinates into the binary mask $G(x,y)$ (for Equation 4) and a smooth Gaussian target map.
3. data/generate_synthetic_dataset.m — Renders clean checkerboards, applies perspective tilt (homography) + Brown–Conrady radial/tangential distortion, composites cluttered backgrounds, adds blur/noise, rotates/inverts, and transforms the exact ground-truth corners through the same geometry.
