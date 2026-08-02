# requires: rt/trap
def i64_rem_s(a, b)
  trap("integer divide by zero") if b == 0
  r = a.abs % b.abs
  r = -r if a < 0
  r
end
