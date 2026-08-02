def i64_gt_u(a, b) = ((a < 0) == (b < 0) ? a > b : a < 0) ? 1 : 0
