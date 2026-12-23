"! <p class="shorttext synchronized" lang="en">Copy a purchase order - live source</p>
"!
"! Reads and posts through business-api: the standard purchase orders
"! (zabaputil_if_bus_mm_po=>read_list, document category F) with their
"! items (read_items_list), one order (read) with the dates of its schedule
"! lines (read_schedule_list), the vendors
"! (zabaputil_if_bus_ca_partner=>read_vendors_list); the new order with
"! zabaputil_if_bus_mm_po=>create.
"! Not confirmed on a system.
CLASS zcerp_cl_mm_copy_source_live DEFINITION
  PUBLIC
  FINAL
  CREATE PUBLIC.

  PUBLIC SECTION.
    INTERFACES zcerp_if_mm_copy_source.

    "! At most that many orders, items and vendors are read
    CONSTANTS c_max_rows TYPE i VALUE 5000.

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
      END OF ty_s_header,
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
      END OF ty_s_item,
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
      END OF ty_s_itemx,
      BEGIN OF ty_s_schedule,
        po_item       TYPE n LENGTH 5,
        sched_line    TYPE n LENGTH 4,
        delivery_date TYPE c LENGTH 10,
        quantity      TYPE p LENGTH 13 DECIMALS 3,
      END OF ty_s_schedule,
      BEGIN OF ty_s_schedulex,
        po_item       TYPE n LENGTH 5,
        sched_line    TYPE n LENGTH 4,
        po_itemx      TYPE c LENGTH 1,
        sched_linex   TYPE c LENGTH 1,
        delivery_date TYPE c LENGTH 1,
        quantity      TYPE c LENGTH 1,
      END OF ty_s_schedulex.
    TYPES ty_t_item TYPE STANDARD TABLE OF ty_s_item WITH EMPTY KEY.
    TYPES ty_t_itemx TYPE STANDARD TABLE OF ty_s_itemx WITH EMPTY KEY.
    TYPES ty_t_schedule TYPE STANDARD TABLE OF ty_s_schedule WITH EMPTY KEY.
    TYPES ty_t_schedulex TYPE STANDARD TABLE OF ty_s_schedulex WITH EMPTY KEY.
ENDCLASS.


CLASS zcerp_cl_mm_copy_source_live IMPLEMENTATION.

  METHOD zcerp_if_mm_copy_source~orders_read.

    DATA lt_lifnr TYPE zabaputil_cl_util_util_context=>ty_t_range.
    DATA lt_ebeln TYPE zabaputil_cl_util_util_context=>ty_t_range.

    CLEAR: orders, messages.

    " the vendors with their leading zeros - a pattern as it is
    DATA(lo_po) = zabaputil_cl_bus_factory=>mm_po( ).
    lo_po->read_list( EXPORTING it_lifnr    = zabaputil_cl_util_util_context=>range_alpha_in( vendor )
                                it_selopt   = VALUE #( ( name    = `BSTYP`
                                                         t_range = VALUE #( ( sign = `I` option = `EQ` low = `F` ) ) ) )
                                iv_max_rows = c_max_rows
                      IMPORTING et_ekko     = DATA(lt_ekko)
                                ev_is_error = DATA(lv_error)
                                et_bapiret  = DATA(lt_bapiret) ).
    IF lv_error = abap_true.
      messages = zabaputil_cl_util_util_context=>msg_get_texts( lt_bapiret ).
      RETURN.
    ENDIF.
    DELETE lt_ekko WHERE bstyp <> 'F' OR loekz IS NOT INITIAL.
    IF lt_ekko IS INITIAL.
      RETURN.
    ENDIF.

    LOOP AT lt_ekko INTO DATA(ls_ekko).
      INSERT VALUE #( sign = `I` option = `EQ` low = ls_ekko-ebeln ) INTO TABLE lt_ebeln.
      IF NOT line_exists( lt_lifnr[ low = ls_ekko-lifnr ] ).
        INSERT VALUE #( sign = `I` option = `EQ` low = ls_ekko-lifnr ) INTO TABLE lt_lifnr.
      ENDIF.
    ENDLOOP.
    lo_po->read_items_list( EXPORTING it_ebeln    = lt_ebeln
                                      iv_max_rows = c_max_rows
                            IMPORTING et_ekpo     = DATA(lt_ekpo)
                                      ev_is_error = lv_error
                                      et_bapiret  = lt_bapiret ).
    IF lv_error = abap_false.
      zabaputil_cl_bus_factory=>ca_partner( )->read_vendors_list( EXPORTING it_lifnr    = lt_lifnr
                                                                  IMPORTING et_lfa1     = DATA(lt_lfa1)
                                                                            ev_is_error = lv_error
                                                                            et_bapiret  = lt_bapiret ).
    ENDIF.
    IF lv_error = abap_true.
      messages = zabaputil_cl_util_util_context=>msg_get_texts( lt_bapiret ).
      RETURN.
    ENDIF.

    LOOP AT lt_ekko INTO ls_ekko.
      DATA(ls_order) = VALUE zcerp_if_mm_copy_source=>ty_s_order(
          order       = zabaputil_cl_util_util_context=>conv_alpha_out( ls_ekko-ebeln )
          order_date  = ls_ekko-bedat
          vendor      = zabaputil_cl_util_util_context=>conv_alpha_out( ls_ekko-lifnr )
          vendor_name = condense( VALUE #( lt_lfa1[ lifnr = ls_ekko-lifnr ]-name1 OPTIONAL ) )
          currency    = condense( ls_ekko-waers ) ).
      LOOP AT lt_ekpo INTO DATA(ls_ekpo) WHERE ebeln = ls_ekko-ebeln AND loekz IS INITIAL.
        ls_order-items = ls_order-items + 1.
        ls_order-value = ls_order-value + ls_ekpo-netwr.
      ENDLOOP.
      INSERT ls_order INTO TABLE orders.
    ENDLOOP.
    SORT orders BY order_date DESCENDING order DESCENDING.

  ENDMETHOD.

  METHOD zcerp_if_mm_copy_source~order_read.

    CLEAR: header, items, messages.

    DATA(lv_ebeln) = zabaputil_cl_util_util_context=>conv_alpha_in( order ).
    DATA(lo_po) = zabaputil_cl_bus_factory=>mm_po( ).
    lo_po->read( EXPORTING iv_ebeln    = lv_ebeln
                 IMPORTING es_header   = DATA(ls_header)
                           et_item     = DATA(lt_item)
                           ev_is_error = DATA(lv_error)
                           et_bapiret  = DATA(lt_bapiret) ).
    IF lv_error = abap_false.
      lo_po->read_schedule_list( EXPORTING it_ebeln    = VALUE zabaputil_cl_util_util_context=>ty_t_range(
                                                             ( sign = `I` option = `EQ` low = lv_ebeln ) )
                                           iv_max_rows = c_max_rows
                                 IMPORTING et_eket     = DATA(lt_eket)
                                           ev_is_error = lv_error
                                           et_bapiret  = lt_bapiret ).
    ENDIF.
    IF lv_error = abap_true.
      messages = zabaputil_cl_util_util_context=>msg_get_texts( lt_bapiret ).
      RETURN.
    ENDIF.
    SORT lt_eket BY ebelp etenr.

    header = VALUE #( order       = zabaputil_cl_util_util_context=>conv_alpha_out( ls_header-po_number )
                      order_date  = ls_header-doc_date
                      vendor      = zabaputil_cl_util_util_context=>conv_alpha_out( ls_header-vendor )
                      doc_type    = condense( ls_header-doc_type )
                      comp_code   = condense( ls_header-comp_code )
                      purch_org   = condense( ls_header-purch_org )
                      purch_group = condense( ls_header-pur_group )
                      currency    = condense( ls_header-currency ) ).

    LOOP AT lt_item INTO DATA(ls_item) WHERE delete_ind IS INITIAL.
      DATA(ls_eket) = VALUE #( lt_eket[ ebelp = ls_item-po_item ] OPTIONAL ).
      INSERT VALUE #( item     = zabaputil_cl_util_util_context=>conv_alpha_out( ls_item-po_item )
                      material = condense( ls_item-material )
                      text     = condense( ls_item-short_text )
                      quantity = ls_item-quantity
                      unit     = condense( ls_item-po_unit )
                      price    = COND #( WHEN ls_item-price_unit > 1 THEN ls_item-net_price / ls_item-price_unit
                                         ELSE ls_item-net_price )
                      delivery = ls_eket-eindt
                      plant    = condense( ls_item-plant )
                      stge_loc = condense( ls_item-stge_loc ) ) INTO TABLE items.
    ENDLOOP.

  ENDMETHOD.

  METHOD zcerp_if_mm_copy_source~vendors_read.

    CLEAR: vendors, messages.

    zabaputil_cl_bus_factory=>ca_partner( )->read_vendors_list( EXPORTING iv_max_rows = c_max_rows
                                                                IMPORTING et_lfa1     = DATA(lt_lfa1)
                                                                          ev_is_error = DATA(lv_error)
                                                                          et_bapiret  = DATA(lt_bapiret) ).
    IF lv_error = abap_true.
      messages = zabaputil_cl_util_util_context=>msg_get_texts( lt_bapiret ).
      RETURN.
    ENDIF.
    LOOP AT lt_lfa1 INTO DATA(ls_lfa1) WHERE loevm IS INITIAL AND sperr IS INITIAL.
      INSERT VALUE #( vendor = zabaputil_cl_util_util_context=>conv_alpha_out( ls_lfa1-lifnr )
                      name   = condense( ls_lfa1-name1 )
                      city   = condense( ls_lfa1-ort01 ) ) INTO TABLE vendors.
    ENDLOOP.
    SORT vendors BY name.

  ENDMETHOD.

  METHOD zcerp_if_mm_copy_source~order_create.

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

    LOOP AT items INTO DATA(ls_copy).
      DATA(lv_po_item) = CONV ty_s_item-po_item( sy-tabix * 10 ).
      INSERT VALUE #( po_item    = lv_po_item
                      material   = ls_copy-material
                      short_text = ls_copy-text
                      plant      = ls_copy-plant
                      stge_loc   = ls_copy-stge_loc
                      quantity   = ls_copy-quantity
                      po_unit    = ls_copy-unit
                      net_price  = ls_copy-price
                      price_unit = 1 ) INTO TABLE lt_item.
      INSERT VALUE #( po_item    = lv_po_item
                      po_itemx   = abap_true
                      material   = abap_true
                      short_text = abap_true
                      plant      = abap_true
                      stge_loc   = abap_true
                      quantity   = abap_true
                      po_unit    = abap_true
                      net_price  = abap_true
                      price_unit = abap_true ) INTO TABLE lt_itemx.
      IF ls_copy-delivery IS NOT INITIAL.
        " the external format of the date - on a system it follows the settings of the user
        INSERT VALUE #( po_item       = lv_po_item
                        sched_line    = '0001'
                        delivery_date = zabaputil_cl_util_util_context=>conv_date_to_string( val    = ls_copy-delivery
                                                                                             format = `DD.MM.YYYY` )
                        quantity      = ls_copy-quantity ) INTO TABLE lt_schedule.
        INSERT VALUE #( po_item       = lv_po_item
                        sched_line    = '0001'
                        po_itemx      = abap_true
                        sched_linex   = abap_true
                        delivery_date = abap_true
                        quantity      = abap_true ) INTO TABLE lt_schedulex.
      ENDIF.
    ENDLOOP.

    zabaputil_cl_bus_factory=>mm_po( )->create(
        EXPORTING is_header    = VALUE ty_s_header( comp_code = header-comp_code
                                                    doc_type  = COND #( WHEN header-doc_type IS INITIAL THEN `NB`
                                                                        ELSE header-doc_type )
                                                    vendor    = zabaputil_cl_util_util_context=>conv_alpha_in( header-vendor )
                                                    purch_org = header-purch_org
                                                    pur_group = header-purch_group
                                                    currency  = header-currency )
                  is_headerx   = VALUE ty_s_header( comp_code = abap_true
                                                    doc_type  = abap_true
                                                    vendor    = abap_true
                                                    purch_org = abap_true
                                                    pur_group = abap_true
                                                    currency  = abap_true )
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
