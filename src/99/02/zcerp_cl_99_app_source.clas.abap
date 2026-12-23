"! Showcase entry points always use the embedded business-api mock.
"! Sample postings persist between roundtrips until the app resets them.
CLASS zcerp_cl_99_app_source DEFINITION
  PUBLIC
  FINAL
  CREATE PUBLIC
  GLOBAL FRIENDS zcerp_cl_99_app zcerp_cl_99_mob_app.

  PUBLIC SECTION.

    "! the value of the start parameter source that asks for the sample data
    CONSTANTS c_demo TYPE string VALUE `demo`.

    "! The start parameter asks for the sample data.
    CLASS-METHODS is_demo
      IMPORTING
        kind          TYPE clike
      RETURNING
        VALUE(result) TYPE abap_bool.

    "! The value of a parameter of the user logged on (SU3), such as WRK the
    "! plant or /SCWM/LGN the warehouse number - read through business-api,
    "! so on the sample data those of the test data.
    "! @parameter id     | the parameter ID
    "! @parameter result | its value; empty when the user has none
    CLASS-METHODS user_parameter
      IMPORTING
        id            TYPE clike
      RETURNING
        VALUE(result) TYPE string.

    "! The value an app starts with, from the mock of business-api
    "! (zabaputil_cl_bus_mock=>sample_start) - it answers only on the sample
    "! data, on the system nothing.
    "! @parameter key    | the key of the mock, such as EWM_LIFT_STORAGE_TYPE
    "! @parameter result | the value; empty on the system
    CLASS-METHODS sample_start
      IMPORTING
        key           TYPE clike
      RETURNING
        VALUE(result) TYPE string.

    "! The rows an input table of an app starts with, from the mock of
    "! business-api (zabaputil_cl_bus_mock=>sample_rows) - field by field,
    "! only on the sample data, on the system nothing.
    "! @parameter key    | the key of the mock, such as IM_GM_LINES
    "! @parameter result | the fields of the rows; empty on the system
    CLASS-METHODS sample_rows
      IMPORTING
        key           TYPE clike
      RETURNING
        VALUE(result) TYPE zabaputil_cl_bus_mock=>ty_t_sample_cell.

  PROTECTED SECTION.
  PRIVATE SECTION.

    "! Brings the sample data back to their initial state - what the common
    "! entry does when an app starts, so every session begins with the same
    "! warehouse.
    CLASS-METHODS reset ##CALLED.

ENDCLASS.


CLASS zcerp_cl_99_app_source IMPLEMENTATION.

  METHOD is_demo.

    result = xsdbool( to_lower( condense( |{ kind }| ) ) = c_demo ).

  ENDMETHOD.

  METHOD reset.

    zabaputil_cl_bus_mock=>reset( ).

  ENDMETHOD.

  METHOD user_parameter.

    DATA lt_parameter TYPE zabaputil_if_bus_ca_user=>ty_t_parameter.

    zabaputil_cl_bus_factory=>ca_user( )->read_parameters( IMPORTING et_parameter = lt_parameter ).
    DATA(lv_id) = to_upper( condense( |{ id }| ) ).
    LOOP AT lt_parameter INTO DATA(ls_parameter).
      IF to_upper( condense( |{ ls_parameter-parid }| ) ) = lv_id.
        result = condense( |{ ls_parameter-parva }| ).
        RETURN.
      ENDIF.
    ENDLOOP.

  ENDMETHOD.

  METHOD sample_start.

    result = zabaputil_cl_bus_mock=>sample_start( key ).

  ENDMETHOD.

  METHOD sample_rows.

    result = zabaputil_cl_bus_mock=>sample_rows( key ).

  ENDMETHOD.

ENDCLASS.
