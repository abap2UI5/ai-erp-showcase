"! Mock of zabaputil_if_bus_co_alloc - direct activity allocations in controlling area 1000
"! of zabaputil_cl_bus_mock=>co_get( ): the check of the lines, and the posting into the
"! actual of the sending and the receiving cost center (COSS) or order (COEP), valued at the
"! planned price of the activity type.
CLASS zabaputil_cl_bus_co_alloc_m DEFINITION
  PUBLIC
  FINAL
  CREATE PUBLIC.

  PUBLIC SECTION.

    INTERFACES zabaputil_if_bus_co_alloc.

  PROTECTED SECTION.
  PRIVATE SECTION.

    TYPES:
      "! The header of an allocation, as the BAPI takes it
      BEGIN OF ty_s_header,
        co_area    TYPE c LENGTH 4,
        docdate    TYPE d,
        postgdate  TYPE d,
        doc_hdr_tx TYPE c LENGTH 50,
      END OF ty_s_header.

    TYPES:
      "! A line of an allocation, as the BAPI takes it - with the keys as they are stored
      BEGIN OF ty_s_item,
        send_cctr  TYPE c LENGTH 10,
        acttype    TYPE c LENGTH 6,
        actvty_qty TYPE p LENGTH 15 DECIMALS 3,
        activityun TYPE c LENGTH 3,
        rec_cctr   TYPE c LENGTH 10,
        rec_order  TYPE c LENGTH 12,
        seg_text   TYPE c LENGTH 50,
        "! the price of the activity type, found by the check
        price      TYPE zabaputil_if_bus_co_cctr=>ty_s_act_price,
      END OF ty_s_item.
    TYPES ty_t_item TYPE STANDARD TABLE OF ty_s_item WITH EMPTY KEY.

    "! Checks the header and the lines; the keys of the lines are replaced by the stored ones
    METHODS check_lines
      IMPORTING
        is_co      TYPE zabaputil_cl_bus_mock=>ty_s_co
      CHANGING
        cs_header  TYPE ty_s_header
        ct_item    TYPE ty_t_item
        ct_bapiret TYPE bapirettab.

    "! The header and lines given, typed
    METHODS input_of
      IMPORTING
        is_header TYPE any
        it_item   TYPE STANDARD TABLE
      EXPORTING
        es_header TYPE ty_s_header
        et_item   TYPE ty_t_item.

ENDCLASS.


CLASS zabaputil_cl_bus_co_alloc_m IMPLEMENTATION.

  METHOD input_of.

    DATA ls_item TYPE ty_s_item.
    FIELD-SYMBOLS <ls_row> TYPE any.

    CLEAR: es_header, et_item.
    MOVE-CORRESPONDING is_header TO es_header.
    LOOP AT it_item ASSIGNING <ls_row>.
      CLEAR ls_item.
      MOVE-CORRESPONDING <ls_row> TO ls_item.
      INSERT ls_item INTO TABLE et_item.
    ENDLOOP.

  ENDMETHOD.

  METHOD check_lines.

    IF cs_header-co_area IS INITIAL.
      cs_header-co_area = zabaputil_cl_bus_mock=>c_co_kokrs.
    ENDIF.
    IF cs_header-postgdate IS INITIAL.
      cs_header-postgdate = zabaputil_cl_util_util_context=>time_get_utc_now( )-date.
    ENDIF.
    IF cs_header-docdate IS INITIAL.
      cs_header-docdate = cs_header-postgdate.
    ENDIF.

    IF ct_item IS INITIAL.
      zabaputil_cl_util_util_context=>bapi_msg_add_text( EXPORTING iv_text    = `No lines to allocate`
                                                         CHANGING  ct_bapiret = ct_bapiret ).
    ENDIF.

    LOOP AT ct_item ASSIGNING FIELD-SYMBOL(<ls_item>).
      DATA(lv_line) = sy-tabix.
      DATA(lv_sender) = zabaputil_cl_bus_mock=>plain( <ls_item>-send_cctr ).
      DATA(lv_acttype) = zabaputil_cl_bus_mock=>plain( <ls_item>-acttype ).
      DATA(lv_rec_cctr) = zabaputil_cl_bus_mock=>plain( <ls_item>-rec_cctr ).
      DATA(lv_rec_order) = zabaputil_cl_bus_mock=>plain( <ls_item>-rec_order ).
      CLEAR: <ls_item>-send_cctr, <ls_item>-rec_cctr, <ls_item>-rec_order.

      LOOP AT is_co-t_csks INTO DATA(ls_csks) WHERE kokrs = cs_header-co_area.
        IF zabaputil_cl_bus_mock=>plain( ls_csks-kostl ) = lv_sender.
          <ls_item>-send_cctr = ls_csks-kostl.
        ENDIF.
        IF lv_rec_cctr IS NOT INITIAL AND zabaputil_cl_bus_mock=>plain( ls_csks-kostl ) = lv_rec_cctr.
          <ls_item>-rec_cctr = ls_csks-kostl.
        ENDIF.
      ENDLOOP.
      LOOP AT is_co-t_order INTO DATA(ls_order).
        IF lv_rec_order IS NOT INITIAL AND zabaputil_cl_bus_mock=>plain( ls_order-order ) = lv_rec_order.
          <ls_item>-rec_order = ls_order-order.
          IF ls_order-date_release IS INITIAL.
            zabaputil_cl_util_util_context=>bapi_msg_add_text(
              EXPORTING iv_text    = |Line { lv_line }: order { lv_rec_order } is not released|
              CHANGING  ct_bapiret = ct_bapiret ).
          ELSEIF ls_order-date_close IS NOT INITIAL.
            zabaputil_cl_util_util_context=>bapi_msg_add_text(
              EXPORTING iv_text    = |Line { lv_line }: order { lv_rec_order } is closed|
              CHANGING  ct_bapiret = ct_bapiret ).
          ELSEIF ls_order-date_completion IS NOT INITIAL.
            zabaputil_cl_util_util_context=>bapi_msg_add_text(
              EXPORTING iv_text    = |Line { lv_line }: order { lv_rec_order } is completed technically|
              iv_type    = 'W'
              CHANGING  ct_bapiret = ct_bapiret ).
          ENDIF.
        ENDIF.
      ENDLOOP.

      IF <ls_item>-send_cctr IS INITIAL.
        zabaputil_cl_util_util_context=>bapi_msg_add_text(
          EXPORTING iv_text    = |Line { lv_line }: sender cost center { lv_sender } does not exist|
          CHANGING  ct_bapiret = ct_bapiret ).
      ELSE.
        LOOP AT is_co-t_price INTO DATA(ls_price) WHERE costcenter = <ls_item>-send_cctr
                                                     AND fisc_year = cs_header-postgdate(4).
          IF zabaputil_cl_bus_mock=>plain( ls_price-acttype ) = lv_acttype.
            <ls_item>-price = ls_price.
            <ls_item>-acttype = ls_price-acttype.
          ENDIF.
        ENDLOOP.
        IF <ls_item>-price IS INITIAL.
          zabaputil_cl_util_util_context=>bapi_msg_add_text(
            EXPORTING iv_text    = |Line { lv_line }: activity type { lv_acttype } has no price at cost center { lv_sender } in { cs_header-postgdate(4) }|
            CHANGING  ct_bapiret = ct_bapiret ).
        ELSEIF <ls_item>-activityun IS NOT INITIAL
            AND to_upper( condense( <ls_item>-activityun ) ) <> <ls_item>-price-activityun.
          zabaputil_cl_util_util_context=>bapi_msg_add_text(
            EXPORTING iv_text    = |Line { lv_line }: activity type { lv_acttype } is allocated in { <ls_item>-price-activityun }|
            CHANGING  ct_bapiret = ct_bapiret ).
        ENDIF.
      ENDIF.

      IF <ls_item>-actvty_qty <= 0.
        zabaputil_cl_util_util_context=>bapi_msg_add_text( EXPORTING iv_text    = |Line { lv_line }: enter a quantity|
                                                           CHANGING  ct_bapiret = ct_bapiret ).
      ENDIF.

      IF lv_rec_cctr IS INITIAL AND lv_rec_order IS INITIAL.
        zabaputil_cl_util_util_context=>bapi_msg_add_text(
          EXPORTING iv_text    = |Line { lv_line }: enter a receiver, a cost center or an order|
          CHANGING  ct_bapiret = ct_bapiret ).
      ELSEIF lv_rec_cctr IS NOT INITIAL AND lv_rec_order IS NOT INITIAL.
        zabaputil_cl_util_util_context=>bapi_msg_add_text(
          EXPORTING iv_text    = |Line { lv_line }: enter one receiver, a cost center or an order|
          CHANGING  ct_bapiret = ct_bapiret ).
      ELSEIF lv_rec_cctr IS NOT INITIAL AND <ls_item>-rec_cctr IS INITIAL.
        zabaputil_cl_util_util_context=>bapi_msg_add_text(
          EXPORTING iv_text    = |Line { lv_line }: receiver cost center { lv_rec_cctr } does not exist|
          CHANGING  ct_bapiret = ct_bapiret ).
      ELSEIF lv_rec_order IS NOT INITIAL AND <ls_item>-rec_order IS INITIAL.
        zabaputil_cl_util_util_context=>bapi_msg_add_text(
          EXPORTING iv_text    = |Line { lv_line }: order { lv_rec_order } does not exist|
          CHANGING  ct_bapiret = ct_bapiret ).
      ELSEIF <ls_item>-rec_cctr IS NOT INITIAL AND <ls_item>-rec_cctr = <ls_item>-send_cctr.
        zabaputil_cl_util_util_context=>bapi_msg_add_text(
          EXPORTING iv_text    = |Line { lv_line }: sender and receiver are the same cost center|
          CHANGING  ct_bapiret = ct_bapiret ).
      ENDIF.
    ENDLOOP.

  ENDMETHOD.

  METHOD zabaputil_if_bus_co_alloc~check.

    CLEAR: ev_is_error, et_bapiret.

    input_of( EXPORTING is_header = is_header
                        it_item   = it_item
              IMPORTING es_header = DATA(ls_header)
                        et_item   = DATA(lt_item) ).
    check_lines( EXPORTING is_co      = zabaputil_cl_bus_mock=>co_get( )
                 CHANGING  cs_header  = ls_header
                           ct_item    = lt_item
                           ct_bapiret = et_bapiret ).
    IF iv_ignore_warnings = abap_true.
      DELETE et_bapiret WHERE type = 'W'.
    ENDIF.
    IF zabaputil_cl_util_util_context=>bapi_check_is_error( et_bapiret ) = abap_false.
      zabaputil_cl_util_util_context=>bapi_msg_add_text(
        EXPORTING iv_text    = |{ lines( lt_item ) } lines can be posted|
                  iv_type    = 'S'
        CHANGING  ct_bapiret = et_bapiret ).
    ENDIF.

    zabaputil_cl_util_util_context=>bapi_finish( CHANGING ct_bapiret  = et_bapiret
                                                          cv_is_error = ev_is_error ).

  ENDMETHOD.

  METHOD zabaputil_if_bus_co_alloc~post.

    DATA lv_amount TYPE zabaputil_if_bus_co_cctr=>ty_amount.
    DATA lv_buzei  TYPE i.

    CLEAR: ev_belnr, ev_is_error, et_bapiret.

    input_of( EXPORTING is_header = is_header
                        it_item   = it_item
              IMPORTING es_header = DATA(ls_header)
                        et_item   = DATA(lt_item) ).
    DATA(ls_co) = zabaputil_cl_bus_mock=>co_get( ).
    check_lines( EXPORTING is_co      = ls_co
                 CHANGING  cs_header  = ls_header
                           ct_item    = lt_item
                           ct_bapiret = et_bapiret ).
    IF iv_ignore_warnings = abap_true.
      DELETE et_bapiret WHERE type = 'W'.
    ENDIF.
    " a warning stops the posting unless it is ignored
    IF zabaputil_cl_util_util_context=>bapi_check_is_error( et_bapiret ) = abap_false
        AND NOT line_exists( et_bapiret[ type = 'W' ] ).
      ls_co-belnr = ls_co-belnr + 1.
      ev_belnr = |{ ls_co-belnr WIDTH = 10 ALIGN = RIGHT PAD = `0` }|.
      DATA(lv_period) = CONV i( ls_header-postgdate+4(2) ).
      LOOP AT lt_item INTO DATA(ls_item).
        lv_amount = round( val = ls_item-actvty_qty * ls_item-price-price / nmax( val1 = 1
                                                                                  val2 = ls_item-price-price_unit )
                           dec = 2 ).
        DATA(lv_sender) = |KS{ ls_header-co_area }{ ls_item-send_cctr }|.
        zabaputil_cl_bus_mock=>co_total_add( EXPORTING iv_objnr  = lv_sender
                                                       iv_gjahr  = ls_header-postgdate(4)
                                                       iv_wrttp  = '04'
                                                       iv_kstar  = ls_item-price-alloc_cost_elem
                                                       iv_period = lv_period
                                                       iv_amount = 0 - lv_amount
                                             CHANGING  cs_co     = ls_co ).
        IF ls_item-rec_cctr IS NOT INITIAL.
          zabaputil_cl_bus_mock=>co_total_add( EXPORTING iv_objnr  = |KS{ ls_header-co_area }{ ls_item-rec_cctr }|
                                                         iv_gjahr  = ls_header-postgdate(4)
                                                         iv_wrttp  = '04'
                                                         iv_kstar  = ls_item-price-alloc_cost_elem
                                                         iv_period = lv_period
                                                         iv_amount = lv_amount
                                               CHANGING  cs_co     = ls_co ).
        ELSE.
          lv_buzei = lv_buzei + 1.
          INSERT VALUE #( kokrs  = ls_header-co_area
                          belnr  = ev_belnr
                          buzei  = lv_buzei
                          objnr  = |OR{ ls_item-rec_order }|
                          gjahr  = ls_header-postgdate(4)
                          perio  = lv_period
                          budat  = ls_header-postgdate
                          wrttp  = '04'
                          versn  = '000'
                          kstar  = ls_item-price-alloc_cost_elem
                          wkgbtr = lv_amount
                          twaer  = ls_item-price-currency
                          parob  = lv_sender
                          sgtxt  = COND #( WHEN ls_item-seg_text IS NOT INITIAL THEN ls_item-seg_text
                                           ELSE ls_header-doc_hdr_tx ) ) INTO TABLE ls_co-t_coep.
        ENDIF.
      ENDLOOP.
      zabaputil_cl_bus_mock=>co_set( is_co     = ls_co
                                     iv_commit = iv_commit ).
      zabaputil_cl_util_util_context=>bapi_msg_add_text( EXPORTING iv_text    = |Document { ev_belnr } posted|
                                                                   iv_type    = 'S'
                                                         CHANGING  ct_bapiret = et_bapiret ).
    ELSEIF zabaputil_cl_util_util_context=>bapi_check_is_error( et_bapiret ) = abap_false.
      zabaputil_cl_util_util_context=>bapi_msg_add_text(
        EXPORTING iv_text    = `Not posted because of the warnings - post with iv_ignore_warnings`
        CHANGING  ct_bapiret = et_bapiret ).
    ENDIF.

    zabaputil_cl_util_util_context=>bapi_finish( CHANGING ct_bapiret  = et_bapiret
                                                          cv_is_error = ev_is_error ).

  ENDMETHOD.

ENDCLASS.
