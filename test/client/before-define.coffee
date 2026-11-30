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

do ->
  try
    results = await test "Vellum DOM-before-define", ->
      assert.equal window.__beforeDefineSnapshot?.formFieldDefined, false
      assert.equal window.__beforeDefineSnapshot?.namedIconDefined, false
      assert.equal window.__beforeDefineSnapshot?.hasShadowBefore, false

      await sleep 60

      form = document.getElementById "pre-form"
      preTextarea = document.getElementById "pre-textarea"
      preNoAttr = document.getElementById "pre-no-attr"
      preSelect = document.getElementById "pre-select"
      preInternal = document.getElementById "pre-internal"
      preAuto = document.getElementById "pre-auto"
      preIcon = document.getElementById "pre-icon"
      preStatusBar = document.getElementById "pre-status-bar"
      preMessageBar = document.getElementById "pre-message-bar"
      preStatusIndicator = document.getElementById "pre-status-indicator"

      for el in [
        preTextarea, preNoAttr, preSelect, preInternal, preAuto,
        preIcon, preStatusBar, preMessageBar, preStatusIndicator
      ]
        assert ( el.shadowRoot? ), "#{ el.localName }##{ el.id } has shadowRoot"
        assert ( el.shadowRoot.adoptedStyleSheets.length > 0 ),
          "#{ el.localName }##{ el.id } adopts stylesheets"

      assert ( preTextarea.shadowRoot.querySelector "slot[name='input']" )?
      assert ( preTextarea.shadowRoot.querySelector "#hint" )?
      assert ( preTextarea.shadowRoot.querySelector "button[popovertarget='hint']" )?
      assert.equal preTextarea.value, "Initial"
      assert.equal preTextarea.checkValidity(), true

      assert ( preNoAttr.shadowRoot.querySelector "slot[name='input']" )?
      assert.equal preNoAttr.value, "NoInputAttr"

      assert.equal preSelect.value, "editor"
      assert.equal preSelect.checkValidity(), true

      assert ( preInternal.shadowRoot.querySelector "input" )?
      assert.equal preInternal.value, "ada@example.org"
      assert.equal preInternal.checkValidity(), true

      data = new FormData form
      assert.equal ( data.get "body" ), "Initial"
      assert.equal ( data.get "plain" ), "NoInputAttr"
      assert.equal ( data.get "role" ), "editor"
      assert.equal ( data.get "email" ), "ada@example.org"
      assert.equal ( data.get "author" ), "Ada"

      assert ( preAuto.shadowRoot.querySelector "input" )?
      assert.equal preAuto.value, "Ada"

      assert ( preIcon.shadowRoot.querySelector "i.ri-information-line" )?,
        "pre-connected named-icon renders ri-information-line"
      assert ( preStatusBar.shadowRoot.querySelector "slot" )?,
        "pre-connected status-bar renders slot"
      assert ( preMessageBar.shadowRoot.querySelector ".container" )?,
        "pre-connected message-bar renders .container"
      assert ( preStatusIndicator.shadowRoot.querySelector "i" )?,
        "pre-connected status-indicator renders icon"

      inbox.publish name: "success", message: "Upgraded"
      inbox.publish name: "local"
      await sleep 80
      assert.equal ( preMessageBar.shadowRoot.querySelector ".container.success" )?.textContent,
        "Upgraded"
      assert ( preStatusIndicator.shadowRoot.querySelector "i.ri-database-2-line" )?,
        "pre-connected status-indicator updates on inbox message"

    window.__beforeDefineTest = results
  catch error
    window.__beforeDefineTestError =
      message: error?.message ? String error
      stack: error?.stack
