"! <p class="shorttext synchronized" lang="en">EDI scheduling agreement - the app</p>
"!
"! Start with: <em>?app_start=zcerp_cl_mm_edi_app</em>
"! (with <em>&source=demo</em> for the purchasing data of the mock and a made
"! up inbox, without a system)
"!
"! The schedule lines that came in for scheduling agreements, on a board
"! (z2ui5_cl_cci_kanban) with the columns new, taken over, rejected and
"! done. Each card is held against the plan of its agreement: the open
"! schedule line of the item next in time - as planned (green), another
"! date or quantity (orange), a further call-off without a planned line
"! (blue), an item the agreement does not have (red). A card dragged to a
"! column or the buttons of the card opened take it over (the schedule
"! line is posted: the line planned gets date and quantity, else a new
"! line is added), reject it (after a confirmation) or set it done.
"! The inbox is filled by an upload of a spreadsheet workbook (or a CSV file)
"! through the import popup of ui-toolkit (z2ui5_cl_utk_pop_import), which
"! maps the columns by their headers and shows the rows first; a template
"! with its columns is downloaded through its export popup
"! (z2ui5_cl_utk_pop_export). How the lines reach the inbox by IDoc is not
"! built.
"! The screen and the code are English.
"!
"! The data come from a <em>zcerp_if_mm_edi_source</em>:
"! zcerp_cl_mm_edi_source_live, which reads and posts through business-api
"! and keeps the inbox in zcerp_mm_edi_in. With <em>source=demo</em>
"! business-api answers with its mock (zcerp_cl_99_app, the common entry, in
"! every roundtrip), the inbox as well: the mock of the table starts with
"! lines made up from its agreements.
CLASS zcerp_cl_mm_edi_app DEFINITION
  INHERITING FROM zcerp_cl_99_app
  PUBLIC
  FINAL
  CREATE PUBLIC.

  PUBLIC SECTION.

    "! A new line is the same call-off as a planned one when their dates are
    "! at most that many days apart
    CONSTANTS c_window TYPE i VALUE 7.

    " The comparison of an incoming line with the plan
    TYPES:
      BEGIN OF ty_s_check,
        id          TYPE string,
        " the planned line it is held against - initial: none, a new line
        sched_line  TYPE string,
        plan_date   TYPE d,
        plan_qty    TYPE zcerp_if_mm_edi_source=>ty_quantity,
        material    TYPE string,
        " delivery minus plan, in days
        days        TYPE i,
        " quantity minus plan
        qty_diff    TYPE zcerp_if_mm_edi_source=>ty_quantity,
        " the line is as planned - nothing to post
        as_planned  TYPE abap_bool,
        " the item is not in the agreement - nothing can be posted
        is_error    TYPE abap_bool,
        state       TYPE string,
        text        TYPE string,
      END OF ty_s_check.
    TYPES ty_t_check TYPE STANDARD TABLE OF ty_s_check WITH EMPTY KEY.

    " A row of the workbook uploaded - all text, as typed
    TYPES:
      BEGIN OF ty_s_upload,
        agreement TYPE string,
        item      TYPE string,
        delivery  TYPE string,
        quantity  TYPE string,
        unit      TYPE string,
        reference TYPE string,
      END OF ty_s_upload.
    TYPES ty_t_upload TYPE STANDARD TABLE OF ty_s_upload WITH EMPTY KEY.

    " ONLY bound data here - PUBLIC attributes are serialized every roundtrip
    DATA t_column TYPE z2ui5_cl_cci_kanban=>ty_t_column.
    DATA t_card   TYPE z2ui5_cl_cci_kanban=>ty_t_card.

    " the card opened
    DATA has_detail   TYPE abap_bool.
    DATA detail_title TYPE string.
    DATA detail_in    TYPE string.
    DATA detail_plan  TYPE string.
    DATA detail_check TYPE string.
    DATA detail_state TYPE string VALUE `None`.
    DATA note         TYPE string.

    "! Each incoming line held against the planned lines of its agreement
    "! and item: the open line next in time within c_window days, else none
    CLASS-METHODS checks_of
      IMPORTING
        inbound       TYPE zcerp_if_mm_edi_source=>ty_t_inbound
        planned       TYPE zcerp_if_mm_edi_source=>ty_t_planned
      RETURNING
        VALUE(result) TYPE ty_t_check.

    "! The cards of the board: one per incoming line, in the column of its
    "! status, coloured by its check
    CLASS-METHODS cards_of
      IMPORTING
        inbound       TYPE zcerp_if_mm_edi_source=>ty_t_inbound
        checks        TYPE ty_t_check
      RETURNING
        VALUE(result) TYPE z2ui5_cl_cci_kanban=>ty_t_card.

    "! The lines of an upload: agreement, item, date (DD.MM.YYYY, YYYY-MM-DD,
    "! YYYYMMDD or a date of spreadsheet), quantity, unit, reference - a row that
    "! cannot be read is left out with a message
    CLASS-METHODS inbound_of
      IMPORTING
        rows     TYPE ty_t_upload
      EXPORTING
        inbound  TYPE zcerp_if_mm_edi_source=>ty_t_inbound
        messages TYPE string_table.

  PROTECTED SECTION.
    METHODS app_main REDEFINITION.
    DATA client      TYPE REF TO z2ui5_if_client.
    " the key of the card opened
    DATA detail_id   TYPE string.
    " the source, kept over the roundtrips
    DATA source      TYPE REF TO zcerp_if_mm_edi_source.
    DATA mt_inbound  TYPE zcerp_if_mm_edi_source=>ty_t_inbound.
    DATA mt_planned  TYPE zcerp_if_mm_edi_source=>ty_t_planned.
    DATA mt_check    TYPE ty_t_check.
    " the popup open: upload, or the question before a rejection
    DATA mv_upload   TYPE abap_bool.
    DATA mv_reject   TYPE string.

    METHODS view_display.
    METHODS on_event.
    METHODS board_load.
    METHODS detail_open
      IMPORTING
        id TYPE string.
    METHODS take
      IMPORTING
        id TYPE string.
    METHODS status_set
      IMPORTING
        id     TYPE string
        status TYPE string
        text   TYPE string.
    METHODS move
      IMPORTING
        id TYPE string
        to TYPE string.
    METHODS reject_ask
      IMPORTING
        id TYPE string.
    METHODS upload_take.
    METHODS template_download.
    "! The columns of the workbook - the fields of ty_s_upload and the
    "! headers of the template, by which the import maps a column
    CLASS-METHODS upload_fields
      RETURNING
        VALUE(result) TYPE z2ui5_cl_utk_pop_import=>ty_t_field.
    METHODS source_get
      RETURNING
        VALUE(result) TYPE REF TO zcerp_if_mm_edi_source.
    METHODS date_text
      IMPORTING
        val           TYPE d
      RETURNING
        VALUE(result) TYPE string.
    METHODS qty_text
      IMPORTING
        val           TYPE zcerp_if_mm_edi_source=>ty_quantity
      RETURNING
        VALUE(result) TYPE string.

  PRIVATE SECTION.
ENDCLASS.


CLASS zcerp_cl_mm_edi_app IMPLEMENTATION.

  METHOD app_main.

    me->client = client.
    IF client->check_on_init( ).
      t_column = VALUE #(
        ( key = zcerp_if_mm_edi_source=>cs_status-new      title = `Inbound`     info = `to check` )
        ( key = zcerp_if_mm_edi_source=>cs_status-taken    title = `Taken over`  state = z2ui5_cl_cci_kanban=>cs_state-success )
        ( key = zcerp_if_mm_edi_source=>cs_status-rejected title = `Rejected`    state = z2ui5_cl_cci_kanban=>cs_state-error )
        ( key = zcerp_if_mm_edi_source=>cs_status-done     title = `Done` ) ).
      board_load( ).
      view_display( ).
    ELSEIF client->check_on_event( z2ui5_cl_utk_pop_confirm=>cs_event-confirmed ).
      " yes to the question before the rejection
      status_set( id     = mv_reject
                  status = zcerp_if_mm_edi_source=>cs_status-rejected
                  text   = `rejected` ).
      CLEAR mv_reject.
      view_display( ).
    ELSEIF client->check_on_navigated( ).
      " back from a popup
      IF mv_upload = abap_true.
        mv_upload = abap_false.
        upload_take( ).
      ELSEIF mv_reject IS NOT INITIAL.
        " the rejection was cancelled - the card goes back
        CLEAR mv_reject.
        t_card = cards_of( inbound = mt_inbound
                           checks  = mt_check ).
      ENDIF.
      view_display( ).
    ELSEIF client->check_on_event( ).
      on_event( ).
    ENDIF.

  ENDMETHOD.

  METHOD on_event.

    " the line type the import popup reads the file into
    DATA lt_upload TYPE ty_t_upload.

    CASE client->get_event( ).
      WHEN `REFRESH`.
        strip->clear( ).
        board_load( ).
      WHEN `CARD`.
        detail_open( client->get_event_arg( ) ).
      WHEN `MOVE`.
        move( id = client->get_event_arg( )
              to = client->get_event_arg( 3 ) ).
        IF mv_reject IS NOT INITIAL.
          RETURN.
        ENDIF.
      WHEN `TAKE`.
        take( detail_id ).
      WHEN `REJECT`.
        reject_ask( detail_id ).
        RETURN.
      WHEN `DONE`.
        status_set( id     = detail_id
                    status = zcerp_if_mm_edi_source=>cs_status-done
                    text   = `done` ).
      WHEN `CLOSE`.
        CLEAR: has_detail, detail_id.
      WHEN `UPLOAD`.
        " the import popup of ui-toolkit reads the file, maps its columns by
        " the header row and shows the rows before they are taken
        mv_upload = abap_true.
        client->nav_app_call( z2ui5_cl_utk_pop_import=>factory(
                                  i_tab                 = lt_upload
                                  i_fields              = upload_fields( )
                                  i_title               = `Import schedule lines`
                                  i_text                = `Workbook (.xlsx or .csv) with the columns scheduling agreement, item, delivery date, quantity, unit and reference:`
                                  i_button_text_confirm = `Import`
                                  i_button_text_cancel  = `Cancel` ) ).
        RETURN.
      WHEN `TEMPLATE`.
        template_download( ).
        RETURN.
      WHEN OTHERS.
        RETURN.
    ENDCASE.
    view_display( ).

  ENDMETHOD.

  METHOD board_load.

    DATA lt_agreement TYPE string_table.

    source_get( )->inbound_read( IMPORTING inbound  = mt_inbound
                                           messages = DATA(lt_message) ).
    LOOP AT mt_inbound INTO DATA(ls_inbound).
      IF NOT line_exists( lt_agreement[ table_line = ls_inbound-agreement ] ).
        INSERT ls_inbound-agreement INTO TABLE lt_agreement.
      ENDIF.
    ENDLOOP.
    CLEAR mt_planned.
    IF lt_agreement IS NOT INITIAL AND lt_message IS INITIAL.
      source_get( )->planned_read( EXPORTING agreements = lt_agreement
                                   IMPORTING planned    = mt_planned
                                             messages   = lt_message ).
    ENDIF.
    IF lt_message IS NOT INITIAL.
      strip->set_texts( val  = lt_message
                        type = `Error` ).
    ENDIF.

    mt_check = checks_of( inbound = mt_inbound
                          planned = mt_planned ).
    t_card = cards_of( inbound = mt_inbound
                       checks  = mt_check ).

    LOOP AT t_column ASSIGNING FIELD-SYMBOL(<ls_column>).
      DATA(lv_count) = 0.
      LOOP AT t_card TRANSPORTING NO FIELDS WHERE column = <ls_column>-key.
        lv_count = lv_count + 1.
      ENDLOOP.
      <ls_column>-info = |{ lv_count } line(s)|.
    ENDLOOP.

    IF has_detail = abap_true.
      detail_open( detail_id ).
    ENDIF.
    IF mt_inbound IS INITIAL AND strip->mv_visible = abap_false.
      strip->set( `No schedule lines in the inbound - import a workbook.` ).
    ENDIF.

  ENDMETHOD.

  METHOD detail_open.

    DATA(ls_inbound) = VALUE #( mt_inbound[ id = id ] OPTIONAL ).
    DATA(ls_check) = VALUE #( mt_check[ id = id ] OPTIONAL ).
    IF ls_inbound IS INITIAL.
      CLEAR: has_detail, detail_id.
      RETURN.
    ENDIF.

    has_detail   = abap_true.
    detail_id    = id.
    note         = ls_inbound-note.
    detail_title = |Scheduling agreement { ls_inbound-agreement } / { ls_inbound-item } - reference { ls_inbound-reference }|.
    detail_in    = |Received on { date_text( ls_inbound-received ) }: { qty_text( ls_inbound-quantity ) } {
                   ls_inbound-unit } for { date_text( ls_inbound-delivery ) }|.
    detail_plan  = COND #( WHEN ls_check-sched_line IS NOT INITIAL
                           THEN |Plan: schedule line { ls_check-sched_line }, { qty_text( ls_check-plan_qty ) } {
                                ls_inbound-unit } for { date_text( ls_check-plan_date ) }|
                           WHEN ls_check-is_error = abap_true THEN `Plan: -`
                           ELSE `Plan: no open schedule line nearby - created as a new schedule line` ).
    detail_check = ls_check-text.
    detail_state = COND #( WHEN ls_check-state IS NOT INITIAL THEN ls_check-state ELSE `None` ).

  ENDMETHOD.

  METHOD move.

    DATA(ls_inbound) = VALUE #( mt_inbound[ id = id ] OPTIONAL ).
    IF ls_inbound IS INITIAL OR ls_inbound-status = to.
      RETURN.
    ENDIF.
    detail_open( id ).

    IF ls_inbound-status = zcerp_if_mm_edi_source=>cs_status-taken.
      strip->set( val  = `The schedule line is already posted - the status stays.`
                  type = `Warning` ).
      t_card = cards_of( inbound = mt_inbound
                         checks  = mt_check ).
      RETURN.
    ENDIF.

    CASE to.
      WHEN zcerp_if_mm_edi_source=>cs_status-taken.
        take( id ).
      WHEN zcerp_if_mm_edi_source=>cs_status-rejected.
        reject_ask( id ).
      WHEN zcerp_if_mm_edi_source=>cs_status-done.
        status_set( id     = id
                    status = to
                    text   = `done` ).
      WHEN zcerp_if_mm_edi_source=>cs_status-new.
        status_set( id     = id
                    status = to
                    text   = `open again` ).
    ENDCASE.

  ENDMETHOD.

  METHOD reject_ask.

    IF NOT line_exists( mt_inbound[ id = id ] ).
      RETURN.
    ENDIF.
    mv_reject = id.
    client->nav_app_call( z2ui5_cl_utk_pop_confirm=>factory(
                              i_question_text       = `Reject the schedule line? It is not taken over into the scheduling agreement.`
                              i_title               = `Confirmation`
                              i_button_text_confirm = `Reject`
                              i_button_text_cancel  = `Cancel` ) ).

  ENDMETHOD.

  METHOD take.

    DATA(ls_inbound) = VALUE #( mt_inbound[ id = id ] OPTIONAL ).
    DATA(ls_check) = VALUE #( mt_check[ id = id ] OPTIONAL ).
    IF ls_inbound IS INITIAL.
      RETURN.
    ENDIF.
    IF ls_inbound-status = zcerp_if_mm_edi_source=>cs_status-taken.
      strip->set( val  = `The schedule line is already taken over.`
                  type = `Warning` ).
      RETURN.
    ENDIF.
    IF ls_check-is_error = abap_true.
      strip->set( val  = |Not taken over: { ls_check-text }.|
                  type = `Error` ).
      t_card = cards_of( inbound = mt_inbound
                         checks  = mt_check ).
      RETURN.
    ENDIF.

    IF ls_check-as_planned = abap_true.
      status_set( id     = id
                  status = zcerp_if_mm_edi_source=>cs_status-taken
                  text   = `as planned, nothing to post` ).
      RETURN.
    ENDIF.

    source_get( )->schedule_post( EXPORTING agreement  = ls_inbound-agreement
                                            item       = ls_inbound-item
                                            sched_line = ls_check-sched_line
                                            delivery   = ls_inbound-delivery
                                            quantity   = ls_inbound-quantity
                                  IMPORTING messages   = DATA(lt_message)
                                            is_error   = DATA(lv_error) ).
    IF lv_error = abap_true.
      DATA(lt_text) = VALUE string_table( ).
      LOOP AT lt_message INTO DATA(ls_message) WHERE type = `Error`.
        INSERT ls_message-text INTO TABLE lt_text.
      ENDLOOP.
      strip->set( val  = |Not taken over: { concat_lines_of( table = lt_text
                                                               sep   = ` ` ) }|
                  type = `Error` ).
      t_card = cards_of( inbound = mt_inbound
                         checks  = mt_check ).
      RETURN.
    ENDIF.

    status_set( id     = id
                status = zcerp_if_mm_edi_source=>cs_status-taken
                text   = COND #( WHEN ls_check-sched_line IS NOT INITIAL
                                 THEN |Schedule line { ls_check-sched_line } changed|
                                 ELSE `new schedule line created` ) ).

  ENDMETHOD.

  METHOD status_set.

    DATA(lv_note) = condense( note ).
    IF lv_note IS INITIAL.
      lv_note = text.
    ENDIF.
    source_get( )->status_set( EXPORTING id       = id
                                         status   = status
                                         note     = lv_note
                               IMPORTING messages = DATA(lt_message)
                                         is_error = DATA(lv_error) ).
    IF lv_error = abap_true.
      strip->set_texts( val  = lt_message
                        type = `Error` ).
      RETURN.
    ENDIF.
    DATA(ls_inbound) = VALUE #( mt_inbound[ id = id ] OPTIONAL ).
    board_load( ).
    strip->set( val  = |{ ls_inbound-agreement } / { ls_inbound-item } for { date_text( ls_inbound-delivery ) }: { text }.|
                type = `Success` ).

  ENDMETHOD.

  METHOD upload_take.

    FIELD-SYMBOLS <lt_upload> TYPE ty_t_upload.

    DATA(lo_import) = CAST z2ui5_cl_utk_pop_import( client->get_app_prev( ) ).
    IF lo_import->check_confirmed( ) = abap_false.
      RETURN.
    ENDIF.
    DATA(ls_result) = lo_import->result( ).
    DATA(lr_upload) = lo_import->value( ).
    ASSIGN lr_upload->* TO <lt_upload>.

    inbound_of( EXPORTING rows     = <lt_upload>
                IMPORTING inbound  = DATA(lt_inbound)
                          messages = DATA(lt_text) ).
    IF lt_inbound IS INITIAL.
      INSERT |{ ls_result-file_name }: no schedule line read.| INTO lt_text INDEX 1.
      strip->set_texts( val  = lt_text
                        type = `Warning` ).
      RETURN.
    ENDIF.

    source_get( )->inbound_add( EXPORTING inbound  = lt_inbound
                                IMPORTING messages = DATA(lt_message)
                                          is_error = DATA(lv_error) ).
    board_load( ).
    INSERT LINES OF lt_text INTO TABLE lt_message.
    strip->set_texts( val  = lt_message
                      type = COND string( WHEN lv_error = abap_true THEN `Error`
                                          WHEN lt_text IS NOT INITIAL THEN `Warning`
                                          ELSE `Success` ) ).

  ENDMETHOD.

  METHOD template_download.

    DATA(lt_row) = VALUE ty_t_upload( ( agreement = `5500000001` item = `10` delivery = `15.01.2027`
                                        quantity = `60` unit = `PC` reference = `DELFOR-0001` )
                                      ( agreement = `5500000001` item = `20` delivery = `22.01.2027`
                                        quantity = `400` unit = `M` reference = `DELFOR-0001` ) ).
    " the export popup of ui-toolkit writes the workbook and downloads it
    TRY.
        DATA(lo_export) = z2ui5_cl_utk_pop_export=>factory(
                              i_tab                 = lt_row
                              i_fields              = CORRESPONDING #( upload_fields( ) )
                              i_file_name           = `edi-schedule-lines-template.xlsx`
                              i_title               = `Template`
                              i_text                = `The columns of the template:`
                              i_button_text_confirm = `Download` ).
      CATCH cx_root INTO DATA(lx_error).
        strip->set( val  = lx_error->get_text( )
                    type = `Error` ).
        view_display( ).
        RETURN.
    ENDTRY.

    client->nav_app_call( lo_export ).

  ENDMETHOD.

  METHOD upload_fields.

    result = VALUE #( ( name = `AGREEMENT` label = `Sched. agreement` )
                      ( name = `ITEM`      label = `Position` )
                      ( name = `DELIVERY`  label = `Delivery date` )
                      ( name = `QUANTITY`  label = `Quantity` )
                      ( name = `UNIT`      label = `Unit` )
                      ( name = `REFERENCE` label = `Reference` ) ).

  ENDMETHOD.

  METHOD checks_of.

    LOOP AT inbound INTO DATA(ls_inbound).
      DATA(ls_check) = VALUE ty_s_check( id = ls_inbound-id ).
      DATA(lv_found) = abap_false.
      DATA(lv_best) = 0.
      LOOP AT planned INTO DATA(ls_planned) WHERE agreement = ls_inbound-agreement AND item = ls_inbound-item.
        lv_found = abap_true.
        ls_check-material = ls_planned-material.
        IF ls_planned-received >= ls_planned-quantity.
          CONTINUE.
        ENDIF.
        DATA(lv_days) = ls_inbound-delivery - ls_planned-delivery.
        IF abs( lv_days ) > c_window.
          CONTINUE.
        ENDIF.
        IF ls_check-sched_line IS INITIAL OR abs( lv_days ) < lv_best.
          lv_best             = abs( lv_days ).
          ls_check-sched_line = ls_planned-sched_line.
          ls_check-plan_date  = ls_planned-delivery.
          ls_check-plan_qty   = ls_planned-quantity.
          ls_check-days       = lv_days.
          ls_check-qty_diff   = ls_inbound-quantity - ls_planned-quantity.
        ENDIF.
      ENDLOOP.

      IF lv_found = abap_false.
        ls_check-is_error = abap_true.
        ls_check-state    = z2ui5_cl_cci_kanban=>cs_state-error.
        ls_check-text     = |Item { ls_inbound-item } not in scheduling agreement { ls_inbound-agreement }|.
      ELSEIF ls_check-sched_line IS INITIAL.
        ls_check-state = z2ui5_cl_cci_kanban=>cs_state-information.
        ls_check-text  = `New schedule line`.
      ELSEIF ls_check-days = 0 AND ls_check-qty_diff = 0.
        ls_check-as_planned = abap_true.
        ls_check-state      = z2ui5_cl_cci_kanban=>cs_state-success.
        ls_check-text       = `As planned`.
      ELSE.
        ls_check-state = z2ui5_cl_cci_kanban=>cs_state-warning.
        DATA(lt_part) = VALUE string_table( ).
        IF ls_check-days <> 0.
          INSERT |Date { COND #( WHEN ls_check-days > 0 THEN `+` ) }{ ls_check-days } day(s)| INTO TABLE lt_part.
        ENDIF.
        IF ls_check-qty_diff <> 0.
          INSERT |Quantity { COND #( WHEN ls_check-qty_diff > 0 THEN `+` ) }{
                 zabaputil_cl_util_util_context=>conv_number_to_string_short( val         = ls_check-qty_diff
                                                                              sep_decimal = ',' ) } { ls_inbound-unit }|
                 INTO TABLE lt_part.
        ENDIF.
        ls_check-text = concat_lines_of( table = lt_part
                                         sep   = `, ` ).
      ENDIF.
      INSERT ls_check INTO TABLE result.
    ENDLOOP.

  ENDMETHOD.

  METHOD cards_of.

    LOOP AT inbound INTO DATA(ls_inbound).
      DATA(ls_check) = VALUE #( checks[ id = ls_inbound-id ] OPTIONAL ).
      INSERT VALUE #(
          key      = ls_inbound-id
          column   = ls_inbound-status
          title    = |{ ls_inbound-agreement } / { ls_inbound-item }{ COND #( WHEN ls_check-material IS NOT INITIAL
                                                                         THEN | { ls_check-material }| ) }|
          subtitle = |{ zabaputil_cl_util_util_context=>conv_number_to_string_short( val         = ls_inbound-quantity
                                                                                     sep_decimal = ',' ) } {
                     ls_inbound-unit } for { zabaputil_cl_util_util_context=>conv_date_to_string(
                                                 val    = ls_inbound-delivery
                                                 format = `DD.MM.YYYY` ) }|
          text     = COND #( WHEN ls_inbound-note IS NOT INITIAL
                             THEN |{ ls_check-text } - { ls_inbound-note }|
                             ELSE ls_check-text )
          info     = ls_inbound-reference
          state    = ls_check-state ) INTO TABLE result.
    ENDLOOP.

  ENDMETHOD.

  METHOD inbound_of.

    CLEAR: inbound, messages.

    LOOP AT rows INTO DATA(ls_row).
      DATA(lv_row) = sy-tabix + 1.
      DATA(lv_date_text) = condense( ls_row-delivery ).
      DATA(lv_agreement) = condense( ls_row-agreement ).
      DATA(lv_item_text) = condense( ls_row-item ).
      IF lv_agreement IS INITIAL AND lv_date_text IS INITIAL.
        CONTINUE.
      ENDIF.
      DATA(lv_date) = VALUE d( ).
      TRY.
          IF strlen( lv_date_text ) = 10 AND lv_date_text+2(1) = '.'.
            lv_date = zabaputil_cl_util_util_context=>conv_string_to_date( val    = lv_date_text
                                                                           format = `DD.MM.YYYY` ).
          ELSEIF strlen( lv_date_text ) = 10 AND lv_date_text+4(1) = '-'.
            lv_date = zabaputil_cl_util_util_context=>conv_string_to_date( lv_date_text ).
          ELSEIF strlen( lv_date_text ) = 8 AND lv_date_text CO '0123456789'.
            lv_date = lv_date_text.
          ELSEIF lv_date_text CO '0123456789' AND strlen( lv_date_text ) <= 5.
            " a date of spreadsheet: days since 30.12.1899
            lv_date = CONV d( '18991230' ) + CONV i( lv_date_text ).
          ENDIF.
          DATA(lv_quantity) = CONV zcerp_if_mm_edi_source=>ty_quantity(
                                  zabaputil_cl_util_util_context=>conv_string_to_number( condense( ls_row-quantity ) ) ).
        CATCH cx_root.
          CLEAR: lv_date, lv_quantity.
      ENDTRY.
      IF lv_date IS INITIAL OR lv_quantity <= 0 OR lv_agreement IS INITIAL OR lv_item_text IS INITIAL.
        INSERT |Line { lv_row }: scheduling agreement, item, date or quantity missing or invalid.| INTO TABLE messages.
        CONTINUE.
      ENDIF.
      INSERT VALUE #( agreement = zabaputil_cl_util_util_context=>conv_alpha_out( condense( ls_row-agreement ) )
                      item      = zabaputil_cl_util_util_context=>conv_alpha_out( condense( ls_row-item ) )
                      delivery  = lv_date
                      quantity  = lv_quantity
                      unit      = to_upper( condense( ls_row-unit ) )
                      reference = condense( ls_row-reference )
                      status    = zcerp_if_mm_edi_source=>cs_status-new ) INTO TABLE inbound.
    ENDLOOP.

  ENDMETHOD.

  METHOD source_get.

    IF source IS NOT BOUND.
      source = NEW zcerp_cl_mm_edi_source_live( ).
    ENDIF.
    result = source.

  ENDMETHOD.

  METHOD date_text.

    result = zabaputil_cl_util_util_context=>conv_date_to_string( val    = val
                                                                  format = `DD.MM.YYYY` ).

  ENDMETHOD.

  METHOD qty_text.

    result = zabaputil_cl_util_util_context=>conv_number_to_string_short( val         = val
                                                                          sep_decimal = ',' ).

  ENDMETHOD.

  METHOD view_display.

    DATA(view) = z2ui5_cl_ui5_view_builder=>factory( ).
    DATA(root) = view->ele( n = `View` ns = `mvc`
        )->a( n = `xmlns`      v = `sap.m`
        )->a( n = `xmlns:core` v = `sap.ui.core`
        )->a( n = `xmlns:mvc`  v = `sap.ui.core.mvc` ).
    z2ui5_cl_cci=>xmlns( root ).

    DATA(page) = root->a( n = `displayBlock` v = `true`
        )->a( n = `height`       v = `100%`
        )->ele( `Page`
            )->a( n = `class` v = `erpPage erpWork` ).
    zcerp_cl_99_showcase=>toolbar( page = page title = `AI ERP Showcase` icon = `sap-icon://factory`
        back = COND #( WHEN client->check_app_prev_stack( ) = abap_true THEN client->_event_nav_app_leave( ) ) ).

    DATA(box) = zcerp_cl_99_showcase=>workspace( page = page app = `ZCERP_CL_MM_EDI_APP`
        title = `Check EDI scheduling agreement` ).

    box->ele( `OverflowToolbar`
        )->tag( `Title`
            )->a( n = `text`  v = `Received schedule lines`
            )->a( n = `level` v = `H4`
        )->tag( `ToolbarSpacer`
        )->tag( `Button`
            )->a( n = `text`  v = `Refresh`
            )->a( n = `icon`  v = `sap-icon://refresh`
            )->a( n = `press` v = client->_event( `REFRESH` )
        )->tag( `Button`
            )->a( n = `text`  v = `Template`
            )->a( n = `icon`  v = `sap-icon://excel-attachment`
            )->a( n = `press` v = client->_event( `TEMPLATE` )
        )->tag( `Button`
            )->a( n = `text`  v = `Import spreadsheet`
            )->a( n = `icon`  v = `sap-icon://upload`
            )->a( n = `type`  v = `Emphasized`
            )->a( n = `press` v = client->_event( `UPLOAD` ) ).

    strip->set_output( client      = client
                       view        = box
                       style_class = `sapUiSmallMarginTop` ).

    box->ele( `Panel`
        )->a( n = `headerText` v = client->_bind( detail_title )
        )->a( n = `visible`    v = client->_bind( has_detail )
        )->a( n = `class`      v = `sapUiSmallMarginTop`
        )->tag( `Text`
            )->a( n = `text` v = client->_bind( detail_in )
        )->tag( `Text`
            )->a( n = `text` v = client->_bind( detail_plan )
        )->tag( `ObjectStatus`
            )->a( n = `text`  v = client->_bind( detail_check )
            )->a( n = `state` v = client->_bind( detail_state )
            )->a( n = `class` v = `sapUiTinyMarginTop`
        )->ele( `HBox`
            )->a( n = `alignItems` v = `End`
            )->a( n = `wrap`       v = `Wrap`
            )->a( n = `class`      v = `sapUiSmallMarginTop`
            )->ele( `VBox`
                )->a( n = `class` v = `sapUiSmallMarginEnd`
                )->tag( `Label`
                    )->a( n = `text`     v = `Note`
                    )->a( n = `labelFor` v = `note`
                )->tag( `Input`
                    )->a( n = `id`          v = `note`
                    )->a( n = `value`       v = client->_bind( note )
                    )->a( n = `placeholder` v = `e.g. reason for the rejection`
                    )->a( n = `width`       v = `20rem`
            )->end(
            )->tag( `Button`
                )->a( n = `text`  v = `Take over`
                )->a( n = `icon`  v = `sap-icon://accept`
                )->a( n = `type`  v = `Accept`
                )->a( n = `class` v = `sapUiSmallMarginEnd`
                )->a( n = `press` v = client->_event( `TAKE` )
            )->tag( `Button`
                )->a( n = `text`  v = `Reject`
                )->a( n = `icon`  v = `sap-icon://decline`
                )->a( n = `type`  v = `Reject`
                )->a( n = `class` v = `sapUiSmallMarginEnd`
                )->a( n = `press` v = client->_event( `REJECT` )
            )->tag( `Button`
                )->a( n = `text`  v = `Done`
                )->a( n = `icon`  v = `sap-icon://complete`
                )->a( n = `class` v = `sapUiSmallMarginEnd`
                )->a( n = `press` v = client->_event( `DONE` )
            )->tag( `Button`
                )->a( n = `text`  v = `Close`
                )->a( n = `press` v = client->_event( `CLOSE` ) ).

    z2ui5_cl_cci_kanban=>render(
        view        = box->ele( `VBox`
                          )->a( n = `class` v = `sapUiSmallMarginTop` )
        columns     = client->_bind( t_column )
        cards       = client->_bind( t_card )
        columnwidth = `19rem`
        cardmove    = client->_event( val   = `MOVE`
                                      t_arg = VALUE #( ( `${$parameters>/key}` )
                                                       ( `${$parameters>/from}` )
                                                       ( `${$parameters>/to}` ) ) )
        cardpress   = client->_event( val = `CARD`
                                      arg = `${$parameters>/key}` ) ).

    client->view_display( view->stringify( ) ).

  ENDMETHOD.

ENDCLASS.
