# Unsigned i64 compares on the signed representation, allocation-free: with equal
# sign bits the signed compare agrees with the unsigned one; with differing sign
# bits the negative operand is the unsigned-larger.
def i64_lt_u(a, b) = ((a < 0) == (b < 0) ? a < b : b < 0) ? 1 : 0
