Internal Helper Functions
rand_range(r) — Uniform random sample in [r(1), r(2)].

render_centered_board(H, W, nSqY, nSqX, sqPx) — Builds the undistorted board, mask, and inner-corner coordinates.

random_homography(W, H, jitter) — Creates a random projective transform.

apply_lens_distortion(img, mask, pts, k1, k2, p1, p2) — Inverse-warps images/masks and forward-projects corner points.

make_synthetic_clutter(H, W) — Synthesizes textured background clutter.

rotate_points_90(pts, H, W, rotK) — Rotates [x, y] points consistently with rot90(img, rotK)
