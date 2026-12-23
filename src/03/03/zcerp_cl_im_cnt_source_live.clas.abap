"! <p class="shorttext synchronized" lang="en">Physical inventory count - the system</p>
"!
"! Reads the physical inventory documents through business-api
"! (zabaputil_if_bus_mm_inv=>read_list, read_items_list, read), the
"! texts of their materials (zabaputil_if_bus_mm_mat=>read_texts) and
"! whether a material needs serial numbers in the plant (read_plant_list,
"! MARC-SERNP). The count is entered with zabaputil_if_bus_mm_inv=>count
"! (BAPI_MATPHYSINV_COUNT) and committed, the serial numbers counted with it.
"!
"! Adding an item to a document has no standard interface: item_add
"! answers with a message, and this class does not call around it.
"!
"! With the mock of business-api (source=demo of the app) the same calls
"! read and count the documents of plant 1000 of the sample data; serial
"! numbers are not known there (zabaputil_if_bus_sd_serial is not mocked).
CLASS zcerp_cl_im_cnt_source_live DEFINITION
  PUBLIC
  FINAL
  CREATE PUBLIC.

  PUBLIC SECTION.
    INTERFACES zcerp_if_im_cnt_source.

    "! The documents are listed up to that many
    CONSTANTS c_max_documents TYPE i VALUE 200.

  PROTECTED SECTION.

  PRIVATE SECTION.

    " no type of the system is named here: what business-api returns has a
    " public type there, what goes into the BAPI is moved by field name

    " a counted item - the fields of BAPI_PHYSINV_COUNT_ITEMS this class fills
    TYPES:
      BEGIN OF ty_s_count_item,
        item       TYPE n LENGTH 3,
        material   TYPE c LENGTH 40,
        batch      TYPE c LENGTH 10,
        entry_qnt  TYPE p LENGTH 13 DECIMALS 3,
        entry_uom  TYPE c LENGTH 3,
        zero_count TYPE c LENGTH 1,
      END OF ty_s_count_item.
    TYPES ty_t_count_item TYPE STANDARD TABLE OF ty_s_count_item WITH EMPTY KEY.

    " a counted serial number - fields of BAPI_PHYSINV_SERIALNUMBERS
    TYPES:
      BEGIN OF ty_s_count_serial,
        item     TYPE n LENGTH 3,
        serialno TYPE c LENGTH 18,
      END OF ty_s_count_serial.
    TYPES ty_t_count_serial TYPE STANDARD TABLE OF ty_s_count_serial WITH EMPTY KEY.

    " the number and the fiscal year of a document, as they are stored
    TYPES ty_iblnr TYPE c LENGTH 10.
    TYPES ty_gjahr TYPE n LENGTH 4.
ENDCLASS.


CLASS zcerp_cl_im_cnt_source_live IMPLEMENTATION.

  METHOD zcerp_if_im_cnt_source~documents_read.

    DATA lt_iblnr   TYPE zabaputil_cl_util_util_context=>ty_t_range.
    DATA lt_open    TYPE zabaputil_cl_util_util_context=>ty_t_range.
    DATA lt_bapiret TYPE zabaputil_cl_util_util_context=>ty_t_bapiret.
    DATA lv_error   TYPE abap_bool.

    CLEAR: documents, messages.

    " a document number as typed and with leading zeros to ten places, as
    " it is stored
    lt_iblnr = filter-document.
    INSERT LINES OF zabaputil_cl_util_util_context=>range_alpha_in( filter-document ) INTO TABLE lt_iblnr.
    SORT lt_iblnr BY sign option low high.
    DELETE ADJACENT DUPLICATES FROM lt_iblnr COMPARING sign option low high.

    IF lt_iblnr IS INITIAL AND filter-plant IS INITIAL.
      INSERT `Enter a plant or an inventory document.` INTO TABLE messages.
      RETURN.
    ENDIF.

    zabaputil_cl_bus_factory=>mm_inv( )->read_list( EXPORTING it_iblnr    = lt_iblnr
                                                              it_werks    = filter-plant
                                                              it_lgort    = filter-location
                                                              iv_max_rows = c_max_documents
                                                    IMPORTING et_ikpf     = DATA(lt_ikpf)
                                                              ev_is_error = lv_error
                                                              et_bapiret  = lt_bapiret ).
    IF lv_error = abap_true.
      messages = zabaputil_cl_util_util_context=>msg_get_texts( lt_bapiret ).
      RETURN.
    ENDIF.

    " what is posted is done: only the documents still to count
    LOOP AT lt_ikpf INTO DATA(ls_ikpf) WHERE dstat IS INITIAL.
      INSERT VALUE #( document = zabaputil_cl_util_util_context=>conv_alpha_out( ls_ikpf-iblnr )
                      year     = ls_ikpf-gjahr
                      plant    = ls_ikpf-werks
                      location = ls_ikpf-lgort ) INTO TABLE documents.
      INSERT VALUE #( sign   = `I`
                      option = `EQ`
                      low    = ls_ikpf-iblnr ) INTO TABLE lt_open.
    ENDLOOP.
    IF lt_open IS INITIAL.
      RETURN.
    ENDIF.

    " the progress of every document, from its items
    zabaputil_cl_bus_factory=>mm_inv( )->read_items_list( EXPORTING it_iblnr    = lt_open
                                                          IMPORTING et_iseg     = DATA(lt_iseg)
                                                                    ev_is_error = lv_error
                                                                    et_bapiret  = lt_bapiret ).
    IF lv_error = abap_true.
      messages = zabaputil_cl_util_util_context=>msg_get_texts( lt_bapiret ).
      RETURN.
    ENDIF.

    LOOP AT documents ASSIGNING FIELD-SYMBOL(<ls_document>).
      LOOP AT lt_iseg INTO DATA(ls_iseg) WHERE gjahr = <ls_document>-year AND xloek IS INITIAL.
        IF zabaputil_cl_util_util_context=>conv_alpha_out( ls_iseg-iblnr ) <> <ls_document>-document.
          CONTINUE.
        ENDIF.
        <ls_document>-items = <ls_document>-items + 1.
        IF ls_iseg-xzael = abap_true.
          <ls_document>-counted = <ls_document>-counted + 1.
        ENDIF.
      ENDLOOP.
    ENDLOOP.

    SORT documents BY plant location document.

  ENDMETHOD.

  METHOD zcerp_if_im_cnt_source~document_read.

    DATA lv_iblnr   TYPE ty_iblnr.
    DATA lv_gjahr   TYPE ty_gjahr.
    DATA lt_matnr   TYPE zabaputil_cl_util_util_context=>ty_t_range.
    DATA lt_werks   TYPE zabaputil_cl_util_util_context=>ty_t_range.
    DATA lt_bapiret TYPE zabaputil_cl_util_util_context=>ty_t_bapiret.
    DATA lv_error   TYPE abap_bool.

    CLEAR: header, items, messages.

    lv_iblnr = zabaputil_cl_util_util_context=>conv_alpha_in( condense( document ) ).
    lv_gjahr = year.
    zabaputil_cl_bus_factory=>mm_inv( )->read( EXPORTING iv_iblnr    = lv_iblnr
                                                         iv_gjahr    = lv_gjahr
                                               IMPORTING es_ikpf     = DATA(ls_ikpf)
                                                         et_iseg     = DATA(lt_iseg)
                                                         ev_is_error = lv_error
                                                         et_bapiret  = lt_bapiret ).
    IF lv_error = abap_true.
      messages = zabaputil_cl_util_util_context=>msg_get_texts( lt_bapiret ).
      RETURN.
    ENDIF.
    IF ls_ikpf-dstat IS NOT INITIAL.
      INSERT |Inventory document { zabaputil_cl_util_util_context=>conv_alpha_out( ls_ikpf-iblnr ) }/{ ls_ikpf-gjahr } is posted already.| INTO TABLE messages.
      RETURN.
    ENDIF.

    header = VALUE #( document = zabaputil_cl_util_util_context=>conv_alpha_out( ls_ikpf-iblnr )
                      year     = ls_ikpf-gjahr
                      plant    = ls_ikpf-werks
                      location = ls_ikpf-lgort ).

    LOOP AT lt_iseg INTO DATA(ls_iseg) WHERE xloek IS INITIAL.
      INSERT VALUE #( item     = ls_iseg-zeili
                      material = ls_iseg-matnr
                      batch    = ls_iseg-charg
                      quantity = ls_iseg-menge
                      unit     = ls_iseg-meins
                      counted  = ls_iseg-xzael
                      zero     = ls_iseg-xnull ) INTO TABLE items.
      header-items = header-items + 1.
      IF ls_iseg-xzael = abap_true.
        header-counted = header-counted + 1.
      ENDIF.
      IF NOT line_exists( lt_matnr[ low = ls_iseg-matnr ] ).
        INSERT VALUE #( sign   = `I`
                        option = `EQ`
                        low    = ls_iseg-matnr ) INTO TABLE lt_matnr.
      ENDIF.
    ENDLOOP.
    IF lt_matnr IS INITIAL.
      RETURN.
    ENDIF.

    " the texts, and which materials need serial numbers in this plant
    zabaputil_cl_bus_factory=>mm_mat( )->read_texts( EXPORTING it_matnr = lt_matnr
                                                     IMPORTING et_makt  = DATA(lt_makt) ).
    INSERT VALUE #( sign   = `I`
                    option = `EQ`
                    low    = ls_ikpf-werks ) INTO TABLE lt_werks.
    zabaputil_cl_bus_factory=>mm_mat( )->read_plant_list( EXPORTING it_matnr = lt_matnr
                                                                    it_werks = lt_werks
                                                          IMPORTING et_marc  = DATA(lt_marc) ).

    LOOP AT items ASSIGNING FIELD-SYMBOL(<ls_item>).
      LOOP AT lt_makt INTO DATA(ls_makt) WHERE matnr = <ls_item>-material.
        <ls_item>-description = ls_makt-maktx.
        EXIT.
      ENDLOOP.
      LOOP AT lt_marc INTO DATA(ls_marc) WHERE matnr = <ls_item>-material.
        <ls_item>-serial_required = xsdbool( ls_marc-sernp IS NOT INITIAL ).
        EXIT.
      ENDLOOP.
      <ls_item>-material = zabaputil_cl_util_util_context=>conv_alpha_out( <ls_item>-material ).
    ENDLOOP.

  ENDMETHOD.

  METHOD zcerp_if_im_cnt_source~material_read.

    DATA lv_matnr   TYPE c LENGTH 40.
    DATA lv_werks   TYPE c LENGTH 4.
    DATA lt_bapiret TYPE zabaputil_cl_util_util_context=>ty_t_bapiret.
    DATA lv_error   TYPE abap_bool.

    CLEAR: result, messages.

    lv_matnr = zabaputil_cl_util_util_context=>conv_alpha_in( iv_value = to_upper( material ) iv_length = 18 ).
    lv_werks = to_upper( condense( plant ) ).
    zabaputil_cl_bus_factory=>mm_mat( )->read( EXPORTING iv_matnr    = lv_matnr
                                                         iv_werks    = lv_werks
                                               IMPORTING es_mara     = DATA(ls_mara)
                                                         es_marc     = DATA(ls_marc)
                                                         ev_is_error = lv_error
                                                         et_bapiret  = lt_bapiret ).
    IF lv_error = abap_true OR ls_mara-matnr IS INITIAL.
      messages = zabaputil_cl_util_util_context=>msg_get_texts( lt_bapiret ).
      IF messages IS INITIAL.
        INSERT |Material { material } does not exist.| INTO TABLE messages.
      ENDIF.
      RETURN.
    ENDIF.

    zabaputil_cl_bus_factory=>mm_mat( )->read_description( EXPORTING iv_matnr = lv_matnr
                                                           IMPORTING ev_maktx = DATA(lv_maktx) ).

    result = VALUE #( material        = zabaputil_cl_util_util_context=>conv_alpha_out( ls_mara-matnr )
                      description     = lv_maktx
                      unit            = ls_mara-meins
                      serial_required = xsdbool( ls_marc-sernp IS NOT INITIAL ) ).

  ENDMETHOD.

  METHOD zcerp_if_im_cnt_source~serial_check.

    DATA lv_matnr   TYPE c LENGTH 40.
    DATA lv_sernr   TYPE c LENGTH 18.
    DATA lt_bapiret TYPE zabaputil_cl_util_util_context=>ty_t_bapiret.
    DATA lv_error   TYPE abap_bool.

    CLEAR: known, messages.

    lv_matnr = zabaputil_cl_util_util_context=>conv_alpha_in( iv_value = to_upper( material ) iv_length = 18 ).
    lv_sernr = to_upper( condense( serial ) ).
    zabaputil_cl_bus_factory=>sd_serial( )->read( EXPORTING iv_matnr    = lv_matnr
                                                            iv_sernr    = lv_sernr
                                                  IMPORTING es_equi     = DATA(ls_equi)
                                                            ev_is_error = lv_error
                                                            et_bapiret  = lt_bapiret ).
    known = xsdbool( lv_error = abap_false AND ls_equi-equnr IS NOT INITIAL ).

  ENDMETHOD.

  METHOD zcerp_if_im_cnt_source~item_add.

    CLEAR: item, is_error, messages.

    " business-api has no method that adds an item to a physical inventory
    " document
    is_error = abap_true.
    INSERT |{ material } cannot be added yet: appending an item | &&
           |to an inventory document is missing in business-api.| INTO TABLE messages.

  ENDMETHOD.

  METHOD zcerp_if_im_cnt_source~count_post.

    DATA lv_iblnr   TYPE ty_iblnr.
    DATA lv_gjahr   TYPE ty_gjahr.
    DATA lt_count   TYPE ty_t_count_item.
    DATA ls_count   LIKE LINE OF lt_count.
    DATA lt_bapiret TYPE zabaputil_cl_util_util_context=>ty_t_bapiret.
    DATA lt_serial  TYPE ty_t_count_serial.
    DATA ls_serial  LIKE LINE OF lt_serial.

    CLEAR: is_error, messages.

    IF items IS INITIAL.
      RETURN.
    ENDIF.

    lv_iblnr = zabaputil_cl_util_util_context=>conv_alpha_in( condense( document ) ).
    lv_gjahr = year.

    LOOP AT items INTO DATA(ls_item).
      CLEAR ls_count.
      ls_count-item       = ls_item-item.
      ls_count-batch      = ls_item-batch.
      ls_count-entry_qnt  = COND #( WHEN ls_item-zero = abap_true THEN 0 ELSE ls_item-quantity ).
      ls_count-entry_uom  = ls_item-unit.
      ls_count-zero_count = ls_item-zero.
      " the row carries MATERIAL only: business-api moves it into MATERIAL_LONG where
      " the structure of the system has that field
      ls_count-material   = zabaputil_cl_util_util_context=>conv_alpha_in( iv_value  = to_upper( ls_item-material )
                                                                           iv_length = 18 ).
      INSERT ls_count INTO TABLE lt_count.
      LOOP AT ls_item-serials INTO DATA(lv_serial).
        CLEAR ls_serial.
        ls_serial-item     = ls_item-item.
        ls_serial-serialno = lv_serial.
        INSERT ls_serial INTO TABLE lt_serial.
      ENDLOOP.
    ENDLOOP.

    zabaputil_cl_bus_factory=>mm_inv( )->count( EXPORTING iv_iblnr    = lv_iblnr
                                                          iv_gjahr    = lv_gjahr
                                                          iv_date     = zabaputil_cl_util_util_context=>time_get_user_now( )-date
                                                          it_item     = lt_count
                                                          it_serial   = lt_serial
                                                          iv_commit   = abap_true
                                                IMPORTING ev_is_error = is_error
                                                          et_bapiret  = lt_bapiret ).
    IF is_error = abap_true.
      messages = zabaputil_cl_util_util_context=>msg_get_texts( lt_bapiret ).
    ENDIF.

  ENDMETHOD.

ENDCLASS.
