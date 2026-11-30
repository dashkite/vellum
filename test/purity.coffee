import fs from "node:fs/promises"
import path from "node:path"
import esbuild from "esbuild"
import assert from "@dashkite/assert"
import { test } from "@dashkite/amen"

srcRoot = path.resolve "build/browser/src"

collectJavaScriptFiles = ( directory ) ->
  entries = await fs.readdir directory, withFileTypes: true
  files = []
  for entry from entries
    fullPath = path.join directory, entry.name
    if entry.isDirectory()
      nested = await collectJavaScriptFiles fullPath
      files.push nested...
    else if entry.isFile() && ( entry.name.endsWith ".js" )
      files.push fullPath
  files

fileExists = ( target ) ->
  try
    stat = await fs.stat target
    stat.isFile()
  catch
    false

resolveImportTarget = ( filePath, specifier ) ->
  base = path.resolve ( path.dirname filePath ), specifier
  return true if await fileExists base
  return true if await fileExists "#{ base }.js"
  return true if await fileExists ( path.join base, "index.js" )
  false

stripComments = ( source ) ->
  source
    .replace /\/\*[\s\S]*?\*\//g, ""
    .replace /^\s*\/\/.*$/gm, ""

stripPugRethrow = ( source ) ->
  source.replace /function pug_rethrow\([^)]*\)\{[\s\S]*?throw e\}/g, ""

checkFilePurity = ( filePath ) ->
  raw = await fs.readFile filePath, "utf8"
  content = stripPugRethrow ( stripComments raw )
  rel = path.relative srcRoot, filePath
  assert !( /(?:from|import)\s*["']node:/.test content ),
    "#{ rel } must not import node:* built-ins"
  assert !( /\bBuffer\b/.test content ),
    "#{ rel } must not reference Node Buffer"
  assert !( /\brequire\s*\(/.test content ),
    "#{ rel } must not call CommonJS require()"
  assert !( /\bmodule\.exports\b/.test content ),
    "#{ rel } must not assign module.exports"
  importPattern = /(?:import|export)\s+(?:[^"']*?\s+from\s+)?["'](\.[^"']+)["']/g
  for match from content.matchAll importPattern
    specifier = match[ 1 ]
    exists = await resolveImportTarget filePath, specifier
    assert exists, "#{ rel } has dangling relative import #{ specifier }"
  return

export default ->
  test "Browser Artifact Purity", [

    test "compiled browser source files contain zero Node leaks or dangling imports", ->
      files = await collectJavaScriptFiles srcRoot
      assert ( files.length > 0 ), "expected compiled JS files in build/browser/src"
      for filePath from files
        await checkFilePurity filePath
      return

    test "esbuild bundles @dashkite/vellum browser entrypoint cleanly as ESM", ->
      built = await esbuild.build
        entryPoints: [ path.join srcRoot, "index.js" ]
        bundle: true
        write: false
        format: "esm"
        platform: "browser"
        conditions: [ "browser", "import", "default" ]
      assert.equal built.errors.length, 0
      assert ( built.outputFiles[ 0 ].text.length > 0 ),
        "expected non-empty esbuild browser bundle"
      return

  ]
