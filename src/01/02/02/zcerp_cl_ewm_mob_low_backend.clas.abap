"! The warehouse for the process "Count bin", reached through business-api
"! only: zabaputil_if_bus_ewm_stock=>read_by_bin and read_products for the
"! book stock, the physical inventory items as "Physical inventory count"
"! reads them (zcerp_cl_ewm_mob_pi_backend), zabaputil_if_bus_ewm_pi=>
"! create_for_bin for a document of the bin and count_item for the count -
"! the document is created without a commit, the count commits both, and
"! an error of the count rolls back both. Nothing of it has run on an ERP
"! system.
CLASS zcerp_cl_ewm_mob_low_backend DEFINITION
  PUBLIC
  FINAL
  CREATE PUBLIC.

  PUBLIC SECTION.

    INTERFACES zcerp_if_ewm_mob_low_backend.

  PROTECTED SECTION.
  PRIVATE SECTION.

    " the base unit of a product
    METHODS base_unit
      IMPORTING
        iv_product    TYPE string
      RETURNING
        VALUE(result) TYPE string
      RAISING
        z2ui5_cx_mob_error.

    METHODS fail
      IMPORTING
        it_bapiret TYPE zabaputil_cl_util_util_context=>ty_t_bapiret OPTIONAL
        iv_what    TYPE string
      RAISING
        z2ui5_cx_mob_error.

ENDCLASS.


CLASS zcerp_cl_ewm_mob_low_backend IMPLEMENTATION.

  METHOD zcerp_if_ewm_mob_low_backend~read_stock.

    DATA lt_aqua    TYPE zabaputil_if_bus_ewm_stock=>ty_t_aqua.
    DATA lt_bapiret TYPE zabaputil_cl_util_util_context=>ty_t_bapiret.
    DATA lv_error   TYPE abap_bool.
    DATA lt_matid   TYPE STANDARD TABLE OF zabaputil_if_bus_ewm_stock=>ty_matid WITH EMPTY KEY.
    DATA lt_product TYPE HASHED TABLE OF zabaputil_if_bus_ewm_stock=>ty_s_product WITH UNIQUE KEY matid.

    zabaputil_cl_bus_factory=>ewm_stock( )->read_by_bin( EXPORTING iv_lgnum    = iv_warehouse
                                                                   iv_lgpla    = to_upper( condense( iv_bin ) )
                                                         IMPORTING et_stock    = lt_aqua
                                                                   ev_is_error = lv_error
                                                                   et_bapiret  = lt_bapiret ).
    IF lv_error = abap_true.
      fail( it_bapiret = lt_bapiret
            iv_what    = |The stock of bin { iv_bin } could not be read| ).
    ENDIF.

    LOOP AT lt_aqua INTO DATA(ls_aqua) WHERE matid IS NOT INITIAL.
      INSERT ls_aqua-matid INTO TABLE lt_matid.
    ENDLOOP.
    IF lt_matid IS NOT INITIAL.
      zabaputil_cl_bus_factory=>ewm_stock( )->read_products( EXPORTING it_matid   = lt_matid
                                                             IMPORTING et_product = DATA(lt_found) ).
      LOOP AT lt_found INTO DATA(ls_found).
        INSERT ls_found INTO TABLE lt_product.
      ENDLOOP.
    ENDIF.

    LOOP AT lt_aqua INTO ls_aqua.
      READ TABLE lt_product INTO DATA(ls_product) WITH TABLE KEY matid = ls_aqua-matid.
      IF sy-subrc <> 0.
        CONTINUE.
      ENDIF.
      DATA(lv_product) = to_upper( condense( ls_product-matnr ) ).
      DATA(lv_unit) = condense( ls_aqua-unit ).
      READ TABLE result ASSIGNING FIELD-SYMBOL(<ls_stock>) WITH KEY product = lv_product unit = lv_unit.
      IF sy-subrc <> 0.
        INSERT VALUE #( product = lv_product
                        unit    = lv_unit ) INTO TABLE result ASSIGNING <ls_stock>.
      ENDIF.
      <ls_stock>-quantity = <ls_stock>-quantity + ls_aqua-quan.
    ENDLOOP.

  ENDMETHOD.

  METHOD zcerp_if_ewm_mob_low_backend~read_items.

    result = NEW zcerp_cl_ewm_mob_pi_backend( )->zcerp_if_ewm_mob_pi_backend~read_items( iv_warehouse = iv_warehouse
                                                                                       iv_bin       = iv_bin ).

  ENDMETHOD.

  METHOD zcerp_if_ewm_mob_low_backend~count.

    DATA lt_bapiret TYPE zabaputil_cl_util_util_context=>ty_t_bapiret.
    DATA lv_unit    TYPE string.

    DATA(ls_item) = is_count-s_item.
    IF is_count-zero = abap_false.
      lv_unit = is_count-unit.
      IF lv_unit IS INITIAL.
        TRY.
            lv_unit = base_unit( is_count-product ).
          CATCH z2ui5_cx_mob_error INTO DATA(lx_unit).
            result-is_error = abap_true.
            INSERT lx_unit->get_text( ) INTO TABLE result-t_message.
            RETURN.
        ENDTRY.
      ENDIF.
    ENDIF.

    IF ls_item-doc_number IS INITIAL.
      zabaputil_cl_bus_factory=>ewm_pi( )->create_for_bin( EXPORTING iv_lgnum        = iv_warehouse
                                                                     iv_lgpla        = to_upper( condense( is_count-bin ) )
                                                                     iv_matnr        = to_upper( condense( is_count-product ) )
                                                                     iv_process_type = is_count-procedure
                                                                     iv_commit       = abap_false
                                                           IMPORTING ev_doc_number   = ls_item-doc_number
                                                                     ev_doc_year     = ls_item-doc_year
                                                                     ev_item_no      = ls_item-item_no
                                                                     ev_is_error     = result-is_error
                                                                     et_bapiret      = lt_bapiret ).
      result-t_message = zabaputil_cl_util_util_context=>msg_get_texts( lt_bapiret ).
      IF result-is_error = abap_true.
        zabaputil_cl_util_util_context=>db_rollback( ).
        RETURN.
      ENDIF.
    ENDIF.

    zabaputil_cl_bus_factory=>ewm_pi( )->count_item( EXPORTING iv_lgnum      = iv_warehouse
                                                               iv_doc_number = ls_item-doc_number
                                                               iv_doc_year   = ls_item-doc_year
                                                               iv_item_no    = ls_item-item_no
                                                               iv_quantity   = is_count-quantity
                                                               iv_unit       = lv_unit
                                                               iv_matnr      = to_upper( condense( is_count-product ) )
                                                               iv_zero_count = is_count-zero
                                                               iv_commit     = abap_true
                                                     IMPORTING ev_is_error   = result-is_error
                                                               et_bapiret    = lt_bapiret ).
    INSERT LINES OF zabaputil_cl_util_util_context=>msg_get_texts( lt_bapiret ) INTO TABLE result-t_message.
    IF result-is_error = abap_false.
      result-document = ls_item-doc_number.
    ENDIF.

  ENDMETHOD.

  METHOD base_unit.

    zabaputil_cl_bus_factory=>ewm_stock( )->read_product_id( EXPORTING iv_matnr    = iv_product
                                                             IMPORTING ev_matid    = DATA(lv_matid)
                                                                       ev_is_error = DATA(lv_is_error)
                                                                       et_bapiret  = DATA(lt_bapiret) ).
    IF lv_is_error = abap_true OR lv_matid IS INITIAL.
      fail( it_bapiret = lt_bapiret
            iv_what    = |Product { iv_product } is not known| ).
    ENDIF.
    zabaputil_cl_bus_factory=>ewm_stock( )->read_product( EXPORTING iv_matid    = lv_matid
                                                          IMPORTING ev_unit     = result
                                                                    ev_is_error = lv_is_error
                                                                    et_bapiret  = lt_bapiret ).
    IF lv_is_error = abap_true OR result IS INITIAL.
      fail( it_bapiret = lt_bapiret
            iv_what    = |The base unit of product { iv_product } could not be read| ).
    ENDIF.

  ENDMETHOD.

  METHOD fail.

    DATA lv_text TYPE string.

    LOOP AT it_bapiret INTO DATA(ls_bapiret) WHERE type CA 'EAX'.
      lv_text = ls_bapiret-message.
      EXIT.
    ENDLOOP.
    RAISE EXCEPTION TYPE z2ui5_cx_mob_error
      EXPORTING
        text = COND string( WHEN lv_text IS INITIAL THEN iv_what ELSE |{ iv_what }: { lv_text }| ).

  ENDMETHOD.

ENDCLASS.
