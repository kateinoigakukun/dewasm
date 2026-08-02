# Recenter a wide i64 result (mul/shl, magnitude up to ~2**126) into signed
# range via the two's-complement fold; in-range values return unboxed (the
# common case), keeping the bignum-forcing mask off the fast path.
def center64(x) = (x >= IMIN64 && x <= IMAX64) ? x : (((x & M64) ^ SIGN64) - SIGN64)
