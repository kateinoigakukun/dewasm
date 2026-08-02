# The unsigned 64-bit view of a signed i64 value, in [0, 2**64). The mirror of s64.
def u64(x) = x < 0 ? x + W64 : x
