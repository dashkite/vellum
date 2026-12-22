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
  has: ( path ) ->
    ( Array.isArray path ) &&
      ( path[ 0 ] == "icons" ) &&
      ( icons[ path[ 1 ]]? )
  get: ( path ) -> icons[ path[ 1 ]]

inbox = Topic.make()
Registry.set "message bar inbox", inbox

eq = ( actual, expected, label ) ->
  assert ( actual == expected ),
    "#{ label }: expected #{ JSON.stringify expected }, " +
    "got #{ JSON.stringify actual }"

do ->
  try
    results = await test "Vellum DOM-before-define", ->
      snap = window.__beforeDefineSnapshot
      eq snap?.formFieldDefined, false, "formFieldDefined"
      eq snap?.namedIconDefined, false, "namedIconDefined"
      eq snap?.hasShadowBefore, false, "hasShadowBefore"

      await sleep 60

      form = document.getElementById "pre-form"
      preTextarea = document.getElementById "pre-textarea"
      preNoAttr = document.getElementById "pre-no-attr"
      preSelect = document.getElementById "pre-select"
      preInternal = document.getElementById "pre-internal"
      preAuto = document.getElementById "pre-auto"
      preCheckbox = document.getElementById "pre-checkbox"
      preHidden = document.getElementById "pre-hidden"
      preBadge = document.getElementById "pre-badge"
      preIcon = document.getElementById "pre-icon"
      preStatusBar = document.getElementById "pre-status-bar"
      preMessageBar = document.getElementById "pre-message-bar"
      preStatusIndicator = document.getElementById "pre-status-indicator"

      for el in [
        preTextarea, preNoAttr, preSelect, preInternal, preAuto,
        preCheckbox, preHidden, preBadge,
        preIcon, preStatusBar, preMessageBar, preStatusIndicator
      ]
        assert ( el.shadowRoot? ), "#{ el.localName }##{ el.id } has shadowRoot"
        assert ( el.shadowRoot.adoptedStyleSheets.length > 0 ),
          "#{ el.localName }##{ el.id } adopts stylesheets"

      assert ( preTextarea.shadowRoot.querySelector "slot[name='input']" )?
      assert ( preTextarea.shadowRoot.querySelector "#hint" )?
      hintBtnSel = "button[popovertarget='hint']"
      assert ( preTextarea.shadowRoot.querySelector hintBtnSel )?
      eq preTextarea.value, "Initial", "preTextarea.value"
      eq preTextarea.checkValidity(), true, "preTextarea.checkValidity"

      assert ( preNoAttr.shadowRoot.querySelector "slot[name='input']" )?
      eq preNoAttr.value, "NoInputAttr", "preNoAttr.value"

      eq preSelect.value, "editor", "preSelect.value"
      eq preSelect.checkValidity(), true, "preSelect.checkValidity"

      assert ( preInternal.shadowRoot.querySelector "input" )?
      eq preInternal.value, "ada@example.org", "preInternal.value"
      eq preInternal.checkValidity(), true, "preInternal.checkValidity"

      data = new FormData form
      eq ( data.get "body" ), "Initial", "FormData.body"
      eq ( data.get "plain" ), "NoInputAttr", "FormData.plain"
      eq ( data.get "role" ), "editor", "FormData.role"
      eq ( data.get "email" ), "ada@example.org", "FormData.email"
      eq ( data.get "author" ), "Ada", "FormData.author"
      eq ( data.get "featured" ), "true", "FormData.featured"
      eq ( data.get "postId" ), "post-7", "FormData.postId"
      eq ( preBadge.shadowRoot.querySelector ".badge" )?.textContent,
        "Published", "preBadge.textContent"

      assert ( preAuto.shadowRoot.querySelector "input" )?
      eq preAuto.value, "Ada", "preAuto.value"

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
      deadline = Date.now() + 1000
      while Date.now() < deadline
        msgNode = preMessageBar.shadowRoot.querySelector ".container.success"
        indNode =
          preStatusIndicator.shadowRoot.querySelector "i.ri-database-2-line"
        break if ( msgNode? ) && ( indNode? )
        await sleep 20
      msgEl = preMessageBar.shadowRoot.querySelector ".container.success"
      eq msgEl?.textContent, "Upgraded", "message-bar .container.success"
      indSel = "i.ri-database-2-line"
      assert ( preStatusIndicator.shadowRoot.querySelector indSel )?,
        "pre-connected status-indicator updates on inbox message"

    window.__beforeDefineTest = results
  catch error
    window.__beforeDefineTestError =
      message: error?.message ? String error
      stack: error?.stack
