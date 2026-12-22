# Vellum Interfaces

This document defines the architectural boundaries for `@dashkite/vellum`. For exact attribute tables, slot contracts, and formal signatures, read [Reference](reference.md).

## Public Interface

The public interface comprises the browser ESM exports declared in `package.json`, the registered custom element tags, their DOM attribute, slot, and event contracts, and the `@dashkite/registry` keys consumed at runtime. Callers at this boundary are untrusted. Public entry points and element boundaries enforce strict preconditions (such as valid custom element tag names, observed attribute lists, renderer functions, `ElementInternals` validity flags, non-empty hint or error option strings or DOM `Node` values, and matching `Registry` resources) and fail fast on contract violations.

- **Package Entrypoints**:
  - [`@dashkite/vellum`](reference.md#package-entrypoints): Root browser module registering all fourteen custom elements (`named-icon`, `form-field`, `form-autocomplete`, `message-bar`, `status-indicator`, `status-bar`, `checkbox-field`, `media-field`, `hidden-input`, `byline-field`, `figure-bleed`, `badge-pill`, `time-stamp`, and `readonly-text`) and exporting [`widgetsSheet`](reference.md#widgetssheet), [`registerFormControls`](reference.md#registerformcontrols), and [`registerDisplayFields`](reference.md#registerdisplayfields).
  - [`@dashkite/vellum/*`](reference.md#package-entrypoints): Browser-only subpath exports (`./build/browser/src/*.js`) exposing individual component modules, [`@dashkite/vellum/widgets-css`](reference.md#widgetssheet), [`@dashkite/vellum/form-controls/index`](reference.md#registerformcontrols), and [`@dashkite/vellum/display-fields/index`](reference.md#registerdisplayfields).
- **Stylesheet and Registration Exports**:
  - [`widgetsSheet`](reference.md#widgetssheet): Shared Shadow-DOM CSS string (`@layer vellum-widgets`) adopted via `@sheets` across Vellum and consumer Wayland components (also exported as the default export of `@dashkite/vellum/widgets-css`).
  - [`registerFormControls`](reference.md#registerformcontrols): Idempotently registers `<checkbox-field>`, `<media-field>`, and `<hidden-input>`.
  - [`defineCheckboxField`](reference.md#definecheckboxfield): Idempotently registers and returns the `<checkbox-field>` Wayland `Handle` class.
  - [`defineMediaField`](reference.md#definemediafield): Idempotently registers and returns the `<media-field>` Wayland `Handle` class.
  - [`defineHiddenInput`](reference.md#definehiddeninput): Idempotently registers and returns the `<hidden-input>` Wayland `Handle` class.
  - [`registerDisplayFields`](reference.md#registerdisplayfields): Idempotently registers `<byline-field>`, `<figure-bleed>`, `<badge-pill>`, `<time-stamp>`, and `<readonly-text>`.
  - [`defineDisplayWidget`](reference.md#definedisplaywidget): Validates tag, attribute list, and renderer preconditions and idempotently registers a reactive Shadow-DOM display custom element.
- **Custom Elements**:
  - [`<form-field>`](reference.md#form-field): Form-associated custom element (`ElementInternals`) supporting built-in `<input>` controls, slotted Light-DOM controls (`slot="input"`), native disabled-state validity clearing, label, hint, and error dual attribute-or-slot facets, and Popover API hints.
  - [`<form-autocomplete>`](reference.md#form-autocomplete): Form-associated search input dispatching `search`, `input`, and `change` events over slotted `[slot="option"]` choices.
  - [`<checkbox-field>`](reference.md#checkbox-field): Form-associated boolean checkbox control synchronizing `"true"` and `"false"` string values, `change` events, and `<fieldset disabled>` state.
  - [`<media-field>`](reference.md#media-field): Form-associated URL input pairing field chrome with a reactive `.figure-bleed img` media preview.
  - [`<hidden-input>`](reference.md#hidden-input): Form-associated hidden value carrier synchronizing `name` and `value` with `ElementInternals`.
  - [`<byline-field>`](reference.md#byline-field): Reactive Shadow-DOM attribution element pairing an optional label prefix with strong author or actor text.
  - [`<figure-bleed>`](reference.md#figure-bleed): Reactive Shadow-DOM media figure rendering `.figure-bleed img` when `value` is non-empty and `.figure-empty` otherwise.
  - [`<badge-pill>`](reference.md#badge-pill): Reactive Shadow-DOM status badge rendering `formatted` or `value` inside `.badge`.
  - [`<time-stamp>`](reference.md#time-stamp): Reactive Shadow-DOM `<time>` element binding `datetime` to raw `value` and text content to `formatted` or `value`.
  - [`<readonly-text>`](reference.md#readonly-text): Reactive Shadow-DOM read-only key-value display field.
  - [`<named-icon>`](reference.md#named-icon): Shadow-DOM RemixIcon renderer resolving icon names from `@dashkite/registry`.
  - [`<message-bar>`](reference.md#message-bar): Animated status banner subscribing to `"message bar inbox"` for `"success"`, `"failure"`, `"warning"`, and `"info"` messages.
  - [`<status-indicator>`](reference.md#status-indicator): Connectivity indicator subscribing to `"message bar inbox"` for `"network"` and `"local"` messages.
  - [`<status-bar>`](reference.md#status-bar): Container element providing a default `<slot>` for `<message-bar>` and `<status-indicator>`.
- **Registry Dependencies**:
  - [`"messages"`](reference.md#registry-messages): Lookup object implementing `has(path)` and `get(path)` for `icons.information` and `icons.error`.
  - [`"message bar inbox"`](reference.md#registry-message-bar-inbox): `@dashkite/reactive` `Topic` delivering message and connectivity events.

## Internal Interfaces

Internal interfaces represent boundaries between internal subsystems within `@dashkite/vellum`. Callers across these boundaries are trusted internal modules or direct test suites. These modules assume contracts are satisfied and avoid duplicate defensive checks.

- **Text Node Helper** (`src/text.coffee`):
  - [`createTextNode`](reference.md#createtextnode): Coerces a nullable value to a string and creates a DOM `Text` node (falling back to the string when `document.createTextNode` is unavailable).
- **Form Autocomplete Events Subsystem** (`src/form-autocomplete/events/`):
  - [`events`](reference.md#events): Wayland mixin wrapper attaching keyboard, click, input, and focus handlers for `<form-autocomplete>`.
  - [`Options`](reference.md#options): Exported helper namespace managing slotted `[slot="option"]` selection state, scrolling, and value propagation.
- **Component Templates and Stylesheets** (`src/*/html`, `src/*/css`):
  - Pure template functions (`template`) and compiled Stylus stylesheet strings (`css`) consumed by each component's `index.coffee` definition.

## Boundary Evolution

Boundaries remain adaptable during active development. Developers and agents MAY shift interfaces between internal and public categories provided they update the Contract Triad in lockstep:

1. **Code**: Add precondition checks when promoting an internal symbol to public, or remove redundant guards when demoting to internal.
2. **Tests**: Update boundary precondition and behavior assertions in `test/`.
3. **Documentation**: Update both `docs/interfaces.md` and `docs/reference.md`.
