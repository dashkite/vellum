import * as Fn from "@dashkite/joy/function"
import HTML from "@dashkite/domo"
import { flash } from "@dashkite/flashdom"
import {
  shadowed, styleable,
  reactive, observable
} from "@dashkite/wayland"
import { component, color } from "@dashkite/verve"

import widgetsCss from "../widgets-css"
import { createTextNode } from "../text"

RegisteredHandles = new Map

isValidTagName = ( tagName ) ->
  ( typeof tagName == "string" ) &&
    ( tagName.length > 2 ) &&
    ( tagName.includes "-" )

isValidAttributeList = ( attributes ) ->
  ( Array.isArray attributes ) &&
    ( attributes.every ( attr ) -> typeof attr == "string" )

isValidDisplayContract = ( tagName, attributes, renderer ) ->
  ( isValidTagName tagName ) &&
    ( isValidAttributeList attributes ) &&
    ( typeof renderer == "function" )

describeInvalidDisplayContract = ( tagName, attributes ) ->
  if !( isValidTagName tagName )
    "Expected custom element tagName containing a hyphen"
  else if !( isValidAttributeList attributes )
    "Expected observed attributes array of strings"
  else
    "Expected display widget renderer function"

safeRegister = ( tagName, createClass ) ->
  if RegisteredHandles.has tagName
    RegisteredHandles.get tagName
  else if customElements.get tagName
    customElements.get tagName
  else
    elementClass = createClass()
    elementClass.tag tagName
    RegisteredHandles.set tagName, elementClass
    elementClass

defineDisplayWidget = ( tagName, attributes, renderer ) ->
  if isValidDisplayContract tagName, attributes, renderer
    safeRegister tagName, ->
      elementBase = Fn.pipe [ shadowed, styleable, reactive, observable ]
      class DisplayWidget extends do elementBase
        @sheets [ component, color, widgetsCss ]
        @observe.attributes attributes
        @reactor ( reactor ) ->
          for await event from reactor
            if event.name in [ "connect", "modify" ]
              flash @root, ( renderer @dom )
            yield event
          return

      DisplayWidget
  else
    throw new TypeError (
      describeInvalidDisplayContract tagName, attributes
    )

renderBylineField = ( host ) ->
  value = ( host.getAttribute "value" ) ? ""
  label = host.getAttribute "label"
  HTML.span class: "byline", [
    if label?
      HTML.span class: "byline-label", createTextNode "#{ label }: "
    HTML.strong ( createTextNode value )
  ]

renderFigureBleed = ( host ) ->
  source = ( host.getAttribute "value" ) ? ""
  if source.length > 0
    HTML.figure class: "figure-bleed", [
      HTML.img
        src: source
        alt: ( host.getAttribute "label" ) ? ""
    ]
  else
    HTML.div class: "figure-empty"

renderBadgePill = ( host ) ->
  value = ( host.getAttribute "formatted" ) ?
    ( host.getAttribute "value" ) ? ""
  HTML.span class: "badge", createTextNode value

renderTimeStamp = ( host ) ->
  raw = ( host.getAttribute "value" ) ? ""
  formatted = ( host.getAttribute "formatted" ) ? raw
  HTML.time { datetime: raw }, createTextNode formatted

renderReadonlyText = ( host ) ->
  label = host.getAttribute "label"
  value = ( host.getAttribute "value" ) ? ""
  HTML.div class: "readonly-field", [
    if label?
      HTML.span class: "readonly-label", createTextNode "#{ label }: "
    HTML.span class: "readonly-value", createTextNode value
  ]

registerDisplayFields = ->
  defineDisplayWidget "byline-field", [ "label", "value" ], renderBylineField
  defineDisplayWidget "figure-bleed", [ "value", "label" ], renderFigureBleed
  badgeAttrs = [ "value", "formatted", "label" ]
  defineDisplayWidget "badge-pill", badgeAttrs, renderBadgePill
  timeAttrs = [ "value", "formatted", "label" ]
  defineDisplayWidget "time-stamp", timeAttrs, renderTimeStamp
  defineDisplayWidget "readonly-text", [ "label", "value" ], renderReadonlyText
  return

registerDisplayFields()

export {
  defineDisplayWidget
  registerDisplayFields
}
