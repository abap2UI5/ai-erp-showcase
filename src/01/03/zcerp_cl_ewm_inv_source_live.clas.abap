"! <p class="shorttext synchronized" lang="en">Physical inventory copy - the system</p>
"!
"! Reads an IM physical inventory document (IKPF/ISEG) with
"! zabaputil_if_bus_mm_inv=>read and creates the copy with
"! zabaputil_if_bus_mm_inv=>create (BAPI_MATPHYSINV_CREATE_MULT),
"! committed. The copy is built from the document as the system has it at
"! that moment, not from what a screen showed before.
"!
"! No type of the system is named here: the document comes in the public
"! types of business-api (zabaputil_if_bus_mm_inv=>ty_s_ikpf, ty_t_iseg),
"! and what goes into the BAPI is moved by field name - the structures below
"! carry the fields this class fills, named like those of the BAPI.
CLASS zcerp_cl_ewm_inv_source_live DEFINITION
  PUBLIC
  FINAL
  CREATE PUBLIC.

  PUBLIC SECTION.
    INTERFACES zcerp_if_ewm_inv_source.

  PROTECTED SECTION.

  PRIVATE SECTION.

    " the header of the copy - fields of BAPI_PHYSINV_CREATE_HEAD
    TYPES:
      BEGIN OF ty_s_create_head,
        plant         TYPE c LENGTH 4,
        stge_loc      TYPE c LENGTH 4,
        spec_stock    TYPE c LENGTH 1,
        doc_date      TYPE d,
        plan_date     TYPE d,
        post_block    TYPE c LENGTH 1,
        freezebookinv TYPE c LENGTH 1,
        phys_inv_no   TYPE c LENGTH 16,
        phys_inv_ref  TYPE c LENGTH 16,
        grouping_type TYPE c LENGTH 2,
      END OF ty_s_create_head.

    " an item of the copy - fields of BAPI_PHYSINV_CREATE_ITEMS
    TYPES:
      BEGIN OF ty_s_create_item,
        material   TYPE c LENGTH 40,
        batch      TYPE c LENGTH 10,
        stock_type TYPE c LENGTH 1,
        alt_unit   TYPE c LENGTH 3,
        sales_ord  TYPE c LENGTH 10,
        s_ord_item TYPE n LENGTH 6,
      END OF ty_s_create_item.
    TYPES ty_t_create_item TYPE STANDARD TABLE OF ty_s_create_item WITH EMPTY KEY.

    "! Reads a document as the system stores it
    METHODS read
      IMPORTING
        document TYPE string
        year     TYPE string
      EXPORTING
        ikpf     TYPE zabaputil_if_bus_mm_inv=>ty_s_ikpf
        iseg     TYPE zabaputil_if_bus_mm_inv=>ty_t_iseg
        failed   TYPE abap_bool
        messages TYPE zcerp_if_ewm_inv_source=>ty_t_message.

    "! The messages of a business-api call as the interface returns them
    METHODS messages_get
      IMPORTING
        bapiret       TYPE zabaputil_cl_util_util_context=>ty_t_bapiret
      RETURNING
        VALUE(result) TYPE zcerp_if_ewm_inv_source=>ty_t_message.

ENDCLASS.


CLASS zcerp_cl_ewm_inv_source_live IMPLEMENTATION.

  METHOD zcerp_if_ewm_inv_source~document_read.

    CLEAR: header, items, failed, messages.

    read( EXPORTING document = document
                    year     = year
          IMPORTING ikpf     = DATA(ls_ikpf)
                    iseg     = DATA(lt_iseg)
                    failed   = failed
                    messages = messages ).
    IF failed = abap_true.
      RETURN.
    ENDIF.

    header = VALUE #( document         = zabaputil_cl_util_util_context=>conv_alpha_out( ls_ikpf-iblnr )
                      year             = ls_ikpf-gjahr
                      plant            = ls_ikpf-werks
                      location         = ls_ikpf-lgort
                      special_stock    = ls_ikpf-sobkz
                      posting_block    = xsdbool( ls_ikpf-sperr IS NOT INITIAL )
                      book_frozen      = xsdbool( ls_ikpf-xbufi IS NOT INITIAL )
                      inventory_number = ls_ikpf-invnu
                      reference        = ls_ikpf-xblni
                      grouping         = ls_ikpf-keord ).

    LOOP AT lt_iseg INTO DATA(ls_iseg).
      INSERT VALUE #( item        = zabaputil_cl_util_util_context=>conv_alpha_out( ls_iseg-zeili )
                      material    = zabaputil_cl_util_util_context=>conv_alpha_out( ls_iseg-matnr )
                      batch       = ls_iseg-charg
                      stock_type  = ls_iseg-bstar
                      unit        = ls_iseg-meins
                      sales_order = COND #( WHEN ls_iseg-kdauf IS NOT INITIAL
                                            THEN zabaputil_cl_util_util_context=>conv_alpha_out( ls_iseg-kdauf ) )
                      sales_item  = COND #( WHEN ls_iseg-kdauf IS NOT INITIAL
                                            THEN zabaputil_cl_util_util_context=>conv_alpha_out( ls_iseg-kdpos ) ) )
             INTO TABLE items.
    ENDLOOP.

  ENDMETHOD.

  METHOD zcerp_if_ewm_inv_source~document_copy.

    DATA ls_head     TYPE ty_s_create_head.
    DATA lt_item     TYPE ty_t_create_item.
    DATA lv_is_error TYPE abap_bool.
    DATA lt_bapiret  TYPE zabaputil_cl_util_util_context=>ty_t_bapiret.

    CLEAR: new_document, new_year, failed, messages.

    read( EXPORTING document = document
                    year     = year
          IMPORTING ikpf     = DATA(ls_ikpf)
                    iseg     = DATA(lt_iseg)
                    failed   = failed
                    messages = messages ).
    IF failed = abap_true.
      RETURN.
    ENDIF.

    DATA(ls_now) = zabaputil_cl_util_util_context=>time_get_user_now( ).

    ls_head-plant         = ls_ikpf-werks.
    ls_head-stge_loc      = ls_ikpf-lgort.
    ls_head-spec_stock    = ls_ikpf-sobkz.
    ls_head-doc_date      = ls_now-date.
    ls_head-plan_date     = ls_now-date.
    ls_head-post_block    = ls_ikpf-sperr.
    ls_head-freezebookinv = ls_ikpf-xbufi.
    ls_head-phys_inv_no   = ls_ikpf-invnu.
    ls_head-phys_inv_ref  = ls_ikpf-xblni.
    ls_head-grouping_type = ls_ikpf-keord.

    LOOP AT lt_iseg INTO DATA(ls_iseg).
      INSERT VALUE #( material   = ls_iseg-matnr
                      batch      = ls_iseg-charg
                      stock_type = ls_iseg-bstar
                      alt_unit   = ls_iseg-meins
                      sales_ord  = ls_iseg-kdauf
                      s_ord_item = ls_iseg-kdpos ) INTO TABLE lt_item.
    ENDLOOP.

    TRY.
        zabaputil_cl_bus_factory=>mm_inv( )->create( EXPORTING is_header   = ls_head
                                                               it_item     = lt_item
                                                               iv_commit   = abap_true
                                                     IMPORTING ev_iblnr    = new_document
                                                               ev_gjahr    = new_year
                                                               ev_is_error = lv_is_error
                                                               et_bapiret  = lt_bapiret ).
      CATCH cx_root INTO DATA(lx_error).
        lv_is_error = abap_true.
        lt_bapiret  = VALUE #( ( type = `E` message = lx_error->get_text( ) ) ).
    ENDTRY.

    failed   = lv_is_error.
    messages = messages_get( lt_bapiret ).
    IF failed = abap_true.
      CLEAR: new_document, new_year.
      RETURN.
    ENDIF.
    new_document = zabaputil_cl_util_util_context=>conv_alpha_out( new_document ).

  ENDMETHOD.

  METHOD read.

    DATA lv_is_error TYPE abap_bool.
    DATA lt_bapiret  TYPE zabaputil_cl_util_util_context=>ty_t_bapiret.

    CLEAR: ikpf, iseg, failed, messages.

    TRY.
        zabaputil_cl_bus_factory=>mm_inv( )->read(
          EXPORTING iv_iblnr    = zabaputil_cl_util_util_context=>conv_alpha_in( condense( document ) )
                    iv_gjahr    = condense( year )
          IMPORTING es_ikpf     = ikpf
                    et_iseg     = iseg
                    ev_is_error = lv_is_error
                    et_bapiret  = lt_bapiret ).
      CATCH cx_root INTO DATA(lx_error).
        lv_is_error = abap_true.
        lt_bapiret  = VALUE #( ( type = `E` message = lx_error->get_text( ) ) ).
    ENDTRY.

    IF lv_is_error = abap_true.
      CLEAR: ikpf, iseg.
      failed   = abap_true.
      messages = messages_get( lt_bapiret ).
    ENDIF.

  ENDMETHOD.

  METHOD messages_get.

    result = VALUE #( FOR ls_ret IN bapiret
                      ( type = ls_ret-type
                        text = ls_ret-message ) ).

  ENDMETHOD.

ENDCLASS.
