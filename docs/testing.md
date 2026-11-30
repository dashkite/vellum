# Vellum Testing

Vellum executes zero-mock static purity checks and real headless Chromium tests via `@dashkite/genie`, `esbuild`, `@dashkite/mimic`, and `@dashkite/amen`.

## Running Lint and Tests

Run Dust Bunny and CoffeeLint diagnostics before running the test suite:

```sh
cd vellum && npx genie lint
cd vellum && pnpm test
```

Running `pnpm test` automatically invokes `genie build` (`coffee:build`, `pug:build`, `stylus:build`, and `atlas:generate`) as a prerequisite; never run `pnpm build` prior to `pnpm test`.

## Suite Architecture

- **`test/purity.coffee`**: Node-side verification scanning all compiled files under `./build/browser/src/**/*.js` for `node:*` imports, `Buffer` references, CommonJS `require(` / `module.exports` leaks (outside Pug's generated `pug_rethrow` debug wrapper), and dangling relative imports, plus bundling `./build/browser/src/index.js` as browser ESM via `esbuild`.
- **`test/client/form-field.coffee` & `test/client/index.coffee`**: Real Chromium browser tests exercising internal `<input>`, slotted `<textarea slot="input">`, slotted `<select slot="input">`, `FormData` submission, `ElementInternals` validity (`checkValidity()`, `validity.valueMissing`), non-clobbering on `error` updates, empty `hint=""`/`error=""` guards, upgrade-order independence, dynamic `input` attribute toggles, `AbortController` listener cleanup on slot replacement and disconnect, `form.reset()`, `<fieldset disabled>`, wrapped `[slot="input"]` late child mounts/replacements, slotted checkbox `value` removal preserving `"on"`, wrapped multi-radio groups, CSS Grid `grid-column: 1 / -1` on `type="prose"`, Light-DOM `<div slot="hint">` projection, `<named-icon name="information">`, and `<status-bar>` composition.
- **`test/client/before-define.coffee`**: Real Chromium DOM-before-define page test (`/before-define.html`) verifying pre-connected `<form-field>`, `<form-autocomplete>`, `<named-icon>`, `<status-bar>`, `<message-bar>`, and `<status-indicator>` elements upgrade cleanly when `@dashkite/vellum` is imported after HTML parsing.
- **`test/index.coffee`**: Serves the `esbuild`-bundled browser suites over Express, runs both `/` and `/before-define.html` in headless Chromium via `@dashkite/mimic`, asserts zero console or page errors, and executes real pointer `Mimic.click` interactions against `button[popovertarget="hint"]` inside `#mimic-popover-field` and `#pre-textarea` shadow roots to verify `:popover-open` toggling.
