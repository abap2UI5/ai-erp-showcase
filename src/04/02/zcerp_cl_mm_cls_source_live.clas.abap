"! <p class="shorttext synchronized" lang="en">Classify materials - live source</p>
"!
"! Reads and saves through business-api: the materials
"! (zabaputil_if_bus_mm_mat=>read_list, read_texts), the classes of a
"! material (zabaputil_if_bus_ca_classif=>read_classes), the
"! characteristics of a class (read_class), the values of a material
"! (read), the materials of a class (read_objects) and the new values
"! (change). Not confirmed on a system.
CLASS zcerp_cl_mm_cls_source_live DEFINITION
  PUBLIC
  FINAL
  CREATE PUBLIC.

  PUBLIC SECTION.
    INTERFACES zcerp_if_mm_cls_source.

    "! At most that many materials are read
    CONSTANTS c_max_rows TYPE i VALUE 2000.

  PROTECTED SECTION.
  PRIVATE SECTION.
    "! The short texts of materials
    METHODS texts_of
      IMPORTING
        matnr         TYPE zabaputil_cl_util_util_context=>ty_t_range
      RETURNING
        VALUE(result) TYPE zabaputil_if_bus_mm_mat=>ty_t_makt.

ENDCLASS.


CLASS zcerp_cl_mm_cls_source_live IMPLEMENTATION.

  METHOD texts_of.

    IF matnr IS INITIAL.
      RETURN.
    ENDIF.
    zabaputil_cl_bus_factory=>mm_mat( )->read_texts( EXPORTING it_matnr = matnr
                                                     IMPORTING et_makt  = result ).

  ENDMETHOD.

  METHOD zcerp_if_mm_cls_source~materials_find.

    CLEAR: materials, messages.

    zabaputil_cl_bus_factory=>mm_mat( )->read_list( EXPORTING iv_max_rows = c_max_rows
                                                    IMPORTING et_mara     = DATA(lt_mara)
                                                              ev_is_error = DATA(lv_error)
                                                              et_bapiret  = DATA(lt_bapiret) ).
    IF lv_error = abap_true.
      messages = zabaputil_cl_util_util_context=>msg_get_texts( lt_bapiret ).
      RETURN.
    ENDIF.

    DATA(lt_matnr) = VALUE zabaputil_cl_util_util_context=>ty_t_range( ).
    LOOP AT lt_mara INTO DATA(ls_mara).
      INSERT VALUE #( sign = `I` option = `EQ` low = ls_mara-matnr ) INTO TABLE lt_matnr.
    ENDLOOP.
    DATA(lt_makt) = texts_of( lt_matnr ).

    DATA(lv_search) = to_upper( condense( search ) ).
    LOOP AT lt_mara INTO ls_mara.
      DATA(lv_text) = condense( VALUE #( lt_makt[ matnr = ls_mara-matnr ]-maktx OPTIONAL ) ).
      IF lv_search IS NOT INITIAL
         AND find( val = to_upper( ls_mara-matnr ) sub = lv_search ) < 0
         AND find( val = to_upper( lv_text ) sub = lv_search ) < 0.
        CONTINUE.
      ENDIF.
      INSERT VALUE #( material = condense( ls_mara-matnr )
                      text     = lv_text ) INTO TABLE materials.
    ENDLOOP.
    SORT materials BY material.

  ENDMETHOD.

  METHOD zcerp_if_mm_cls_source~classes_read.

    CLEAR: classes, messages.

    zabaputil_cl_bus_factory=>ca_classif( )->read_classes( EXPORTING iv_objectkey   = to_upper( condense( material ) )
                                                                     iv_objecttable = `MARA`
                                                                     iv_classtype   = zcerp_if_mm_cls_source=>c_class_type
                                                           IMPORTING et_alloc       = DATA(lt_alloc)
                                                                     ev_is_error    = DATA(lv_error)
                                                                     et_bapiret     = DATA(lt_bapiret) ).
    IF lv_error = abap_true.
      messages = zabaputil_cl_util_util_context=>msg_get_texts( lt_bapiret ).
      RETURN.
    ENDIF.

    LOOP AT lt_alloc INTO DATA(ls_alloc).
      INSERT VALUE #( class = condense( ls_alloc-classnum )
                      text  = condense( ls_alloc-descript ) ) INTO TABLE classes.
    ENDLOOP.

  ENDMETHOD.

  METHOD zcerp_if_mm_cls_source~class_read.

    CLEAR: chars, allowed, messages.

    zabaputil_cl_bus_factory=>ca_classif( )->read_class( EXPORTING iv_classnum  = to_upper( condense( class ) )
                                                                   iv_classtype = zcerp_if_mm_cls_source=>c_class_type
                                                         IMPORTING et_char      = DATA(lt_char)
                                                                   et_value     = DATA(lt_value)
                                                                   ev_is_error  = DATA(lv_error)
                                                                   et_bapiret   = DATA(lt_bapiret) ).
    IF lv_error = abap_true.
      messages = zabaputil_cl_util_util_context=>msg_get_texts( lt_bapiret ).
      RETURN.
    ENDIF.

    LOOP AT lt_char INTO DATA(ls_char).
      INSERT VALUE #( name      = condense( ls_char-name_char )
                      text      = condense( ls_char-descr_char )
                      data_type = COND #( WHEN ls_char-data_type = 'NUM' THEN zcerp_if_mm_cls_source=>cs_type-num
                                          ELSE zcerp_if_mm_cls_source=>cs_type-char )
                      digits    = ls_char-number_digits
                      decimals  = ls_char-number_decimals
                      unit      = condense( ls_char-unit )
                      required  = xsdbool( ls_char-entry_required IS NOT INITIAL ) ) INTO TABLE chars.
    ENDLOOP.
    LOOP AT lt_value INTO DATA(ls_value).
      INSERT VALUE #( name  = condense( ls_value-name_char )
                      value = condense( ls_value-char_value )
                      text  = condense( ls_value-descr_cval ) ) INTO TABLE allowed.
    ENDLOOP.

  ENDMETHOD.

  METHOD zcerp_if_mm_cls_source~values_read.

    DATA lv_number TYPE p LENGTH 13 DECIMALS 3.

    CLEAR: values, messages.

    zabaputil_cl_bus_factory=>ca_classif( )->read( EXPORTING iv_objectkey   = to_upper( condense( material ) )
                                                             iv_objecttable = `MARA`
                                                             iv_classnum    = to_upper( condense( class ) )
                                                             iv_classtype   = zcerp_if_mm_cls_source=>c_class_type
                                                   IMPORTING et_num         = DATA(lt_num)
                                                             et_char        = DATA(lt_char)
                                                             ev_is_error    = DATA(lv_error)
                                                             et_bapiret     = DATA(lt_bapiret) ).
    IF lv_error = abap_true.
      messages = zabaputil_cl_util_util_context=>msg_get_texts( lt_bapiret ).
      RETURN.
    ENDIF.

    LOOP AT lt_char INTO DATA(ls_char).
      INSERT VALUE #( name  = condense( ls_char-charact )
                      value = condense( ls_char-value_char ) ) INTO TABLE values.
    ENDLOOP.
    LOOP AT lt_num INTO DATA(ls_num).
      " three decimals are enough for a characteristic of a material
      lv_number = ls_num-value_from.
      INSERT VALUE #( name  = condense( ls_num-charact )
                      value = zabaputil_cl_util_util_context=>conv_number_to_string_short( val         = lv_number
                                                                                           sep_decimal = ',' ) )
             INTO TABLE values.
    ENDLOOP.

  ENDMETHOD.

  METHOD zcerp_if_mm_cls_source~objects_read.

    CLEAR: materials, messages.

    zabaputil_cl_bus_factory=>ca_classif( )->read_objects( EXPORTING iv_classnum    = to_upper( condense( class ) )
                                                                     iv_classtype   = zcerp_if_mm_cls_source=>c_class_type
                                                                     iv_objecttable = `MARA`
                                                                     iv_max_rows    = c_max_rows
                                                           IMPORTING et_alloc       = DATA(lt_alloc)
                                                                     ev_is_error    = DATA(lv_error)
                                                                     et_bapiret     = DATA(lt_bapiret) ).
    IF lv_error = abap_true.
      messages = zabaputil_cl_util_util_context=>msg_get_texts( lt_bapiret ).
      RETURN.
    ENDIF.

    DATA(lt_matnr) = VALUE zabaputil_cl_util_util_context=>ty_t_range( ).
    LOOP AT lt_alloc INTO DATA(ls_alloc).
      INSERT VALUE #( sign = `I` option = `EQ` low = ls_alloc-object ) INTO TABLE lt_matnr.
    ENDLOOP.
    DATA(lt_makt) = texts_of( lt_matnr ).

    LOOP AT lt_alloc INTO ls_alloc.
      INSERT VALUE #( material = condense( ls_alloc-object )
                      text     = condense( VALUE #( lt_makt[ matnr = ls_alloc-object ]-maktx OPTIONAL ) ) )
             INTO TABLE materials.
    ENDLOOP.

  ENDMETHOD.

  METHOD zcerp_if_mm_cls_source~values_save.

    TYPES:
      BEGIN OF ty_s_num,
        charact    TYPE c LENGTH 30,
        value_from TYPE f,
        unit_from  TYPE c LENGTH 3,
      END OF ty_s_num.
    TYPES:
      BEGIN OF ty_s_char,
        charact    TYPE c LENGTH 30,
        value_char TYPE c LENGTH 30,
      END OF ty_s_char.
    DATA lt_num  TYPE STANDARD TABLE OF ty_s_num WITH EMPTY KEY.
    DATA lt_char TYPE STANDARD TABLE OF ty_s_char WITH EMPTY KEY.

    CLEAR: messages, is_error.

    LOOP AT values INTO DATA(ls_value) WHERE value IS NOT INITIAL.
      DATA(ls_char) = VALUE #( chars[ name = ls_value-name ] OPTIONAL ).
      IF ls_char-data_type = zcerp_if_mm_cls_source=>cs_type-num.
        INSERT VALUE #( charact    = ls_value-name
                        value_from = zabaputil_cl_util_util_context=>conv_string_to_number( ls_value-value )
                        unit_from  = ls_char-unit ) INTO TABLE lt_num.
      ELSE.
        INSERT VALUE #( charact    = ls_value-name
                        value_char = ls_value-value ) INTO TABLE lt_char.
      ENDIF.
    ENDLOOP.

    zabaputil_cl_bus_factory=>ca_classif( )->change( EXPORTING iv_objectkey   = to_upper( condense( material ) )
                                                               iv_objecttable = `MARA`
                                                               iv_classnum    = to_upper( condense( class ) )
                                                               iv_classtype   = zcerp_if_mm_cls_source=>c_class_type
                                                               it_num         = lt_num
                                                               it_char        = lt_char
                                                               iv_commit      = abap_true
                                                     IMPORTING ev_is_error    = is_error
                                                               et_bapiret     = DATA(lt_bapiret) ).
    messages = CORRESPONDING #( zabaputil_cl_util_util_context=>ui5_get_msg_t( lt_bapiret ) ).

  ENDMETHOD.

ENDCLASS.
