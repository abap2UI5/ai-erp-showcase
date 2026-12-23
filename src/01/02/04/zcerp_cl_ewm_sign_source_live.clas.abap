"! <p class="shorttext synchronized" lang="en">Delivery note with signature - the system</p>
"!
"! Reads the outbound delivery orders of an EWM warehouse through
"! business-api: the headers (zabaputil_if_bus_ewm_dlv=>read_out_headers_list,
"! /SCDL/DB_PROCH_O) and the items of one delivery (read_out_items_list,
"! /SCDL/DB_PROCI_O), with the short texts of the products
"! (zabaputil_if_bus_mm_mat=>read_texts). The rows come in the public
"! types of business-api (zabaputil_if_bus_ewm_dlv=>ty_t_proch_o, ty_t_proci_o).
"!
"! The signed note is attached to the delivery as a Generic Object
"! Services attachment (zabaputil_if_bus_ca_attach=>create), under the
"! document id of the delivery. A delivery whose attachments name a
"! delivery note is shown as signed, by the driver its title names.
"!
"! With the start parameter source=demo of the app the factory of
"! business-api returns its mocks (zcerp_cl_99_app_source): this class then
"! reads the deliveries of the sample warehouse, and the mock keeps the
"! attachments.
"!
"! The header of a delivery in business-api (ty_s_proch_o) carries neither
"! the ship-to party nor the planned goods issue: both stay empty.
"!
"! Not confirmed on a system: the field names of the delivery tables, the
"! object type the attachment is stored under (c_gos_type) and that the
"! document id as text selects the items.
CLASS zcerp_cl_ewm_sign_source_live DEFINITION
  PUBLIC
  FINAL
  CREATE PUBLIC.

  PUBLIC SECTION.
    INTERFACES zcerp_if_ewm_sign_source.

    " one row of a range, as text
    TYPES:
      BEGIN OF ty_s_range,
        sign   TYPE string,
        option TYPE string,
        low    TYPE string,
      END OF ty_s_range.
    TYPES ty_t_range TYPE STANDARD TABLE OF ty_s_range WITH EMPTY KEY.

    "! The list reads that many deliveries at most
    CONSTANTS c_max_rows TYPE i VALUE 100.
    "! The length of a delivery number as it is stored (DOCNO)
    CONSTANTS c_docno_length TYPE i VALUE 35.
    "! The object type the note is attached under - to be confirmed on a
    "! system: the business object of an EWM outbound delivery order
    CONSTANTS c_gos_type TYPE string VALUE `/SCDL/PRDO`.
    "! The file names of a delivery note start so (zcerp_cl_ewm_sign_app=>file_name)
    CONSTANTS c_note_prefix TYPE string VALUE `Delivery_note_`.

    "! The range of deliveries the user entered as it is stored, line by
    "! line, in upper case: a pattern (CP, or a value with *) as it is, the
    "! numbers of the other lines with their leading zeros - nothing for an
    "! empty range
    CLASS-METHODS delivery_range
      IMPORTING
        val           TYPE zabaputil_cl_util_util_context=>ty_t_range
      RETURNING
        VALUE(result) TYPE zabaputil_cl_util_util_context=>ty_t_range.

    "! abap_true when one of the attachments is a delivery note
    CLASS-METHODS is_signed
      IMPORTING
        attachments   TYPE zabaputil_if_bus_ca_attach=>ty_t_attach
      RETURNING
        VALUE(result) TYPE abap_bool.

    "! The driver who signed the last delivery note of the attachments: the
    "! name in its title (note_store) - empty when none names one
    CLASS-METHODS signer
      IMPORTING
        attachments   TYPE zabaputil_if_bus_ca_attach=>ty_t_attach
      RETURNING
        VALUE(result) TYPE string.

    "! The attachments of a delivery - none when they cannot be read
    CLASS-METHODS attachments_read
      IMPORTING
        doc_id        TYPE clike
      RETURNING
        VALUE(result) TYPE zabaputil_if_bus_ca_attach=>ty_t_attach.

  PROTECTED SECTION.

    "! The messages of business-api as texts
    CLASS-METHODS messages_of
      IMPORTING
        bapiret       TYPE STANDARD TABLE
      RETURNING
        VALUE(result) TYPE string_table.

  PRIVATE SECTION.

    "! A delivery number as it is stored: a number with its leading zeros
    CLASS-METHODS docno_padded
      IMPORTING
        val           TYPE string
      RETURNING
        VALUE(result) TYPE string.
ENDCLASS.


CLASS zcerp_cl_ewm_sign_source_live IMPLEMENTATION.

  METHOD zcerp_if_ewm_sign_source~deliveries_read.

    DATA lt_selopt  TYPE zabaputil_cl_util_util_context=>ty_t_filter_multi.
    DATA lt_bapiret TYPE zabaputil_cl_util_util_context=>ty_t_bapiret.
    DATA lv_error   TYPE abap_bool.

    CLEAR: deliveries, messages.

    DATA(lv_warehouse) = to_upper( condense( filter-warehouse ) ).
    IF lv_warehouse IS INITIAL.
      INSERT `Enter a warehouse number.` INTO TABLE messages.
      RETURN.
    ENDIF.

    INSERT VALUE #( name    = `WHNO`
                    t_range = VALUE #( ( sign = `I` option = `EQ` low = lv_warehouse ) ) ) INTO TABLE lt_selopt.

    zabaputil_cl_bus_factory=>ewm_dlv( )->read_out_headers_list( EXPORTING it_docno    = delivery_range( filter-delivery )
                                                                           it_selopt   = lt_selopt
                                                                           iv_max_rows = c_max_rows
                                                                 IMPORTING et_data     = DATA(lt_header)
                                                                           ev_is_error = lv_error
                                                                           et_bapiret  = lt_bapiret ).
    IF lv_error = abap_true.
      messages = messages_of( lt_bapiret ).
      RETURN.
    ENDIF.

    LOOP AT lt_header INTO DATA(ls_header).
      " the document id as text: its hex digits
      DATA(ls_delivery) = VALUE zcerp_if_ewm_sign_source=>ty_s_delivery(
          delivery  = zabaputil_cl_util_util_context=>conv_alpha_out( ls_header-docno )
          doc_id    = |{ ls_header-docid }|
          warehouse = lv_warehouse ).

      " a note attached already signs the delivery - an error reading the
      " attachments leaves it unsigned
      DATA(lt_attach) = attachments_read( ls_delivery-doc_id ).
      ls_delivery-signed    = is_signed( lt_attach ).
      ls_delivery-signed_by = signer( lt_attach ).

      INSERT ls_delivery INTO TABLE deliveries.
    ENDLOOP.

    SORT deliveries BY delivery DESCENDING.
    IF lines( deliveries ) >= c_max_rows.
      INSERT |Only the first { c_max_rows } deliveries are shown - narrow down the delivery.|
             INTO TABLE messages.
      CLEAR deliveries.
    ENDIF.

  ENDMETHOD.

  METHOD zcerp_if_ewm_sign_source~items_read.

    DATA lt_bapiret TYPE zabaputil_cl_util_util_context=>ty_t_bapiret.
    DATA lv_error   TYPE abap_bool.
    DATA lt_matnr   TYPE zabaputil_cl_util_util_context=>ty_t_range.

    CLEAR: items, messages.

    IF delivery-doc_id IS INITIAL.
      INSERT |Delivery { delivery-delivery } has no key.| INTO TABLE messages.
      RETURN.
    ENDIF.

    zabaputil_cl_bus_factory=>ewm_dlv( )->read_out_items_list(
      EXPORTING it_docid    = VALUE ty_t_range( ( sign = `I` option = `EQ` low = delivery-doc_id ) )
      IMPORTING et_data     = DATA(lt_item)
                ev_is_error = lv_error
                et_bapiret  = lt_bapiret ).
    IF lv_error = abap_true.
      messages = messages_of( lt_bapiret ).
      RETURN.
    ENDIF.

    LOOP AT lt_item INTO DATA(ls_proci).
      DATA(ls_item) = VALUE zcerp_if_ewm_sign_source=>ty_s_item(
          item     = zabaputil_cl_util_util_context=>conv_alpha_out( ls_proci-itemno )
          product  = condense( ls_proci-productno )
          batch    = condense( ls_proci-batchno )
          quantity = ls_proci-qty
          unit     = condense( ls_proci-uom ) ).
      IF ls_item-product IS NOT INITIAL AND NOT line_exists( lt_matnr[ low = ls_item-product ] ).
        INSERT VALUE #( sign   = `I`
                        option = `EQ`
                        low    = ls_item-product ) INTO TABLE lt_matnr.
      ENDIF.
      INSERT ls_item INTO TABLE items.
    ENDLOOP.

    IF lt_matnr IS NOT INITIAL.
      zabaputil_cl_bus_factory=>mm_mat( )->read_texts( EXPORTING it_matnr = lt_matnr
                                                       IMPORTING et_makt  = DATA(lt_makt) ).
      LOOP AT items ASSIGNING FIELD-SYMBOL(<ls_row>).
        LOOP AT lt_makt INTO DATA(ls_makt) WHERE matnr = <ls_row>-product.
          <ls_row>-description = ls_makt-maktx.
          EXIT.
        ENDLOOP.
        <ls_row>-product = zabaputil_cl_util_util_context=>conv_alpha_out( <ls_row>-product ).
      ENDLOOP.
    ENDIF.

    SORT items BY item.

  ENDMETHOD.

  METHOD zcerp_if_ewm_sign_source~note_store.

    CLEAR: messages, is_error.

    IF delivery-doc_id IS INITIAL OR pdf IS INITIAL.
      INSERT `The delivery note cannot be stored without a delivery and without content.` INTO TABLE messages.
      is_error = abap_true.
      RETURN.
    ENDIF.

    zabaputil_cl_bus_factory=>ca_attach( )->create( EXPORTING iv_object_type = c_gos_type
                                                              iv_object_key  = delivery-doc_id
                                                              iv_file_name   = file_name
                                                              iv_content     = pdf
                                                              iv_description = |Delivery note { delivery-delivery }, { driver }|
                                                              iv_commit      = abap_true
                                                    IMPORTING ev_is_error    = is_error
                                                              et_bapiret     = DATA(lt_bapiret) ).
    IF is_error = abap_true.
      messages = zabaputil_cl_util_util_context=>msg_get_texts( lt_bapiret ).
      IF messages IS INITIAL.
        INSERT |Delivery note { file_name } could not be stored.| INTO TABLE messages.
      ENDIF.
      RETURN.
    ENDIF.
    INSERT |Delivery note { file_name } is stored with delivery { delivery-delivery }.| INTO TABLE messages.

  ENDMETHOD.

  METHOD delivery_range.

    LOOP AT val INTO DATA(ls_line).
      ls_line-low  = to_upper( condense( ls_line-low ) ).
      ls_line-high = to_upper( condense( ls_line-high ) ).
      IF ls_line-option = `CP` OR ls_line-option = `NP`.
        INSERT ls_line INTO TABLE result.
        CONTINUE.
      ENDIF.
      IF ls_line-option = `EQ` AND ls_line-low CA `*`.
        ls_line-option = `CP`.
        INSERT ls_line INTO TABLE result.
        CONTINUE.
      ENDIF.
      ls_line-low  = docno_padded( ls_line-low ).
      ls_line-high = docno_padded( ls_line-high ).
      INSERT ls_line INTO TABLE result.
    ENDLOOP.

  ENDMETHOD.

  METHOD docno_padded.

    result = val.
    IF result IS NOT INITIAL AND result CO `0123456789` AND strlen( result ) < c_docno_length.
      result = repeat( val = `0`
                       occ = c_docno_length - strlen( result ) ) && result.
    ENDIF.

  ENDMETHOD.

  METHOD attachments_read.

    zabaputil_cl_bus_factory=>ca_attach( )->read_list( EXPORTING iv_object_type = c_gos_type
                                                                 iv_object_key  = doc_id
                                                       IMPORTING et_data        = result
                                                                 ev_is_error    = DATA(lv_error) ).
    IF lv_error = abap_true.
      CLEAR result.
    ENDIF.

  ENDMETHOD.

  METHOD signer.

    LOOP AT attachments INTO DATA(ls_attachment) WHERE description CP `Delivery note *, *`.
      FIND REGEX `^Delivery note [^,]*, (.+)$` IN ls_attachment-description SUBMATCHES DATA(lv_driver).
      IF sy-subrc = 0.
        result = condense( lv_driver ).
      ENDIF.
    ENDLOOP.

  ENDMETHOD.

  METHOD is_signed.

    LOOP AT attachments INTO DATA(ls_attachment).
      IF ls_attachment-file_name CP c_note_prefix && `*`
          OR ls_attachment-description CP `Delivery note *`.
        result = abap_true.
        RETURN.
      ENDIF.
    ENDLOOP.

  ENDMETHOD.

  METHOD messages_of.

    result = zabaputil_cl_util_util_context=>msg_get_texts( bapiret ).
    IF result IS INITIAL.
      INSERT `The deliveries could not be read.` INTO TABLE result.
    ENDIF.

  ENDMETHOD.

ENDCLASS.
