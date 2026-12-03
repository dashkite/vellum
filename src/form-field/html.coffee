import Generic from "@dashkite/generic"
import HTML from "@dashkite/domo"

supportsHintPopover = do ->
  if document?
    probe = document.createElement "div"
    probe.setAttribute "popover", "hint"
    probe.popover == "hint"
  else
    false

hasOption = ( value ) ->
  ( value instanceof Node ) ||
    (( typeof value == "string" ) && ( value.length > 0 ))

Render =

  classes: ( specifier ) ->
    result = "field"
    if specifier.type?
      result += " #{ specifier.type }"
    result

  # renders a slot or a span depending on whether
  # a corresponding slotted node exists
  option: do ->

    ( Generic.make "<private> Render.option" )

      .define [ String, Object ], ( name, specifier ) ->
        Render.option name, specifier[ name ]

      .define [ String, undefined ], ( name ) ->
        if process?.env?.DEBUG?
          console.warn "form-field: no value specified for #{ name }"
        return

      .define [ String, Node ], ( name ) ->
        HTML.slot { name }

      .define [ String, String ], ( _, text ) ->
        HTML.span text

template = ( specifier ) ->

  HTML.main class: ( Render.classes specifier ), [

    if hasOption specifier.hint
      HTML.div
        id: "hint"
        popover: if supportsHintPopover then "hint" else "auto"
        [
          Render.option "hint", specifier
        ]

    HTML.div [

      HTML.label for: "input", [
        Render.option "label", specifier
      ]

      if hasOption specifier.hint
        HTML.button
          type: "button"
          popovertarget: "hint"
          "aria-label": "Hint"
          [
            HTML.tag "named-icon", name: "information"
          ]

    ]

    if specifier.input?
      HTML.slot name: "input"
    else
      HTML.input
        id: "input"
        name: specifier.name
        type: specifier.type
        value: specifier.value
        required: specifier.required
        disabled: specifier.disabled
        pattern: specifier.pattern
        placeholder: specifier.placeholder

    # admonition
    if hasOption specifier.error
      HTML.div id: "error", class: "error", [
        HTML.tag "named-icon", name: "error"
        Render.option "error", specifier
      ]
    else HTML.div()
  ]

export default template