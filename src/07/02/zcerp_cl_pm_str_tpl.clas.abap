"! <p class="shorttext synchronized" lang="en">Structure of technical objects - the templates</p>
"!
"! What a plant of a type consists of: set up in the table zcerp_pm_str,
"! per
"! template one row with position 0000, the plant itself (its object type
"! and its text), and one row per component with the position of the
"! component it is part of (0000: the plant). The name of a template is the
"! object type of the equipments it is meant for: COMPR for a compressor.
"!
"! The table is read through business-api (zabaputil_if_bus_ca_table); its
"! mock answers with the rows of sample( ), registered on every read.
CLASS zcerp_cl_pm_str_tpl DEFINITION
  PUBLIC
  FINAL
  CREATE PUBLIC.

  PUBLIC SECTION.

    "! The position of the plant itself
    CONSTANTS c_head TYPE string VALUE `0000`.

    TYPES:
      BEGIN OF ty_s_row,
        template TYPE string,
        " four digits
        pos      TYPE string,
        parent   TYPE string,
        type     TYPE string,
        text     TYPE string,
      END OF ty_s_row.
    TYPES ty_t_row TYPE STANDARD TABLE OF ty_s_row WITH EMPTY KEY.

    TYPES:
      BEGIN OF ty_s_template,
        template   TYPE string,
        text       TYPE string,
        " the object type of the plant
        type       TYPE string,
        components TYPE i,
      END OF ty_s_template.
    TYPES ty_t_template TYPE STANDARD TABLE OF ty_s_template WITH EMPTY KEY.

    "! The name of the table of the templates
    CONSTANTS c_table TYPE string VALUE `ZCERP_PM_STR`.

    "! Every row set up - on the sample data the rows of the samples
    CLASS-METHODS rows
      RETURNING
        VALUE(result) TYPE ty_t_row.

    "! The templates of the rows
    CLASS-METHODS templates
      IMPORTING
        !rows         TYPE ty_t_row
      RETURNING
        VALUE(result) TYPE ty_t_template.

    "! The components of a template, in the order of their positions; a
    "! component whose parent is not part of it is left out
    CLASS-METHODS components
      IMPORTING
        !rows         TYPE ty_t_row
        template      TYPE string
      RETURNING
        VALUE(result) TYPE ty_t_row.

    "! The templates of the samples: a centrifugal pump, a screw compressor
    "! and a belt conveyor
    CLASS-METHODS sample
      RETURNING
        VALUE(result) TYPE ty_t_row.

  PROTECTED SECTION.
  PRIVATE SECTION.

    TYPES ty_t_db TYPE STANDARD TABLE OF zcerp_pm_str WITH EMPTY KEY.

    "! The rows of sample( ) for the mock of the table
    CLASS-METHODS sample_register.

ENDCLASS.


CLASS zcerp_cl_pm_str_tpl IMPLEMENTATION.

  METHOD rows.

    DATA lt_row TYPE ty_t_db.

    sample_register( ).
    zabaputil_cl_bus_factory=>ca_table( )->read( EXPORTING iv_table    = c_table
                                                 IMPORTING et_data     = lt_row
                                                           ev_is_error = DATA(lv_error) ).
    IF lv_error = abap_true.
      RETURN.
    ENDIF.
    SORT lt_row BY template pos.

    LOOP AT lt_row INTO DATA(ls_row).
      INSERT VALUE #( template = condense( ls_row-template )
                      pos      = ls_row-pos
                      parent   = ls_row-parent
                      type     = condense( ls_row-eqart )
                      text     = condense( ls_row-text ) ) INTO TABLE result.
    ENDLOOP.

  ENDMETHOD.

  METHOD sample_register.

    DATA lt_row TYPE ty_t_db.

    LOOP AT sample( ) INTO DATA(ls_sample).
      INSERT VALUE #( template = ls_sample-template
                      pos      = ls_sample-pos
                      parent   = ls_sample-parent
                      eqart    = ls_sample-type
                      text     = ls_sample-text ) INTO TABLE lt_row.
    ENDLOOP.
    zabaputil_cl_bus_mock=>table_sample_set( iv_table = c_table
                                             it_key   = VALUE #( ( `TEMPLATE` ) ( `POS` ) )
                                             it_data  = lt_row ).

  ENDMETHOD.

  METHOD templates.

    LOOP AT rows INTO DATA(ls_row) WHERE pos = c_head.
      INSERT VALUE #( template   = ls_row-template
                      text       = ls_row-text
                      type       = ls_row-type
                      components = lines( components( rows     = rows
                                                      template = ls_row-template ) ) ) INTO TABLE result.
    ENDLOOP.
    SORT result BY text.

  ENDMETHOD.

  METHOD components.

    DATA(lv_template) = template.
    DATA(lt_row) = rows.
    DELETE lt_row WHERE template <> lv_template OR pos = c_head.
    SORT lt_row BY pos.
    " a part of a part comes after it - its parent has to be there
    LOOP AT lt_row INTO DATA(ls_row).
      IF ls_row-parent = c_head OR ls_row-parent IS INITIAL OR line_exists( result[ pos = ls_row-parent ] ).
        IF ls_row-parent IS INITIAL.
          ls_row-parent = c_head.
        ENDIF.
        INSERT ls_row INTO TABLE result.
      ENDIF.
    ENDLOOP.

  ENDMETHOD.

  METHOD sample.

    result = VALUE #(
        ( template = `PUMP`   pos = `0000` parent = ``     type = `PUMP`    text = `Centrifugal pump with motor` )
        ( template = `PUMP`   pos = `0010` parent = `0000` type = `MOTOR`    text = `Electric motor` )
        ( template = `PUMP`   pos = `0020` parent = `0000` type = `COUPLING` text = `Coupling` )
        ( template = `PUMP`   pos = `0030` parent = `0000` type = `SEAL` text = `Mechanical seal` )
        ( template = `PUMP`   pos = `0040` parent = `0000` type = `LAGER`    text = `Bearing bracket` )
        ( template = `PUMP`   pos = `0041` parent = `0040` type = `LAGER`    text = `Rolling bearing drive side` )
        ( template = `PUMP`   pos = `0042` parent = `0040` type = `LAGER`    text = `Rolling bearing pump side` )
        ( template = `COMPR`   pos = `0000` parent = ``     type = `COMPR`    text = `Screw compressor` )
        ( template = `COMPR`   pos = `0010` parent = `0000` type = `MOTOR`    text = `Drive motor` )
        ( template = `COMPR`   pos = `0020` parent = `0000` type = `VERDICHT` text = `Compressor stage` )
        ( template = `COMPR`   pos = `0030` parent = `0000` type = `KUEHLER`  text = `Oil cooler` )
        ( template = `COMPR`   pos = `0040` parent = `0000` type = `FILTER`   text = `Intake filter` )
        ( template = `COMPR`   pos = `0050` parent = `0000` type = `ABSCHEID` text = `Oil separator` )
        ( template = `COMPR`   pos = `0051` parent = `0050` type = `FILTER`   text = `Separator cartridge` )
        ( template = `CONVEYOR` pos = `0000` parent = ``     type = `CONVEYOR`  text = `Belt conveyor` )
        ( template = `CONVEYOR` pos = `0010` parent = `0000` type = `PULLEY`   text = `Drive pulley` )
        ( template = `CONVEYOR` pos = `0011` parent = `0010` type = `GEARBOX` text = `Geared motor` )
        ( template = `CONVEYOR` pos = `0020` parent = `0000` type = `PULLEY`   text = `Return pulley` )
        ( template = `CONVEYOR` pos = `0030` parent = `0000` type = `BELT`     text = `Conveyor belt` )
        ( template = `CONVEYOR` pos = `0040` parent = `0000` type = `IDLER`    text = `Idler station` ) ).

  ENDMETHOD.

ENDCLASS.
