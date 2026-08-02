def i64_le_u(a, b) = ((a < 0) == (b < 0) ? a <= b : b < 0) ? 1 : 0
