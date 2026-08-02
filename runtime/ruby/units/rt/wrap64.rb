# Wrap an i64 add/sub result into signed range: it can leave [IMIN64, IMAX64]
# by at most one 2**64, so a single conditional adjust suffices (no mask). Only
# one arm can fire per operation. In-range values return unboxed.
def wrap64(x) = x > IMAX64 ? x - W64 : (x < IMIN64 ? x + W64 : x)
