# ai-erp-showcase

**[Open the live demo ↗](https://abap2ui5.github.io/ai-erp-showcase/)**

Built with AI. Purely in ABAP. Open source.

Explore AI-generated business apps with simulated data. The business logic is written in ABAP. The browser demo runs transpiled ABAP. The warehouse stations, including the 3D scenes, are ABAP views built with abap2UI5 custom controls. JavaScript adds the order guide, the document flow, the replay and the challenges. All 53 business services use the same local mock. A URL parameter cannot switch them to a live backend.

Choose **Create your first order** or select **Sales orders** in the order journey to resume an order. Select a customer, enter a reference, configure the P-100 pump and choose **Release order**. Use **Start guided tour** with the defaults to follow twelve pumps through sales, production, quality, picking, loading, shipping and cost analysis. Open a business app from a step and use Back to continue. Changes survive switching apps and reloading the browser. **Reset warehouse** starts a fresh shift for this browser profile.

Follow the [extended guided tour](docs/connected-warehouse.md#follow-the-guided-tour) to try the copilot, automation, parcel inspection, voice and multiplayer picking, 3D packing, route simulation and the Live ABAP Inspector on one order. See [project status and next tasks](docs/HANDOFF.md).

Choose **Challenges** to rescue a held lot, divert freight or complete a rush order in four simulated hours. Each attempt uses the same warehouse and apps as the guided tour.

Choose **Replay** in the document flow or challenge history to review a recorded order in the 3D factory. Jump between production, inspection and dispatch to compare stock and cost changes.

Choose **3D factory** on the start page or **Production** in the order guide. Advance one hour, then select **Storage** in the scene to check the new stock in the warehouse monitor. See the [W100 walkthrough](docs/connected-warehouse.md) for the full shift.

Try a mobile transfer, then look up its material document in Inventory Management.
**Shipping labels** opens the parcel designer on sample delivery 80013001.
See the [walkthrough and control inventory](docs/control-coverage.md).

On the [start page](docs/start.png) (`?app_start=zcerp_cl_99_app_start`), choose **Business apps** to see all visible entries or select a module. Enter a keyword or module code in the search field and press Enter. The default catalog has 118 entries including 27 connected stations across 10 modules. Several entries use the same mobile app with different start parameters. See [sample inputs and results for the original 91 entries](docs/example-checks.md).

Follow the blue tip in each app for a first action with sample data. On scanner screens you can type a barcode and press Enter. Use the back arrow to return to the same place in the catalog.

Choose **ABAP Code** inside an app or in Digital Warehouse to open its ABAP class on GitHub in a new tab. Scanner processes share one entry class.

## Modules

| Folder | Module | Content | State |
|---|---|---|---|
| `src/01` | [cloud-ewm](src/01/README.md) | Extended Warehouse Management: warehouse monitor (in 3D as well), high rack in 3D, work queue, resources, warehouse network on a map, warehouse stock, performance and key figures, warehouse analysis, mobile EWM solution, packing station, signed delivery note, vertical lifts | built |
| `src/02` | [cloud-sd](src/02/README.md) | Sales and Distribution: order overview, delivery rework, packing table (each with its document flow), parcel carrier with a map of the shipments, order board (Kanban), delivery note and invoice (PDF with payment QR code), sales analysis, shipment cockpit, loading a shipment with the scanner | built |
| `src/03` | [cloud-im](src/03/README.md) | Inventory Management: the stock overview, transfer and free goods movement, material documents, stock monitor, physical inventory | built |
| `src/04` | [cloud-mm](src/04/README.md) | Materials Management: requisitions in bulk, purchase orders with their PDF, open items, copies of orders and scheduling agreements, EDI schedule lines, invoice verification with a payment QR code, purchasing analysis, material master and classification | built |
| `src/05` | [cloud-wm](src/05/README.md) | Warehouse Management with LE-WM: the scanner app with confirm transfer order, create transfer requirement, move storage unit, goods receipt and goods issue, posting change, kanban, physical inventory count, stock overview | built |
| `src/06` | [cloud-pp](src/06/README.md) | Production Planning: production orders with a planning board, confirmation, component check, rework, batch assignment, handling units to an order, kanban board, capacity planning, confirmation analysis | built |
| `src/07` | [cloud-pm](src/07/README.md) | Plant Maintenance: report a malfunction and record measurements from the phone, estimate counter readings, structure of technical objects, service orders, equipment with its 3D model and control chart, notification board, scheduling, damage analysis | built |
| `src/08` | [cloud-qm](src/08/README.md) | Quality Management: inspection lots with result entry, usage decision and certificate, control chart, quality notifications on a board | built |
| `src/09` | [cloud-co](src/09/README.md) | Controlling: activity allocation, internal orders as a project plan, plan and actual of a cost center | built |
| `src/99` | [util](src/99/README.md) | what every module uses: the start page, the mobile framework, the menu, the serial numbers and the coordinates of the places on a map | built |

## Checks

```sh
npm ci
node --test tools/warehouse/engine.test.mjs
npm run check       # abaplint (Standard and ABAP Cloud) and the abap2UI5-linter
npm run test:unit   # the unit tests, without an application server - or one group: npm run test:unit -- ewm-mobile
```

## Build the browser demo

Every push to `main` triggers the [Pages workflow](.github/workflows/pages.yaml). A successful build replaces the live demo.

With Node.js 22, run `npm ci` and `npm run build:static`. Serve the generated
`../site/` directory on a static web server. The build downloads public
dependencies. Visitors need no account.

### First warehouse visit

The static build runs the warehouse calculation on a fresh mock and verifies that the
prepared data survives a round trip through the pinned runtime. The browser restores
the typed model on demand and shifts sample dates to the visitor’s day. The ABAP
cache only uses it for the original warehouse and the default 90-day threshold.
Changes to stock or master data trigger the regular calculation.

With Playwright available, run `node tools/measure-warehouse.cjs http://localhost:3000 5`
against the served site. Each run uses a fresh browser context. Timing starts at
the catalog click and ends after the plan and first 25 lane rows render. The
initial download of the showcase is separate.

### Mobile startup

The build uses curl and unzip to install a checksum-pinned OpenUI5 1.154.0
runtime, with its license and notices, under `ui5-1.154.0/`. Serve the entire
output directory including `apps/`, `controls/` and `sw.js`. The service worker
requires HTTPS or localhost. It caches static assets only. Navigation still
requires a network connection.

The initial catalog comes from the mock menu at build time. Visitors can
search it or calculate a draft quote before UI5 starts. Review transfers the
draft to the order station. Releasing an order still requires the ABAP runtime.
Desktop classes register by module at launch. Shared sources, scanner backends
and the shipping label editor stay in the initial runtime.

For cold starts run
`node tools/measure-start.cjs https://abap2ui5.github.io/ai-erp-showcase/ 3 mobile`
with Playwright available. This measures a fresh Chromium context at 375 px,
10 Mbit/s down, 80 ms latency and 4× CPU slowdown. Omit `mobile` for the
same viewport without throttling. Use a compressing static server for local
comparisons. The check edits the quantity and waits for the quote, reports the separate
UI5 startup time and rejects eager feature downloads or a remote UI5 bootstrap.

## Experimental ABAP installation

Install [abap2UI5 1.152.0](https://github.com/abap2UI5/abap2UI5/tree/1.152.0),
[custom-controls](https://github.com/abap2UI5-addons/custom-controls),
[ui-toolkit](https://github.com/abap2UI5-addons/ui-toolkit) and
[abap-pdf](https://github.com/abap-util/abap-pdf) with the
`zabapdoc_*_adoc_pdf*` namespace, then install this repository using abapGit.

The [embedded packages](vendor/README.md) under `src/98` include the required
parts of technical-api, business-api and mobile-sdk. They keep upstream ABAP
object names. Use an isolated system without overlapping installations.
No business-api-impl or private checkout is needed. Activation on an ABAP system is unverified.
