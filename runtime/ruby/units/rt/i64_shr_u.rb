# requires: rt/u64
def i64_shr_u(a, b)
  n = b & 63
  # n == 0 must return a unchanged; for n >= 1 the unsigned-view shift already
  # lands in [0, 2**63), so the signed result needs no recentering.
  n == 0 ? a : u64(a) >> n
end
