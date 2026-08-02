# Wrap an i64 result that cannot be negative: `add`, `mul` and `shl` take
# operands already in `0...2**64`, so `m64`'s sign test is dead there and only
# the upper bound can fail. One comparison instead of two on the hot path.
def m64u(x) = x <= M64 ? x : (x & M64)
