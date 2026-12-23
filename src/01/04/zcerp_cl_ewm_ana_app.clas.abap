"! <p class="shorttext synchronized" lang="en">Warehouse analysis - the app</p>
"!
"! Start with: <em>?app_start=zcerp_cl_ewm_ana_app</em>
"! (with <em>&source=demo</em> for the sample warehouse, without a system,
"! and <em>&warehouse=...</em> to read a warehouse at once)
"!
"! Where a warehouse can do better, on four tabs:
"! <ul>
"! <li>Bestandsalter: the stock by storage type and product as a treemap,
"! coloured by its age against a limit (z2ui5_cl_cci_band), the goods
"! receipts of the stock per day (calendar heatmap) and the quants older
"! than the limit</li>
"! <li>Empty bins: how full each storage type is (z2ui5_cl_cci_fill_level)
"! and how many of its bins are empty</li>
"! <li>Picks: the confirmed tasks per weekday and hour of the day
"! (z2ui5_cl_cci_heatmap) and the bins by the confirmed tasks that touched
"! them, as a treemap</li>
"! <li>Relocation proposals: slow movers - old and untouched - to the reserve,
"! fast movers nearer to the exit, as a list</li>
"! </ul>
"! The charts are z2ui5_cl_cci_chartjs_cfg. A proposal is not posted here:
"! the distance to the exit needs coordinates per bin. The screen is German,
"! the code is English.
"!
"! The data come from a <em>zcerp_if_ewm_ana_source</em>:
"! zcerp_cl_ewm_ana_source_live, which reads through business-api. With
"! <em>source=demo</em> business-api answers with its mock - the sample
"! warehouse W100 (zcerp_cl_99_app, the common entry, in every roundtrip).
CLASS zcerp_cl_ewm_ana_app DEFINITION
  INHERITING FROM zcerp_cl_99_app
  PUBLIC
  FINAL
  CREATE PUBLIC.

  PUBLIC SECTION.

    "! A bin touched that often in the period holds a fast mover
    CONSTANTS c_fast_tasks TYPE i VALUE 5.
    "! At most that many bins in the treemap of the accesses, rows in a list
    CONSTANTS c_max_items TYPE i VALUE 60.

    " ONLY bound data here - PUBLIC attributes are serialized every roundtrip
    TYPES:
      BEGIN OF ty_s_old,
        bin         TYPE string,
        product     TYPE string,
        description TYPE string,
        quantity    TYPE string,
        unit        TYPE string,
        received    TYPE string,
        age         TYPE i,
        state       TYPE string,
      END OF ty_s_old,
      BEGIN OF ty_s_type,
        storage_type TYPE string,
        name         TYPE string,
        bins         TYPE i,
        empty        TYPE i,
        " how full, in percent
        fill         TYPE i,
        text         TYPE string,
        state        TYPE string,
      END OF ty_s_type,
      BEGIN OF ty_s_proposal,
        kind     TYPE string,
        bin      TYPE string,
        product  TYPE string,
        reason   TYPE string,
        state    TYPE string,
      END OF ty_s_proposal,
      BEGIN OF ty_s_key,
        key  TYPE string,
        text TYPE string,
      END OF ty_s_key,
      " the tasks per weekday and hour, for the heatmap
      BEGIN OF ty_s_load,
        rows    TYPE z2ui5_cl_cci_heatmap=>ty_t_axis,
        columns TYPE z2ui5_cl_cci_heatmap=>ty_t_axis,
        cells   TYPE z2ui5_cl_cci_heatmap=>ty_t_cell,
      END OF ty_s_load.
    TYPES ty_t_old TYPE STANDARD TABLE OF ty_s_old WITH EMPTY KEY.
    TYPES ty_t_type TYPE STANDARD TABLE OF ty_s_type WITH EMPTY KEY.
    TYPES ty_t_proposal TYPE STANDARD TABLE OF ty_s_proposal WITH EMPTY KEY.
    TYPES ty_t_key TYPE STANDARD TABLE OF ty_s_key WITH EMPTY KEY.

    " the filter
    DATA warehouse TYPE string.
    DATA days      TYPE string VALUE `28`.
    DATA t_days    TYPE ty_t_key.
    " stock older than that many days is old
    DATA age_limit TYPE i VALUE 90.

    " Bestandsalter
    DATA s_age       TYPE z2ui5_cl_cci_chartjs=>ty_chart.
    DATA s_received  TYPE z2ui5_cl_cci_chartjs=>ty_chart.
    DATA t_old       TYPE ty_t_old.
    DATA old_title   TYPE string.
    " Empty bins
    DATA t_type      TYPE ty_t_type.
    DATA t_fill_band TYPE z2ui5_cl_cci_band=>ty_t_band.
    " Picks
    DATA s_access    TYPE z2ui5_cl_cci_chartjs=>ty_chart.
    DATA access_text TYPE string.
    DATA t_week_row  TYPE z2ui5_cl_cci_heatmap=>ty_t_axis.
    DATA t_week_col  TYPE z2ui5_cl_cci_heatmap=>ty_t_axis.
    DATA t_week_cell TYPE z2ui5_cl_cci_heatmap=>ty_t_cell.
    " Relocation proposals
    DATA t_proposal  TYPE ty_t_proposal.

    "! The state of stock by its age: younger than the limit Success, up to
    "! twice the limit Warning, older Error
    CLASS-METHODS age_state
      IMPORTING
        age           TYPE i
        limit         TYPE i
      RETURNING
        VALUE(result) TYPE string.

    "! The stock as a treemap: a rectangle per storage type and product, as
    "! large as its quantity, coloured by the age of its oldest quant
    CLASS-METHODS age_chart
      IMPORTING
        quants        TYPE zcerp_if_ewm_ana_source=>ty_t_quant
        limit         TYPE i
      RETURNING
        VALUE(result) TYPE z2ui5_cl_cci_chartjs=>ty_chart.

    "! The quants per day of their goods receipt
    CLASS-METHODS received_chart
      IMPORTING
        quants        TYPE zcerp_if_ewm_ana_source=>ty_t_quant
      RETURNING
        VALUE(result) TYPE z2ui5_cl_cci_chartjs=>ty_chart.

    "! The quants older than the limit, the oldest first
    CLASS-METHODS old_rows
      IMPORTING
        quants        TYPE zcerp_if_ewm_ana_source=>ty_t_quant
        limit         TYPE i
      RETURNING
        VALUE(result) TYPE ty_t_old.

    "! How full each storage type is
    CLASS-METHODS type_rows
      IMPORTING
        bins          TYPE zcerp_if_ewm_ana_source=>ty_t_bin
        bands         TYPE z2ui5_cl_cci_band=>ty_t_band
      RETURNING
        VALUE(result) TYPE ty_t_type.

    "! The bins touched most, as a treemap by storage type
    CLASS-METHODS access_chart
      IMPORTING
        accesses      TYPE zcerp_if_ewm_ana_source=>ty_t_access
      RETURNING
        VALUE(result) TYPE z2ui5_cl_cci_chartjs=>ty_chart.

    "! The confirmed tasks per weekday and hour of the day: a row per
    "! weekday, Monday to Sunday, a column per hour from the first to the
    "! last with a task, a cell per crossing with tasks
    CLASS-METHODS week_load_of
      IMPORTING
        moves         TYPE zcerp_if_ewm_ana_source=>ty_t_move
      RETURNING
        VALUE(result) TYPE ty_s_load.

    "! Slow movers to the reserve, fast movers nearer to the exit
    CLASS-METHODS proposals_of
      IMPORTING
        quants        TYPE zcerp_if_ewm_ana_source=>ty_t_quant
        accesses      TYPE zcerp_if_ewm_ana_source=>ty_t_access
        limit         TYPE i
      RETURNING
        VALUE(result) TYPE ty_t_proposal.

  PROTECTED SECTION.
    METHODS app_main REDEFINITION.
    DATA client      TYPE REF TO z2ui5_if_client.
    " the source, kept over the roundtrips
    DATA source      TYPE REF TO zcerp_if_ewm_ana_source.

    METHODS view_display.
    METHODS on_event.
    METHODS analysis_load.
    METHODS source_get
      RETURNING
        VALUE(result) TYPE REF TO zcerp_if_ewm_ana_source.

  PRIVATE SECTION.
    CLASS-METHODS color_of
      IMPORTING
        state         TYPE string
      RETURNING
        VALUE(result) TYPE string.
ENDCLASS.


CLASS zcerp_cl_ewm_ana_app IMPLEMENTATION.

  METHOD app_main.

    me->client = client.

    IF client->check_on_init( ).
      warehouse = to_upper( client->get_start_param( `warehouse` ) ).
      IF warehouse IS INITIAL.
        warehouse = user_default( `/SCWM/LGN` ).
      ENDIF.
      t_days = VALUE #( ( key = `7`  text = `Last 7 days` )
                        ( key = `28` text = `Last 4 weeks` )
                        ( key = `91` text = `Last 13 weeks` ) ).
      t_fill_band = VALUE #( ( upto = 85  state = `Success` )
                             ( upto = 95  state = `Warning` )
                             ( upto = 100 state = `Error` ) ).
      IF warehouse IS NOT INITIAL.
        analysis_load( ).
      ELSE.
        strip->set( `Please enter a warehouse number.` ).
      ENDIF.
      view_display( ).
    ELSEIF client->check_on_navigated( ).
      view_display( ).
    ELSEIF client->check_on_event( ).
      on_event( ).
    ENDIF.

  ENDMETHOD.

  METHOD view_display.

    DATA(view) = z2ui5_cl_ui5_view_builder=>factory( ).

    DATA(root) = view->ele( n = `View` ns = `mvc`
        )->a( n = `xmlns`      v = `sap.m`
        )->a( n = `xmlns:mvc`  v = `sap.ui.core.mvc`
        )->a( n = `xmlns:core` v = `sap.ui.core` ).

    z2ui5_cl_cci=>xmlns( root ).

    DATA(page) = root->a( n = `displayBlock` v = `true`
        )->a( n = `height`       v = `100%`

        )->ele( `Page`
            )->a( n = `class` v = `erpPage erpWork` ).
    zcerp_cl_99_showcase=>toolbar( page = page title = `AI ERP Showcase` icon = `sap-icon://factory`
        back = COND #( WHEN client->check_app_prev_stack( ) = abap_true THEN client->_event_nav_app_leave( ) ) ).

    DATA(box) = zcerp_cl_99_showcase=>workspace( page = page app = `ZCERP_CL_EWM_ANA_APP`
        title = `Warehouse analysis` ).

    box->ele( `HBox`
        )->a( n = `alignItems` v = `End`
        )->a( n = `wrap`       v = `Wrap`

        )->ele( `VBox`
            )->a( n = `class` v = `sapUiSmallMarginEnd`
            )->tag( `Label`
                )->a( n = `text`     v = `Warehouse number`
                )->a( n = `labelFor` v = `warehouse`
            )->tag( `Input`
                )->a( n = `id`    v = `warehouse`
                )->a( n = `value` v = client->_bind( warehouse )
                )->a( n = `width` v = `7rem`
        )->end(

        )->ele( `VBox`
            )->a( n = `class` v = `sapUiSmallMarginEnd`
            )->tag( `Label`
                )->a( n = `text`     v = `Picks in the period`
                )->a( n = `labelFor` v = `days`
            )->ele( `Select`
                )->a( n = `id`          v = `days`
                )->a( n = `selectedKey` v = client->_bind( days )
                )->a( n = `items`       v = client->_bind( t_days )
                )->a( n = `width`       v = `12rem`
                )->tag( n = `Item` ns = `core`
                    )->a( n = `key`  v = `{KEY}`
                    )->a( n = `text` v = `{TEXT}`
            )->end(
        )->end(

        )->ele( `VBox`
            )->a( n = `class` v = `sapUiSmallMarginEnd`
            )->tag( `Label`
                )->a( n = `text`     v = `Old from days`
                )->a( n = `labelFor` v = `ageLimit`
            )->tag( `StepInput`
                )->a( n = `id`    v = `ageLimit`
                )->a( n = `value` v = client->_bind( age_limit )
                )->a( n = `min`   v = `1`
                )->a( n = `max`   v = `999`
                )->a( n = `width` v = `9rem`
        )->end(

        )->tag( `Button`
            )->a( n = `text`  v = `Analyze`
            )->a( n = `icon`  v = `sap-icon://refresh`
            )->a( n = `type`  v = `Emphasized`
            )->a( n = `press` v = client->_event( `SEARCH` ) ).

    strip->set_output( client      = client
                       view        = box
                       style_class = `sapUiSmallMarginTop` ).

    DATA(tabs) = box->ele( `IconTabBar`
        )->a( n = `class` v = `sapUiSmallMarginTop`
        )->ele( `items` ).

    DATA(tab) = tabs->ele( `IconTabFilter`
        )->a( n = `text` v = `Stock age`
        )->a( n = `key`  v = `AGE`
        )->a( n = `icon` v = `sap-icon://history` ).
    DATA(charts) = tab->ele( `HBox`
        )->a( n = `wrap` v = `Wrap`
        )->a( n = `class` v = `erpCharts` ).
    DATA(panel) = charts->ele( `Panel`
        )->a( n = `headerText` v = `Stock per storage type and product - green young, orange old, red very old`
        )->a( n = `width`      v = `40rem`
        )->a( n = `class`      v = `sapUiSmallMarginEnd` ).
    z2ui5_cl_cci_chartjs=>render(
        view    = panel
        config  = client->_bind( val          = s_age
                                 omit_initial = abap_true )
        height  = `320px`
        plugins = z2ui5_cl_cci_chartjs=>cs_plugin-treemap ).
    panel = charts->ele( `Panel`
        )->a( n = `headerText` v = `Goods receipt of the stock per day`
        )->a( n = `width`      v = `40rem` ).
    z2ui5_cl_cci_chartjs=>render(
        view    = panel
        config  = client->_bind( val          = s_received
                                 omit_initial = abap_true )
        height  = `220px`
        plugins = z2ui5_cl_cci_chartjs=>cs_plugin-matrix ).

    tab->ele( `Table`
        )->a( n = `items`      v = client->_bind( t_old )
        )->a( n = `headerText` v = client->_bind( old_title )
        )->a( n = `noDataText` v = `No stock older than the limit`
        )->a( n = `growing`    v = `true`
        )->a( n = `class`      v = `sapUiSmallMarginTop`

        )->ele( `columns`
            )->ele( `Column`
                )->tag( `Text`
                    )->a( n = `text` v = `Bin`
            )->end(
            )->ele( `Column`
                )->tag( `Text`
                    )->a( n = `text` v = `Product`
            )->end(
            )->ele( `Column`
                )->a( n = `hAlign` v = `End`

                )->tag( `Text`
                    )->a( n = `text` v = `Quantity`
            )->end(
            )->ele( `Column`
                )->tag( `Text`
                    )->a( n = `text` v = `Receipt`
            )->end(
            )->ele( `Column`
                )->a( n = `hAlign` v = `End`

                )->tag( `Text`
                    )->a( n = `text` v = `Age`
            )->end(
        )->end(

        )->ele( `items`
            )->ele( `ColumnListItem`
                )->ele( `cells`
                    )->tag( `Text`
                        )->a( n = `text` v = `{BIN}`
                    )->tag( `ObjectIdentifier`
                        )->a( n = `title` v = `{PRODUCT}`
                        )->a( n = `text`  v = `{DESCRIPTION}`
                    )->tag( `Text`
                        )->a( n = `text` v = `{QUANTITY} {UNIT}`
                    )->tag( `Text`
                        )->a( n = `text` v = `{RECEIVED}`
                    )->tag( `ObjectStatus`
                        )->a( n = `text`  v = `{AGE} days`
                        )->a( n = `state` v = `{STATE}` ).

    tab = tabs->ele( `IconTabFilter`
        )->a( n = `text` v = `Empty bins`
        )->a( n = `key`  v = `EMPTY`
        )->a( n = `icon` v = `sap-icon://product` ).
    DATA(item) = tab->ele( `HBox`
        )->a( n = `wrap`  v = `Wrap`
        )->a( n = `items` v = client->_bind( t_type )
        )->ele( `VBox`
            )->a( n = `alignItems` v = `Center`
            )->a( n = `class`      v = `sapUiSmallMargin` ).
    z2ui5_cl_cci_fill_level=>render(
        view   = item
        value  = `{FILL}`
        shape  = z2ui5_cl_cci_fill_level=>cs_shape-rack
        label  = `{NAME}`
        bands  = client->_bind( t_fill_band )
        width  = `7rem`
        height = `10rem` ).
    item->tag( `ObjectStatus`
        )->a( n = `text`  v = `{TEXT}`
        )->a( n = `state` v = `{STATE}` ).

    tab = tabs->ele( `IconTabFilter`
        )->a( n = `text` v = `Picks`
        )->a( n = `key`  v = `ACCESS`
        )->a( n = `icon` v = `sap-icon://heatmap-chart` ).
    panel = tab->ele( `Panel`
        )->a( n = `headerText` v = `Confirmed tasks per weekday and hour of the day`
        )->a( n = `class`      v = `sapUiSmallMarginBottom` ).
    z2ui5_cl_cci_heatmap=>render(
        view       = panel
        rows       = client->_bind( t_week_row )
        columns    = client->_bind( t_week_col )
        cells      = client->_bind( t_week_cell )
        min        = `0`
        color      = `#5899DA`
        cellheight = `1.75rem` ).
    tab->tag( `Text`
        )->a( n = `text`  v = client->_bind( access_text )
        )->a( n = `class` v = `sapUiSmallMarginBottom` ).
    z2ui5_cl_cci_chartjs=>render(
        view    = tab
        config  = client->_bind( val          = s_access
                                 omit_initial = abap_true )
        height  = `420px`
        plugins = z2ui5_cl_cci_chartjs=>cs_plugin-treemap ).

    tab = tabs->ele( `IconTabFilter`
        )->a( n = `text` v = `Relocation proposals`
        )->a( n = `key`  v = `PROPOSAL`
        )->a( n = `icon` v = `sap-icon://journey-change` ).
    tab->ele( `Table`
        )->a( n = `items`      v = client->_bind( t_proposal )
        )->a( n = `noDataText` v = `No proposals`
        )->a( n = `growing`    v = `true`

        )->ele( `columns`
            )->ele( `Column`
                )->a( n = `width` v = `10rem`

                )->tag( `Text`
                    )->a( n = `text` v = `Kind`
            )->end(
            )->ele( `Column`
                )->tag( `Text`
                    )->a( n = `text` v = `Bin`
            )->end(
            )->ele( `Column`
                )->tag( `Text`
                    )->a( n = `text` v = `Product`
            )->end(
            )->ele( `Column`
                )->tag( `Text`
                    )->a( n = `text` v = `Why`
            )->end(
        )->end(

        )->ele( `items`
            )->ele( `ColumnListItem`
                )->ele( `cells`
                    )->tag( `ObjectStatus`
                        )->a( n = `text`  v = `{KIND}`
                        )->a( n = `state` v = `{STATE}`
                    )->tag( `Text`
                        )->a( n = `text` v = `{BIN}`
                    )->tag( `Text`
                        )->a( n = `text` v = `{PRODUCT}`
                    )->tag( `Text`
                        )->a( n = `text` v = `{REASON}` ).

    client->view_display( view->stringify( ) ).

  ENDMETHOD.

  METHOD on_event.

    CASE client->get_event( ).
      WHEN `SEARCH`.
        analysis_load( ).
    ENDCASE.

  ENDMETHOD.

  METHOD source_get.

    " one source: what it reads - a system or the sample data - is said by
    " zcerp_cl_99_app_source at the start of the roundtrip
    IF source IS NOT BOUND.
      source = NEW zcerp_cl_ewm_ana_source_live( ).
    ENDIF.
    result = source.

  ENDMETHOD.

  METHOD analysis_load.

    CLEAR: s_age, s_received, t_old, old_title, t_type, s_access, access_text, t_proposal,
           t_week_row, t_week_col, t_week_cell.
    strip->clear( ).
    warehouse = to_upper( condense( warehouse ) ).
    age_limit = nmax( val1 = 1
                      val2 = age_limit ).

    TRY.
        source_get( )->analysis_read( EXPORTING warehouse = warehouse
                                                days      = CONV i( days )
                                      IMPORTING quants    = DATA(lt_quant)
                                                bins      = DATA(lt_bin)
                                                accesses  = DATA(lt_access)
                                                moves     = DATA(lt_move)
                                                messages  = DATA(lt_message) ).
      CATCH cx_root INTO DATA(lx_error).
        lt_message = VALUE #( ( lx_error->get_text( ) ) ).
    ENDTRY.
    IF lt_message IS NOT INITIAL.
      strip->set_texts( val  = lt_message
                        type = `Error` ).
      RETURN.
    ENDIF.

    IF lt_quant IS NOT INITIAL.
      s_age      = age_chart( quants = lt_quant
                              limit  = age_limit ).
      s_received = received_chart( lt_quant ).
    ENDIF.
    t_old      = old_rows( quants = lt_quant
                           limit  = age_limit ).
    old_title  = |Stock older than { age_limit } days ({ lines( t_old ) })|.
    t_type     = type_rows( bins  = lt_bin
                            bands = t_fill_band ).
    IF lt_access IS NOT INITIAL.
      s_access = access_chart( lt_access ).
    ENDIF.
    IF lt_move IS NOT INITIAL.
      DATA(ls_load) = week_load_of( lt_move ).
      t_week_row  = ls_load-rows.
      t_week_col  = ls_load-columns.
      t_week_cell = ls_load-cells.
    ENDIF.
    access_text = |{ lines( lt_access ) } bins with picks in the last { days } days, | &&
                  |the { nmin( val1 = c_max_items
                               val2 = lines( lt_access ) ) } most per storage type.|.
    t_proposal = proposals_of( quants   = lt_quant
                               accesses = lt_access
                               limit    = age_limit ).

  ENDMETHOD.

  METHOD age_state.

    " the band is passed above its bound: from the limit on it is old
    result = z2ui5_cl_cci_band=>state( val     = CONV #( age )
                                       warning = CONV #( limit - 1 )
                                       error   = CONV #( limit * 2 - 1 ) ).

  ENDMETHOD.

  METHOD color_of.

    result = SWITCH #( state
                       WHEN z2ui5_cl_cci_floor_plan=>cs_state-error   THEN `#BB0000`
                       WHEN z2ui5_cl_cci_floor_plan=>cs_state-warning THEN `#E8743B`
                       ELSE `#19A979` ).

  ENDMETHOD.

  METHOD age_chart.

    TYPES:
      BEGIN OF ty_s_sum,
        storage_type TYPE string,
        product      TYPE string,
        quantity     TYPE zcerp_if_ewm_ana_source=>ty_quantity,
        age          TYPE i,
      END OF ty_s_sum.
    DATA lt_sum   TYPE SORTED TABLE OF ty_s_sum WITH UNIQUE KEY storage_type product.
    DATA lt_items TYPE z2ui5_cl_cci_chartjs_cfg=>ty_t_tree_item.

    LOOP AT quants INTO DATA(ls_quant).
      READ TABLE lt_sum ASSIGNING FIELD-SYMBOL(<ls_sum>)
           WITH TABLE KEY storage_type = ls_quant-storage_type product = ls_quant-product.
      IF sy-subrc <> 0.
        INSERT VALUE #( storage_type = ls_quant-storage_type
                        product      = ls_quant-product ) INTO TABLE lt_sum ASSIGNING <ls_sum>.
      ENDIF.
      <ls_sum>-quantity = <ls_sum>-quantity + ls_quant-quantity.
      <ls_sum>-age      = nmax( val1 = <ls_sum>-age
                                val2 = ls_quant-age_days ).
    ENDLOOP.

    LOOP AT lt_sum INTO DATA(ls_sum) WHERE quantity > 0.
      INSERT VALUE #( group = |Storage type { ls_sum-storage_type }|
                      name  = |{ ls_sum-product } ({ ls_sum-age } days)|
                      value = ls_sum-quantity
                      color = color_of( age_state( age   = ls_sum-age
                                                   limit = limit ) ) ) INTO TABLE lt_items.
    ENDLOOP.

    result = z2ui5_cl_cci_chartjs_cfg=>treemap( lt_items ).

  ENDMETHOD.

  METHOD received_chart.

    DATA lt_day TYPE z2ui5_cl_cci_chartjs_cfg=>ty_t_day.

    LOOP AT quants INTO DATA(ls_quant) WHERE received IS NOT INITIAL.
      READ TABLE lt_day ASSIGNING FIELD-SYMBOL(<ls_day>) WITH KEY date = ls_quant-received.
      IF sy-subrc <> 0.
        INSERT VALUE #( date = ls_quant-received ) INTO TABLE lt_day ASSIGNING <ls_day>.
      ENDIF.
      <ls_day>-value = <ls_day>-value + 1.
    ENDLOOP.
    SORT lt_day BY date.

    result = z2ui5_cl_cci_chartjs_cfg=>calendar_heatmap( days  = lt_day
                                                         color = `#5899DA` ).

  ENDMETHOD.

  METHOD old_rows.

    LOOP AT quants INTO DATA(ls_quant) WHERE age_days >= limit.
      INSERT VALUE #( bin         = ls_quant-bin
                      product     = ls_quant-product
                      description = ls_quant-description
                      quantity    = zabaputil_cl_util_util_context=>conv_number_to_string_short( ls_quant-quantity )
                      unit        = ls_quant-unit
                      received    = COND #( WHEN ls_quant-received IS NOT INITIAL
                                            THEN zabaputil_cl_util_util_context=>conv_date_to_string( val    = ls_quant-received
                                                                                                      format = `DD.MM.YYYY` ) )
                      age         = ls_quant-age_days
                      state       = age_state( age   = ls_quant-age_days
                                               limit = limit ) ) INTO TABLE result.
    ENDLOOP.
    SORT result BY age DESCENDING bin.

  ENDMETHOD.

  METHOD type_rows.

    DATA lt_type TYPE SORTED TABLE OF ty_s_type WITH UNIQUE KEY storage_type.

    LOOP AT bins INTO DATA(ls_bin).
      READ TABLE lt_type ASSIGNING FIELD-SYMBOL(<ls_type>) WITH TABLE KEY storage_type = ls_bin-storage_type.
      IF sy-subrc <> 0.
        INSERT VALUE #( storage_type = ls_bin-storage_type
                        name         = |Storage type { ls_bin-storage_type }| ) INTO TABLE lt_type ASSIGNING <ls_type>.
      ENDIF.
      <ls_type>-bins = <ls_type>-bins + 1.
      IF ls_bin-empty = abap_true.
        <ls_type>-empty = <ls_type>-empty + 1.
      ENDIF.
    ENDLOOP.

    LOOP AT lt_type ASSIGNING <ls_type>.
      <ls_type>-fill  = ( <ls_type>-bins - <ls_type>-empty ) * 100 / <ls_type>-bins.
      <ls_type>-text  = |{ <ls_type>-empty } of { <ls_type>-bins } bins empty|.
      <ls_type>-state = z2ui5_cl_cci_band=>state_by_bands( val   = CONV #( <ls_type>-fill )
                                                           bands = bands ).
    ENDLOOP.
    result = lt_type.

  ENDMETHOD.

  METHOD access_chart.

    DATA lt_items TYPE z2ui5_cl_cci_chartjs_cfg=>ty_t_tree_item.

    DATA(lt_access) = accesses.
    SORT lt_access BY tasks DESCENDING bin.
    LOOP AT lt_access INTO DATA(ls_access) TO c_max_items.
      INSERT VALUE #( group = |Storage type { ls_access-storage_type }|
                      name  = |{ ls_access-bin } ({ ls_access-tasks })|
                      value = ls_access-tasks
                      color = COND #( WHEN ls_access-tasks >= c_fast_tasks THEN `#E8743B` ELSE `#5899DA` ) )
             INTO TABLE lt_items.
    ENDLOOP.

    result = z2ui5_cl_cci_chartjs_cfg=>treemap( lt_items ).

  ENDMETHOD.

  METHOD week_load_of.

    DATA lv_first TYPE i VALUE 23.
    DATA lv_last  TYPE i.

    IF moves IS INITIAL.
      RETURN.
    ENDIF.

    result-rows = VALUE #( ( key = `1` text = `Mon` ) ( key = `2` text = `Tue` ) ( key = `3` text = `Wed` )
                           ( key = `4` text = `Thu` ) ( key = `5` text = `Fri` ) ( key = `6` text = `Sat` )
                           ( key = `7` text = `Sun` ) ).

    LOOP AT moves INTO DATA(ls_move) WHERE confirmed_on IS NOT INITIAL.
      DATA(lv_day)  = condense( CONV string( zabaputil_cl_util_util_context=>cal_get_weekday( ls_move-confirmed_on ) ) ).
      DATA(lv_hour) = condense( CONV string( ls_move-confirmed_hour ) ).
      READ TABLE result-cells ASSIGNING FIELD-SYMBOL(<ls_cell>) WITH KEY row = lv_day column = lv_hour.
      IF sy-subrc <> 0.
        INSERT VALUE #( row    = lv_day
                        column = lv_hour ) INTO TABLE result-cells ASSIGNING <ls_cell>.
      ENDIF.
      <ls_cell>-value = <ls_cell>-value + 1.
      lv_first = nmin( val1 = lv_first
                       val2 = ls_move-confirmed_hour ).
      lv_last  = nmax( val1 = lv_last
                       val2 = ls_move-confirmed_hour ).
    ENDLOOP.

    DATA(lv_col) = lv_first.
    WHILE lv_col <= lv_last.
      INSERT VALUE #( key  = condense( CONV string( lv_col ) )
                      text = |{ lv_col WIDTH = 2 ALIGN = RIGHT PAD = `0` }| ) INTO TABLE result-columns.
      lv_col = lv_col + 1.
    ENDWHILE.

  ENDMETHOD.

  METHOD proposals_of.

    " fast movers: a bin touched often that holds stock
    LOOP AT accesses INTO DATA(ls_access) WHERE tasks >= c_fast_tasks.
      DATA(ls_quant) = VALUE #( quants[ bin = ls_access-bin ] OPTIONAL ).
      IF ls_quant IS INITIAL.
        CONTINUE.
      ENDIF.
      INSERT VALUE #( kind    = `Fast mover`
                      bin     = ls_access-bin
                      product = ls_quant-product
                      reason  = |{ ls_access-tasks } picks - closer to the exit|
                      state   = `Warning` ) INTO TABLE result.
    ENDLOOP.

    " slow movers: old stock on a bin nobody touched
    LOOP AT quants INTO ls_quant WHERE age_days >= limit.
      IF line_exists( accesses[ bin = ls_quant-bin ] ) OR line_exists( result[ bin = ls_quant-bin ] ).
        CONTINUE.
      ENDIF.
      INSERT VALUE #( kind    = `Slow mover`
                      bin     = ls_quant-bin
                      product = ls_quant-product
                      reason  = |no pick for { ls_quant-age_days } days - to the reserve|
                      state   = `Information` ) INTO TABLE result.
      IF lines( result ) >= c_max_items.
        EXIT.
      ENDIF.
    ENDLOOP.

  ENDMETHOD.

ENDCLASS.
