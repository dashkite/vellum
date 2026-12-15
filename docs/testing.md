# Vellum Testing

Vellum executes zero-mock static purity checks and real headless Chromium tests via `@dashkite/genie`, `@dashkite/genie-atlas`, `@dashkite/mimic`, and `@dashkite/amen`.

## Running Lint and Tests

Run Dust Bunny and CoffeeLint diagnostics before running the test suite:

```sh
cd vellum && npx genie lint
cd vellum && pnpm test
```

Running `pnpm test` automatically invokes `genie build` (`coffee:build`, `pug:build`, `stylus:build`, and `atlas:generate`) as a prerequisite; never run `pnpm build` prior to `pnpm test`.

## Suite Architecture

- **`test/purity.coffee`**: Node-side verification scanning all compiled files under `./build/browser/src/**/*.js` for `node:*` imports, `Buffer` references, CommonJS `require(` / `module.exports` leaks (outside Pug's generated `pug_rethrow` debug wrapper), and dangling relative imports, plus verifying that `@dashkite/genie-atlas` resolves the browser ESM import map cleanly.
- **`test/client/form-field.coffee` & `test/client/index.coffee`**: Real Chromium browser tests exercising internal `<input>`, slotted `<textarea slot="input">`, slotted `<select slot="input">`, `FormData` submission, `ElementInternals` validity (`checkValidity()`, `validity.valueMissing`), non-clobbering on `error` updates, empty `hint=""`/`error=""` guards, upgrade-order independence, dynamic `input` attribute toggles, `AbortController` listener cleanup on slot replacement and disconnect, `form.reset()`, `<fieldset disabled>`, wrapped `[slot="input"]` late child mounts/replacements, slotted checkbox `value` removal preserving `"on"`, wrapped multi-radio groups, CSS Grid `grid-column: 1 / -1` on `type="prose"`, Light-DOM `<div slot="hint">` projection, `<named-icon name="information">`, and `<status-bar>` composition.
- **`test/client/before-define.coffee` & `test/client/before-define.pug`**: Real Chromium DOM-before-define page test (`/test/client/before-define.html`) verifying pre-connected `<form-field>`, `<form-autocomplete>`, `<named-icon>`, `<status-bar>`, `<message-bar>`, and `<status-indicator>` elements upgrade cleanly when `@dashkite/vellum` is imported after HTML parsing.
- **`test/index.coffee`**: Uses the `@dashkite/genie-atlas` local workspace module server (`process.env.ATLAS_URL`), runs both `/__runner?entry=/test/client/index.js` and `/test/client/before-define.html` unbundled in headless Chromium via `@dashkite/mimic`, asserts zero console or page errors, and executes real pointer `Mimic.click` interactions against `button[popovertarget="hint"]` inside `#mimic-popover-field` and `#pre-textarea` shadow roots to verify `:popover-open` toggling.
