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

resolveAtlasOrigin = ->
  origin = process.env.ATLAS_URL
  if !origin?
    throw new Error "ATLAS_URL is required (run tests via genie test)"
  origin

measureHintButton = ( page, selector ) ->
  page.evaluate ( sel ) ->
    host = document.querySelector sel
    btn = host?.shadowRoot?.querySelector "button[popovertarget='hint']"
    btn.scrollIntoView block: "center", behavior: "instant"
    r = btn.getBoundingClientRect()
    { x: r.left + r.width / 2, y: r.top + r.height / 2 }
  , selector

isHintOpen = ( page, selector ) ->
  page.evaluate ( sel ) ->
    host = document.querySelector sel
    hint = host?.shadowRoot?.querySelector "#hint"
    hint?.matches ":popover-open"
  , selector

verifyMimicPopoverClick = ( selector ) ->
  K.peek ( page ) ->
    coords = await measureHintButton page, selector
    assert.equal ( await isHintOpen page, selector ), false
    await page.mouse.click coords.x, coords.y
    assert.equal ( await isHintOpen page, selector ), true
    await page.mouse.click coords.x, coords.y
    assert.equal ( await isHintOpen page, selector ), false
    return

start = ({ origin, pageErrors, consoleErrors, state }) ->
  mainPayload = null
  mainUrl = "#{origin}/__runner?entry=/test/client/index.js"
  beforeDefineUrl = "#{origin}/test/client/before-define.html"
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
    Mimic.goto mainUrl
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
    Mimic.goto beforeDefineUrl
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

reportFailure = ( title, message ) ->
  print await test title, -> throw new Error message
  false

evaluateResults = ({ runnerError, payload, pageErrors, consoleErrors }) ->
  if runnerError?
    print await test "Vellum Browser Runner", -> throw runnerError
    false
  else if payload?.main?.error?
    await reportFailure "Vellum Browser Execution", payload.main.error.message
  else if payload?.beforeDefine?.error?
    await reportFailure "Vellum Before-Define Execution",
      payload.beforeDefine.error.message
  else if pageErrors.length > 0
    await reportFailure "Vellum Browser Page Errors", ( pageErrors.join "; " )
  else if consoleErrors.length > 0
    await reportFailure "Vellum Browser Console Errors",
      ( consoleErrors.join "; " )
  else if ( payload?.main?.results? ) && ( payload?.beforeDefine?.results? )
    print payload.main.results
    print payload.beforeDefine.results
    ( allPassed payload.main.results ) &&
      ( allPassed payload.beforeDefine.results )
  else
    await reportFailure "Vellum Browser Results", "Missing browser test results"

do ->
  purityResult = await puritySuite()
  print purityResult
  purityPassed = allPassed purityResult

  origin = resolveAtlasOrigin()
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
      start { origin, pageErrors, consoleErrors, state }
      timeoutPromise
    ]
    [ _rest..., payload ] = stack
  catch error
    runnerError = error
  finally
    if stack?
      await finish stack

  browserPassed =
    await evaluateResults { runnerError, payload, pageErrors, consoleErrors }

  process.exit if purityPassed && browserPassed then 0 else 1
