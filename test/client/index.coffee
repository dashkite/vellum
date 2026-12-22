import assert from "@dashkite/assert"
import { test } from "@dashkite/amen"
import { sleep } from "@dashkite/joy/time"
import Topic from "@dashkite/reactive/topic"
import Registry from "@dashkite/registry"

import "../../src/index"
import formFieldSuite from "./form-field"
import formControlsSuite from "./form-controls"
import displayFieldsSuite from "./display-fields"

icons =
  information: "information-line"
  error: "error-warning-line"

Registry.set "messages",
  has: ( path ) ->
    ( Array.isArray path ) &&
      ( path[ 0 ] == "icons" ) &&
      ( icons[ path[ 1 ]]? )
  get: ( path ) -> icons[ path[ 1 ]]

inbox = Topic.make()
Registry.set "message bar inbox", inbox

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

mountMimicFixture = ->
  field = document.createElement "form-field"
  field.id = "mimic-popover-field"
  field.setAttribute "name", "bio"
  field.setAttribute "label", "Bio"
  field.setAttribute "input", ""
  textarea = document.createElement "textarea"
  textarea.slot = "input"
  hint = document.createElement "div"
  hint.slot = "hint"
  hint.textContent = "Real pointer click hint"
  field.appendChild textarea
  field.appendChild hint
  document.body.appendChild field
  await sleep 40
  return

do ->
  try
    results = await test "Vellum", [
      formFieldSuite()
      formControlsSuite()
      displayFieldsSuite()
      statusBarSuite
    ]
    await mountMimicFixture()
    window.__test = results
  catch error
    window.__testError =
      message: error?.message ? String error
      stack: error?.stack
