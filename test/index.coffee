import express from "express"
import esbuild from "esbuild"
import assert from "@dashkite/assert"
import { test } from "@dashkite/amen"
import print from "@dashkite/amen-console"
import { pipe } from "@dashkite/joy/function"
import * as K from "@dashkite/katana"
import Mimic from "@dashkite/mimic"

import puritySuite from "./purity"

allPassed = ( node ) ->
  if !node?
    false
  else
    result = node[ 1 ]
    if Array.isArray result
      result.every allPassed
    else
      result == true

buildClientBundle = ( entryPoint ) ->
  built = await esbuild.build
    entryPoints: [ entryPoint ]
    bundle: true
    write: false
    format: "esm"
    platform: "browser"
  built.outputFiles[ 0 ].text

htmlPage = """
  <!doctype html>
  <html>
    <head><meta charset="utf-8"></head>
    <body>
      <script type="module" src="/test.js"></script>
    </body>
  </html>
"""

beforeDefineHtmlPage = """
  <!doctype html>
  <html>
    <head><meta charset="utf-8"></head>
    <body>
      <form id="pre-form">
        <form-field id="pre-textarea" name="body" type="prose"
          label="Body" input required>
          <textarea slot="input">Initial</textarea>
          <div slot="hint">Tip</div>
        </form-field>
        <form-field id="pre-no-attr" name="plain" label="Plain">
          <textarea slot="input">NoInputAttr</textarea>
        </form-field>
        <form-field id="pre-select" name="role" label="Role" input required>
          <select slot="input">
            <option value="">Choose</option>
            <option value="editor" selected>Editor</option>
            <option value="admin">Admin</option>
          </select>
        </form-field>
        <form-field id="pre-internal" name="email" type="email"
          label="Email" value="ada@example.org" required></form-field>
        <form-autocomplete id="pre-auto" name="author" value="Ada"
          placeholder="Author">
          <div slot="option" data-value="ada">Ada</div>
        </form-autocomplete>
      </form>
      <named-icon id="pre-icon" name="information"></named-icon>
      <status-bar id="pre-status-bar">
        <message-bar id="pre-message-bar"></message-bar>
        <status-indicator id="pre-status-indicator"></status-indicator>
      </status-bar>
      <script>
        window.__beforeDefineSnapshot = {
          formFieldDefined: Boolean(customElements.get("form-field")),
          namedIconDefined: Boolean(customElements.get("named-icon")),
          hasShadowBefore: Boolean(
            document.getElementById("pre-textarea").shadowRoot
          )
        };
      </script>
      <script type="module" src="/before-define.js"></script>
    </body>
  </html>
"""

verifyMimicPopoverClick = ( selector ) ->
  K.peek ( page ) ->
    coords = await page.evaluate ( sel ) ->
      host = document.querySelector sel
      btn = host?.shadowRoot?.querySelector "button[popovertarget='hint']"
      btn.scrollIntoView block: "center", behavior: "instant"
      r = btn.getBoundingClientRect()
      { x: r.left + r.width / 2, y: r.top + r.height / 2 }
    , selector
    isOpen = ->
      page.evaluate ( sel ) ->
        host = document.querySelector sel
        hint = host?.shadowRoot?.querySelector "#hint"
        hint?.matches ":popover-open"
      , selector
    assert.equal ( await isOpen()), false
    await page.mouse.click coords.x, coords.y
    assert.equal ( await isOpen()), true
    await page.mouse.click coords.x, coords.y
    assert.equal ( await isOpen()), false
    return

start = ({ port, pageErrors, consoleErrors, state }) ->
  mainPayload = null
  mark = ( label ) ->
    K.peek ->
      state.step = label
      return
  run = pipe [
    mark "browser"
    Mimic.browser
    mark "context"
    Mimic.context
    mark "page"
    Mimic.page
    K.peek ( page ) ->
      await page.bringToFront()
      return
    Mimic.console ( message ) ->
      if message.type() == "error"
        consoleErrors.push message.text()
      Mimic.report.console message
    Mimic.error ( error ) ->
      pageErrors.push ( error?.message ? String error )
      Mimic.report.error error
    mark "goto-main"
    Mimic.goto "http://127.0.0.1:#{ port }/"
    mark "waitFor-main"
    Mimic.waitFor ( -> ( window.__test? ) || ( window.__testError? )),
      timeout: 10000
      polling: 50
    mark "popover-main"
    verifyMimicPopoverClick "#mimic-popover-field"
    mark "eval-main"
    Mimic.evaluate ->
      results: window.__test
      error: window.__testError
    K.peek ( main ) -> mainPayload = main
    K.drop
    mark "goto-before-define"
    Mimic.goto "http://127.0.0.1:#{ port }/before-define.html"
    mark "waitFor-before-define"
    Mimic.waitFor ( ->
      ( window.__beforeDefineTest? ) || ( window.__beforeDefineTestError? )
    ),
      timeout: 10000
      polling: 50
    mark "popover-before-define"
    verifyMimicPopoverClick "#pre-textarea"
    mark "eval-before-define"
    Mimic.evaluate ->
      results: window.__beforeDefineTest
      error: window.__beforeDefineTestError
    K.push ( beforeDefine ) -> { main: mainPayload, beforeDefine }
  ]
  run()

finish = pipe [
  K.down
  Mimic.close
]

evaluateResults = ({ runnerError, payload, pageErrors, consoleErrors }) ->
  if runnerError?
    print await test "Vellum Browser Runner", -> throw runnerError
    false
  else if payload?.main?.error?
    print await test "Vellum Browser Execution", ->
      throw new Error payload.main.error.message
    false
  else if payload?.beforeDefine?.error?
    print await test "Vellum Before-Define Execution", ->
      throw new Error payload.beforeDefine.error.message
    false
  else if pageErrors.length > 0
    print await test "Vellum Browser Page Errors", ->
      throw new Error pageErrors.join "; "
    false
  else if consoleErrors.length > 0
    print await test "Vellum Browser Console Errors", ->
      throw new Error consoleErrors.join "; "
    false
  else if ( payload?.main?.results? ) && ( payload?.beforeDefine?.results? )
    print payload.main.results
    print payload.beforeDefine.results
    ( allPassed payload.main.results ) &&
      ( allPassed payload.beforeDefine.results )
  else
    print await test "Vellum Browser Results", ->
      throw new Error "Missing browser test results"
    false

do ->

  purityResult = await puritySuite()
  print purityResult
  purityPassed = allPassed purityResult

  script = await buildClientBundle "build/browser/test/client/index.js"
  beforeDefineScript =
    await buildClientBundle "build/browser/test/client/before-define.js"

  app = express()
  app.get "/", ( _req, res ) ->
    res.type "html"
    res.send htmlPage
  app.get "/test.js", ( _req, res ) ->
    res.type "application/javascript"
    res.send script
  app.get "/before-define.html", ( _req, res ) ->
    res.type "html"
    res.send beforeDefineHtmlPage
  app.get "/before-define.js", ( _req, res ) ->
    res.type "application/javascript"
    res.send beforeDefineScript
  app.get "/favicon.ico", ( _req, res ) ->
    res.status 204
    res.end()

  server = await new Promise ( resolve ) ->
    s = app.listen 0, "127.0.0.1", -> resolve s

  { port } = server.address()

  payload = null
  runnerError = null
  stack = null
  pageErrors = []
  consoleErrors = []

  state = { step: "init" }

  try
    timeoutPromise = new Promise ( _resolve, reject ) ->
      setTimeout ( ->
        reject new Error "Browser timeout at step: #{ state.step }"
      ), 15000
    stack = await Promise.race [
      start { port, pageErrors, consoleErrors, state }
      timeoutPromise
    ]
    [ _rest..., payload ] = stack
  catch error
    runnerError = error
  finally
    if stack?
      await finish stack
    server.close()

  browserPassed =
    await evaluateResults { runnerError, payload, pageErrors, consoleErrors }

  process.exit if purityPassed && browserPassed then 0 else 1
