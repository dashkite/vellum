import assert from "@dashkite/assert"
import { test } from "@dashkite/amen"
import { sleep } from "@dashkite/joy/time"

import { widgetsSheet, registerFormControls } from "../../src/index"
import {
  defineCheckboxField,
  defineMediaField,
  defineHiddenInput
} from "../../src/form-controls"

SampleImage = "data:image/gif;base64," +
  "R0lGODlhAQABAIAAAAAAAP///yH5BAEAAAAALAAAAAABAAEAAAIBRAA7"

emit = ( target, type ) ->
  target.dispatchEvent new Event type, bubbles: true, composed: true

registrationAndStylesheetTests = ->
  test "idempotent registration and widgetsSheet export", ->
    assert.equal ( typeof widgetsSheet ), "string"
    assert ( widgetsSheet.includes "@layer vellum-widgets" ),
      "widgetsSheet declares @layer vellum-widgets"

    registerFormControls()
    assert ( defineCheckboxField()? ), "defineCheckboxField returns Handle"
    assert ( defineMediaField()? ), "defineMediaField returns Handle"
    assert ( defineHiddenInput()? ), "defineHiddenInput returns Handle"
    assert ( customElements.get "checkbox-field" )?
    assert ( customElements.get "media-field" )?
    assert ( customElements.get "hidden-input" )?

checkboxFieldTests = ->
  test "checkbox-field syncs checked, value, change event, and disabled", ->
    form = document.createElement "form"
    form.innerHTML = """
      <fieldset id="cb-fs">
        <checkbox-field
          name="featured"
          label="Featured"
          hint="Pin to top"
        ></checkbox-field>
      </fieldset>
    """
    document.body.appendChild form
    await sleep 40

    fieldset = form.querySelector "#cb-fs"
    field = form.querySelector "checkbox-field"
    input = field.shadowRoot?.querySelector "input[type='checkbox']"
    label = field.shadowRoot?.querySelector "label"
    hint = field.shadowRoot?.querySelector ".field-hint"

    assert ( field.shadowRoot? ), "checkbox-field has shadowRoot"
    assert ( field.shadowRoot.adoptedStyleSheets.length > 0 ),
      "checkbox-field adopts stylesheets"
    assert.equal label?.textContent, "Featured"
    assert.equal hint?.textContent, "Pin to top"
    assert.deepEqual [ input.checked, field.value ], [ false, "false" ]
    assert.equal (( new FormData form ).get "featured" ), "false"

    field.setAttribute "checked", ""
    await sleep 30
    input = field.shadowRoot.querySelector "input[type='checkbox']"
    assert.deepEqual [ input.checked, field.value ], [ true, "true" ]
    assert.equal (( new FormData form ).get "featured" ), "true"

    field.removeAttribute "checked"
    field.setAttribute "value", "true"
    await sleep 30
    input = field.shadowRoot.querySelector "input[type='checkbox']"
    assert.deepEqual [ input.checked, field.value ], [ true, "true" ]

    field.setAttribute "value", "false"
    await sleep 30
    input = field.shadowRoot.querySelector "input[type='checkbox']"
    assert.deepEqual [ input.checked, field.value ], [ false, "false" ]

    changes = []
    field.addEventListener "change", ( event ) ->
      if event.detail?.detail == field
        changes.push field.value
    input.checked = true
    emit input, "change"
    await sleep 20
    assert.deepEqual [ field.value, (( new FormData form ).get "featured" )],
      [ "true", "true" ]
    assert.deepEqual changes, [ "true" ]

    fieldset.disabled = true
    await sleep 40
    assert.equal ( field.shadowRoot.querySelector "input" ).disabled, true

    fieldset.disabled = false
    await sleep 40
    live = field.shadowRoot.querySelector "input"
    assert.deepEqual [ live.disabled, ( live.hasAttribute "disabled" )],
      [ false, false ]

    field.setAttribute "disabled", ""
    field.setAttribute "error", "Selection required"
    await sleep 30
    assert.equal ( field.shadowRoot.querySelector "input" ).disabled, true
    errNode = field.shadowRoot.querySelector ".field-error"
    assert.equal errNode?.textContent, "Selection required"

    form.remove()

mediaFieldTests = ->
  test "media-field syncs URL preview, empty state, input event, & disabled", ->
    form = document.createElement "form"
    form.innerHTML = """
      <fieldset id="mf-fs">
        <media-field
          name="cover"
          label="Cover Image"
          placeholder="https://example.org/cover.jpg"
          hint="Hero image URL"
        ></media-field>
      </fieldset>
    """
    document.body.appendChild form
    await sleep 40

    fieldset = form.querySelector "#mf-fs"
    field = form.querySelector "media-field"
    input = field.shadowRoot?.querySelector "input[type='url']"

    assert ( input? ), "media-field renders input[type='url']"
    assert.equal input.placeholder, "https://example.org/cover.jpg"
    assert.equal field.value, ""
    assert !( field.shadowRoot.querySelector ".figure-bleed" )?,
      "empty media-field omits .figure-bleed preview"

    field.setAttribute "value", SampleImage
    await sleep 30
    img = field.shadowRoot.querySelector ".figure-bleed img"
    assert ( img? ), "non-empty value renders .figure-bleed img"
    assert.equal ( img.getAttribute "src" ), SampleImage
    assert.equal ( img.getAttribute "alt" ), "Cover Image"
    assert.equal field.value, SampleImage
    assert.equal (( new FormData form ).get "cover" ), SampleImage

    inputs = []
    field.addEventListener "input", ( event ) ->
      if event.detail?.detail == field
        inputs.push field.value
    liveInput = field.shadowRoot.querySelector "input[type='url']"
    liveInput.value = "https://example.org/updated.png"
    emit liveInput, "input"
    await sleep 20
    assert.equal field.value, "https://example.org/updated.png"
    assert.equal (( new FormData form ).get "cover" ),
      "https://example.org/updated.png"
    assert.deepEqual inputs, [ "https://example.org/updated.png" ]

    field.setAttribute "value", ""
    await sleep 30
    assert !( field.shadowRoot.querySelector ".figure-bleed" )?,
      "clearing value removes .figure-bleed preview"

    fieldset.disabled = true
    await sleep 40
    assert.equal ( field.shadowRoot.querySelector "input" ).disabled, true

    fieldset.disabled = false
    await sleep 40
    assert.equal ( field.shadowRoot.querySelector "input" ).disabled, false

    field.setAttribute "disabled", ""
    field.setAttribute "error", "Invalid URL"
    await sleep 30
    assert.equal ( field.shadowRoot.querySelector "input" ).disabled, true
    assert.equal ( field.shadowRoot.querySelector ".field-error" )?.textContent,
      "Invalid URL"

    form.remove()

hiddenInputTests = ->
  test "hidden-input syncs name, value, and FormData submission", ->
    form = document.createElement "form"
    form.innerHTML = """
      <hidden-input name="postId" value="post-42"></hidden-input>
    """
    document.body.appendChild form
    await sleep 40

    field = form.querySelector "hidden-input"
    hidden = field.shadowRoot?.querySelector "input[type='hidden']"
    assert ( hidden? ), "hidden-input renders shadow input[type='hidden']"
    assert.deepEqual [ field.value, (( new FormData form ).get "postId" )],
      [ "post-42", "post-42" ]

    field.setAttribute "value", "post-99"
    await sleep 30
    assert.deepEqual [ field.value, (( new FormData form ).get "postId" )],
      [ "post-99", "post-99" ]

    form.remove()

export default ->
  test "form-controls", [
    registrationAndStylesheetTests()
    checkboxFieldTests()
    mediaFieldTests()
    hiddenInputTests()
  ]
