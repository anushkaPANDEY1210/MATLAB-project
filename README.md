# MATLAB-project

1. config_project.m — Purpose: Central configuration module returning a single cfg struct so image dimensions, board layouts, distortion bounds, and target-map parameters stay consistent across data generation, training, and evaluation. (Call cfg = config_project(); from any script when the project root is on the MATLAB path.)
2. data/build_corner_heatmap.m — Purpose: Converts continuous sub-pixel inner-corner coordinates into pixel-wise ground-truth target maps: a binary mask G(x,y) for the class-balanced log-loss (Equation 4) and a smooth Gaussian heatmap H(x,y) for visualization or MSE ablations. (Calling build_corner_heatmap with no arguments raises Not enough input arguments. Call it with all four inputs)
3. data/generate_synthetic_dataset.m — Purpose: Generates a reproducible dataset of distorted VGA grayscale checkerboard images along with aligned corner coordinates, target masks, and distortion metadata saved as .mat files.
