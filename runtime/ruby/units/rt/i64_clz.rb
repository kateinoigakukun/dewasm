def i64_clz(x)
  return 64 if x == 0
  return 0 if x < 0 # bit 63 set in the unsigned view
  64 - x.bit_length
end
