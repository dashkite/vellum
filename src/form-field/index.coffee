import * as Fn from "@dashkite/joy/function"
import $ from "@dashkite/zest"
import {
  shadowed, field, renderable, styleable,
  reactive, eventful, observable
} from "@dashkite/wayland"
import { component, forms, icons } from "@dashkite/verve"

import css from "./css"
import html from "./html"

isCheckableInput = ( control ) ->
  ( control?.localName == "input" ) &&
    ( control.type in [ "checkbox", "radio" ])

isRadioInput = ( control ) ->
  ( control?.localName == "input" ) && ( control.type == "radio" )

isControlDisabled = ( control ) ->
  ( Boolean control?.disabled ) || ( control?.willValidate == false )

isHostOrAnchorDisabled = ( host, anchor ) ->
  ( Boolean host?.hasAttribute? "disabled" ) ||
    ( Boolean host?._fieldsetDisabled ) ||
    ( isControlDisabled anchor )

guardSetValidity = ( ctor ) ->
  original = ctor::setValidity
  if typeof original == "function"
    ctor::setValidity = ( flags, message, anchor ) ->
      if isHostOrAnchorDisabled @, anchor
        original.call @, {}
      else
        original.call @, flags, message, anchor
  return

attachFormCallbacks = ( ctor ) ->
  guardSetValidity ctor
  ctor::formResetCallback = ->
    @handle.channel.send name: "reset"
    return
  ctor::formDisabledCallback = ( disabled ) ->
    @_fieldsetDisabled = Boolean disabled
    if @_fieldsetDisabled
      @setValidity? {}
    @handle.channel.send { name: "formDisabled", disabled }
    return
  return

selectHasOption = ( select, value ) ->
  ( Array.from select.options ).some ( option ) ->
    option.value == value

findSlottedControls = ( assigned ) ->
  directRadios = assigned.filter isRadioInput
  if directRadios.length > 1
    directRadios
  else
    found = null
    for element from assigned
      if element.matches "input, textarea, select"
        found = [ element ]
        break
      if ( "value" of element ) && ( "validity" of element )
        found = [ element ]
        break
      radios = Array.from ( element.querySelectorAll "input[type='radio']" )
      if radios.length > 1
        found = radios
        break
      if ( nested = element.querySelector "input, textarea, select" )?
        found = [ nested ]
        break
    found ? []

resolveSlottedControls = ( shadow ) ->
  slot = shadow.querySelector "slot[name='input']"
  if slot?
    findSlottedControls ( slot.assignedElements flatten: true )
  else
    []

sameControls = ( a, b ) ->
  ( a.length == b.length ) &&
    a.every ( control, index ) -> control == b[ index ]

syncRadioGroupValue = ({
  controls, currentValueAttr, valueAttrChanged, isNewControl
}) ->
  if valueAttrChanged
    for radio in controls
      radio.checked =
        ( currentValueAttr? ) && ( radio.value == currentValueAttr )
  else if isNewControl &&
      ( currentValueAttr? ) &&
      ( currentValueAttr.length > 0 )
    if !( controls.some ( radio ) -> radio.checked )
      for radio in controls
        radio.checked = ( radio.value == currentValueAttr )
  return

syncSingleSlottedValue = ({
  control, currentValueAttr, valueAttrChanged, isNewControl
}) ->
  if valueAttrChanged
    if control.localName == "select"
      if ( currentValueAttr? ) &&
          ( selectHasOption control, currentValueAttr )
        control.value = currentValueAttr
    else if isCheckableInput control
      if currentValueAttr?
        control.value = currentValueAttr
      else
        control.removeAttribute "value"
    else
      control.value = currentValueAttr ? ""
  else if isNewControl &&
      ( currentValueAttr? ) &&
      ( currentValueAttr.length > 0 )
    if control.localName == "select"
      if selectHasOption control, currentValueAttr
        control.value = currentValueAttr
    else if isCheckableInput control
      if !( control.hasAttribute "value" )
        control.value = currentValueAttr
    else if ( !control.value? ) || ( control.value == "" )
      control.value = currentValueAttr
  return

syncSlottedValue = ( options ) ->
  if options.isRadioGroup
    syncRadioGroupValue options
  else
    syncSingleSlottedValue
      control: options.controls[ 0 ]
      currentValueAttr: options.currentValueAttr
      valueAttrChanged: options.valueAttrChanged
      isNewControl: options.isNewControl
  return

syncInternalControl = ({
  control, currentValueAttr, currentDisabledAttr,
  valueAttrChanged, isNewControl, previousValueAttr
}) ->
  if valueAttrChanged
    if isCheckableInput control
      if currentValueAttr?
        control.value = currentValueAttr
      else
        control.removeAttribute "value"
    else
      control.value = currentValueAttr ? ""
  else if isNewControl &&
      ( previousValueAttr == undefined ) &&
      ( currentValueAttr? )
    control.value = currentValueAttr
  control.disabled = currentDisabledAttr
  return

resetInternalControl = ( dom, internal ) ->
  if isCheckableInput internal
    if dom.hasAttribute "value"
      internal.value = dom.getAttribute "value"
    else
      internal.removeAttribute "value"
    internal.checked = dom.hasAttribute "checked"
  else
    internal.value = ( dom.getAttribute "value" ) ? ""
  return

syncRadioGroupHost = ({ dom, controls, fieldsetDisabled }) ->
  effectiveDisabled = fieldsetDisabled || ( dom.hasAttribute "disabled" )
  checked = controls.find ( radio ) -> radio.checked
  dom.value = if checked? then checked.value else null
  if effectiveDisabled
    dom.setValidity {}
  else if checked?
    if !( isControlDisabled checked ) && ( checked.validity? )
      dom.setValidity checked.validity, checked.validationMessage, checked
    else
      dom.setValidity {}
  else
    activeAnchor =
      ( controls.find ( radio ) -> !( isControlDisabled radio )) ?
        controls[ 0 ]
    needsValue = ( dom.hasAttribute "required" ) ||
      ( controls.some ( radio ) -> radio.required )
    enabled = controls.some ( radio ) -> !( isControlDisabled radio )
    if needsValue && enabled
      message = activeAnchor?.validationMessage ||
        "Please select one of these options."
      dom.setValidity { valueMissing: true }, message, activeAnchor
    else
      dom.setValidity {}
  return

syncBooleanAttr = ({ control, name, current, previous, isNewControl }) ->
  changed = ( previous != undefined ) && ( current != previous )
  if ( isNewControl && current ) || changed
    if current
      control.setAttribute name, ""
    else
      control.removeAttribute name
  return

class extends do Fn.pipe [
    shadowed, field, renderable, styleable,
    reactive, eventful, observable
  ]

  @tag: ( name ) ->
    if !( customElements.get name )
      define = customElements.define
      captured = null
      customElements.define = ( tagName, ctor ) ->
        captured = { tagName, ctor }
      try
        super name
      finally
        customElements.define = define
      if captured?
        { ctor } = captured
        attachFormCallbacks ctor
        define.call customElements, captured.tagName, ctor
    return

  @sheets [
    component, forms
    icons, css
  ]

  @observe.attributes [
    "name", "type", "value", "input"
    "required", "disabled"
    "label", "hint", "error"
    "pattern", "placeholder"
  ]

  ( @listen "slotchange" )
    .send "slotchange"

  @reactor ( reactor ) ->

    boundControls = []
    independentlyDisabled = new WeakSet
    controlAbort = null
    childObserver = null
    fieldsetDisabled = false
    previousValueAttr = undefined
    previousRequiredAttr = undefined
    previousDisabledAttr = undefined

    syncHostFromControls = ( controls, isRadioGroup ) =>
      effectiveDisabled = fieldsetDisabled || ( @dom.hasAttribute "disabled" )
      if controls.length == 0
        @dom.setValidity {}
      else if isRadioGroup
        syncRadioGroupHost { dom: @dom, controls, fieldsetDisabled }
      else
        control = controls[ 0 ]
        @dom.value =
          if isCheckableInput control
            if control.checked then control.value else null
          else
            control.value
        if effectiveDisabled || ( isControlDisabled control )
          @dom.setValidity {}
        else if control.validity?
          @dom.setValidity control.validity, control.validationMessage, control
        else
          @dom.setValidity {}
      return

    bindControls = ( controls, isRadioGroup ) =>
      if !( sameControls controls, boundControls )
        controlAbort?.abort()
        controlAbort = null
        boundControls = controls.slice()
        if controls.length > 0
          controlAbort = new AbortController
          { signal } = controlAbort
          for control in controls
            control.addEventListener "input", ( ->
              syncHostFromControls controls, isRadioGroup
            ), { signal }
            control.addEventListener "change", (( event ) =>
              event.stopPropagation()
              syncHostFromControls controls, isRadioGroup
              @dispatch "change", detail: @dom
            ), { signal }
      return

    syncControlAttributes = ({
      controls, isSlotted, isRadioGroup, isNewControl
    }) =>
      currentValueAttr = @dom.getAttribute "value"
      currentRequiredAttr = @dom.hasAttribute "required"
      currentDisabledAttr = fieldsetDisabled ||
        ( @dom.hasAttribute "disabled" )
      valueAttrChanged = ( previousValueAttr != undefined ) &&
        ( currentValueAttr != previousValueAttr )

      if isSlotted
        syncSlottedValue {
          controls
          isRadioGroup
          currentValueAttr
          valueAttrChanged
          isNewControl
        }
        for control in controls
          if isNewControl &&
              !currentDisabledAttr &&
              ( control.hasAttribute "disabled" )
            independentlyDisabled.add control
          else if !currentDisabledAttr && !( control.hasAttribute "disabled" )
            independentlyDisabled.delete control
          syncBooleanAttr
            control: control
            name: "required"
            current: currentRequiredAttr
            previous: previousRequiredAttr
            isNewControl: isNewControl
          if !( independentlyDisabled.has control )
            syncBooleanAttr
              control: control
              name: "disabled"
              current: currentDisabledAttr
              previous: previousDisabledAttr
              isNewControl: isNewControl
      else
        syncInternalControl
          control: controls[ 0 ]
          currentValueAttr: currentValueAttr
          currentDisabledAttr: currentDisabledAttr
          valueAttrChanged: valueAttrChanged
          isNewControl: isNewControl
          previousValueAttr: previousValueAttr

      previousValueAttr = currentValueAttr
      previousRequiredAttr = currentRequiredAttr
      previousDisabledAttr = currentDisabledAttr
      return

    observeLightDom = =>
      if !childObserver?
        childObserver = new MutationObserver ( mutations ) =>
          relevant = mutations.some ( mutation ) =>
            isChildList = ( mutation.type == "childList" ) &&
              (( mutation.target == @dom ) ||
                (( mutation.target.closest? "[slot]" )?.parentNode == @dom ))
            isSlotAttr = ( mutation.type == "attributes" ) &&
              ( mutation.target.parentNode == @dom )
            isChildList || isSlotAttr
          if relevant
            @channel.send name: "modify"
          return
        childObserver.observe @dom,
          childList: true
          subtree: true
          attributes: true
          attributeFilter: [ "slot" ]
      return

    syncActiveControls = =>
      host = $ @dom
      effectiveDisabled = fieldsetDisabled || ( host.attributes.disabled? )
      @render html {
        host.attributes...
        host.slots...
        disabled: if effectiveDisabled then "" else undefined
      }
      slottedControls = resolveSlottedControls @shadow
      isSlotted = slottedControls.length > 0
      internal = if isSlotted then null else @shadow.querySelector "input"
      activeControls =
        if isSlotted
          slottedControls
        else if internal?
          [ internal ]
        else
          []
      isRadioGroup = isSlotted &&
        ( activeControls.length > 1 ) &&
        ( activeControls.every isRadioInput )
      isNewControl = !( sameControls activeControls, boundControls )
      if activeControls.length > 0
        syncControlAttributes {
          controls: activeControls
          isSlotted
          isRadioGroup
          isNewControl
        }
        bindControls activeControls, isRadioGroup
        syncHostFromControls activeControls, isRadioGroup
      else
        bindControls [], false
        @dom.value = @dom.getAttribute "value"
        @dom.setValidity {}
        previousValueAttr = @dom.getAttribute "value"
        previousRequiredAttr = @dom.hasAttribute "required"
        previousDisabledAttr = effectiveDisabled
      return

    handleReset = =>
      slottedControls = resolveSlottedControls @shadow
      if slottedControls.length > 0
        isRadioGroup = ( slottedControls.length > 1 ) &&
          ( slottedControls.every isRadioInput )
        syncHostFromControls slottedControls, isRadioGroup
      else if ( internal = @shadow.querySelector "input" )?
        resetInternalControl @dom, internal
        syncHostFromControls [ internal ], false
      return

    for await event from reactor
      switch event.name
        when "formDisabled"
          fieldsetDisabled = Boolean event.disabled
          @dom._fieldsetDisabled = fieldsetDisabled
          syncActiveControls()
        when "connect"
          fieldsetDisabled = Boolean @dom._fieldsetDisabled
          @dom._fieldsetDisabled = fieldsetDisabled
          observeLightDom()
          syncActiveControls()
        when "modify", "slotchange"
          syncActiveControls()
        when "reset"
          handleReset()
        when "disconnect"
          controlAbort?.abort()
          controlAbort = null
          boundControls = []
          childObserver?.disconnect()
          childObserver = null
      yield event
    return

  @tag "form-field"
