"! The initial rows of a table an application brings itself, for the mock of
"! zabaputil_if_bus_ca_table - for rows that cost something to make, such as rows made
"! from other test data. The application registers the object with
"! zabaputil_cl_bus_mock=>table_sample_lazy( ); the mock asks it the first time it reads
"! the table, and only while the factory returns the mock.
INTERFACE zabaputil_if_bus_ca_table_smp
  PUBLIC.

  "! The initial rows of a table
  "! @parameter iv_table | the name of the table, upper case
  "! @parameter result   | a reference to a standard table, empty or not - its row type is
  "!                       the type the mock keeps the table in; not bound: the mock treats
  "!                       the table as not registered
  METHODS rows
    IMPORTING
      iv_table      TYPE clike
    RETURNING
      VALUE(result) TYPE REF TO data.

ENDINTERFACE.
