# AGENTS.md - ai-erp-showcase

The single instruction file of this repository.

## What this is

Business apps for simulated ERP, written in ABAP with
[abap2UI5](https://github.com/abap2UI5/abap2UI5): one package per module, every
app reaches the system only through
[business-api](https://github.com/abap-util/business-api) and
[technical-api](https://github.com/abap-util/technical-api). No classic GUI, no
file access on the server.

**Status:** nothing has run on an ABAP system. Everything is checked with lint,
unit tests and runs on a test backend without the system (the ABAP transpiled to
JavaScript). Keep saying so in the documents until a system has confirmed it.

## Where to read

Start with README.md and docs/control-coverage.md. The module READMEs list the apps. See vendor/README.md for the embedded sources.

Everything is English: documents, code, comments, texts on the screen, test
data, commit messages and pull requests (see the rule "English only").

## Layout

```
src/01 cloud-ewm   02 cloud-sd   03 cloud-im   04 cloud-mm   05 cloud-wm
src/06 cloud-pp    07 cloud-pm   08 cloud-qm   09 cloud-co
src/99 util        99/02 start page and app catalogue, 99/03 the scanner app
                   of mobile-sdk with the hosts of the modules, 99/04 menu, 99/05 serial numbers
                   of the postings
src/98 embedded runtime sources. See vendor/README.md for revisions and licenses.
docs/              demo walkthrough and control inventory
tools/             deps.mjs (the one list of dependencies and the versions),
                   unit.mjs (unit tests), static.mjs (static site), backend.mjs and
                   shots.cjs (see "Run it")
```

Names: `zcerp_<type>_<module>_...`, module = `ewm sd im mm wm pp pm qm co 99`,
at most 30 characters; tables `zcerp_<module>_...`. `abaplint.jsonc` enforces
the pattern.

## Rules

- **Only abap2UI5, its addons, technical-api, business-api, abap-pdf and
  mobile-sdk.** The project is built on [abap2UI5](https://github.com/abap2UI5/abap2UI5) and the addons
  of [abap2UI5-addons](https://github.com/abap2UI5-addons) and on nothing
  else; PDF output comes from [abap-pdf](https://github.com/abap-util/abap-pdf),
  the scanner app and its core - the app and its screens, scan engine, flow
  controller, steps, profiles, customer exit, posting log, `z2ui5_*_mob_*` -
  from the embedded mobile-sdk.
  A technical interface of the system (HTTP, files, conversions, dynamic
  programming, texts) is called only through technical-api, a business
  interface (BAPIs, function modules, tables and classes of the system) only through
  business-api. No `CALL FUNCTION`, no SQL on a table of the system and no class of
  the system in this repository - what the ABAP language itself needs
  (`cx_static_check`, `if_serializable_object`, `cl_abap_unit_assert`) is the
  exception. The embedded APIs and scanner in src/98 are upstream runtime sources.
  Keep their notices in vendor/. Only use business-api mocks.
- **An app never calls the system or business-api itself.** It talks to its source
  interface. The embedded factory always creates mocks. Desktop apps inherit
  from `zcerp_cl_99_app` and implement `app_main( )`. Read initial values with
  `sample( )` and `sample_rows( )`. Use `url_start( )` for navigation.
  The desktop and scanner entry points control when to reset shared data.
  Never introduce a backend switch. A table of an app's own (settings, logs,
  rows beside the business objects) is read and written through
  `zabaputil_cl_bus_factory=>ca_table( )`, never with SELECT, INSERT or
  COMMIT of its own. The source registers the initial rows of each table
  for the mock with `zabaputil_cl_bus_mock=>table_sample_set( )` (or
  `table_sample_lazy( )` with `zabaputil_if_bus_ca_table_smp`, for rows made
  from the user or the date) before every call; business-api knows no
  table of ours. The same holds for everything else a sample needs: the
  label, the warehouse and the hints of a mobile host come from the mock
  (`sample_label`, the user parameters, `sample_hints`), attachments from
  `ca_attach`, the ping of a destination from `ca_dest`, roles and
  authorizations from `ca_user`, the application log from `ca_log`, the
  packaging materials of a work center from `ewm_cust`, a photo from
  `sample_start`. A log is always written. A process of the scanner app implements
  `z2ui5_if_mob_process` and has a backend interface instead.
- **One catalogue of apps.** Register apps in `zcerp_cl_99_app_catalog` (`src/99/02`) and update the module README.
- **Keep system access behind the APIs.** Maintain reusable features upstream and update the embedded subsets in src/98. Keep every business service simulated.
- **No own helper methods.** Message texts, a component by name, keys with or
  without leading zeros, numbers typed by a user, quantities as text, German
  numbers (`conv_number_to_string` with `sep_decimal`), GS1 measures
  (`barcode_gs1_get_number`), lists typed by a user (`c_split_any`), the one
  class of an interface (`rtti_create_by_intf`), the worst message type
  (`msg_get_type_worst`): all in `zabaputil_cl_util_util_context`
  (technical-api). A helper that is missing there goes there by pull
  request; a read that is missing in business-api goes there (one call for
  many products, `read_products`, not one per product).
- **UI building blocks from ui-toolkit**
  ([abap2UI5-addons/ui-toolkit](https://github.com/abap2UI5-addons/ui-toolkit)):
  popups (`z2ui5_cl_utk_pop_*` - a confirmation before every cancellation and
  deletion), tables with layout variants (`z2ui5_cl_utk_layo_*`),
  select-options (`z2ui5_cl_utk_var_*`). No dialog of its own in an app; what
  ui-toolkit lacks is added there.
- Settings are sample data only. Do not add system maintenance actions.
- **Anonymous examples only.** Use synthetic IDs for people, organizations and carriers. Exclude customer namespaces, internal catalogs and private references. Preserve licenses and attribution.
- **Only what UI5 1.71 has** - controls, properties, icons (the abap2UI5
  linter checks it).
- abapGit format: XML with UTF-8 BOM, LF, a final newline. A new package has
  a `package.devc.xml` like its neighbour.
- **Only elementary ABAP types and types of the dependencies.** A variable is
  typed with `c`, `n`, `d`, `t`, `p`, `i`, `string` and the like, with an own
  type, or with a public type of abap2UI5, an addon, technical-api,
  business-api, abap-pdf or mobile-sdk - never with a table, structure or data element of
  the system. What business-api returns is declared with the public type of its
  interface (`zabaputil_if_bus_mm_mat=>ty_t_makt`), a range with
  `zabaputil_cl_util_util_context=>ty_t_range`, messages with
  `zabaputil_cl_util_util_context=>ty_t_bapiret`; what a BAPI takes is a
  private structure with the fields the class fills, named like the system
  fields. `abaplint-cloud.jsonc` checks it: `unknown_types` holds for every
  file, without exceptions.
- **English only.** Every text in this repository is English and nothing
  else: the documents (`README.md`, `docs/`, the READMEs of the modules),
  code, comments and ABAP Doc, every text on the screen (titles, labels,
  placeholders, buttons, messages, tooltips, the app catalogue), texts the
  apps write into the system (log entries, long texts, PDF forms), sample and
  test data, unit tests, screenshots, commit messages and the title and body
  of a pull request. No German word, no umlaut. A text a dependency or the
  system returns (business-api, a product text) is shown as it comes.
- **Pull requests** have the title `Update` and a neutral body - no origin, no
  customer, no project. Create one only when asked.

## Verify

```bash
npm ci
npm run check       # abaplint (Standard and ABAP Cloud) and the abap2UI5 linter - 0 findings
npm run test:unit   # the unit tests, transpiled - 0 failing; a group of packages
                    # (npm run test:unit -- ewm-mobile, see UNIT_GROUPS in tools/unit.mjs)
                    # or package folders (npm run test:unit -- 01/02 99/03)
npm run build:static  # the apps as a static site on the sample data (../site)
```

`.github/workflows/check.yaml` runs the same on every pull request and on
`main`. No dependency token is required. Build the site with `npm run build:static`.

What the tools take along from the dependencies is listed once, in
`tools/deps.mjs`: the unit tests and the static site stage the same objects
(the static site adds the bundle of the custom controls), and two files of
the same name stop both. The versions are pinned there as well: the MCP
server (`MCP_SERVER`, the same in `.mcp.json`) and the framework
`@abap2ui5/node-runtime`, which is the release named as `branch` of the
abap2UI5 dependency in `abaplint.jsonc` and `abaplint-cloud.jsonc` - lint,
unit tests, static site and backend run on one framework. A new release is
changed in these places together; the tools stop when they differ. The
other dependencies come from `main`.

Unit tests cover what calculates or decides, against the mock of
business-api: a class that calls an object of
business-api that is behind an interface (`zabaputil_cl_bus_factory=>ewm_pi( )`)
is tested as it is, after
`zabaputil_cl_bus_mock=>reset( )` (see `zcerp_cl_ewm_mob_pi_backend`).
A method business-api does not mock yet answers "is not mocked" - mock it
there first (business-api, its `AGENTS.md`).

## Run it - without an application server

The simplest way: `npm run build:static` builds every app with all its
dependencies into one static site (`../site`, or the folder given); serve
the folder with any static server and open it in a browser - it starts with
`source=demo`. What follows is the way through the MCP server, for a run
with a backend process (a debugger, the tools of the server).

`@abap2ui5/mcp-server` transpiles the classes and serves the apps on
`http://localhost:3000`. `tools/backend.mjs` is a small client for it:

```bash
node tools/backend.mjs <folder> '[["list",{}]]'          # the tools of the server and their parameters
node tools/backend.mjs <folder> '[["deploy_folder",{"path":"<folder>","lint":false}],["build_backend",{}],["backend",{"action":"start"}],["exec",{"cmd":"node tools/shots.cjs docs"}]]'
```

What a run needs, learned the hard way:

- `<folder>` is one flat folder with **all** sources: `src/` of this
  repository, of [custom-controls](https://github.com/abap2UI5-addons/custom-controls)
  (the scanner app, the resources plan and the signature use it) - `src/`
  **and** `src/01/`, where the bundle classes lie; without them a control's
  script answers 404 and the app ends with "App Terminated" -, the
  `zabapdoc_*_adoc_pdf*` classes of abap-pdf and ui-toolkit. Embedded dependencies are already part of src/.
  The server resolves no dependencies by itself; `lint:false` because the
  folder is not this repository's lint scope.
- `deploy_folder` only copies: without `build_backend` after it the backend
  keeps serving the classes of the last build, and a changed catalogue or a
  new app does not show.
- A screen that fails in UI5 (an `ObjectStatus` bound to an empty `state`,
  say) does not show in the server's own run of an app - open the app in a
  browser (Playwright) before calling it done.
- The backend lives as long as the client: whatever needs it (a screenshot, a
  request) runs as an `exec` step of the same call.
- Start an app with `?app_start=<class>&source=demo`; the scanner app is
  `zcerp_cl_99_mob_app` with a tile per module (`&area=WM` opens one at once,
  `&process=<id>` one process).
- `tools/shots.cjs <dir>` takes the screenshots of the start page and of every
  module page (Playwright, `require("playwright")`). Check screenshots for identifying details before publishing.
- The call names (`deploy_folder`, `backend`) are those of the server version
  used when this was written; `list` shows the current ones.
