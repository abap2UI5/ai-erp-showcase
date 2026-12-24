# Showcase handoff · Guided tour

[Live demo](https://abap2ui5.github.io/ai-erp-showcase/) · [Walkthrough](connected-warehouse.md#follow-the-guided-tour) · [Deployment history](https://github.com/abap2UI5/ai-erp-showcase/actions/workflows/pages.yaml)

## Current scope

The showcase runs on simulated data only. The catalog contains 118 entries across 10 modules, including 27 warehouse stations. All 53 business services construct their paired mock. The browser build runs transpiled ABAP with JavaScript for device, rendering and interaction features. No native ABAP system has been used to verify this release.

Start with **Start guided tour**. Seven business steps follow one active order. Optional tools share its sales number, lot, delivery, stock and costs. The blue guide above the app responds to posted changes. Returning from a tool keeps the same order. No microphone, camera, model or second device is required to finish. For repeatable numbers use an isolated browser profile. Reset warehouse clears the entire local shift.

## Reference runs

- With a fresh shift, release 12 standard pumps. Produce six per hour, release quality, pick and load all twelve. Shipping via Hamburg leaves 120 available and posts EUR 96 freight.
- The extended route uses the inspector, copilot, one automatic cycle, a parcel hold and manual release, typed voice picking, the team station, robots, 3D packing and the Rotterdam detour. The same twelve units cost EUR 156 to ship. Additional maintenance changes total costs.
- The challenge launcher and read-only replay remain separate. Replay is available in Document flow. WebRTC pairing is temporary and uses the host order. Browser profiles keep their own local storage and IndexedDB. Do not commit browser data, peer codes or credentials.

## Where to continue

| Concern | Files |
| --- | --- |
| Guide entry, catalog and navigation | [Start](../src/99/02/zcerp_cl_99_app_start.clas.abap), [lab](../src/99/02/zcerp_cl_99_lab.clas.abap), [shared UI](../src/99/02/zcerp_cl_99_showcase.clas.abap) |
| Stage status, prompts and inspector | [Journey](../tools/warehouse/journey.mjs), [tour](../tools/warehouse/tour.mjs), [help](../tools/warehouse/guide.mjs), [inspector](../tools/warehouse/inspector.mjs) |
| Shared transactions | [Browser state](../tools/warehouse/store.mjs), [business adapter](../tools/warehouse/business.mjs), [ABAP mock](../src/98/02/zabaputil_cl_bus_mock.clas.abap) |
| Browser stations and tests | [Station modules](../tools/warehouse), [tour test](../tools/check-tour.cjs), [station test](../tools/check-stations.cjs) |

Read [AGENTS.md](../AGENTS.md) before editing. Run `npm ci` on a fresh checkout, then `npm run check`, `node --test tools/warehouse/engine.test.mjs` and `npm run build:static -- ../showcase-site`. Serve the resulting folder over HTTP. With Playwright and Chromium available run the following against that server.

```sh
node tools/check-tour.cjs http://localhost:8080/
node tools/check-shift.cjs http://localhost:8080/
node tools/check-stations.cjs http://localhost:8080/
node tools/check-challenges.cjs http://localhost:8080/
```

Every push to `main` builds and deploys GitHub Pages. The separate check workflow runs lint and five ABAP Unit groups. Check both workflows for the latest commit.

## Remaining work in priority order

1. **Physical devices.** Verify microphone recognition in English and German, camera permission denial, portrait layout and picking on real iOS and Android devices. Browser tests used typing, samples and a 390 px viewport. Measure cold start on mobile data again before claiming a three-second target.
2. **Pairing.** Verify the three-browser test on separate devices on trusted Wi-Fi. Test reconnection and network isolation. Pairing currently exchanges offer and answer manually, with no relay. A refresh ends sharing.
3. **Browser regression coverage.** Add a Playwright job for the four scripts above. Retest the original 91 examples after future changes to shared stock or order logic.
4. **Demo limits.** Parcel inspection detects red markers on brown boxes, not arbitrary damage. The copilot has one monitored machine, local rules and optional browser AI. Validate supported models and interfaces before expanding either feature.
5. **Native validation.** Test import and execution on ABAP Cloud and Standard. Browser-only stations currently link to the hosted demo in a separate session. Keep productive adapters and reusable SDK work outside this mock-only repository.
