"! Shared Horizon layout for the showcase overview, modules and lab.
CLASS zcerp_cl_99_showcase DEFINITION PUBLIC FINAL CREATE PRIVATE.
  PUBLIC SECTION.
    TYPES ty_view TYPE REF TO z2ui5_cl_ui5_view_builder.
    CLASS-METHODS prepare_journey IMPORTING client TYPE REF TO z2ui5_if_client
                                  RETURNING VALUE(handled) TYPE abap_bool.
    CLASS-METHODS journey IMPORTING parent TYPE ty_view scene TYPE string OPTIONAL area TYPE string OPTIONAL
                                   app TYPE string OPTIONAL home TYPE abap_bool DEFAULT abap_false
                                   ui TYPE REF TO z2ui5_if_client OPTIONAL.
    CLASS-METHODS hint IMPORTING parent TYPE ty_view text TYPE string.
    CLASS-METHODS source_link IMPORTING parent TYPE ty_view app TYPE string directory TYPE string OPTIONAL.
    CLASS-METHODS toolbar
      IMPORTING page TYPE ty_view title TYPE string icon TYPE string back TYPE string OPTIONAL
                search TYPE string OPTIONAL submit TYPE string OPTIONAL app TYPE string OPTIONAL
      RETURNING VALUE(result) TYPE ty_view.
    CLASS-METHODS workspace
      IMPORTING page TYPE ty_view app TYPE string title TYPE string OPTIONAL
                handheld TYPE abap_bool DEFAULT abap_false start TYPE string OPTIONAL
      RETURNING VALUE(result) TYPE ty_view.
    CLASS-METHODS apply_theme IMPORTING page TYPE ty_view.
    CLASS-METHODS styles RETURNING VALUE(result) TYPE string.
    CLASS-METHODS page
      IMPORTING root TYPE ty_view title TYPE string back TYPE string OPTIONAL
                icon TYPE string search TYPE string OPTIONAL submit TYPE string OPTIONAL app TYPE string OPTIONAL
      RETURNING VALUE(result) TYPE ty_view.
    CLASS-METHODS banner
      IMPORTING parent TYPE ty_view area TYPE string title TYPE string
                icon TYPE string label TYPE string detail TYPE string OPTIONAL
      RETURNING VALUE(result) TYPE ty_view.
    CLASS-METHODS section
      IMPORTING parent TYPE ty_view title TYPE string lab TYPE abap_bool DEFAULT abap_false
      RETURNING VALUE(result) TYPE ty_view.
    CLASS-METHODS card
      IMPORTING parent TYPE ty_view title TYPE string detail TYPE string icon TYPE string
                press TYPE string active TYPE abap_bool DEFAULT abap_true.
  PRIVATE SECTION.
      TYPES: BEGIN OF ty_step,
               scene TYPE string,
               label TYPE string,
               icon TYPE string,
               press TYPE string,
             END OF ty_step.
      CLASS-DATA steps TYPE STANDARD TABLE OF ty_step WITH EMPTY KEY.
    CLASS-METHODS illustration IMPORTING area TYPE string RETURNING VALUE(result) TYPE string.
ENDCLASS.

CLASS zcerp_cl_99_showcase IMPLEMENTATION.
  METHOD prepare_journey.
    " Store only the event strings of this roundtrip, never a client reference.
      steps = VALUE #(
          ( scene = `CONFIG` label = `Sales orders` icon = `sales-order` )
          ( scene = `TWIN` label = `Production` icon = `factory` )
          ( scene = `VISION` label = `Quality check` icon = `quality-issue` )
          ( scene = `FLEET` label = `Picking` icon = `product` )
          ( scene = `TRUCK` label = `Dispatch` icon = `shipping-status` )
          ( scene = `GLOBE` label = `Tracking` icon = `world` )
          ( scene = `BI` label = `Controlling` icon = `bar-chart` ) ).
    IF client->check_on_event( ) = abap_true AND client->get_event( ) = `ORDER_STAGE`.
      DATA(target) = client->get_event_arg( ).
      IF line_exists( steps[ scene = target ] ).
        DATA(lab) = NEW zcerp_cl_99_lab( ).
        lab->entry_scene = target.
        lab->guided = abap_true.
        client->nav_app_call( lab ).
      ENDIF.
      handled = abap_true.
      RETURN.
    ENDIF.
    LOOP AT steps ASSIGNING FIELD-SYMBOL(<step>).
      <step>-press = client->_event( val = `ORDER_STAGE` arg = <step>-scene ).
    ENDLOOP.
  ENDMETHOD.

  METHOD journey.
    DATA(container) = parent.
    IF home = abap_false.
      container = parent->ele( `VBox` )->a( n = `class` v = `erpProgress` ).
      container->tag( n = `HTML` ns = `core` )->a( n = `content` v =
          |<div class="whProgress" data-scene="{ scene }" data-area="{ area }" data-app="{ app }"></div>| ).
    ENDIF.
    DATA(chain) = container->ele( `HBox` )->a( n = `class` v = COND #( WHEN home = abap_true THEN `erpJourney` ELSE `erpRail` ) ).
    LOOP AT steps INTO DATA(stage).
      IF ui IS BOUND.
        stage-press = ui->_event( val = `JUMP_STAGE` arg = stage-scene ).
      ENDIF.
      chain->tag( `Button`
          )->a( n = `type` v = `Transparent`
          )->a( n = `text` t = stage-label
          )->a( n = `icon` v = |sap-icon://{ stage-icon }|
          )->a( n = `press` v = stage-press ).
    ENDLOOP.
  ENDMETHOD.

  METHOD page.
    DATA(page) = root->ele( `Page` )->a( n = `class` v = `erpPage` ).
    toolbar( page = page title = title icon = icon back = back search = search submit = submit app = app ).
    page->tag( n = `HTML` ns = `core` )->a( n = `content` v = styles( ) ).
    result = page->ele( `VBox` )->a( n = `class` v = `erpWrap` ).
  ENDMETHOD.

  METHOD toolbar.
    DATA(nav) = page->ele( `customHeader` )->ele( `Toolbar` )->a( n = `class` v = `erpNav` ).
    result = nav.
    IF back IS NOT INITIAL.
      nav->tag( `Button` )->a( n = `class` v = `erpBack` )->a( n = `icon` v = `sap-icon://nav-back` )->a( n = `type` v = `Transparent`
          )->a( n = `tooltip` v = `Back` )->a( n = `press` v = back ).
    ENDIF.
    nav->tag( n = `Icon` ns = `core` )->a( n = `src` v = icon
        )->a( n = `size` v = `1.375rem` )->a( n = `class` v = `erpHomeIcon` ).
    nav->tag( `Title` )->a( n = `text` v = title )->a( n = `level` v = `H1` )->a( n = `titleStyle` v = `H4` ).
    nav->tag( `ToolbarSpacer` ).
    IF app IS NOT INITIAL.
      source_link( parent = nav app = app ).
    ENDIF.
    IF search IS NOT INITIAL.
      nav->tag( `SearchField` )->a( n = `class` v = `erpSearch` )->a( n = `placeholder` v = `Find apps`
          )->a( n = `value` v = search )->a( n = `search` v = submit ).
      IF back IS INITIAL.
        nav->tag( `Link` )->a( n = `text` v = `GitHub` )->a( n = `target` v = `_blank`
            )->a( n = `href` v = `https://github.com/abap2UI5/ai-erp-showcase`
            )->a( n = `tooltip` v = `Open the showcase repository in a new tab`
            )->a( n = `class` v = `erpRepo` ).
      ENDIF.
    ENDIF.
  ENDMETHOD.

  METHOD banner.
    result = parent->ele( `VBox` )->a( n = `class` v = `erpHero erpBanner` ).
    result->tag( n = `HTML` ns = `core` )->a( n = `content` v = illustration( area ) ).
    result->tag( `ObjectStatus` )->a( n = `text` v = label )->a( n = `state` v = `Information` )->a( n = `icon` v = icon ).
    result->tag( `Title` )->a( n = `text` v = title )->a( n = `level` v = `H2`
        )->a( n = `wrapping` v = `true` )->a( n = `class` v = `erpTitle` ).
    IF detail IS NOT INITIAL.
      result->tag( `Text` )->a( n = `class` v = `erpIntro` )->a( n = `text` v = detail ).
    ENDIF.
  ENDMETHOD.

  METHOD section.
    parent->tag( `Title` )->a( n = `text` v = title )->a( n = `level` v = `H3`
        )->a( n = `titleStyle` v = `H4` )->a( n = `class` v = `erpSection` ).
    result = parent->ele( `VBox` )->a( n = `class` v = COND #( WHEN lab = abap_true THEN `erpGrid erpDeck erpLabDeck` ELSE `erpGrid erpDeck` ) ).
  ENDMETHOD.

  METHOD card.
    DATA(item) = parent->ele( `List` )->a( n = `class` v = `erpPick` )->a( n = `showSeparators` v = `None`
        )->ele( `CustomListItem` )->a( n = `type` v = COND #( WHEN active = abap_true THEN `Navigation` ELSE `Inactive` )
        )->a( n = `press` v = press ).
    DATA(line) = item->ele( `HBox` )->a( n = `class` v = `erpCardLine` ).
    line->tag( n = `Icon` ns = `core` )->a( n = `src` v = icon )->a( n = `size` v = `1.5rem` )->a( n = `class` v = `erpGlyph` ).
    DATA(copy) = line->ele( `VBox` ).
    copy->tag( `Text` )->a( n = `text` v = title )->a( n = `class` v = `erpName` ).
    copy->tag( `Text` )->a( n = `text` v = detail )->a( n = `class` v = `erpDetail` ).
  ENDMETHOD.

  METHOD hint.
    IF text IS INITIAL.
      RETURN.
    ENDIF.
    DATA(row) = parent->ele( `HBox` )->a( n = `class` v = `erpHint` )->a( n = `alignItems` v = `Start` ).
    row->tag( n = `Icon` ns = `core` )->a( n = `src` v = `sap-icon://lightbulb` ).
    row->tag( `Text` )->a( n = `text` v = text ).
  ENDMETHOD.

  METHOD source_link.
    CONSTANTS base TYPE string VALUE `https://github.com/abap2UI5/ai-erp-showcase/blob/main/src/`.
    DATA(folder) = COND string( WHEN app = `ZCERP_CL_99_LAB` THEN `99/02` ELSE directory ).
    IF folder IS INITIAL.
      DATA(apps) = zcerp_cl_99_app_catalog=>apps( ).
      READ TABLE apps INTO DATA(entry) WITH KEY class = app.
      IF sy-subrc <> 0.
        RETURN.
      ENDIF.
      folder = entry-source_dir.
    ENDIF.
    DATA(url) = |{ base }{ folder }/{ to_lower( app ) }.clas.abap|.
    parent->tag( `Link` )->a( n = `text` v = `ABAP Code` )->a( n = `href` v = url
        )->a( n = `target` v = `_blank` )->a( n = `tooltip` v = |Open { app } in a new tab| ).
  ENDMETHOD.

  METHOD workspace.
    apply_theme( page ).
    DATA(body) = page->ele( `VBox` )->a( n = `class`
        v = COND #( WHEN handheld = abap_true THEN `erpBody erpHandheld` ELSE `erpBody` ) ).
    DATA(catalog) = zcerp_cl_99_app_catalog=>apps( ).
    DATA(entry) = VALUE #( catalog[ class = app start = start ] OPTIONAL ).
    journey( parent = body area = entry-module app = app ).
    IF handheld = abap_true.
      source_link( parent = body->ele( `HBox` )->a( n = `justifyContent` v = `End`
          )->a( n = `class` v = `sapUiTinyMarginBottom` ) app = app ).
    ELSE.
      IF entry-class IS NOT INITIAL.
        DATA(head) = body->ele( `VBox` )->a( n = `class` v = `erpHero erpWorkHead` ).
        head->tag( n = `HTML` ns = `core` )->a( n = `content` v = illustration( COND #( WHEN entry-topic = `Analysis` THEN `CHART` ELSE entry-module ) ) ).
        DATA(meta) = head->ele( `HBox` )->a( n = `alignItems` v = `Center` )->a( n = `wrap` v = `Wrap` ).
        meta->tag( `ObjectStatus` )->a( n = `class` v = `sapUiSmallMarginEnd` )->a( n = `icon` v = entry-icon )->a( n = `state` v = `Information`
            )->a( n = `text` v = |{ entry-module }  /  { entry-topic }| ).
        source_link( parent = meta app = app directory = entry-source_dir ).
        head->tag( `Title` )->a( n = `text` v = title )->a( n = `class` v = `erpTitle`
            )->a( n = `level` v = `H2` )->a( n = `wrapping` v = `true` ).
        head->tag( `Text` )->a( n = `text` v = entry-description )->a( n = `class` v = `erpIntro` ).
      ENDIF.
    ENDIF.
    result = body->ele( `VBox` )->a( n = `class` v = `erpSurface` ).
    IF zcerp_cl_99_lab=>plant-configured = abap_true.
      entry-example = SWITCH #( app
        WHEN `ZCERP_CL_SD_PACK_APP` THEN |Open { zcerp_cl_99_lab=>plant-delivery } to pack P-100 for W100. Select an HU or create one first.|
        WHEN `ZCERP_CL_SD_ORD_APP` THEN |Choose Search with Only open cleared. Open { zcerp_cl_99_lab=>plant-sales } and follow delivery { zcerp_cl_99_lab=>plant-delivery }.|
        WHEN `ZCERP_CL_SD_DLV_APP` THEN |Search for { zcerp_cl_99_lab=>plant-delivery } to check the picks and goods issue for P-100.|
        WHEN `ZCERP_CL_PP_CONF_APP` THEN |Load { zcerp_cl_99_lab=>plant-production } to check operation 0010 and the confirmations from the digital twin.|
        WHEN `ZCERP_CL_QM_LOT_APP` THEN |Search for inspection lot { zcerp_cl_99_lab=>plant-lot } to see the visual decision for P-100.|
        WHEN `ZCERP_CL_CO_ORDER_APP` THEN |Open 400102 and look for W100-{ zcerp_cl_99_lab=>plant-sequence } warehouse operations in the actual costs.|
        ELSE entry-example ).
    ENDIF.
    hint( parent = result text = entry-example ).
    IF entry-module IS NOT INITIAL.
      result->tag( n = `HTML` ns = `core` )->a( n = `content` v =
          |<div class="whInline" data-area="{ entry-module }" data-app="{ entry-class }"></div>| ).
    ENDIF.
  ENDMETHOD.

  METHOD apply_theme.
    page->tag( n = `HTML` ns = `core` )->a( n = `content` v = styles( ) ).
  ENDMETHOD.

  METHOD styles.
    result =
        `<style>` &&
        `.erpPage .erpWrap\{width:min(76rem,92%)!important;margin:2rem auto 3rem\}` &&
        `.erpPage .erpNav\{height:3rem!important;background:var(--sapShellColor,var(--sapPageHeader_Background,#fff));box-shadow:var(--sapContent_HeaderShadow,0 1px ` &&
        `4px #0002);padding-inline:max(4%,50% - 38rem)\}` &&
        `.erpNav .erpRepo\{flex:none;margin-inline-start:.75rem;font-weight:bold\}` &&
        `.erpNav:has(.erpRepo) .erpSearch\{max-width:min(45%,100% - 12.5rem)\}` &&
        `.erpNav .sapMSFI:placeholder-shown+.sapMSFR\{display:none\}` &&
        `@media(max-width:21rem)\{.erpNav .sapMSFI::placeholder\{font-size:.75rem\}\}` &&
        `.erpNav .erpSearch\{width:20rem!important;max-width:45%\}` &&
        `.erpNav .erpHomeIcon\{color:var(--sapBrandColor,#0070f2);margin-inline-end:.375rem\}` &&
        `.erpHero\{position:relative;isolation:isolate;overflow:hidden;padding:1.875rem 2rem;border-radius:var(--sapTile_BorderCornerRadius,1rem);box-shadow:var(--sa` &&
        `pContent_Shadow0,0 1px 4px #0002);background:linear-gradient(105deg,var(--sapTile_Background,#fff) 36%,var(--sapList_SelectionBackgroundColor,#e5f1ff))\}` &&
        `.erpHero>.sapMFlexItem:first-child\{position:absolute;inset:0;pointer-events:none;z-index:-1\}` &&
        `.erpArt\{position:absolute;inset:0 0 0 auto;width:52%;mask-image:linear-gradient(90deg,transparent,#000 22%)\}` &&
        `.erpArt svg\{height:100%;width:100%;overflow:visible\}` &&
        `.erpHero .erpTitle\{font-size:clamp(2rem,3vw,2.625rem);font-weight:bold;line-height:1.2;margin:.5rem 0 .25rem\}` &&
        `.erpHero .erpIntro\{font-size:var(--sapFontLargeSize,1rem);line-height:1.45;max-width:27rem;color:var(--sapContent_LabelColor,#556b82)\}` &&
        `.erpActions\{gap:.5rem;padding-block:.75rem 1rem\}` &&
        `.erpStats\{display:flex;color:var(--sapContent_LabelColor,#556b82);gap:1.25rem;font-size:var(--sapFontSize,.875rem)\}` &&
        `.erpStats span\{display:flex;align-items:baseline;gap:.375rem\}` &&
        `.erpStats span+span\{border-inline-start:1px solid var(--sapGroup_ContentBorderColor,#d9d9d9);padding-inline-start:1.25rem\}` &&
        `.erpStats b\{font-size:var(--sapFontHeader3Size,1.25rem);color:var(--sapTitleColor,#131e29)\}` &&
        `.sapMPage .erpProgress\{position:sticky!important;top:0;z-index:5\}` &&
        `.erpProgress\{margin:0 0 1.25rem;background:var(--sapList_SelectionBackgroundColor,#eaf4ff);border:1px solid var(--sapList_SelectionBorderColor,#91c8f6);border-radius:.875rem;padding:.65rem 1rem\}` &&
        `.erpAppHeading\{gap:.5rem 1rem;margin-bottom:.35rem\}.erpAppHeading>.sapMFlexItem:first-child\{margin-inline-end:auto\}` &&
        `.erpAppHeading .sapMTitle\{font-size:1.5rem;font-weight:bold\}.erpScene .erpAppTip\{color:var(--sapContent_LabelColor,#556b82);line-height:1.45;margin-bottom:1rem\}` &&
        `.erpProgress .erpRail\{border-top:1px solid var(--sapGroup_ContentBorderColor,#c2d7ec);margin-top:.55rem;padding:.4rem 0 0\}` &&
        `.erpProgress.isFolded .erpRail\{display:none\}.whProgress .guideLabel\{font-weight:bold;letter-spacing:.07em;color:var(--sapLinkColor,#0064d9);font-size:.75rem\}` &&
        `.whProgress .guideActions\{display:flex;align-items:center;margin-left:auto;gap:.5rem\}` &&
        `.whProgress .guideActions button\{background:var(--sapButton_Background,#fff);color:var(--sapLinkColor,#0064d9);border:1px solid currentColor;padding:.32rem .6rem\}` &&
        `.whProgress .guideActions .fold\{background:transparent;border-color:transparent;font-weight:normal\}` &&
        `.whProgress .guideActions button:hover\{background:var(--sapButton_Hover_Background,#dceeff)\}` &&
        `.erpProgress .erpRail .isDue .sapMBtnInner\{background:var(--sapTile_Background,#fff);border:1px solid var(--sapLinkColor,#0064d9)\}` &&
        `@media(max-width:46rem)\{.whProgress .guideActions\{margin:0\}.whProgress .guideLabel\{font-size:.7rem\}.erpAppHeading>.sapMFlexItem:first-child\{width:100%\}\}` &&
        `.sapMPage .sapMPageEnableScrolling:has(.erpProgress)\{scroll-padding-top:8.5rem\}` &&
        `@media(max-height:30rem)\{.sapMPage .erpProgress\{position:relative!important\}\}` &&
        `.erpRail\{overflow-x:auto;scrollbar-width:thin;align-items:center;gap:.45rem;padding:.25rem 0\}` &&
        `.erpRail>.sapMFlexItem\{flex:1 0 auto!important;display:flex;align-items:center;gap:.35rem\}` &&
        `.erpRail>.sapMFlexItem:not(:last-child):after\{content:"›";font-size:1.35rem;color:var(--sapContent_LabelColor,#556b82);margin-left:auto\}` &&
        `.erpRail .sapMBtnInner\{border-radius:.5rem\}.erpRail .isViewed .sapMBtnInner\{box-shadow:inset 0 -3px var(--sapLinkColor,#0064d9)\}` &&
        `.erpRail .isDone .sapMBtnContent:after\{content:" ✓";font-weight:bold;color:var(--sapPositiveTextColor,#18803e)\}` &&
        `.erpRail .isDue .sapMBtnInner\{font-weight:bold\}` &&
        `.erpProgress .erpRail .isHeld .sapMBtnInner\{background:var(--sapErrorBackground,#ffebeb);color:var(--sapNegativeTextColor,#b00)\}` &&
        `.whProgress\{display:flex;flex-wrap:wrap;gap:.4rem .8rem;align-items:center;font-size:.875rem;line-height:1.5;color:var(--sapContent_LabelColor,#556b82)\}` &&
        `.whProgress b\{color:var(--sapTitleColor,#131e29)\}.whProgress button\{margin-left:auto;background:var(--sapButton_Emphasized_Background,#0064d9);color:white\}` &&
        `.whProgress button\{border:0;border-radius:.5rem;padding:.4rem .8rem;font:inherit;font-weight:bold;cursor:pointer\}` &&
        `@media(max-width:46rem)\{.erpProgress\{padding:.5rem .75rem;margin-bottom:.6rem\}.whProgress button\{margin-left:0\}.erpRail\{gap:.15rem\}\}` &&
        `.erpJourney\{background:var(--sapTile_Background,#fff);border-radius:1rem;box-shadow:var(--sapContent_Shadow0);padding:.75rem .5rem\}` &&
        `.erpJourney>.sapMFlexItem\{flex:1 1 0!important;min-width:0;position:relative\}` &&
        `.erpJourney .sapMBtn\{width:100%;height:5.5rem!important;padding:0\}` &&
        `.erpJourney .sapMBtnInner\{display:flex;flex-direction:column;align-items:center;justify-content:center;gap:.45rem;height:100%!important;padding:0!important\}` &&
        `.erpJourney .sapMBtnIcon\{max-height:none!important;min-width:0!important;padding:0!important;flex:none!important;box-sizing:border-box!important;display:grid!important;place-items:center\}` &&
        `.erpJourney .sapMBtnIcon\{position:static!important;margin:0!important;width:2.8rem!important;height:2.8rem!important;line-height:2.8rem!important\}` &&
        `.erpJourney .sapMBtnIcon\{background:var(--sapButton_Emphasized_Background,#0064d9);color:white!important;border-radius:50%;font-size:1.35rem!important\}` &&
        `.erpJourney .sapMFlexItem:not(:first-child) .sapMBtnIcon\{background:var(--sapList_SelectionBackgroundColor,#e5f2ff);color:var(--sapLinkColor,#0064d9)!important\}` &&
        `.erpJourney .sapMBtnContent\{line-height:1.25rem!important;font-weight:600\}` &&
        `.erpJourney>.sapMFlexItem:not(:last-child):after,.erpJourney>.sapMFlexItem:not(:last-child):before\{content:"";position:absolute;top:34%;pointer-events:none;z-index:2\}` &&
        `.erpJourney>.sapMFlexItem:not(:last-child):after\{left:72%;width:56%;border-top:2px solid #91c8f6\}` &&
        `.erpJourney>.sapMFlexItem:not(:last-child):before\{left:128%;width:.38rem;height:.38rem;border:solid #91c8f6\}` &&
        `.erpJourney>.sapMFlexItem:not(:last-child):before\{border-width:2px 2px 0 0;transform:translate(-100%,-38%) rotate(45deg)\}` &&
        `@media(max-width:54rem)\{.erpJourney\{flex-direction:column;padding:.5rem\}.erpJourney>.sapMFlexItem\{flex:auto!important\}` &&
        `.erpJourney .sapMBtn\{height:3.35rem!important\}.erpJourney .sapMBtnInner\{flex-direction:row;justify-content:flex-start;padding:0 .75rem!important;gap:.85rem\}` &&
        `.erpJourney .sapMBtnIcon\{height:2.2rem!important;width:2.2rem!important;line-height:2.2rem!important;font-size:1.1rem!important\}` &&
        `.erpJourney>.sapMFlexItem:not(:last-child):after\{width:0;height:1.1rem;border-left:2px solid #91c8f6;top:83%;left:1.85rem\}` &&
        `.erpJourney>.sapMFlexItem:not(:last-child):before\{display:none\}\}` &&
        `.erpRow\{align-items:center;justify-content:space-between;margin:1rem 0 .5rem\}` &&
        `.erpRow .sapMTitle\{font-weight:bold\}` &&
        `.erpGrid\{display:grid!important;grid-template-columns:repeat(3,minmax(0,1fr));gap:1rem\}` &&
        `.erpGrid>.sapMFlexItem\{min-width:0\}` &&
        `.erpModules\{grid-template-columns:repeat(5,minmax(0,1fr))\}` &&
        `.erpModules .erpTile\{width:100%;margin:0\}` &&
        `.erpPick,.erpResults\{border-radius:var(--sapTile_BorderCornerRadius,1rem);overflow:hidden;box-shadow:var(--sapContent_Shadow0,0 1px 4px #0002)\}` &&
        `.erpFeature\{display:flex;flex-direction:column;justify-content:center;gap:.35rem;min-height:7.25rem;padding-inline:1.25rem 6rem;position:relative;color:var` &&
        `(--sapContent_LabelColor,#556b82);font-size:var(--sapFontSize,.875rem)\}` &&
        `.erpFeature small\{font-size:var(--sapFontSmallSize,.75rem)\}` &&
        `.erpFeature strong\{color:var(--sapTitleColor,#131e29);font-size:var(--sapFontHeader4Size,1.125rem)\}` &&
        `.erpFeature svg\{position:absolute;width:5.25rem;right:.875rem;top:10%;height:80%\}` &&
        `@media(max-width:70rem)\{.erpModules\{grid-template-columns:repeat(4,minmax(0,1fr))\}.erpArt\{width:46%\}.erpFeature\{padding-inline:1rem 5rem\}.erpFeature ` &&
        `svg\{width:4rem\}.erpHero .erpIntro\{max-width:24rem\}\}` &&
        `@media(max-width:57rem)\{.erpModules\{grid-template-columns:repeat(3,minmax(0,1fr))\}.erpPicks\{grid-template-columns:1fr\}.erpFeature\{min-height:6rem\}.er` &&
        `pArt\{width:41%\}.erpArt svg\{overflow:hidden\}\}` &&
        `@media(max-width:46rem)\{.erpPage .erpWrap\{margin:1.5rem auto\}.erpHero\{padding:1.25rem\}.erpHero .erpTitle\{font-size:1.75rem\}.erpHero .erpIntro\{font-s` &&
        `ize:.875rem\}.erpArt\{width:100%;height:10.5rem;top:auto;bottom:4.75rem;mask-image:linear-gradient(transparent,#000 12%,#000 88%,transparent)\}.erpActions\{` &&
        `padding-block:.5rem 11.5rem;gap:.25rem\}.erpStats\{justify-content:space-between;gap:.25rem;font-size:.8125rem\}.erpStats span\{flex-direction:column;gap:.1` &&
        `rem\}.erpStats span+span\{padding-inline-start:.75rem\}.erpGrid\{gap:.75rem\}.erpModules\{grid-template-columns:repeat(2,minmax(0,1fr))\}.erpRow\{margin:.75` &&
        `rem 0 .25rem\}.erpRow .sapMTitle\{font-size:1rem\}.erpNav .erpHomeIcon\{display:none\}.erpNav .sapMTitle\{font-size:1rem\}.erpFeature svg\{width:4.75rem\}.e` &&
        `rpFeature\{padding-right:6rem\}\}` &&
        `@media(max-width:26rem)\{.erpHero\{padding:1rem\}.erpActions .sapMBtnIcon\{display:none\}.erpRow .sapMBtnIcon\{display:none\}.erpRow .sapMBtnInner,.erpActio` &&
        `ns .sapMBtnInner\{padding-inline:.5rem!important\}.erpNav .sapMTitle\{font-size:.9375rem\}\}` &&
        `@media(max-width:22rem)\{.erpModules\{grid-template-columns:1fr\}.erpHero .erpTitle\{font-size:1.5rem\}\}` &&
        `.erpModules .sapMGTSubHdrTxt,.erpModules .sapMGTSubHdrTxt .sapMText\{white-space:normal!important;height:auto!important;line-height:1.15!important\}` &&
        `.erpPage .erpBanner\{padding:1.55rem 2rem;min-height:8.5rem;justify-content:center\}` &&
          `.erpBanner .erpTitle\{font-size:clamp(1.6rem,2.4vw,2.125rem);max-width:100%;margin-bottom:.4rem\}` &&
          `.erpBanner .erpIntro\{max-width:34rem\}` &&
          `.erpBanner .erpArt\{width:39%;right:3%\}` &&
          `.erpBanner .erpStats\{margin-top:.75rem\}` &&
          `.erpBanner .erpActions\{padding-bottom:0\}` &&
          `.erpPage .erpSection\{margin:1.5rem 0 .875rem;font-weight:bold\}` &&
          `.erpPage .erpDeck\{grid-template-columns:repeat(3,minmax(0,1fr))\}` &&
          `.erpDeck .erpPick,.erpDeck .erpPick ul,.erpDeck .erpPick li\{height:100%\}` &&
          `.erpDeck .erpPick li\{min-height:6.25rem;padding:1rem\}` &&
          `.erpCardLine\{align-items:center;gap:1rem;width:100%\}` &&
          `.erpCardLine>.sapMFlexItem:last-child\{min-width:0\}` &&
          `.erpCardLine .erpName\{color:var(--sapTitleColor,#131e29);font-size:var(--sapFontLargeSize,1rem);font-weight:bold;line-height:1.3\}` &&
          `.erpCardLine .erpDetail\{color:var(--sapContent_LabelColor,#556b82);line-height:1.35;margin-top:.25rem\}` &&
          `.erpCardLine .erpGlyph\{color:var(--sapInformativeColor,#0064d9);background:var(--sapList_SelectionBackgroundColor,#e5f1ff);border-radius:.875rem;box-sizing` &&
          `:border-box;display:grid;place-items:center;height:3rem;width:3rem\}` &&
          `.erpLabDeck>.sapMFlexItem:nth-child(3n+2) .erpGlyph\{background:var(--sapLegendBackgroundColor7,#f1ecff);color:var(--sapLegendColor7,#7141c1)\}` &&
          `.erpLabDeck>.sapMFlexItem:nth-child(3n) .erpGlyph\{background:var(--sapSuccessBackground,#e5f6ed);color:var(--sapPositiveColor,#188918)\}` &&
          `.erpPage .erpFlow\{margin-top:1.25rem;overflow:hidden;border-radius:var(--sapTile_BorderCornerRadius,1rem);background:var(--sapTile_Background,#fff);box-sha` &&
          `dow:var(--sapContent_Shadow0,0 1px 4px #0002)\}` &&
          `.erpFlow .sapMPanelContent\{overflow:auto\}` &&
          `.erpPage .erpScene\{padding:1.25rem;background:var(--sapTile_Background,#fff);border-radius:var(--sapTile_BorderCornerRadius,1rem);box-shadow:var(--sapConte` &&
          `nt_Shadow0,0 1px 4px #0002)\}` &&
          `.erpPage .erpScene .sapMFlexItem\{min-width:0\}` &&
          `@media(max-width:68rem)\{.erpPage .erpDeck\{grid-template-columns:repeat(2,minmax(0,1fr))\}.erpBanner .erpIntro\{max-width:55%\}.erpBanner .erpTitle\{max-wi` &&
          `dth:60%\}\}` &&
          `@media(max-width:46rem)\{.erpPage .erpDeck\{grid-template-columns:1fr\}.erpPage .erpBanner\{padding:1.25rem;min-height:0\}.erpBanner .erpTitle,.erpBanner .e` &&
          `rpIntro\{max-width:100%\}.erpBanner .erpArt\{display:none\}.erpPage .erpScene\{padding:.75rem\}.erpDeck .erpPick li\{padding:.875rem;min-height:5rem\}.erpPa` &&
          `ge .erpSection\{margin:1.25rem 0 .625rem\}.erpBanner .erpStats span+span\{padding-inline-start:.5rem\}.erpBanner .erpStats\{font-size:.75rem\}.erpBanner .er` &&
          `pStats b\{font-size:1rem\}\}` &&
          `.erpPage .erpBanner .erpArt\{right:0;width:42%\}` &&
          `.erpPage .erpFlow .sapMPanelContent\{overflow-x:auto;overscroll-behavior-x:contain\}` &&
          `.erpFlow .erpDiagram\{min-width:45rem\}` &&
          `.erpFlow .erpDiagramWide\{min-width:68rem\}` &&
          `.erpBanner .erpStats\{flex-wrap:wrap\}` &&
          `@media(max-width:46rem)\{.erpBanner .erpModuleStats\{justify-content:flex-start;gap:1.25rem\}.erpBanner .erpModuleStats span\{flex-direction:row;align-items` &&
          `:baseline;gap:.375rem\}.erpBanner .erpModuleStats span+span\{padding-inline-start:1.25rem\}\}` &&
          `.erpWork .sapMPageHeader .sapMBar\{background:var(--sapShellColor,#fff)\}` &&
          `.erpWork>.sapMPageHeader .sapMTitle\{font-weight:bold;font-size:var(--sapFontHeader4Size,1.125rem)\}` &&
          `.erpHint\{display:flex;gap:.625rem;align-items:flex-start;padding:.75rem 1rem;margin-bottom:1rem;border-radius:.625rem;background:var(--sapInformationBackground,#e5f1ff)\}` &&
          `.erpHint .sapUiIcon\{color:var(--sapInformativeColor,#0064d9);line-height:1.4rem\}.erpHint .sapMText\{line-height:1.4rem;color:var(--sapTextColor,#131e29)\}` &&
          `.erpHint>.sapMFlexItem:last-child\{min-width:0\}.erpWork .erpBody\{margin:1.5rem auto 2.5rem;width:min(76rem,92%)!important\}` &&
          `.erpWork .erpWorkHead\{padding:1.25rem 1.625rem;margin-bottom:1rem\}` &&
          `.erpWork .erpWorkHead .erpTitle\{font-size:var(--sapFontHeader2Size,1.5rem);margin:.35rem 0 .25rem\}` &&
          `.erpWork .erpWorkHead .erpIntro\{font-size:var(--sapFontSize,.875rem);max-width:62%\}` &&
          `.erpWork .erpWorkHead .erpArt\{width:37%;right:0\}` &&
          `.erpWork .erpSurface\{padding:1.25rem;min-width:0;overflow-x:auto;background:var(--sapGroup_ContentBackground,var(--sapTile_Background,#fff));box-shadow:var` &&
          `(--sapContent_Shadow0,0 1px 4px #0002);border-radius:var(--sapTile_BorderCornerRadius,1rem)\}` &&
          `.erpWork .erpSurface .sapMPanel\{border-radius:var(--sapElement_BorderCornerRadius,.5rem)\}` &&
          `.erpWork .erpSurface .sapMPanelHdr,.erpWork .erpSurface .sapMTB .sapMTitle\{font-weight:bold\}` &&
          `.erpWork .erpSurface .sapMListTblRow.sapMLIBSelected .sapMListTblCell\{background:var(--sapList_SelectionBackgroundColor,#e5f1ff)\}` &&
          `.erpWork .erpSurface .sapMPanelContent\{overflow-x:auto\}` &&
          `.erpWork .erpSurface .sapMListTblCell .sapMLnk\{font-weight:600\}` &&
          `.erpWork .erpSurface .sapMITBHead\{padding-left:.25rem\}` &&
          `.erpWork .erpSurface .sapMPanelWrappingDivTb\{background:var(--sapGroup_TitleBackground,#fff)\}` &&
          `.erpWork .erpHandheld\{max-width:42rem\}` &&
          `.erpWork .erpHandheld .erpSurface\{border-top:.25rem solid var(--sapBrandColor,#0070f2)\}` &&
          `.erpWork .erpHandheld .sapMInputBase\{min-height:2.5rem\}` &&
          `.erpWork .erpHandheld .sapMInputBaseContentWrapper\{min-height:2.125rem\}` &&
          `.erpWork .erpHandheld .sapMBtn\{min-height:2.5rem\}` &&
          `.erpWork .erpHandheld .sapMBtnInner\{min-height:2.125rem;display:flex;align-items:center;justify-content:center\}` &&
          `.erpWork .erpHandheld .sapMBtnIcon\{line-height:2.125rem\}` &&
          `.erpWork .erpHandheld .sapMGT\{margin:.25rem\}` &&
          `.erpWork .erpHandheld .sapMList\{border-radius:.75rem;overflow:hidden\}` &&
          `.erpWork .erpHandheld .sapMList .sapMLIB\{min-height:3.25rem\}` &&
          `.erpWork .erpHandheld .sapMList .sapMSLIIcon\{color:var(--sapBrandColor,#0070f2)\}` &&
          `.erpWork .erpHandheld .sapMTitle\{font-weight:bold\}` &&
          `.erpMonitor .sapMITB,.erpMonitor .sapMList,.erpStudio .sapMTB\{box-shadow:var(--sapContent_Shadow0,0 1px 4px #0002);border-radius:var(--sapTile_BorderCorner` &&
          `Radius,1rem);background:var(--sapTile_Background,#fff)\}` &&
          `.erpMonitor .erpKpis>.sapMFlexItem\{flex:1;background:var(--sapTile_Background,#fff);border-radius:.875rem;box-shadow:var(--sapContent_Shadow0,0 1px 4px #00` &&
          `02);margin:0 .375rem .75rem;padding:.75rem 1rem\}` &&
          `.erpMonitor .erpKpis .sapMTitle\{font-weight:bold;color:var(--sapInformativeColor,#0064d9)\}` &&
          `.erpStudio .sapMPageScroll\{padding:1rem;box-sizing:border-box\}` &&
          `@media(max-width:70rem)\{.erpWork .erpWorkHead .erpTitle\{max-width:65%\}\}` &&
          `@media(max-width:46rem)\{.erpWork .erpBody\{width:95%!important;margin:.875rem auto 1.5rem\}.erpWork .erpSurface\{padding:.875rem\}.erpWork .erpWorkHead\{pa` &&
          `dding:.875rem 1rem;margin-bottom:.75rem\}.erpWork .erpWorkHead .erpArt,.erpWork .erpWorkHead .erpIntro\{display:none\}.erpWork .erpWorkHead .erpTitle\{max-w` &&
          `idth:100%;margin-bottom:0;font-size:1.25rem\}.erpWork .erpHandheld .erpSurface\{padding:.75rem\}.erpStudio .sapMPageScroll\{padding:.5rem\}.erpMonitor .erpK` &&
          `pis>.sapMFlexItem\{padding:.5rem\}\}` &&
          `.erpWork .erpBody>.sapMFlexItem\{min-width:0\}` &&
          `.erpWork .erpMeasures\{display:grid!important;grid-template-columns:repeat(auto-fit,minmax(12rem,1fr));gap:.75rem;margin:1rem 0\}` &&
          `.erpWork .erpMeasures>.sapMFlexItem\{padding:.875rem 1rem;min-width:0;border-radius:.875rem;background:var(--sapList_SelectionBackgroundColor,#e5f1ff)\}` &&
          `.erpWork .erpMeasures .sapMObjectNumber\{font-size:var(--sapFontHeader3Size,1.25rem);color:var(--sapInformativeColor,#0064d9);line-height:1.5\}` &&
          `.erpWork .erpMeasures .sapMObjectNumberUnit\{font-size:.875rem\}` &&
          `.erpWork .erpMeasures .sapMVBox\{width:100%!important;margin:0!important\}` &&
          `.erpWork .erpCharts\{display:grid!important;grid-template-columns:repeat(2,minmax(0,1fr));gap:1rem;margin-block:1rem\}` &&
          `.erpWork .erpCharts>.sapMFlexItem\{min-width:0\}` &&
          `.erpWork .erpCharts .sapMPanel\{width:100%!important;margin:0!important;border-radius:.875rem;box-shadow:var(--sapContent_Shadow0,0 1px 4px #0002)\}` &&
          `.erpWork .erpCharts .sapMPanelHdr\{font-size:1rem\}` &&
          `.erpWork .erpThree>.sapMFlexItem:last-child\{grid-column:1/-1\}` &&
          `.erpWork .erpSurface>.sapMFlexItem+.sapMFlexItem\{margin-top:.5rem\}` &&
          `.erpWork .erpSurface .sapMListTblHeaderCell\{background:var(--sapList_HeaderBackground,#f5f6f7);border-bottom:1px solid var(--sapList_BorderColor,#d9d9d9)\}` &&
          `.erpWork .erpSurface .sapMListTbl .sapMListTblCell\{padding-block:.5rem\}` &&
          `.erpWork .erpSurface .sapMListTbl\{border-bottom:1px solid var(--sapList_BorderColor,#d9d9d9)\}` &&
          `.erpWork .erpSurface .sapMListTblRow:hover .sapMListTblCell\{background:var(--sapList_Hover_Background,#f5f6f7)\}` &&
          `.erpMonitor .erpKpis\{display:grid!important;grid-template-columns:repeat(auto-fit,minmax(9.5rem,1fr));gap:.4rem;padding-bottom:.5rem\}` &&
          `.erpMonitor .erpKpis>.sapMFlexItem\{padding:.5rem .75rem;margin:0;min-width:0\}` &&
          `.erpMonitor .erpKpis .sapMVBox\{margin:0!important\}` &&
          `.erpMonitor .erpKpis .sapMLabel\{white-space:normal\}` &&
          `.erpMonitor .erpKpis .sapMTitle\{font-size:1rem\}` &&
          `.erpWork .erpMobileMenu .sapMLIB\{border-radius:.65rem;box-shadow:var(--sapContent_Shadow0,0 1px 4px #0002);margin:.5rem .125rem\}` &&
          `.erpWork .erpMobileMenu .sapMSLITitleOnly\{font-weight:bold;font-size:1rem\}` &&
          `.erpWork .erpMobileMenu .sapMSLIIcon\{color:var(--sapBrandColor,#0070f2)\}` &&
          `@media(max-width:57rem)\{.erpWork .erpCharts\{grid-template-columns:minmax(0,1fr)\}.erpWork .erpMeasures\{grid-template-columns:repeat(2,minmax(0,1fr))\}\}` &&
          `@media(max-width:46rem)\{.erpWork .erpMeasures>.sapMFlexItem\{padding:.625rem\}.erpWork .erpMeasures .sapMObjectNumber\{font-size:1rem\}.erpWork .erpHandhel` &&
          `d .sapMList\{overflow:visible\}\}` &&
          `.erpHandheld .sapMSLIInfo\{flex-shrink:0;min-width:4rem;text-align:end;color:var(--sapInformativeColor,#0064d9);font-weight:bold\}` &&
          `.erpHandheld .sapMSLITitleOnly,.erpHandheld .sapMSLITitle\{white-space:normal;line-height:1.35\}` &&
          `.erpHandheld .sapMSLI\{height:auto;padding-block:.625rem\}` &&
          `.erpHandheld .sapMGHLI,.erpHandheld .erpScanResult\{background:var(--sapList_SelectionBackgroundColor,#e5f1ff);color:var(--sapTitleColor,#131e29)\}` &&
          `</style>`.
  ENDMETHOD.

  METHOD illustration.
    CASE area.
      WHEN `LAB`.
        result =
          `<polygon points="173.2,154.0 383.3,253.6 383.3,243.6 173.2,144.0" fill="#102e60" stroke="#75d9ff" stroke-width="0.75"/><polygon points="539.0,179.7 383.3,253.6 383.3,243.` &&
          `6 539.0,169.7" fill="#091f4c" stroke="#75d9ff" stroke-width="0.75"/><polygon points="329.0,70.0 539.0,169.7 383.3,243.6 173.2,144.0" fill="#12396c" stroke="#75d9ff" strok` &&
          `e-width="0.75"/><polygon points="173.2,144.0 383.3,243.6 383.3,240.6 173.2,141.0" fill="#153e92" stroke="#75d9ff" stroke-width="0.75"/><polygon points="539.0,169.7 383.3,` &&
          `243.6 383.3,240.6 539.0,166.7" fill="#0d2f73" stroke="#75d9ff" stroke-width="0.75"/><polygon points="329.0,67.0 539.0,166.7 383.3,240.6 173.2,141.0" fill="#2d7fe7" stroke` &&
          `="#75d9ff" stroke-width="0.75"/><polyline points="338.4,71.5 182.7,145.4" fill="none" stroke="#63aeff" stroke-width="0.8"/><polyline points="385.6,93.9 229.9,167.8" fill=` &&
          `"none" stroke="#63aeff" stroke-width="0.8"/><polyline points="432.8,116.3 277.1,190.2" fill="none" stroke="#63aeff" stroke-width="0.8"/><polyline points="480.0,138.7 324.` &&
          `3,212.6" fill="none" stroke="#63aeff" stroke-width="0.8"/><polyline points="527.2,161.1 371.5,235.0" fill="none" stroke="#63aeff" stroke-width="0.8"/><polyline points="31` &&
          `9.6,71.5 529.6,171.2" fill="none" stroke="#63aeff" stroke-width="0.8"/><polyline points="272.4,93.9 482.4,193.6" fill="none" stroke="#63aeff" stroke-width="0.8"/><polylin` &&
          `e points="225.2,116.3 435.2,216.0" fill="none" stroke="#63aeff" stroke-width="0.8"/><polyline points="178.0,138.7 388.0,238.4" fill="none" stroke="#63aeff" stroke-width="` &&
          `0.8"/><polygon points="325.5,93.5 477.7,165.7 477.7,71.7 325.5,-0.5" fill="#153e92" stroke="#75d9ff" stroke-width="0.75"/><polygon points="488.3,160.7 477.7,165.7 477.7,7` &&
          `1.7 488.3,66.7" fill="#0d2f73" stroke="#75d9ff" stroke-width="0.75"/><polygon points="336.1,-5.6 488.3,66.7 477.7,71.7 325.5,-0.5" fill="#2d7fe7" stroke="#75d9ff" stroke-` &&
          `width="0.75"/><polygon points="331.4,89.3 470.6,155.4 470.6,72.4 331.4,6.3" fill="#0e2e67" stroke="#75d9ff" stroke-width="0.75"/><polyline points="338.4,77.6 464.7,137.6"` &&
          ` fill="none" stroke="#2861b6" stroke-width="0.8"/><polyline points="338.4,62.6 464.7,122.6" fill="none" stroke="#2861b6" stroke-width="0.8"/><polyline points="338.4,47.6 ` &&
          `464.7,107.6" fill="none" stroke="#2861b6" stroke-width="0.8"/><polyline points="338.4,32.6 464.7,92.6" fill="none" stroke="#2861b6" stroke-width="0.8"/><polyline points="` &&
          `338.4,65.6 353.8,77.9 369.1,72.2 384.5,76.5 399.8,92.8 415.1,79.0 430.5,92.3 445.8,81.6 461.2,83.9" fill="none" stroke="#65ffe8" stroke-width="3"/><circle cx="369.1" cy="` &&
          `72.2" r="3" fill="white"/><circle cx="415.1" cy="79.0" r="3" fill="white"/><circle cx="445.8" cy="81.6" r="3" fill="white"/><polygon points="248.8,129.9 401.0,202.1 401.0` &&
          `,197.1 248.8,124.9" fill="#5db8f5" stroke="#75d9ff" stroke-width="0.75"/><polygon points="477.7,165.7 401.0,202.1 401.0,197.1 477.7,160.7" fill="#387ae1" stroke="#75d9ff"` &&
          ` stroke-width="0.75"/><polygon points="325.5,88.5 477.7,160.7 401.0,197.1 248.8,124.9" fill="#bceaff" stroke="#75d9ff" stroke-width="0.75"/><polyline points="327.8,98.7 4` &&
          `54.1,158.6" fill="none" stroke="#1653aa" stroke-width="5"/><polyline points="314.8,104.8 441.1,164.8" fill="none" stroke="#1653aa" stroke-width="5"/><polyline points="301` &&
          `.9,111.0 428.1,170.9" fill="none" stroke="#1653aa" stroke-width="5"/><polygon points="307.8,147.2 353.8,169.0 353.8,167.0 307.8,145.2" fill="#153e92" stroke="#75d9ff" str` &&
          `oke-width="0.75"/><polygon points="373.8,159.5 353.8,169.0 353.8,167.0 373.8,157.5" fill="#0d2f73" stroke="#75d9ff" stroke-width="0.75"/><polygon points="327.8,135.6 373.` &&
          `8,157.5 353.8,167.0 307.8,145.2" fill="#2d7fe7" stroke="#75d9ff" stroke-width="0.75"/><polygon points="233.4,145.0 268.8,161.8 268.8,131.8 233.4,115.0" fill="#27cfc3" str` &&
          `oke="#75d9ff" stroke-width="0.75"/><polygon points="304.2,145.0 268.8,161.8 268.8,131.8 304.2,115.0" fill="#168caa" stroke="#75d9ff" stroke-width="0.75"/><polygon points=` &&
          `"268.8,98.2 304.2,115.0 268.8,131.8 233.4,115.0" fill="#83ffe8" stroke="#75d9ff" stroke-width="0.75"/><polygon points="337.3,189.8 372.7,206.6 372.7,176.6 337.3,159.8" fi` &&
          `ll="#153e92" stroke="#75d9ff" stroke-width="0.75"/><polygon points="408.1,189.8 372.7,206.6 372.7,176.6 408.1,159.8" fill="#0d2f73" stroke="#75d9ff" stroke-width="0.75"/>` &&
          `<polygon points="372.7,143.0 408.1,159.8 372.7,176.6 337.3,159.8" fill="#2d7fe7" stroke="#75d9ff" stroke-width="0.75"/><polygon points="268.8,166.4 304.2,183.2 304.2,153.` &&
          `2 268.8,136.4" fill="#5db8f5" stroke="#75d9ff" stroke-width="0.75"/><polygon points="339.6,166.4 304.2,183.2 304.2,153.2 339.6,136.4" fill="#387ae1" stroke="#75d9ff" stro` &&
          `ke-width="0.75"/><polygon points="304.2,119.6 339.6,136.4 304.2,153.2 268.8,136.4" fill="#bceaff" stroke="#75d9ff" stroke-width="0.75"/><polygon points="359.7,139.6 395.1` &&
          `,156.4 395.1,126.4 359.7,109.6" fill="#27cfc3" stroke="#75d9ff" stroke-width="0.75"/><polygon points="430.5,139.6 395.1,156.4 395.1,126.4 430.5,109.6" fill="#168caa" stro` &&
          `ke="#75d9ff" stroke-width="0.75"/><polygon points="395.1,92.8 430.5,109.6 395.1,126.4 359.7,109.6" fill="#83ffe8" stroke="#75d9ff" stroke-width="0.75"/>`.
      WHEN `SD` OR `MM`.
        result =
          `<polygon points="173.2,154.0 383.3,253.6 383.3,243.6 173.2,144.0" fill="#102e60" stroke="#75d9ff" stroke-width="0.75"/><polygon points="539.0,179.7 383.3,253.6 383.3,243.` &&
          `6 539.0,169.7" fill="#091f4c" stroke="#75d9ff" stroke-width="0.75"/><polygon points="329.0,70.0 539.0,169.7 383.3,243.6 173.2,144.0" fill="#12396c" stroke="#75d9ff" strok` &&
          `e-width="0.75"/><polygon points="173.2,144.0 383.3,243.6 383.3,240.6 173.2,141.0" fill="#153e92" stroke="#75d9ff" stroke-width="0.75"/><polygon points="539.0,169.7 383.3,` &&
          `243.6 383.3,240.6 539.0,166.7" fill="#0d2f73" stroke="#75d9ff" stroke-width="0.75"/><polygon points="329.0,67.0 539.0,166.7 383.3,240.6 173.2,141.0" fill="#2d7fe7" stroke` &&
          `="#75d9ff" stroke-width="0.75"/><polyline points="338.4,71.5 182.7,145.4" fill="none" stroke="#63aeff" stroke-width="0.8"/><polyline points="385.6,93.9 229.9,167.8" fill=` &&
          `"none" stroke="#63aeff" stroke-width="0.8"/><polyline points="432.8,116.3 277.1,190.2" fill="none" stroke="#63aeff" stroke-width="0.8"/><polyline points="480.0,138.7 324.` &&
          `3,212.6" fill="none" stroke="#63aeff" stroke-width="0.8"/><polyline points="527.2,161.1 371.5,235.0" fill="none" stroke="#63aeff" stroke-width="0.8"/><polyline points="31` &&
          `9.6,71.5 529.6,171.2" fill="none" stroke="#63aeff" stroke-width="0.8"/><polyline points="272.4,93.9 482.4,193.6" fill="none" stroke="#63aeff" stroke-width="0.8"/><polylin` &&
          `e points="225.2,116.3 435.2,216.0" fill="none" stroke="#63aeff" stroke-width="0.8"/><polyline points="178.0,138.7 388.0,238.4" fill="none" stroke="#63aeff" stroke-width="` &&
          `0.8"/><polygon points="229.9,109.5 403.3,191.8 403.3,182.8 229.9,100.5" fill="#102e60" stroke="#75d9ff" stroke-width="0.75"/><polygon points="476.5,157.1 403.3,191.8 403.` &&
          `3,182.8 476.5,148.1" fill="#091f4c" stroke="#75d9ff" stroke-width="0.75"/><polygon points="303.0,65.8 476.5,148.1 403.3,182.8 229.9,100.5" fill="#12396c" stroke="#75d9ff"` &&
          ` stroke-width="0.75"/><polygon points="229.9,100.5 343.2,154.3 343.2,85.3 229.9,31.5" fill="#5db8f5" stroke="#75d9ff" stroke-width="0.75"/><polygon points="416.3,119.6 34` &&
          `3.2,154.3 343.2,85.3 416.3,50.6" fill="#387ae1" stroke="#75d9ff" stroke-width="0.75"/><polygon points="303.0,-3.2 416.3,50.6 343.2,85.3 229.9,31.5" fill="#bceaff" stroke=` &&
          `"#75d9ff" stroke-width="0.75"/><polyline points="239.3,99.0 239.3,44.0" fill="none" stroke="#c6ebff" stroke-width="3"/><polyline points="254.7,106.3 254.7,51.3" fill="non` &&
          `e" stroke="#c6ebff" stroke-width="3"/><polyline points="270.0,113.6 270.0,58.6" fill="none" stroke="#c6ebff" stroke-width="3"/><polyline points="285.3,120.8 285.3,65.8" f` &&
          `ill="none" stroke="#c6ebff" stroke-width="3"/><polyline points="300.7,128.1 300.7,73.1" fill="none" stroke="#c6ebff" stroke-width="3"/><polyline points="316.0,135.4 316.0` &&
          `,80.4" fill="none" stroke="#c6ebff" stroke-width="3"/><polyline points="331.4,142.7 331.4,87.7" fill="none" stroke="#c6ebff" stroke-width="3"/><polygon points="350.2,157.` &&
          `6 406.9,184.5 406.9,139.5 350.2,112.6" fill="#153e92" stroke="#75d9ff" stroke-width="0.75"/><polygon points="480.0,149.8 406.9,184.5 406.9,139.5 480.0,104.8" fill="#0d2f7` &&
          `3" stroke="#75d9ff" stroke-width="0.75"/><polygon points="423.4,77.9 480.0,104.8 406.9,139.5 350.2,112.6" fill="#2d7fe7" stroke="#75d9ff" stroke-width="0.75"/><polygon po` &&
          `ints="473.0,134.2 414.0,162.2 414.0,141.2 473.0,113.2" fill="#103778" stroke="#75d9ff" stroke-width="0.75"/><polygon points="357.3,142.0 396.3,160.5 396.3,139.5 357.3,121` &&
          `.0" fill="#103778" stroke="#75d9ff" stroke-width="0.75"/><circle cx="253.5" cy="124.0" r="17" fill="#102b63"/><circle cx="253.5" cy="124.0" r="11" fill="#519bf7"/><circle` &&
          ` cx="253.5" cy="124.0" r="6" fill="#ddf5ff"/><circle cx="312.5" cy="152.0" r="17" fill="#102b63"/><circle cx="312.5" cy="152.0" r="11" fill="#519bf7"/><circle cx="312.5" ` &&
          `cy="152.0" r="6" fill="#ddf5ff"/><circle cx="377.4" cy="182.8" r="17" fill="#102b63"/><circle cx="377.4" cy="182.8" r="11" fill="#519bf7"/><circle cx="377.4" cy="182.8" r` &&
          `="6" fill="#ddf5ff"/><polygon points="462.3,156.2 464.7,157.3 464.7,152.3 462.3,151.2" fill="#27cfc3" stroke="#75d9ff" stroke-width="0.75"/><polygon points="473.0,153.4 4` &&
          `64.7,157.3 464.7,152.3 473.0,148.4" fill="#168caa" stroke="#75d9ff" stroke-width="0.75"/><polygon points="470.6,147.3 473.0,148.4 464.7,152.3 462.3,151.2" fill="#83ffe8" ` &&
          `stroke="#75d9ff" stroke-width="0.75"/><polygon points="410.4,180.8 412.8,182.0 412.8,177.0 410.4,175.8" fill="#27cfc3" stroke="#75d9ff" stroke-width="0.75"/><polygon poin` &&
          `ts="421.0,178.0 412.8,182.0 412.8,177.0 421.0,173.0" fill="#168caa" stroke="#75d9ff" stroke-width="0.75"/><polygon points="418.7,171.9 421.0,173.0 412.8,177.0 410.4,175.8` &&
          `" fill="#83ffe8" stroke="#75d9ff" stroke-width="0.75"/><polygon points="275.9,184.1 310.1,200.3 310.1,171.3 275.9,155.1" fill="#27cfc3" stroke="#75d9ff" stroke-width="0.7` &&
          `5"/><polygon points="344.3,184.1 310.1,200.3 310.1,171.3 344.3,155.1" fill="#168caa" stroke="#75d9ff" stroke-width="0.75"/><polygon points="310.1,138.8 344.3,155.1 310.1,` &&
          `171.3 275.9,155.1" fill="#83ffe8" stroke="#75d9ff" stroke-width="0.75"/><polyline points="327.2,147.0 293.0,163.2 293.0,173.9" fill="none" stroke="#e5fffa" stroke-width="` &&
          `2"/><polygon points="312.5,201.4 346.7,217.7 346.7,188.7 312.5,172.4" fill="#5db8f5" stroke="#75d9ff" stroke-width="0.75"/><polygon points="380.9,201.4 346.7,217.7 346.7,` &&
          `188.7 380.9,172.4" fill="#387ae1" stroke="#75d9ff" stroke-width="0.75"/><polygon points="346.7,156.2 380.9,172.4 346.7,188.7 312.5,172.4" fill="#bceaff" stroke="#75d9ff" ` &&
          `stroke-width="0.75"/><polyline points="363.8,164.3 329.6,180.6 329.6,191.3" fill="none" stroke="#e5fffa" stroke-width="2"/>`.
      WHEN `EWM` OR `WM` OR `IM`.
        result =
          `<polygon points="173.2,154.0 383.3,253.6 383.3,243.6 173.2,144.0" fill="#102e60" stroke="#75d9ff" stroke-width="0.75"/><polygon points="539.0,179.7 383.3,253.6 383.3,243.` &&
          `6 539.0,169.7" fill="#091f4c" stroke="#75d9ff" stroke-width="0.75"/><polygon points="329.0,70.0 539.0,169.7 383.3,243.6 173.2,144.0" fill="#12396c" stroke="#75d9ff" strok` &&
          `e-width="0.75"/><polygon points="173.2,144.0 383.3,243.6 383.3,240.6 173.2,141.0" fill="#153e92" stroke="#75d9ff" stroke-width="0.75"/><polygon points="539.0,169.7 383.3,` &&
          `243.6 383.3,240.6 539.0,166.7" fill="#0d2f73" stroke="#75d9ff" stroke-width="0.75"/><polygon points="329.0,67.0 539.0,166.7 383.3,240.6 173.2,141.0" fill="#2d7fe7" stroke` &&
          `="#75d9ff" stroke-width="0.75"/><polyline points="338.4,71.5 182.7,145.4" fill="none" stroke="#63aeff" stroke-width="0.8"/><polyline points="385.6,93.9 229.9,167.8" fill=` &&
          `"none" stroke="#63aeff" stroke-width="0.8"/><polyline points="432.8,116.3 277.1,190.2" fill="none" stroke="#63aeff" stroke-width="0.8"/><polyline points="480.0,138.7 324.` &&
          `3,212.6" fill="none" stroke="#63aeff" stroke-width="0.8"/><polyline points="527.2,161.1 371.5,235.0" fill="none" stroke="#63aeff" stroke-width="0.8"/><polyline points="31` &&
          `9.6,71.5 529.6,171.2" fill="none" stroke="#63aeff" stroke-width="0.8"/><polyline points="272.4,93.9 482.4,193.6" fill="none" stroke="#63aeff" stroke-width="0.8"/><polylin` &&
          `e points="225.2,116.3 435.2,216.0" fill="none" stroke="#63aeff" stroke-width="0.8"/><polyline points="178.0,138.7 388.0,238.4" fill="none" stroke="#63aeff" stroke-width="` &&
          `0.8"/><polygon points="196.8,137.7 242.9,159.6 242.9,155.6 196.8,133.7" fill="#153e92" stroke="#75d9ff" stroke-width="0.75"/><polygon points="372.7,98.0 242.9,159.6 242.9` &&
          `,155.6 372.7,94.0" fill="#0d2f73" stroke="#75d9ff" stroke-width="0.75"/><polygon points="326.6,72.1 372.7,94.0 242.9,155.6 196.8,133.7" fill="#2d7fe7" stroke="#75d9ff" st` &&
          `roke-width="0.75"/><polygon points="291.2,93.4 326.6,110.2 326.6,80.2 291.2,63.4" fill="#5db8f5" stroke="#75d9ff" stroke-width="0.75"/><polygon points="362.0,93.4 326.6,1` &&
          `10.2 326.6,80.2 362.0,63.4" fill="#387ae1" stroke="#75d9ff" stroke-width="0.75"/><polygon points="326.6,46.6 362.0,63.4 326.6,80.2 291.2,63.4" fill="#bceaff" stroke="#75d` &&
          `9ff" stroke-width="0.75"/><polyline points="344.3,55.0 308.9,71.8 308.9,82.9" fill="none" stroke="#e5fffa" stroke-width="2"/><polygon points="249.9,113.0 285.3,129.8 285.` &&
          `3,99.8 249.9,83.0" fill="#27cfc3" stroke="#75d9ff" stroke-width="0.75"/><polygon points="320.7,113.0 285.3,129.8 285.3,99.8 320.7,83.0" fill="#168caa" stroke="#75d9ff" st` &&
          `roke-width="0.75"/><polygon points="285.3,66.2 320.7,83.0 285.3,99.8 249.9,83.0" fill="#83ffe8" stroke="#75d9ff" stroke-width="0.75"/><polyline points="303.0,74.6 267.6,9` &&
          `1.4 267.6,102.5" fill="none" stroke="#e5fffa" stroke-width="2"/><polygon points="208.6,132.6 244.0,149.4 244.0,119.4 208.6,102.6" fill="#27cfc3" stroke="#75d9ff" stroke-w` &&
          `idth="0.75"/><polygon points="279.4,132.6 244.0,149.4 244.0,119.4 279.4,102.6" fill="#168caa" stroke="#75d9ff" stroke-width="0.75"/><polygon points="244.0,85.8 279.4,102.` &&
          `6 244.0,119.4 208.6,102.6" fill="#83ffe8" stroke="#75d9ff" stroke-width="0.75"/><polyline points="261.7,94.2 226.3,111.0 226.3,122.1" fill="none" stroke="#e5fffa" stroke-` &&
          `width="2"/><polygon points="196.8,95.7 242.9,117.6 242.9,113.6 196.8,91.7" fill="#153e92" stroke="#75d9ff" stroke-width="0.75"/><polygon points="372.7,56.0 242.9,117.6 24` &&
          `2.9,113.6 372.7,52.0" fill="#0d2f73" stroke="#75d9ff" stroke-width="0.75"/><polygon points="326.6,30.1 372.7,52.0 242.9,113.6 196.8,91.7" fill="#2d7fe7" stroke="#75d9ff" ` &&
          `stroke-width="0.75"/><polygon points="291.2,51.4 326.6,68.2 326.6,38.2 291.2,21.4" fill="#5db8f5" stroke="#75d9ff" stroke-width="0.75"/><polygon points="362.0,51.4 326.6,` &&
          `68.2 326.6,38.2 362.0,21.4" fill="#387ae1" stroke="#75d9ff" stroke-width="0.75"/><polygon points="326.6,4.6 362.0,21.4 326.6,38.2 291.2,21.4" fill="#bceaff" stroke="#75d9` &&
          `ff" stroke-width="0.75"/><polyline points="344.3,13.0 308.9,29.8 308.9,40.9" fill="none" stroke="#e5fffa" stroke-width="2"/><polygon points="249.9,71.0 285.3,87.8 285.3,5` &&
          `7.8 249.9,41.0" fill="#27cfc3" stroke="#75d9ff" stroke-width="0.75"/><polygon points="320.7,71.0 285.3,87.8 285.3,57.8 320.7,41.0" fill="#168caa" stroke="#75d9ff" stroke-` &&
          `width="0.75"/><polygon points="285.3,24.2 320.7,41.0 285.3,57.8 249.9,41.0" fill="#83ffe8" stroke="#75d9ff" stroke-width="0.75"/><polyline points="303.0,32.6 267.6,49.4 2` &&
          `67.6,60.5" fill="none" stroke="#e5fffa" stroke-width="2"/><polygon points="208.6,90.6 244.0,107.4 244.0,77.4 208.6,60.6" fill="#27cfc3" stroke="#75d9ff" stroke-width="0.7` &&
          `5"/><polygon points="279.4,90.6 244.0,107.4 244.0,77.4 279.4,60.6" fill="#168caa" stroke="#75d9ff" stroke-width="0.75"/><polygon points="244.0,43.8 279.4,60.6 244.0,77.4 ` &&
          `208.6,60.6" fill="#83ffe8" stroke="#75d9ff" stroke-width="0.75"/><polyline points="261.7,52.2 226.3,69.0 226.3,80.1" fill="none" stroke="#e5fffa" stroke-width="2"/><polyg` &&
          `on points="196.8,53.7 242.9,75.6 242.9,71.6 196.8,49.7" fill="#153e92" stroke="#75d9ff" stroke-width="0.75"/><polygon points="372.7,14.0 242.9,75.6 242.9,71.6 372.7,10.0"` &&
          ` fill="#0d2f73" stroke="#75d9ff" stroke-width="0.75"/><polygon points="326.6,-11.9 372.7,10.0 242.9,71.6 196.8,49.7" fill="#2d7fe7" stroke="#75d9ff" stroke-width="0.75"/>` &&
          `<polygon points="291.2,9.4 326.6,26.2 326.6,-3.8 291.2,-20.6" fill="#5db8f5" stroke="#75d9ff" stroke-width="0.75"/><polygon points="362.0,9.4 326.6,26.2 326.6,-3.8 362.0,` &&
          `-20.6" fill="#387ae1" stroke="#75d9ff" stroke-width="0.75"/><polygon points="326.6,-37.4 362.0,-20.6 326.6,-3.8 291.2,-20.6" fill="#bceaff" stroke="#75d9ff" stroke-width=` &&
          `"0.75"/><polyline points="344.3,-29.0 308.9,-12.2 308.9,-1.1" fill="none" stroke="#e5fffa" stroke-width="2"/><polygon points="249.9,29.0 285.3,45.8 285.3,15.8 249.9,-1.0"` &&
          ` fill="#27cfc3" stroke="#75d9ff" stroke-width="0.75"/><polygon points="320.7,29.0 285.3,45.8 285.3,15.8 320.7,-1.0" fill="#168caa" stroke="#75d9ff" stroke-width="0.75"/><` &&
          `polygon points="285.3,-17.8 320.7,-1.0 285.3,15.8 249.9,-1.0" fill="#83ffe8" stroke="#75d9ff" stroke-width="0.75"/><polyline points="303.0,-9.4 267.6,7.4 267.6,18.5" fill` &&
          `="none" stroke="#e5fffa" stroke-width="2"/><polygon points="208.6,48.6 244.0,65.4 244.0,35.4 208.6,18.6" fill="#27cfc3" stroke="#75d9ff" stroke-width="0.75"/><polygon poi` &&
          `nts="279.4,48.6 244.0,65.4 244.0,35.4 279.4,18.6" fill="#168caa" stroke="#75d9ff" stroke-width="0.75"/><polygon points="244.0,1.8 279.4,18.6 244.0,35.4 208.6,18.6" fill="` &&
          `#83ffe8" stroke="#75d9ff" stroke-width="0.75"/><polyline points="261.7,10.2 226.3,27.0 226.3,38.1" fill="none" stroke="#e5fffa" stroke-width="2"/><polygon points="323.1,7` &&
          `7.8 326.6,79.5 326.6,-44.5 323.1,-46.2" fill="#153e92" stroke="#75d9ff" stroke-width="0.75"/><polygon points="330.2,77.8 326.6,79.5 326.6,-44.5 330.2,-46.2" fill="#0d2f73` &&
          `" stroke="#75d9ff" stroke-width="0.75"/><polygon points="326.6,-47.9 330.2,-46.2 326.6,-44.5 323.1,-46.2" fill="#2d7fe7" stroke="#75d9ff" stroke-width="0.75"/><polygon po` &&
          `ints="367.9,99.1 371.5,100.8 371.5,-23.2 367.9,-24.9" fill="#153e92" stroke="#75d9ff" stroke-width="0.75"/><polygon points="375.0,99.1 371.5,100.8 371.5,-23.2 375.0,-24.9` &&
          `" fill="#0d2f73" stroke="#75d9ff" stroke-width="0.75"/><polygon points="371.5,-26.6 375.0,-24.9 371.5,-23.2 367.9,-24.9" fill="#2d7fe7" stroke="#75d9ff" stroke-width="0.7` &&
          `5"/><polygon points="196.8,137.7 200.4,139.4 200.4,15.4 196.8,13.7" fill="#153e92" stroke="#75d9ff" stroke-width="0.75"/><polygon points="203.9,137.7 200.4,139.4 200.4,15` &&
          `.4 203.9,13.7" fill="#0d2f73" stroke="#75d9ff" stroke-width="0.75"/><polygon points="200.4,12.0 203.9,13.7 200.4,15.4 196.8,13.7" fill="#2d7fe7" stroke="#75d9ff" stroke-w` &&
          `idth="0.75"/><polygon points="241.7,159.0 245.2,160.7 245.2,36.7 241.7,35.0" fill="#153e92" stroke="#75d9ff" stroke-width="0.75"/><polygon points="248.8,159.0 245.2,160.7` &&
          ` 245.2,36.7 248.8,35.0" fill="#0d2f73" stroke="#75d9ff" stroke-width="0.75"/><polygon points="245.2,33.3 248.8,35.0 245.2,36.7 241.7,35.0" fill="#2d7fe7" stroke="#75d9ff"` &&
          ` stroke-width="0.75"/><polygon points="196.8,13.7 246.4,37.2 246.4,32.2 196.8,8.7" fill="#5db8f5" stroke="#75d9ff" stroke-width="0.75"/><polygon points="376.2,-24.4 246.4` &&
          `,37.2 246.4,32.2 376.2,-29.4" fill="#387ae1" stroke="#75d9ff" stroke-width="0.75"/><polygon points="326.6,-52.9 376.2,-29.4 246.4,32.2 196.8,8.7" fill="#bceaff" stroke="#` &&
          `75d9ff" stroke-width="0.75"/><polygon points="344.3,151.6 391.5,174.0 391.5,134.0 344.3,111.6" fill="#27cfc3" stroke="#75d9ff" stroke-width="0.75"/><polygon points="438.7` &&
          `,151.6 391.5,174.0 391.5,134.0 438.7,111.6" fill="#168caa" stroke="#75d9ff" stroke-width="0.75"/><polygon points="391.5,89.2 438.7,111.6 391.5,134.0 344.3,111.6" fill="#8` &&
          `3ffe8" stroke="#75d9ff" stroke-width="0.75"/><polyline points="415.1,100.4 367.9,122.8 367.9,137.6" fill="none" stroke="#e5fffa" stroke-width="2"/><polygon points="396.3,` &&
          `176.2 443.5,198.6 443.5,158.6 396.3,136.2" fill="#5db8f5" stroke="#75d9ff" stroke-width="0.75"/><polygon points="490.7,176.2 443.5,198.6 443.5,158.6 490.7,136.2" fill="#3` &&
          `87ae1" stroke="#75d9ff" stroke-width="0.75"/><polygon points="443.5,113.8 490.7,136.2 443.5,158.6 396.3,136.2" fill="#bceaff" stroke="#75d9ff" stroke-width="0.75"/><polyl` &&
          `ine points="467.1,125.0 419.9,147.4 419.9,162.2" fill="none" stroke="#e5fffa" stroke-width="2"/><polygon points="290.1,176.2 337.3,198.6 337.3,158.6 290.1,136.2" fill="#2` &&
          `7cfc3" stroke="#75d9ff" stroke-width="0.75"/><polygon points="384.5,176.2 337.3,198.6 337.3,158.6 384.5,136.2" fill="#168caa" stroke="#75d9ff" stroke-width="0.75"/><polyg` &&
          `on points="337.3,113.8 384.5,136.2 337.3,158.6 290.1,136.2" fill="#83ffe8" stroke="#75d9ff" stroke-width="0.75"/><polyline points="360.9,125.0 313.7,147.4 313.7,162.2" fi` &&
          `ll="none" stroke="#e5fffa" stroke-width="2"/><polygon points="343.2,201.4 390.4,223.8 390.4,183.8 343.2,161.4" fill="#5db8f5" stroke="#75d9ff" stroke-width="0.75"/><polyg` &&
          `on points="437.6,201.4 390.4,223.8 390.4,183.8 437.6,161.4" fill="#387ae1" stroke="#75d9ff" stroke-width="0.75"/><polygon points="390.4,139.0 437.6,161.4 390.4,183.8 343.` &&
          `2,161.4" fill="#bceaff" stroke="#75d9ff" stroke-width="0.75"/><polyline points="414.0,150.2 366.8,172.6 366.8,187.4" fill="none" stroke="#e5fffa" stroke-width="2"/><polyg` &&
          `on points="369.1,123.4 416.3,145.8 416.3,105.8 369.1,83.4" fill="#27cfc3" stroke="#75d9ff" stroke-width="0.75"/><polygon points="463.5,123.4 416.3,145.8 416.3,105.8 463.5` &&
          `,83.4" fill="#168caa" stroke="#75d9ff" stroke-width="0.75"/><polygon points="416.3,61.0 463.5,83.4 416.3,105.8 369.1,83.4" fill="#83ffe8" stroke="#75d9ff" stroke-width="0` &&
          `.75"/><polyline points="439.9,72.2 392.7,94.6 392.7,109.4" fill="none" stroke="#e5fffa" stroke-width="2"/>`.
      WHEN OTHERS.
        result =
          `<polygon points="173.2,154.0 383.3,253.6 383.3,243.6 173.2,144.0" fill="#102e60" stroke="#75d9ff" stroke-width="0.75"/><polygon points="539.0,179.7 383.3,253.6 383.3,243.` &&
          `6 539.0,169.7" fill="#091f4c" stroke="#75d9ff" stroke-width="0.75"/><polygon points="329.0,70.0 539.0,169.7 383.3,243.6 173.2,144.0" fill="#12396c" stroke="#75d9ff" strok` &&
          `e-width="0.75"/><polygon points="173.2,144.0 383.3,243.6 383.3,240.6 173.2,141.0" fill="#153e92" stroke="#75d9ff" stroke-width="0.75"/><polygon points="539.0,169.7 383.3,` &&
          `243.6 383.3,240.6 539.0,166.7" fill="#0d2f73" stroke="#75d9ff" stroke-width="0.75"/><polygon points="329.0,67.0 539.0,166.7 383.3,240.6 173.2,141.0" fill="#2d7fe7" stroke` &&
          `="#75d9ff" stroke-width="0.75"/><polyline points="338.4,71.5 182.7,145.4" fill="none" stroke="#63aeff" stroke-width="0.8"/><polyline points="385.6,93.9 229.9,167.8" fill=` &&
          `"none" stroke="#63aeff" stroke-width="0.8"/><polyline points="432.8,116.3 277.1,190.2" fill="none" stroke="#63aeff" stroke-width="0.8"/><polyline points="480.0,138.7 324.` &&
          `3,212.6" fill="none" stroke="#63aeff" stroke-width="0.8"/><polyline points="527.2,161.1 371.5,235.0" fill="none" stroke="#63aeff" stroke-width="0.8"/><polyline points="31` &&
          `9.6,71.5 529.6,171.2" fill="none" stroke="#63aeff" stroke-width="0.8"/><polyline points="272.4,93.9 482.4,193.6" fill="none" stroke="#63aeff" stroke-width="0.8"/><polylin` &&
          `e points="225.2,116.3 435.2,216.0" fill="none" stroke="#63aeff" stroke-width="0.8"/><polyline points="178.0,138.7 388.0,238.4" fill="none" stroke="#63aeff" stroke-width="` &&
          `0.8"/><polygon points="325.5,93.5 477.7,165.7 477.7,71.7 325.5,-0.5" fill="#153e92" stroke="#75d9ff" stroke-width="0.75"/><polygon points="488.3,160.7 477.7,165.7 477.7,7` &&
          `1.7 488.3,66.7" fill="#0d2f73" stroke="#75d9ff" stroke-width="0.75"/><polygon points="336.1,-5.6 488.3,66.7 477.7,71.7 325.5,-0.5" fill="#2d7fe7" stroke="#75d9ff" stroke-` &&
          `width="0.75"/><polygon points="331.4,89.3 470.6,155.4 470.6,72.4 331.4,6.3" fill="#0e2e67" stroke="#75d9ff" stroke-width="0.75"/><polyline points="338.4,77.6 464.7,137.6"` &&
          ` fill="none" stroke="#2861b6" stroke-width="0.8"/><polyline points="338.4,62.6 464.7,122.6" fill="none" stroke="#2861b6" stroke-width="0.8"/><polyline points="338.4,47.6 ` &&
          `464.7,107.6" fill="none" stroke="#2861b6" stroke-width="0.8"/><polyline points="338.4,32.6 464.7,92.6" fill="none" stroke="#2861b6" stroke-width="0.8"/><polyline points="` &&
          `338.4,65.6 353.8,77.9 369.1,72.2 384.5,76.5 399.8,92.8 415.1,79.0 430.5,92.3 445.8,81.6 461.2,83.9" fill="none" stroke="#65ffe8" stroke-width="3"/><circle cx="369.1" cy="` &&
          `72.2" r="3" fill="white"/><circle cx="415.1" cy="79.0" r="3" fill="white"/><circle cx="445.8" cy="81.6" r="3" fill="white"/><polygon points="240.5,137.2 270.0,151.2 270.0` &&
          `,116.2 240.5,102.2" fill="#5db8f5" stroke="#75d9ff" stroke-width="0.75"/><polygon points="308.9,132.7 270.0,151.2 270.0,116.2 308.9,97.7" fill="#387ae1" stroke="#75d9ff" ` &&
          `stroke-width="0.75"/><polygon points="279.4,83.7 308.9,97.7 270.0,116.2 240.5,102.2" fill="#bceaff" stroke="#75d9ff" stroke-width="0.75"/><polygon points="283.0,157.3 312` &&
          `.5,171.3 312.5,107.3 283.0,93.3" fill="#5db8f5" stroke="#75d9ff" stroke-width="0.75"/><polygon points="351.4,152.8 312.5,171.3 312.5,107.3 351.4,88.8" fill="#387ae1" stro` &&
          `ke="#75d9ff" stroke-width="0.75"/><polygon points="321.9,74.8 351.4,88.8 312.5,107.3 283.0,93.3" fill="#bceaff" stroke="#75d9ff" stroke-width="0.75"/><polygon points="325` &&
          `.5,177.5 355.0,191.5 355.0,141.5 325.5,127.5" fill="#5db8f5" stroke="#75d9ff" stroke-width="0.75"/><polygon points="393.9,173.0 355.0,191.5 355.0,141.5 393.9,123.0" fill=` &&
          `"#387ae1" stroke="#75d9ff" stroke-width="0.75"/><polygon points="364.4,109.0 393.9,123.0 355.0,141.5 325.5,127.5" fill="#bceaff" stroke="#75d9ff" stroke-width="0.75"/><po` &&
          `lygon points="367.9,197.6 397.4,211.6 397.4,120.6 367.9,106.6" fill="#27cfc3" stroke="#75d9ff" stroke-width="0.75"/><polygon points="436.4,193.2 397.4,211.6 397.4,120.6 4` &&
          `36.4,102.2" fill="#168caa" stroke="#75d9ff" stroke-width="0.75"/><polygon points="406.9,88.2 436.4,102.2 397.4,120.6 367.9,106.6" fill="#83ffe8" stroke="#75d9ff" stroke-w` &&
          `idth="0.75"/>`.
    ENDCASE.
    result = `<div class="erpArt" aria-hidden="true"><svg viewBox="90 -72 510 360" xmlns="http://www.w3.org/2000/svg">` &&
        `<defs><pattern id="gridFloor" width="72" height="36" patternUnits="userSpaceOnUse">` &&
        `<path d="M0 18 36 0 72 18 36 36Z" fill="none" stroke="#aad7ff" stroke-width="1"/></pattern></defs>` &&
        `<rect x="-140" y="-80" width="950" height="400" fill="url(#gridFloor)"/>` &&
        result && `</svg></div>`.
  ENDMETHOD.
ENDCLASS.
