# Vellum Recipes

This guide illustrates common integration patterns for `@dashkite/vellum` components in browser applications.

## Slotting Textareas and Selects Inside `<form-field>`

When a form needs a multi-line prose editor or a `<select>` dropdown instead of a single-line `<input>`, slot the Light-DOM control directly into `<form-field>`. Vellum routes `FormData` submission, `ElementInternals` constraint validation, and `change` events through the slotted control while keeping Verve's label, grid span, and error chrome intact.

```coffeescript
import HTML from "@dashkite/domo"
import "@dashkite/vellum"

renderPostForm = ( post ) ->
  # Form submission wiring goes here
  HTML.form [
    HTML.tag "form-field",
      name: "body"
      type: "prose"
      label: "Body"
      input: true
      required: true
      [
        HTML.textarea slot: "input", class: "long", [ post.body ? "" ]
      ]

    HTML.tag "form-field",
      name: "status"
      label: "Status"
      input: true
      required: true
      [
        HTML.select slot: "input", [
          HTML.option value: "", "Choose"
          HTML.option value: "draft", selected: post.status == "draft", "Draft"
          HTML.option value: "published", selected: post.status == "published", "Published"
        ]
      ]
  ]
```

1. Place `name`, `label`, `required`, and layout attributes such as `type="prose"` on `<form-field>` rather than duplicating `name` on the slotted child.
2. Add `input: true` (or omit it once the `[slot="input"]` child is present) and give the `<textarea>` or `<select>` child `slot="input"`.
3. Read `field.value`, `new FormData(form).get(name)`, and `field.checkValidity()` directly on `<form-field>` or its parent `<form>`.

## Attaching Rich Popover Hints to Form Fields

When field guidance requires inline links, emphasis, or multi-line formatting, pass a `<div slot="hint">` child instead of a plain `hint` string attribute. Vellum projects the Light-DOM hint inside `<div id="hint" popover="hint">` and wires `<button type="button" popovertarget="hint" aria-label="Hint">` automatically.

```html
<form-field name="slug" label="Slug" required>
  <div slot="hint">
    Use lowercase letters and hyphens, such as <code>hello-world</code>.
  </div>
</form-field>
```

1. Ensure `"messages"` is registered in `@dashkite/registry` with `icons.information` mapped to `"information-line"` so `<named-icon name="information">` renders its glyph.
2. Provide a `<div slot="hint">` child in Light DOM (either in initial markup or appended dynamically after connect).
3. Click the generated trigger button to toggle `#hint` between closed and `:popover-open`.

## Registering Icon Maps and Status Message Channels

Vellum components resolve icon names and status banners lazily through `@dashkite/registry` so applications control localization and icon mappings without hardcoding copy inside components.

```coffeescript
import Topic from "@dashkite/reactive/topic"
import Registry from "@dashkite/registry"
import "@dashkite/vellum"

icons =
  information: "information-line"
  error: "error-warning-line"

# Localized message lookup can wrap these icon keys
Registry.set "messages",
  has: ( path ) -> ( Array.isArray path ) && ( path[ 0 ] == "icons" ) && ( icons[ path[ 1 ] ]? )
  get: ( path ) -> icons[ path[ 1 ] ]

inbox = Topic.make()
Registry.set "message bar inbox", inbox
# Publish { name: "success", message: "Saved" } or { name: "network" } to inbox
```

1. Register `"messages"` before mounting `<form-field>` or `<named-icon>` elements so `icons.information` and `icons.error` resolve immediately on connect.
2. Register a `Topic` under `"message bar inbox"` before mounting `<message-bar>` or `<status-indicator>`.
3. Publish `{ name: "success" | "failure" | "warning" | "info", message }` events to drive `<message-bar>`, and `{ name: "network" | "local" }` events to update `<status-indicator>`.

## Wiring `<form-autocomplete>` Option Slots and Events

When an input needs asynchronous suggestions with custom DOM markup per option, use `<form-autocomplete>` and project option elements into `slot="option"`.

```coffeescript
import HTML from "@dashkite/domo"
import "@dashkite/vellum"

autocomplete = HTML.tag "form-autocomplete",
  name: "author"
  placeholder: "Search authors"

autocomplete.addEventListener "search", ( event ) ->
  # Fetch matching authors for event.detail and replace option children
  options = [ { id: "a1", name: "Ada Lovelace" } ]
  children =
    for author in options
      HTML.div slot: "option", "data-value": author.id, [
        HTML.span author.name
      ]
  autocomplete.replaceChildren children...
```

1. Listen for `"search"` events on `<form-autocomplete>`, reading the query string from `event.detail`.
2. Populate Light-DOM children with `slot="option"` and `data-value` attributes storing each option's submitted value.
3. Listen for `"change"` events when the actor selects an option with `Enter` or pointer click.
