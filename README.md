# Vellum

*Web components for DashKite web applications*

[![Hippocratic License HL3-CORE](https://img.shields.io/static/v1?label=Hippocratic%20License&message=HL3-CORE&labelColor=5e2751&color=bc8c3d)](https://firstdonoharm.dev/version/3/0/core.html)

Vellum provides a focused collection of browser-native Web Components built on Wayland, Zest, and Verve. Rather than bundling rigid markup and theme overrides inside closed shadow trees, Vellum adopts delegated design: standard HTML interfaces (`ElementInternals`, `<slot>`, and the Popover API) supply form participation and interaction semantics while `@dashkite/verve` and Light-DOM projection handle visual presentation.

## Features

- **Form-associated `<form-field>`**: Participates directly in native `<form>` submission (`FormData`) and constraint validation (`checkValidity`, `reportValidity`, `validity`) via `ElementInternals`, supporting both built-in `<input>` controls and slotted Light-DOM `<textarea>`, `<select>`, or `<input>` elements.
- **Upgrade-order independent slot projection**: Combines Shadow-DOM `slotchange` listeners with Light-DOM child and `slot`-attribute observation so slotted controls and hints project cleanly whether children exist before connection or arrive dynamically later.
- **Popover API field hints**: Renders `<div id="hint" popover="hint">` alongside `<button type="button" popovertarget="hint">` and `<named-icon name="information">`, automatically falling back to `popover="auto"` when `"hint"` is unsupported.
- **Autocomplete input (`<form-autocomplete>`)**: Provides keyboard navigation (`ArrowUp`, `ArrowDown`, `Enter`, `Escape`), search dispatch, and customizable `<slot name="option">` suggestion lists.
- **Status and icon primitives**: Includes `<named-icon>` (backed by `@dashkite/registry`), `<message-bar>`, `<status-indicator>`, and `<status-bar>` for application telemetry and HX feedback.
- **Delegated Verve stylesheets**: Adopts constructable stylesheets from `@dashkite/verve` (`component`, `forms`, `compact`, `icons`) while preserving Light-DOM styling hooks and CSS Grid column spans.

## Installation

```sh
pnpm install @dashkite/vellum
```

## Usage

Import `@dashkite/vellum` in a browser module to register all custom element tags (`named-icon`, `form-field`, `form-autocomplete`, `message-bar`, `status-indicator`, and `status-bar`), and register an icon lookup map under `"messages"` in `@dashkite/registry`.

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

Mount `<form-field>` with built-in `<input>` attributes, or slot Light-DOM `<textarea>`, `<select>`, and rich `<div slot="hint">` elements inside a `<form>`:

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

  <form-field name="status" label="Status" input required>
    <select slot="input">
      <option value="">Choose</option>
      <option value="draft" selected>Draft</option>
      <option value="published">Published</option>
    </select>
  </form-field>
</form>
```

## Other Resources

- [Interfaces](./docs/interfaces.md)
- [Recipes](./docs/recipes.md)
- [Reference](./docs/reference.md)
- [Technical Notes](./docs/technical-notes.md)
- [Testing](./docs/testing.md)
