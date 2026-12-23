"! The warehouse for the process "Repack", reached through business-api
"! only: zabaputil_if_bus_ewm_hu=>read_items for the stock items,
"! zabaputil_if_bus_ewm_stock=>read_product for the product number of an
"! item, zabaputil_if_bus_ewm_hu=>lock / unlock and
"! zabaputil_if_bus_ewm_hu=>repack_stock to move the stock.
"!
"! Product numbers are kept per product id in the instance - create it per
"! roundtrip. The rows come back in the public types of business-api
"! (zabaputil_if_bus_ewm_hu=>ty_s_huhdr, ty_t_huitm); a handling unit that
"! is not found is an initial header. Nothing of it has run on an ERP
"! system.
CLASS zcerp_cl_ewm_mob_rp_backend DEFINITION
  PUBLIC
  FINAL
  CREATE PUBLIC.

  PUBLIC SECTION.

    INTERFACES zcerp_if_ewm_mob_rp_backend.

  PROTECTED SECTION.
  PRIVATE SECTION.

    " the locks belong to the dialog and are released by unlock( ) - not
    " handed to the update task, so they hold until the process is done
    CONSTANTS c_lock_scope TYPE string VALUE `1`.

    TYPES:
      BEGIN OF ty_s_product,
        matid   TYPE zcerp_if_ewm_mob_rp_backend=>ty_guid,
        product TYPE string,
      END OF ty_s_product.
    TYPES ty_t_product TYPE SORTED TABLE OF ty_s_product WITH UNIQUE KEY matid.

    DATA mt_product TYPE ty_t_product.

    " the product number of a product id, kept in the instance
    METHODS product_get
      IMPORTING
        iv_matid      TYPE zcerp_if_ewm_mob_rp_backend=>ty_guid
      RETURNING
        VALUE(result) TYPE string.

ENDCLASS.


CLASS zcerp_cl_ewm_mob_rp_backend IMPLEMENTATION.

  METHOD zcerp_if_ewm_mob_rp_backend~read_items.

    DATA ls_header  TYPE zabaputil_if_bus_ewm_hu=>ty_s_huhdr.
    DATA lt_huitm   TYPE zabaputil_if_bus_ewm_hu=>ty_t_huitm.
    DATA lt_bapiret TYPE zabaputil_cl_util_util_context=>ty_t_bapiret.
    DATA ls_item    TYPE zcerp_if_ewm_mob_rp_backend=>ty_s_item.

    CLEAR: et_item, ev_is_error, et_message.

    IF iv_fresh = abap_true.
      " a failed reset only means the buffer may answer - the read goes on
      zabaputil_cl_bus_factory=>ewm_hu( )->refresh_buffer( IMPORTING et_bapiret = lt_bapiret ).
    ENDIF.

    zabaputil_cl_bus_factory=>ewm_hu( )->read_items( EXPORTING iv_lgnum    = iv_warehouse
                                                               iv_huident  = iv_hu
                                                     IMPORTING es_header   = ls_header
                                                               et_items    = lt_huitm
                                                               ev_is_error = ev_is_error
                                                               et_bapiret  = lt_bapiret ).
    et_message = zabaputil_cl_util_util_context=>msg_get_texts( lt_bapiret ).
    IF ev_is_error = abap_true.
      RETURN.
    ENDIF.
    IF ls_header IS INITIAL.
      ev_is_error = abap_true.
      INSERT |Handling unit { iv_hu } not found in warehouse { iv_warehouse }| INTO TABLE et_message.
      RETURN.
    ENDIF.

    LOOP AT lt_huitm INTO DATA(ls_huitm).

      " only the items of this handling unit, not of one packed into it
      IF ls_header-guid_hu IS NOT INITIAL AND ls_huitm-guid_parent <> ls_header-guid_hu.
        CONTINUE.
      ENDIF.
      IF ls_huitm-guid_stock IS INITIAL.
        CONTINUE.
      ENDIF.

      CLEAR ls_item.
      ls_item-guid_stock = ls_huitm-guid_stock.
      ls_item-product    = product_get( ls_huitm-matid ).
      ls_item-quantity   = ls_huitm-quan.
      ls_item-batch      = condense( ls_huitm-charg ).
      ls_item-unit       = condense( ls_huitm-meins ).
      INSERT ls_item INTO TABLE et_item.
    ENDLOOP.

  ENDMETHOD.

  METHOD zcerp_if_ewm_mob_rp_backend~lock.

    DATA lt_bapiret TYPE zabaputil_cl_util_util_context=>ty_t_bapiret.

    CLEAR: ev_is_error, et_message.

    zabaputil_cl_bus_factory=>ewm_hu( )->lock( EXPORTING iv_lgnum    = iv_warehouse
                                                         iv_huident  = iv_hu
                                                         iv_scope    = c_lock_scope
                                               IMPORTING ev_is_error = ev_is_error
                                                         et_bapiret  = lt_bapiret ).
    et_message = zabaputil_cl_util_util_context=>msg_get_texts( lt_bapiret ).

  ENDMETHOD.

  METHOD zcerp_if_ewm_mob_rp_backend~unlock.

    zabaputil_cl_bus_factory=>ewm_hu( )->unlock( iv_lgnum   = iv_warehouse
                                                 iv_huident = iv_hu
                                                 iv_scope   = c_lock_scope ).

  ENDMETHOD.

  METHOD zcerp_if_ewm_mob_rp_backend~repack.

    DATA lt_bapiret TYPE zabaputil_cl_util_util_context=>ty_t_bapiret.

    CLEAR: ev_is_error, et_message.

    zabaputil_cl_bus_factory=>ewm_hu( )->repack_stock( EXPORTING iv_lgnum      = iv_warehouse
                                                                 iv_source_hu  = iv_source_hu
                                                                 iv_dest_hu    = iv_dest_hu
                                                                 iv_guid_stock = iv_guid_stock
                                                                 iv_quan       = iv_quantity
                                                                 iv_unit       = iv_unit
                                                                 iv_commit     = abap_true
                                                       IMPORTING ev_is_error   = ev_is_error
                                                                 et_bapiret    = lt_bapiret ).
    et_message = zabaputil_cl_util_util_context=>msg_get_texts( lt_bapiret ).

  ENDMETHOD.

  METHOD product_get.

    READ TABLE mt_product INTO DATA(ls_product) WITH TABLE KEY matid = iv_matid.
    IF sy-subrc = 0.
      result = ls_product-product.
      RETURN.
    ENDIF.

    " a product that cannot be read stays without number: the item is then
    " matched by no scan, which is the safe side
    zabaputil_cl_bus_factory=>ewm_stock( )->read_product( EXPORTING iv_matid = iv_matid
                                                          IMPORTING ev_matnr = result ).
    INSERT VALUE #( matid   = iv_matid
                    product = result ) INTO TABLE mt_product.

  ENDMETHOD.

ENDCLASS.
