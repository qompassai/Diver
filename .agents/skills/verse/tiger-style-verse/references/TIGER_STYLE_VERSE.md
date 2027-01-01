<!--
===============================================================================
TIGER_STYLE_VERSE.md
Tiger Style for Verse — reference for the tiger-style-verse skill
===============================================================================

A safety-first Verse coding standard, written as Markdown. This file is the
full reference; SKILL.md is the operational core. When the two disagree,
this document wins.

Priority:
    1. Safety
    2. Performance
    3. Developer Experience

This document is an independent Verse adaptation of TigerBeetle's Tiger
Style engineering philosophy. It is not an official TigerBeetle or Epic
Games document.

Evidence discipline: every semantic claim in this guide traces to Epic's
Verse Code Style Guide, the Book of Verse, Epic-staff statements, or the
generated API digests, as researched 2026-11-23 (see §15.4). Claims that
rest on a single weak or community source are marked as such in place.
Where Epic's own materials disagree with each other, this guide pins one
choice and records why (§11.2).
-->

# Tiger Style for Verse

**Safety > performance > developer experience.**

A practical coding standard for Verse — Epic Games' functional-logic
language for UEFN (Unreal Editor for Fortnite) today and, by Epic's
announced roadmap, the gameplay programming model of Unreal Engine 6.
This is an independent interpretation of
[TigerBeetle's Tiger Style](https://github.com/tigerbeetle/tigerbeetle/blob/main/docs/TIGER_STYLE.md),
not an official TigerBeetle or Epic document.

| Policy | Baseline |
| --- | --- |
| Targets | UEFN (shipped) and UE6 (announced; Early Access targeted end of 2027) — dual-target by Owner ruling, 2026-11-23 |
| Version pin | Fortnite build + API digest version, recorded per project (§2). Verse has no language semver |
| Formatting baseline | Epic's Verse Code Style Guide, hardened — every choice Epic leaves open is pinned in §11 |
| Specifier order | Digest order, pinned (§11.2) |
| Function size | Review ordinary functions above ~70 physical lines |
| Tests | Half validation / half adversarial, in-island (§14) |
| Document reviewed | 2026-11-23 |

## Contents

- [1. Engineering contract](#1-engineering-contract)
- [2. Target and version discipline](#2-target-and-version-discipline)
- [3. Project and file layout](#3-project-and-file-layout)
- [4. Effects are the contract](#4-effects-are-the-contract)
- [5. Failure and transactions](#5-failure-and-transactions)
- [6. Choice and determinism](#6-choice-and-determinism)
- [7. Bound everything](#7-bound-everything)
- [8. State, mutation, and persistence](#8-state-mutation-and-persistence)
- [9. Structured concurrency](#9-structured-concurrency)
- [10. Types and data shapes](#10-types-and-data-shapes)
- [11. Naming and formatting](#11-naming-and-formatting)
- [12. Security and the multi-author boundary](#12-security-and-the-multi-author-boundary)
- [13. Performance](#13-performance)
- [14. Testing](#14-testing)
- [15. Toolchain pairing and Diver integration](#15-toolchain-pairing-and-diver-integration)
- [16. Reference device](#16-reference-device)
- [17. Review checklist and anti-patterns](#17-review-checklist-and-anti-patterns)

## 1. Engineering contract

Correctness comes before speed. Speed comes before convenience when the
tradeoff is real. Measure that tradeoff; do not use the priority order to
justify speculative complexity.

Every substantial operation — a `creative_device` lifecycle method, a
`<decides>` query, a `<suspends>` task — must identify:

1. Accepted inputs, rejected inputs, and the trust boundary (in Verse,
   `@editable` fields and other devices' state are outside it; §10).
2. Maximum work, memory, output, and elapsed time — in Verse the binding
   unit is the **tick budget** (§7, §13).
3. The owner of every piece of mutable state and every spawned task (§8,
   §9).
4. The point at which externally visible state changes — the **commit
   point** (§5). Inside a failure context, nothing is committed until
   the context succeeds.
5. Failure behavior, cancellation behavior, and cleanup obligations —
   including what rolls back, what is barred from speculative code, and
   what a cancelled `race` arm leaves behind (§5, §9).
6. The evidence supporting the behavior: the Fortnite build and API
   digest version the code was verified against (§2), and the in-island
   tests that ran (§14).

Verse is the one Tiger Style language where part of this contract is
compiler-checked: a function's effect set (§4) is part of its type, and
the compiler rejects callers that under-declare. That does not retire
the written contract — it makes lying in it a compile error, which is
the strongest reason to write it narrowly and honestly.

**Dual-target note (Q1 ruling).** This guide is normative for UEFN, the
shipped target, and for UE6, the announced target. UE6 material (Scene
Graph as the gameplay framework, Verse transactionalizing C++ at the
gameplay layer, automatic state synchronization) rests on Epic's State
of Unreal 2026 announcements; UE6 Early Access is targeted for end of
2027 and the timeline has already slipped once (an earlier expectation
of general availability by 2025 did not happen). Where a rule depends on
UE6-only behaviour, the section says so. Never let an announced UE6
feature justify a design the shipped UEFN compiler cannot check today.

## 2. Target and version discipline

Verse has **no independent version number**. The language ships inside
Fortnite/UEFN releases and evolves with them; creators target a Fortnite
version plus its API digest, not a language semver. Therefore:

- **Pin the target in the project header.** Every project records, in
  its root module or README: the Fortnite build, the digest version of
  each digest it compiles against (`Verse`, `UnrealEngine`, `Fortnite`),
  and the date last verified by a successful Build Verse Code.
- **A Fortnite update is a toolchain change.** Fortnite 31.00's release
  notes record the compiler starting to create scopes inside
  `race`/`sync`/`rush`/`spawn`, breaking previously-compiling code;
  runtime semantics of unstarted `race` arms have also changed across
  builds. After any Fortnite update: rebuild, re-run the in-island
  suite (§14), and update the pin. "It compiled last season" is not
  evidence.
- **Cite shipped behaviour from shipped sources.** The Book of Verse
  "pertains to the head of the main development branch" and discusses
  features before release (live variables; `task.Cancel()` is
  documented but flagged unreleased; persistable JSON serialisation is
  marked unreleased). Rules in this guide rest on the shipped language;
  head-only features are named as unavailable where they would otherwise
  tempt a design (§8).
- **Digests are the API contract of record.** The three digest files
  are more complete than the prose docs for some types and are what the
  compiler checks against. Treat a digest signature — including its
  effect specifiers — as the contract your code is written against.
  Digests are generated: never edit one, never commit one as source,
  never copy a declaration out of one into your own file (§3).

## 3. Project and file layout

- **`.uefnproject` is the project root.** It is JSON carrying
  `projectId`, `projectVersePath`, and a `modules` map of module names
  to GUIDs. The LSP spec and editor tooling key project roots on this
  file. Do not rename or move it casually; Verse path problems are
  diagnosed by editing exactly these fields.
- **Folders are modules.** Every on-disk directory is an implicit Verse
  module (Epic staff), and module paths carry **no version** — a project
  resolves exactly one version of anything. Consequences, all binding:
  directory placement is an access-control and API decision; renaming
  or moving a folder is an API break; never vendor two versions of a
  library side by side.
- **Verse path namespaces.** `/Verse.org/…` (the language's own
  library), `/Fortnite.com/…`, `/UnrealEngine.com/…`, and the project's
  own path. `using { … }` blocks are sorted alphabetically (Epic style
  guide §10; §11 of this guide).
- **One device class per file**, from the Verse Device template.
  File names are `snake_case`, matching the `lower_snake_case` class
  they hold (Epic's own template output: `hello_verse_device`,
  `my_tracker_device`). Epic's style guide has no file-naming rules —
  this is one of the gaps this guide supplies (Q4 ruling).
- **Device class layout, top to bottom:** header comment (purpose,
  target pin if project-level rules don't already carry it) → `using`
  block → `@editable` fields (each attribute on its own line, §11) →
  named constants (bounds, §7) → `var` state → lifecycle
  (`OnBegin<override>()<suspends>`) → event handlers (`OnX`) →
  public operations → private helpers. A reader must be able to find
  the commit points (§5) by scanning this order.
- **Digests are reference, never structure.** Epic staff: the digests
  "aren't meant to be an example of how you should structure your
  `.verse` files… think of them as similar to a combined set of C++
  header files." Their *declaration* layout is canonical evidence for
  formatting (§11.2); their one-giant-file organisation is explicitly
  not a model.

## 4. Effects are the contract

Effects are part of a Verse function's type and are compiler-checked —
documentation that cannot lie. They compose upward: a caller must
declare at least the effects of everything it calls, and effects cannot
be laundered through intermediate functions.

**The purity ladder** (exclusive specifiers — at most one per function):

```
<converges> ⊂ <computes> ⊂ <varies> ⊂ <transacts>     default: <no_rollback>
```

Additive specifiers combine freely on top: `<decides>`, `<suspends>`,
`<reads>`, `<writes>`, `<allocates>` — with two hard exceptions:
**`<suspends>` and `<decides>` can never combine on one function**, and
duplicate specifiers are errors.

Rules:

- **Declare the narrowest honest effect set.** Over-declaring destroys
  the information the system exists to carry: a spurious `<transacts>`
  on a pure function kills memoisation of `<computes>` code and the
  parallel-safety knowledge of non-`<writes>` code. Widening an effect
  set is an **API change** and is reviewed like one.
- **A missing specifier is a smell, not a neutral choice.** An
  unannotated function defaults to roughly `<transacts>`-class effects
  (dictates + reads + writes + allocates + succeeds). "No specifier" is
  a claim of full effect. Write the true set.
- **`<decides>` requires transactional cover.** User functions default
  to `no_rollback`, and every failure context must be rollback-able, so
  a user `<decides>` function also carries `<transacts>` (or is
  `<computes>`). Epic staff state this as their style guide §4.2 rule.
- **`<suspends>` is visible at every caller.** Suspension propagates up
  the call chain; a function that can wait across ticks says so in its
  type, and so does everything that calls it. There is no hiding an
  await.
- **Failure is resolved before any await.** A `<suspends>` function may
  call a `<decides>` function only inside a failure context (`[]`), so
  failure is handled locally; to carry a possibly-failed value across a
  suspension, convert it to `?type` first (§5, §10).
- **Specifier order is pinned** (§11.2): digest order, always.

## 5. Failure and transactions

Failure is Verse's control flow, not an exception channel. An expression
denotes zero or more values; **failure is the empty choice**. Failable
expressions — `<decides>` calls written with `[…]`, array/map indexing,
casts, option unwraps with `?` — may appear **only inside failure
contexts**: `if` conditions, `for` domain clauses, `<decides>` function
bodies, `set … []` operations.

**Transactions.** If anything inside a failure context fails, everything
that context did is rolled back — across method calls — as if it never
ran. This is software transactional memory as a language semantic.

Rules:

- **Mutate-then-validate.** Inside a failure context every `set` is
  provisional, so the idiomatic shape inverts defensive check-first
  style: perform the mutation, then put the *validating* failable
  expression **last**. The canonical purchase is
  `set PlayerGold = PlayerGold - Cost; PlayerGold >= 0`. Anything after
  the validator that can fail extends the rollback window — nothing
  goes after it.
- **One obvious commit point.** Non-transactional actions are
  effect-barred from failure contexts precisely because they cannot be
  rolled back: `Print`, `set` on a plain (non-transactional) `var`,
  `spawn`. Externally visible effects happen **after** the context has
  succeeded, at a single commit point a reviewer can point at. This is
  the Tiger Style validate → prepare → commit shape, with the compiler
  enforcing the middle step.
- **No silent failure.** A failed context that the design cares about
  leaves a deliberate trace — state, a counter, a log line *after* the
  commit point. The near-miss to fence is debugging-by-`Print` inside
  speculative code: the print is barred, and the instinct to add it is
  the signal the commit point is in the wrong place.
- **`defer` is not cleanup for failed work.** Deferred blocks scheduled
  inside a context that later fails **do not execute** — rollback undoes
  the scheduling too. Cleanup that must run belongs outside the failable
  region or in the success path.
- **Writes that must survive failure leave the context.** If an
  operation can fail *and* its writes must persist anyway, it returns
  `logic`/`?type` (Epic style guide §4.2 exception, §10) and performs
  the write unconditionally outside any failure context.

**Shape and budget of failure contexts** (Epic style guide §5, hardened
to rules):

- At most **three** failable expressions on one line (two if each is
  long); roughly a nine-word budget per single-line context.
- Over budget: use the spaced multiline `if:`/`for:` form, or extract
  the chain into a named `<decides>` function. Epic's own worked example
  turns a five-condition `if:` into a named getter plus a one-line call
  site — extraction is the preferred move when the chain has a name.
- **Group dependent failures in one context.** When a later condition
  depends on an earlier one succeeding, they live together; locality is
  what makes failure debuggable. Split only when each group is handled
  separately, with distinct `else` arms that name the failure
  differently ("player is invulnerable" vs "can't find player — this is
  a setup error").
- Use the parenthesised `if (…)` form below three conditions.
- **The `for` domain is a filter, not a loop with a guard.** Each
  iteration attempts the domain's failable expressions and silently
  skips failures; that *is* the idiom. An inner `if` re-checking the
  same conditions misreads the model.
- **`first` is `for`'s failable sibling** — it fails when no iteration
  succeeds, so it sits in a failure context or is converted with
  `option{…}`.
- **Convert before the `if`, not inside it.** Handling only the failure
  case via `logic{…}`: bind the conversion *before* the `if`. Inlining
  it into the condition puts it back inside the failing context, where
  its effects roll back after all. The two forms look equivalent and
  are not.

**`decides` vs `?type` — Epic has a ruling; this guide adopts it**
(style guide §4.2):

1. Getters and similar that may fail to produce a valid value:
   `<decides><transacts>` (written in this guide's pinned order:
   `<transacts><decides>`, §11.2), returning a **non-option** type. The
   caller handles failure. Failure *is* the signal.
2. Exception: a function that must unconditionally write to a `var`
   returns `logic`/`?type` — failure would roll the write back.
3. `?type` is for values that must be **stored or carried**: fields,
   persistable data, values crossing a `<suspends>` boundary. An option
   is how a failure is stored and carried around; `option{…}` reifies
   failure and `?` re-enters it, inside a failure context.

Supporting idioms: comparisons inside a decides context return their
left-hand side (`X > Threshold` yields `X`), which is what makes
one-line validators idiomatic; `not not Exp` succeeds iff `Exp` succeeds
while discarding its effects — the "would this succeed?" probe.

## 6. Choice and determinism

Choice-valued expressions are Verse's core: `e1 | e2` yields each
alternative, `fail` is the empty choice, and the calculus's rewrite
semantics is **confluent** — the formal basis for "same program, same
result" despite choice. In surface Verse, failure contexts play the
`one{…}` role (pick one value, fail if none) and `for` plays the
`all{…}` role (collect every value).

Rules:

- **Never depend on choice order the semantics does not guarantee.**
  Choice is a data-structure-like branching, not Prolog-style search
  with an observable backtracking order. If order matters, impose it
  explicitly (sort, index) after collecting.
- **Collect with `for` when all values are needed**; reach for a
  failure context when exactly one is. Mixing the two readings of the
  same expression in one function is a review finding.
- **Evaluation is lenient.** An expression is evaluated only as far as
  demanded — but arguments may be evaluated before a call completes.
  Say what forces evaluation in hot code (§13); never write code whose
  correctness depends on an unused binding *not* being evaluated, nor
  on bindings executing in written order: `:=` is not assignment,
  bindings are unordered and mutually recursive. One binding, one
  meaning; to update state, use `var`/`set` (§8).

## 7. Bound everything

Verse gives no stack/heap contract to lean on, so bounds are
design-level — and the binding resource is the **tick**: Verse
concurrency is cooperative over simulation ticks, and work that cannot
finish inside its tick budget stalls the simulation for every author in
the world, not just your device.

Named `*_MAX` constants (units in the name, §11) are required for:

- loop iterations and `for` comprehension sizes over player/world
  collections — a comprehension over `GetPlayers()` is bounded by the
  island's player cap, and the code says which constant that is;
- array/map growth, including caches and per-player tables;
- retry counts, and `Sleep`/timeout durations in `race` arms (§9);
- spawned task counts (§9) — spawned work is how unbounded growth hides;
- persistence payload sizes (§8) — everything persisted loads for every
  joining player.

A loop whose bound cannot be named does not ship; it is redesigned
(incremental per-tick processing with explicit progress state is the
standard redesign). Bounds are validated at the trust boundary (§10),
not discovered by overflow.

## 8. State, mutation, and persistence

- **One owner per piece of state.** A device's `var`s are mutated at few
  obvious points, named in the class layout (§3). State another device
  must read goes through a `<decides>`/query surface (§5), not a public
  `var`.
- **`var`/`set` discipline.** `set` inside a failure context is
  provisional (§5); `set` on a map is itself failable (absent-key
  semantics), so the standing map-write shape is
  `if (set Balance[Player] = 100) {}` — that is the idiom, not an
  oddity. (Community-documented, consistent with the Book's
  failure-context list.)
- **Persistence is the one irreversible mistake.** Persistable types —
  `<final><persistable>` classes and persistable structs stored through
  module-scoped `weak_map(player, t)` vars — are **append-only from
  first publication**: a persistable struct cannot be modified after
  island publication; a `<closed>` persistable enum's value set is
  frozen forever and can never become `<open>`; only `<open>` enums may
  gain values. Removing or renaming a persisted field strands existing
  player data, and no code release fixes that. Therefore:
  - design for schema stability; lead persistable types with an
    explicit `Version` field from day one (the Book of Verse's own
    example does);
  - prefer persistable **structs** over classes when inheritance and
    behaviour aren't needed;
  - restore a removed field, unused and commented, rather than deleting
    it (community rule reference, stating the same append-only rule);
  - updates are **whole-value replacement** — construct a new instance
    and `set` the map entry; every update is atomic by construction.
    Never design a persistable type expecting in-place field mutation;
  - always default on missing data
    (`if (Existing := Stats[Key]) then Existing else player_stats{}`);
  - **range-check before persisting**: persistence serialises `int` as
    64-bit, and an out-of-range value from arbitrary-precision
    arithmetic fails *at runtime on save*
    (`IntegerBoundsExceeded`);
  - persistable class fields carry initializers limited to
    literals/constants — no function calls the compiler cannot prove
    terminate; persistable classes have no superclass, no interfaces,
    no `var` fields, no parametric types.
- **Live variables are dev-head.** The Book documents reactive live
  variables, but they are ahead of the shipped UEFN language. Do not
  design shipped code on them; when UE6 ships them, this section is
  revised with evidence, not anticipation.

## 9. Structured concurrency

All of `sync`/`race`/`rush`/`branch` require `<suspends>` in the
enclosing function. Concurrency is cooperative over ticks: an async
expression suspends at tick boundaries and resumes in a later update.

| Construct | Use when | Lifetime / cancellation |
| --- | --- | --- |
| `sync:` | All results needed, in source order (parallel loads, subsystem init). The compiler requires ≥2 arms that can suspend — a one-async-arm `sync` is rejected; write it sequentially. | Waits for every arm; deterministic tuple in written order. |
| `race:` | First result wins — timeouts, fastest responder, fallback. Tag arms with marker values when the winner's identity matters. | Losers **cancelled** at their next suspension point; arms not yet started when it resolves **never run** — their side effects do not happen. |
| `rush:` | First result wins but losers' work is still wanted (preload the current level, keep caching others). | Losers **keep running** until they finish or the async context ends. **Barred directly inside `loop`/`for` bodies** (resource accumulation) — wrap in an async function. |
| `branch:` | Fire-and-forget side effects that are **acceptable to lose**: particles, music fade-in, speculative preload. | Cancelled when the enclosing scope exits, on *any* exit path (completion, failure, cancellation). Wrong for anything that must complete. Also barred directly in loop bodies. |
| `spawn{…}` | The work **must complete** regardless of its creator: session-long services, must-finish cleanup, triggering async work from immediate (non-`<suspends>`) code — the only construct usable anywhere. | Unstructured: outlives its scope; returns a `task(t)` handle. No automatic cleanup — you own the lifecycle. |

Rules:

- **Choose by lifetime, not convenience.** `spawn` is the last resort
  after `branch` (losable) and `sync`/`race` (joined) have been ruled
  out — treat it the way the Rust guide treats `unsafe`: every `spawn`
  site carries a written reason, a named owner, and a termination
  argument.
- **Every `race` names its timeout arm.** An unbounded wait against the
  world is a bound violation (§7) wearing a concurrency costume.
- **Results are consumed in the order the semantics guarantees** —
  `sync`'s source order — never in completion order.
- **Spawned work cannot be `<decides>`.** There is no parent to handle
  its failure. Wrap failable work in a `<suspends>` function that
  handles failure internally (`if (FailableWork[]): … else: …`) and
  spawn the wrapper.
- **Keep the `task(t)` handle** whenever the task might need cancelling
  or awaiting; discarding it is a deliberate, visible choice, commented
  as such. (`task.Cancel()` itself is documented in the Book but
  flagged unreleased — do not fence designs on it.)
- **Spawned loops over player-keyed state re-check the player each
  iteration** and `break` when they have left. The documented failure
  shape is a per-player autosave loop that keeps ticking against an
  invalid key after the player disconnects (community rule reference;
  the `IsConnected` guard is the standing pattern).
- **`return` discipline:** `return` inside a `sync`/`race`/`rush` arm
  returns from the *enclosing function*; inside `spawn`/`branch`/`defer`
  bodies it is a compile error — end detached bodies with loop `break`
  or restructure with a failable expression.
- **Never rely on unstarted-arm side effects, in either direction.**
  Earlier builds started later `race` arms to their first suspension
  point; current builds never start them (§2). Code that is correct
  only under one of those behaviours is a latent break.

## 10. Types and data shapes

- **Types are first-class values**; parametric types are named `t` or a
  meaningful word (`payload`), multiple parameters get real names, and
  a `_t` suffix is never used (Epic style guide §2).
- **`?type` instead of null or sentinels.** Absence is explicit in the
  type. Two fenced traps from the Book of Verse:
  - inside `option{…}`, a comma builds a *tuple* while a semicolon
    sequences and keeps only the last value — `option{1, 2}? = (1, 2)`
    but `option{1; 2}? = 2`;
  - comparing an optional directly to a non-optional value *compiles
    but never succeeds* — unwrap with `?` first (`FilledOption? = 1`,
    not `FilledOption = 1`).
- **A bare `logic` is not a condition.** An `if` condition must be able
  to *fail*: write the comparison (`if (Hidden = true):`) or a failable
  call. (Community-documented; restates the Book's failure rule.)
- **Narrow data shapes at device boundaries.** Devices exchange agents,
  events, and editable references; validate shape and range where data
  enters, not where it is used.
- **`@editable` fields are untrusted external input.** Level designers
  and players set them in the editor and in play. Validate them in
  `OnBegin` — ranges, counts, non-nil device references — the way other
  Tiger Style guides validate at any trust boundary, and give an
  out-of-range editable a defined behaviour (clamp + log, or refuse to
  arm the device), never silent trust.
- **Prefer interfaces to classes where reasonable** (Epic style guide
  §6). A class implements an interface by listing it as a superclass and
  marking each method `<override>` — there is no `implements` keyword.
  Members are **private by default**, scoped as restrictively as the
  design allows (`<internal>`/`<private>` before `<public>`); `<public>`
  is a decision, not a default. Remember folders are modules (§3):
  directory placement is part of the access decision.
- **`<native>` is Epic's, never yours.** Digest declarations carry
  `<native>` and `= external {}`; user code cannot define natives.
  `<native>` in user code is a review error.

## 11. Naming and formatting

**Authority (Q4 ruling).** Epic publishes a Verse Code Style Guide, but
it is advisory — "recommendations… ultimately the choice is up to your
team" — it offers mutually exclusive spacing dialects as equally valid
if consistent, and it has gaps (no file naming, no testing, no module
layout). This guide therefore **adopts Epic's guide as the baseline and
hardens it**: every open choice is pinned below, and the missing
chapters are supplied by §3, §7, and §14. Until Epic releases its
canonical printer, this section is the estate's single formatting
authority, enforced by review (§15 — no formatter exists to gate on).

### 11.1 Naming (Epic baseline)

- **Types are `lower_snake_case`** — all types: classes, structs,
  typedefs, interfaces, enums (`my_new_type := class`). This inverts
  C++/C# instinct; it is the single most-violated Epic rule in community
  code and the first thing review checks.
- **Interfaces are adjectives** (`printable`, `enumerable`); if no
  adjective fits, append `_interface`.
- **Everything else is PascalCase** — modules, member variables,
  parameters, methods.
- **Lifecycle vocabulary is exact:** `MakeC` makes an instance without
  overloading C's constructor; `CreateC` creates one, beginning its
  logical lifetime; `DestroyC` ends it. They are not synonyms.
- `IsX` for logic values that ask a question; `OnX` for framework-called
  overloadables and event handlers; `SubscribeX` for subscribing to
  event X; a lone instance of class `c` may be named `C`.
- **No decoration.** Don't decorate type names (`thing`, not
  `thing_type`/`thing_class`) or enum values (`enum{Red, Green}`, not
  `COLOR_Red`); never a `_t` suffix (§10); no `Async` decoration on
  `<suspends>` functions — an `Await` prefix is acceptable only for a
  function whose purpose is waiting (`AwaitGameEnd()`).
- Subscribable events are **postfixed `Event`**; handlers are prefixed
  `On` (`MyDevice.JumpEvent.Subscribe(OnJump)`).
- **Tiger layer on top:** names carry units and bounds —
  `TimeoutSeconds`, `RetryCountMax`, `PulsesUsed`. No `tmp2`, `stuff`,
  or unit-less durations. Constants are named for the bound they
  enforce (§7).

**Community conventions considered and rejected** (the community "UEFN
Verse Codex"): `Try`/`Is` prefixes on `<decides>` functions beyond
Epic's `IsX` logic rule, `Maybe`/`Opt` decoration for optionals, and
the `b` prefix for logic fields all conflict with Epic's no-decoration
rule and are not adopted. Its `using`-sorting and alphabetical-order
instincts agree with Epic and are adopted via §11.3.

### 11.2 The specifier-order pin

Specifier order is **not compiler-enforced, and Epic's own materials
disagree**: the style guide writes `<decides><transacts>`; the Book of
Verse and the generated digests write `<transacts><decides>`, with
access/native specifiers before the call parens
(`GetSimulationEntity<native><public>()<transacts><decides>`) and class
specifiers after the keyword (`class<concrete><final>`,
`class<final><persistable>`).

**Pin: digest order, everywhere.**

1. Pre-call specifiers: `<native>` (Epic's declarations only), then
   access (`<public>`/`<private>`/`<protected>`/`<internal>`), then
   structural (`<override>`).
2. Post-call effect specifiers: the exclusive ladder specifier first
   (`<converges>`/`<computes>`/`<varies>`/`<transacts>`), then additive
   specifiers in the order `<decides>`, `<suspends>`, `<reads>`,
   `<writes>`, `<allocates>`.
3. Class specifiers follow the keyword in digest order
   (`class<concrete><final>`, `class<final><persistable>`).

**Rationale, recorded per the Q4 ruling:** the digests are the only
machine-canonical Verse in existence — they are generated by Epic's
internal canonical printer, the unreleased formatter. Where a human
prose guide and the machine that will eventually format everyone's code
disagree, the machine's order is the one that survives contact with the
released printer. When Epic ships the formatter, this pin is revisited
against it.

### 11.3 Formatting (Epic baseline, pinned)

- **Four spaces, never tabs.** Blocks are indented ("spaced") rather
  than braced, except one-line forms like `option{a}`.
- **Colon spacing — pinned to the digest (loose) form:** a space after
  the colon in declarations and type annotations (`MyVariable: int = 5`,
  `(CreativeDevice: creative_device)`), spaces around `=` and `:=`, no
  spaces at the inside edges of brackets, multiple expressions inside
  brackets separated by comma + single space (`enum{Red, Blue, Green}`,
  `my_class{X := 1, Y := 2}`). The style guide's tight-colon examples
  (`MyVariable:int`) are the rejected dialect, for the same reason as
  §11.2: the printer's output is loose.
- Non-inheriting classes take **no** empty parentheses:
  `my_base_type := class:`, not `class():`.
- **No dot-space notation** (`spawn. F()`, `using. Foo`) — Epic calls it
  a confusion source; it is banned outright here.
- Long expressions use the spaced multiline form rather than one long
  line; enums go multiline when they need per-value comments.
- **Attributes on their own line** (`@editable` above the field, never
  on the field's line).
- **`using { … }` sorted alphabetically.**
- Implicit return by default (a function returns its last expression);
  if any return in a function is explicit, **all** returns in it are
  explicit.
- Prefer extension methods to single-parameter free functions
  (`(Vector:vector3).Normalize()` over `Normalize(Vector)`) — Epic's
  stated reason is discoverability, and it is adopted.

## 12. Security and the multi-author boundary

Verse's design premise is many mutually distrusting authors composing
code into one persistent shared world. Write every device as if a
stranger's device — and a hostile player — shares the island:

- **Other devices, player input, and `@editable` fields are untrusted**
  (§10). Validate at your boundary; never let another device's state
  talk you out of your own bounds (§7).
- **Never let a failure context silently swallow a security-relevant
  check.** A check that fails must fail the operation, visibly — the
  swallowed-failure anti-pattern (§17) is a correctness bug elsewhere
  and a security bug here.
- **Persisted data is player-controlled on load.** A save can be older,
  hand-edited in shape if not in fact, or simply from a version whose
  invariants you no longer hold. Default on missing data (§8), range-
  check on load, and never trust a persisted count to bound a loop
  without re-validating it against your own `*_MAX`.
- **Digest workarounds are contained.** Digest specifiers are
  load-bearing and occasionally wrong (a documented case:
  `GetTags()` shipped missing `<transacts>`, making tag queries
  unusable inside decides contexts). When a digest forbids a
  composition, the workaround goes in **one** wrapper function — not
  copied at every call site, where it becomes unreviewable surface.

## 13. Performance

- **Tick-first.** The performance unit is work per tick (§7). Batch
  world queries instead of per-actor calls inside loops; a hot loop
  that allocates per iteration is spending every player's frame budget,
  not just its own device's.
- **Lenient evaluation means cost is demand-driven.** An expression
  costs when something demands its value. In hot paths, name what
  forces evaluation — a comparison, a `for` collection, a `set` — and
  do not compute speculatively "because it's already written": in a
  failure context it may also roll back (§5).
- **Measure in ticks and per-tick work,** in a live island with a
  realistic device count. Microbenchmarks of isolated expressions
  measure the wrong machine; Verse runs cooperatively inside a shared
  simulation, and contention is the cost that matters.
- Determinism is a performance feature here: `sync` returning results
  in source order (§9) and confluent choice (§6) mean concurrent code
  needs no defensive re-checking passes. Don't pay for ordering the
  semantics already guarantees.

## 14. Testing

**What exists — stated plainly.** No test runner, assertion library,
mocking framework, or coverage tool ships for Verse. The only executable
test surface is **in-island**: the community `test_suite`/`test_case`
pattern (UEFN Central's canonical example) — a test is a function
returning `?failure` (`failure{Msg: string}`; empty = pass), suites are
`creative_device`s implementing a `test_suite` interface, tagged in the
world, and discovered by a runner device via
`GetCreativeObjectsWithTag(…)`. Execution happens inside a live UEFN
session. Epic's extension registers a `.versetest` file type, but no
execution path for it was found — **UNVERIFIED** that `.versetest` has
any runner today; Diver registers the filetype (§15) and this guide
assigns it no gate.

The split is specified anyway, so the manual gate has a shape:

- **Validation half** — contract cases per device: bounds at
  0 / 1 / MAX / MAX+1 (§7); effect-set honesty (a function claiming
  `<computes>` does not mutate); rollback leaves state unchanged after
  an injected failure; `@editable` validation accepts the documented
  range and rejects outside it (§10); persistence round-trips a current
  payload.
- **Adversarial half** — failure injected mid-transaction (the commit
  point must not fire, §5); `race` timeout arms actually cancel the
  loser; stale async results arriving after cancellation are dropped;
  oversized and hostile `@editable` input; persistence payloads from
  **older published versions** loading against current code (§8);
  spawned loops surviving their player's departure (§9).
- **Standardise on the `?failure` convention** — it is the de-facto
  assertion protocol; do not invent a second one. Fence test code to
  queries plus explicit setup devices, since tests run against live
  island state, and keep suites tag-gated so they are excludable from
  published builds (no tag, no run).
- **Every test record names its evidence:** the Fortnite build and
  digest version it ran against (§2), the date, and the result. A test
  that ran against last season's digest is a historical document, not a
  gate.

## 15. Toolchain pairing and Diver integration

### 15.1 The honest toolchain table

The standard Tiger Style toolchain table cannot be filled in for Verse
the way it is for Lua or Rust. It is printed as-is; claiming a cell is
wired when it is not would break the evidence rule.

| Slot | Verse today | Status |
| --- | --- | --- |
| Compiler | Only inside UEFN (Verse → Build Verse Code). The language server does no bytecode generation; Verse rides the Blueprints VM. No standalone compiler exists; Epic's 2022–23 promise of a permissively-licensed open-source compiler/verifier/runtime has not shipped. | **Blocked on Epic.** Build Verse Code in UEFN is the only compile gate, and it is a manual, in-editor act. |
| LSP | **Estate Rust server, in-build** (Q2 redirect ruling, 2026-11-23). Epic's own `verse-lsp`/uLangServer is closed-source, bundled as a VSIX inside the UEFN install, and officially VS Code-only (Epic staff) — it is the *reference behaviour*, never a dependency. The one independent community LSP (Rust, digest-based) is archived, diagnostics-free, single-file. | **In-build.** Diver's `verse_ls.lua` targets the estate server and is inert until its binary exists (§15.3). |
| Syntax / tree-sitter | `taku25/tree-sitter-verse`: real external scanner (INDENT/DEDENT, nested block comments), test corpus, highlights/locals/tags queries; not in upstream nvim-treesitter; young (created 2026-04, 0★ at research time) but actively developed and test-backed. | **Wired** — the one fully honest wiring available today (§15.3). |
| Formatter | Epic's canonical printer exists internally (it generates the digests) but is "not yet ready for general public release" (Epic staff). Community options are editor-bound; no CLI exists. | **No format gate can exist.** §11 is a written convention enforced by review. |
| Linter | None. Static checking is the compiler + language-server diagnostics; no configurable rule set exists. | **No.** The §17 checklist carries the weight a linter would. |
| DAP / debugger | Epic's Verse Debugger is a future-tense roadmap post. Current practice is `Print()` + UEFN logs. | **No.** Coverage records `dap = {}` honestly. |
| Test runner | None; in-island `creative_device` patterns only (§14). | **No.** Tests are specified (§14) and run manually in UEFN. |
| Package manager | None from Epic. Forest is a Luau-first beta; Verse module paths carry no versions (§3). | **No.** Vendor deliberately, record provenance, pin by digest/Fortnite version. |

### 15.2 The estate Rust LSP (Q2 redirect)

By Owner ruling (2026-11-23), the estate builds its own Verse language
server in Rust rather than wiring Epic's extracted proprietary binary.
No extracted Epic binary appears anywhere in Diver. The server is its
own programme (planning first, separate from this guide); this guide's
contract with it is:

- it consumes the same digest files as API truth (§2) — digests are the
  machine-readable reference every independent tool already builds on;
- its Diver spec (`lsp/verse_ls.lua`) follows the estate LSP shape:
  `filetypes = { 'verse' }`, `root_dir` keyed on `.uefnproject`,
  `workspace_required = true`;
- until the binary exists and is executable at the configured path, the
  spec is **inert by construction** (the cmd is guarded on
  executability) and the coverage manifest describes the slot as
  in-build, not wired;
- Epic's closed server remains the reference for behaviour questions
  (feature set, diagnostics style), cited from Epic-staff statements —
  never run, never extracted, never depended on.

### 15.3 Diver placement

Place this document at `lua/config/lang/TIGER_STYLE_VERSE.md` in Diver.
Markdown is reference material; do not `require()` it from `init.lua`.
The language's own pieces are separate modules, per the TyranoScript
precedent and the lang-module template:

- `lua/config/lang/verse.lua` — lazy-load lang module (registered in
  `lua/config/lang/init.lua`'s alphabetical `filetype_modules` map);
  carries the digest-path configuration and the estate-LSP settings.
- `lua/config/core/filetype.lua` — extension mapping for `.verse`,
  `.versetest`, `.vson` (Q3 ruling: all three registered now;
  `.versetest` has no execution path yet — filetype registered, gate
  honestly empty).
- `lua/config/core/tree.lua` — the taku25 grammar registered as a
  custom parser, pinned by revision, TyranoScript pattern;
  `queries/verse/{highlights,locals,tags}.scm` are the grammar's own
  queries, adopted with it.
- `lsp/verse_ls.lua` + enable lines in `lsp/init.lua` and
  `lua/config/lsp.lua` (§15.2).
- `after/ftplugin/verse.lua` — `commentstring` (`// %s`).
- `lua/config/lang/coverage.lua` — **generated, never hand-edited**;
  regenerate with `:LangCoverage` or
  `scripts/gen_lang_coverage.lua`. The honest Verse entry records the
  empty formatter/linter/DAP slots truthfully.

### 15.4 Sources

Epic Verse Code Style Guide (dev.epicgames.com, read via its
verseisland mirror); Book of Verse (verselang.github.io/book) —
Failure, Effects, Concurrency, Persistable Types, Control Flow
chapters; Epic-staff forum statements (style-guide §4.2 citation;
digests as header-like reference; folders as implicit modules; LSP
closed and VS Code-only; internal formatter unreleased); the
Fortnite 30.00 → 30.10 digest diff (community archive) for declaration
layout; Augustsson et al., "The Verse Calculus," ICFP 2023
(DOI 10.1145/3607845); Epic, State of Unreal 2026 / The Road to UE6.
Community sources (UEFN Verse Codex; indieisland rules reference;
UEFN Central testing example) are labelled community where used.
Full research record: `~/workspace/verse-research-20261123/`.

## 16. Reference device

One small `creative_device` demonstrating the standard: declared narrow
effects, validated `@editable` input, a bounded counter, a transactional
failure context with a single commit point, and a `race` with a named
timeout arm. Its in-island test cases follow §14's `?failure`
convention (sketched, not shipped as a framework).

> **Caveat — read before copying.** Unlike the Rust guide's reference
> module, this device **cannot be compiled by any gate available to
> this guide**: there is no headless Verse compiler (§15.1). It was
> written against the shipped-language documentation and digest
> conventions cited in §15.4 and reviewed by hand against §§1–14. The
> verification it still owes is a manual one: paste it into a UEFN
> project at the pinned digest (§2), run Build Verse Code, and run its
> suite in-island. Until that record exists, treat it as a reviewed
> draft of the standard, not as gate-verified code.

```verse
using { /Fortnite.com/Devices }
using { /Verse.org/Simulation }

# pulse_gate_device: while its button is pressed, opens a barrier for a
# bounded pulse, at most PULSES_MAX times. Demonstrates Tiger Style
# Verse: validated editables, narrow effects, one commit point.
pulse_gate_device := class(creative_device):

    # ── Editable fields: external input, validated in OnBegin (§10) ──
    @editable
    Button: button_device = button_device{}

    @editable
    Barrier: barrier_device = barrier_device{}

    @editable
    PulseSeconds: float = 2.0

    # ── Constants: every bound is named (§7) ──
    PULSE_SECONDS_MAX: float = 10.0
    PULSES_MAX: int = 64

    # ── State: one owner, this device (§8) ──
    var PulsesUsed: int = 0
    var PulseOpen: logic = false

    OnBegin<override>()<suspends>: void =
        # Trust boundary: an out-of-range editable gets a defined
        # behaviour — clamp and log — never silent trust (§10).
        if (PulseSeconds <= 0.0 or PulseSeconds > PULSE_SECONDS_MAX):
            Print("pulse_gate_device: PulseSeconds out of range, clamped")
            set PulseSeconds = 2.0
        Button.InteractedWithEvent.Subscribe(OnButtonPressed)

    OnButtonPressed(Agent: agent): void =
        # The failable work happens inside TryClaimPulse; the visible
        # effects happen here, after it succeeded — the commit point.
        if (TryClaimPulse[]):
            set PulseOpen = true
            Barrier.Enable()
            spawn { RunPulse() }

    # Mutate-then-validate (§5): the increment is provisional; the
    # bound check is the last failable expression. On failure the
    # increment rolls back and the caller sees only failure.
    TryClaimPulse()<transacts><decides>: void =
        set PulsesUsed = PulsesUsed + 1
        PulsesUsed <= PULSES_MAX

    # The pulse lifetime is a race with a named timeout arm (§9): the
    # barrier closes when the pulse elapses; the other arm exists so
    # a future early-close signal wins the same race by construction.
    RunPulse()<suspends>: void =
        race:
            Sleep(PulseSeconds)
            Sleep(PULSE_SECONDS_MAX)
        set PulseOpen = false
        Barrier.Disable()
```

In-island tests (§14 shape; `?failure` returns, tag-gated suite):

```verse
# Validation: a fresh device claims exactly PULSES_MAX pulses.
TestClaimBound(): ?failure =
    Device := pulse_gate_device{}
    for (N := 0..PULSES_MAX):
        if (not Device.TryClaimPulse[]):
            return failure{Msg := "claim failed inside the bound"}
    if (Device.TryClaimPulse[]):
        return failure{Msg := "claim succeeded past PULSES_MAX"}
    return false

# Adversarial: rollback — a failed claim leaves the counter unchanged.
TestClaimRollback(): ?failure =
    Device := pulse_gate_device{}
    for (N := 0..PULSES_MAX):
        Device.TryClaimPulse[]
    Before := Device.PulsesUsed
    if (Device.TryClaimPulse[]):
        return failure{Msg := "expected failure past the bound"}
    if (Device.PulsesUsed <> Before):
        return failure{Msg := "failed claim mutated the counter"}
    return false
```

## 17. Review checklist and anti-patterns

### Checklist

- [ ] Target pinned: Fortnite build + digest versions recorded (§2).
- [ ] Every substantial operation states inputs, effects, tick budget,
      state writes, failure behaviour (§1).
- [ ] Effect sets are the narrowest honest ones; no missing specifiers;
      no `<suspends>`+`<decides>` combination (§4).
- [ ] Specifier order is digest order (§11.2); formatting follows §11.3.
- [ ] Failure contexts are within budget, dependent failures grouped,
      validators last, one obvious commit point (§5).
- [ ] `decides` vs `?type` follows the §5 decision procedure.
- [ ] No `Print`, plain-`var` write, or `spawn` inside speculative code;
      no cleanup entrusted to `defer` in a failable region (§5).
- [ ] Every loop, comprehension, retry, task count, and payload is
      bounded by a named constant (§7).
- [ ] Persistable shapes are append-only-safe, `Version`-led,
      whole-value updated, range-checked (§8).
- [ ] Concurrency chosen by lifetime; every `race` has a timeout arm;
      every `spawn` has a reason, an owner, and a termination
      argument (§9).
- [ ] `@editable` input validated in `OnBegin`; types are
      `lower_snake_case`; no name decoration (§10, §11).
- [ ] Tests split half validation / half adversarial, with the
      build/digest evidence recorded (§14).

### Anti-patterns

- `spawn` as the default concurrency tool (§9).
- Failure contexts swallowing errors silently — no trace, no `else`
  arm naming the failure (§5, §12).
- Unbounded `for` over world collections; bounds "discovered" by
  overflow (§7).
- `<transacts>` widened "to make it compile" — the effect set is the
  contract, not an obstacle (§4).
- Designing shipped code on Book of Verse head-only features (live
  variables, `task.Cancel()`) (§2, §8).
- Editing, committing, or copying declarations out of digest files
  (§2, §3).
- Check-first mutation inside a failure context, leaving the real
  validator mid-sequence with failable work after it (§5).
- Comparing an optional to a bare value; comma/semicolon confusion in
  `option{…}` (§10).
- Persisted fields removed or renamed after publication (§8).
- Dot-space notation; tight-colon declarations; `<decides>` before
  `<transacts>` (§11).
