function cfg = config_project()
% CONFIG_PROJECT Central configuration for checkerboard distortion detection.

% Image resolution (VGA: height x width)
cfg.imgSize = [480, 640]; % [H, W]

% Inner corner dimensions [rows, cols] from project outline
cfg.boardSizes = { ...
    [7, 7], ...
    [6, 9], ...
    [7, 11], ...
    [9, 9], ...
    [12, 13] ...
    };

% Dataset sizes & output directory
cfg.outputDir       = fullfile(pwd, 'dataset_synth');
cfg.numImages       = 200;   % Start small to verify; scale up (e.g., 8900) later
cfg.randomSeed      = 42;

% Distortion parameter ranges (tune after visual inspection)
cfg.k1Range         = [-0.35, 0.35];  % Radial distortion (negative = barrel, positive = pincushion)
cfg.k2Range         = [-0.08, 0.08];
cfg.p1Range         = [-0.02, 0.02];  % Tangential distortion
cfg.p2Range         = [-0.02, 0.02];
cfg.tiltJitterPx    = 45;             % Max corner shift for homography tilt (px)

% Photometric & augmentation ranges
cfg.blurSigmaRange  = [0.0, 1.8];     % Gaussian blur sigma (0 = sharp)
cfg.noiseVarRange   = [0.0, 0.005];   % imnoise Gaussian variance on [0,1] image
cfg.invertProb      = 0.5;            % Probability of inverting image intensity
cfg.clutterProb     = 0.85;           % Probability of pasting onto synthetic clutter

% Ground-truth target map parameters
cfg.cornerRadiusPx  = 2;              % Radius for binary mask G(x,y) used in Eq. (4)
cfg.heatmapSigmaPx  = 2.5;            % Sigma for smooth Gaussian heatmap (optional/viz)
end