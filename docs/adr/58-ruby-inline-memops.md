# ADR-58 — Ruby Emitter Inlines Linear-Memory Loads and Stores

Status: **Accepted, 2026-08-02.** The Ruby emitter lowers each load/store to an inline access on a hoisted `IO::Buffer` reference instead of an `Rt::Memory#i32_load`-style method call. The `Rt::Memory` wrapper methods stay for the WASI units and bulk/rare ops; the full gate is green (spec 257/257, wasi 72/72, convert suite). Implemented in `crates/dewasm-backend-ruby/src/lib.rs` (`load_inline`/`store_inline`, the `@mem_buf` hoist).

## Context

ADR-33 made linear memory `IO::Buffer`-backed, but every generated access still went through an interpreted Ruby method call (`@memory.i32_load(a)`) — one frame per access, plus an ivar read, before reaching the zero-alloc `get_value`. At WASI-syscall or C-API density that method dispatch is the cost, not the accessor. The benchmark suite (ADR-57) isolates it: `wat/mem_rw` runs ~165x slower than wasmtime against `wat/i32_alu`'s ~90x, and `c/sha256` / `c/wordcount` sit at ~3x the ALU baseline — memory-traffic-bound code pays for the wrapper on every access. ADR-52 made exactly this move for Bash (dropping DOOM's tick 2.5x); ADR-1's ordering applies — this changes emitted shape, not semantics, and the spec harness gates it.

## Decision

The module hoists `@mem_buf = @memory.buffer` wherever it binds a memory — local or imported — right after the bind, so a module with no memory hoists nothing and instantiation is untouched. `attr_reader :buffer` (ADR-33) exposes it. A load lowers to a parenthesised sequence expression `(__a = <addr>; Rt.trap("out of bounds memory access") if __a + N > @mem_buf.size; <access>)`; a store to `__sa = <addr>; __v = <value>; Rt.trap(...) if __sa + N > @mem_buf.size; @mem_buf.set_value(...)`. Signedness, i64 masking, narrow-store masking and the f32 bit-conversion path (`Rt.f32_from_bits`/`Rt.f32_bits`, ADR-2) mirror the `memory/*` units exactly.

Two rules discriminate the design:

- **Hoist the buffer, never the size.** `IO::Buffer#resize` is in-place, so buffer identity survives `grow` and a hoisted reference stays valid; but a cached byte length would go stale the moment a *linked* module grows a shared memory (ADR-16/ADR-35: modules share one `Rt::Memory` via imports). The bound is therefore re-read live from `@mem_buf.size` on every access — the criterion is *correctness of a shared-memory grow outranks saving one size query*. `grow`/`size`/`copy`/`fill`/`init` stay on the wrapper (rare or bulk, and `grow` must go through the object).

- **The trap stays an explicit check dewasm controls, not `IO::Buffer`'s error.** The bounds test is the same `a + N > size` the units use, moved inline against the live size. The address is evaluated once into `__a` (single-eval: no exponential blow-up when a load's address is itself a load) and the check runs *before* the accessor, so a nested trapping operand (`i32.div_s … 0` inside an address, `unreachable` inside a value) propagates with its own message instead of being relabelled. Stores keep `__sa`/`__v` distinct from the load scratch `__a` and evaluate both operands before the check, matching wasm's operand-then-trap order and the prior wrapper's behaviour.

## Rejected alternatives

- **Rescue `IO::Buffer`'s out-of-range `ArgumentError` into the trap** — verified to fire exactly at `a + N > size` (partial-overlap, zero-size and negative-offset cases included). Rejected for the same reason ADR-33 rejected it (couple correctness to an experimental API's bounds behaviour, not a rule dewasm controls) and one more the inlining exposes: a `rescue` modifier catches `StandardError`, and `Rt::Trap`/`Rt::Exit` are `StandardError`s, so a rescue wide enough to be written inline would swallow a *nested* operand's genuine trap and relabel it "out of bounds memory access". Making it safe needs the address pre-evaluated out of the rescue anyway — the same scratch the explicit check uses, with no message-control benefit.
- **Cache the byte size in an ivar/local** — one fewer `@mem_buf.size` call per access, but wrong under shared-memory `grow`; the linking and `memory_grow` spec files are the arbiter.
- **Inline the WASI/bulk paths too** — they call the wrapper units (`fd_write`, `fd_read`, …); per-call overhead is amortised over the syscall, and inlining would fork the load/store semantics into more places than the spec suite comfortably guards. The units remain and the units lint keeps binding them.

## Consequences

- Positive: every generated hot load/store sheds an interpreted Ruby method frame, reaching `IO::Buffer`'s zero-alloc accessor directly through the hoisted reference; `wat/mem_rw`, `c/sha256` and `c/wordcount` are the intended beneficiaries (owner measures).
- Negative: load/store semantics now live in two places — the emitter helpers and the `Rt::Memory` units the WASI code still calls — so the spec suite is the guard against drift (as ADR-52 accepted for Bash). Generated files grow: each access expands from one call to a short scratch-and-check sequence.
- Carry-over: the `Rt::Memory` wrapper is unchanged and still the single integration point if `IO::Buffer`'s experimental API shifts (ADR-33).

See also: [ADR-33](33-ruby-io-buffer-memory.md) (the `IO::Buffer` representation and the explicit-check-not-the-accessor-error principle this extends), [ADR-52](52-bash-inline-memops.md) (the same inlining for Bash), [ADR-2](2-numeric-semantics.md) (the f32/NaN and masking conventions preserved), [ADR-16](16-ruby-wasm1-completion.md)/[ADR-35](35-bash-cross-module-linking.md) (shared memory via imports, why the size is never cached).
