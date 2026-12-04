---
name: swift
description: Modern Swift (6.3, flagging 6.4) and SwiftUI rules for greenfield projects — value semantics, Swift 6.2 approachable concurrency (@concurrent, MainActor default isolation, Sendable, structured concurrency), protocols/generics, performance/ARC, Swift Testing, and Apple SwiftUI view/dataflow/environment/ForEach/localization rules. Use when writing, reviewing, or optimizing Swift or SwiftUI code.
---

# Swift

Baseline: **Swift 6.3** (`swift --version`), Approachable Concurrency enabled. Items marked `6.4⚠` are accepted/unreleased — do not emit unless on 6.4.

**References (read on demand):**
- **SwiftUI** (`View`, `@Observable`, `@Environment`/`@Entry`, `ForEach`/`List`, localization, `@Animatable`): read `references/swiftui.md` before writing or reviewing SwiftUI.
- **Soft-deprecated SwiftUI APIs**: grep `references/soft-deprecated-apis.md` (don't read whole file) to verify specific APIs.

## Defaults Ladder

Move down a level only with a concrete reason:

| Need | Default | Escalate only when |
| --- | --- | --- |
| Data | `struct` / `enum` | identity, shared mutable state, inheritance, lifetime → `class` |
| Abstraction | concrete type | repeated behavior varies per type → `protocol` |
| Polymorphism | `some P` | heterogeneous storage / optionality / type hiding → `any P` |
| Execution | sync `@MainActor` | I/O → `async` → profiled hang → `@concurrent` → heavy hopping → `actor` |
| Memory | `Array` / `String` | profiled hot path → `InlineArray` / `Span` |
| Safety | safe API | C interop or profiled hot path → `Unsafe*` |

## 1. Value Semantics & Errors

- A `struct` holding a mutable reference type breaks value semantics (even behind computed properties). Keep the reference immutable, or store it `private` with COW (`if !isKnownUniquelyReferenced(&s) { s = copy(s) }` before mutating).
- Model mutually exclusive states with `enum` + associated values, not bags of optionals/booleans. Enforce invariants via private setters + validating mutators and strong ID types.
- `~Copyable` enforces unique ownership and gives structs meaningful `deinit`. Mark terminal methods `consuming`; `~Copyable` params have no default and must declare `borrowing`, `consuming`, or `inout`/`mutating`.
- Recoverable failure → `throw` (`enum` with associated values for context); programmer bug → `precondition`/`fatalError`.
- Typed throws (`throws(E)`) for internal helpers, generic error-forwarding, and constrained environments; untyped `throws` for public API evolution (`throws` ≡ `throws(any Error)`; non-throwing ≡ `throws(Never)`).
- Prefer `#require` (tests) or `precondition` with a message over bare `!`.

## 2. Concurrency

- **Build settings**: enable **Approachable Concurrency** (`NonisolatedNonsendingByDefault`) everywhere. Enable **MainActor default isolation** (`SWIFT_DEFAULT_ACTOR_ISOLATION = MainActor` / `.defaultIsolation(MainActor.self)`) for app/UI modules ONLY — **never** libraries (libraries ship `nonisolated` APIs so callers decide).
- **Isolation**:
  - `nonisolated func ... async` runs on the **caller's actor** (NOT background); `nonisolated` on a type applies to all members.
  - `@concurrent` always switches to the concurrent thread pool (CPU-heavy work after Instruments shows a hang).
  - Neither stays on the enclosing/default actor. Optimize single-threaded first; don't spawn tasks for trivial work; keep ordered work in one task.
- **`await` & actor reentrancy**: `await` suspends, breaks atomicity, and may change threads — re-check state after every `await`, never hold locks or rely on TLS across `await`. Actors give mutual exclusion, **not** transactions and **not** FIFO (highest priority first). Mutate actor state in sync methods, keep `async` methods thin, leave consistent state at `await`, and dedupe/re-check in-flight work. Need FIFO → single `Task` or `AsyncStream`.
- **`Sendable` & data races**:
  - Public value types never get inferred `Sendable` (write explicitly). Actors and `@MainActor` classes are implicitly `Sendable`.
  - Non-UI model classes: keep non-`Sendable` intentionally; mark `nonisolated` (not `Sendable`) if leaving main actor. Region-based isolation lets you send a non-`Sendable` across domains if the sender stops touching it afterward. Mark closures `@Sendable` only when crossing domains.
  - Data-race fix order: (1) don't share (local instance per job) → (2) `Sendable` value type → (3) `@MainActor`/actor → (4) `Synchronization.Mutex`/`Atomic` in `let` properties, or `@unchecked Sendable` ONLY with real internal sync (never as warning silencer; same for `nonisolated(unsafe)`).
  - Globals/statics (lazily & atomically initialized): `let` > `@MainActor` > `Mutex` > `nonisolated(unsafe)`.
  - System callbacks/delegates: `@MainActor` on owned delegate protocols; for unowned ones, `nonisolated` + `MainActor.assumeIsolated { }` (or `@preconcurrency` conformance).
- **Structured concurrency**:
  - `async let` (fixed children); `withTaskGroup` (dynamic; bound to N in-flight on unbounded inputs); `with[Throwing]DiscardingTaskGroup` for `Void` children (frees resources immediately; throwing variant cancels siblings on error).
  - `Task { }` only for lifetimes outliving scope (UI/delegate callbacks; inherits isolation+priority, manage cancellation manually). `Task.detached` almost never (inherits nothing; wrap a task group inside one detached root if needed).
  - Cancellation is cooperative: check `Task.isCancelled` / `try Task.checkCancellation()` before expensive work (including sync helpers). For suspended waits use `withTaskCancellationHandler` — runs immediately & concurrently, so guard shared state with `Mutex`/`Atomic`, NOT an actor.
  - `@TaskLocal` (optional) for context propagation. `withChecked[Throwing]Continuation`: resume **exactly once** on every path (nil stored continuation on resume; `6.4⚠` compile-time `Continuation`). `AsyncStream`/`AsyncThrowingStream`: create source inside closure, clean up in `onTermination`.

## 3. Protocols, Generics & API Design

- No per-type customization → constrained `extension` instead of a new protocol. Prefer wrapping (`struct GeometricVector<Storage: SIMD>`) over refining a wide protocol. Forced downcasts (`as!`) signal lost type relationships.
- **Protocol requirement** = dynamically dispatched customization point. **Extension-only method** = statically dispatched (shadowed by conformers, bypassed via `any P`).
- To call a method consuming an associated type on `any P`, pass it into a `some P` helper to unbox. Declare primary associated types (`protocol Container<Item>`) for caller-supplied types (not `Iterator`); tie cross-protocol types with `where` same-type constraints.
- No ObjC-style type prefixes in Swift-only APIs (avoid overly generic names); drop leading `get` on direct-return/async APIs; pair property wrappers with `@dynamicMemberLookup` keypath projection for access policies.

## 4. Performance, ARC & Unsafe

- **Algorithms first**: `removeAll(where:)` O(n) vs looped `remove(at:)` O(n²); `Data.popFirst()` O(1) vs re-slicing O(n²); avoid chained `map`/`filter`/`flatMap` intermediate arrays in hot loops (pre-size & write).
- **Profile tests in Instruments** (Time Profiler, Allocations): `platform_memmove` = copies; transient allocs = intermediate arrays; `swift_beginAccess` = exclusivity checks (move props out of nested class into parent struct); `swift_retain`/`release` = ARC traffic.
- **Levers**: `final` classes (static dispatch/inlining); WMO for generic specialization; COW for large structs with ref fields or types exceeding `any P`'s 3-word inline buffer; `[Concrete]` over `[any P]`; `T: AnyObject`; `InlineArray<N, T>` (uncopied fixed-size inline storage); `Span`/`RawSpan`/`OutputSpan` (safe non-escaping zero-ARC contiguous access); `@inline(always)` + `@specialized(where T == ...)`; batch main-actor hops with arrays; don't mark sync work `async`.
- **ARC**: guaranteed lifetime ends at **last use**, NOT closing brace (test with *Optimize Object Lifetimes*). `weak`/`unowned` are ONLY for breaking retain cycles — optional-binding a `weak` ref after last use silently drops work. Prefer tree restructuring or strong-ref APIs (`withExtendedLifetime` is a patch). Keep `deinit` free of global side effects; use `defer` at call sites.
- **Unsafe & interop**: "unsafe" = UB on precondition violation (safe APIs trap deliberately). Reserve raw pointers for C interop (smallest scope, buffer pointers for bounds, non-escaping, run ASan). Enable strict memory safety in security-critical modules. Direct C/ObjC/C++ interop; `@c` (+ `@implementation`) exposes Swift to C.

## 5. Swift Testing

- Default to **Swift Testing** (`@Test`, `#expect`, `try #require`). XCTest ONLY for `XCUIApplication`, `XCTMetric`, or Objective-C tests/exceptions.
- Suites are `struct`s (fresh instance per test; `init` setup; `class`/`actor` only for `deinit` teardown).
- `@Test(arguments:)` for parameterized tests (two collections = cartesian product; `zip()` for pairs).
- Traits: `.enabled(if:)`, `.disabled("reason")` (never comment out), `.bug(url)`, `.tags(...)`, `.timeLimit`; avoid `.serialized` (parallel randomized runs expose coupling). Use `@available`, not runtime `#available`.
- `withKnownIssue { }` for external failures; `confirmation` for N-shot callbacks; `#expect(processExitsWith: .failure) { ... }` for exit tests (macOS/Linux/FreeBSD/Windows).

## 6. Macros & Logging

- **Macros**: only for compiler-derivable boilerplate; test syntax transforms with `assertMacroExpansion`; emit diagnostics (`context.addDiagnostic`/throws) rather than uncompilable code.
- **`os.Logger(subsystem:category:)`**, never `print`. Non-numeric values redact by default (`privacy: .public` only for non-PII; `.private(mask: .hash)` for correlation). Levels: `debug` (unpersisted, compiled out unless streaming) → `info` → `notice` → `error` → `fault`. Log correlation IDs; use `format:`/`align:`. LLDB supports `swift task info` and named tasks.

## 7. Modern Syntax

| Avoid | Prefer |
| --- | --- |
| Nested ternaries / IIFE `let` init | `if` / `switch` expressions |
| 1/2/3…-arity overloads | Parameter packs (`each T`) + `for` iteration |
| `ObservableObject` + `@Published` | `@Observable` |
| Polling for object changes | `Observations { ... }` (`AsyncSequence`) |
| Stringly `NotificationCenter` `userInfo` | `MainActorMessage` / `AsyncMessage` |
| `Process` + pipes | `Subprocess` (`AsyncBufferSequence.strings()`) |
| Manual string index math | Swift Regex / `RegexBuilder` (compose `.date`/`.currency` with explicit locale; `NegativeLookahead`/`Local` against backtracking) |
| Fixed-size hot-path `[T]` | `InlineArray<N, T>` |
| `withUnsafeBufferPointer` | `.span` / `.bytes` (`RawSpan`) / `OutputSpan` |
| Pointer-based binary parsing | Swift Binary Parsing (`ParserSpan`) |
| Awkward test names | Raw identifiers (`` @Test func `...`() ``) |
| Shadowed `Module.Type` | Module selector `Module::Type` |
| *Wait for 6.4⚠* | Cancellation shield (SE-0504), `mapKeyedValues`, `@available(anyAppleOS ...)`, `@diagnose`, `weak let` / `~Sendable`, `borrow`/`mutate`/`UniqueArray`/`Ref` |
