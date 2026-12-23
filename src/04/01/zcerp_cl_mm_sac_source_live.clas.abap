"! <p class="shorttext synchronized" lang="en">Copy a scheduling agreement - live source</p>
"!
"! Reads and posts through business-api: the scheduling agreements
"! (zabaputil_if_bus_mm_po=>read_list, document category L), one agreement
"! (zabaputil_if_bus_mm_sa=>read), the vendors
"! (zabaputil_if_bus_ca_partner=>read_vendors_list); the new agreement with
"! zabaputil_if_bus_mm_sa=>create and its schedule lines with
"! maintain_schedule.
"! Not confirmed on a system.
CLASS zcerp_cl_mm_sac_source_live DEFINITION
  PUBLIC
  FINAL
  CREATE PUBLIC.

  PUBLIC SECTION.
    INTERFACES zcerp_if_mm_sac_source.

    "! At most that many agreements and vendors are read
    CONSTANTS c_max_rows TYPE i VALUE 5000.

  PROTECTED SECTION.
  PRIVATE SECTION.
    TYPES:
      BEGIN OF ty_s_header,
        comp_code  TYPE c LENGTH 4,
        doc_type   TYPE c LENGTH 4,
        vendor     TYPE c LENGTH 10,
        purch_org  TYPE c LENGTH 4,
        pur_group  TYPE c LENGTH 3,
        currency   TYPE c LENGTH 5,
        vper_start TYPE c LENGTH 10,
        vper_end   TYPE c LENGTH 10,
      END OF ty_s_header,
      BEGIN OF ty_s_headerx,
        comp_code  TYPE c LENGTH 1,
        doc_type   TYPE c LENGTH 1,
        vendor     TYPE c LENGTH 1,
        purch_org  TYPE c LENGTH 1,
        pur_group  TYPE c LENGTH 1,
        currency   TYPE c LENGTH 1,
        vper_start TYPE c LENGTH 1,
        vper_end   TYPE c LENGTH 1,
      END OF ty_s_headerx,
      BEGIN OF ty_s_item,
        item_no    TYPE n LENGTH 5,
        material   TYPE c LENGTH 40,
        short_text TYPE c LENGTH 40,
        plant      TYPE c LENGTH 4,
        stge_loc   TYPE c LENGTH 4,
        target_qty TYPE p LENGTH 13 DECIMALS 3,
        po_unit    TYPE c LENGTH 3,
        net_price  TYPE p LENGTH 12 DECIMALS 4,
        price_unit TYPE p LENGTH 3 DECIMALS 0,
      END OF ty_s_item,
      BEGIN OF ty_s_itemx,
        item_no    TYPE n LENGTH 5,
        item_nox   TYPE c LENGTH 1,
        material   TYPE c LENGTH 1,
        short_text TYPE c LENGTH 1,
        plant      TYPE c LENGTH 1,
        stge_loc   TYPE c LENGTH 1,
        target_qty TYPE c LENGTH 1,
        po_unit    TYPE c LENGTH 1,
        net_price  TYPE c LENGTH 1,
        price_unit TYPE c LENGTH 1,
      END OF ty_s_itemx,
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
    TYPES ty_t_item TYPE STANDARD TABLE OF ty_s_item WITH EMPTY KEY.
    TYPES ty_t_itemx TYPE STANDARD TABLE OF ty_s_itemx WITH EMPTY KEY.
    TYPES ty_t_schedule TYPE STANDARD TABLE OF ty_s_schedule WITH EMPTY KEY.
    TYPES ty_t_schedulex TYPE STANDARD TABLE OF ty_s_schedulex WITH EMPTY KEY.
ENDCLASS.


CLASS zcerp_cl_mm_sac_source_live IMPLEMENTATION.

  METHOD zcerp_if_mm_sac_source~agreements_read.

    DATA lt_lifnr TYPE zabaputil_cl_util_util_context=>ty_t_range.

    CLEAR: agreements, messages.

    " the vendors with their leading zeros - a pattern as it is
    zabaputil_cl_bus_factory=>mm_po( )->read_list(
      EXPORTING it_lifnr    = zabaputil_cl_util_util_context=>range_alpha_in( vendor )
                it_selopt   = VALUE #( ( name    = `BSTYP`
                                         t_range = VALUE #( ( sign = `I` option = `EQ` low = `L` ) ) ) )
                iv_max_rows = c_max_rows
      IMPORTING et_ekko     = DATA(lt_ekko)
                ev_is_error = DATA(lv_error)
                et_bapiret  = DATA(lt_bapiret) ).
    IF lv_error = abap_true.
      messages = zabaputil_cl_util_util_context=>msg_get_texts( lt_bapiret ).
      RETURN.
    ENDIF.
    DELETE lt_ekko WHERE bstyp <> 'L' OR loekz IS NOT INITIAL.
    IF lt_ekko IS INITIAL.
      RETURN.
    ENDIF.

    LOOP AT lt_ekko INTO DATA(ls_ekko).
      IF NOT line_exists( lt_lifnr[ low = ls_ekko-lifnr ] ).
        INSERT VALUE #( sign = `I` option = `EQ` low = ls_ekko-lifnr ) INTO TABLE lt_lifnr.
      ENDIF.
    ENDLOOP.
    zabaputil_cl_bus_factory=>ca_partner( )->read_vendors_list( EXPORTING it_lifnr    = lt_lifnr
                                                                IMPORTING et_lfa1     = DATA(lt_lfa1)
                                                                          ev_is_error = lv_error
                                                                          et_bapiret  = lt_bapiret ).
    IF lv_error = abap_true.
      messages = zabaputil_cl_util_util_context=>msg_get_texts( lt_bapiret ).
      RETURN.
    ENDIF.

    LOOP AT lt_ekko INTO ls_ekko.
      INSERT VALUE #( number      = zabaputil_cl_util_util_context=>conv_alpha_out( ls_ekko-ebeln )
                      vendor      = zabaputil_cl_util_util_context=>conv_alpha_out( ls_ekko-lifnr )
                      vendor_name = condense( VALUE #( lt_lfa1[ lifnr = ls_ekko-lifnr ]-name1 OPTIONAL ) )
                      valid_from  = ls_ekko-kdatb
                      valid_to    = ls_ekko-kdate
                      doc_type    = condense( ls_ekko-bsart )
                      currency    = condense( ls_ekko-waers ) ) INTO TABLE agreements.
    ENDLOOP.
    SORT agreements BY number DESCENDING.

  ENDMETHOD.

  METHOD zcerp_if_mm_sac_source~agreement_read.

    CLEAR: header, items, schedules, messages.

    zabaputil_cl_bus_factory=>mm_sa( )->read( EXPORTING iv_ebeln    = zabaputil_cl_util_util_context=>conv_alpha_in( number )
                                              IMPORTING es_header   = DATA(ls_header)
                                                        et_item     = DATA(lt_item)
                                                        et_schedule = DATA(lt_schedule)
                                                        ev_is_error = DATA(lv_error)
                                                        et_bapiret  = DATA(lt_bapiret) ).
    IF lv_error = abap_true.
      messages = zabaputil_cl_util_util_context=>msg_get_texts( lt_bapiret ).
      RETURN.
    ENDIF.

    header = VALUE #( number      = zabaputil_cl_util_util_context=>conv_alpha_out( ls_header-number )
                      vendor      = zabaputil_cl_util_util_context=>conv_alpha_out( ls_header-vendor )
                      doc_type    = condense( ls_header-doc_type )
                      comp_code   = condense( ls_header-comp_code )
                      purch_org   = condense( ls_header-purch_org )
                      purch_group = condense( ls_header-pur_group )
                      currency    = condense( ls_header-currency )
                      valid_from  = ls_header-vper_start
                      valid_to    = ls_header-vper_end ).

    LOOP AT lt_item INTO DATA(ls_item) WHERE delete_ind IS INITIAL.
      INSERT VALUE #( item       = zabaputil_cl_util_util_context=>conv_alpha_out( ls_item-item_no )
                      material   = condense( ls_item-material )
                      text       = condense( ls_item-short_text )
                      target_qty = ls_item-target_qty
                      unit       = condense( ls_item-po_unit )
                      price      = COND #( WHEN ls_item-price_unit > 1 THEN ls_item-net_price / ls_item-price_unit
                                           ELSE ls_item-net_price )
                      plant      = condense( ls_item-plant )
                      stge_loc   = condense( ls_item-stge_loc ) ) INTO TABLE items.
    ENDLOOP.

    LOOP AT lt_schedule INTO DATA(ls_schedule) WHERE delete_ind IS INITIAL.
      " the external format of the date - on a system it follows the settings of the user
      INSERT VALUE #( item       = zabaputil_cl_util_util_context=>conv_alpha_out( ls_schedule-item_no )
                      sched_line = zabaputil_cl_util_util_context=>conv_alpha_out( ls_schedule-sched_line )
                      delivery   = zabaputil_cl_util_util_context=>conv_string_to_date( val    = ls_schedule-delivery_date
                                                                                        format = `DD.MM.YYYY` )
                      quantity   = ls_schedule-quantity ) INTO TABLE schedules.
    ENDLOOP.

  ENDMETHOD.

  METHOD zcerp_if_mm_sac_source~vendors_read.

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

  METHOD zcerp_if_mm_sac_source~agreement_create.

    DATA lt_item      TYPE ty_t_item.
    DATA lt_itemx     TYPE ty_t_itemx.
    DATA lt_schedule  TYPE ty_t_schedule.
    DATA lt_schedulex TYPE ty_t_schedulex.
    DATA lv_ebeln     TYPE string.

    CLEAR: number, messages, is_error.

    IF items IS INITIAL.
      INSERT VALUE #( type = `Error` text = `No item selected.` ) INTO TABLE messages.
      is_error = abap_true.
      RETURN.
    ENDIF.

    LOOP AT items INTO DATA(ls_copy).
      DATA(lv_item) = CONV ty_s_item-item_no( zabaputil_cl_util_util_context=>conv_alpha_in( iv_value  = ls_copy-item
                                                                                             iv_length = 5 ) ).
      INSERT VALUE #( item_no    = lv_item
                      material   = ls_copy-material
                      short_text = ls_copy-text
                      plant      = ls_copy-plant
                      stge_loc   = ls_copy-stge_loc
                      target_qty = ls_copy-target_qty
                      po_unit    = ls_copy-unit
                      net_price  = ls_copy-price
                      price_unit = 1 ) INTO TABLE lt_item.
      INSERT VALUE #( item_no    = lv_item
                      item_nox   = abap_true
                      material   = abap_true
                      short_text = abap_true
                      plant      = abap_true
                      stge_loc   = abap_true
                      target_qty = abap_true
                      po_unit    = abap_true
                      net_price  = abap_true
                      price_unit = abap_true ) INTO TABLE lt_itemx.
    ENDLOOP.

    " the external format of the dates - on a system it follows the settings of the user
    DATA(lv_from) = zabaputil_cl_util_util_context=>conv_date_to_string( val    = header-valid_from
                                                                         format = `DD.MM.YYYY` ).
    DATA(lv_to) = zabaputil_cl_util_util_context=>conv_date_to_string( val    = header-valid_to
                                                                       format = `DD.MM.YYYY` ).
    DATA(lo_sa) = zabaputil_cl_bus_factory=>mm_sa( ).
    lo_sa->create( EXPORTING is_header   = VALUE ty_s_header( comp_code  = header-comp_code
                                                              doc_type   = COND #( WHEN header-doc_type IS INITIAL
                                                                                   THEN `LP`
                                                                                   ELSE header-doc_type )
                                                              vendor     = zabaputil_cl_util_util_context=>conv_alpha_in( header-vendor )
                                                              purch_org  = header-purch_org
                                                              pur_group  = header-purch_group
                                                              currency   = header-currency
                                                              vper_start = lv_from
                                                              vper_end   = lv_to )
                             is_headerx  = VALUE ty_s_headerx( comp_code  = abap_true
                                                               doc_type   = abap_true
                                                               vendor     = abap_true
                                                               purch_org  = abap_true
                                                               pur_group  = abap_true
                                                               currency   = abap_true
                                                               vper_start = abap_true
                                                               vper_end   = abap_true )
                             it_item     = lt_item
                             it_itemx    = lt_itemx
                             iv_commit   = abap_true
                   IMPORTING ev_ebeln    = lv_ebeln
                             ev_is_error = is_error
                             et_bapiret  = DATA(lt_bapiret) ).
    messages = CORRESPONDING #( zabaputil_cl_util_util_context=>ui5_get_msg_t( lt_bapiret ) ).
    IF is_error = abap_true.
      RETURN.
    ENDIF.
    number = zabaputil_cl_util_util_context=>conv_alpha_out( lv_ebeln ).

    " the schedule lines of the items taken over - new lines, numbered by the system
    LOOP AT schedules INTO DATA(ls_line).
      IF NOT line_exists( items[ item = ls_line-item ] ).
        CONTINUE.
      ENDIF.
      lv_item = zabaputil_cl_util_util_context=>conv_alpha_in( iv_value  = ls_line-item
                                                               iv_length = 5 ).
      INSERT VALUE #( item_no       = lv_item
                      delivery_date = zabaputil_cl_util_util_context=>conv_date_to_string( val    = ls_line-delivery
                                                                                           format = `DD.MM.YYYY` )
                      quantity      = ls_line-quantity ) INTO TABLE lt_schedule.
      INSERT VALUE #( item_no       = lv_item
                      item_nox      = abap_true
                      delivery_date = abap_true
                      quantity      = abap_true ) INTO TABLE lt_schedulex.
    ENDLOOP.
    IF lt_schedule IS INITIAL.
      RETURN.
    ENDIF.

    lo_sa->maintain_schedule( EXPORTING iv_ebeln     = lv_ebeln
                                        it_schedule  = lt_schedule
                                        it_schedulex = lt_schedulex
                                        iv_commit    = abap_true
                              IMPORTING ev_is_error  = DATA(lv_error)
                                        et_bapiret   = lt_bapiret ).
    IF lv_error = abap_true.
      " the agreement is there - the schedule lines are missing
      LOOP AT zabaputil_cl_util_util_context=>ui5_get_msg_t( lt_bapiret ) INTO DATA(ls_message).
        INSERT VALUE #( type = `Warning`
                        text = |Schedule lines: { ls_message-text }| ) INTO TABLE messages.
      ENDLOOP.
    ENDIF.

  ENDMETHOD.

ENDCLASS.
