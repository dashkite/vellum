# Vellum Reference

This document specifies the public custom element contracts, properties, methods, events, and internal module exports for `@dashkite/vellum`.

## Package Entrypoints

Importing `@dashkite/vellum` defines all six custom elements in `customElements` in a single browser ESM evaluation:

```coffeescript
import "@dashkite/vellum"

assert ( customElements.get "form-field" )?
assert ( customElements.get "named-icon" )?
```

Subpath imports such as `@dashkite/vellum/form-field/index` resolve to `./build/browser/src/form-field/index.js` under the `"browser"` export condition.

## form-field

Form-associated custom element (`@formAssociated = true`, `delegatesFocus: true`) that pairs a label, optional hint popover, native or slotted form control, and error admonition. Implements `formResetCallback` and `formDisabledCallback` so `form.reset()` restores internal `<input>` defaults and resynchronizes slotted controls, and `<fieldset disabled>` propagates disabled state to the active control without mutating the host `disabled` attribute.

### Observed Attributes

- `name`: Form field name submitted in `FormData`.
- `type`: Input type (`"text"`, `"email"`, `"url"`, `"range"`, `"prose"`, etc.). Host selectors `[type="text"]`, `[type="url"]`, `[type="email"]`, `[type="prose"]`, and `[type="range"]` span `grid-column: 1 / -1`.
- `value`: Initial or updated string value mirrored to the active control when the host attribute changes. Removing `value` on a slotted checkbox removes the child `value` attribute so native `"on"` submission is preserved.
- `input`: Boolean presence attribute switching the control area from internal `<input>` to `<slot name="input">`.
- `required`: Boolean presence attribute forwarded to the internal or slotted control.
- `disabled`: Boolean presence attribute forwarded to the internal or slotted control and dimming the field host (alongside ancestor `<fieldset disabled>` state).
- `label`: Inline text fallback when no `[slot="label"]` child is provided.
- `hint`: Non-empty inline text fallback when no `[slot="hint"]` child is provided. Empty `""` suppresses hint chrome.
- `error`: Non-empty inline text fallback when no `[slot="error"]` child is provided. Empty `""` suppresses error chrome.
- `pattern`: Validation regex forwarded to the internal `<input>`.
- `placeholder`: Placeholder string forwarded to the internal `<input>`.

### Slots

- `label`: Custom label markup projected inside `<label for="input">`.
- `input`: Slotted form control (`<textarea slot="input">`, `<select slot="input">`, `<input slot="input">`, wrapped multi-radio `<div slot="input">` groups, or custom form control). Overrides the internal `<input>` even if the host `input` attribute is omitted.
- `hint`: Rich Light-DOM markup projected inside `<div id="hint" popover="hint">` (or `popover="auto"` when `"hint"` is unsupported) toggled by `<button type="button" popovertarget="hint" aria-label="Hint">`.
- `error`: Rich Light-DOM error markup projected inside `<div id="error" class="error">`.

### value

$value \to string$

Gets or sets the `ElementInternals` form value submitted under `name`. Synchronized automatically on `connect`, `modify`, `slotchange`, `input`, and `change` for both internal `<input>` and slotted controls.

```coffeescript
assert.equal field.value, "Updated prose"
```

### form

$form \to element$

Returns the owning `<form>` element from `ElementInternals`, or `null` when detached.

### name

$name \to string$

Returns `getAttribute("name")`.

### type

$type \to string$

Returns `"form-field"`.

### validity

$validity \to state$

Returns the `ValidityState` managed by `ElementInternals`, mirrored from the active internal or slotted control.

```coffeescript
assert.equal field.validity.valueMissing, true
```

### validationMessage

$validationMessage \to string$

Returns the localized constraint validation message from `ElementInternals`.

### willValidate

$willValidate \to boolean$

Returns whether the field participates in constraint validation.

### checkValidity

$checkValidity: \to boolean$

Evaluates constraint validation via `ElementInternals` and returns `true` when valid.

```coffeescript
assert.equal field.checkValidity(), false
```

### reportValidity

$reportValidity: \to boolean$

Evaluates constraint validation and displays browser validation feedback anchored to the active control when invalid.

### setValidity

$setValidity: flags, message, anchor \to \emptyset$

Forwards custom validity flags, message, and anchor element to `ElementInternals.setValidity`.

### Events

- `input`: Bubbles across the shadow boundary from native `<input>` or Light-DOM slotted controls; updates `field.value` and `field.validity`.
- `change`: Intercepted at the active control (`stopPropagation`) and re-dispatched as a composed, bubbling `CustomEvent("change", { detail: { detail: field } })` after syncing `field.value` and `field.validity`.

## form-autocomplete

Form-associated autocomplete text input (`@formAssociated = true`) pairing a shadow `<input type="text" autocomplete="off">` with `<slot name="option">` and `<slot name="status">`.

### Observed Attributes

- `name`, `value`, `required`, `disabled`, `placeholder`

### Slots

- `option`: Slotted option elements displayed when `data-state="open"`. Options use `data-value` to supply the selected value.
- `status`: Optional status indicator slot below the options list.

### Events

- `search`: Dispatched on keyup with `detail: input.value` for query keys other than navigation keys.
- `input`: Dispatched when `Options.set` applies an option or when typing updates `field.value`.
- `change`: Dispatched when `Enter` or pointer click selects an option.

## named-icon

Custom element rendering `<i class="ri-${icon}">` inside its shadow root by looking up `[ "icons", name ]` in `@dashkite/registry` under `"messages"`, falling back to the raw `name` attribute when unmapped.

## message-bar

Custom element subscribing to `@dashkite/registry` `"message bar inbox"` and rendering animated `.container.fade` banners for `"success"`, `"failure"`, `"warning"`, and `"info"` events.

## status-indicator

Custom element subscribing to `@dashkite/registry` `"message bar inbox"` and rendering `<i class="ri-database-2-line">` for `"local"` or `<i class="ri-cloud-line">` for `"network"`.

## status-bar

Layout container component projecting `<message-bar>` and `<status-indicator>` children through a default `<slot>`.

## Registry Messages

`"messages"` contract expected in `@dashkite/registry`:

- $has: path \to boolean$
- $get: path \to string$

## Registry Message Bar Inbox

`"message bar inbox"` contract expected in `@dashkite/registry`:

- $subscribe: \to channel$ where $receive: \dashrightarrow message$

## events

$events: base \to class$

Internal Wayland mixin factory in `src/form-autocomplete/events/index.coffee` wrapping `eventful base` with keyboard (`ArrowDown`, `ArrowUp`, `Escape`, `Enter`), click, input, `focusin`, and `focusout` handlers.

## Options

Internal helper namespace in `src/form-autocomplete/events/options.coffee`:

- $list: handle \to collection$
- $selected: handle \to element$
- $first: handle \to element$
- $target: handle, event \to element$
- $scroll: handle \to \emptyset$
- $set: selected, handle \to \emptyset$
- $change: selected, handle \to \emptyset$
- $clear: selected, handle \to \emptyset$
