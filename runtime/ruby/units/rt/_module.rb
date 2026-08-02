M32 = 0xffff_ffff
M64 = 0xffff_ffff_ffff_ffff
# i64 is stored signed (ADR-58): values live in [IMIN64, IMAX64]. W64 = 2**64,
# SIGN64 = the sign bit; used by the wrap/recenter helpers.
W64 = 0x1_0000_0000_0000_0000
SIGN64 = 0x8000_0000_0000_0000
IMAX64 = 0x7fff_ffff_ffff_ffff
IMIN64 = -0x8000_0000_0000_0000

module_function
