"! <p class="shorttext synchronized" lang="en">Warehouse monitor - tasks at a lane</p>
"!
"! The notes that used to live on a sheet of their own: something to do at a
"! lane, who does it, and whether it is done. Kept in table ZCERP_EWM_TASK,
"! read and written through business-api (zabaputil_if_bus_ca_table); its
"! mock starts without tasks.
CLASS zcerp_cl_ewm_whm_tasks DEFINITION
  PUBLIC
  FINAL
  CREATE PUBLIC .

  PUBLIC SECTION.

    TYPES:
      BEGIN OF ty_s_task,
        task_id TYPE string,
        lane    TYPE string,
        text    TYPE string,
        owner   TYPE string,
        done    TYPE abap_bool,
        created TYPE d,
      END OF ty_s_task.
    TYPES ty_t_task TYPE STANDARD TABLE OF ty_s_task WITH EMPTY KEY.

    "! All tasks: the open ones first, the newest on top.
    CLASS-METHODS read
      RETURNING
        VALUE(result) TYPE ty_t_task.

    "! A new task at a lane. Without a text nothing is kept.
    CLASS-METHODS add
      IMPORTING
        lane  TYPE string
        text  TYPE string
        owner TYPE string OPTIONAL.

    "! Done becomes open, open becomes done.
    CLASS-METHODS toggle
      IMPORTING
        task_id TYPE string.

  PROTECTED SECTION.
  PRIVATE SECTION.

    TYPES ty_t_kept TYPE STANDARD TABLE OF zcerp_ewm_task WITH EMPTY KEY.

    "! The table of the tasks
    CONSTANTS c_table TYPE string VALUE `ZCERP_EWM_TASK`.

    "! Every task kept
    CLASS-METHODS kept
      RETURNING
        VALUE(result) TYPE ty_t_kept.

    "! The mock of the table starts without tasks
    CLASS-METHODS sample_register.

ENDCLASS.


CLASS zcerp_cl_ewm_whm_tasks IMPLEMENTATION.

  METHOD read.

    result = VALUE #( FOR ls_kept IN kept( )
                      ( task_id = ls_kept-task_id
                        lane    = ls_kept-lane
                        text    = ls_kept-text
                        owner   = ls_kept-owner
                        done    = ls_kept-done
                        created = ls_kept-created ) ).

    SORT result BY done ASCENDING task_id DESCENDING.

  ENDMETHOD.

  METHOD add.

    DATA(lv_text) = condense( text ).
    IF lv_text IS INITIAL.
      RETURN.
    ENDIF.

    " the id is the moment it was written down, and a counter for two in
    " the same second
    DATA(lv_number) = |{ ( lines( kept( ) ) + 1 ) MOD 10000 }|.
    WHILE strlen( lv_number ) < 4.
      lv_number = |0{ lv_number }|.
    ENDWHILE.

    DATA(ls_now) = zabaputil_cl_util_util_context=>time_get_user_now( ).
    DATA(ls_kept) = VALUE zcerp_ewm_task( task_id = |{ ls_now-date }{ ls_now-time }{ lv_number }|
                                         lane    = lane
                                         text    = lv_text
                                         owner   = owner
                                         created = ls_now-date ).

    sample_register( ).
    zabaputil_cl_bus_factory=>ca_table( )->modify( iv_table  = c_table
                                                   it_data   = VALUE ty_t_kept( ( ls_kept ) )
                                                   iv_commit = abap_true ).

  ENDMETHOD.

  METHOD toggle.

    DATA(lt_kept) = kept( ).
    READ TABLE lt_kept INTO DATA(ls_kept) WITH KEY task_id = task_id.
    IF sy-subrc <> 0.
      RETURN.
    ENDIF.

    ls_kept-done = xsdbool( ls_kept-done = abap_false ).

    zabaputil_cl_bus_factory=>ca_table( )->modify( iv_table  = c_table
                                                   it_data   = VALUE ty_t_kept( ( ls_kept ) )
                                                   iv_commit = abap_true ).

  ENDMETHOD.

  METHOD kept.

    " no task yet is no error
    sample_register( ).
    zabaputil_cl_bus_factory=>ca_table( )->read( EXPORTING iv_table = c_table
                                                 IMPORTING et_data  = result ).

  ENDMETHOD.

  METHOD sample_register.

    zabaputil_cl_bus_mock=>table_sample_set( iv_table = c_table
                                             it_key   = VALUE #( ( `TASK_ID` ) )
                                             it_data  = VALUE ty_t_kept( ) ).

  ENDMETHOD.

ENDCLASS.
