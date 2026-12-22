import assert from "@dashkite/assert"
import { test } from "@dashkite/amen"
import { sleep } from "@dashkite/joy/time"

import { registerDisplayFields } from "../../src/index"
import { defineDisplayWidget } from "../../src/display-fields"

SampleImage = "data:image/gif;base64," +
  "R0lGODlhAQABAIAAAAAAAP///yH5BAEAAAAALAAAAAABAAEAAAIBRAA7"

shadowText = ( host, selector ) ->
  ( host.shadowRoot?.querySelector selector )?.textContent

expectThrowsTypeError = ( fn, label ) ->
  threw = false
  try
    fn()
  catch error
    threw = error instanceof TypeError
  assert threw, "#{ label } throws TypeError"
  return

contractAndRegistrationTests = ->
  test "registerDisplayFields idempotence and defineDisplayWidget guards", ->
    registerDisplayFields()
    for tagName in [
      "byline-field", "figure-bleed", "badge-pill",
      "time-stamp", "readonly-text"
    ]
      assert ( customElements.get tagName )?, "#{ tagName } is registered"

    expectThrowsTypeError ( ->
      defineDisplayWidget "invalidtag", [ "value" ], ( -> null )
    ), "tagName without hyphen"
    expectThrowsTypeError ( ->
      defineDisplayWidget "valid-tag", "value", ( -> null )
    ), "non-array attributes"
    expectThrowsTypeError ( ->
      defineDisplayWidget "valid-tag", [ 42 ], ( -> null )
    ), "non-string attribute entry"
    expectThrowsTypeError ( ->
      defineDisplayWidget "valid-tag", [ "value" ], null
    ), "non-function renderer"

bylineAndReadonlyTests = ->
  test "byline-field and readonly-text render and react to attributes", ->
    wrapper = document.createElement "div"
    wrapper.innerHTML = """
      <byline-field label="Author" value="Ada Lovelace"></byline-field>
      <readonly-text label="Slug" value="hello-world"></readonly-text>
    """
    document.body.appendChild wrapper
    await sleep 40

    byline = wrapper.querySelector "byline-field"
    readonly = wrapper.querySelector "readonly-text"

    assert.equal ( shadowText byline, ".byline-label" ), "Author: "
    assert.equal ( shadowText byline, "strong" ), "Ada Lovelace"

    byline.removeAttribute "label"
    byline.setAttribute "value", "Grace Hopper"
    await sleep 30
    assert !( byline.shadowRoot.querySelector ".byline-label" )?
    assert.equal ( shadowText byline, "strong" ), "Grace Hopper"

    assert.equal ( shadowText readonly, ".readonly-label" ), "Slug: "
    assert.equal ( shadowText readonly, ".readonly-value" ), "hello-world"

    readonly.removeAttribute "label"
    readonly.setAttribute "value", "updated-slug"
    await sleep 30
    assert !( readonly.shadowRoot.querySelector ".readonly-label" )?
    assert.equal ( shadowText readonly, ".readonly-value" ), "updated-slug"

    wrapper.remove()

figureBadgeAndTimestampTests = ->
  label =
    "figure-bleed, badge-pill, and time-stamp render and react to attributes"
  test label, ->
    wrapper = document.createElement "div"
    wrapper.innerHTML = """
      <figure-bleed label="Architecture"></figure-bleed>
      <badge-pill value="draft"></badge-pill>
      <time-stamp
        value="2026-12-22T00:00:00Z"
        formatted="Dec 22, 2026"
      ></time-stamp>
    """
    document.body.appendChild wrapper
    await sleep 40

    figure = wrapper.querySelector "figure-bleed"
    badge = wrapper.querySelector "badge-pill"
    stamp = wrapper.querySelector "time-stamp"

    assert ( figure.shadowRoot.querySelector ".figure-empty" )?,
      "empty figure-bleed renders .figure-empty"
    figure.setAttribute "value", SampleImage
    await sleep 30
    img = figure.shadowRoot.querySelector "figure.figure-bleed img"
    assert ( img? ), "figure-bleed renders img when value is set"
    assert.equal ( img.getAttribute "src" ), SampleImage
    assert.equal ( img.getAttribute "alt" ), "Architecture"

    figure.setAttribute "value", ""
    await sleep 30
    assert ( figure.shadowRoot.querySelector ".figure-empty" )?

    assert.equal ( badge.shadowRoot.querySelector ".badge" )?.textContent,
      "draft"
    badge.setAttribute "formatted", "Draft"
    await sleep 30
    assert.equal ( badge.shadowRoot.querySelector ".badge" )?.textContent,
      "Draft"
    badge.removeAttribute "formatted"
    await sleep 30
    assert.equal ( badge.shadowRoot.querySelector ".badge" )?.textContent,
      "draft"

    timeEl = stamp.shadowRoot.querySelector "time"
    assert.equal ( timeEl?.getAttribute "datetime" ), "2026-12-22T00:00:00Z"
    assert.equal timeEl?.textContent, "Dec 22, 2026"

    stamp.removeAttribute "formatted"
    await sleep 30
    timeEl = stamp.shadowRoot.querySelector "time"
    assert.equal timeEl?.textContent, "2026-12-22T00:00:00Z"

    wrapper.remove()

export default ->
  test "display-fields", [
    contractAndRegistrationTests()
    bylineAndReadonlyTests()
    figureBadgeAndTimestampTests()
  ]
