"! Mock of zabaputil_if_bus_ca_classif
"!
"! Reads and changes the classification of the materials of the test data of
"! zabaputil_cl_bus_mock (mm_md_get: classes, characteristics, their allowed
"! values and the values of the materials); the configuration comes from the
"! sample warehouse (ewm_get).
CLASS zabaputil_cl_bus_ca_classif_m DEFINITION
  PUBLIC
  FINAL
  CREATE PUBLIC.

  PUBLIC SECTION.

    INTERFACES zabaputil_if_bus_ca_classif.

  PROTECTED SECTION.
  PRIVATE SECTION.

    "! A field of a structure by its name, as text - initial when it has no such field
    METHODS field_get
      IMPORTING
        is_data       TYPE any
        iv_name       TYPE clike
      RETURNING
        VALUE(result) TYPE string.

    "! The index of the assignment of an object to a class - 0 when there is none
    METHODS alloc_find
      IMPORTING
        is_mm_md      TYPE zabaputil_cl_bus_mock=>ty_s_mm_md
        iv_objectkey  TYPE clike
        iv_classnum   TYPE clike
        iv_classtype  TYPE clike
      RETURNING
        VALUE(result) TYPE i.

ENDCLASS.


CLASS zabaputil_cl_bus_ca_classif_m IMPLEMENTATION.

  METHOD field_get.

    FIELD-SYMBOLS <lv_field> TYPE any.

    ASSIGN COMPONENT iv_name OF STRUCTURE is_data TO <lv_field>.
    IF sy-subrc = 0.
      result = condense( |{ <lv_field> }| ).
    ENDIF.

  ENDMETHOD.

  METHOD alloc_find.

    DATA(lv_object) = to_upper( condense( iv_objectkey ) ).
    DATA(lv_class) = to_upper( condense( iv_classnum ) ).
    DATA(lv_klart) = condense( iv_classtype ).
    LOOP AT is_mm_md-t_alloc INTO DATA(ls_alloc).
      IF condense( ls_alloc-objek ) = lv_object AND condense( ls_alloc-class ) = lv_class AND condense( ls_alloc-klart ) = lv_klart.
        result = sy-tabix.
        RETURN.
      ENDIF.
    ENDLOOP.

  ENDMETHOD.

  METHOD zabaputil_if_bus_ca_classif~read.

    CLEAR: et_num, et_char, et_curr, ev_is_error, et_bapiret.

    DATA(ls_mm_md) = zabaputil_cl_bus_mock=>mm_md_get( ).
    DATA(lv_object) = to_upper( condense( iv_objectkey ) ).
    DATA(lv_class) = to_upper( condense( iv_classnum ) ).

    IF alloc_find( is_mm_md     = ls_mm_md
                   iv_objectkey = iv_objectkey
                   iv_classnum  = iv_classnum
                   iv_classtype = iv_classtype ) = 0.
      zabaputil_cl_util_util_context=>bapi_msg_add_text( EXPORTING iv_text    = |Object { lv_object } is not assigned to class { lv_class }|
                                                         CHANGING  ct_bapiret = et_bapiret ).
    ELSE.
      LOOP AT ls_mm_md-t_value INTO DATA(ls_value) WHERE objek = lv_object AND class = lv_class.
        DATA(ls_char) = VALUE #( ls_mm_md-t_char[ class = lv_class name_char = ls_value-atnam ] OPTIONAL ).
        IF ls_char-data_type = 'NUM'.
          INSERT VALUE #( charact        = ls_value-atnam
                          value_from     = ls_value-atflv
                          value_relation = '1'
                          unit_from      = ls_char-unit
                          charact_descr  = ls_char-descr_char ) INTO TABLE et_num.
        ELSE.
          INSERT VALUE #( charact       = ls_value-atnam
                          value_char    = ls_value-atwrt
                          value_neutral = ls_value-atwrt
                          charact_descr = ls_char-descr_char ) INTO TABLE et_char.
        ENDIF.
      ENDLOOP.
    ENDIF.

    zabaputil_cl_util_util_context=>bapi_finish( CHANGING ct_bapiret  = et_bapiret
                                                          cv_is_error = ev_is_error ).

  ENDMETHOD.

  METHOD zabaputil_if_bus_ca_classif~change.

    DATA lt_value TYPE zabaputil_cl_bus_mock=>ty_t_mm_md_value.
    DATA lv_float TYPE f.
    FIELD-SYMBOLS <ls_row> TYPE any.

    CLEAR: ev_is_error, et_bapiret.

    DATA(ls_mm_md) = zabaputil_cl_bus_mock=>mm_md_get( ).
    DATA(lv_object) = to_upper( condense( iv_objectkey ) ).
    DATA(lv_class) = to_upper( condense( iv_classnum ) ).
    DATA(lv_klart) = condense( iv_classtype ).

    IF alloc_find( is_mm_md     = ls_mm_md
                   iv_objectkey = iv_objectkey
                   iv_classnum  = iv_classnum
                   iv_classtype = iv_classtype ) = 0.
      zabaputil_cl_util_util_context=>bapi_msg_add_text( EXPORTING iv_text    = |Object { lv_object } is not assigned to class { lv_class }|
                                                         CHANGING  ct_bapiret = et_bapiret ).
      zabaputil_cl_util_util_context=>bapi_finish( CHANGING ct_bapiret  = et_bapiret
                                                            cv_is_error = ev_is_error ).
      RETURN.
    ENDIF.

    " the character values: of the class, and one of the allowed values where it has some
    LOOP AT it_char ASSIGNING <ls_row>.
      DATA(lv_atnam) = to_upper( field_get( is_data = <ls_row>
                                            iv_name = 'CHARACT' ) ).
      DATA(lv_atwrt) = field_get( is_data = <ls_row>
                                  iv_name = 'VALUE_CHAR' ).
      IF lv_atwrt IS INITIAL.
        CONTINUE.
      ENDIF.
      DATA(ls_char) = VALUE #( ls_mm_md-t_char[ class = lv_class name_char = lv_atnam ] OPTIONAL ).
      IF ls_char IS INITIAL.
        zabaputil_cl_util_util_context=>bapi_msg_add_text( EXPORTING iv_text    = |Characteristic { lv_atnam } is not in class { lv_class }|
                                                           CHANGING  ct_bapiret = et_bapiret ).
        CONTINUE.
      ENDIF.
      IF line_exists( ls_mm_md-t_char_value[ name_char = lv_atnam ] ).
        lv_atwrt = to_upper( lv_atwrt ).
        IF NOT line_exists( ls_mm_md-t_char_value[ name_char = lv_atnam char_value = lv_atwrt ] ).
          zabaputil_cl_util_util_context=>bapi_msg_add_text( EXPORTING iv_text    = |Value { lv_atwrt } is not allowed for characteristic { lv_atnam }|
                                                             CHANGING  ct_bapiret = et_bapiret ).
          CONTINUE.
        ENDIF.
      ENDIF.
      INSERT VALUE #( objek = lv_object klart = lv_klart class = lv_class atnam = lv_atnam atwrt = lv_atwrt ) INTO TABLE lt_value.
    ENDLOOP.

    " the numeric values
    LOOP AT it_num ASSIGNING <ls_row>.
      lv_atnam = to_upper( field_get( is_data = <ls_row>
                                      iv_name = 'CHARACT' ) ).
      ls_char = VALUE #( ls_mm_md-t_char[ class = lv_class name_char = lv_atnam ] OPTIONAL ).
      IF ls_char IS INITIAL.
        zabaputil_cl_util_util_context=>bapi_msg_add_text( EXPORTING iv_text    = |Characteristic { lv_atnam } is not in class { lv_class }|
                                                           CHANGING  ct_bapiret = et_bapiret ).
        CONTINUE.
      ENDIF.
      ASSIGN COMPONENT 'VALUE_FROM' OF STRUCTURE <ls_row> TO FIELD-SYMBOL(<lv_from>).
      IF sy-subrc <> 0.
        CONTINUE.
      ENDIF.
      TRY.
          lv_float = <lv_from>.
        CATCH cx_root.
          zabaputil_cl_util_util_context=>bapi_msg_add_text( EXPORTING iv_text    = |Value of characteristic { lv_atnam } is not a number|
                                                             CHANGING  ct_bapiret = et_bapiret ).
          CONTINUE.
      ENDTRY.
      INSERT VALUE #( objek = lv_object klart = lv_klart class = lv_class atnam = lv_atnam atflv = lv_float ) INTO TABLE lt_value.
    ENDLOOP.

    " a required characteristic needs a value
    LOOP AT ls_mm_md-t_char INTO DATA(ls_required) WHERE class = lv_class AND entry_required = 'X'.
      IF NOT line_exists( lt_value[ atnam = ls_required-name_char ] ).
        zabaputil_cl_util_util_context=>bapi_msg_add_text( EXPORTING iv_text    = |Characteristic { ls_required-name_char } requires a value|
                                                           CHANGING  ct_bapiret = et_bapiret ).
      ENDIF.
    ENDLOOP.

    " the values given replace those of the object in the class
    IF zabaputil_cl_util_util_context=>bapi_check_is_error( et_bapiret ) = abap_false.
      DELETE ls_mm_md-t_value WHERE objek = lv_object AND class = lv_class.
      INSERT LINES OF lt_value INTO TABLE ls_mm_md-t_value.
      zabaputil_cl_bus_mock=>mm_md_set( is_mm_md  = ls_mm_md
                                        iv_commit = iv_commit ).
      zabaputil_cl_util_util_context=>bapi_msg_add_text( EXPORTING iv_text    = |Classification of { lv_object } in class { lv_class } changed|
                                                                   iv_type    = 'S'
                                                         CHANGING  ct_bapiret = et_bapiret ).
    ENDIF.

    zabaputil_cl_util_util_context=>bapi_finish( CHANGING ct_bapiret  = et_bapiret
                                                          cv_is_error = ev_is_error ).

  ENDMETHOD.

  METHOD zabaputil_if_bus_ca_classif~read_classes.

    CLEAR: et_alloc, ev_is_error, et_bapiret.

    DATA(ls_mm_md) = zabaputil_cl_bus_mock=>mm_md_get( ).
    DATA(lv_object) = to_upper( condense( iv_objectkey ) ).
    DATA(lv_obtab) = to_upper( condense( iv_objecttable ) ).
    DATA(lv_klart) = condense( iv_classtype ).

    LOOP AT ls_mm_md-t_alloc INTO DATA(ls_alloc) WHERE objek = lv_object AND obtab = lv_obtab AND klart = lv_klart.
      INSERT VALUE #( classtype = ls_alloc-klart
                      object    = ls_alloc-objek
                      classnum  = ls_alloc-class
                      status    = '1'
                      descript  = VALUE #( ls_mm_md-t_class[ klart = ls_alloc-klart class = ls_alloc-class ]-kschl OPTIONAL ) )
             INTO TABLE et_alloc.
    ENDLOOP.

    zabaputil_cl_util_util_context=>bapi_finish( CHANGING ct_bapiret  = et_bapiret
                                                          cv_is_error = ev_is_error ).

  ENDMETHOD.

  METHOD zabaputil_if_bus_ca_classif~read_objects.

    CLEAR: et_alloc, ev_is_error, et_bapiret.

    DATA(ls_mm_md) = zabaputil_cl_bus_mock=>mm_md_get( ).
    DATA(lv_class) = to_upper( condense( iv_classnum ) ).
    DATA(lv_obtab) = to_upper( condense( iv_objecttable ) ).
    DATA(lv_klart) = condense( iv_classtype ).

    LOOP AT ls_mm_md-t_alloc INTO DATA(ls_alloc) WHERE class = lv_class AND obtab = lv_obtab AND klart = lv_klart.
      INSERT VALUE #( classtype = ls_alloc-klart
                      object    = ls_alloc-objek
                      classnum  = ls_alloc-class
                      status    = '1'
                      descript  = VALUE #( ls_mm_md-t_class[ klart = ls_alloc-klart class = ls_alloc-class ]-kschl OPTIONAL ) )
             INTO TABLE et_alloc.
    ENDLOOP.
    SORT et_alloc BY object.
    IF iv_max_rows > 0 AND lines( et_alloc ) > iv_max_rows.
      DELETE et_alloc FROM iv_max_rows + 1.
    ENDIF.

    zabaputil_cl_util_util_context=>bapi_finish( CHANGING ct_bapiret  = et_bapiret
                                                          cv_is_error = ev_is_error ).

  ENDMETHOD.

  METHOD zabaputil_if_bus_ca_classif~read_class.

    CLEAR: et_char, et_value, ev_is_error, et_bapiret.

    DATA(ls_mm_md) = zabaputil_cl_bus_mock=>mm_md_get( ).
    DATA(lv_class) = to_upper( condense( iv_classnum ) ).
    DATA(lv_klart) = condense( iv_classtype ).

    IF NOT line_exists( ls_mm_md-t_class[ klart = lv_klart class = lv_class ] ).
      zabaputil_cl_util_util_context=>bapi_msg_add_text( EXPORTING iv_text    = |Class { lv_class } of class type { lv_klart } does not exist|
                                                         CHANGING  ct_bapiret = et_bapiret ).
    ELSE.
      LOOP AT ls_mm_md-t_char INTO DATA(ls_char) WHERE klart = lv_klart AND class = lv_class.
        INSERT CORRESPONDING #( ls_char ) INTO TABLE et_char.
        LOOP AT ls_mm_md-t_char_value INTO DATA(ls_value) WHERE name_char = ls_char-name_char.
          INSERT ls_value INTO TABLE et_value.
        ENDLOOP.
      ENDLOOP.
    ENDIF.

    zabaputil_cl_util_util_context=>bapi_finish( CHANGING ct_bapiret  = et_bapiret
                                                          cv_is_error = ev_is_error ).

  ENDMETHOD.

  METHOD zabaputil_if_bus_ca_classif~read_by_configuration.

    DATA lv_werks TYPE c LENGTH 4.
    DATA lt_atnam TYPE STANDARD TABLE OF string WITH EMPTY KEY.
    FIELD-SYMBOLS <ls_row>   TYPE any.
    FIELD-SYMBOLS <lv_atnam> TYPE any.

    CLEAR: et_values, ev_is_error, et_bapiret.

    lv_werks = to_upper( condense( iv_werks ) ).
    IF lv_werks IS INITIAL.
      zabaputil_cl_util_util_context=>bapi_msg_add_text( EXPORTING iv_text    = `Enter a plant`
                                                         CHANGING  ct_bapiret = et_bapiret ).
    ENDIF.

    " the characteristics asked for: rows with a field ATNAM, or the names themselves
    LOOP AT it_atnam ASSIGNING <ls_row>.
      IF cl_abap_typedescr=>describe_by_data( <ls_row> )->kind = cl_abap_typedescr=>kind_struct.
        ASSIGN COMPONENT 'ATNAM' OF STRUCTURE <ls_row> TO <lv_atnam>.
        IF sy-subrc <> 0.
          CONTINUE.
        ENDIF.
      ELSE.
        ASSIGN <ls_row> TO <lv_atnam>.
      ENDIF.
      INSERT to_upper( condense( |{ <lv_atnam> }| ) ) INTO TABLE lt_atnam.
    ENDLOOP.

    " the configuration is valid whenever it is asked for; a material without one is no
    " error
    LOOP AT zabaputil_cl_bus_mock=>ewm_get( )-t_config INTO DATA(ls_config) WHERE werks = lv_werks.
      IF zabaputil_cl_bus_mock=>range_match( iv_value = ls_config-matnr
                                             it_range = it_matnr ) = abap_false.
        CONTINUE.
      ENDIF.
      IF lt_atnam IS NOT INITIAL AND NOT line_exists( lt_atnam[ table_line = ls_config-atnam ] ).
        CONTINUE.
      ENDIF.
      INSERT VALUE #( matnr = ls_config-matnr
                      atnam = ls_config-atnam
                      atflv = ls_config-atflv ) INTO TABLE et_values.
    ENDLOOP.

    zabaputil_cl_util_util_context=>bapi_finish( CHANGING ct_bapiret  = et_bapiret
                                                          cv_is_error = ev_is_error ).

  ENDMETHOD.

ENDCLASS.
