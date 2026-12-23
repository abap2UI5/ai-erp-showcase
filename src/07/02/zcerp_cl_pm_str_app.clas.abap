"! <p class="shorttext synchronized" lang="en">Structure of technical objects - the app</p>
"!
"! Start with: <em>?app_start=zcerp_cl_pm_str_app</em>
"! (with <em>&source=demo</em> for the sample plant 1000, without a system,
"! <em>&equipment=...</em> for the head equipment)
"!
"! Creates the structure of a plant in one go: a template (zcerp_cl_pm_str_tpl,
"! chosen by the object type of the head equipment or by hand) names the
"! components; below the head equipment each becomes an equipment of its
"! own, installed in the head or in the component it is part of. The table
"! lists the components with the description they get - to be changed or
"! left out (a component left out takes its parts with it) -, the
"! organisation chart (z2ui5_cl_cci_org_chart) shows the tree that is
"! created. "Create structure" creates the equipments after a confirmation
"! (z2ui5_cl_utk_pop_confirm), the parts after the part they belong to; the
"! first error stops it, what is created stays and is shown.
"!
"! Functional locations cannot be created through business-api: the
"! structure is a hierarchy of equipments.
"!
"! The data come from a <em>zcerp_if_pm_str_source</em>:
"! zcerp_cl_pm_str_source_live. With <em>source=demo</em> business-api
"! answers with its mock (zcerp_cl_99_app, the common entry, in every roundtrip).
CLASS zcerp_cl_pm_str_app DEFINITION
  INHERITING FROM zcerp_cl_99_app
  PUBLIC
  FINAL
  CREATE PUBLIC.

  PUBLIC SECTION.

    "! The key of the head equipment in the chart
    CONSTANTS c_head_key TYPE string VALUE `HEAD`.

    TYPES:
      BEGIN OF ty_s_row,
        pos       TYPE string,
        parent    TYPE string,
        " the depth below the head, from 1
        level     TYPE i,
        " the component of the template, indented by its depth
        component TYPE string,
        type      TYPE string,
        " the description of the new equipment - may be changed
        text      TYPE string,
        included  TYPE abap_bool,
        " created: its number
        equipment TYPE string,
        status    TYPE string,
        state     TYPE string,
      END OF ty_s_row.
    TYPES ty_t_row TYPE STANDARD TABLE OF ty_s_row WITH EMPTY KEY.

    TYPES:
      BEGIN OF ty_s_choice,
        key  TYPE string,
        text TYPE string,
      END OF ty_s_choice.
    TYPES ty_t_choice TYPE STANDARD TABLE OF ty_s_choice WITH EMPTY KEY.

    " ONLY bound data here - PUBLIC attributes are serialized every roundtrip
    DATA head        TYPE string.
    DATA head_state  TYPE string.
    DATA head_info   TYPE string.
    DATA template    TYPE string.
    DATA t_template  TYPE ty_t_choice.
    DATA t_row       TYPE ty_t_row.
    DATA t_node      TYPE z2ui5_cl_cci_org_chart=>ty_t_node.
    DATA can_create  TYPE abap_bool.
    DATA done        TYPE abap_bool.

    "! The rows of a template below a head equipment: the description of
    "! a component is its text and the tag of the head (Drive motor K-201)
    CLASS-METHODS rows_map
      IMPORTING
        components    TYPE zcerp_cl_pm_str_tpl=>ty_t_row
        head_text     TYPE string
      RETURNING
        VALUE(result) TYPE ty_t_row.

    "! The tag of a technical object in its text: the last word with a
    "! hyphen and a digit (Screw compressor K-201: K-201; not the 5,5 of
    "! Electric motor M-102 5,5 kW) - initial when there is none
    CLASS-METHODS tag_of
      IMPORTING
        !text         TYPE string
      RETURNING
        VALUE(result) TYPE string.

    "! Whether a row is created: included, and its parents as well
    CLASS-METHODS is_included
      IMPORTING
        !rows         TYPE ty_t_row
        pos           TYPE string
      RETURNING
        VALUE(result) TYPE abap_bool.

    "! The tree as the organisation chart shows it: the head equipment and
    "! the rows that are created
    CLASS-METHODS nodes_map
      IMPORTING
        is_head       TYPE zcerp_if_pm_str_source=>ty_s_equipment
        !rows         TYPE ty_t_row
      RETURNING
        VALUE(result) TYPE z2ui5_cl_cci_org_chart=>ty_t_node.

  PROTECTED SECTION.
    METHODS app_main REDEFINITION.
    DATA client      TYPE REF TO z2ui5_if_client.
    DATA source      TYPE REF TO zcerp_if_pm_str_source.
    DATA ms_head     TYPE zcerp_if_pm_str_source=>ty_s_equipment.
    DATA mt_tpl      TYPE zcerp_cl_pm_str_tpl=>ty_t_row.

    METHODS view_display.
    METHODS on_event.
    METHODS head_check.
    METHODS templates_load.
    METHODS template_apply.
    METHODS preview.
    METHODS structure_create.
    METHODS source_get
      RETURNING
        VALUE(result) TYPE REF TO zcerp_if_pm_str_source.

  PRIVATE SECTION.
ENDCLASS.


CLASS zcerp_cl_pm_str_app IMPLEMENTATION.

  METHOD app_main.

    me->client = client.

    IF client->check_on_init( ).
      head = client->get_start_param( `equipment` ).
      IF head IS INITIAL.
        head = sample( `PM_STRUCTURE_EQUIPMENT` ).
      ENDIF.
      templates_load( ).
      IF head IS NOT INITIAL.
        head_check( ).
      ELSE.
        template_apply( ).
      ENDIF.
      view_display( ).
    ELSEIF client->check_on_event( z2ui5_cl_utk_pop_confirm=>cs_event-confirmed ).
      structure_create( ).
      view_display( ).
    ELSEIF client->check_on_navigated( ).
      view_display( ).
    ELSEIF client->check_on_event( ).
      on_event( ).
    ENDIF.

  ENDMETHOD.

  METHOD templates_load.

    CLEAR t_template.
    mt_tpl = zcerp_cl_pm_str_tpl=>rows( ).
    LOOP AT zcerp_cl_pm_str_tpl=>templates( mt_tpl ) INTO DATA(ls_template).
      INSERT VALUE #( key  = ls_template-template
                      text = |{ ls_template-text } ({ ls_template-components } parts)| ) INTO TABLE t_template.
    ENDLOOP.
    IF t_template IS INITIAL.
      CLEAR template.
      strip->set( val  = |No template set up (table { zcerp_cl_pm_str_tpl=>c_table }).|
                  type = `Warning` ).
    ELSEIF NOT line_exists( t_template[ key = template ] ).
      template = t_template[ 1 ]-key.
    ENDIF.

  ENDMETHOD.

  METHOD view_display.

    DATA(view) = z2ui5_cl_ui5_view_builder=>factory( ).

    DATA(root) = view->ele( n  = `View`
                            ns = `mvc`
        )->a( n = `xmlns`
              v = `sap.m`
        )->a( n = `xmlns:mvc`
              v = `sap.ui.core.mvc`
        )->a( n = `xmlns:core`
              v = `sap.ui.core` ).

    z2ui5_cl_cci=>xmlns( root ).

    DATA(page) = root->a( n = `displayBlock`
                          v = `true`
        )->a( n = `height`
              v = `100%`

        )->ele( `Page`
            )->a( n = `class` v = `erpPage erpWork` ).
    zcerp_cl_99_showcase=>toolbar( page = page title = `AI ERP Showcase` icon = `sap-icon://factory`
        back = COND #( WHEN client->check_app_prev_stack( ) = abap_true THEN client->_event_nav_app_leave( ) ) ).

    DATA(box) = zcerp_cl_99_showcase=>workspace( page = page app = `ZCERP_CL_PM_STR_APP`
        title = `Technical object structure` ).

    box->ele( `HBox`
        )->a( n = `alignItems`
              v = `End`
        )->a( n = `wrap`
              v = `Wrap`
        )->ele( `VBox`
            )->a( n = `class`
                  v = `sapUiSmallMarginEnd`
            )->tag( `Label`
                )->a( n = `text`
                      v = `Head equipment`
                )->a( n = `labelFor`
                      v = `head`
                )->a( n = `required`
                      v = `true`
            )->tag( `Input`
                )->a( n = `id`
                      v = `head`
                )->a( n = `value`
                      v = client->_bind( head )
                )->a( n = `valueState`
                      v = client->_bind( head_state )
                )->a( n = `submit`
                      v = client->_event( `HEAD` )
                )->a( n = `width`
                      v = `10rem`
        )->end(
        )->ele( `VBox`
            )->a( n = `class`
                  v = `sapUiSmallMarginEnd`
            )->tag( `Label`
                )->a( n = `text`
                      v = `Template`
                )->a( n = `labelFor`
                      v = `template`
            )->ele( `Select`
                )->a( n = `id`
                      v = `template`
                )->a( n = `items`
                      v = client->_bind( t_template )
                )->a( n = `selectedKey`
                      v = client->_bind( template )
                )->a( n = `change`
                      v = client->_event( `TEMPLATE` )
                )->a( n = `width`
                      v = `20rem`
                )->tag( `core:Item`
                    )->a( n = `key`
                          v = `{KEY}`
                    )->a( n = `text`
                          v = `{TEXT}`
            )->end(
        )->end(
        )->tag( `Button`
            )->a( n = `text`
                  v = `Inspect`
            )->a( n = `icon`
                  v = `sap-icon://inspection`
            )->a( n = `class`
                  v = `sapUiSmallMarginEnd`
            )->a( n = `press`
                  v = client->_event( `HEAD` )
        )->tag( `Button`
            )->a( n = `text`
                  v = `Create structure`
            )->a( n = `icon`
                  v = `sap-icon://tree`
            )->a( n = `type`
                  v = `Emphasized`
            )->a( n = `enabled`
                  v = client->_bind( can_create )
            )->a( n = `class`
                  v = `sapUiSmallMarginEnd`
            )->a( n = `press`
                  v = client->_event( `CREATE` )
        )->tag( `Button`
            )->a( n = `text`
                  v = `New structure`
            )->a( n = `icon`
                  v = `sap-icon://add`
            )->a( n = `visible`
                  v = client->_bind( done )
            )->a( n = `class`
                  v = `sapUiSmallMarginEnd`
            )->a( n = `press`
                  v = client->_event( `RESTART` ) ).

    box->tag( `Text`
        )->a( n = `text`
              v = client->_bind( head_info )
        )->a( n = `class`
              v = `sapUiTinyMarginTop` ).

    strip->set_output( client      = client
                       view        = box
                       style_class = `sapUiSmallMarginTop` ).

    DATA(split) = box->ele( `HBox`
        )->a( n = `wrap`
              v = `Wrap`
        )->a( n = `class`
              v = `sapUiSmallMarginTop` ).

    DATA(table) = split->ele( `Table`
        )->a( n = `headerText`
              v = `Components of the template`
        )->a( n = `items`
              v = client->_bind( t_row )
        )->a( n = `noDataText`
              v = `The template has no components.`
        )->a( n = `width`
              v = `44rem`
        )->a( n = `class`
              v = `sapUiSmallMarginEnd` ).

    table->ele( `columns`
        )->ele( `Column`
            )->a( n = `width`
                  v = `5rem`
            )->tag( `Text`
                )->a( n = `text`
                      v = `Create`
        )->end(
        )->ele( `Column`
            )->tag( `Text`
                )->a( n = `text`
                      v = `Component`
        )->end(
        )->ele( `Column`
            )->a( n = `width`
                  v = `16rem`
            )->tag( `Text`
                )->a( n = `text`
                      v = `Description of the equipment`
        )->end(
        )->ele( `Column`
            )->tag( `Text`
                )->a( n = `text`
                      v = `Equipment` ).

    table->ele( `items`
        )->ele( `ColumnListItem`
            )->ele( `cells`
                )->tag( `CheckBox`
                    )->a( n = `selected`
                          v = `{INCLUDED}`
                    )->a( n = `enabled`
                          v = `{= !${EQUIPMENT} }`
                    )->a( n = `select`
                          v = client->_event( `PREVIEW` )
                )->tag( `ObjectIdentifier`
                    )->a( n = `title`
                          v = `{COMPONENT}`
                    )->a( n = `text`
                          v = `{TYPE}`
                )->tag( `Input`
                    )->a( n = `value`
                          v = `{TEXT}`
                    )->a( n = `maxLength`
                          v = `40`
                    )->a( n = `enabled`
                          v = `{= !${EQUIPMENT} }`
                    )->a( n = `change`
                          v = client->_event( `PREVIEW` )
                )->tag( `ObjectStatus`
                    )->a( n = `text`
                          v = `{STATUS}`
                    )->a( n = `state`
                          v = `{STATE}` ).

    DATA(chart_box) = split->ele( `VBox`
        )->a( n = `width`
              v = `34rem` ).
    chart_box->tag( `Title`
        )->a( n = `text`
              v = `Preview`
        )->a( n = `level`
              v = `H3` ).
    z2ui5_cl_cci_org_chart=>render(
        view   = chart_box
        nodes  = client->_bind( t_node )
        height = `420px` ).

    client->view_display( view->stringify( ) ).

  ENDMETHOD.

  METHOD on_event.

    CASE client->get_event( ).
      WHEN `HEAD`.
        head_check( ).
      WHEN `TEMPLATE`.
        template_apply( ).
      WHEN `PREVIEW`.
        preview( ).
      WHEN `RESTART`.
        CLEAR done.
        strip->clear( ).
        head_check( ).
      WHEN `CREATE`.
        preview( ).
        IF can_create = abap_false.
          view_display( ).
          RETURN.
        ENDIF.
        DATA(lv_count) = 0.
        LOOP AT t_row TRANSPORTING NO FIELDS WHERE included = abap_true AND equipment IS INITIAL.
          lv_count = lv_count + 1.
        ENDLOOP.
        client->nav_app_call( z2ui5_cl_utk_pop_confirm=>factory(
            i_question_text       = |Create { lv_count } equipments below { ms_head-text } ({ ms_head-equipment })?|
            i_title               = `Create structure`
            i_button_text_confirm = `Create`
            i_button_text_cancel  = `Cancel` ) ).
        RETURN.
    ENDCASE.
    view_display( ).

  ENDMETHOD.

  METHOD head_check.

    CLEAR: ms_head, head_info, done.
    head_state = `None`.
    source_get( )->equipment_read( EXPORTING number    = head
                                   IMPORTING equipment = ms_head
                                             messages  = DATA(lt_message) ).
    IF ms_head IS INITIAL.
      head_state = `Error`.
      strip->set_texts( val  = lt_message
                        type = `Error` ).
      template_apply( ).
      RETURN.
    ENDIF.
    head       = ms_head-equipment.
    head_state = `Success`.
    head_info  = |{ ms_head-text }, object type { ms_head-type }, plant { ms_head-plant }| &&
                 COND #( WHEN ms_head-funct_loc IS NOT INITIAL THEN |, location { ms_head-funct_loc }| ) &&
                 COND #( WHEN ms_head-superior IS NOT INITIAL THEN |, installed in { ms_head-superior }| ).
    " the template of the object type, where there is one
    IF line_exists( t_template[ key = ms_head-type ] ).
      template = ms_head-type.
    ENDIF.
    strip->set( val  = `Check the descriptions, deselect the components not needed, then create the structure.`
                type = `Information` ).
    template_apply( ).

  ENDMETHOD.

  METHOD template_apply.

    CLEAR done.
    t_row = rows_map( components = zcerp_cl_pm_str_tpl=>components( rows     = mt_tpl
                                                                     template = template )
                      head_text  = ms_head-text ).
    preview( ).

  ENDMETHOD.

  METHOD preview.

    LOOP AT t_row ASSIGNING FIELD-SYMBOL(<ls_row>) WHERE equipment IS INITIAL.
      IF is_included( rows = t_row
                      pos  = <ls_row>-pos ) = abap_true.
        <ls_row>-status = `will be created`.
        <ls_row>-state  = `Information`.
      ELSE.
        <ls_row>-status = `left out`.
        <ls_row>-state  = `None`.
      ENDIF.
    ENDLOOP.
    t_node = nodes_map( is_head = ms_head
                        rows    = t_row ).
    can_create = xsdbool( ms_head IS NOT INITIAL AND done = abap_false
                          AND line_exists( t_node[ state = z2ui5_cl_cci_org_chart=>cs_state-information ] ) ).

  ENDMETHOD.

  METHOD structure_create.

    DATA lv_created TYPE i.

    IF ms_head IS INITIAL.
      RETURN.
    ENDIF.
    LOOP AT t_row ASSIGNING FIELD-SYMBOL(<ls_row>) WHERE equipment IS INITIAL.
      IF is_included( rows = t_row
                      pos  = <ls_row>-pos ) = abap_false.
        CONTINUE.
      ENDIF.
      IF condense( <ls_row>-text ) = ``.
        <ls_row>-text = <ls_row>-component.
      ENDIF.
      " the parent was created before: the rows are in the order of their positions
      DATA(lv_superior) = COND string( WHEN <ls_row>-parent = zcerp_cl_pm_str_tpl=>c_head
                                       THEN ms_head-equipment
                                       ELSE VALUE #( t_row[ pos = <ls_row>-parent ]-equipment OPTIONAL ) ).
      source_get( )->equipment_create( EXPORTING new       = VALUE #( text     = condense( <ls_row>-text )
                                                                      type     = <ls_row>-type
                                                                      plant    = ms_head-plant
                                                                      superior = lv_superior )
                                       IMPORTING equipment = DATA(lv_equipment)
                                                 is_error  = DATA(lv_error)
                                                 messages  = DATA(lt_message) ).
      IF lv_error = abap_true.
        <ls_row>-status = `Error`.
        <ls_row>-state  = `Error`.
        strip->set( val  = |{ lv_created } equipments created, then at { <ls_row>-component }: | &&
                           concat_lines_of( table = lt_message
                                            sep   = ` ` )
                    type = `Error` ).
        t_node    = nodes_map( is_head = ms_head
                               rows    = t_row ).
        RETURN.
      ENDIF.
      <ls_row>-equipment = lv_equipment.
      <ls_row>-status    = |created: { lv_equipment }|.
      <ls_row>-state     = `Success`.
      lv_created = lv_created + 1.
    ENDLOOP.

    done       = abap_true.
    can_create = abap_false.
    strip->set( val  = |{ lv_created } equipments created below { ms_head-text } ({ ms_head-equipment }).|
                type = `Success` ).
    t_node     = nodes_map( is_head = ms_head
                            rows    = t_row ).

  ENDMETHOD.

  METHOD source_get.

    IF source IS NOT BOUND.
      source = NEW zcerp_cl_pm_str_source_live( ).
    ENDIF.
    result = source.

  ENDMETHOD.

  METHOD rows_map.

    DATA(lv_tag) = tag_of( head_text ).
    LOOP AT components INTO DATA(ls_component).
      " the depth: one more than the parent's
      DATA(lv_level) = 1.
      IF ls_component-parent <> zcerp_cl_pm_str_tpl=>c_head.
        lv_level = VALUE #( result[ pos = ls_component-parent ]-level OPTIONAL ) + 1.
      ENDIF.
      DATA(lv_text) = condense( |{ ls_component-text } { lv_tag }| ).
      IF strlen( lv_text ) > 40.
        lv_text = lv_text(40).
      ENDIF.
      INSERT VALUE #( pos       = ls_component-pos
                      parent    = ls_component-parent
                      level     = lv_level
                      component = repeat( val = `· `
                                          occ = lv_level - 1 ) && ls_component-text
                      type      = ls_component-type
                      text      = lv_text
                      included  = abap_true ) INTO TABLE result.
    ENDLOOP.

  ENDMETHOD.

  METHOD tag_of.

    SPLIT condense( text ) AT ` ` INTO TABLE DATA(lt_word).
    DATA(lv_index) = lines( lt_word ).
    WHILE lv_index > 0.
      DATA(lv_word) = lt_word[ lv_index ].
      IF lv_word CA `0123456789` AND lv_word CA `-`.
        result = lv_word.
        RETURN.
      ENDIF.
      lv_index = lv_index - 1.
    ENDWHILE.

  ENDMETHOD.

  METHOD is_included.

    DATA(lv_pos) = pos.
    DO.
      READ TABLE rows INTO DATA(ls_row) WITH KEY pos = lv_pos.
      IF sy-subrc <> 0 OR ls_row-included = abap_false.
        RETURN.
      ENDIF.
      IF ls_row-parent = zcerp_cl_pm_str_tpl=>c_head OR ls_row-parent IS INITIAL.
        result = abap_true.
        RETURN.
      ENDIF.
      lv_pos = ls_row-parent.
    ENDDO.

  ENDMETHOD.

  METHOD nodes_map.

    IF is_head IS INITIAL.
      RETURN.
    ENDIF.
    INSERT VALUE #( key      = c_head_key
                    name     = is_head-text
                    title    = |Equipment { is_head-equipment }|
                    unit     = |Object type { is_head-type }|
                    initials = to_upper( substring( val = is_head-type
                                                    len = nmin( val1 = 2
                                                                val2 = strlen( is_head-type ) ) ) )
                    state    = z2ui5_cl_cci_org_chart=>cs_state-success ) INTO TABLE result.

    LOOP AT rows INTO DATA(ls_row).
      IF ls_row-equipment IS INITIAL AND is_included( rows = rows
                                                      pos  = ls_row-pos ) = abap_false.
        CONTINUE.
      ENDIF.
      INSERT VALUE #( key      = ls_row-pos
                      parent   = COND #( WHEN ls_row-parent = zcerp_cl_pm_str_tpl=>c_head THEN c_head_key
                                         ELSE ls_row-parent )
                      name     = ls_row-text
                      title    = COND #( WHEN ls_row-equipment IS NOT INITIAL THEN |Equipment { ls_row-equipment }|
                                         ELSE `new` )
                      unit     = |Object type { ls_row-type }|
                      initials = to_upper( substring( val = ls_row-type
                                                      len = nmin( val1 = 2
                                                                  val2 = strlen( ls_row-type ) ) ) )
                      state    = COND #( WHEN ls_row-equipment IS NOT INITIAL THEN z2ui5_cl_cci_org_chart=>cs_state-success
                                         WHEN ls_row-state = `Error` THEN z2ui5_cl_cci_org_chart=>cs_state-error
                                         ELSE z2ui5_cl_cci_org_chart=>cs_state-information ) ) INTO TABLE result.
    ENDLOOP.

  ENDMETHOD.

ENDCLASS.
