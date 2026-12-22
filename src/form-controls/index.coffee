import * as Fn from "@dashkite/joy/function"
import HTML from "@dashkite/domo"
import { flash } from "@dashkite/flashdom"
import {
  shadowed, field, styleable,
  reactive, eventful, observable
} from "@dashkite/wayland"
import { component, forms } from "@dashkite/verve"

import widgetsCss from "../widgets-css"
import { createTextNode } from "../text"

RegisteredHandles = new Map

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

registerFormDisabledTag = ( invokeSuperTag, name ) ->
  define = customElements.define
  captured = null
  customElements.define = ( tagName, ctor ) ->
    captured = { tagName, ctor }
  try
    invokeSuperTag name
  finally
    customElements.define = define
  if captured?
    { ctor } = captured
    ctor::formDisabledCallback = ( disabled ) ->
      @handle.channel.send { name: "formDisabled", disabled }
      return
    define.call customElements, captured.tagName, ctor
  return

buildControlChrome = ( host, controlNode ) ->
  label = host.getAttribute "label"
  hint = host.getAttribute "hint"
  error = host.getAttribute "error"
  HTML.div class: "field-control", [
    if label?
      HTML.label ( createTextNode label )
    controlNode
    if hint?
      HTML.small class: "field-hint", createTextNode hint
    if error?
      HTML.small class: "field-error", createTextNode error
  ]

isHostChecked = ( host ) ->
  ( host.hasAttribute "checked" ) ||
    (( host.getAttribute "value" ) == "true" )

syncLiveCheckbox = ( root, checked, isDisabled ) ->
  live = root.querySelector "input"
  if live?
    live.checked = checked
    live.disabled = isDisabled
    if !isDisabled
      live.removeAttribute "disabled"
  return

syncLiveUrlInput = ( root, value, isDisabled ) ->
  live = root.querySelector "input"
  if live?
    live.value = value
    live.disabled = isDisabled
    if !isDisabled
      live.removeAttribute "disabled"
  return

renderMediaPreview = ( host, value ) ->
  if value.length > 0
    HTML.figure class: "figure-bleed", [
      HTML.img src: value, alt: ( host.getAttribute "label" ) ? ""
    ]

defineCheckboxField = ->
  safeRegister "checkbox-field", ->
    elementBase = Fn.pipe [
      shadowed, field, styleable, reactive, eventful, observable
    ]
    class CheckboxField extends do elementBase
      @tag: ( name ) ->
        registerFormDisabledTag (( tagName ) => super tagName ), name

      @sheets [ component, forms, widgetsCss ]
      @observe.attributes [
        "name", "value", "checked", "disabled", "label", "hint", "error"
      ]
      @reactor ( reactor ) ->
        fieldsetDisabled = false
        for await event from reactor
          if event.name == "formDisabled"
            fieldsetDisabled = Boolean event.disabled
          if event.name in [ "connect", "modify", "formDisabled" ]
            checked = isHostChecked @dom
            isDisabled = fieldsetDisabled || ( @dom.hasAttribute "disabled" )
            @dom.value = if checked then "true" else "false"
            checkbox = HTML.input
              type: "checkbox"
              name: @dom.getAttribute "name"
              checked: checked
              disabled: isDisabled
            checkbox.checked = checked
            checkbox.disabled = isDisabled
            flash @root, ( buildControlChrome @dom, checkbox )
            syncLiveCheckbox @root, checked, isDisabled
          yield event
        return

      @change()
        .apply ( event ) ->
          @dom.value = if event.target.checked then "true" else "false"
          @dispatch "change", detail: @dom
          return

    CheckboxField

defineMediaField = ->
  safeRegister "media-field", ->
    elementBase = Fn.pipe [
      shadowed, field, styleable, reactive, eventful, observable
    ]
    class MediaField extends do elementBase
      @tag: ( name ) ->
        registerFormDisabledTag (( tagName ) => super tagName ), name

      @sheets [ component, forms, widgetsCss ]
      @observe.attributes [
        "name", "value", "disabled", "label", "placeholder"
        "hint", "error", "required"
      ]
      @reactor ( reactor ) ->
        fieldsetDisabled = false
        for await event from reactor
          if event.name == "formDisabled"
            fieldsetDisabled = Boolean event.disabled
          if event.name in [ "connect", "modify", "formDisabled" ]
            value = ( @dom.getAttribute "value" ) ? ""
            isDisabled = fieldsetDisabled || ( @dom.hasAttribute "disabled" )
            @dom.value = value
            input = HTML.input
              type: "url"
              name: @dom.getAttribute "name"
              value: value
              placeholder: ( @dom.getAttribute "placeholder" ) ? ""
              required: @dom.hasAttribute "required"
              disabled: isDisabled
            input.value = value
            input.disabled = isDisabled
            node = HTML.div [
              buildControlChrome @dom, input
              renderMediaPreview @dom, value
            ]
            flash @root, node
            syncLiveUrlInput @root, value, isDisabled
          yield event
        return

      @input()
        .apply ( event ) ->
          @dom.value = event.target.value
          @dispatch "input", detail: @dom
          return

    MediaField

defineHiddenInput = ->
  safeRegister "hidden-input", ->
    elementBase = Fn.pipe [ shadowed, field, styleable, reactive, observable ]
    class HiddenInput extends do elementBase
      @sheets [ component ]
      @observe.attributes [ "name", "value" ]
      @reactor ( reactor ) ->
        for await event from reactor
          if event.name in [ "connect", "modify" ]
            value = ( @dom.getAttribute "value" ) ? ""
            @dom.value = value
            flash @root,
              HTML.input
                type: "hidden"
                name: @dom.getAttribute "name"
                value: value
          yield event
        return

    HiddenInput

registerFormControls = ->
  defineCheckboxField()
  defineMediaField()
  defineHiddenInput()
  return

registerFormControls()

export {
  defineCheckboxField
  defineMediaField
  defineHiddenInput
  registerFormControls
}
