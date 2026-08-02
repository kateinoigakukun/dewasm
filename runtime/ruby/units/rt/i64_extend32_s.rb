def i64_extend32_s(x) = ((x & 0xffff_ffff) ^ 0x8000_0000) - 0x8000_0000
