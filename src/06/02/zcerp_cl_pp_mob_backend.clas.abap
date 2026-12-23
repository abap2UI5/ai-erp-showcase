"! <p class="shorttext synchronized" lang="en">Scanner PP - the handling units of production orders</p>
"!
"! The backend of the process "Confirm handling unit to order"
"! (z2ui5_cl_mob_pp_hu_confirm of mobile-sdk) through business-api:
"! <ul>
"! <li>the handling unit: its header (zabaputil_if_bus_sd_hu=>read_list,
"! VEKP - packed for a production order when its packing object is
"! c_packing_object and the order is its object key, the outer one when it
"! has no higher-level handling unit), its items (read_items_list, VEPO) and
"! the text of the product (zabaputil_if_bus_mm_mat=>read_texts)</li>
"! <li>whether it is confirmed: a confirmation of its order that is not
"! cancelled and carries the handling unit as its text
"! (zabaputil_if_bus_pp_confirm=>read_list, AFRU-LTXA1)</li>
"! <li>whether it is received (zabaputil_if_bus_pp_order=>read_hu_receipts)</li>
"! <li>the order: exists, released, not completed
"! (zabaputil_if_bus_pp_order=>read)</li>
"! </ul>
"! The confirmation is that of the last operation of the order with the
"! quantity of the handling unit as yield, the handling unit as text and as
"! external identification (zabaputil_if_bus_pp_confirm=>create,
"! BAPI_PRODORDCONF_CREATE_TT); the goods receipt is that of the handling
"! unit (zabaputil_if_bus_pp_order=>post_hu_receipt). Each is committed on
"! its own.
"!
"! Both postings read first what was posted already: a handling unit is
"! confirmed and received once, whatever the attempt - so calling a posting
"! again, with the same attempt id or another, posts nothing twice and
"! answers with what is there. The attempt id is not stored: the handling
"! unit itself says how far its work got.
"!
"! business-api returns no number of the material document of the goods
"! receipt (post_hu_receipt, read_hu_receipts): goods_receipt( ) answers
"! with the storage location the handling unit was received into. No
"! warehouse and no plant are needed - the order says where. With
"! source=demo business-api answers with its mock.
CLASS zcerp_cl_pp_mob_backend DEFINITION
  PUBLIC
  FINAL
  CREATE PUBLIC.

  PUBLIC SECTION.
    INTERFACES z2ui5_if_mob_pp_backend.

    "! The packing object of a handling unit packed for a production order
    "! (VEKP-VPOBJ, the order number in VPOBJKEY) - as business-api documents
    "! it for read_hu_receipts( ); to be confirmed on a system
    CONSTANTS c_packing_object TYPE string VALUE `09`.

    "! Which of the values are handling units of the system - one read for
    "! all of them, for the lookup of the host.
    "! @parameter it_value | the values as scanned
    "! @parameter result   | the values that are handling units, as handed in
    METHODS find_hus
      IMPORTING
        it_value      TYPE string_table
      RETURNING
        VALUE(result) TYPE string_table
      RAISING
        z2ui5_cx_mob_error.

    "! The handling units packed for a production order that are not
    "! received yet - for the hints of the host on the sample data.
    "! @parameter iv_max_rows | at most that many
    "! @parameter result      | their numbers, without leading zeros
    METHODS find_order_hus
      IMPORTING
        iv_max_rows   TYPE i
      RETURNING
        VALUE(result) TYPE string_table
      RAISING
        z2ui5_cx_mob_error.

  PROTECTED SECTION.
  PRIVATE SECTION.

    TYPES ty_quantity TYPE p LENGTH 13 DECIMALS 3.

    TYPES:
      " a handling unit as the system holds it
      BEGIN OF ty_s_unit,
        " as scanned, without leading zeros
        hu           TYPE string,
        " as the system stores it
        exidv        TYPE string,
        top_level    TYPE abap_bool,
        " the order with leading zeros - initial: packed for none
        aufnr        TYPE string,
        product      TYPE string,
        product_text TYPE string,
        quantity     TYPE ty_quantity,
        unit         TYPE string,
        " the confirmation of the handling unit - initial: not confirmed
        confirmation TYPE string,
        " where it was received - initial: not received
        receipt      TYPE string,
      END OF ty_s_unit.

    METHODS unit_read
      IMPORTING
        iv_hu         TYPE clike
      RETURNING
        VALUE(result) TYPE ty_s_unit
      RAISING
        z2ui5_cx_mob_error.

    " the confirmation of the handling unit, and where it was received
    METHODS progress_read
      CHANGING
        cs_unit TYPE ty_s_unit
      RAISING
        z2ui5_cx_mob_error.

    " the handling unit that has an order - else the exception
    METHODS unit_of_order
      IMPORTING
        iv_hu         TYPE clike
      RETURNING
        VALUE(result) TYPE ty_s_unit
      RAISING
        z2ui5_cx_mob_error.

    " the text of the confirmation that names the handling unit (AFRU-LTXA1)
    CLASS-METHODS conf_text
      IMPORTING
        iv_hu         TYPE string
      RETURNING
        VALUE(result) TYPE string.

    " the handling unit as scanned and with leading zeros to twenty places
    CLASS-METHODS exidv_range
      IMPORTING
        it_value      TYPE string_table
      RETURNING
        VALUE(result) TYPE zabaputil_cl_util_util_context=>ty_t_range.

    " the messages of business-api as the exception, or the text
    CLASS-METHODS raise_error
      IMPORTING
        it_bapiret TYPE zabaputil_cl_util_util_context=>ty_t_bapiret OPTIONAL
        iv_text    TYPE clike OPTIONAL
      RAISING
        z2ui5_cx_mob_error.

ENDCLASS.


CLASS zcerp_cl_pp_mob_backend IMPLEMENTATION.

  METHOD z2ui5_if_mob_pp_backend~hu_read.

    DATA(ls_unit) = unit_read( iv_hu ).
    IF ls_unit-hu IS INITIAL.
      RETURN.
    ENDIF.

    result = VALUE #( hu           = ls_unit-hu
                      top_level    = ls_unit-top_level
                      order        = zabaputil_cl_util_util_context=>conv_alpha_out( ls_unit-aufnr )
                      product      = ls_unit-product
                      product_text = ls_unit-product_text
                      quantity     = zabaputil_cl_util_util_context=>conv_number_to_string_short( val         = ls_unit-quantity
                                                                                                  sep_decimal = '.' )
                      unit         = ls_unit-unit
                      confirmed    = xsdbool( ls_unit-confirmation IS NOT INITIAL )
                      received     = xsdbool( ls_unit-receipt IS NOT INITIAL ) ).

  ENDMETHOD.

  METHOD z2ui5_if_mob_pp_backend~order_exists.

    DATA lv_error   TYPE abap_bool.
    DATA lt_bapiret TYPE zabaputil_cl_util_util_context=>ty_t_bapiret.

    DATA(lv_aufnr) = zabaputil_cl_util_util_context=>conv_alpha_in( iv_value  = to_upper( condense( CONV string( iv_order ) ) )
                                                                    iv_length = 12 ).
    IF lv_aufnr IS INITIAL.
      RETURN.
    ENDIF.
    zabaputil_cl_bus_factory=>pp_order( )->read( EXPORTING iv_aufnr    = lv_aufnr
                                                 IMPORTING es_header   = DATA(ls_header)
                                                           ev_is_error = lv_error
                                                           et_bapiret  = lt_bapiret ).
    IF lv_error = abap_true OR ls_header-order_number IS INITIAL.
      RETURN.
    ENDIF.

    " released and not completed: confirmations are possible
    result = xsdbool( ls_header-system_status CS `REL`
                      AND NOT ls_header-system_status CS `TECO`
                      AND NOT ls_header-system_status CS `CLSD` ).

  ENDMETHOD.

  METHOD z2ui5_if_mob_pp_backend~confirm.

    TYPES:
      BEGIN OF ty_s_ticket,
        orderid        TYPE c LENGTH 12,
        operation      TYPE c LENGTH 4,
        yield          TYPE p LENGTH 13 DECIMALS 3,
        conf_quan_unit TYPE c LENGTH 3,
        conf_text      TYPE c LENGTH 40,
        ex_ident       TYPE c LENGTH 32,
      END OF ty_s_ticket.
    DATA lt_ticket  TYPE STANDARD TABLE OF ty_s_ticket WITH EMPTY KEY.
    DATA lv_error   TYPE abap_bool.
    DATA lt_bapiret TYPE zabaputil_cl_util_util_context=>ty_t_bapiret.

    DATA(ls_unit) = unit_of_order( iv_hu ).

    " confirmed before - by this attempt or another: not again
    IF ls_unit-confirmation IS NOT INITIAL.
      result = ls_unit-confirmation.
      RETURN.
    ENDIF.

    " the last operation reports the yield of the order
    zabaputil_cl_bus_factory=>pp_order( )->read( EXPORTING iv_aufnr     = ls_unit-aufnr
                                                 IMPORTING et_operation = DATA(lt_operation)
                                                           ev_is_error  = lv_error
                                                           et_bapiret   = lt_bapiret ).
    IF lv_error = abap_true.
      raise_error( it_bapiret = lt_bapiret ).
    ENDIF.
    DATA(ls_last) = VALUE #( lt_operation[ lines( lt_operation ) ] OPTIONAL ).
    IF ls_last-operation_number IS INITIAL.
      raise_error( iv_text = |Order { zabaputil_cl_util_util_context=>conv_alpha_out( ls_unit-aufnr ) } has no operation to confirm| ).
    ENDIF.

    INSERT VALUE #( orderid        = ls_unit-aufnr
                    operation      = ls_last-operation_number
                    yield          = ls_unit-quantity
                    conf_quan_unit = ls_unit-unit
                    conf_text      = conf_text( ls_unit-hu )
                    ex_ident       = ls_unit-hu ) INTO TABLE lt_ticket.
    zabaputil_cl_bus_factory=>pp_confirm( )->create( EXPORTING it_timeticket    = lt_ticket
                                                               iv_commit        = abap_true
                                                     IMPORTING et_detail_return = DATA(lt_detail)
                                                               ev_is_error      = lv_error
                                                               et_bapiret       = lt_bapiret ).
    IF lv_error = abap_true.
      raise_error( it_bapiret = lt_bapiret ).
    ENDIF.

    LOOP AT lt_detail INTO DATA(ls_detail) WHERE conf_no IS NOT INITIAL.
      result = |{ zabaputil_cl_util_util_context=>conv_alpha_out( ls_detail-conf_no ) }/|
            && |{ zabaputil_cl_util_util_context=>conv_alpha_out( ls_detail-conf_cnt ) }|.
      RETURN.
    ENDLOOP.
    " posted, but the number did not come back: as the system has it now
    progress_read( CHANGING cs_unit = ls_unit ).
    result = ls_unit-confirmation.

  ENDMETHOD.

  METHOD z2ui5_if_mob_pp_backend~goods_receipt.

    DATA lv_error   TYPE abap_bool.
    DATA lt_bapiret TYPE zabaputil_cl_util_util_context=>ty_t_bapiret.

    DATA(ls_unit) = unit_of_order( iv_hu ).

    " received before - by this attempt or another: not again
    IF ls_unit-receipt IS NOT INITIAL.
      result = ls_unit-receipt.
      RETURN.
    ENDIF.

    zabaputil_cl_bus_factory=>pp_order( )->post_hu_receipt( EXPORTING iv_aufnr    = ls_unit-aufnr
                                                                      iv_exidv    = ls_unit-exidv
                                                                      iv_quantity = ls_unit-quantity
                                                                      iv_unit     = ls_unit-unit
                                                                      iv_commit   = abap_true
                                                            IMPORTING ev_is_error = lv_error
                                                                      et_bapiret  = lt_bapiret ).
    IF lv_error = abap_true.
      raise_error( it_bapiret = lt_bapiret ).
    ENDIF.

    progress_read( CHANGING cs_unit = ls_unit ).
    result = ls_unit-receipt.
    IF result IS INITIAL.
      result = `posted`.
    ENDIF.

  ENDMETHOD.

  METHOD find_hus.

    DATA lv_error   TYPE abap_bool.
    DATA lt_bapiret TYPE zabaputil_cl_util_util_context=>ty_t_bapiret.

    DATA(lt_exidv) = exidv_range( it_value ).
    IF lt_exidv IS INITIAL.
      RETURN.
    ENDIF.
    zabaputil_cl_bus_factory=>sd_hu( )->read_list( EXPORTING it_exidv    = lt_exidv
                                                   IMPORTING et_vekp     = DATA(lt_vekp)
                                                             ev_is_error = lv_error
                                                             et_bapiret  = lt_bapiret ).
    IF lv_error = abap_true.
      raise_error( it_bapiret = lt_bapiret ).
    ENDIF.

    LOOP AT it_value INTO DATA(lv_value).
      DATA(lv_plain) = zabaputil_cl_util_util_context=>conv_alpha_out( to_upper( condense( lv_value ) ) ).
      LOOP AT lt_vekp INTO DATA(ls_vekp).
        IF zabaputil_cl_util_util_context=>conv_alpha_out( ls_vekp-exidv ) = lv_plain.
          INSERT lv_value INTO TABLE result.
          EXIT.
        ENDIF.
      ENDLOOP.
    ENDLOOP.

  ENDMETHOD.

  METHOD find_order_hus.

    DATA lt_vpobj   TYPE zabaputil_cl_util_util_context=>ty_t_range.
    DATA lt_aufnr   TYPE zabaputil_cl_util_util_context=>ty_t_range.
    DATA lv_error   TYPE abap_bool.
    DATA lt_bapiret TYPE zabaputil_cl_util_util_context=>ty_t_bapiret.

    INSERT VALUE #( sign = `I` option = `EQ` low = c_packing_object ) INTO TABLE lt_vpobj.
    zabaputil_cl_bus_factory=>sd_hu( )->read_list( EXPORTING it_vpobj    = lt_vpobj
                                                             iv_max_rows = 100
                                                   IMPORTING et_vekp     = DATA(lt_vekp)
                                                             ev_is_error = lv_error
                                                             et_bapiret  = lt_bapiret ).
    IF lv_error = abap_true.
      raise_error( it_bapiret = lt_bapiret ).
    ENDIF.
    DELETE lt_vekp WHERE vpobjkey IS INITIAL OR uevel CN `0 `.
    IF lt_vekp IS INITIAL.
      RETURN.
    ENDIF.

    LOOP AT lt_vekp INTO DATA(ls_vekp).
      INSERT VALUE #( sign = `I` option = `EQ` low = zabaputil_cl_util_util_context=>conv_alpha_in(
                                                        iv_value  = zabaputil_cl_util_util_context=>conv_alpha_out( ls_vekp-vpobjkey )
                                                        iv_length = 12 ) ) INTO TABLE lt_aufnr.
    ENDLOOP.
    zabaputil_cl_bus_factory=>pp_order( )->read_hu_receipts( EXPORTING it_aufnr    = lt_aufnr
                                                             IMPORTING et_receipt  = DATA(lt_receipt)
                                                                       ev_is_error = lv_error
                                                                       et_bapiret  = lt_bapiret ).
    IF lv_error = abap_true.
      raise_error( it_bapiret = lt_bapiret ).
    ENDIF.

    SORT lt_vekp BY exidv.
    LOOP AT lt_vekp INTO ls_vekp.
      DATA(lv_hu) = zabaputil_cl_util_util_context=>conv_alpha_out( ls_vekp-exidv ).
      DATA(lv_received) = abap_false.
      LOOP AT lt_receipt INTO DATA(ls_receipt).
        IF zabaputil_cl_util_util_context=>conv_alpha_out( ls_receipt-exidv ) = lv_hu.
          lv_received = abap_true.
          EXIT.
        ENDIF.
      ENDLOOP.
      IF lv_received = abap_false.
        INSERT lv_hu INTO TABLE result.
        IF lines( result ) >= iv_max_rows.
          RETURN.
        ENDIF.
      ENDIF.
    ENDLOOP.

  ENDMETHOD.

  METHOD unit_read.

    DATA lv_error   TYPE abap_bool.
    DATA lt_bapiret TYPE zabaputil_cl_util_util_context=>ty_t_bapiret.
    DATA lt_venum   TYPE zabaputil_cl_util_util_context=>ty_t_range.
    DATA lt_matnr   TYPE zabaputil_cl_util_util_context=>ty_t_range.
    DATA lv_vemng   TYPE ty_quantity.

    DATA(lv_hu) = zabaputil_cl_util_util_context=>conv_alpha_out( to_upper( condense( CONV string( iv_hu ) ) ) ).
    IF lv_hu IS INITIAL.
      RETURN.
    ENDIF.

    zabaputil_cl_bus_factory=>sd_hu( )->read_list( EXPORTING it_exidv    = exidv_range( VALUE #( ( lv_hu ) ) )
                                                   IMPORTING et_vekp     = DATA(lt_vekp)
                                                             ev_is_error = lv_error
                                                             et_bapiret  = lt_bapiret ).
    IF lv_error = abap_true.
      raise_error( it_bapiret = lt_bapiret ).
    ENDIF.
    DATA(ls_vekp) = VALUE #( lt_vekp[ 1 ] OPTIONAL ).
    IF ls_vekp-exidv IS INITIAL.
      RETURN.
    ENDIF.

    result = VALUE #( hu        = zabaputil_cl_util_util_context=>conv_alpha_out( ls_vekp-exidv )
                      exidv     = condense( ls_vekp-exidv )
                      top_level = xsdbool( ls_vekp-uevel CO `0 ` ) ).
    IF condense( ls_vekp-vpobj ) = c_packing_object AND ls_vekp-vpobjkey IS NOT INITIAL.
      result-aufnr = zabaputil_cl_util_util_context=>conv_alpha_in(
                         iv_value  = zabaputil_cl_util_util_context=>conv_alpha_out( ls_vekp-vpobjkey )
                         iv_length = 12 ).
    ENDIF.

    " the product packed in it - one product per handling unit
    INSERT VALUE #( sign = `I` option = `EQ` low = ls_vekp-venum ) INTO TABLE lt_venum.
    zabaputil_cl_bus_factory=>sd_hu( )->read_items_list( EXPORTING it_venum    = lt_venum
                                                         IMPORTING et_vepo     = DATA(lt_vepo)
                                                                   ev_is_error = lv_error
                                                                   et_bapiret  = lt_bapiret ).
    IF lv_error = abap_true.
      raise_error( it_bapiret = lt_bapiret ).
    ENDIF.
    LOOP AT lt_vepo INTO DATA(ls_vepo) WHERE matnr IS NOT INITIAL.
      IF result-product IS INITIAL.
        result-product = zabaputil_cl_util_util_context=>conv_alpha_out( ls_vepo-matnr ).
        result-unit    = condense( ls_vepo-vemeh ).
      ENDIF.
      IF zabaputil_cl_util_util_context=>conv_alpha_out( ls_vepo-matnr ) = result-product.
        lv_vemng = ls_vepo-vemng.
        result-quantity = result-quantity + lv_vemng.
      ENDIF.
    ENDLOOP.

    IF result-product IS NOT INITIAL.
      INSERT VALUE #( sign = `I` option = `EQ` low = result-product ) INTO TABLE lt_matnr.
      zabaputil_cl_bus_factory=>mm_mat( )->read_texts( EXPORTING it_matnr = lt_matnr
                                                       IMPORTING et_makt  = DATA(lt_makt) ).
      READ TABLE lt_makt INTO DATA(ls_makt) INDEX 1.
      IF sy-subrc = 0.
        result-product_text = condense( ls_makt-maktx ).
      ENDIF.
    ENDIF.

    progress_read( CHANGING cs_unit = result ).

  ENDMETHOD.

  METHOD progress_read.

    DATA lt_aufnr   TYPE zabaputil_cl_util_util_context=>ty_t_range.
    DATA lv_error   TYPE abap_bool.
    DATA lt_bapiret TYPE zabaputil_cl_util_util_context=>ty_t_bapiret.

    CLEAR: cs_unit-confirmation, cs_unit-receipt.
    IF cs_unit-aufnr IS INITIAL.
      RETURN.
    ENDIF.
    INSERT VALUE #( sign = `I` option = `EQ` low = cs_unit-aufnr ) INTO TABLE lt_aufnr.

    " a confirmation that names the handling unit and is not cancelled
    zabaputil_cl_bus_factory=>pp_confirm( )->read_list( EXPORTING it_aufnr    = lt_aufnr
                                                        IMPORTING et_afru     = DATA(lt_afru)
                                                                  ev_is_error = lv_error
                                                                  et_bapiret  = lt_bapiret ).
    IF lv_error = abap_true.
      raise_error( it_bapiret = lt_bapiret ).
    ENDIF.
    DATA(lv_text) = conf_text( cs_unit-hu ).
    LOOP AT lt_afru INTO DATA(ls_afru) WHERE stokz IS INITIAL AND stzhl IS INITIAL.
      IF condense( ls_afru-ltxa1 ) = lv_text.
        cs_unit-confirmation = |{ zabaputil_cl_util_util_context=>conv_alpha_out( ls_afru-rueck ) }/|
                            && |{ zabaputil_cl_util_util_context=>conv_alpha_out( ls_afru-rmzhl ) }|.
        EXIT.
      ENDIF.
    ENDLOOP.

    " the goods receipt of the handling unit
    zabaputil_cl_bus_factory=>pp_order( )->read_hu_receipts( EXPORTING it_aufnr    = lt_aufnr
                                                             IMPORTING et_receipt  = DATA(lt_receipt)
                                                                       ev_is_error = lv_error
                                                                       et_bapiret  = lt_bapiret ).
    IF lv_error = abap_true.
      raise_error( it_bapiret = lt_bapiret ).
    ENDIF.
    LOOP AT lt_receipt INTO DATA(ls_receipt).
      IF zabaputil_cl_util_util_context=>conv_alpha_out( ls_receipt-exidv ) = cs_unit-hu.
        cs_unit-receipt = |to storage location { condense( ls_receipt-lgort ) }|.
        EXIT.
      ENDIF.
    ENDLOOP.

  ENDMETHOD.

  METHOD unit_of_order.

    result = unit_read( iv_hu ).
    IF result-hu IS INITIAL.
      raise_error( iv_text = |Handling unit { condense( CONV string( iv_hu ) ) } is not known| ).
    ENDIF.
    IF result-aufnr IS INITIAL.
      raise_error( iv_text = |Handling unit { result-hu } does not belong to a production order| ).
    ENDIF.
    IF result-product IS INITIAL OR result-quantity <= 0.
      raise_error( iv_text = |Handling unit { result-hu } is empty| ).
    ENDIF.

  ENDMETHOD.

  METHOD conf_text.

    result = |HU { iv_hu }|.

  ENDMETHOD.

  METHOD exidv_range.

    LOOP AT it_value INTO DATA(lv_value).
      DATA(lv_plain) = to_upper( condense( lv_value ) ).
      IF lv_plain IS INITIAL.
        CONTINUE.
      ENDIF.
      INSERT VALUE #( sign = `I` option = `EQ` low = lv_plain ) INTO TABLE result.
      IF lv_plain CO `0123456789`.
        DATA(lv_long) = zabaputil_cl_util_util_context=>conv_alpha_in( iv_value  = lv_plain
                                                                       iv_length = 20 ).
        IF lv_long <> lv_plain.
          INSERT VALUE #( sign = `I` option = `EQ` low = lv_long ) INTO TABLE result.
        ENDIF.
      ENDIF.
    ENDLOOP.

  ENDMETHOD.

  METHOD raise_error.

    DATA(lv_text) = condense( CONV string( iv_text ) ).
    IF lv_text IS INITIAL.
      lv_text = concat_lines_of( table = zabaputil_cl_util_util_context=>msg_get_texts( it_bapiret )
                                 sep   = ` ` ).
    ENDIF.
    IF lv_text IS INITIAL.
      lv_text = `The system refused without a message`.
    ENDIF.
    RAISE EXCEPTION TYPE z2ui5_cx_mob_error
      EXPORTING
        text = lv_text.

  ENDMETHOD.

ENDCLASS.
