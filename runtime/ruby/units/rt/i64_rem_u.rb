# requires: rt/trap, rt/u64, rt/s64
def i64_rem_u(a, b)
  trap("integer divide by zero") if b == 0
  s64(u64(a) % u64(b))
end
