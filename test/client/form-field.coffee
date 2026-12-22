import assert from "@dashkite/assert"
import { test } from "@dashkite/amen"
import { sleep } from "@dashkite/joy/time"

mountInForm = ( html ) ->
  form = document.createElement "form"
  form.innerHTML = html
  document.body.appendChild form
  await sleep 40
  { form, field: form.querySelector "form-field" }

emit = ( target, type ) ->
  target.dispatchEvent new Event type, bubbles: true, composed: true

internalInputTests = ->
  test "internal input sync, validity, and error non-clobbering", ->
    { form, field } = await mountInForm """
      <form-field
        name="email"
        type="email"
        label="Email"
        hint="Your primary email"
        placeholder="you@example.com"
        required
        value=""
      ></form-field>
    """

    assert ( field.shadowRoot? ), "form-field has shadowRoot"
    assert ( field.shadowRoot.adoptedStyleSheets.length > 0 ),
      "form-field adopts Verve/component stylesheets"

    label = field.shadowRoot.querySelector "label"
    input = field.shadowRoot.querySelector "input"
    hint = field.shadowRoot.querySelector "#hint"
    trigger = field.shadowRoot.querySelector "button[popovertarget='hint']"
    assert ( label? ), "form-field renders label"
    assert.equal label.textContent, "Email"
    assert ( hint? ), "form-field renders hint popover"
    assert.equal hint.textContent, "Your primary email"
    assert.equal ( trigger?.getAttribute "aria-label" ), "Hint"
    assert ( input? ), "form-field renders internal input"
    assert.equal input.type, "email"
    assert.equal input.placeholder, "you@example.com"

    assert.equal field.checkValidity(), false
    assert.equal field.validity.valueMissing, true

    input.value = "ada@example.org"
    input.dispatchEvent new Event "input", bubbles: true
    await sleep 20

    assert.equal field.value, "ada@example.org"
    assert.equal field.checkValidity(), true
    assert.equal (( new FormData form ).get "email" ), "ada@example.org"

    changed = []
    field.addEventListener "change", ( event ) ->
      changed.push event.detail
    input.dispatchEvent new Event "change", bubbles: true
    await sleep 20
    assert.equal changed.length, 1
    assert.equal changed[ 0 ]?.detail, field

    field.setAttribute "error", "Invalid email"
    await sleep 30
    errorBox = field.shadowRoot.querySelector "#error.error"
    assert ( errorBox? ),
      "form-field renders error admonition with #error.error"
    assert.equal errorBox.textContent, "Invalid email"
    assert.equal input.value, "ada@example.org"
    assert.equal field.value, "ada@example.org"

    field.setAttribute "error", ""
    field.setAttribute "hint", ""
    await sleep 30
    assert !( field.shadowRoot.querySelector "#error" )?,
      "empty error string suppresses error admonition"
    assert !( field.shadowRoot.querySelector "#hint" )?,
      "empty hint string suppresses hint popover"
    assert !( field.shadowRoot.querySelector "button[popovertarget='hint']" )?,
      "empty hint string suppresses hint button"

    form.remove()

slottedTextareaTests = ->
  label =
    "slotted textarea syncs FormData, ElementInternals, change, & grid span"
  test label, ->
    { form, field } = await mountInForm """
      <form-field
        name="body"
        type="prose"
        label="Body"
        input
        required
        value="Initial"
      >
        <textarea slot="input" class="long"></textarea>
      </form-field>
    """

    assert ( field.shadowRoot.querySelector "slot[name='input']" )?,
      "slotted input renders slot[name='input']"
    assert !( field.shadowRoot.querySelector "input" )?,
      "slotted input does not render fallback input"

    textarea = field.querySelector "textarea"
    assert.equal textarea.value, "Initial"
    assert.equal field.value, "Initial"
    assert.equal field.checkValidity(), true
    data = new FormData form
    assert.equal ( data.get "body" ), "Initial"
    assert.equal ( data.getAll "body" ).length, 1

    textarea.value = ""
    textarea.dispatchEvent new Event "input", bubbles: true, composed: true
    await sleep 20
    assert.equal field.value, ""
    assert.equal field.checkValidity(), false
    assert.equal field.validity.valueMissing, true
    assert.equal (( new FormData form ).get "body" ), ""

    formChanges = []
    form.addEventListener "change", ( event ) ->
      formChanges.push event.detail
    textarea.value = "Updated prose"
    textarea.dispatchEvent new Event "input", bubbles: true, composed: true
    textarea.dispatchEvent new Event "change", bubbles: true
    await sleep 20

    assert.equal field.value, "Updated prose"
    assert.equal field.checkValidity(), true
    assert.equal (( new FormData form ).get "body" ), "Updated prose"
    assert.equal formChanges.length, 1
    assert.equal formChanges[ 0 ]?.detail, field

    field.setAttribute "error", "Needs revision"
    await sleep 30
    errEl = field.shadowRoot.querySelector "#error"
    assert.equal errEl?.textContent, "Needs revision"
    assert.equal textarea.value, "Updated prose"
    assert.equal field.value, "Updated prose"

    field.setAttribute "value", "From Attr"
    await sleep 30
    assert.equal textarea.value, "From Attr"
    assert.equal field.value, "From Attr"

    form.remove()

    grid = document.createElement "div"
    grid.style.display = "grid"
    grid.style.gridTemplateColumns = "1fr 1fr"
    grid.innerHTML = """
      <form-field name="prose" type="prose" label="Prose" input>
        <textarea slot="input"></textarea>
      </form-field>
    """
    document.body.appendChild grid
    await sleep 30
    proseField = grid.querySelector "form-field"
    computed = getComputedStyle proseField
    assert.equal computed.gridColumnStart, "1"
    assert.equal computed.gridColumnEnd, "-1"
    grid.remove()

slottedSelectTests = ->
  label =
    "slotted select syncs default option, FormData, validity, & change"
  test label, ->
    { form, field } = await mountInForm """
      <form-field name="status" label="Status" required input>
        <select slot="input">
          <option value="">Choose</option>
          <option value="draft" selected>Draft</option>
          <option value="published">Published</option>
        </select>
      </form-field>
    """

    select = field.querySelector "select"
    assert.equal field.value, "draft"
    assert.equal (( new FormData form ).get "status" ), "draft"
    assert.equal field.checkValidity(), true

    changes = []
    field.addEventListener "change", ( event ) ->
      changes.push event.detail
    select.value = "published"
    select.dispatchEvent new Event "change", bubbles: true
    await sleep 20

    assert.equal field.value, "published"
    assert.equal (( new FormData form ).get "status" ), "published"
    assert.equal field.checkValidity(), true
    assert.equal changes.length, 1
    assert.equal changes[ 0 ]?.detail, field

    select.value = ""
    select.dispatchEvent new Event "change", bubbles: true
    await sleep 20
    assert.equal field.value, ""
    assert.equal field.checkValidity(), false
    assert.equal field.validity.valueMissing, true

    form.remove()

upgradeOrderAndCleanupTests = ->
  label =
    "upgrade-order independence, dynamic input toggle, & listener cleanup"
  test label, ->
    # 1. Pre-populated Light DOM before attaching to document.body
    wrapper = document.createElement "div"
    wrapper.innerHTML = """
      <form-field name="pre" label="Pre" input required>
        <textarea slot="input">Pre-populated</textarea>
        <div slot="hint">Pre hint</div>
      </form-field>
    """
    document.body.appendChild wrapper
    await sleep 40
    preField = wrapper.querySelector "form-field"
    assert.equal preField.value, "Pre-populated"
    assert.equal preField.checkValidity(), true
    assert ( preField.shadowRoot.querySelector "#hint" )?,
      "pre-populated hint renders"
    hintBtn = preField.shadowRoot.querySelector "button[popovertarget='hint']"
    assert ( hintBtn? ),
      "pre-populated hint button renders"
    wrapper.remove()

    # 2. Empty connect followed by late appendChild (slotchange + observer)
    late = document.createElement "form-field"
    late.setAttribute "name", "late"
    late.setAttribute "label", "Late"
    late.setAttribute "input", ""
    document.body.appendChild late
    await sleep 40
    assert !( late.shadowRoot.querySelector "#hint" )?, "no hint initially"

    lateTextarea = document.createElement "textarea"
    lateTextarea.slot = "input"
    lateTextarea.required = true
    lateHint = document.createElement "div"
    lateHint.slot = "hint"
    lateHint.innerHTML = "<em>Rich</em> hint"
    late.appendChild lateTextarea
    late.appendChild lateHint
    await sleep 40

    assert ( late.shadowRoot.querySelector "#hint" )?,
      "late hint projects via slotchange"
    assert ( late.shadowRoot.querySelector "button[popovertarget='hint']" )?,
      "late hint button renders"
    assert.equal late.checkValidity(), false
    assert.equal late.validity.valueMissing, true
    late.remove()

    # 3. Dynamic input attribute toggle and slot replacement listener cleanup
    dyn = document.createElement "form-field"
    dyn.setAttribute "name", "dyn"
    dyn.setAttribute "label", "Dyn"
    dyn.setAttribute "value", "alpha"
    document.body.appendChild dyn
    await sleep 40
    assert ( dyn.shadowRoot.querySelector "input" )?,
      "starts with internal input"
    assert.equal dyn.value, "alpha"

    dynSelect = document.createElement "select"
    dynSelect.slot = "input"
    dynSelect.innerHTML = """
      <option value="alpha">Alpha</option>
      <option value="beta">Beta</option>
    """
    dyn.setAttribute "input", ""
    dyn.appendChild dynSelect
    await sleep 40
    assert !( dyn.shadowRoot.querySelector "input" )?,
      "switches to slotted select"
    assert ( dyn.shadowRoot.querySelector "slot[name='input']" )?
    assert.equal dyn.value, "alpha"

    dynSelect.value = "beta"
    dynSelect.dispatchEvent new Event "change", bubbles: true
    await sleep 20
    assert.equal dyn.value, "beta"

    replacement = document.createElement "textarea"
    replacement.slot = "input"
    replacement.value = "Gamma"
    dynSelect.replaceWith replacement
    await sleep 40
    assert.equal dyn.value, "Gamma"

    staleChanges = 0
    hostChangeDetails = []
    dyn.addEventListener "change", ( event ) ->
      if event.detail?.detail == dyn
        hostChangeDetails.push event.detail.detail
      else
        staleChanges += 1
    dynSelect.value = "alpha"
    dynSelect.dispatchEvent new Event "change", bubbles: true
    await sleep 20
    assert.equal staleChanges, 0
    assert.equal hostChangeDetails.length, 0
    assert.equal dyn.value, "Gamma"

    # Disconnect and reconnect preserves clean rebinding
    dyn.remove()
    await sleep 20
    replacement.value = "While disconnected"
    replacement.dispatchEvent new Event "change", bubbles: true
    await sleep 20
    assert.equal dyn.value, "Gamma"
    assert.equal hostChangeDetails.length, 0

    document.body.appendChild dyn
    await sleep 40
    replacement.value = "Reconnected"
    replacement.dispatchEvent new Event "change", bubbles: true
    await sleep 20
    assert.equal dyn.value, "Reconnected"
    assert.equal hostChangeDetails.length, 1
    assert.equal hostChangeDetails[ 0 ], dyn

    # Removing slotted child and input attribute restores internal input
    replacement.remove()
    dyn.removeAttribute "input"
    await sleep 40
    assert ( dyn.shadowRoot.querySelector "input" )?, "restores internal input"
    dyn.remove()

popoverHintTests = ->
  test "slotted hint projection, named-icon, and popover toggle", ->
    { form, field } = await mountInForm """
      <form-field name="bio" label="Bio" input>
        <textarea slot="input"></textarea>
        <div slot="hint">Use <strong>Markdown</strong> syntax.</div>
      </form-field>
    """

    hint = field.shadowRoot.querySelector "#hint"
    button = field.shadowRoot.querySelector "button[popovertarget='hint']"
    hintSlot = field.shadowRoot.querySelector "slot[name='hint']"
    icon = button?.querySelector "named-icon[name='information']"

    assert ( hint? ), "renders #hint popover"
    assert (( hint.getAttribute "popover" ) in [ "hint", "auto" ]),
      "hint popover uses hint or auto fallback"
    assert ( button? ), "renders popover trigger button"
    assert.equal ( button.getAttribute "aria-label" ), "Hint"
    assert ( hintSlot? ), "renders slot[name='hint']"
    assert.equal hintSlot.assignedNodes().length, 1
    assert ( icon? ), "renders named-icon[name='information']"
    await sleep 30
    assert ( icon.shadowRoot?.querySelector "i.ri-information-line" )?,
      "named-icon renders ri-information-line"

    assert.equal ( hint.matches ":popover-open" ), false
    button.click()
    await sleep 20
    assert.equal ( hint.matches ":popover-open" ), true
    button.click()
    await sleep 20
    assert.equal ( hint.matches ":popover-open" ), false

    ( field.querySelector "[slot='hint']" ).remove()
    await sleep 40
    assert !( field.shadowRoot.querySelector "#hint" )?,
      "removing slotted hint removes #hint"
    assert !( field.shadowRoot.querySelector "button[popovertarget='hint']" )?,
      "removing slotted hint removes hint button"

    form.remove()

formResetAndFieldsetDisabledTests = ->
  label =
    "form.reset() and fieldset disabled sync ElementInternals & controls"
  test label, ->
    form = document.createElement "form"
    form.innerHTML = """
      <fieldset id="fs">
        <form-field
          id="r-internal"
          name="email"
          label="Email"
          value="init@example.org"
          required
        ></form-field>
        <form-field id="r-internal-empty" name="note" label="Note"></form-field>
        <form-field id="r-textarea" name="body" label="Body" input required>
          <textarea slot="input">DefSlot</textarea>
        </form-field>
        <form-field id="r-select" name="status" label="Status" input>
          <select slot="input">
            <option value="draft" selected>Draft</option>
            <option value="published">Published</option>
          </select>
        </form-field>
        <form-field
          id="r-locked"
          name="locked"
          label="Locked"
          value="keep"
          disabled
        ></form-field>
      </fieldset>
    """
    document.body.appendChild form
    await sleep 40

    ids = [
      "#fs", "#r-internal", "#r-internal-empty",
      "#r-textarea", "#r-select", "#r-locked"
    ]
    [ fs, rInt, rEmpty, rTa, rSel, rLocked ] =
      for id in ids
        form.querySelector id
    intInput = rInt.shadowRoot.querySelector "input"
    emptyInput = rEmpty.shadowRoot.querySelector "input"
    slottedTa = rTa.querySelector "textarea"
    slottedSel = rSel.querySelector "select"
    lockedInput = rLocked.shadowRoot.querySelector "input"

    intInput.value = "edited@example.org"
    emit intInput, "input"
    emptyInput.value = "Typed"
    emit emptyInput, "input"
    slottedTa.value = ""
    emit slottedTa, "input"
    slottedSel.value = "published"
    emit slottedSel, "change"
    await sleep 30

    assert.equal rTa.checkValidity(), false
    form.reset()
    await sleep 40

    data = new FormData form
    assert.deepEqual [ intInput.value, rInt.value, ( data.get "email" )],
      [ "init@example.org", "init@example.org", "init@example.org" ]
    assert.deepEqual [ emptyInput.value, rEmpty.value ], [ "", "" ]
    actualTa = [
      slottedTa.value
      rTa.value
      data.get "body"
      rTa.checkValidity()
    ]
    assert.deepEqual actualTa, [ "DefSlot", "DefSlot", "DefSlot", true ]
    assert.deepEqual [ slottedSel.value, rSel.value, ( data.get "status" )],
      [ "draft", "draft", "draft" ]

    fs.disabled = true
    await sleep 40
    for [ host, ctrl ] in [[ rInt, intInput ], [ rTa, slottedTa ]]
      assert.equal ( host.matches ":disabled" ), true
      assert.equal ( host.hasAttribute "disabled" ), false
      assert.equal ctrl.disabled, true
    assert.equal lockedInput.disabled, true

    fs.disabled = false
    await sleep 40
    for [ host, ctrl ] in [[ rInt, intInput ], [ rTa, slottedTa ]]
      assert.equal ( host.matches ":disabled" ), false
      assert.equal ( host.hasAttribute "disabled" ), false
      assert.equal ctrl.disabled, false
    assert.equal ( rLocked.hasAttribute "disabled" ), true
    assert.equal lockedInput.disabled, true
    form.remove()

wrappedSlotMutationTests = ->
  label =
    "wrapped [slot='input'] supports late child mount & replacement"
  test label, ->
    { form, field } = await mountInForm """
      <form-field name="wrapped" label="Wrapped" input>
        <div slot="input"></div>
      </form-field>
    """
    wrapper = field.querySelector "[slot='input']"
    lateTa = document.createElement "textarea"
    lateTa.value = "LateInner"
    wrapper.appendChild lateTa
    await sleep 40
    assert.deepEqual [ field.value, (( new FormData form ).get "wrapped" )],
      [ "LateInner", "LateInner" ]

    swappedTa = document.createElement "textarea"
    swappedTa.value = "SwappedInner"
    lateTa.replaceWith swappedTa
    await sleep 40
    assert.deepEqual [ field.value, (( new FormData form ).get "wrapped" )],
      [ "SwappedInner", "SwappedInner" ]

    lateTa.value = "Stale"
    emit lateTa, "change"
    await sleep 20
    assert.equal field.value, "SwappedInner"
    form.remove()

checkboxAndRadioGroupTests = ->
  label =
    "slotted checkbox removal preserves 'on' and radio groups sync"
  test label, ->
    { form, field: cbField } = await mountInForm """
      <form-field name="agree" label="Agree" input required>
        <input slot="input" type="checkbox" checked>
      </form-field>
    """
    cb = cbField.querySelector "input[type='checkbox']"
    actualCb = [
      cbField.value
      ( new FormData form ).get "agree"
      cbField.checkValidity()
    ]
    assert.deepEqual actualCb, [ "on", "on", true ]

    cbField.setAttribute "value", "custom"
    await sleep 30
    actualCustom = [
      cb.value
      cbField.value
      ( new FormData form ).get "agree"
    ]
    assert.deepEqual actualCustom, [ "custom", "custom", "custom" ]

    cbField.removeAttribute "value"
    await sleep 30
    actualRemoved = [
      cb.hasAttribute "value"
      cb.value
      cbField.value
      ( new FormData form ).get "agree"
    ]
    assert.deepEqual actualRemoved, [ false, "on", "on", "on" ]

    cb.checked = false
    emit cb, "change"
    await sleep 20
    actualUnchecked = [
      cbField.value
      ( new FormData form ).get "agree"
      cbField.checkValidity()
      cbField.validity.valueMissing
    ]
    assert.deepEqual actualUnchecked, [ null, null, false, true ]
    form.remove()

    { form: rForm, field: rField } = await mountInForm """
      <form-field name="tier" label="Tier" required input>
        <div slot="input">
          <label>
            <input type="radio" name="tier-choice" value="free"> Free
          </label>
          <label><input type="radio" name="tier-choice" value="pro"> Pro</label>
          <label>
            <input type="radio" name="tier-choice" value="team"> Team
          </label>
        </div>
      </form-field>
    """
    radios = Array.from ( rForm.querySelectorAll "input[type='radio']" )
    actualRadios = [
      rField.value
      ( new FormData rForm ).get "tier"
      rField.checkValidity()
      rField.validity.valueMissing
    ]
    assert.deepEqual actualRadios, [ null, null, false, true ]

    changes = []
    rField.addEventListener "change", ( event ) -> changes.push event.detail
    radios[ 1 ].checked = true
    emit radios[ 1 ], "change"
    await sleep 20
    actualChecked = [
      rField.value
      ( new FormData rForm ).get "tier"
      rField.checkValidity()
      changes.length
      changes[ 0 ]?.detail
    ]
    assert.deepEqual actualChecked, [ "pro", "pro", true, 1, rField ]

    radios[ 2 ].checked = true
    emit radios[ 2 ], "input"
    await sleep 20
    assert.deepEqual [ rField.value, (( new FormData rForm ).get "tier" )],
      [ "team", "team" ]

    rForm.reset()
    await sleep 30
    actualReset = [
      rField.value
      ( new FormData rForm ).get "tier"
      rField.checkValidity()
    ]
    assert.deepEqual actualReset, [ null, null, false ]
    rForm.remove()

disabledValidityClearingTests = ->
  label =
    "disabled host, fieldset, and control clear validity and restore on enable"
  test label, ->
    form = document.createElement "form"
    form.innerHTML = """
      <fieldset id="d-fieldset">
        <form-field
          id="d-attr"
          name="title"
          label="Title"
          required
          disabled
          value=""
        ></form-field>
        <form-field
          id="d-slot"
          name="body"
          label="Body"
          input
          required
          disabled
        >
          <textarea slot="input"></textarea>
        </form-field>
        <form-field id="d-ctrl" name="slug" label="Slug" input required>
          <input slot="input" required disabled value="">
        </form-field>
        <form-field
          id="d-fs"
          name="summary"
          label="Summary"
          required
          value=""
        ></form-field>
      </fieldset>
    """
    document.body.appendChild form
    await sleep 40

    fieldset = form.querySelector "#d-fieldset"
    dAttr = form.querySelector "#d-attr"
    dSlot = form.querySelector "#d-slot"
    dCtrl = form.querySelector "#d-ctrl"
    dFs = form.querySelector "#d-fs"

    assert.deepEqual [ dAttr.checkValidity(), dAttr.validity.valueMissing ],
      [ true, false ]
    assert.deepEqual [ dSlot.checkValidity(), dSlot.validity.valueMissing ],
      [ true, false ]
    assert.deepEqual [ dCtrl.checkValidity(), dCtrl.validity.valueMissing ],
      [ true, false ]
    assert.deepEqual [ dFs.checkValidity(), dFs.validity.valueMissing ],
      [ false, true ]
    assert.equal form.checkValidity(), false

    dAttr.setValidity { valueMissing: true }, "Required"
    assert.deepEqual [ dAttr.checkValidity(), dAttr.validity.valueMissing ],
      [ true, false ]

    fieldset.disabled = true
    await sleep 40
    assert.deepEqual [ dFs.checkValidity(), dFs.validity.valueMissing ],
      [ true, false ]
    assert.equal form.checkValidity(), true

    dFs.setValidity { valueMissing: true }, "Required while fieldset disabled"
    assert.deepEqual [ dFs.checkValidity(), dFs.validity.valueMissing ],
      [ true, false ]

    fieldset.disabled = false
    await sleep 40
    assert.deepEqual [ dFs.checkValidity(), dFs.validity.valueMissing ],
      [ false, true ]
    assert.equal dAttr.checkValidity(), true
    assert.equal dSlot.checkValidity(), true
    assert.equal dCtrl.checkValidity(), true

    dAttr.removeAttribute "disabled"
    dSlot.removeAttribute "disabled"
    await sleep 40
    assert.deepEqual [ dAttr.checkValidity(), dAttr.validity.valueMissing ],
      [ false, true ]
    assert.deepEqual [ dSlot.checkValidity(), dSlot.validity.valueMissing ],
      [ false, true ]

    form.remove()

export default ->
  test "form-field", [
    internalInputTests()
    slottedTextareaTests()
    slottedSelectTests()
    upgradeOrderAndCleanupTests()
    popoverHintTests()
    formResetAndFieldsetDisabledTests()
    wrappedSlotMutationTests()
    checkboxAndRadioGroupTests()
    disabledValidityClearingTests()
  ]
