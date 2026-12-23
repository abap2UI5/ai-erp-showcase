"! <p class="shorttext synchronized" lang="en">Purchase requisitions - live source</p>
"!
"! Reads and posts through business-api:
"! <ul>
"! <li>the requisition items of a plant (zabaputil_if_bus_mm_preq=>read_list)</li>
"! <li>the vendors of the orders of the last year and the fixed vendors of
"! the requisitions (zabaputil_if_bus_mm_po=>read_list,
"! zabaputil_if_bus_ca_partner=>read_vendors_list)</li>
"! <li>release and reset of the release (zabaputil_if_bus_mm_preq=>release,
"! reset_release)</li>
"! <li>the purchase order from released items (zabaputil_if_bus_mm_po=>create,
"! one schedule line per item)</li>
"! </ul>
"! Not confirmed on a system.
CLASS zcerp_cl_mm_preq_source_live DEFINITION
  PUBLIC
  FINAL
  CREATE PUBLIC.

  PUBLIC SECTION.
    INTERFACES zcerp_if_mm_preq_source.

    "! At most that many requisition items and orders are read
    CONSTANTS c_max_rows TYPE i VALUE 5000.

    "! A requisition item of business-api as the app sees it
    CLASS-METHODS requisition_of
      IMPORTING
        eban          TYPE zabaputil_if_bus_mm_preq=>ty_s_eban
      RETURNING
        VALUE(result) TYPE zcerp_if_mm_preq_source=>ty_s_requisition.

  PROTECTED SECTION.
  PRIVATE SECTION.
    TYPES:
      BEGIN OF ty_s_header,
        comp_code TYPE c LENGTH 4,
        doc_type  TYPE c LENGTH 4,
        vendor    TYPE c LENGTH 10,
        purch_org TYPE c LENGTH 4,
        pur_group TYPE c LENGTH 3,
        currency  TYPE c LENGTH 5,
      END OF ty_s_header.
    TYPES:
      BEGIN OF ty_s_item,
        po_item    TYPE n LENGTH 5,
        material   TYPE c LENGTH 40,
        short_text TYPE c LENGTH 40,
        plant      TYPE c LENGTH 4,
        stge_loc   TYPE c LENGTH 4,
        quantity   TYPE p LENGTH 13 DECIMALS 3,
        po_unit    TYPE c LENGTH 3,
        net_price  TYPE p LENGTH 12 DECIMALS 4,
        price_unit TYPE p LENGTH 3 DECIMALS 0,
        preq_no    TYPE c LENGTH 10,
        preq_item  TYPE n LENGTH 5,
      END OF ty_s_item.
    TYPES ty_t_item TYPE STANDARD TABLE OF ty_s_item WITH EMPTY KEY.
    TYPES:
      BEGIN OF ty_s_itemx,
        po_item    TYPE n LENGTH 5,
        po_itemx   TYPE c LENGTH 1,
        material   TYPE c LENGTH 1,
        short_text TYPE c LENGTH 1,
        plant      TYPE c LENGTH 1,
        stge_loc   TYPE c LENGTH 1,
        quantity   TYPE c LENGTH 1,
        po_unit    TYPE c LENGTH 1,
        net_price  TYPE c LENGTH 1,
        price_unit TYPE c LENGTH 1,
        preq_no    TYPE c LENGTH 1,
        preq_item  TYPE c LENGTH 1,
      END OF ty_s_itemx.
    TYPES ty_t_itemx TYPE STANDARD TABLE OF ty_s_itemx WITH EMPTY KEY.
    " an item of BAPI_PR_CHANGE
    TYPES:
      BEGIN OF ty_s_req_item,
        preq_item  TYPE n LENGTH 5,
        quantity   TYPE p LENGTH 13 DECIMALS 3,
        preq_price TYPE p LENGTH 12 DECIMALS 2,
        price_unit TYPE p LENGTH 3 DECIMALS 0,
        deliv_date TYPE c LENGTH 10,
        fixed_vend TYPE c LENGTH 10,
      END OF ty_s_req_item,
      BEGIN OF ty_s_req_itemx,
        preq_item  TYPE n LENGTH 5,
        preq_itemx TYPE c LENGTH 1,
        quantity   TYPE c LENGTH 1,
        preq_price TYPE c LENGTH 1,
        price_unit TYPE c LENGTH 1,
        deliv_date TYPE c LENGTH 1,
        fixed_vend TYPE c LENGTH 1,
      END OF ty_s_req_itemx.
    TYPES ty_t_req_item TYPE STANDARD TABLE OF ty_s_req_item WITH EMPTY KEY.
    TYPES ty_t_req_itemx TYPE STANDARD TABLE OF ty_s_req_itemx WITH EMPTY KEY.
    TYPES:
      BEGIN OF ty_s_schedule,
        po_item       TYPE n LENGTH 5,
        sched_line    TYPE n LENGTH 4,
        delivery_date TYPE c LENGTH 10,
        quantity      TYPE p LENGTH 13 DECIMALS 3,
      END OF ty_s_schedule.
    TYPES ty_t_schedule TYPE STANDARD TABLE OF ty_s_schedule WITH EMPTY KEY.
    TYPES:
      BEGIN OF ty_s_schedulex,
        po_item       TYPE n LENGTH 5,
        sched_line    TYPE n LENGTH 4,
        po_itemx      TYPE c LENGTH 1,
        sched_linex   TYPE c LENGTH 1,
        delivery_date TYPE c LENGTH 1,
        quantity      TYPE c LENGTH 1,
      END OF ty_s_schedulex.
    TYPES ty_t_schedulex TYPE STANDARD TABLE OF ty_s_schedulex WITH EMPTY KEY.
ENDCLASS.


CLASS zcerp_cl_mm_preq_source_live IMPLEMENTATION.

  METHOD requisition_of.

    result = VALUE #( requisition = zabaputil_cl_util_util_context=>conv_alpha_out( eban-banfn )
                      item        = zabaputil_cl_util_util_context=>conv_alpha_out( eban-bnfpo )
                      material    = condense( eban-matnr )
                      text        = condense( eban-txz01 )
                      quantity    = eban-menge
                      unit        = condense( eban-meins )
                      price       = COND #( WHEN eban-peinh > 1 THEN eban-preis / eban-peinh ELSE eban-preis )
                      currency    = condense( eban-waers )
                      delivery    = eban-lfdat
                      plant       = condense( eban-werks )
                      stge_loc    = condense( eban-lgort )
                      vendor      = zabaputil_cl_util_util_context=>conv_alpha_out( COND #( WHEN eban-flief IS NOT INITIAL
                                                                                           THEN eban-flief
                                                                                           ELSE eban-lifnr ) )
                      requester   = condense( eban-afnam )
                      purch_org   = condense( eban-ekorg )
                      purch_group = condense( eban-ekgrp )
                      " X: the release strategy waits, 2: released, initial: no release needed
                      released    = xsdbool( eban-frgkz <> 'X' )
                      to_release  = xsdbool( eban-frgkz = 'X' )
                      order       = zabaputil_cl_util_util_context=>conv_alpha_out( eban-ebeln )
                      deleted     = xsdbool( eban-loekz IS NOT INITIAL ) ).

  ENDMETHOD.

  METHOD zcerp_if_mm_preq_source~requisitions_read.

    CLEAR: requisitions, messages.

    " the plants in upper case
    DATA(lt_werks) = plant.
    LOOP AT lt_werks ASSIGNING FIELD-SYMBOL(<ls_werks>).
      <ls_werks>-low  = to_upper( <ls_werks>-low ).
      <ls_werks>-high = to_upper( <ls_werks>-high ).
    ENDLOOP.
    zabaputil_cl_bus_factory=>mm_preq( )->read_list( EXPORTING it_werks    = lt_werks
                                                               iv_max_rows = c_max_rows
                                                     IMPORTING et_eban     = DATA(lt_eban)
                                                               ev_is_error = DATA(lv_error)
                                                               et_bapiret  = DATA(lt_bapiret) ).
    IF lv_error = abap_true.
      messages = zabaputil_cl_util_util_context=>msg_get_texts( lt_bapiret ).
      RETURN.
    ENDIF.

    LOOP AT lt_eban INTO DATA(ls_eban) WHERE loekz IS INITIAL.
      INSERT requisition_of( ls_eban ) INTO TABLE requisitions.
    ENDLOOP.
    SORT requisitions BY requisition item.

  ENDMETHOD.

  METHOD zcerp_if_mm_preq_source~vendors_read.

    DATA lt_lifnr TYPE zabaputil_cl_util_util_context=>ty_t_range.

    CLEAR: vendors, messages.

    DATA(lv_today) = zabaputil_cl_util_util_context=>time_get_date_by_stampl(
                         zabaputil_cl_util_util_context=>time_get_timestampl( ) ).
    DATA(lt_bedat) = VALUE zabaputil_cl_util_util_context=>ty_t_range(
                         ( sign = `I` option = `GE` low = CONV string( CONV d( lv_today - 365 ) ) ) ).
    zabaputil_cl_bus_factory=>mm_po( )->read_list( EXPORTING it_bedat    = lt_bedat
                                                             iv_max_rows = c_max_rows
                                                   IMPORTING et_ekko     = DATA(lt_ekko)
                                                             ev_is_error = DATA(lv_error)
                                                             et_bapiret  = DATA(lt_bapiret) ).
    IF lv_error = abap_true.
      messages = zabaputil_cl_util_util_context=>msg_get_texts( lt_bapiret ).
      RETURN.
    ENDIF.

    LOOP AT lt_ekko INTO DATA(ls_ekko) WHERE lifnr IS NOT INITIAL.
      DATA(lv_lifnr) = CONV string( ls_ekko-lifnr ).
      IF NOT line_exists( lt_lifnr[ low = lv_lifnr ] ).
        INSERT VALUE #( sign = `I` option = `EQ` low = lv_lifnr ) INTO TABLE lt_lifnr.
      ENDIF.
    ENDLOOP.
    LOOP AT requisitions INTO DATA(ls_requisition) WHERE vendor IS NOT INITIAL.
      lv_lifnr = zabaputil_cl_util_util_context=>conv_alpha_in( ls_requisition-vendor ).
      IF NOT line_exists( lt_lifnr[ low = lv_lifnr ] ).
        INSERT VALUE #( sign = `I` option = `EQ` low = lv_lifnr ) INTO TABLE lt_lifnr.
      ENDIF.
    ENDLOOP.
    IF lt_lifnr IS INITIAL.
      RETURN.
    ENDIF.

    zabaputil_cl_bus_factory=>ca_partner( )->read_vendors_list( EXPORTING it_lifnr    = lt_lifnr
                                                                IMPORTING et_lfa1     = DATA(lt_lfa1)
                                                                          ev_is_error = lv_error
                                                                          et_bapiret  = lt_bapiret ).
    IF lv_error = abap_true.
      messages = zabaputil_cl_util_util_context=>msg_get_texts( lt_bapiret ).
      RETURN.
    ENDIF.
    LOOP AT lt_lfa1 INTO DATA(ls_lfa1).
      INSERT VALUE #( vendor = zabaputil_cl_util_util_context=>conv_alpha_out( ls_lfa1-lifnr )
                      name   = condense( ls_lfa1-name1 )
                      city   = condense( ls_lfa1-ort01 ) ) INTO TABLE vendors.
    ENDLOOP.
    SORT vendors BY name.

  ENDMETHOD.

  METHOD zcerp_if_mm_preq_source~release.

    CLEAR: messages, is_error.

    zabaputil_cl_bus_factory=>mm_preq( )->release( EXPORTING iv_banfn    = zabaputil_cl_util_util_context=>conv_alpha_in( requisition )
                                                             iv_bnfpo    = zabaputil_cl_util_util_context=>conv_alpha_in( iv_value  = item
                                                                                                                          iv_length = 5 )
                                                             iv_rel_code = code
                                                             iv_commit   = abap_true
                                                   IMPORTING ev_is_error = is_error
                                                             et_bapiret  = DATA(lt_bapiret) ).
    messages = CORRESPONDING #( zabaputil_cl_util_util_context=>ui5_get_msg_t( lt_bapiret ) ).

  ENDMETHOD.

  METHOD zcerp_if_mm_preq_source~requisition_change.

    DATA lt_item  TYPE ty_t_req_item.
    DATA lt_itemx TYPE ty_t_req_itemx.

    CLEAR: messages, is_error.

    DATA(lv_item) = CONV ty_s_req_item-preq_item( zabaputil_cl_util_util_context=>conv_alpha_in(
                                                      iv_value  = requisition-item
                                                      iv_length = 5 ) ).
    " the price is per one unit; the external format of the date follows on a
    " system the settings of the user
    lt_item = VALUE #( ( preq_item  = lv_item
                         quantity   = requisition-quantity
                         preq_price = requisition-price
                         price_unit = 1
                         deliv_date = zabaputil_cl_util_util_context=>conv_date_to_string( val    = requisition-delivery
                                                                                           format = `DD.MM.YYYY` )
                         fixed_vend = COND #( WHEN requisition-vendor IS NOT INITIAL
                                              THEN zabaputil_cl_util_util_context=>conv_alpha_in( requisition-vendor ) ) ) ).
    lt_itemx = VALUE #( ( preq_item  = lv_item
                          preq_itemx = abap_true
                          quantity   = abap_true
                          preq_price = abap_true
                          price_unit = abap_true
                          deliv_date = abap_true
                          fixed_vend = abap_true ) ).

    zabaputil_cl_bus_factory=>mm_preq( )->change(
        EXPORTING iv_banfn    = zabaputil_cl_util_util_context=>conv_alpha_in( requisition-requisition )
                  it_item     = lt_item
                  it_itemx    = lt_itemx
                  iv_commit   = abap_true
        IMPORTING ev_is_error = is_error
                  et_bapiret  = DATA(lt_bapiret) ).
    messages = CORRESPONDING #( zabaputil_cl_util_util_context=>ui5_get_msg_t( lt_bapiret ) ).

  ENDMETHOD.

  METHOD zcerp_if_mm_preq_source~release_reset.

    CLEAR: messages, is_error.

    zabaputil_cl_bus_factory=>mm_preq( )->reset_release(
        EXPORTING iv_banfn    = zabaputil_cl_util_util_context=>conv_alpha_in( requisition )
                  iv_bnfpo    = zabaputil_cl_util_util_context=>conv_alpha_in( iv_value  = item
                                                                               iv_length = 5 )
                  iv_rel_code = code
                  iv_commit   = abap_true
        IMPORTING ev_is_error = is_error
                  et_bapiret  = DATA(lt_bapiret) ).
    messages = CORRESPONDING #( zabaputil_cl_util_util_context=>ui5_get_msg_t( lt_bapiret ) ).

  ENDMETHOD.

  METHOD zcerp_if_mm_preq_source~order_create.

    DATA lt_item      TYPE ty_t_item.
    DATA lt_itemx     TYPE ty_t_itemx.
    DATA lt_schedule  TYPE ty_t_schedule.
    DATA lt_schedulex TYPE ty_t_schedulex.
    DATA lv_ebeln     TYPE string.

    CLEAR: order, messages, is_error.

    IF items IS INITIAL.
      INSERT VALUE #( type = `Error` text = `No item selected.` ) INTO TABLE messages.
      is_error = abap_true.
      RETURN.
    ENDIF.

    DATA(ls_first) = items[ 1 ].
    LOOP AT items INTO DATA(ls_order_item).
      DATA(lv_po_item) = CONV ty_s_item-po_item( sy-tabix * 10 ).
      INSERT VALUE #( po_item    = lv_po_item
                      material   = ls_order_item-material
                      short_text = ls_order_item-text
                      plant      = ls_order_item-plant
                      stge_loc   = ls_order_item-stge_loc
                      quantity   = ls_order_item-quantity
                      po_unit    = ls_order_item-unit
                      net_price  = ls_order_item-price
                      price_unit = 1
                      preq_no    = zabaputil_cl_util_util_context=>conv_alpha_in( ls_order_item-requisition )
                      preq_item  = ls_order_item-item ) INTO TABLE lt_item.
      INSERT VALUE #( po_item    = lv_po_item
                      po_itemx   = abap_true
                      material   = abap_true
                      short_text = abap_true
                      plant      = abap_true
                      stge_loc   = abap_true
                      quantity   = abap_true
                      po_unit    = abap_true
                      net_price  = abap_true
                      price_unit = abap_true
                      preq_no    = abap_true
                      preq_item  = abap_true ) INTO TABLE lt_itemx.
      IF ls_order_item-delivery IS NOT INITIAL.
        " the external format of the date - on a system it follows the settings of the user
        INSERT VALUE #( po_item       = lv_po_item
                        sched_line    = '0001'
                        delivery_date = zabaputil_cl_util_util_context=>conv_date_to_string( val    = ls_order_item-delivery
                                                                                             format = `DD.MM.YYYY` )
                        quantity      = ls_order_item-quantity ) INTO TABLE lt_schedule.
        INSERT VALUE #( po_item       = lv_po_item
                        sched_line    = '0001'
                        po_itemx      = abap_true
                        sched_linex   = abap_true
                        delivery_date = abap_true
                        quantity      = abap_true ) INTO TABLE lt_schedulex.
      ENDIF.
    ENDLOOP.

    zabaputil_cl_bus_factory=>mm_po( )->create(
        EXPORTING is_header    = VALUE ty_s_header( comp_code = ``
                                                    doc_type  = `NB`
                                                    vendor    = zabaputil_cl_util_util_context=>conv_alpha_in( vendor )
                                                    purch_org = ls_first-purch_org
                                                    pur_group = ls_first-purch_group )
                  is_headerx   = VALUE ty_s_header( doc_type  = abap_true
                                                    vendor    = abap_true
                                                    purch_org = abap_true
                                                    pur_group = abap_true )
                  it_item      = lt_item
                  it_itemx     = lt_itemx
                  it_schedule  = lt_schedule
                  it_schedulex = lt_schedulex
                  iv_commit    = abap_true
        IMPORTING ev_ebeln     = lv_ebeln
                  ev_is_error  = is_error
                  et_bapiret   = DATA(lt_bapiret) ).
    messages = CORRESPONDING #( zabaputil_cl_util_util_context=>ui5_get_msg_t( lt_bapiret ) ).
    IF is_error = abap_false.
      order = zabaputil_cl_util_util_context=>conv_alpha_out( lv_ebeln ).
    ENDIF.

  ENDMETHOD.

ENDCLASS.
