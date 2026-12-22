import * as Fn from "@dashkite/joy/function"
import Registry from "@dashkite/registry"
import {
  shadowed, renderable
  styleable, reactive
  eventful
} from "@dashkite/wayland"
import { component, icons, compact } from "@dashkite/verve"

import EventReactor from "@dashkite/reactive/event-reactor"

import html from "./html"
import css from "./css"

types = [ "success", "failure", "warning", "info" ]

nextAnimationFrame = ->
  new Promise ( resolve ) ->
    timer = setTimeout resolve, 50
    requestAnimationFrame ->
      clearTimeout timer
      resolve()

class extends do Fn.pipe [
    shadowed, renderable
    styleable, reactive
    eventful
  ]

  @sheets [
    component
    icons
    compact
    css
  ]

  ( @listen "animationend" )
    .matches ".container"
    .send "next"

  @reactor ( reactor ) ->

    inbox = await Registry.get "message bar inbox"
    channel = inbox.subscribe()

    yield from EventReactor
      .make reactor
      .bind @
      .forward "*"
      .when "connect, next", ->
        @render html()
        do =>
          await nextAnimationFrame()
          await nextAnimationFrame()
          loop
            message = await channel.receive()
            break if message.name in types
          @render html message
          return
        return

  if !( customElements.get "message-bar" )
    @tag "message-bar"
