function [G, H] = build_corner_heatmap(cornersXY, imgSize, radiusPx, sigmaPx)
% BUILD_CORNER_HEATMAP Generates binary mask G(x,y) and Gaussian heatmap H(x,y).
%
% Inputs:
%   cornersXY : [N x 2] array of [x, y] corner coordinates (column, row)
%   imgSize   : [H, W] image dimensions
%   radiusPx  : disk radius in pixels for binary G(x,y) == 1
%   sigmaPx   : Gaussian std dev in pixels for smooth heatmap H(x,y)

H_img = imgSize(1);
W_img = imgSize(2);
G = false(H_img, W_img);
H = zeros(H_img, W_img, 'single');

if isempty(cornersXY)
    return;
end

% Keep only corners strictly inside image bounds
valid = cornersXY(:,1) >= 1 & cornersXY(:,1) <= W_img & ...
    cornersXY(:,2) >= 1 & cornersXY(:,2) <= H_img;
pts = cornersXY(valid, :);

r2 = radiusPx^2;
win = ceil(max(radiusPx, 3 * sigmaPx));

for i = 1:size(pts, 1)
    cx = pts(i, 1);
    cy = pts(i, 2);

    % Local bounding box for speed
    xMin = max(1, floor(cx - win));
    xMax = min(W_img, ceil(cx + win));
    yMin = max(1, floor(cy - win));
    yMax = min(H_img, ceil(cy + win));

    [xx, yy] = meshgrid(xMin:xMax, yMin:yMax);
    dist2 = (xx - cx).^2 + (yy - cy).^2;

    % Update binary mask G(x,y)
    G(yMin:yMax, xMin:xMax) = G(yMin:yMax, xMin:xMax) | (dist2 <= r2);

    % Update smooth heatmap H(x,y) using max so overlapping corners stay <= 1
    gPatch = exp(-dist2 / (2 * sigmaPx^2));
    H(yMin:yMax, xMin:xMax) = max(H(yMin:yMax, xMin:xMax), single(gPatch));
end
end
