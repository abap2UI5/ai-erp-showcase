"! <p class="shorttext synchronized" lang="en">EDI scheduling agreement - live source</p>
"!
"! The inbox is the own table zcerp_mm_edi_in: one row per incoming
"! schedule line, with its status. The agreements are read through
"! business-api (zabaputil_if_bus_mm_sa=>read for items and units,
"! zabaputil_if_bus_mm_po=>read_schedule_list for the schedule lines with
"! what was received); a line taken over is posted with
"! zabaputil_if_bus_mm_sa=>maintain_schedule.
"!
"! The table is read and written through business-api
"! (zabaputil_if_bus_ca_table). Its mock starts with lines made up from the
"! agreements of the mock (sample_of( )): this class makes them when the mock
"! reads the table first (zabaputil_if_bus_ca_table_smp). Not confirmed on a
"! system.
CLASS zcerp_cl_mm_edi_source_live DEFINITION
  PUBLIC
  FINAL
  CREATE PUBLIC.

  PUBLIC SECTION.
    INTERFACES zcerp_if_mm_edi_source.
    INTERFACES zabaputil_if_bus_ca_table_smp.

    "! The table of the inbox
    CONSTANTS c_table TYPE string VALUE `ZCERP_MM_EDI_IN`.

    "! The agreements of the sample data the sample inbox is made from
    CONSTANTS c_sample_agreements TYPE string VALUE `5500000001,5500000002`.

    "! At most that many lines of the inbox and schedule lines are read
    CONSTANTS c_max_rows TYPE i VALUE 2000.

    "! An inbox made up from the planned lines: one line two days later,
    "! one as planned, one with less quantity, one new line after the last
    "! one and one for an item that does not exist
    CLASS-METHODS sample_of
      IMPORTING
        planned       TYPE zcerp_if_mm_edi_source=>ty_t_planned
        today         TYPE d
      RETURNING
        VALUE(result) TYPE zcerp_if_mm_edi_source=>ty_t_inbound.

  PROTECTED SECTION.
  PRIVATE SECTION.
    TYPES:
      BEGIN OF ty_s_schedule,
        item_no       TYPE n LENGTH 5,
        sched_line    TYPE n LENGTH 4,
        delivery_date TYPE c LENGTH 10,
        quantity      TYPE p LENGTH 13 DECIMALS 3,
      END OF ty_s_schedule,
      BEGIN OF ty_s_schedulex,
        item_no       TYPE n LENGTH 5,
        sched_line    TYPE n LENGTH 4,
        item_nox      TYPE c LENGTH 1,
        sched_linex   TYPE c LENGTH 1,
        delivery_date TYPE c LENGTH 1,
        quantity      TYPE c LENGTH 1,
      END OF ty_s_schedulex.
    TYPES ty_t_schedule TYPE STANDARD TABLE OF ty_s_schedule WITH EMPTY KEY.
    TYPES ty_t_schedulex TYPE STANDARD TABLE OF ty_s_schedulex WITH EMPTY KEY.
    TYPES ty_t_row TYPE STANDARD TABLE OF zcerp_mm_edi_in WITH EMPTY KEY.

    "! The row of the table of a line of the inbox
    CLASS-METHODS row_of
      IMPORTING
        inbound       TYPE zcerp_if_mm_edi_source=>ty_s_inbound
      RETURNING
        VALUE(result) TYPE zcerp_mm_edi_in.

    "! The mock of the table makes its rows with this object
    METHODS sample_register.

    "! Today, in the time zone of the user
    CLASS-METHODS today
      RETURNING
        VALUE(result) TYPE d.
ENDCLASS.


CLASS zcerp_cl_mm_edi_source_live IMPLEMENTATION.

  METHOD sample_of.

    DATA lv_count TYPE i.

    LOOP AT planned INTO DATA(ls_planned) WHERE delivery >= today AND received = 0.
      lv_count = lv_count + 1.
      DATA(ls_line) = VALUE zcerp_if_mm_edi_source=>ty_s_inbound(
          id        = |SAMPLE{ lv_count WIDTH = 4 ALIGN = RIGHT PAD = '0' }|
          agreement = ls_planned-agreement
          item      = ls_planned-item
          delivery  = ls_planned-delivery
          quantity  = ls_planned-quantity
          unit      = ls_planned-unit
          reference = |DELFOR-{ today+2(2) }{ today+4(4) }-{ lv_count WIDTH = 2 ALIGN = RIGHT PAD = '0' }|
          received  = today
          status    = zcerp_if_mm_edi_source=>cs_status-new ).
      " line 2 comes as planned, from line 5 on nothing more
      IF lv_count > 4.
        EXIT.
      ENDIF.
      CASE lv_count.
        WHEN 1.
          " the vendor delivers two days later
          ls_line-delivery = ls_line-delivery + 2.
        WHEN 3.
          " less than planned
          ls_line-quantity = ls_line-quantity - ls_line-quantity / 4.
        WHEN 4.
          " a further call-off four weeks after the last line of the item
          LOOP AT planned INTO DATA(ls_last) WHERE agreement = ls_planned-agreement AND item = ls_planned-item.
            DATA(lv_later) = CONV d( ls_last-delivery + 28 ).
            IF lv_later > ls_line-delivery.
              ls_line-delivery = lv_later.
            ENDIF.
          ENDLOOP.
      ENDCASE.
      INSERT ls_line INTO TABLE result.
    ENDLOOP.

    IF result IS NOT INITIAL.
      " an item the agreement does not have
      DATA(ls_unknown) = result[ 1 ].
      ls_unknown-id        = `SAMPLE0099`.
      ls_unknown-item      = `90`.
      ls_unknown-reference = |{ ls_unknown-reference }-X|.
      INSERT ls_unknown INTO TABLE result.
    ENDIF.

  ENDMETHOD.

  METHOD zcerp_if_mm_edi_source~inbound_read.

    DATA lt_row TYPE ty_t_row.

    CLEAR: inbound, messages.

    sample_register( ).
    zabaputil_cl_bus_factory=>ca_table( )->read( EXPORTING iv_table    = c_table
                                                 IMPORTING et_data     = lt_row
                                                           ev_is_error = DATA(lv_error)
                                                           et_bapiret  = DATA(lt_bapiret) ).
    IF lv_error = abap_true.
      messages = zabaputil_cl_util_util_context=>msg_get_texts( lt_bapiret ).
      RETURN.
    ENDIF.
    SORT lt_row BY received DESCENDING ebeln ebelp lfdat.
    IF lines( lt_row ) > c_max_rows.
      DELETE lt_row FROM c_max_rows + 1.
    ENDIF.

    LOOP AT lt_row INTO DATA(ls_row).
      INSERT VALUE #( id        = ls_row-edi_id
                      agreement = zabaputil_cl_util_util_context=>conv_alpha_out( ls_row-ebeln )
                      item      = zabaputil_cl_util_util_context=>conv_alpha_out( ls_row-ebelp )
                      delivery  = ls_row-lfdat
                      quantity  = ls_row-menge
                      unit      = condense( ls_row-meins )
                      reference = condense( ls_row-reference )
                      received  = ls_row-received
                      status    = COND #( WHEN ls_row-status IS INITIAL THEN zcerp_if_mm_edi_source=>cs_status-new
                                          ELSE ls_row-status )
                      note      = condense( ls_row-note ) ) INTO TABLE inbound.
    ENDLOOP.

  ENDMETHOD.

  METHOD zcerp_if_mm_edi_source~inbound_add.

    DATA lt_row TYPE ty_t_row.

    CLEAR: messages, is_error.

    DATA(lv_today) = today( ).
    LOOP AT inbound INTO DATA(ls_inbound).
      ls_inbound-id       = zabaputil_cl_util_util_context=>uuid_get_c32( ).
      ls_inbound-received = lv_today.
      ls_inbound-status   = zcerp_if_mm_edi_source=>cs_status-new.
      INSERT row_of( ls_inbound ) INTO TABLE lt_row.
    ENDLOOP.

    sample_register( ).
    zabaputil_cl_bus_factory=>ca_table( )->modify( EXPORTING iv_table    = c_table
                                                             it_data     = lt_row
                                                             iv_commit   = abap_true
                                                   IMPORTING ev_is_error = is_error ).
    IF is_error = abap_true.
      INSERT `The schedule lines could not be saved - nothing imported.` INTO TABLE messages.
      RETURN.
    ENDIF.
    INSERT |{ lines( lt_row ) } schedule line(s) imported.| INTO TABLE messages.

  ENDMETHOD.

  METHOD zcerp_if_mm_edi_source~status_set.

    DATA lt_row TYPE ty_t_row.

    CLEAR: messages, is_error.

    sample_register( ).
    DATA(li_table) = zabaputil_cl_bus_factory=>ca_table( ).
    li_table->read( EXPORTING iv_table    = c_table
                              it_selopt   = VALUE #( ( name    = `EDI_ID`
                                                       t_range = VALUE #( ( sign = 'I' option = 'EQ' low = id ) ) ) )
                              iv_max_rows = 1
                    IMPORTING et_data     = lt_row
                              ev_is_error = is_error ).
    IF is_error = abap_true OR lt_row IS INITIAL.
      INSERT |Inbound line { id } not found.| INTO TABLE messages.
      is_error = abap_true.
      RETURN.
    ENDIF.

    lt_row[ 1 ]-status = status.
    lt_row[ 1 ]-note   = note.
    li_table->modify( EXPORTING iv_table    = c_table
                                it_data     = lt_row
                                iv_commit   = abap_true
                      IMPORTING ev_is_error = is_error ).
    IF is_error = abap_true.
      INSERT |Inbound line { id } not found.| INTO TABLE messages.
    ENDIF.

  ENDMETHOD.

  METHOD zcerp_if_mm_edi_source~planned_read.

    DATA lt_ebeln TYPE zabaputil_cl_util_util_context=>ty_t_range.

    CLEAR: planned, messages.

    LOOP AT agreements INTO DATA(lv_agreement).
      DATA(lv_ebeln) = zabaputil_cl_util_util_context=>conv_alpha_in( condense( lv_agreement ) ).
      IF line_exists( lt_ebeln[ low = lv_ebeln ] ).
        CONTINUE.
      ENDIF.
      INSERT VALUE #( sign = `I` option = `EQ` low = lv_ebeln ) INTO TABLE lt_ebeln.

      zabaputil_cl_bus_factory=>mm_sa( )->read( EXPORTING iv_ebeln    = lv_ebeln
                                                IMPORTING et_item     = DATA(lt_item)
                                                          ev_is_error = DATA(lv_error)
                                                          et_bapiret  = DATA(lt_bapiret) ).
      IF lv_error = abap_true.
        INSERT LINES OF zabaputil_cl_util_util_context=>msg_get_texts( lt_bapiret ) INTO TABLE messages.
        CONTINUE.
      ENDIF.

      zabaputil_cl_bus_factory=>mm_po( )->read_schedule_list(
        EXPORTING it_ebeln    = VALUE zabaputil_cl_util_util_context=>ty_t_range( ( sign = `I` option = `EQ` low = lv_ebeln ) )
                  iv_max_rows = c_max_rows
        IMPORTING et_eket     = DATA(lt_eket)
                  ev_is_error = lv_error
                  et_bapiret  = lt_bapiret ).
      IF lv_error = abap_true.
        INSERT LINES OF zabaputil_cl_util_util_context=>msg_get_texts( lt_bapiret ) INTO TABLE messages.
        CONTINUE.
      ENDIF.

      SORT lt_eket BY ebelp eindt etenr.
      LOOP AT lt_eket INTO DATA(ls_eket).
        DATA(ls_item) = VALUE #( lt_item[ item_no = ls_eket-ebelp ] OPTIONAL ).
        IF ls_item IS INITIAL OR ls_item-delete_ind IS NOT INITIAL.
          CONTINUE.
        ENDIF.
        INSERT VALUE #( agreement  = zabaputil_cl_util_util_context=>conv_alpha_out( lv_ebeln )
                        item       = zabaputil_cl_util_util_context=>conv_alpha_out( ls_eket-ebelp )
                        sched_line = zabaputil_cl_util_util_context=>conv_alpha_out( ls_eket-etenr )
                        material   = condense( ls_item-material )
                        unit       = condense( ls_item-po_unit )
                        delivery   = ls_eket-eindt
                        quantity   = ls_eket-menge
                        received   = ls_eket-wemng ) INTO TABLE planned.
      ENDLOOP.
    ENDLOOP.

  ENDMETHOD.

  METHOD zcerp_if_mm_edi_source~schedule_post.

    DATA lt_schedule  TYPE ty_t_schedule.
    DATA lt_schedulex TYPE ty_t_schedulex.

    CLEAR: messages, is_error.

    DATA(lv_item) = CONV ty_s_schedule-item_no( zabaputil_cl_util_util_context=>conv_alpha_in( iv_value  = item
                                                                                              iv_length = 5 ) ).
    DATA(lv_line) = CONV ty_s_schedule-sched_line( COND string(
                        WHEN sched_line IS NOT INITIAL
                        THEN zabaputil_cl_util_util_context=>conv_alpha_in( iv_value  = sched_line
                                                                            iv_length = 4 ) ) ).
    " the external format of the date - on a system it follows the settings of the user
    lt_schedule = VALUE #( ( item_no       = lv_item
                             sched_line    = lv_line
                             delivery_date = zabaputil_cl_util_util_context=>conv_date_to_string( val    = delivery
                                                                                                  format = `DD.MM.YYYY` )
                             quantity      = quantity ) ).
    lt_schedulex = VALUE #( ( item_no       = lv_item
                              sched_line    = lv_line
                              item_nox      = abap_true
                              sched_linex   = xsdbool( lv_line IS NOT INITIAL )
                              delivery_date = abap_true
                              quantity      = abap_true ) ).

    zabaputil_cl_bus_factory=>mm_sa( )->maintain_schedule(
        EXPORTING iv_ebeln     = zabaputil_cl_util_util_context=>conv_alpha_in( agreement )
                  it_schedule  = lt_schedule
                  it_schedulex = lt_schedulex
                  iv_commit    = abap_true
        IMPORTING ev_is_error  = is_error
                  et_bapiret   = DATA(lt_bapiret) ).
    messages = CORRESPONDING #( zabaputil_cl_util_util_context=>ui5_get_msg_t( lt_bapiret ) ).

  ENDMETHOD.

  METHOD zabaputil_if_bus_ca_table_smp~rows.

    DATA lr_rows TYPE REF TO ty_t_row.

    " the inbox of the mock: lines made up from its agreements
    me->zcerp_if_mm_edi_source~planned_read(
      EXPORTING agreements = zabaputil_cl_util_util_context=>c_split_any( c_sample_agreements )
      IMPORTING planned    = DATA(lt_planned) ).
    CREATE DATA lr_rows.
    LOOP AT sample_of( planned = lt_planned
                       today   = today( ) ) INTO DATA(ls_inbound).
      INSERT row_of( ls_inbound ) INTO TABLE lr_rows->*.
    ENDLOOP.
    result = lr_rows.

  ENDMETHOD.

  METHOD sample_register.

    zabaputil_cl_bus_mock=>table_sample_lazy( iv_table  = c_table
                                              it_key    = VALUE #( ( `EDI_ID` ) )
                                              io_sample = me ).

  ENDMETHOD.

  METHOD row_of.

    result = VALUE #( edi_id    = inbound-id
                      ebeln     = zabaputil_cl_util_util_context=>conv_alpha_in( inbound-agreement )
                      ebelp     = zabaputil_cl_util_util_context=>conv_alpha_in( iv_value  = inbound-item
                                                                                  iv_length = 5 )
                      lfdat     = inbound-delivery
                      menge     = inbound-quantity
                      meins     = to_upper( inbound-unit )
                      reference = inbound-reference
                      received  = inbound-received
                      status    = inbound-status
                      note      = inbound-note ).

  ENDMETHOD.

  METHOD today.

    result = zabaputil_cl_util_util_context=>time_get_date_by_stampl( zabaputil_cl_util_util_context=>time_get_timestampl( ) ).

  ENDMETHOD.

ENDCLASS.
