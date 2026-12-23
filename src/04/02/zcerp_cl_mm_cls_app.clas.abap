"! <p class="shorttext synchronized" lang="en">Classify materials - the app</p>
"!
"! Start with: <em>?app_start=zcerp_cl_mm_cls_app</em>
"! (with <em>&source=demo</em> for the classes of the mock, without a
"! system)
"!
"! Maintains the characteristics of a material in one of its classes
"! (class type 001): the characteristics as a form - a list of the allowed
"! values where the class has some, else a field, the unit beside it,
"! required ones marked and checked (numbers: digits and decimals) before
"! the save. A second view puts all materials of the class side by side
"! (z2ui5_cl_cci_data_grid, one column per characteristic); a click on a
"! row opens the material. That view goes to spreadsheet through the export
"! popup of ui-toolkit (z2ui5_cl_utk_pop_export). Unsaved values are
"! only dropped after a question.
"! The screen and the code are English.
"!
"! The data come from a <em>zcerp_if_mm_cls_source</em>:
"! zcerp_cl_mm_cls_source_live, which reads and saves through business-api.
"! With <em>source=demo</em> business-api answers with its mock
"! (zcerp_cl_99_app, the common entry, in every roundtrip).
CLASS zcerp_cl_mm_cls_app DEFINITION
  INHERITING FROM zcerp_cl_99_app
  PUBLIC
  FINAL
  CREATE PUBLIC.

  PUBLIC SECTION.

    " ONLY bound data here - PUBLIC attributes are serialized every roundtrip

    "! At most that many characteristics are columns of the class view
    CONSTANTS c_max_columns TYPE i VALUE 10.

    TYPES:
      BEGIN OF ty_s_option,
        key  TYPE string,
        text TYPE string,
      END OF ty_s_option.
    TYPES ty_t_option TYPE STANDARD TABLE OF ty_s_option WITH EMPTY KEY.

    TYPES:
      "! One characteristic of the form
      BEGIN OF ty_s_field,
        name       TYPE string,
        label      TYPE string,
        data_type  TYPE string,
        digits     TYPE i,
        decimals   TYPE i,
        unit       TYPE string,
        required   TYPE abap_bool,
        value      TYPE string,
        " a list of allowed values - a Select, else an Input
        has_list   TYPE abap_bool,
        has_input  TYPE abap_bool,
        options    TYPE ty_t_option,
        hint       TYPE string,
        state      TYPE string,
        state_text TYPE string,
      END OF ty_s_field.
    TYPES ty_t_field TYPE STANDARD TABLE OF ty_s_field WITH EMPTY KEY.

    TYPES:
      "! One material of the class view - the values in C01 to C10, in the
      "! order of the characteristics
      BEGIN OF ty_s_class_row,
        material TYPE string,
        text     TYPE string,
        c01      TYPE string,
        c02      TYPE string,
        c03      TYPE string,
        c04      TYPE string,
        c05      TYPE string,
        c06      TYPE string,
        c07      TYPE string,
        c08      TYPE string,
        c09      TYPE string,
        c10      TYPE string,
      END OF ty_s_class_row.
    TYPES ty_t_class_row TYPE STANDARD TABLE OF ty_s_class_row WITH EMPTY KEY.

    " the search
    DATA search     TYPE string.
    DATA t_material TYPE zcerp_if_mm_cls_source=>ty_t_material.
    DATA found      TYPE string.

    " the material and its class
    DATA has_material TYPE abap_bool.
    DATA material     TYPE string.
    DATA title        TYPE string.
    DATA class        TYPE string.
    DATA t_class      TYPE zcerp_if_mm_cls_source=>ty_t_class.
    DATA has_class    TYPE abap_bool.
    DATA tab          TYPE string VALUE `FORM`.
    DATA t_field      TYPE ty_t_field.

    " the materials of the class
    DATA class_title    TYPE string.
    DATA t_class_column TYPE z2ui5_cl_cci_data_grid=>ty_t_column.
    DATA t_class_row    TYPE ty_t_class_row.

    "! The fields of the form: the characteristics with the values of the
    "! material - a list of the allowed values where there are some (with an
    "! empty entry when the value is not required)
    CLASS-METHODS fields_of
      IMPORTING
        chars         TYPE zcerp_if_mm_cls_source=>ty_t_char
        allowed       TYPE zcerp_if_mm_cls_source=>ty_t_allowed
        values        TYPE zcerp_if_mm_cls_source=>ty_t_value
      RETURNING
        VALUE(result) TYPE ty_t_field.

    "! The fields checked: required ones filled, numbers with at most their
    "! digits and decimals, texts not too long - the state Error with a text
    "! where not
    CLASS-METHODS fields_checked
      IMPORTING
        fields        TYPE ty_t_field
      RETURNING
        VALUE(result) TYPE ty_t_field.

    "! The values of the fields, the empty ones left out
    CLASS-METHODS values_of
      IMPORTING
        fields        TYPE ty_t_field
      RETURNING
        VALUE(result) TYPE zcerp_if_mm_cls_source=>ty_t_value.

    "! The columns of the class view: material, text and one per
    "! characteristic (at most c_max_columns)
    CLASS-METHODS class_columns_of
      IMPORTING
        chars         TYPE zcerp_if_mm_cls_source=>ty_t_char
      RETURNING
        VALUE(result) TYPE z2ui5_cl_cci_data_grid=>ty_t_column.

    "! One row of the class view: the values of a material in the columns of
    "! its characteristics - an allowed value by its text
    CLASS-METHODS class_row_of
      IMPORTING
        material      TYPE zcerp_if_mm_cls_source=>ty_s_material
        chars         TYPE zcerp_if_mm_cls_source=>ty_t_char
        allowed       TYPE zcerp_if_mm_cls_source=>ty_t_allowed
        values        TYPE zcerp_if_mm_cls_source=>ty_t_value
      RETURNING
        VALUE(result) TYPE ty_s_class_row.

  PROTECTED SECTION.
    METHODS app_main REDEFINITION.
    DATA client      TYPE REF TO z2ui5_if_client.
    " the source, kept over the roundtrips
    DATA source      TYPE REF TO zcerp_if_mm_cls_source.
    " the characteristics and allowed values of the class
    DATA mt_char     TYPE zcerp_if_mm_cls_source=>ty_t_char.
    DATA mt_allowed  TYPE zcerp_if_mm_cls_source=>ty_t_allowed.
    " the values as saved - to tell unsaved changes
    DATA mt_saved    TYPE zcerp_if_mm_cls_source=>ty_t_value.
    " what to open once unsaved values may be dropped: OPEN, CLASS, RESET
    DATA mv_next      TYPE string.
    DATA mv_next_arg  TYPE string.
    DATA mv_class_old TYPE string.

    METHODS view_display.
    METHODS on_event.
    METHODS materials_load.
    METHODS material_open
      IMPORTING
        material TYPE string.
    METHODS class_open
      IMPORTING
        class TYPE string.
    METHODS class_view_load.
    METHODS save.
    METHODS export.
    METHODS is_changed
      RETURNING
        VALUE(result) TYPE abap_bool.
    METHODS next_do.
    METHODS discard_ask
      IMPORTING
        next TYPE string
        arg  TYPE string OPTIONAL.

    METHODS source_get
      RETURNING
        VALUE(result) TYPE REF TO zcerp_if_mm_cls_source.

  PRIVATE SECTION.
ENDCLASS.


CLASS zcerp_cl_mm_cls_app IMPLEMENTATION.

  METHOD app_main.

    me->client = client.

    IF client->check_on_init( ).
      materials_load( ).
      " the pump when there is one, else the first material with a class
      IF line_exists( t_material[ material = `P-100` ] ).
        material_open( `P-100` ).
      ENDIF.
      LOOP AT t_material INTO DATA(ls_material) WHERE material IS NOT INITIAL.
        IF has_class = abap_true.
          EXIT.
        ENDIF.
        material_open( ls_material-material ).
      ENDLOOP.
      view_display( ).

    ELSEIF client->check_on_event( z2ui5_cl_utk_pop_confirm=>cs_event-confirmed ).
      " yes, the unsaved values may go
      next_do( ).
      view_display( ).

    ELSEIF client->check_on_navigated( ).
      " no - the values stay, the class shown stays selected; or back from
      " the export popup, where nothing is pending
      IF mv_next = `CLASS`.
        class = mv_class_old.
      ENDIF.
      CLEAR: mv_next, mv_next_arg.
      view_display( ).

    ELSEIF client->check_on_event( ).
      on_event( ).
    ENDIF.

  ENDMETHOD.

  METHOD on_event.

    CASE client->get_event( ).
      WHEN `SEARCH`.
        materials_load( ).
      WHEN `OPEN` OR `ROW`.
        DATA(lv_material) = client->get_event_arg( ).
        IF client->get_event( ) = `ROW`.
          DATA(lv_row) = CONV i( lv_material ).
          IF lv_row < 1 OR lv_row > lines( t_class_row ).
            RETURN.
          ENDIF.
          lv_material = t_class_row[ lv_row ]-material.
        ENDIF.
        IF is_changed( ) = abap_true.
          discard_ask( next = `OPEN`
                       arg  = lv_material ).
          RETURN.
        ENDIF.
        material_open( lv_material ).
        tab = `FORM`.
      WHEN `CLASS`.
        " the Select holds the new class already
        IF is_changed( ) = abap_true.
          discard_ask( next = `CLASS`
                       arg  = class ).
          RETURN.
        ENDIF.
        class_open( class ).
      WHEN `RESET`.
        IF is_changed( ) = abap_false.
          RETURN.
        ENDIF.
        discard_ask( `RESET` ).
        RETURN.
      WHEN `SAVE`.
        save( ).
      WHEN `TAB`.
        IF tab = `CLASS` AND t_class_row IS INITIAL.
          class_view_load( ).
        ENDIF.
      WHEN `RELOAD`.
        class_view_load( ).
      WHEN `EXPORT`.
        export( ).
        RETURN.
      WHEN OTHERS.
        RETURN.
    ENDCASE.

    view_display( ).

  ENDMETHOD.

  METHOD discard_ask.

    mv_next     = next.
    mv_next_arg = arg.
    client->nav_app_call( z2ui5_cl_utk_pop_confirm=>factory(
                              i_question_text       = `The characteristics are changed and not saved. Discard the changes?`
                              i_title               = `Confirmation`
                              i_button_text_confirm = `Discard`
                              i_button_text_cancel  = `Cancel` ) ).

  ENDMETHOD.

  METHOD next_do.

    CASE mv_next.
      WHEN `OPEN`.
        material_open( mv_next_arg ).
        tab = `FORM`.
      WHEN `CLASS`.
        class_open( mv_next_arg ).
      WHEN `RESET`.
        class_open( class ).
        strip->set( `Changes discarded.` ).
    ENDCASE.
    CLEAR: mv_next, mv_next_arg.

  ENDMETHOD.

  METHOD is_changed.

    result = xsdbool( has_class = abap_true AND values_of( t_field ) <> mt_saved ).

  ENDMETHOD.

  METHOD materials_load.

    strip->clear( ).
    source_get( )->materials_find( EXPORTING search    = condense( search )
                                   IMPORTING materials = t_material
                                             messages  = DATA(lt_message) ).
    IF lt_message IS NOT INITIAL.
      strip->set_texts( val  = lt_message
                        type = `Error` ).
    ELSEIF t_material IS INITIAL.
      strip->set( `No material for this search.` ).
    ENDIF.
    found = |Materials ({ lines( t_material ) })|.

  ENDMETHOD.

  METHOD material_open.

    source_get( )->classes_read( EXPORTING material = material
                                 IMPORTING classes  = t_class
                                           messages = DATA(lt_message) ).
    IF lt_message IS NOT INITIAL.
      strip->set_texts( val  = lt_message
                        type = `Error` ).
      RETURN.
    ENDIF.

    strip->clear( ).
    has_material = abap_true.
    me->material = to_upper( condense( material ) ).
    DATA(lv_text) = VALUE #( t_material[ material = me->material ]-text OPTIONAL ).
    title = COND #( WHEN lv_text IS NOT INITIAL THEN |{ me->material } - { lv_text }| ELSE me->material ).

    IF t_class IS INITIAL.
      CLEAR: class, has_class, t_field, mt_saved, mt_char, mt_allowed, t_class_row, t_class_column.
      strip->set( val  = |{ me->material } is not assigned to any material class.|
                  type = `Warning` ).
      RETURN.
    ENDIF.

    " the class shown stays when the material has it too
    class_open( COND #( WHEN line_exists( t_class[ class = class ] ) THEN class ELSE t_class[ 1 ]-class ) ).

  ENDMETHOD.

  METHOD class_open.

    DATA(lo_source) = source_get( ).
    DATA(lv_class_changed) = xsdbool( class <> mv_class_old OR mt_char IS INITIAL ).
    me->class   = class.
    mv_class_old = class.
    has_class   = abap_true.

    IF lv_class_changed = abap_true.
      lo_source->class_read( EXPORTING class    = class
                             IMPORTING chars    = mt_char
                                       allowed  = mt_allowed
                                       messages = DATA(lt_message) ).
      IF lt_message IS NOT INITIAL.
        strip->set_texts( val  = lt_message
                          type = `Error` ).
        RETURN.
      ENDIF.
      CLEAR: t_class_row, t_class_column.
    ENDIF.

    lo_source->values_read( EXPORTING material = material
                                      class    = class
                            IMPORTING values   = DATA(lt_value)
                                      messages = lt_message ).
    IF lt_message IS NOT INITIAL.
      strip->set_texts( val  = lt_message
                        type = `Error` ).
    ENDIF.

    t_field  = fields_of( chars   = mt_char
                          allowed = mt_allowed
                          values  = lt_value ).
    mt_saved = values_of( t_field ).
    class_title = |Materials of class { class } - { VALUE #( t_class[ class = class ]-text OPTIONAL ) }|.
    IF tab = `CLASS` AND t_class_row IS INITIAL.
      class_view_load( ).
    ENDIF.

  ENDMETHOD.

  METHOD class_view_load.

    IF has_class = abap_false.
      RETURN.
    ENDIF.

    DATA(lo_source) = source_get( ).
    lo_source->objects_read( EXPORTING class     = class
                             IMPORTING materials = DATA(lt_material)
                                       messages  = DATA(lt_message) ).
    IF lt_message IS NOT INITIAL.
      strip->set_texts( val  = lt_message
                        type = `Error` ).
      RETURN.
    ENDIF.

    t_class_column = class_columns_of( mt_char ).
    CLEAR t_class_row.
    LOOP AT lt_material INTO DATA(ls_material).
      lo_source->values_read( EXPORTING material = ls_material-material
                                        class    = class
                              IMPORTING values   = DATA(lt_value) ).
      INSERT class_row_of( material = ls_material
                           chars    = mt_char
                           allowed  = mt_allowed
                           values   = lt_value ) INTO TABLE t_class_row.
    ENDLOOP.

  ENDMETHOD.

  METHOD save.

    t_field = fields_checked( t_field ).
    IF line_exists( t_field[ state = `Error` ] ).
      strip->set( val  = `Please correct the marked characteristics.`
                  type = `Error` ).
      RETURN.
    ENDIF.

    source_get( )->values_save( EXPORTING material = material
                                          class    = class
                                          chars    = mt_char
                                          values   = values_of( t_field )
                                IMPORTING messages = DATA(lt_message)
                                          is_error = DATA(lv_error) ).
    IF lv_error = abap_true.
      DATA(lt_text) = VALUE string_table( ).
      LOOP AT lt_message INTO DATA(ls_message) WHERE type = `Error`.
        INSERT ls_message-text INTO TABLE lt_text.
      ENDLOOP.
      strip->set_texts( val  = lt_text
                        type = `Error` ).
      RETURN.
    ENDIF.

    " read back - as the system has it now
    class_open( class ).
    CLEAR t_class_row.
    IF tab = `CLASS`.
      class_view_load( ).
    ENDIF.
    strip->set( val  = |Characteristics of { material } in class { class } saved.|
                type = `Success` ).

  ENDMETHOD.

  METHOD export.

    IF t_class_row IS INITIAL.
      class_view_load( ).
    ENDIF.
    IF t_class_row IS INITIAL.
      strip->set( val  = `No materials to export.`
                  type = `Warning` ).
      view_display( ).
      RETURN.
    ENDIF.

    " the columns of the class view, headed as on the screen - the export
    " popup of ui-toolkit lets the user pick them and writes the file
    DATA(lt_field) = VALUE z2ui5_cl_utk_pop_export=>ty_t_field( ).
    LOOP AT t_class_column INTO DATA(ls_column).
      INSERT VALUE #( name  = ls_column-field
                      label = ls_column-title ) INTO TABLE lt_field.
    ENDLOOP.

    TRY.
        DATA(lo_export) = z2ui5_cl_utk_pop_export=>factory( i_tab       = t_class_row
                                                            i_fields    = lt_field
                                                            i_file_name = |characteristics-{ to_lower( class ) }.xlsx| ).
      CATCH cx_root INTO DATA(lx_error).
        strip->set( val  = lx_error->get_text( )
                    type = `Error` ).
        view_display( ).
        RETURN.
    ENDTRY.

    client->nav_app_call( lo_export ).

  ENDMETHOD.

  METHOD fields_of.

    LOOP AT chars INTO DATA(ls_char).
      DATA(ls_field) = VALUE ty_s_field( name      = ls_char-name
                                         label     = COND #( WHEN ls_char-text IS NOT INITIAL THEN ls_char-text
                                                             ELSE ls_char-name )
                                         data_type = ls_char-data_type
                                         digits    = ls_char-digits
                                         decimals  = ls_char-decimals
                                         unit      = ls_char-unit
                                         required  = ls_char-required
                                         value     = VALUE #( values[ name = ls_char-name ]-value OPTIONAL )
                                         state     = `None` ).
      LOOP AT allowed INTO DATA(ls_allowed) WHERE name = ls_char-name.
        INSERT VALUE #( key  = ls_allowed-value
                        text = |{ ls_allowed-value } - { ls_allowed-text }| ) INTO TABLE ls_field-options.
      ENDLOOP.
      ls_field-has_list  = xsdbool( ls_field-options IS NOT INITIAL ).
      ls_field-has_input = xsdbool( ls_field-has_list = abap_false ).
      IF ls_field-has_list = abap_true AND ls_field-required = abap_false.
        INSERT VALUE #( key  = ``
                        text = `(no value)` ) INTO ls_field-options INDEX 1.
      ENDIF.
      ls_field-hint = COND #( WHEN ls_field-data_type = zcerp_if_mm_cls_source=>cs_type-num
                              THEN |Number, { ls_field-digits } digits, { ls_field-decimals } of them decimals|
                              WHEN ls_field-has_list = abap_false AND ls_field-digits > 0
                              THEN |Text, up to { ls_field-digits } characters| ).
      INSERT ls_field INTO TABLE result.
    ENDLOOP.

  ENDMETHOD.

  METHOD fields_checked.

    result = fields.
    LOOP AT result REFERENCE INTO DATA(lr_field).
      lr_field->value      = condense( lr_field->value ).
      lr_field->state      = `None`.
      lr_field->state_text = ``.

      IF lr_field->value IS INITIAL.
        IF lr_field->required = abap_true.
          lr_field->state      = `Error`.
          lr_field->state_text = `Required characteristic - please enter a value.`.
        ENDIF.
        CONTINUE.
      ENDIF.

      IF lr_field->data_type = zcerp_if_mm_cls_source=>cs_type-num.
        " a decimal comma or point, no thousands separator
        DATA(lv_number) = replace( val  = lr_field->value
                                   sub  = `,`
                                   with = `.` ).
        IF NOT matches( val   = lv_number
                        regex = `^-?[0-9]+(\.[0-9]+)?$` ).
          lr_field->state      = `Error`.
          lr_field->state_text = `Not a number.`.
          CONTINUE.
        ENDIF.
        SPLIT lv_number AT `.` INTO DATA(lv_int) DATA(lv_dec).
        lv_int = replace( val  = lv_int
                          sub  = `-`
                          with = `` ).
        IF strlen( lv_dec ) > lr_field->decimals.
          lr_field->state      = `Error`.
          lr_field->state_text = |At most { lr_field->decimals } decimal places.|.
        ELSEIF lr_field->digits > 0 AND strlen( lv_int ) > lr_field->digits - lr_field->decimals.
          lr_field->state      = `Error`.
          lr_field->state_text = |At most { lr_field->digits - lr_field->decimals } digits before the decimal point.|.
        ENDIF.
      ELSEIF lr_field->has_list = abap_true.
        IF NOT line_exists( lr_field->options[ key = lr_field->value ] ).
          lr_field->state      = `Error`.
          lr_field->state_text = `Not an allowed value.`.
        ENDIF.
      ELSEIF lr_field->digits > 0 AND strlen( lr_field->value ) > lr_field->digits.
        lr_field->state      = `Error`.
        lr_field->state_text = |At most { lr_field->digits } characters.|.
      ENDIF.
    ENDLOOP.

  ENDMETHOD.

  METHOD values_of.

    LOOP AT fields INTO DATA(ls_field).
      DATA(lv_value) = condense( ls_field-value ).
      IF lv_value IS NOT INITIAL.
        INSERT VALUE #( name  = ls_field-name
                        value = lv_value ) INTO TABLE result.
      ENDIF.
    ENDLOOP.

  ENDMETHOD.

  METHOD class_columns_of.

    result = VALUE #(
      ( field = `MATERIAL` title = `Material`  width = `90` frozen = abap_true header_filter = abap_true )
      ( field = `TEXT`     title = `Short text`  min_width = `160` ) ).
    LOOP AT chars INTO DATA(ls_char) TO c_max_columns.
      INSERT VALUE #( field         = |C{ sy-tabix WIDTH = 2 ALIGN = RIGHT PAD = '0' }|
                      title         = COND #( WHEN ls_char-unit IS NOT INITIAL THEN |{ ls_char-text } ({ ls_char-unit })|
                                              ELSE ls_char-text )
                      min_width     = `110`
                      header_filter = xsdbool( ls_char-data_type <> zcerp_if_mm_cls_source=>cs_type-num ) )
             INTO TABLE result.
    ENDLOOP.

  ENDMETHOD.

  METHOD class_row_of.

    result = VALUE #( material = material-material
                      text     = material-text ).
    LOOP AT chars INTO DATA(ls_char) TO c_max_columns.
      ASSIGN COMPONENT |C{ sy-tabix WIDTH = 2 ALIGN = RIGHT PAD = '0' }| OF STRUCTURE result TO FIELD-SYMBOL(<lv_cell>).
      IF sy-subrc <> 0.
        CONTINUE.
      ENDIF.
      DATA(lv_value) = VALUE #( values[ name = ls_char-name ]-value OPTIONAL ).
      <lv_cell> = VALUE #( allowed[ name = ls_char-name value = lv_value ]-text DEFAULT lv_value ).
    ENDLOOP.

  ENDMETHOD.

  METHOD source_get.

    IF source IS NOT BOUND.
      source = NEW zcerp_cl_mm_cls_source_live( ).
    ENDIF.
    result = source.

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

    DATA(box) = zcerp_cl_99_showcase=>workspace( page = page app = `ZCERP_CL_MM_CLS_APP`
        title = `Classify material` ).

    box->ele( `HBox`
        )->a( n = `alignItems` v = `End`
        )->a( n = `wrap`       v = `Wrap`
        )->ele( `VBox`
            )->a( n = `class` v = `sapUiSmallMarginEnd`
            )->tag( `Label`
                )->a( n = `text`     v = `Number or text`
                )->a( n = `labelFor` v = `search`
            )->tag( `SearchField`
                )->a( n = `id`     v = `search`
                )->a( n = `value`  v = client->_bind( search )
                )->a( n = `search` v = client->_event( `SEARCH` )
                )->a( n = `width`  v = `16rem`
        )->end(
        )->tag( `Button`
            )->a( n = `text`  v = `Search`
            )->a( n = `icon`  v = `sap-icon://search`
            )->a( n = `type`  v = `Emphasized`
            )->a( n = `press` v = client->_event( `SEARCH` ) ).

    strip->set_output( client      = client
                       view        = box
                       style_class = `sapUiSmallMarginTop` ).

    DATA(split) = box->ele( `HBox`
        )->a( n = `class` v = `sapUiSmallMarginTop` ).

    DATA(left) = split->ele( `VBox`
        )->a( n = `width` v = `20rem`
        )->a( n = `class` v = `sapUiSmallMarginEnd` ).
    left->tag( `Title`
        )->a( n = `text`  v = client->_bind( found )
        )->a( n = `level` v = `H4` ).
    left->ele( `ScrollContainer`
        )->a( n = `height`   v = `640px`
        )->a( n = `vertical` v = `true`
        )->ele( `List`
            )->a( n = `items`      v = client->_bind( t_material )
            )->a( n = `noDataText` v = `No material found`
            )->ele( `items`
                )->tag( `StandardListItem`
                    )->a( n = `title`       v = `{MATERIAL}`
                    )->a( n = `description` v = `{TEXT}`
                    )->a( n = `type`        v = `Navigation`
                    )->a( n = `press`       v = client->_event( val   = `OPEN`
                                                                arg = `${MATERIAL}` ) ).

    DATA(detail) = split->ele( `VBox`
        )->a( n = `width`   v = `100%`
        )->a( n = `visible` v = client->_bind( has_material ) ).

    detail->ele( `HBox`
        )->a( n = `justifyContent` v = `SpaceBetween`
        )->a( n = `alignItems`     v = `End`
        )->tag( `Title`
            )->a( n = `text`  v = client->_bind( title )
            )->a( n = `level` v = `H3`
        )->ele( `VBox`
            )->a( n = `visible` v = client->_bind( has_class )
            )->tag( `Label`
                )->a( n = `text`     v = `Class`
                )->a( n = `labelFor` v = `class`
            )->ele( `Select`
                )->a( n = `id`          v = `class`
                )->a( n = `selectedKey` v = client->_bind( class )
                )->a( n = `items`       v = client->_bind( t_class )
                )->a( n = `change`      v = client->_event( `CLASS` )
                )->a( n = `width`       v = `18rem`
                )->tag( n  = `Item`
                        ns = `core`
                    )->a( n = `key`  v = `{CLASS}`
                    )->a( n = `text` v = `{CLASS} - {TEXT}` ).

    DATA(tabs) = detail->ele( `IconTabBar`
        )->a( n = `selectedKey` v = client->_bind( tab )
        )->a( n = `select`      v = client->_event( `TAB` )
        )->a( n = `expandable`  v = `false`
        )->a( n = `visible`     v = client->_bind( has_class )
        )->ele( `items` ).

    " the form of the characteristics
    DATA(form_tab) = tabs->ele( `IconTabFilter`
        )->a( n = `text` v = `Characteristics`
        )->a( n = `icon` v = `sap-icon://form`
        )->a( n = `key`  v = `FORM` ).

    DATA(table) = form_tab->ele( `Table`
        )->a( n = `items`      v = client->_bind( t_field )
        )->a( n = `noDataText` v = `The class has no characteristics` ).
    table->ele( `columns`
        )->ele( `Column`
            )->a( n = `width` v = `16rem`
            )->tag( `Text`
                )->a( n = `text` v = `Characteristic`
        )->end(
        )->ele( `Column`
            )->tag( `Text`
                )->a( n = `text` v = `Value`
        )->end(
        )->ele( `Column`
            )->a( n = `width` v = `5rem`
            )->tag( `Text`
                )->a( n = `text` v = `Unit`
        )->end(
        )->ele( `Column`
            )->a( n = `minScreenWidth` v = `Desktop`
            )->a( n = `demandPopin`    v = `true`
            )->tag( `Text`
                )->a( n = `text` v = `Format` ).
    table->ele( `items`
        )->ele( `ColumnListItem`
            )->ele( `cells`
                )->ele( `VBox`
                    )->tag( `Label`
                        )->a( n = `text`     v = `{LABEL}`
                        )->a( n = `required` v = `{REQUIRED}`
                        )->a( n = `design`   v = `Bold`
                    )->tag( `Text`
                        )->a( n = `text` v = `{NAME}`
                )->end(
                )->ele( `VBox`
                    )->ele( `Select`
                        )->a( n = `selectedKey`    v = `{VALUE}`
                        )->a( n = `items`          v = `{ path: 'OPTIONS', templateShareable: false }`
                        )->a( n = `visible`        v = `{HAS_LIST}`
                        )->a( n = `valueState`     v = `{STATE}`
                        )->a( n = `valueStateText` v = `{STATE_TEXT}`
                        )->a( n = `width`          v = `100%`
                        )->tag( n  = `Item`
                                ns = `core`
                            )->a( n = `key`  v = `{KEY}`
                            )->a( n = `text` v = `{TEXT}`
                    )->end(
                    )->tag( `Input`
                        )->a( n = `value`          v = `{VALUE}`
                        )->a( n = `visible`        v = `{HAS_INPUT}`
                        )->a( n = `valueState`     v = `{STATE}`
                        )->a( n = `valueStateText` v = `{STATE_TEXT}`
                        )->a( n = `width`          v = `100%`
                )->end(
                )->tag( `Text`
                    )->a( n = `text` v = `{UNIT}`
                )->tag( `Text`
                    )->a( n = `text` v = `{HINT}` ).

    form_tab->ele( `HBox`
        )->a( n = `class` v = `sapUiSmallMarginTop`
        )->tag( `Button`
            )->a( n = `text`  v = `Save`
            )->a( n = `icon`  v = `sap-icon://save`
            )->a( n = `type`  v = `Emphasized`
            )->a( n = `class` v = `sapUiSmallMarginEnd`
            )->a( n = `press` v = client->_event( `SAVE` )
        )->tag( `Button`
            )->a( n = `text`  v = `Discard changes`
            )->a( n = `icon`  v = `sap-icon://reset`
            )->a( n = `press` v = client->_event( `RESET` ) ).

    " the materials of the class side by side
    DATA(class_tab) = tabs->ele( `IconTabFilter`
        )->a( n = `text` v = `Class view`
        )->a( n = `icon` v = `sap-icon://table-view`
        )->a( n = `key`  v = `CLASS` ).

    class_tab->ele( `HBox`
        )->a( n = `justifyContent` v = `SpaceBetween`
        )->a( n = `alignItems`     v = `Center`
        )->a( n = `class`          v = `sapUiTinyMarginBottom`
        )->tag( `Title`
            )->a( n = `text`  v = client->_bind( class_title )
            )->a( n = `level` v = `H4`
        )->ele( `HBox`
            )->tag( `Button`
                )->a( n = `text`  v = `Refresh`
                )->a( n = `icon`  v = `sap-icon://refresh`
                )->a( n = `class` v = `sapUiSmallMarginEnd`
                )->a( n = `press` v = client->_event( `RELOAD` )
            )->tag( `Button`
                )->a( n = `text`  v = `spreadsheet`
                )->a( n = `icon`  v = `sap-icon://excel-attachment`
                )->a( n = `press` v = client->_event( `EXPORT` ) ).

    IF t_class_column IS NOT INITIAL.
      z2ui5_cl_cci_data_grid=>render( view     = class_tab
                                      columns  = client->_bind( t_class_column )
                                      rows     = client->_bind( t_class_row )
                                      editable = `false`
                                      language = `en`
                                      height   = `360px`
                                      rowpress = client->_event( val = `ROW`
                                                                 arg = `${$parameters>/row}` ) ).
    ENDIF.

    client->view_display( view->stringify( ) ).

  ENDMETHOD.

ENDCLASS.
