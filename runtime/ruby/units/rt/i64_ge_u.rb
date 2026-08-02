def i64_ge_u(a, b) = ((a < 0) == (b < 0) ? a >= b : a < 0) ? 1 : 0
