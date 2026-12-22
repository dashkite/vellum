# Vellum

*Web components for DashKite web applications*

[![Hippocratic License HL3-CORE](https://img.shields.io/static/v1?label=Hippocratic%20License&message=HL3-CORE&labelColor=5e2751&color=bc8c3d)](https://firstdonoharm.dev/version/3/0/core.html)

Vellum provides a focused collection of browser-native Web Components built on Wayland, Domo, FlashDOM, Zest, and Verve. Rather than bundling rigid markup and theme overrides inside closed shadow trees, Vellum adopts delegated design: standard HTML interfaces (`ElementInternals`, `<slot>`, and the Popover API) supply form participation and interaction semantics while `@dashkite/verve`, `widgetsSheet` (`@layer vellum-widgets`), and Light-DOM projection handle visual presentation.

## Features

- **Form-associated `<form-field>`**: Participates directly in native `<form>` submission (`FormData`) and constraint validation (`checkValidity`, `reportValidity`, `validity`, `setValidity`) via `ElementInternals`, supporting built-in `<input>` controls, slotted Light-DOM `<textarea>`, `<select>`, or `<input>` elements, and native disabled-state validity clearing across host `disabled`, `<fieldset disabled>`, and disabled controls.
- **Specialized form controls**: Includes `<checkbox-field>` (boolean `"true"` / `"false"` form submission and `<fieldset disabled>` sync), `<media-field>` (URL input with reactive `.figure-bleed img` media preview), and `<hidden-input>` (hidden `ElementInternals` value carrier).
- **Reactive display primitives**: Includes `<byline-field>`, `<figure-bleed>`, `<badge-pill>`, `<time-stamp>`, and `<readonly-text>` backed by `defineDisplayWidget` and shared `widgetsSheet` (`@layer vellum-widgets`) Shadow-DOM rules.
- **Upgrade-order independent slot projection**: Combines Shadow-DOM `slotchange` listeners with Light-DOM child and `slot`-attribute observation so slotted controls and hints project cleanly whether children exist before connection or arrive dynamically later.
- **Popover API field hints**: Renders `<div id="hint" popover="hint">` alongside `<button type="button" popovertarget="hint">` and `<named-icon name="information">`, automatically falling back to `popover="auto"` when `"hint"` is unsupported.
- **Autocomplete input (`<form-autocomplete>`)**: Provides keyboard navigation (`ArrowUp`, `ArrowDown`, `Enter`, `Escape`), search dispatch, and customizable `<slot name="option">` suggestion lists.
- **Status and icon primitives**: Includes `<named-icon>` (backed by `@dashkite/registry`), `<message-bar>`, `<status-indicator>`, and `<status-bar>` for application telemetry and HX feedback.
- **Delegated Verve stylesheets**: Adopts constructable stylesheets from `@dashkite/verve` (`component`, `forms`, `color`, `compact`, `icons`) and `@dashkite/vellum` (`widgetsSheet`) while preserving Light-DOM styling hooks and CSS Grid column spans.

## Installation

```sh
pnpm install @dashkite/vellum
```

## Usage

Import `@dashkite/vellum` in a browser module to idempotently register all fourteen custom element tags (`named-icon`, `form-field`, `form-autocomplete`, `message-bar`, `status-indicator`, `status-bar`, `checkbox-field`, `media-field`, `hidden-input`, `byline-field`, `figure-bleed`, `badge-pill`, `time-stamp`, and `readonly-text`), and register an icon lookup map under `"messages"` in `@dashkite/registry`.

```coffeescript
import Registry from "@dashkite/registry"
import "@dashkite/vellum"

icons =
  information: "information-line"
  error: "error-warning-line"

Registry.set "messages",
  has: ( path ) -> ( Array.isArray path ) && ( path[ 0 ] == "icons" ) && ( icons[ path[ 1 ] ]? )
  get: ( path ) -> icons[ path[ 1 ] ]
```

Mount `<form-field>`, `<checkbox-field>`, `<media-field>`, `<hidden-input>`, and display components inside forms and views:

```html
<form>
  <form-field
    name="email"
    type="email"
    label="Email"
    hint="Your primary email address"
    placeholder="you@example.com"
    required
  ></form-field>

  <form-field name="body" type="prose" label="Body" input required>
    <textarea slot="input" class="long"></textarea>
    <div slot="hint">Use <strong>Markdown</strong> formatting.</div>
  </form-field>

  <checkbox-field name="featured" label="Featured post" value="true"></checkbox-field>
  <media-field name="cover" label="Cover image" placeholder="https://example.org/cover.jpg"></media-field>
  <hidden-input name="authorId" value="author-1"></hidden-input>
</form>

<article>
  <badge-pill value="published" formatted="Published"></badge-pill>
  <byline-field label="By" value="Ada Lovelace"></byline-field>
  <time-stamp value="2026-12-22T00:00:00Z" formatted="Dec 22, 2026"></time-stamp>
</article>
```

## Other Resources

- [Interfaces](./docs/interfaces.md)
- [Recipes](./docs/recipes.md)
- [Reference](./docs/reference.md)
- [Technical Notes](./docs/technical-notes.md)
- [Testing](./docs/testing.md)
