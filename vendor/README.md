# Embedded sources

These abapGit packages contain the runtime objects selected by the original static build. No upstream tests or sample apps are required. The scanner includes the reusable processes. Keep the original object names. Install only once in a system.

- [technical-api](https://github.com/abap-util/technical-api/tree/0c9f92db4c2f776169d6970a95fb3dac2be8827c) at 0c9f92db4c2f776169d6970a95fb3dac2be8827c in src/98/01 (41 files). [License](technical-api/LICENSE)
- [business-api](https://github.com/abap-util/business-api/tree/42f6c074da43a2bff5d9ec43b68080660fa1946f) at 42f6c074da43a2bff5d9ec43b68080660fa1946f in src/98/02 (218 files). [License](business-api/LICENSE)
- [mobile-sdk](https://github.com/oblomov-dev/mobile-sdk/tree/d6b10e2436f06bffa90369a3bf36ec6d1ff23a32) at d6b10e2436f06bffa90369a3bf36ec6d1ff23a32 in src/98/03 (82 files). [License](mobile-sdk/LICENSE)

The showcase embeds a subset of technical-api. The HTTP client was removed. The context class retains 224 of 772 methods, including internal dependencies used by the demo. Check newly added apps for missing methods before updating this subset. The embedded classes share their names with the upstream objects. Use an isolated system if the full libraries are installed elsewhere.

The embedded business-api is specialized for simulation. All 53 factory methods construct their corresponding `_m` classes directly. The shared sample store retains changes until reset. Keep these changes when refreshing upstream sources.

## Local adaptations

- [app-pdf-form-editor at 4c381ca](https://github.com/abap-documents/app-pdf-form-editor/tree/4c381cae3e41706d8bd8003be49a014026c651b0) supplies the design-to-form mapping and column conversion in `zcerp_cl_sd_car_app`. The app uses the existing custom-controls canvas and abap-pdf renderer. The standalone editor, sample gallery, ABAP source import/export and draft storage are outside the parcel workflow. [MIT license](app-pdf-form-editor/LICENSE)
- The embedded warehouse image in `zcerp_cl_99_lab` comes from [custom-controls sample 51](https://github.com/abap2UI5-addons/custom-controls/blob/6d4915dd1d15ca9411ae0ba860b1c5729f6bc92f/src/00/z2ui5_cl_cci_sample_51.clas.abap). [MIT license](custom-controls/LICENSE)
- The embedded scanner exposes `view_header` and `view_body` for the showcase layout. Back at the original scanner screen returns to the calling app and clears scanner shortcuts. The menu and results wrap long labels on small screens. Preserve this local adaptation on refresh.
