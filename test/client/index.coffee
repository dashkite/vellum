import assert from "@dashkite/assert"
import { test } from "@dashkite/amen"
import { sleep } from "@dashkite/joy/time"
import Topic from "@dashkite/reactive/topic"
import Registry from "@dashkite/registry"

import "../../src/index"

icons =
  information: "information-line"
  error: "error-warning-line"

Registry.set "messages",
  has: ( path ) -> ( Array.isArray path ) && ( path[ 0 ] == "icons" ) && ( icons[ path[ 1 ] ]? )
  get: ( path ) -> icons[ path[ 1 ] ]

inbox = Topic.make()
Registry.set "message bar inbox", inbox

formFieldSuite = test "form-field", ->

  form = document.createElement "form"
  field = document.createElement "form-field"
  field.setAttribute "name", "email"
  field.setAttribute "type", "email"
  field.setAttribute "label", "Email"
  field.setAttribute "hint", "Your primary email"
  field.setAttribute "placeholder", "you@example.com"
  field.setAttribute "required", ""
  field.setAttribute "value", ""
  form.appendChild field
  document.body.appendChild form
  await sleep 40

  assert ( field.shadowRoot? ), "form-field has shadowRoot"
  assert ( field.shadowRoot.adoptedStyleSheets.length > 0 ),
    "form-field adopts Posh/component stylesheets"

  label = field.shadowRoot.querySelector "label"
  input = field.shadowRoot.querySelector "input"
  hint = field.shadowRoot.querySelector "#hint"
  assert ( label? ), "form-field renders label"
  assert.equal label.textContent, "Email"
  assert ( hint? ), "form-field renders hint popover"
  assert.equal hint.textContent, "Your primary email"
  assert ( input? ), "form-field renders input"
  assert.equal input.type, "email"
  assert.equal input.placeholder, "you@example.com"

  assert.equal field.checkValidity(), false
  assert.equal field.validity.valueMissing, true

  input.value = "ada@example.org"
  input.dispatchEvent new Event "input", bubbles: true
  await sleep 20

  assert.equal field.value, "ada@example.org"
  assert.equal field.checkValidity(), true
  data = new FormData form
  assert.equal ( data.get "email" ), "ada@example.org"

  changed = null
  field.addEventListener "change", ( event ) ->
    changed = event.detail
  input.dispatchEvent new Event "change", bubbles: true
  await sleep 20
  assert.equal changed?.detail, field

  field.setAttribute "error", "Invalid email"
  await sleep 30
  errorBox = field.shadowRoot.querySelector ".error"
  assert ( errorBox? ), "form-field renders error admonition"
  assert.equal errorBox.textContent, "Invalid email"

  form.remove()

statusBarSuite = test "status-bar", ->

  bar = document.createElement "status-bar"
  msg = document.createElement "message-bar"
  ind = document.createElement "status-indicator"
  bar.appendChild msg
  bar.appendChild ind
  document.body.appendChild bar
  await sleep 40

  assert ( bar.shadowRoot? ), "status-bar has shadowRoot"
  assert ( bar.shadowRoot.querySelector "slot" )?
  assert ( msg.shadowRoot? ), "message-bar has shadowRoot"
  assert ( ind.shadowRoot? ), "status-indicator has shadowRoot"

  bar.remove()

do ->
  try
    window.__test = await test "Vellum", [
      formFieldSuite
      statusBarSuite
    ]
  catch error
    window.__testError =
      message: error?.message ? String error
      stack: error?.stack
