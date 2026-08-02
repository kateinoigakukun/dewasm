# ADR-58 — Ruby Backend: Signed i64 Representation

Status: **Accepted, 2026-08-02.** Implemented in `crates/dewasm-backend-ruby/src/lib.rs` and `runtime/ruby/units/`. Revises [ADR-2](2-numeric-semantics.md)'s integer-storage convention to a per-backend choice for i64 and supersedes [ADR-43](43-ruby-i64-mask-fast-path.md) (the masked-unsigned fast path it optimized is gone). i32 is unchanged (masked-unsigned).

## Context

ADR-2 stores every integer masked-unsigned, so an i64 lives in `0..2**64-1`. On 64-bit MRI a CRuby Fixnum spans `[-2**62, 2**62)`; any value at or above `2**62` is a heap-allocated `T_BIGNUM`. Masked-unsigned forces the whole *upper half* of the i64 range (`2**62..2**64`) — and every negative-as-unsigned value such as `-1 → 0xFFFF_FFFF_FFFF_FFFF` — into bignums. ADR-43 already measured `T_BIGNUM` at ~24.5% of allocations on the converted sqlite3 workload, 91.9% of them holding fixnum-range magnitudes, and shaved the mask itself (`Rt.m64`); the allocations from the *representation* remained.

Storing i64 signed in `[-2**63, 2**63)` keeps small-magnitude values — the common case in real code (pointers, counters, small integers) — as unboxed Fixnums. `-1` is `-1`, not a bignum.

## Decision

- **i64 is a signed Ruby Integer in `[-2**63, 2**63)`; i32 stays masked-unsigned.** The public boundary is signed too: exported i64 results and the spec harness's `invoke` args/compares use the signed value (`crates/dewasm-backend-ruby/tests/spec.rs`), so generated code needs no edge conversion. The WASI layer converts at its own edge instead — u64-semantic parameters (dircookie, file offsets/sizes, timestamps) take an unsigned view via `Rt.u64`, and the all-rights sentinel is `-1` (all bits set) rather than `Rt::M64`.
- **Decision criterion: judged on `app/sqlite3_query`** (the representative real workload), with `wat/i64_alu` — a chain of uniform full-width i64 arithmetic — *allowed to regress*. A microbenchmark of adversarial 64-bit values is not the target; real code is.
- **Per-op idioms** (`W = 2**64`, `M64 = W-1`, `SIGN64 = 2**63`, `IMAX64 = 2**63-1`, `IMIN64 = -2**63`):
  - const: signed literal. add/sub: `Rt.wrap64` — one conditional `±W` adjust (the result leaves range by at most one `W`). mul/shl: `Rt.center64` — recenter `((x & M64) ^ SIGN64) - SIGN64`, both with an in-range fast path that returns unboxed.
  - and/or/xor, signed compares, `shr_s` (`>>`): direct — infinite two's complement is exact for in-range operands.
  - `shr_u`, unsigned compares, div/rem, rotl/rotr, clz, popcnt: unsigned view (`Rt.u64`) then the operation, recentering with `Rt.s64` only where the result can exceed `IMAX64`. `shr_u` returns the operand unchanged for shift-count 0.
  - narrow signed loads and the sign-extends land in signed range directly (no mask); 64-bit load/store use `IO::Buffer` `:s64`. `extend_i32_u`/`wrap_i64` stay direct. trunc/convert `_u` variants recenter through `Rt.s64`; the range/NaN traps and the `MIN/-1`, divide-by-zero traps are kept.
- **ADR-32 folding is unaffected**: every helper takes its argument once, and folded constants land in signed range.

## Rejected alternatives

- **Keep masked-unsigned (ADR-2 as written).** The status quo whose representation-level bignum churn this change targets.
- **Keep the boundary unsigned, convert per exported call.** Every export entry/exit and every import crossing would re-mask; that reintroduces the bignum at the edge and complicates the WASI layer for no benefit. Moving the (few) conversions into the WASI edge instead is smaller and keeps generated code conversion-free.
- **A microbenchmark-driven criterion.** `wat/i64_alu` is uniform full-width arithmetic, the one shape signed representation does *not* help; optimizing for it would invert the real-workload win.

## Consequences

- Positive: on the benchmark suite the converted sqlite3 query workload moves from ~90x to ~643x (relative to wasmtime); a focused probe measured ~6.5x faster on small-magnitude i64 values.
- Negative: uniform full-width i64 values run ~1.4x slower — those boxed a bignum under *both* representations (a 63-bit-magnitude value exceeds the Fixnum range either signed or unsigned), and the signed path adds the recenter arithmetic on top. `wat/i64_alu` regresses as expected; this was the accepted trade.
- **ADR-43 is superseded**: the `Rt.m64` fast path and the masked-unsigned i64 storage it refined no longer exist; the recenter idioms replace it. ADR-2's f32/NaN and trap conventions, and its masked-unsigned rule for i32 and for the other bignum backends, stand — only Ruby's i64 storage is revised, making the storage convention a per-backend choice.
- **CPython is untouched**: measured indifferent to the switch — CPython has no small-int/bignum representation split at this boundary, so the masked-unsigned storage costs nothing there and the parallel lowering table is worth keeping. **PyPy is deferred**: its int representation could benefit, but it is not a measured target yet.
