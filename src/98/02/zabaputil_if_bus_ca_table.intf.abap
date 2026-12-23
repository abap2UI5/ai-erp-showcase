"! The tables an application brings itself - its settings, logs and rows of its own beside
"! the business objects of ERP. One interface for all of them: the table is named at the
"! call, a row is a structure of the caller's type with fields named like the columns.
"! Only a table of the customer namespace (Z, Y or a namespace /.../) is reached.
"!
"! The mock knows no table of an application: an application registers the initial rows of
"! each of its tables and their key with zabaputil_cl_bus_mock=>table_sample_set( ) - or an
"! object that makes them on the first read, with table_sample_lazy( ) - and the mock reads
"! and changes those, stored per user like every other area of the test data.
INTERFACE zabaputil_if_bus_ca_table
  PUBLIC.

    "! Reads rows of a table of the application (ABAP SQL, SELECT with a dynamic FROM)
    "! @parameter iv_table    | the name of the table, e.g. ZMY_SETTINGS
    "! @parameter it_selopt   | ranges by field name - empty: every row
    "! @parameter iv_max_rows | at most that many rows - 0: all
    "! @parameter et_data     | the rows, in the caller's row type: what the type has of the
    "!                          columns is filled, by name
    METHODS read
      IMPORTING
        iv_table    TYPE clike
        it_selopt   TYPE zabaputil_cl_util_util_context=>ty_t_filter_multi OPTIONAL
        iv_max_rows TYPE i DEFAULT 0
      EXPORTING
        et_data     TYPE STANDARD TABLE
        ev_is_error TYPE abap_bool
        et_bapiret  TYPE bapirettab.

    "! Writes rows into a table of the application (ABAP SQL, MODIFY FROM TABLE) - a row whose
    "! key is there already replaces it, any other is added
    "! @parameter iv_table  | the name of the table
    "! @parameter it_data   | the rows, with fields named like the columns of the table - a
    "!                        column the row has not is written initial
    "! @parameter iv_commit | abap_true: COMMIT WORK at the end, when there was no error
    METHODS modify
      IMPORTING
        iv_table    TYPE clike
        it_data     TYPE STANDARD TABLE
        iv_commit   TYPE abap_bool DEFAULT abap_false
      EXPORTING
        ev_is_error TYPE abap_bool
        et_bapiret  TYPE bapirettab.

    "! Deletes rows of a table of the application (ABAP SQL, DELETE FROM TABLE) - the rows with
    "! the key of a row given; a key that is not there is no error
    "! @parameter iv_table  | the name of the table
    "! @parameter it_data   | rows whose key fields name the rows to delete
    "! @parameter iv_commit | abap_true: COMMIT WORK at the end, when there was no error
    METHODS delete
      IMPORTING
        iv_table    TYPE clike
        it_data     TYPE STANDARD TABLE
        iv_commit   TYPE abap_bool DEFAULT abap_false
      EXPORTING
        ev_is_error TYPE abap_bool
        et_bapiret  TYPE bapirettab.

ENDINTERFACE.
