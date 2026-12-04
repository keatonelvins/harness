# SwiftUI

Apple-authoritative SwiftUI rules for latest OS builds; overrides prior training defaults when they conflict.

## 1. View Structure & `init`

- **Separate `View` structs per section.** Every multi-section view (header/list/footer, detail views, sidebar+main, content+counter) MUST factor each section as its own `struct: View` with narrow inputs — NOT `private var` computed properties or `@ViewBuilder` helpers (they share the parent's invalidation boundary). Reserve computed helpers only for tiny reused fragments with no independent invalidation.
- **Keep `init` O(1).** Runs on every parent `body` pass; copy properties only — never decode JSON, hit disk, allocate formatters, or build heavy structures. Put cached/async derived work on an `@State`-owned `@Observable` model or `.task`.
- **No single-child `Group`.** `Group { SingleView() }` adds `Group<T>` type-checking overhead to chained modifiers. `Group` IS valid for multiple siblings, `ForEach`, or `if`/`else` (`_ConditionalContent`) sharing modifiers.

## 2. Data Flow & `@Observable`

- **Narrow value-type inputs.** Structs compare field-by-field; pass only fields a view reads (forwarding to a child counts as reading). Don't pass large decoded structs down the tree — split into per-view structs OR store in an `@Observable` model (classes compare by pointer identity).
- **`@State`**: always `private`.
- **`@Observable` (not `ObservableObject`)**:
  - Annotate `@MainActor` unless the module sets `SWIFT_DEFAULT_ACTOR_ISOLATION` to MainActor. Unsupported on `actor`.
  - Conform stored property types — and collection element types — to `Equatable` so the generated setter skips redundant invalidations on equal writes.
  - **Granularity is per stored property** (not struct fields or collection elements; computed properties subscribe transitively to every stored property they read):
    - *Derived lookup/filter from collection*: cache as `private(set) var` updated in `didSet`/mutators.
    - *Stored struct*: flatten fields onto the `@Observable` model (if round-tripping needed, keep struct and sync flattened fields in `didSet`).
    - *Shared subset across independent subtrees*: extract a smaller `@Observable` model.
    - *`ForEach` rows*: pass narrow value fields directly for single-field rows, OR persist per-element `@Observable` instances for multi-field rows. Never index back into `model.items[index]` inside a row; never construct fresh `@Observable` instances in `body`.
  - Multiple individual property reads on one `@Observable` in one view are **not** over-subscribed — don't split.
- **Isolate `.onChange(of:)`**: if a dependency (`@Environment`, `@Binding`, `@Observable`) is read ONLY for `.onChange` (not rendered) AND the host body is non-trivial, extract the dependency + `.onChange` into a `ViewModifier`. Skip if rendered or host body is trivial.
- **KeyPath bindings over closure bindings**: use `@Bindable` + KeyPath/subscript (`$model[scoreFor: player]`, adding a labeled `subscript` if needed) instead of `Binding(get:set:)` (allocates per body pass, breaks comparison).

## 3. Environment & Focus Values

Applies equally to `EnvironmentValues`/`@Environment` and `FocusedValues`/`@FocusedValue`.

- **Comparison**: structs compare field-by-field (`Equatable` is a fast path, not required); classes by pointer identity; closures cannot be compared reliably; **every environment write walks the whole subtree** and re-reads keys (including fallback defaults).
- **Use `@Entry`** for custom `EnvironmentValues`, `Transaction`, `ContainerValues`, and `FocusedValues` (`FocusedValues` entries must be Optional with no default).
- **No closures in custom keys (unconditional).** Wrapping in a struct or hoisting to a `let` on `View` does NOT fix it.
  - *Exception*: framework action keys (`\.openURL`, `\.dismiss`, `\.refresh`, etc.) are designed for closures — skip this rule.
  - *Fixes*: (A) defunctionalize into a value struct storing captures + `callAsFunction` (keep call syntax) or named method (clearer semantics); for open/polymorphic handlers use a protocol `@Entry` + concrete structs; (B) `@Observable` via `.environment(model)` when handlers share state / closed set.
- **No rapidly updating values in environment** — scroll offset (`scrollPosition`/`onScrollGeometryChange`), size (`GeometryReader`/`onGeometryChange`), `DragGesture.onChanged`, `TimelineView`/`CADisplayLink`, `Timer`, pointer/hover. Every write checks EVERY env-reading view in the subtree.
  - *Fix*: store in `@Observable` AND **coarsen** to threshold properties (`isWide: Bool` in `didSet`) or per-item `@Observable` models (`item.isVisible` → O(1) invalidation, superior to shared `Set<Int>`).
  - Purely visual scroll effects (no non-rendering logic): use `scrollTransition` / `visualEffect` (skips body evaluation).
- **Stable `@Entry` / `defaultValue` expressions.** `@Entry` wraps its initializer in a computed getter (same trap as manual `static var defaultValue { ... }`). Defaults returning a new result per call (`Model()`, `Date()`, `UUID()`, struct with `let logger = Logger()`) invalidate fallback readers on every unrelated env write.
  - *Operative test*: "Does it return a different value between calls?" — NOT "contains a class?" or "is `Equatable`?"
  - *Not fixes*: conforming to `Equatable` (masks invalidation while still allocating/splitting instances); defensively memoizing or adding `Equatable` to **already-stable defaults** (literals, `nil`, payload-free enum cases, `static let`/module `let`, structs capturing only those — leave untouched).
  - *Pick one fix decisively*:
    - Readers check sentinels (`id.isEmpty`, `count == 0`, `.none`, `=== sentinel`) → **Optional `@Entry var x: T?`** (`nil` default) + `if let`.
    - Default is a real instance → **`@Entry var x = _default` + `private static let _default = ...`** (short inline) OR **manual `EnvironmentKey` with `static let defaultValue`** (never `static var`; complex/shared defaults).
- **Unused `@Environment` / `@FocusedValue`**: verify unused across `body`, its helpers, and `_prop`. KeyPath form (`@Environment(\.key)`) subscribes even when unread → delete (active perf fix). Type form (`@Environment(Model.self)`) has no live cost unless default is unstable → dead-code cleanup.

## 4. `ForEach` & Data-Driven Containers

Applies to `ForEach`, `List`, `Table`, `OutlineGroup`, and `Picker`/`DisclosureGroup` with `ForEach`.

- **Identity**: must be **stable**, **unique**, **cheap to hash** (`UUID`/`Int`/short `String`/`URL` — never `id: \.self` on large `Hashable` structs; keep `Hashable` intact), **independent of mutable fields**, and **outlive `body`** (never construct `Item(id: UUID())` in `body` — synthesize once in durable storage or use an immutable natural key). Prefer `Identifiable` for types with natural identity; explicit `id:` otherwise.
- **No positional IDs**: never `.indices` or `\.offset`. Pass `items.enumerated()` directly with `id: \.element.id` (no `Array(...)` wrapper needed).
- **No inline sort/filter/group** in `ForEach`: cache derived collections on `@Observable` (`didSet`) or `@State` + `.onChange`. Cheap slices/`prefix(n)` are fine.
- **Unary `List` rows**: `List` skips evaluating every row's body to compute IDs only when each row yields a constant 1 top-level view:
  - Wrap top-level `switch` or `if`/`else` in a single-root container (`VStack`/`HStack`/`ZStack` — `Group`/`ForEach` are passthroughs, NOT unary; don't flatten into conditional modifiers).
  - No bare top-level `if` without `else` (0 or 1 views): wrap in container for optional interior content, or filter upstream to skip rows.
  - Never `AnyView` as a row (nor `@ViewBuilder` returning bare `switch`); wrap in concrete unary row view.
  - Diagnose with launch arg `-LogForEachSlowPath YES`.

## 5. Concurrency in SwiftUI

- `View` (and `@State`) is `@MainActor`-isolated.
- Off-main `@Sendable` closures (`visualEffect`, `Shape.path(in:)`, `Layout`, `onGeometryChange`): copy only needed values in capture list (`[pulse]`), never capture `self`.
- Action callbacks are sync on purpose: run `withAnimation` and frame-critical updates synchronously in the callback; open `Task { }` only for async follow-up. Keep observable state on the seam so async logic is testable without SwiftUI.

## 6. Modifiers, Animations & Soft-Deprecated APIs

- **Never write conditional `.if` `@ViewBuilder` modifiers** (`if cond { transform(self) } else { self }`): breaks structural identity, resets `@State`, breaks animations. Use ternary/optional modifier arguments (`.foregroundStyle(flag ? .red : .primary)`).
- **Custom `Animatable`**: prefer `@Animatable` macro on `View`/`Shape` + `@AnimatableIgnored` for non-animated properties (or conform property type to `Animatable`/`VectorArithmetic`). Manual `animatableData` only for custom clamping/normalization/derived math: use `AnimatableValues`.
- **Never emit soft-deprecated SwiftUI APIs** (`deprecated: 100000.0` in SDK headers). Grep `references/soft-deprecated-apis.md` when unsure; replace any that appear.

## 7. Localization

- **Catalogs & bundles**: `.xcstrings` syncs on build once created (`tableName:` for multiple). Frameworks and Swift packages MUST pass `bundle: #bundle` (not `Bundle.module`).
- **Views & types**: SwiftUI views auto-localize literals via `LocalizedStringKey` — never wrap in `String(localized:)`. Use `Text(verbatim:)` to opt out on literals (`String` vars already skip). Type user-facing strings on non-view types/models as `LocalizedStringResource` (or `LocalizedStringKey`) so resolution defers to display time; use enums returning `LocalizedStringResource` for fixed key sets.
- **Composition & casing**: interpolate (`"Error: \(msg)"`), never `+` concatenate or glue `Text` fragments. Bake desired case into literals instead of `.textCase(_:)` (display user input as-is; if unavoidable use `.localizedUppercase`/`.localizedCapitalized`).
- **Formatting & layout**: `Text(_:format:)` / `.formatted()` (`.dateTime`, `.currency(code:)`, `Array.formatted()`), never `DateFormatter`/`NumberFormatter`/`"$\(p)"`/`joined(separator: ", ")`. Use `.leading`/`.trailing` (never `.left`/`.right`), semantic text styles (`.body`) over fixed point sizes, no fixed text frames (`ViewThatFits`), and `@Environment(\.locale)` over `Locale.current`.
- **Outside views & comments**: `String(localized:)` with interpolation (never `NSLocalizedString` or `String(format:)`). Add `comment:` on ambiguous strings; describe placeholders by position; keep one source of truth between code and catalog.
