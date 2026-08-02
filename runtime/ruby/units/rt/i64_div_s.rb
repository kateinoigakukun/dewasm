# requires: rt/trap
def i64_div_s(a, b)
  trap("integer divide by zero") if b == 0
  q = a.abs / b.abs
  q = -q if (a < 0) ^ (b < 0)
  trap("integer overflow") if q > IMAX64 # MIN / -1
  q
end
