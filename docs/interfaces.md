# Vellum Interfaces

This document defines the architectural boundaries for `@dashkite/vellum`. For exact attribute tables, slot contracts, and MathJax signatures, read [Reference](reference.md).

## Public Interface

The public interface comprises the browser ESM exports declared in `package.json`, the registered custom element tags, their DOM attribute/slot/event contracts, and the `@dashkite/registry` keys consumed at runtime. Callers at this boundary are untrusted. Public entry points and element boundaries enforce strict preconditions (such as valid `ElementInternals` validity flags, non-empty hint/error option strings or DOM `Node` values, and matching `Registry` resources) and fail fast on contract violations.

- **Package Entrypoints**:
  - [`@dashkite/vellum`](reference.md#package-entrypoints): Side-effect import registering all six custom elements (`named-icon`, `form-field`, `form-autocomplete`, `message-bar`, `status-indicator`, `status-bar`).
  - [`@dashkite/vellum/*`](reference.md#package-entrypoints): Browser-only subpath exports (`./build/browser/src/*.js`) exposing individual component modules.
- **Custom Elements**:
  - [`<form-field>`](reference.md#form-field): Form-associated custom element (`ElementInternals`) supporting built-in `<input>` controls, slotted Light-DOM controls (`slot="input"`), label/hint/error dual attribute-or-slot facets, and Popover API hints.
  - [`<form-autocomplete>`](reference.md#form-autocomplete): Form-associated search input dispatching `search`, `input`, and `change` events over slotted `[slot="option"]` choices.
  - [`<named-icon>`](reference.md#named-icon): Shadow-DOM RemixIcon renderer resolving icon names from `@dashkite/registry`.
  - [`<message-bar>`](reference.md#message-bar): Animated status banner subscribing to `"message bar inbox"` for `"success"`, `"failure"`, `"warning"`, and `"info"` messages.
  - [`<status-indicator>`](reference.md#status-indicator): Connectivity indicator subscribing to `"message bar inbox"` for `"network"` and `"local"` messages.
  - [`<status-bar>`](reference.md#status-bar): Container element providing a default `<slot>` for `<message-bar>` and `<status-indicator>`.
- **Registry Dependencies**:
  - [`"messages"`](reference.md#registry-messages): Lookup object implementing `has(path)` and `get(path)` for `icons.information` and `icons.error`.
  - [`"message bar inbox"`](reference.md#registry-message-bar-inbox): `@dashkite/reactive` `Topic` delivering message and connectivity events.

## Internal Interfaces

Internal interfaces represent boundaries between internal subsystems within `@dashkite/vellum`. Callers across these boundaries are trusted internal modules or direct test suites. These modules assume contracts are satisfied and avoid duplicate defensive checks.

- **Form Autocomplete Events Subsystem** (`src/form-autocomplete/events/`):
  - [`events`](reference.md#events): Wayland mixin wrapper attaching keyboard, click, input, and focus handlers for `<form-autocomplete>`.
  - [`Options`](reference.md#options): Exported helper namespace managing slotted `[slot="option"]` selection state, scrolling, and value propagation.
- **Component Templates and Stylesheets** (`src/*/html`, `src/*/css`):
  - Pure template functions (`template`) and compiled Stylus `CSSStyleSheet` exports (`css`) consumed by each component's `index.coffee` definition.

## Boundary Evolution

Boundaries remain adaptable during active development. Developers and agents MAY shift interfaces between internal and public categories provided they update the Contract Triad in lockstep:

1. **Code**: Add precondition checks when promoting an internal symbol to public, or remove redundant guards when demoting to internal.
2. **Tests**: Update boundary precondition and behavior assertions in `test/`.
3. **Documentation**: Update both `docs/interfaces.md` and `docs/reference.md`.
