# AGENTS.md — rap-runtime

Single source of truth for agents working on the **abap2UI5 rap-runtime**
addon — Fiori-Elements-style floorplans (List Report, Object Page, Worklist,
Value Help, Overview Page, Action Dialog) generated at runtime from CDS
views and their UI annotations, rendered with abap2UI5.

> This entire project is in **English** — code, comments, commit messages,
> PRs, documentation.

## What is where

| Object | Role |
| --- | --- |
| `z2ui5_cl_rap_floorplan` | superclass of every floorplan: reading, filter/search, input controls, value help, writing, texts, extension calls |
| `z2ui5_cl_rap_list_report`, `_worklist` and `_tree` (subclasses of it), `_object_page`, `_overview_page`, `_value_help`, `_action_dialog` | the floorplans - each an abap2UI5 app |
| `z2ui5_cl_rap_fcl`, `z2ui5_cl_rap_fcl_client` | the flexible column layout: a host app that calls the floorplans with a client of its own and puts their views into the columns of one view (README, "Flexible Column Layout") - the client implements every method of the pinned core's `z2ui5_if_client` |
| `z2ui5_cl_rap_util` | the metadata: RTTI, DDIC keys/texts, annotations (`read_entity`, `apply_annotations`), the associations of the DDL source (`read_associations`, `parse_ddl_associations`), the filter/search syntax, CSV/UTF-8/Base64/URL helpers - no UI, needs no other class of the addon but `z2ui5_cl_rap_platform`, unit-tested |
| `z2ui5_cl_rap_platform` | everything ABAP Cloud does not release, and nothing else: the annotation service calls, the DDIC field list and fixed values, DDDDLSRC, DD02L, `S_TABU_NAM`, `ENQUEUE_E_TABLE` - the on-premise version in `src/`, the cloud version (same public section, nothing behind it) in `cloud/` |
| `cloud/` | the files the branch `cloud` carries in place of the ones of the same name in `src/` (`cloud/README.md`) |
| `z2ui5_cl_rap_anno_xco` | the annotation reader for ABAP Cloud: the released XCO API (`XCO_CP_CDS`, `XCO_CP_ABAP_DICTIONARY`) - the annotations of an entity and its fields, its associations written as DDL for the parser, domain fixed values; named by a literal in `z2ui5_cl_rap_util` and called dynamically, not in `npm run unit` |
| `z2ui5_cl_rap_eml` | the RAP write path - the only class with EML abaplint parses |
| `z2ui5_cl_rap_eml_perm`, `_read`, `_key` | one dynamic EML statement each (`GET PERMISSIONS OPERATIONS`, `READ ENTITIES OPERATIONS`, `CONVERT KEY`) - `_read` and `_key` in `global.noIssues`, called dynamically from `z2ui5_cl_rap_eml`, syntax verified on an ABAP Cloud system (2026-11-17) |
| `z2ui5_cl_rap_query` | the read path of custom entities - the only class implementing the `IF_RAP_QUERY_*` interfaces (the request and response a query provider is called with); not in `npm run unit`, reached only behind `query_available( )` |
| `z2ui5_if_rap_ext` | the extension points (`set_extension( )`) |
| `z2ui5_cl_rap_start` | opens a floorplan from a URL (deep links) - opens nothing unless a subclass allows the entity |
| `z2ui5_cl_rap_variant`, table `z2ui5_t_31` | the views a user saves of a list, reached by table name only |
| `z2ui5_cl_rap_test`, `z2ui5_cl_rap_test_start`, `z2ui5_dd_rap_test_*` | the demo app, its deep links and its abstract entities |
| `scripts/` | `core-pin.mjs` (the core release abaplint checks against), `unit.mjs` (the transpiled unit run), `cloud.mjs` (builds and checks the branch `cloud` in `build/cloud`) |
| `ROADMAP.md` | what is done and what is open |
| `docs/system-test.md` | what to click through in a system - the part no gate can show |

## Build & verify

Three automated gates, all running offline against cloned dependencies (no
SAP system needed):

```bash
npm ci                          # @abaplint/cli, the transpiler, @abap2ui5/linter
                                # and its render runtime, from the lockfile
npm run lint                    # abaplint - expect 0 issues
npm run lint:cloud              # builds the branch cloud (scripts/cloud.mjs, 0
                                # findings), then abaplint on it: ABAP Cloud language
                                # version, released API set (abaplint-cloud.jsonc) - 0 issues
npm run unit                    # ABAP Unit tests that need no system, transpiled
npm run rename                  # the namespace rename, 9 characters (clones abap2UI5)
npx abap2ui5lint                # views: metadata + headless render
npx abap2ui5lint --no-render    # fast loop, no browser
```

`npm run check` runs all three (abaplint in both configurations), exactly
as CI does.

- `scripts/cloud.mjs` writes `build/cloud` - `src/` with the files of
  `cloud/` in place and `.abapgit.xml` - and fails when a file in
  `cloud/` replaces nothing, when a replaced class's PUBLIC SECTION differs
  from its on-premise version, or when ABAP code or a DDL source in the
  build names an on-premise object of its `FORBIDDEN` list outside a
  comment. That last check is what abaplint cannot do: the ABAP Cloud
  syntax check in a system reports a name in a literal of a dynamic
  statement too, abaplint does not. A new on-premise name goes onto that
  list. `.github/workflows/cloud-branch.yaml` runs `lint:cloud` on every
  push to `main`, then `node scripts/cloud.mjs apply` (the files of
  `cloud/` into `src/`), commits that on top of `main` and force-pushes it
  as the branch `cloud` - `main` plus one commit, like abap2UI5's 702
  branch. Never commit the result of `apply` on `main`.
- `.github/workflows/build-namespace.yaml` builds the `/Z2UI5/` variants
  on every push to `main` and after every `cloud-branch`:
  `standard-#z2ui5#` from `main`, `cloud-#z2ui5#` from `cloud`, every
  `z2ui5_` object renamed to `/z2ui5/` by `.github/scripts/rename.mjs`
  (below). Never commit to those branches by hand.
- **Namespace rename.** `npm run rename` (`.github/scripts/rename.mjs`,
  byte-identical to abap2UI5's `.github/shared/rename.mjs` - change it
  there, never here) renames every `z2ui5_` object, and every reference to
  abap2UI5, with the longest name this repository allows; `--name ZMYUI5
  --out <dir>` builds a renamed tree. CI runs the check (`rename: true` in
  `ci.yaml`, the job `check / rename`), `build-rename.yaml` (dispatch)
  pushes the branch `rename_<name>` through the template's
  `addon-build-rename.yaml`, and `build-namespace.yaml` builds the
  `/Z2UI5/` variants with it. Its settings are `config` in `package.json`,
  printed on every run:
  - `renameMaxLength` 9: `z2ui5_cl_rap_overview_page` and
    `z2ui5_cl_rap_action_dialog` have 26 characters, so a 10-character
    customer name exceeds the 30 of a class. Both are public floorplans
    (see "public contract" below) and keep their names - a 9-character
    customer name, or a namespace of up to 10 with its slashes
    (`/ABCDEFGH/`), fits. A new class or interface keeps its name at 26
    characters (30 minus the 4 a 9-character name adds to `z2ui5_`).
  - `renameSkip`: the two demo CDS views `z2ui5_dd_rap_test_*` (DDLS) and
    the demo app `z2ui5_cl_rap_test`, which types with them, are neither
    renamed nor delivered. abaplint renames DDLS since 2.120.141, but the
    shared `rename.mjs` renames only the types of its `TYPES` (CLAS, INTF,
    TABL, ...), not DDLS - once it does, drop these entries in the
    monthly pull request that brings the new copy. Until then the renamed
    variants (`rename_*`, `/Z2UI5/`) have every floorplan, no demo.
  - `renameLiteralsRewrite`: the classes named in literals on purpose
    (`cs_dynamic` of `z2ui5_cl_rap_eml`, the XCO reader, the variant
    table) are rewritten by abaplint; the EML classes stay in
    `global.noIssues`, which the rename takes over.
- `abaplint-cloud.jsonc` checks `build/cloud` with syntax version
  `Cloud` and `errorNamespace: "."` against the steampunk-2305 API set: a
  static reference to anything ABAP Cloud does not release is an error
  there, where `abaplint.jsonc` (`^Z`) treats it as void. It holds the
  rules for syntax and the API set only (style stays in `abaplint.jsonc`)
  and the same core pin - `scripts/core-pin.mjs set` moves both, `get`
  fails when they differ. It cannot see whether a *method* of a released
  class is released (the stub of `GET_DDIC_FIELD_LIST` is there), an
  authorization object, or the system fields ABAP Cloud warns about
  (README "ABAP Cloud", ROADMAP.md).

- abaplint clones the two dependencies from the URLs in `abaplint.jsonc`
  (the steampunk-2305 API set and the abap2UI5 core repo), so the first run
  needs network access. The core is **pinned to a release tag** (the
  `"branch"` key, abap2UI5 CONVENTIONS §9) - read and move it only with
  `scripts/core-pin.mjs`; `bump-deps.yaml` moves it monthly, in its one
  pull request whose checks lint against the new tag (`bump-core.yml` by hand), and the scheduled run of `ci.yaml` lints against
  the core's `main` as the canary. Do not drop the key: abaplint then clones
  `main` silently. **The pin is `main` for now, then at least 1.152.0:** `z2ui5_cl_rap_fcl_client`
  and the test double in `z2ui5_cl_rap_fcl.clas.testclasses.abap` implement
  every method of `z2ui5_if_client`, so they follow the interface of the
  pinned release exactly - 1.151.0 removed `_bind_edit`, the
  `*_model_update` methods and `window_get_row`, changed `window_bind_tab`
  (`total`, `event`) and added `get_start_param`, `check_nav_pending`,
  `get_nav_tag`, `check_on_nav_back`, `timer_set` and `timer_stop`;
  1.152.0 removes `_event_client`, which both classes no longer implement,
  and the core's `main` after it removes `window_bind_tab`, likewise
  - so the pin is `main` (committed) until 1.152.0 is released:
  `core-pin.mjs next`, which `bump-deps.yaml` and `bump-core.yml` use,
  answers `main` while the newest release is older than its `MIN_RELEASE`,
  and that release once it exists. A core
  release that changes the interface turns `lint` red in the bump's pull
  request: move both classes with it, and prefix every backend event the
  client hands on with its column (`to_column_event`), as `_event` does.
- `npm run unit` (`scripts/unit.mjs`) transpiles the classes listed in its
  `UNITS` with open-abap-core, together with the public API (`src/02`) of the
  abap2UI5 release `abaplint.jsonc` pins (cloned at that tag), and runs their
  ABAP Unit tests: `z2ui5_cl_rap_util` (annotations, the DDL association
  parser, the filter/search syntax, the export and URL helpers) and the list
  report and object page (order, filters, views, columns, sections, the rows
  and the context of a child - on metadata set by hand, through `LOCAL
  FRIENDS`), the tree and the column layout's routing (with test doubles of
  a floorplan and of the client), and how the deep links' start app maps
  its parameters (`z2ui5_cl_rap_start`). Logic that needs no system belongs there
  so it can be tested; an SAP object the runtime lacks, and a class not in `UNITS`
  (`z2ui5_cl_rap_eml` - the transpiler has no EML), compiles to a runtime
  error in the code that uses it, so a test must not reach one. Four
  transpiler traps found on the way, all green in abaplint: a declaration
  inside an `IF` or `LOOP` is scoped to that block in the generated JS
  (declare at the top of the method when it is used after the block),
  `VALUE #( ( LINES OF itab ) )` does not transpile, `MOVE-CORRESPONDING`
  of one generic table into another fails at runtime ("table, no header
  line" - move row by row), and `z2ui5_cl_rap_util`
  must not name a type of another class of the addon (it ran alone once and
  failed with "Void type").
- The **abap2UI5-linter** checks every view the floorplans build: unknown,
  deprecated or too-new controls and members, binding mistakes, malformed
  builder trees, and a real headless `XMLView.create`. Its settings (paths,
  UI5 floor, fail level) live in `abap2ui5lint.jsonc`;
  `abap2ui5lint-baseline.json` records the accepted findings (the
  overview page's public `mt_card_data`, kept for the public contract -
  explained in `abap2ui5lint.jsonc`),
  and only shrinks.
- CI runs the three gates on every push and PR in one workflow,
  `.github/workflows/ci.yaml`, which calls the shared CI template of the
  addons (`addon-check.yaml`: abaplint, `lint:cloud`, unit, abap2UI5-linter)
  - a local clean run means CI passes.
- **This repository hosts the shared CI template of abap2UI5-addons**
  (`.github/ci/README.md`): the reusable `addon-*.yaml` workflows every addon
  calls, `.github/ci/pin-deps.mjs`, and `ci-template.yaml`, which checks
  them. The GitHub releases of rap-runtime (`ci-vX.Y.Z`) are releases of that
  template - the addons' monthly bump moves their pin to the latest one. A
  change there reaches every addon: run `node --test ".github/ci/*.test.mjs"`
  and actionlint, and keep the inputs backwards compatible.
- The overview page's ABAP Unit test
  (`z2ui5_cl_rap_overview_page.clas.testclasses.abap`) drives a table card
  through the core's client, and a draft roundtrip through its handler. It
  runs in a system, not in `npm run unit` (it needs the core). It uses the
  same core internals as the core's own app tests (`z2ui5_cl_ui5_action`,
  `z2ui5_cl_ui5_handler`, `z2ui5_cl_ui5_client`), so
  when a core refactor turns `npm run lint` red there, follow what the core's
  tests did.
  Everything else is verified by hand: install via abapGit in a system with
  CDS views (and the /DMO/ flight scenario for the RAP paths), run the demo
  class `z2ui5_cl_rap_test`, and click through the floorplans. State in the
  PR what was and was not verified that way - **the RAP write path
  (`z2ui5_cl_rap_eml`, actions, capabilities), the metadata-extension
  reading (`GET_ANNOS`) and the XCO reader (`z2ui5_cl_rap_anno_xco`, ABAP
  Cloud) were written without a system**; the maintainer's system test
  on an ABAP Cloud system (2026-11-17) passed them, and they stay the first
  things to verify after a change.

## Target platform — do not "modernize"

- **UI5 floor is 1.77** (`abap2ui5lint.jsonc`), not the framework's 1.71: the
  object page uses `sap.uxap.ObjectPageSubSection.showTitle` (@since 1.77) to
  render one subsection per section without a duplicate title. Keep the floor
  at the oldest release the code actually needs — raising it further silently
  stops the gate from reporting members missing on real systems.
- Syntax level is **v758**; the abaplint dependency is the steampunk-2305 API
  set. **On premise is the default platform**: there the wrapper reads CDS
  annotations through the on-prem DDIC API `cl_dd_ddl_annotation_service`
  and the DDIC (DDFIELDS, DD02L, DDDDLSRC) - not released for ABAP Cloud,
  which is why `abaplint.jsonc` sets `errorNamespace: "^Z"` (unknown
  SAP-standard objects are void; the own namespace stays fully checked).
- **ABAP Cloud is an additional path, from the branch `cloud`**
  (maintainer decision, 2026-11 - it replaces the "dynamic only" rule of
  2026-10, third round, which did not activate: the ABAP Cloud syntax
  check reports an unreleased object named by a literal in a dynamic
  statement too, and allows no `AUTHORITY-CHECK OBJECT` with a variable).
  Every on-premise object is used in **`z2ui5_cl_rap_platform` only** -
  statically where its signature is known (DDFIELDS, DDFIXVALUES, DD02L,
  DDDDLSRC, `S_TABU_NAM`, `ENQUEUE_E_TABLE`), dynamically for the
  annotation service (below). No other class names one, not even in a
  literal. The branch `cloud` is built, never edited: `cloud/` holds a
  `z2ui5_cl_rap_platform` with the same public section and nothing behind
  it, and `scripts/cloud.mjs` puts it in place. `get_environment( )`
  answers what the platform class says - `ON_PREMISE` on `main`, `CLOUD`
  on `cloud`. In ABAP Cloud the annotations, associations, data element
  labels, key flags and domain fixed values come from
  `z2ui5_cl_rap_anno_xco` (the released XCO API), and the database-table
  write path and the DDDDLSRC read are off. A new on-premise dependency:
  a public method in both versions of `z2ui5_cl_rap_platform` (the cloud
  one answers "nothing" or "off"), its name on the `FORBIDDEN` list of
  `scripts/cloud.mjs`, what ABAP Cloud does instead in the README's "ABAP
  Cloud" section. Any other file that must differ in ABAP Cloud gets a
  copy in `cloud/` (the demo popup, whose value help names an unreleased
  view). `npm run unit` transpiles the cloud version of the platform
  class, so the tests never reach an on-premise object.
- Annotations are read with `CL_DD_DDL_ANNOTATION_SERVICE=>GET_ANNOS`
  (metadata extensions included), called **dynamically** with its parameter
  types taken from RTTI (`z2ui5_cl_rap_platform=>read_annos_effective`);
  when that fails, the direct annotations are read the same way
  (`read_annos_direct`). Keep the
  dynamic calls - a static one would pin the service's type names, which
  are not released. `get_annotation_reader( )` chooses: AUTO (the default)
  is this service on premise and XCO in ABAP Cloud;
  `set_annotation_reader( )` picks DDIC or XCO for the session (on premise
  an XCO read that finds nothing falls back to the service).
- **The XCO reader produces the keys of GET_ANNOS** (`UI.LINEITEM$1$.POSITION`
  / `10`, strings in quotes, enums with `#`), so `apply_annotations` and
  everything after it is one code for both readers. Its pure parts live in
  `z2ui5_cl_rap_util` and are unit-tested: `flatten_annotation` (the walk
  of `IF_XCO_CDS_ANN_VT_VISITOR` as events) and `merge_annotation_layers`
  (by `get_layer_priority`: CUSTOMER > PARTNER > INDUSTRY > LOCALIZATION >
  CORE > the merged metadata extensions > the entity's own > propagated; a
  whole array or a single value replaced). `z2ui5_cl_rap_anno_xco` itself
  only asks XCO, is not transpiled and was verified only by the system test
  on an ABAP Cloud system, 2026-11-17 (docs/system-test.md, 12).
- **`z2ui5_cl_rap_eml` is the only class with EML statements abaplint
  parses** (dynamic `MODIFY ENTITIES OPERATIONS`, `COMMIT ENTITIES
  RESPONSES`, `ROLLBACK ENTITIES`). abaplint parses only the static forms of
  `READ ENTITIES` and `CONVERT KEY` - their dynamic forms fail
  `parser_error`; the dynamic `GET PERMISSIONS OPERATIONS` parses since
  abaplint 2.120.125. By a maintainer decision (2026-10, third round) each
  of them lives in a tiny class of its own: `z2ui5_cl_rap_eml_perm` (`GET
  PERMISSIONS OPERATIONS`), `z2ui5_cl_rap_eml_read` (`READ ENTITIES
  OPERATIONS`), `z2ui5_cl_rap_eml_key` (`COMMIT ENTITIES BEGIN`, `CONVERT
  KEY`, `COMMIT ENTITIES END`). The `.abap` files of `_read` and `_key` are
  in `global.noIssues` of `abaplint.jsonc` (their `.clas.xml` stay checked,
  `_perm` is checked in full), they are not in the transpiled unit run; their
  syntax was verified by the system test, on an ABAP Cloud system on 2026-11-17
  (docs/system-test.md, 1). `z2ui5_cl_rap_eml` names them only as literals
  (`cs_dynamic`) and calls them with `CALL METHOD (class)=>(method)` inside
  `TRY ... CATCH cx_root`, so a system where one does not activate only loses
  its feature (feature control, reading a draft back, the keys of late
  numbering). Keep them that small: one statement and its parameters, no
  logic - everything else belongs in `z2ui5_cl_rap_eml` where the gates see
  it. A further dynamic EML statement abaplint cannot parse follows the same
  pattern; any other EML stays in `z2ui5_cl_rap_eml`. What `GET PERMISSIONS`
  answers is decoded in `z2ui5_cl_rap_util` (`decode_field_permission`,
  `get_instance_permissions`, `get_field_control`), unit-tested. Every call into it is guarded by
  `z2ui5_cl_rap_floorplan=>eml_available( )`, which answers from RTTI, so a
  system that cannot activate it still runs every floorplan read-only. Keep
  EML out of every other class. BDEF derived types are created from their
  absolute names (`\BDEF=...\ENTITY=...\TYPE=...`); whether an operation
  exists is whether its type can be created (`get_capabilities`). A
  draft-enabled BO (the draft action `EDIT` has a type) is written through
  its draft - Edit (with `preserve_changes`, so an existing draft is an
  error, never discarded), update with `%is_draft`, Activate; or create a
  draft and Activate it by the key the create `MAPPED` (not by `%cid_ref`,
  which a draft action's type may not carry) - each step its own `MODIFY
  ENTITIES OPERATIONS`, one `COMMIT ENTITIES`, `ROLLBACK ENTITIES` on the
  first failure (`run_steps`). The object page edits across roundtrips
  instead: `run_root_action` (Edit, Activate, Discard - each committed) and
  `update_draft` (the changes into the draft, committed). A child entity is
  written through the BDEF of its root (`ty_s_rap_context-bdef`), a draft
  step of a child runs on the root (`root_keys`), and a create by
  association uses `\BDEF=<root>\ENTITY=<parent>\ASSOC=<assoc>\TYPE=CREATE`
  (the documented form), else `\ASSOCIATION=` (the one used before).
- `z2ui5_cl_rap_util` reads types via **classic RTTI** (`cl_abap_typedescr`)
  on both platforms - RTTI is released for ABAP Cloud. XCO is used only
  where RTTI and the released APIs have no answer (annotations,
  associations, labels, key flags, fixed values) and only through
  `z2ui5_cl_rap_anno_xco`. Do not move the on-premise path onto XCO or drop
  the annotation service: the on-premise reading stays the default and
  unchanged where it works; the XCO reader is the additional path
  (maintainer decision, 2026-10, third round).
- Views are built with the core's generic builder
  **`z2ui5_cl_ui5_view_builder`** (`ele`/`tag`/`a`/`end`/`stringify`), which
  lives in `src/02` and is part of the released API. The frozen fluent
  builder `z2ui5_cl_xml_view` is gone from this repo — do not reintroduce it,
  and do not invent a local builder name: a previous pass wrote
  `z2ui5_cl_ai_xml`, which exists in no repository, and the whole addon
  stopped compiling.
  Two traps when editing a view:
  **(a)** `a( )` targets the LAST CHILD once the node has children, so write
  a control's attributes immediately after its `ele`/`tag`;
  **(b)** an `abap_bool` goes into the attribute's **`b =`** parameter, not
  `v =` — a raw `abap_false` through `v =` renders as an empty string, which
  UI5 reads as true.

## What the view gate can and cannot see here

Since the migration to `z2ui5_cl_ui5_view_builder` the
[abap2UI5-linter](https://github.com/abap2UI5/linter) reconstructs
these views statically, including the parts built in the render hooks: a hook
that takes a builder handle (`io_table`, `io_op`, `io_container`, …) is
replayed against the handle it is passed. What it cannot follow is a view
assembled through a mechanism it has no way to resolve statically — a handle
stored in an instance attribute, or a hook called through a dynamic
dispatch. When a change makes the linter report *fewer* documents than the
class actually builds, that is the signal.

Six things learned the hard way with the floorplan base class:

- **The floorplan base class is judged too.** Since 2026-10 (third round)
  `z2ui5_cl_rap_floorplan` builds popups of its own (the message view, the
  upload dialog), so the linter reads it like an app: its popups are
  rendered, and its methods - `render_field_input( )` with the edit-mode
  controls of the object page and the action dialog among them - go
  through the property and binding rules (a `client->_bind( )` captured
  into a variable there was reported in that round). What the controls of
  `render_field_input( )` look like inside the object page's form only a
  system shows - its callers pass their own handle, so check a change
  there against the UI5 API of the 1.77 floor as well.
- **A builder handle copied into a local variable** (`DATA(lo_toolbar) =
  io_toolbar.` in a render hook) made the replay skip the list report's
  whole render gate (2026-10, third round - "built in helper methods").
  Work on the parameter itself.
- **A builder call inside a parameter** (`io_container = lo_card->ele( ... )`)
  makes it skip the whole document's render gate ("built in helper
  methods"). Put the handle in a variable first.
- **An expression binding built from runtime names** (`{= ${ ... } }` with a
  field name from the metadata) replays with the names empty and fails the
  render - which is right: it is what the browser gets when the name is
  empty. Bind fixed paths instead (the overview's chart rows have fixed
  columns for that reason).
- **A local variable is one variable to the replay across render methods.**
  `DATA(lv_state) = ``.` in `render_section_fields` made the header's
  `ObjectStatus` (`state t = lv_state`, another method) replay with an empty
  state and fail the render gate. Give a variable that feeds an attribute a
  name no other render method uses.
- **An inherited `cs_event` is taken for the client's frontend actions**
  (`frontend-action-as-backend-event`) in a class that does not declare its
  own - the worklist reads its events into a local `ls_event` for that
  reason. A branch-exclusive attribute (`IF ... a( mode ) ELSE a( mode )`) is
  seen as set twice; compute the value into a variable, which it resolves.

The gate judges the view, not the data: which columns the CDS annotations
produce at runtime is invisible to it, so a wrong annotation reading is still
only caught in a system.

## Public contract — the escape hatch is API

The floorplans are deliberately **not FINAL**: subclasses redefine the
`PROTECTED` render/event/data steps listed in `README.md` ("Overridable
steps per floorplan" — `render_page`, `render_table`, `render_toolbar`,
`on_event`, `load_data`, `save_data`, …). Downstream apps inherit from these
classes, so those method names and signatures are a **public contract**:

- Do not rename, remove, or narrow any `PROTECTED` render/event/data-step
  method, and do not make a floorplan class `FINAL`.
- The builder-handle parameters (`io_page`, `io_table`, `io_columns`,
  `io_cells`, `io_op`, `io_actions`, `io_parent`, `io_container`) are typed
  `TYPE REF TO z2ui5_cl_ui5_view_builder`. Changing that type again is a breaking
  change for every subclass — the migration off `z2ui5_cl_xml_view` already
  was one, and is recorded in the README.
- Do not change existing method signatures; additive optional parameters are
  fine.
- The `cs_event` constants and the constructor signatures
  (`cds_view_name = …`) are part of the same contract.
- New steps are welcome — extract them as new `PROTECTED` methods so they
  become overridable too, and list them in the README.
- The same holds for the `PROTECTED` methods of `z2ui5_cl_rap_floorplan`,
  which every floorplan inherits, and for the public types of
  `z2ui5_cl_rap_util` (`ty_s_field_info`, `ty_s_entity_info`, ...):
  components are appended, never removed or reordered.
- `z2ui5_if_rap_ext` is implemented downstream: a new method must be
  `DEFAULT IGNORE`, or every implementation stops compiling. `extend_view`
  adds controls at the `cs_spot` places; call `render_extension( )` at a
  place where the next builder call opens a new element (never a bare
  `a( )` on the container right after it - it would land on the
  extension's last control). It includes
  `if_serializable_object` because the extension travels through the draft.
- **`check_app_prev_stack( )` means "this app has a caller", not "something
  came back".** A floorplan that is the root app (started directly, reached
  by `nav_app_leave( NEW ... )`, restored from a bookmark) has an empty stack
  even when its value help or dialog just returned. What came back is decided
  by what the floorplan called (`mv_vh_target`, `mv_pending_action`) and a
  `CAST` of `get_app_prev( )` in a `TRY ... CATCH cx_root` (a restored draft
  may no longer have the previous app). Use `check_app_prev_stack( )` only for
  the back button.
- **The core rolls back the LUW after `main( )`** for every non-sticky app, so
  a database write in a floorplan commits itself (`write_table_row`,
  `z2ui5_cl_rap_variant`); `COMMIT ENTITIES` does so for RAP.
- **Nothing a floorplan offers is trusted from the browser.** Every write and
  action is checked against `get_entity_capabilities( )` on the server, an
  action must be one the annotations offer, a database table is read-only
  until `adjust_capabilities` allows it (and then checked against
  `S_TABU_NAM`, locked and compared with what the user saw), and
  `z2ui5_cl_rap_start` opens only the entities a subclass allows - a URL can
  name any entity. Keep each of these when changing the code around it.
- **Keys are compared with typed host variables**: `create_host( )` builds a
  structure of the entity, `build_key_condition( )` the WHERE that names its
  components as `@<LS_HOST>-field`, and `select_rows( host = ... )` assigns
  it to the field symbol of that name. A literal does not compare with a RAW
  key.
- **A generic `REF TO data` whose target has an RTTI-created type must be a
  PUBLIC attribute.** The core detaches public data references before the
  draft is serialized and re-creates them from S-RTTI; a protected one is
  serialized as it is, which an anonymous type does not survive. That is
  why `mr_data`, `mr_value_lists`, `mr_card_rows`, `mr_child_rows`, the
  object page's `ms_data_backup` and the value help's `mr_result_table` and
  `mr_selected` are public (the last two were protected and relied on the
  entity's named type until 2026-11; the linter's nonpublic-data-reference
  holds every generic reference to this rule now). Only public attributes
  can be bound at all.

## abapGit conventions

- The repo is an abapGit project (`.abapgit.xml`, `STARTING_FOLDER=/src/`,
  `FOLDER_LOGIC=PREFIX`). Every `.clas.abap` needs its `.clas.xml` sidecar.
- `*.ddls.baseinfo` files are **abapGit serialization artifacts — never
  hand-edit** them; they change only when the CDS sources are re-serialized
  from a system.
- Line endings are **LF only** (a CRLF import once broke the `.asddls`
  round-trip — enforced by `.gitattributes`), UTF-8, final newline.
- `z2ui5_cl_rap_util.clas.xml`, `_list_report`, `_object_page`, `_tree`,
  `_fcl`, `_start` and `_overview_page` carry `WITH_UNIT_TESTS` - a class
  that gets a `.testclasses.abap` needs it in its sidecar too, and a test class that calls a protected member needs `CLASS
  <class> DEFINITION LOCAL FRIENDS <test class>`.
- The English built-in texts are the text pool of `z2ui5_cl_rap_floorplan`
  (`TPOOL` in its sidecar, the format of an exported one: `LENGTH` is the
  text's length). A new text: a `cs_text` constant, its German in
  `get_default_text`, and `'Text'(nnn)` with the next free number - in the
  code and in the sidecar. The literal stands in where a system has no text
  pool.
- `z2ui5_t_31.tabl.xml` was written by hand after the core's exported
  `z2ui5_t_01` - replace it with what abapGit serializes once the table
  exists in a system.
- Every artifact carries the `Z2UI5_<type>_RAP_` prefix — the same scheme the
  [samples](https://github.com/abap2UI5/samples) repo uses with its `SMP` token
  (`Z2UI5_CL_SMP_…`, `Z2UI5_T_SMP_…`). Here: `Z2UI5_CL_RAP_…` for classes,
  `Z2UI5_DD_RAP_…` for DDLS, `Z2UI5_IF_RAP_…` for interfaces. New objects
  follow it; nothing stays on the old `Z2UI5_CDS_` / `Z2UI5_CL_CDS_` names.
  The one exception is the table: `z2ui5_t_31` follows the shared
  `z2ui5_t_NN` numbering of the abap2UI5 tables.
  Note that this is the *object* namespace only — the `cds_view_name`
  constructor parameter and the `CDS` wording in descriptions are part of the
  public contract / prose and are deliberately untouched.

## Related repositories

| Repository | Relation |
| --- | --- |
| [abap2UI5](https://github.com/abap2UI5/abap2UI5) | Core framework — consumed classes: `z2ui5_if_app`, `z2ui5_if_client`, `z2ui5_cl_ui5_view_builder`. Resolved as an abaplint dependency pinned to a release tag (`scripts/core-pin.mjs`); keep to API that release has |
| [samples](https://github.com/abap2UI5/samples) | Sample applications |
| `z2ui5_cl_fp_list_report` (core) | **Does not exist in core `main`** — added in core #2505 and removed again days later by an abapGit sync. Do not reference it as available; re-check before ever citing it again |
