import fs from "node:fs/promises"
import path from "node:path"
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
  if await fileExists base
    true
  else if await fileExists "#{ base }.js"
    true
  else
    await fileExists ( path.join base, "index.js" )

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
  importPattern =
    /(?:import|export)\s+(?:[^"']*?\s+from\s+)?["'](\.[^"']+)["']/g
  for match from content.matchAll importPattern
    specifier = match[ 1 ]
    exists = await resolveImportTarget filePath, specifier
    assert exists, "#{ rel } has dangling relative import #{ specifier }"
  return

export default ->
  test "Browser Artifact Purity", [

    test "compiled browser files contain zero Node leaks or bad imports", ->
      files = await collectJavaScriptFiles srcRoot
      assert ( files.length > 0 ),
        "expected compiled JS files in build/browser/src"
      for filePath from files
        await checkFilePurity filePath
      return

    test "Atlas resolves @dashkite/vellum browser ESM import map cleanly", ->
      origin = process.env.ATLAS_URL
      assert origin?, "expected ATLAS_URL from genie-atlas test hook"
      res = await fetch "#{origin}/import-map.json"
      assert.equal res.status, 200
      importMap = await res.json()
      imports = importMap?.imports ? {}
      keys = Object.keys imports
      assert ( keys.length > 0 ),
        "expected non-empty Atlas browser import map"
      assert imports[ "@dashkite/flashdom" ]?,
        "expected @dashkite/flashdom in Atlas browser import map"
      for relFile in [
        "widgets-css.js"
        "text.js"
        "form-controls/index.js"
        "display-fields/index.js"
      ]
        assert ( await fileExists ( path.join srcRoot, relFile )),
          "expected compiled browser artifact #{ relFile }"
      return

  ]
