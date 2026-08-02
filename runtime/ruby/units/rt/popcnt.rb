# Shared by i32 (always non-negative) and i64 (signed): a negative i64 counts
# its unsigned-view bits.
def popcnt(x) = (x < 0 ? x + W64 : x).to_s(2).count("1")
