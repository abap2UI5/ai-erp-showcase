"! <p class="shorttext synchronized" lang="en">Warehouse monitor - which source to read</p>
"!
"! The one place the monitor's data source is built: the stock of the
"! system (<em>zcerp_cl_ewm_whm_live_source</em>), and what was maintained
"! in the monitor laid on top (<em>zcerp_cl_ewm_whm_source_master</em>).
"!
"! There is one source for the system and the sample: with the start
"! parameter <em>?source=demo</em> the common entry of the apps
"! (<em>zcerp_cl_99_app</em>) sets the mode first in every roundtrip, and
"! business-api answers from its mock - the block storage hall of its sample
"! warehouse W100.
CLASS zcerp_cl_ewm_whm_sources DEFINITION
  PUBLIC
  FINAL
  CREATE PUBLIC .

  PUBLIC SECTION.

    TYPES:
      "! what the monitor and its two screens show: the source, the
      "! calculation on it and the advice on top
      BEGIN OF ty_s_model,
        source TYPE REF TO zcerp_if_ewm_whm_source,
        calc   TYPE REF TO zcerp_cl_ewm_whm_calc,
        advice TYPE REF TO zcerp_cl_ewm_whm_advice,
        "! initial: read; else why the data cannot be read, for the user
        error  TYPE string,
      END OF ty_s_model.

    "! Reads the source and runs the calculation and the advice on it, on
    "! the date of the user. When the system's data cannot be read - a view
    "! missing, no access - error says why, rather than a dump: the app
    "! tells the user and offers the sample instead.
    "! @parameter old_days | stock that lies longer is old
    CLASS-METHODS load
      IMPORTING
        old_days      TYPE i DEFAULT 90
      RETURNING
        VALUE(result) TYPE ty_s_model.

    "! The source of the monitor - the system's, or the mock of business-api
    "! when the common entry (zcerp_cl_99_app) asked for the sample data
    CLASS-METHODS get
      RETURNING
        VALUE(result) TYPE REF TO zcerp_if_ewm_whm_source.

    "! What the user reads when the data cannot be read.
    CLASS-METHODS failure_text
      IMPORTING
        error         TYPE REF TO cx_root
      RETURNING
        VALUE(result) TYPE string.

  PROTECTED SECTION.
  PRIVATE SECTION.
    " A single daily snapshot shared by the three read-only monitor views.
    CLASS-DATA initial_model TYPE ty_s_model.
    CLASS-DATA initial_date TYPE d.
ENDCLASS.


CLASS zcerp_cl_ewm_whm_sources IMPLEMENTATION.

  METHOD get.

    result = NEW zcerp_cl_ewm_whm_source_master( NEW zcerp_cl_ewm_whm_live_source( ) ).

  ENDMETHOD.

  METHOD load.

    TRY.
        DATA(ls_now) = zabaputil_cl_util_util_context=>time_get_user_now( ).
        DATA(reuse) = xsdbool( old_days = 90 AND zabaputil_cl_bus_mock=>warehouse_pristine = abap_true ).
        IF reuse = abap_true AND initial_date = ls_now-date AND initial_model-calc IS BOUND.
          result = initial_model.
          RETURN.
        ENDIF.
        result-source = get( ).
        result-calc   = NEW zcerp_cl_ewm_whm_calc( result-source ).
        result-calc->run( key_date = ls_now-date
                          old_days = old_days ).
        result-advice = NEW zcerp_cl_ewm_whm_advice( source = result-source
                                                     calc   = result-calc ).
        result-advice->run( key_date = ls_now-date
                            old_days = old_days ).
        IF reuse = abap_true AND zabaputil_cl_bus_mock=>warehouse_pristine = abap_true.
          initial_model = result.
          initial_date = ls_now-date.
        ENDIF.
      CATCH cx_root INTO DATA(lx_error).
        CLEAR result.
        result-error = failure_text( lx_error ).
    ENDTRY.

  ENDMETHOD.

  METHOD failure_text.

    result = |The warehouse data cannot be read: { error->get_text( ) }|.

  ENDMETHOD.

ENDCLASS.
