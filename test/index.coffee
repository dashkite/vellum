import express from "express"
import esbuild from "esbuild"
import { test } from "@dashkite/amen"
import print from "@dashkite/amen-console"
import { pipe } from "@dashkite/joy/function"
import * as K from "@dashkite/katana"
import Mimic from "@dashkite/mimic"

allPassed = ( node ) ->
  if !node?
    false
  else
    result = node[ 1 ]
    if Array.isArray result
      result.every allPassed
    else
      result == true

buildClientBundle = ->
  built = await esbuild.build
    entryPoints: [ "build/browser/test/client/index.js" ]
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

start = ( port, pageErrors, consoleErrors ) ->
  run = pipe [
    Mimic.browser
    Mimic.context
    Mimic.page
    Mimic.console ( message ) ->
      if message.type() == "error"
        consoleErrors.push message.text()
      Mimic.report.console message
    Mimic.error ( error ) ->
      pageErrors.push ( error?.message ? String error )
      Mimic.report.error error
    Mimic.goto "http://localhost:#{ port }/"
    Mimic.waitFor ( -> ( window.__test? ) || ( window.__testError? )),
      timeout: 10000
    Mimic.evaluate ->
      results: window.__test
      error: window.__testError
  ]
  run()

finish = pipe [
  K.down
  Mimic.close
]

do ->

  script = await buildClientBundle()

  app = express()
  app.get "/", ( _req, res ) ->
    res.type "html"
    res.send htmlPage
  app.get "/test.js", ( _req, res ) ->
    res.type "application/javascript"
    res.send script
  app.get "/favicon.ico", ( _req, res ) ->
    res.status 204
    res.end()

  server = await new Promise ( resolve ) ->
    s = app.listen 0, -> resolve s

  { port } = server.address()

  payload = null
  runnerError = null
  stack = null
  pageErrors = []
  consoleErrors = []

  try
    stack = await start port, pageErrors, consoleErrors
    [ _rest..., payload ] = stack
  catch error
    runnerError = error
  finally
    if stack?
      await finish stack
    server.close()

  passed = false

  if runnerError?
    print await test "Vellum Browser Runner", -> throw runnerError
  else if payload?.error?
    print await test "Vellum Browser Execution", ->
      throw new Error payload.error.message
  else if pageErrors.length > 0
    print await test "Vellum Browser Page Errors", ->
      throw new Error pageErrors.join "; "
  else if consoleErrors.length > 0
    print await test "Vellum Browser Console Errors", ->
      throw new Error consoleErrors.join "; "
  else if payload?.results?
    print payload.results
    passed = allPassed payload.results
  else
    print await test "Vellum Browser Results", ->
      throw new Error "Missing browser test results"

  process.exit if passed then 0 else 1
