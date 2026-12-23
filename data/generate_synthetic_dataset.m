function generate_synthetic_dataset()
% GENERATE_SYNTHETIC_DATASET Creates synthetic VGA grayscale checkerboards
% with radial/tangential distortion, tilt, clutter, noise, and corner masks.

    addpath(fileparts(fileparts(mfilename('fullpath'))));
    addpath(fileparts(mfilename('fullpath')));
    cfg = config_project();
    rng(cfg.randomSeed);

    if ~exist(cfg.outputDir, 'dir')
        mkdir(cfg.outputDir);
    end

    H = cfg.imgSize(1);
    W = cfg.imgSize(2);

    for idx = 1:cfg.numImages
        % 1. Pick random board inner-corner layout [rows, cols]
        rc = cfg.boardSizes{randi(numel(cfg.boardSizes))};
        numSquaresY = rc(1) + 1;
        numSquaresX = rc(2) + 1;

        % Choose square size so board occupies ~45%-75% of the frame
        maxSqW = (0.72 * W) / numSquaresX;
        maxSqH = (0.72 * H) / numSquaresY;
        sqPx   = max(16, floor(min(maxSqW, maxSqH) * (0.65 + 0.35 * rand())));

        [boardImg, boardMask, cornersXY] = render_centered_board(H, W, numSquaresY, numSquaresX, sqPx);

        % 2. Build perspective tilt (homography)
        tformH = random_homography(W, H, cfg.tiltJitterPx);
        refObj = imref2d([H, W]);

        boardWarped = imwarp(boardImg, tformH, 'OutputView', refObj, 'Interp', 'bilinear');
        maskWarped  = imwarp(boardMask, tformH, 'OutputView', refObj, 'Interp', 'nearest');
        cornersTilt = transformPointsForward(tformH, cornersXY);

        % 3. Apply radial (k1, k2) + tangential (p1, p2) distortion
        k1 = rand_range(cfg.k1Range);
        k2 = rand_range(cfg.k2Range);
        p1 = rand_range(cfg.p1Range);
        p2 = rand_range(cfg.p2Range);

        [boardDist, maskDist, cornersDist] = apply_lens_distortion( ...
            boardWarped, maskWarped, cornersTilt, k1, k2, p1, p2);

        % 4. Composite cluttered background
        if rand() < cfg.clutterProb
            bg = make_synthetic_clutter(H, W);
        else
            bg = ones(H, W, 'single') * (0.2 + 0.6 * rand());
        end
        img = bg;
        img(maskDist) = boardDist(maskDist);

        % 5. Optical blur & Gaussian sensor noise
        blurSigma = rand_range(cfg.blurSigmaRange);
        if blurSigma > 0.15
            img = imgaussfilt(img, blurSigma);
        end
        noiseVar = rand_range(cfg.noiseVarRange);
        if noiseVar > 0
            img = imnoise(img, 'gaussian', 0, noiseVar);
        end

        % 6. Random 90/180/270 rotation (resize back to VGA if 90/270) & intensity flip
        rotK = randi([0, 3]); % 0, 90, 180, 270 deg
        if rotK > 0
            img = rot90(img, rotK);
            cornersDist = rotate_points_90(cornersDist, H, W, rotK);
            if mod(rotK, 2) == 1
                % After 90/270 deg, dimensions swapped [W, H] -> resize back to [H, W]
                sx = W / H;
                sy = H / W;
                img = imresize(img, [H, W], 'bilinear');
                cornersDist(:,1) = cornersDist(:,1) * sx;
                cornersDist(:,2) = cornersDist(:,2) * sy;
            end
        end
        if rand() < cfg.invertProb
            img = 1.0 - img;
        end
        img = single(min(max(img, 0), 1));

        % 7. Build ground-truth binary mask G(x,y) and Gaussian heatmap H(x,y)
        [G, HM] = build_corner_heatmap(cornersDist, [H, W], cfg.cornerRadiusPx, cfg.heatmapSigmaPx);

        % Save sample + distortion metadata
        meta = struct('boardSize', rc, 'k1', k1, 'k2', k2, 'p1', p1, 'p2', p2, ...
                      'blurSigma', blurSigma, 'noiseVar', noiseVar, 'rotK', rotK);
        save(fullfile(cfg.outputDir, sprintf('sample_%05d.mat', idx)), ...
             'img', 'G', 'HM', 'cornersDist', 'meta');

        % Quick sanity check plot for the first 3 samples
        if idx <= 3
            figure('Name', sprintf('Sample %d Sanity Check', idx));
            imshow(img); hold on;
            plot(cornersDist(:,1), cornersDist(:,2), 'r+', 'MarkerSize', 6, 'LineWidth', 1.2);
            title(sprintf('Board %dx%d | k1=%.2f k2=%.2f p1=%.3f p2=%.3f', ...
                  rc(1), rc(2), k1, k2, p1, p2));
            hold off;
        end
    end

    fprintf('Generated %d samples in %s\n', cfg.numImages, cfg.outputDir);
end

%% -------- Helper Functions --------

function val = rand_range(r)
    val = r(1) + (r(2) - r(1)) * rand();
end

function [canvas, mask, cornersXY] = render_centered_board(H, W, nSqY, nSqX, sqPx)
    boardH = nSqY * sqPx;
    boardW = nSqX * sqPx;
    y0 = floor((H - boardH) / 2);
    x0 = floor((W - boardW) / 2);

    % Build crisp checkerboard squares
    [rr, cc] = ndgrid(1:boardH, 1:boardW);
    sy = floor((rr - 1) / sqPx);
    sx = floor((cc - 1) / sqPx);
    board = single(mod(sy + sx, 2));

    % Slight contrast variation so it's not purely 0/1
    lowVal  = 0.05 + 0.15 * rand();
    highVal = 0.80 + 0.18 * rand();
    board   = lowVal + (highVal - lowVal) * board;

    canvas = zeros(H, W, 'single');
    mask   = false(H, W);
    canvas(y0+1:y0+boardH, x0+1:x0+boardW) = board;
    mask(y0+1:y0+boardH, x0+1:x0+boardW)   = true;

    % Inner corners sit at pixel boundaries (+0.5 shift aligns with MATLAB image coords)
    gx = x0 + (1:(nSqX-1)) * sqPx + 0.5;
    gy = y0 + (1:(nSqY-1)) * sqPx + 0.5;
    [XX, YY] = meshgrid(gx, gy);
    cornersXY = [XX(:), YY(:)];
end

function tform = random_homography(W, H, jitter)
    src = [1 1; W 1; W H; 1 H];
    dst = src + (2 * rand(4, 2) - 1) * jitter;
    tform = fitgeotform2d(src, dst, 'projective');
end

function [imgD, maskD, ptsD] = apply_lens_distortion(img, mask, pts, k1, k2, p1, p2)
    [H, W] = size(img);
    cx = W / 2; cy = H / 2;
    normScale = max(cx, cy);

    % Normalized output grid (xd, yd)
    [u, v] = meshgrid(1:W, 1:H);
    xd = (u - cx) / normScale;
    yd = (v - cy) / normScale;

    % Fixed-point inversion to find source (xu, yu) for each output pixel
    xu = xd; yu = yd;
    for it = 1:5
        r2 = xu.^2 + yu.^2;
        radial = 1 + k1 * r2 + k2 * r2.^2;
        dx = 2 * p1 * xu .* yu + p2 * (r2 + 2 * xu.^2);
        dy = p1 * (r2 + 2 * yu.^2) + 2 * p2 * xu .* yu;
        xu = (xd - dx) ./ radial;
        yu = (yd - dy) ./ radial;
    end

    uSrc = xu * normScale + cx;
    vSrc = yu * normScale + cy;

    imgD  = interp2(single(img), uSrc, vSrc, 'linear', 0);
    maskD = interp2(single(mask), uSrc, vSrc, 'nearest', 0) > 0.5;

    % Forward distort the ground-truth corners
    xn = (pts(:,1) - cx) / normScale;
    yn = (pts(:,2) - cy) / normScale;
    r2 = xn.^2 + yn.^2;
    radial = 1 + k1 * r2 + k2 * r2.^2;
    dx = 2 * p1 * xn .* yn + p2 * (r2 + 2 * xn.^2);
    dy = p1 * (r2 + 2 * yn.^2) + 2 * p2 * xn .* yn;

    ptsD = [(xn .* radial + dx) * normScale + cx, ...
            (yn .* radial + dy) * normScale + cy];
end

function bg = make_synthetic_clutter(H, W)
    % Combines random gradients, lines, and rectangles to mimic desk/wall clutter
    bg = single(rand(H, W) * 0.25 + 0.1);
    bg = imgaussfilt(bg, 4 + 6 * rand());

    numShapes = randi([5, 14]);
    for i = 1:numShapes
        x1 = randi([1, W-20]); y1 = randi([1, H-20]);
        x2 = min(W, x1 + randi([20, 140]));
        y2 = min(H, y1 + randi([20, 120]));
        bg(y1:y2, x1:x2) = single(rand() * 0.85);
    end
end

function ptsRot = rotate_points_90(pts, H, W, rotK)
    % Matches MATLAB rot90(img, rotK) counter-clockwise rotation
    x = pts(:,1); y = pts(:,2);
    switch rotK
        case 1 % 90 deg CCW: new size [W, H]
            ptsRot = [y, W - x + 1];
        case 2 % 180 deg: new size [H, W]
            ptsRot = [W - x + 1, H - y + 1];
        case 3 % 270 deg CCW: new size [W, H]
            ptsRot = [H - y + 1, x];
        otherwise
            ptsRot = pts;
    end
end
