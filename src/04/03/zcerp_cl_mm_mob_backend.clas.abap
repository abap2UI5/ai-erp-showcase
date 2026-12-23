"! <p class="shorttext synchronized" lang="en">Scanner MM - transfer between storage locations</p>
"!
"! The backend of the process "Transfer to storage location"
"! (z2ui5_cl_mob_mm_transfer of mobile-sdk) through business-api.
"!
"! What is set up (setup_read): the plant is the user parameter WRK of the
"! user, the storage location the goods are taken from the user parameter
"! LAG (zcerp_cl_99_app_source=>user_parameter, zabaputil_if_bus_ca_user) -
"! cloud-mm keeps no settings of its own for it. The movement is the
"! transfer from storage location to storage location, movement type 311.
"!
"! Reads: the storage locations of the plant
"! (zabaputil_if_bus_ca_org=>read_storage_locs_list, T001L), the material in
"! the plant (zabaputil_if_bus_mm_mat=>read, MARA and MARC), its text
"! (read_texts) and its unrestricted stock in the storage location
"! (read_stock_overview, MARD). A material managed in batches is refused:
"! the process takes no batch. Posts one material document with an item per
"! line (zabaputil_if_bus_mm_gmvt=>create, BAPI_GOODSMVT_CREATE with GM code
"! 04) and its COMMIT.
"!
"! The attempt id is written into the header of the material document: its
"! first 16 characters as the reference (MKPF-XBLNR), the rest as the
"! header text (MKPF-BKTXT). Before it posts, transfer_post( ) looks for a
"! document of the attempt (zabaputil_if_bus_mm_gmvt=>read_list) and answers
"! with it - an attempt is posted once. With source=demo business-api
"! answers with its mock.
CLASS zcerp_cl_mm_mob_backend DEFINITION
  PUBLIC
  FINAL
  CREATE PUBLIC.

  PUBLIC SECTION.
    INTERFACES z2ui5_if_mob_mm_backend.

    "! The movement type posted
    CONSTANTS c_movement_type TYPE string VALUE `311`.

    "! Which of the values are materials of the system - one read for all of
    "! them, for the lookup of the host.
    "! @parameter it_value | the values as scanned
    "! @parameter result   | the values that are materials, as handed in
    METHODS find_products
      IMPORTING
        it_value      TYPE string_table
      RETURNING
        VALUE(result) TYPE string_table
      RAISING
        z2ui5_cx_mob_error.

  PROTECTED SECTION.
  PRIVATE SECTION.

    TYPES ty_quantity TYPE p LENGTH 13 DECIMALS 3.

    " the header of the posting: fields of BAPI2017_GM_HEAD_01
    TYPES:
      BEGIN OF ty_s_gm_head,
        header_txt TYPE c LENGTH 25,
        ref_doc_no TYPE c LENGTH 16,
      END OF ty_s_gm_head.

    " an item of the posting: fields of BAPI2017_GM_ITEM_CREATE
    TYPES:
      BEGIN OF ty_s_gm_item,
        material   TYPE c LENGTH 40,
        plant      TYPE c LENGTH 4,
        stge_loc   TYPE c LENGTH 4,
        move_type  TYPE c LENGTH 3,
        entry_qnt  TYPE p LENGTH 13 DECIMALS 3,
        entry_uom  TYPE c LENGTH 3,
        move_plant TYPE c LENGTH 4,
        move_stloc TYPE c LENGTH 4,
      END OF ty_s_gm_item.
    TYPES ty_t_gm_item TYPE STANDARD TABLE OF ty_s_gm_item WITH EMPTY KEY.

    " the attempt id as the header of the material document
    CLASS-METHODS head_of
      IMPORTING
        iv_attempt    TYPE clike
      RETURNING
        VALUE(result) TYPE ty_s_gm_head.

    " the material document an attempt posted - initial: none
    METHODS document_of
      IMPORTING
        iv_attempt    TYPE clike
      RETURNING
        VALUE(result) TYPE string
      RAISING
        z2ui5_cx_mob_error.

    " the material number as the system stores it
    CLASS-METHODS matnr_of
      IMPORTING
        iv_product    TYPE clike
      RETURNING
        VALUE(result) TYPE string.

    " the messages of business-api as the exception, or the text
    CLASS-METHODS raise_error
      IMPORTING
        it_bapiret TYPE zabaputil_cl_util_util_context=>ty_t_bapiret OPTIONAL
        iv_text    TYPE clike OPTIONAL
      RAISING
        z2ui5_cx_mob_error.

ENDCLASS.


CLASS zcerp_cl_mm_mob_backend IMPLEMENTATION.

  METHOD z2ui5_if_mob_mm_backend~setup_read.

    result = VALUE #( plant       = to_upper( zcerp_cl_99_app_source=>user_parameter( `WRK` ) )
                      source_sloc = to_upper( zcerp_cl_99_app_source=>user_parameter( `LAG` ) ) ).
    IF result-plant IS INITIAL OR result-source_sloc IS INITIAL.
      raise_error( iv_text = `No plant (user parameter WRK) or no storage location (user parameter LAG) is set up for you - no transfer can be posted` ).
    ENDIF.

  ENDMETHOD.

  METHOD z2ui5_if_mob_mm_backend~sloc_exists.

    DATA lt_werks   TYPE zabaputil_cl_util_util_context=>ty_t_range.
    DATA lt_lgort   TYPE zabaputil_cl_util_util_context=>ty_t_range.
    DATA lv_error   TYPE abap_bool.
    DATA lt_bapiret TYPE zabaputil_cl_util_util_context=>ty_t_bapiret.

    DATA(lv_sloc) = to_upper( condense( CONV string( iv_sloc ) ) ).
    IF lv_sloc IS INITIAL OR strlen( lv_sloc ) > 4.
      RETURN.
    ENDIF.
    DATA(ls_setup) = z2ui5_if_mob_mm_backend~setup_read( ).

    INSERT VALUE #( sign = `I` option = `EQ` low = ls_setup-plant ) INTO TABLE lt_werks.
    INSERT VALUE #( sign = `I` option = `EQ` low = lv_sloc ) INTO TABLE lt_lgort.
    zabaputil_cl_bus_factory=>ca_org( )->read_storage_locs_list( EXPORTING it_werks    = lt_werks
                                                                           it_lgort    = lt_lgort
                                                                 IMPORTING et_t001l    = DATA(lt_t001l)
                                                                           ev_is_error = lv_error
                                                                           et_bapiret  = lt_bapiret ).
    IF lv_error = abap_true.
      raise_error( it_bapiret = lt_bapiret ).
    ENDIF.
    result = xsdbool( lt_t001l IS NOT INITIAL ).

  ENDMETHOD.

  METHOD z2ui5_if_mob_mm_backend~stock_read.

    DATA lt_matnr   TYPE zabaputil_cl_util_util_context=>ty_t_range.
    DATA lt_werks   TYPE zabaputil_cl_util_util_context=>ty_t_range.
    DATA lt_lgort   TYPE zabaputil_cl_util_util_context=>ty_t_range.
    DATA lv_error   TYPE abap_bool.
    DATA lt_bapiret TYPE zabaputil_cl_util_util_context=>ty_t_bapiret.
    DATA lv_labst   TYPE ty_quantity.

    DATA(lv_matnr) = matnr_of( iv_product ).
    IF lv_matnr IS INITIAL.
      RETURN.
    ENDIF.
    DATA(ls_setup) = z2ui5_if_mob_mm_backend~setup_read( ).

    " not known, or not kept in the plant: initial
    zabaputil_cl_bus_factory=>mm_mat( )->read( EXPORTING iv_matnr    = lv_matnr
                                                         iv_werks    = ls_setup-plant
                                               IMPORTING es_mara     = DATA(ls_mara)
                                                         es_marc     = DATA(ls_marc)
                                                         ev_is_error = lv_error ).
    IF lv_error = abap_true OR ls_mara-matnr IS INITIAL OR ls_marc-matnr IS INITIAL.
      RETURN.
    ENDIF.
    DATA(lv_product) = zabaputil_cl_util_util_context=>conv_alpha_out( ls_mara-matnr ).
    IF ls_mara-xchpf = abap_true OR ls_marc-xchpf = abap_true.
      raise_error( iv_text = |Material { lv_product } is managed in batches - transfer it with its batch in the transfer posting| ).
    ENDIF.

    INSERT VALUE #( sign = `I` option = `EQ` low = ls_mara-matnr ) INTO TABLE lt_matnr.
    INSERT VALUE #( sign = `I` option = `EQ` low = ls_setup-plant ) INTO TABLE lt_werks.
    INSERT VALUE #( sign = `I` option = `EQ` low = ls_setup-source_sloc ) INTO TABLE lt_lgort.
    zabaputil_cl_bus_factory=>mm_mat( )->read_stock_overview( EXPORTING it_matnr    = lt_matnr
                                                                        it_werks    = lt_werks
                                                                        it_lgort    = lt_lgort
                                                                        iv_special  = abap_false
                                                                        iv_zero     = abap_true
                                                              IMPORTING et_stock    = DATA(lt_stock)
                                                                        ev_is_error = lv_error
                                                                        et_bapiret  = lt_bapiret ).
    IF lv_error = abap_true.
      raise_error( it_bapiret = lt_bapiret ).
    ENDIF.
    " the plant's own unrestricted stock of the storage location
    LOOP AT lt_stock INTO DATA(ls_stock) WHERE charg IS INITIAL AND sobkz IS INITIAL.
      lv_labst = lv_labst + ls_stock-labst.
    ENDLOOP.

    zabaputil_cl_bus_factory=>mm_mat( )->read_texts( EXPORTING it_matnr = lt_matnr
                                                     IMPORTING et_makt  = DATA(lt_makt) ).
    READ TABLE lt_makt INTO DATA(ls_makt) INDEX 1.
    IF sy-subrc <> 0.
      CLEAR ls_makt.
    ENDIF.

    result = VALUE #( product      = lv_product
                      product_text = condense( ls_makt-maktx )
                      quantity     = zabaputil_cl_util_util_context=>conv_number_to_string_short( val         = lv_labst
                                                                                                  sep_decimal = '.' )
                      unit         = condense( ls_mara-meins ) ).

  ENDMETHOD.

  METHOD z2ui5_if_mob_mm_backend~transfer_post.

    DATA lt_item    TYPE ty_t_gm_item.
    DATA lv_error   TYPE abap_bool.
    DATA lt_bapiret TYPE zabaputil_cl_util_util_context=>ty_t_bapiret.

    DATA(ls_setup) = z2ui5_if_mob_mm_backend~setup_read( ).

    " posted by this attempt before: that document, nothing again
    result = document_of( iv_attempt ).
    IF result IS NOT INITIAL.
      RETURN.
    ENDIF.

    DATA(lv_dest) = to_upper( condense( CONV string( iv_dest_sloc ) ) ).
    IF z2ui5_if_mob_mm_backend~sloc_exists( lv_dest ) = abap_false.
      raise_error( iv_text = |Storage location { lv_dest } is not known in plant { ls_setup-plant }| ).
    ENDIF.
    IF lv_dest = ls_setup-source_sloc.
      raise_error( iv_text = |The goods are taken from storage location { lv_dest } - they cannot go there| ).
    ENDIF.
    IF it_item IS INITIAL.
      raise_error( iv_text = `No item to transfer` ).
    ENDIF.

    LOOP AT it_item INTO DATA(ls_item).
      INSERT VALUE #( material   = matnr_of( ls_item-product )
                      plant      = ls_setup-plant
                      stge_loc   = ls_setup-source_sloc
                      move_type  = c_movement_type
                      entry_qnt  = zabaputil_cl_util_util_context=>conv_string_to_number( ls_item-quantity )
                      entry_uom  = to_upper( condense( ls_item-unit ) )
                      move_plant = ls_setup-plant
                      move_stloc = lv_dest ) INTO TABLE lt_item.
    ENDLOOP.

    zabaputil_cl_bus_factory=>mm_gmvt( )->create( EXPORTING iv_code     = zabaputil_if_bus_mm_gmvt=>cs_code-transfer_posting
                                                            is_header   = head_of( iv_attempt )
                                                            it_item     = lt_item
                                                            iv_commit   = abap_true
                                                  IMPORTING ev_mblnr    = DATA(lv_mblnr)
                                                            ev_is_error = lv_error
                                                            et_bapiret  = lt_bapiret ).
    IF lv_error = abap_true OR lv_mblnr IS INITIAL.
      raise_error( it_bapiret = lt_bapiret ).
    ENDIF.
    result = condense( lv_mblnr ).

  ENDMETHOD.

  METHOD find_products.

    DATA lt_matnr   TYPE zabaputil_cl_util_util_context=>ty_t_range.
    DATA lv_error   TYPE abap_bool.
    DATA lt_bapiret TYPE zabaputil_cl_util_util_context=>ty_t_bapiret.

    LOOP AT it_value INTO DATA(lv_value).
      DATA(lv_matnr) = matnr_of( lv_value ).
      IF lv_matnr IS NOT INITIAL AND strlen( lv_matnr ) <= 40.
        INSERT VALUE #( sign = `I` option = `EQ` low = lv_matnr ) INTO TABLE lt_matnr.
      ENDIF.
    ENDLOOP.
    IF lt_matnr IS INITIAL.
      RETURN.
    ENDIF.

    zabaputil_cl_bus_factory=>mm_mat( )->read_list( EXPORTING it_matnr    = lt_matnr
                                                    IMPORTING et_mara     = DATA(lt_mara)
                                                              ev_is_error = lv_error
                                                              et_bapiret  = lt_bapiret ).
    IF lv_error = abap_true.
      raise_error( it_bapiret = lt_bapiret ).
    ENDIF.

    LOOP AT it_value INTO lv_value.
      DATA(lv_plain) = zabaputil_cl_util_util_context=>conv_alpha_out( to_upper( condense( lv_value ) ) ).
      LOOP AT lt_mara INTO DATA(ls_mara).
        IF zabaputil_cl_util_util_context=>conv_alpha_out( ls_mara-matnr ) = lv_plain.
          INSERT lv_value INTO TABLE result.
          EXIT.
        ENDIF.
      ENDLOOP.
    ENDLOOP.

  ENDMETHOD.

  METHOD document_of.

    DATA lt_xblnr   TYPE zabaputil_cl_util_util_context=>ty_t_range.
    DATA lv_error   TYPE abap_bool.
    DATA lt_bapiret TYPE zabaputil_cl_util_util_context=>ty_t_bapiret.

    DATA(ls_head) = head_of( iv_attempt ).
    IF ls_head-ref_doc_no IS INITIAL.
      RETURN.
    ENDIF.

    INSERT VALUE #( sign = `I` option = `EQ` low = condense( ls_head-ref_doc_no ) ) INTO TABLE lt_xblnr.
    zabaputil_cl_bus_factory=>mm_gmvt( )->read_list( EXPORTING it_xblnr    = lt_xblnr
                                                     IMPORTING et_mkpf     = DATA(lt_mkpf)
                                                               ev_is_error = lv_error
                                                               et_bapiret  = lt_bapiret ).
    IF lv_error = abap_true.
      raise_error( it_bapiret = lt_bapiret ).
    ENDIF.
    LOOP AT lt_mkpf INTO DATA(ls_mkpf).
      IF to_upper( condense( ls_mkpf-bktxt ) ) = to_upper( condense( ls_head-header_txt ) ).
        result = condense( ls_mkpf-mblnr ).
        RETURN.
      ENDIF.
    ENDLOOP.

  ENDMETHOD.

  METHOD head_of.

    DATA(lv_attempt) = to_upper( condense( CONV string( iv_attempt ) ) ).
    IF strlen( lv_attempt ) <= 16.
      result-ref_doc_no = lv_attempt.
      RETURN.
    ENDIF.
    result-ref_doc_no = substring( val = lv_attempt
                                   len = 16 ).
    result-header_txt = substring( val = lv_attempt
                                   off = 16 ).

  ENDMETHOD.

  METHOD matnr_of.

    result = zabaputil_cl_util_util_context=>conv_alpha_in( iv_value  = to_upper( condense( CONV string( iv_product ) ) )
                                                            iv_length = 18 ).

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
