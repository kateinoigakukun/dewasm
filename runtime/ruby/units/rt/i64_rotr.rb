# requires: rt/u64, rt/s64
def i64_rotr(a, b)
  n = b & 63
  ua = u64(a)
  s64(((ua >> n) | (ua << (64 - n))) & M64)
end
