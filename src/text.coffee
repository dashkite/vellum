import * as Type from "@dashkite/joy/type"

createTextNode = ( value ) ->
  text = if value? then String value else ""
  if Type.isFunction globalThis.document?.createTextNode
    globalThis.document.createTextNode text
  else
    text

export { createTextNode }
