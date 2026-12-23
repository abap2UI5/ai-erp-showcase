"! <p class="shorttext synchronized" lang="en">Create service orders - from business-api</p>
"!
"! Reads sales orders through business-api zabaputil_if_bus_sd_order
"! (read_list, read_items_list) with the names of their customers (ca_partner), the
"! service orders of a sales order through zabaputil_if_bus_pm_order
"! (read_list by KDAUF, read), equipments through zabaputil_if_bus_pm_equi
"! =>read. Creates and changes the service orders with
"! zabaputil_if_bus_pm_order=>maintain (HEADER CREATE or CHANGE, then
"! SAVE), as BAPI_ALM_ORDER_MAINTAIN takes them. Without a system
"! (source=demo, and the unit tests) the same calls are answered by the
"! mock of business-api.
CLASS zcerp_cl_pm_srv_source_live DEFINITION
  PUBLIC
  FINAL
  CREATE PUBLIC.

  PUBLIC SECTION.
    INTERFACES zcerp_if_pm_srv_source.

    "! The order type of a service order
    CONSTANTS c_order_type TYPE string VALUE `SM01`.
    "! At most that many sales orders in the list
    CONSTANTS c_max_rows TYPE i VALUE 200.

  PROTECTED SECTION.
  PRIVATE SECTION.

    " a row of BAPI_ALM_ORDER_METHOD
    TYPES:
      BEGIN OF ty_s_method,
        refnumber  TYPE n LENGTH 6,
        objecttype TYPE c LENGTH 15,
        method     TYPE c LENGTH 32,
        objectkey  TYPE c LENGTH 90,
      END OF ty_s_method.
    TYPES ty_t_method TYPE STANDARD TABLE OF ty_s_method WITH EMPTY KEY.

    " rows of BAPI_ALM_ORDER_HEADERS_I - the fields are named alike
    TYPES ty_t_header TYPE STANDARD TABLE OF zabaputil_if_bus_pm_order=>ty_s_order_header WITH EMPTY KEY.

    " the fields of BAPI_ALM_ORDER_HEADERS_UP the app changes
    TYPES:
      BEGIN OF ty_s_header_up,
        orderid     TYPE c LENGTH 12,
        short_text  TYPE c LENGTH 1,
        equipment   TYPE c LENGTH 1,
        start_date  TYPE c LENGTH 1,
        finish_date TYPE c LENGTH 1,
      END OF ty_s_header_up.
    TYPES ty_t_header_up TYPE STANDARD TABLE OF ty_s_header_up WITH EMPTY KEY.

    "! An equipment that is typed must exist - the order would take it
    "! without the check in the mock
    "! @parameter result | the message when it does not exist - initial: fine
    METHODS equipment_check
      IMPORTING
        number        TYPE string
      RETURNING
        VALUE(result) TYPE string_table.

ENDCLASS.


CLASS zcerp_cl_pm_srv_source_live IMPLEMENTATION.

  METHOD zcerp_if_pm_srv_source~orders_read.

    DATA lt_audat TYPE zabaputil_cl_util_util_context=>ty_t_range.
    DATA lt_cust  TYPE zabaputil_cl_util_util_context=>ty_t_range.
    DATA lv_error TYPE abap_bool.

    CLEAR: orders, messages.

    INSERT VALUE #( sign   = `I`
                    option = `GE`
                    low    = from ) INTO TABLE lt_audat.
    zabaputil_cl_bus_factory=>sd_order( )->read_list( EXPORTING it_audat    = lt_audat
                                                                " orders only - not the quotations, contracts ... of VBAK
                                                                it_selopt   = VALUE #( ( name    = `VBTYP`
                                                                                         t_range = VALUE #( ( sign = `I` option = `EQ` low = `C` ) ) ) )
                                                                iv_max_rows = c_max_rows
                                                      IMPORTING et_vbak     = DATA(lt_vbak)
                                                                ev_is_error = lv_error
                                                                et_bapiret  = DATA(lt_bapiret) ).
    IF lv_error = abap_true.
      messages = zabaputil_cl_util_util_context=>msg_get_texts( lt_bapiret ).
      RETURN.
    ENDIF.

    SORT lt_vbak BY audat DESCENDING vbeln DESCENDING.
    LOOP AT lt_vbak INTO DATA(ls_vbak).
      INSERT VALUE #( order      = zabaputil_cl_util_util_context=>conv_alpha_out( ls_vbak-vbeln )
                      order_type = ls_vbak-auart
                      date       = ls_vbak-audat
                      customer   = zabaputil_cl_util_util_context=>conv_alpha_out( ls_vbak-kunnr )
                      reference  = condense( ls_vbak-bstnk )
                      net_value  = ls_vbak-netwr
                      currency   = ls_vbak-waerk ) INTO TABLE orders.
      IF NOT line_exists( lt_cust[ low = ls_vbak-kunnr ] ).
        INSERT VALUE #( sign   = `I`
                        option = `EQ`
                        low    = ls_vbak-kunnr ) INTO TABLE lt_cust.
      ENDIF.
    ENDLOOP.

    IF lt_cust IS INITIAL.
      RETURN.
    ENDIF.
    zabaputil_cl_bus_factory=>ca_partner( )->read_customers_list( EXPORTING it_kunnr = lt_cust
                                                                  IMPORTING et_kna1  = DATA(lt_kna1) ).
    LOOP AT orders ASSIGNING FIELD-SYMBOL(<ls_order>).
      DATA(lv_kunnr) = zabaputil_cl_util_util_context=>conv_alpha_in( iv_value  = <ls_order>-customer
                                                                      iv_length = 10 ).
      LOOP AT lt_kna1 INTO DATA(ls_kna1) WHERE kunnr = lv_kunnr.
        <ls_order>-customer_name = ls_kna1-name1.
        EXIT.
      ENDLOOP.
    ENDLOOP.

  ENDMETHOD.

  METHOD zcerp_if_pm_srv_source~order_read.

    DATA lv_error TYPE abap_bool.

    CLEAR: header, items, messages.

    DATA(lv_number) = condense( order ).
    IF lv_number IS INITIAL.
      INSERT `Please enter a sales order.` INTO TABLE messages.
      RETURN.
    ENDIF.
    DATA(lv_vbeln) = zabaputil_cl_util_util_context=>conv_alpha_in( iv_value  = lv_number
                                                                    iv_length = 10 ).
    DATA(lt_vbeln) = VALUE zabaputil_cl_util_util_context=>ty_t_range( ( sign = `I` option = `EQ` low = lv_vbeln ) ).
    zabaputil_cl_bus_factory=>sd_order( )->read_list( EXPORTING it_vbeln    = lt_vbeln
                                                      IMPORTING et_vbak     = DATA(lt_vbak)
                                                                ev_is_error = lv_error
                                                                et_bapiret  = DATA(lt_bapiret) ).
    DATA(ls_vbak) = VALUE #( lt_vbak[ 1 ] OPTIONAL ).
    IF lv_error = abap_true OR ls_vbak IS INITIAL.
      messages = zabaputil_cl_util_util_context=>msg_get_texts( lt_bapiret ).
      IF messages IS INITIAL.
        INSERT |Sales order { lv_number } does not exist.| INTO TABLE messages.
      ENDIF.
      RETURN.
    ENDIF.
    zabaputil_cl_bus_factory=>sd_order( )->read_items_list( EXPORTING it_vbeln    = lt_vbeln
                                                            IMPORTING et_vbap     = DATA(lt_vbap)
                                                                      ev_is_error = lv_error
                                                                      et_bapiret  = lt_bapiret ).
    IF lv_error = abap_true.
      messages = zabaputil_cl_util_util_context=>msg_get_texts( lt_bapiret ).
      RETURN.
    ENDIF.

    header = VALUE #( order      = zabaputil_cl_util_util_context=>conv_alpha_out( ls_vbak-vbeln )
                      order_type = ls_vbak-auart
                      date       = ls_vbak-audat
                      customer   = zabaputil_cl_util_util_context=>conv_alpha_out( ls_vbak-kunnr )
                      reference  = condense( ls_vbak-bstnk )
                      net_value  = ls_vbak-netwr
                      currency   = ls_vbak-waerk ).
    zabaputil_cl_bus_factory=>ca_partner( )->read_customers_list(
      EXPORTING it_kunnr = VALUE zabaputil_cl_util_util_context=>ty_t_range( ( sign = `I` option = `EQ` low = ls_vbak-kunnr ) )
      IMPORTING et_kna1  = DATA(lt_kna1) ).
    header-customer_name = VALUE #( lt_kna1[ 1 ]-name1 OPTIONAL ).

    SORT lt_vbap BY posnr.
    LOOP AT lt_vbap INTO DATA(ls_vbap).
      INSERT VALUE #( item     = zabaputil_cl_util_util_context=>conv_alpha_out( CONV string( ls_vbap-posnr ) )
                      material = condense( ls_vbap-matnr )
                      text     = condense( ls_vbap-arktx )
                      quantity = ls_vbap-kwmeng
                      unit     = condense( ls_vbap-vrkme )
                      category = condense( ls_vbap-pstyv )
                      plant    = condense( ls_vbap-werks ) ) INTO TABLE items.
    ENDLOOP.

  ENDMETHOD.

  METHOD zcerp_if_pm_srv_source~services_read.

    DATA lv_error TYPE abap_bool.

    CLEAR: services, messages.

    DATA(lv_vbeln) = zabaputil_cl_util_util_context=>conv_alpha_in( iv_value  = condense( order )
                                                                    iv_length = 10 ).
    zabaputil_cl_bus_factory=>pm_order( )->read_list(
      EXPORTING it_selopt  = VALUE #( ( name    = `KDAUF`
                                        t_range = VALUE #( ( sign = `I` option = `EQ` low = lv_vbeln ) ) ) )
      IMPORTING et_aufk    = DATA(lt_aufk)
                ev_is_error = lv_error
                et_bapiret  = DATA(lt_bapiret) ).
    IF lv_error = abap_true.
      messages = zabaputil_cl_util_util_context=>msg_get_texts( lt_bapiret ).
      RETURN.
    ENDIF.

    SORT lt_aufk BY kdpos aufnr.
    LOOP AT lt_aufk INTO DATA(ls_aufk).
      " the header has what AUFK has not: the equipment, the dates, the status
      zabaputil_cl_bus_factory=>pm_order( )->read( EXPORTING iv_aufnr    = ls_aufk-aufnr
                                                   IMPORTING es_header   = DATA(ls_header)
                                                             ev_is_error = lv_error
                                                             et_bapiret  = lt_bapiret ).
      IF lv_error = abap_true.
        INSERT LINES OF zabaputil_cl_util_util_context=>msg_get_texts( lt_bapiret ) INTO TABLE messages.
        CONTINUE.
      ENDIF.
      INSERT VALUE #( service    = zabaputil_cl_util_util_context=>conv_alpha_out( ls_aufk-aufnr )
                      item       = zabaputil_cl_util_util_context=>conv_alpha_out( CONV string( ls_aufk-kdpos ) )
                      order_type = ls_aufk-auart
                      text       = condense( ls_header-short_text )
                      equipment  = zabaputil_cl_util_util_context=>conv_alpha_out( ls_header-equipment )
                      start      = ls_header-start_date
                      finish     = ls_header-finish_date
                      status     = condense( ls_header-sys_status ) ) INTO TABLE services.
    ENDLOOP.

  ENDMETHOD.

  METHOD zcerp_if_pm_srv_source~equipment_read.

    DATA lv_error TYPE abap_bool.

    CLEAR: equipment, messages.

    DATA(lv_number) = to_upper( condense( number ) ).
    IF lv_number IS INITIAL.
      INSERT `Please enter an equipment.` INTO TABLE messages.
      RETURN.
    ENDIF.
    DATA(lv_equnr) = zabaputil_cl_util_util_context=>conv_alpha_in( iv_value  = lv_number
                                                                    iv_length = 18 ).
    zabaputil_cl_bus_factory=>pm_equi( )->read( EXPORTING iv_equnr    = lv_equnr
                                                IMPORTING es_general  = DATA(ls_general)
                                                          es_specific = DATA(ls_specific)
                                                          ev_is_error = lv_error
                                                          et_bapiret  = DATA(lt_bapiret) ).
    IF lv_error = abap_true.
      messages = zabaputil_cl_util_util_context=>msg_get_texts( lt_bapiret ).
      IF messages IS INITIAL.
        INSERT |Equipment { lv_number } does not exist.| INTO TABLE messages.
      ENDIF.
      RETURN.
    ENDIF.

    equipment = VALUE #( equipment = zabaputil_cl_util_util_context=>conv_alpha_out( lv_equnr )
                         text      = ls_general-descript
                         funct_loc = ls_specific-read_floc ).

  ENDMETHOD.

  METHOD zcerp_if_pm_srv_source~service_create.

    CLEAR: service, is_error, messages.

    IF new-equipment IS NOT INITIAL.
      messages = equipment_check( new-equipment ).
      IF messages IS NOT INITIAL.
        is_error = abap_true.
        RETURN.
      ENDIF.
    ENDIF.

    DATA(lv_temp) = `%00000000001`.
    DATA(ls_header) = VALUE zabaputil_if_bus_pm_order=>ty_s_order_header(
        orderid     = lv_temp
        order_type  = c_order_type
        planplant   = new-plant
        plant       = new-plant
        short_text  = new-text
        equipment   = COND #( WHEN new-equipment IS NOT INITIAL
                              THEN zabaputil_cl_util_util_context=>conv_alpha_in( iv_value  = new-equipment
                                                                                  iv_length = 18 ) )
        start_date  = new-start
        finish_date = new-finish
        sales_ord   = zabaputil_cl_util_util_context=>conv_alpha_in( iv_value  = condense( order )
                                                                     iv_length = 10 )
        s_ord_item  = new-item ).
    zabaputil_cl_bus_factory=>pm_order( )->maintain(
      EXPORTING it_methods  = VALUE ty_t_method( ( refnumber = 1 objecttype = `HEADER` method = `CREATE` objectkey = lv_temp )
                                                 ( method = `SAVE` ) )
                it_header   = VALUE ty_t_header( ( ls_header ) )
                iv_commit   = abap_true
      IMPORTING et_numbers  = DATA(lt_number)
                ev_is_error = is_error
                et_bapiret  = DATA(lt_bapiret) ).
    messages = zabaputil_cl_util_util_context=>msg_get_texts( lt_bapiret ).
    IF is_error = abap_false.
      service = zabaputil_cl_util_util_context=>conv_alpha_out( CONV string( VALUE #( lt_number[ 1 ]-aufnr_new OPTIONAL ) ) ).
    ENDIF.

  ENDMETHOD.

  METHOD zcerp_if_pm_srv_source~service_change.

    CLEAR: is_error, messages.

    IF changed-equipment IS NOT INITIAL.
      messages = equipment_check( changed-equipment ).
      IF messages IS NOT INITIAL.
        is_error = abap_true.
        RETURN.
      ENDIF.
    ENDIF.

    DATA(lv_aufnr) = CONV string( zabaputil_cl_util_util_context=>conv_alpha_in( iv_value  = condense( changed-service )
                                                                                 iv_length = 12 ) ).
    zabaputil_cl_bus_factory=>pm_order( )->maintain(
      EXPORTING it_methods   = VALUE ty_t_method( ( refnumber = 1 objecttype = `HEADER` method = `CHANGE` objectkey = lv_aufnr )
                                                  ( method = `SAVE` ) )
                it_header    = VALUE ty_t_header(
                                   ( orderid     = lv_aufnr
                                     short_text  = changed-text
                                     equipment   = COND #( WHEN changed-equipment IS NOT INITIAL
                                                           THEN zabaputil_cl_util_util_context=>conv_alpha_in( iv_value  = changed-equipment
                                                                                                               iv_length = 18 ) )
                                     start_date  = changed-start
                                     finish_date = changed-finish ) )
                it_header_up = VALUE ty_t_header_up( ( orderid     = lv_aufnr
                                                       short_text  = abap_true
                                                       equipment   = abap_true
                                                       start_date  = abap_true
                                                       finish_date = abap_true ) )
                iv_commit    = abap_true
      IMPORTING ev_is_error  = is_error
                et_bapiret   = DATA(lt_bapiret) ).
    messages = zabaputil_cl_util_util_context=>msg_get_texts( lt_bapiret ).

  ENDMETHOD.

  METHOD equipment_check.

    zcerp_if_pm_srv_source~equipment_read( EXPORTING number    = number
                                           IMPORTING equipment = DATA(ls_equipment)
                                                     messages  = result ).
    IF ls_equipment IS NOT INITIAL.
      CLEAR result.
    ENDIF.

  ENDMETHOD.

ENDCLASS.
