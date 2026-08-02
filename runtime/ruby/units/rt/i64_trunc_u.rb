# requires: rt/trunc_checked, rt/s64
def i64_trunc_u(x) = s64(trunc_checked(x, 0, M64))
