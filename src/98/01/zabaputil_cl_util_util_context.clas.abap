CLASS zabaputil_cl_util_util_context DEFINITION
  PUBLIC
  CREATE PUBLIC.

  PUBLIC SECTION.

    " abap-util - a wrapper around the ERP environment for ABAP Cloud & Standard ABAP
    " origin: https://github.com/abap-util/technical-api
    " license: MIT.

    CONSTANTS:
      BEGIN OF cs_ui5_msg_type,
        e TYPE string VALUE `Error` ##NO_TEXT,
        s TYPE string VALUE `Success` ##NO_TEXT,
        w TYPE string VALUE `Warning` ##NO_TEXT,
        i TYPE string VALUE `Information` ##NO_TEXT,
      END OF cs_ui5_msg_type.

    TYPES:
      "! A message as a UI5 control shows it: the UI5 message type and the text
      BEGIN OF ty_s_ui5_msg,
        type TYPE string,
        text TYPE string,
      END OF ty_s_ui5_msg.
    TYPES ty_t_ui5_msg TYPE STANDARD TABLE OF ty_s_ui5_msg WITH EMPTY KEY.

    " Environment-abstracted character/format constants. Callers must read
    " these from this class instead of referencing cl_abap_char_utilities /
    " cl_abap_format directly, so the dependency on those ERP standard classes
    " lives in exactly one place (this class' class_constructor) and can be
    " ported once for non-ABAP runtimes (e.g. transpiled JS).
    CLASS-DATA cv_char_util_newline        TYPE c LENGTH 1 READ-ONLY.
    CLASS-DATA cv_char_util_cr_lf          TYPE c LENGTH 2 READ-ONLY.
    CLASS-DATA cv_char_util_horizontal_tab TYPE c LENGTH 1 READ-ONLY.
    CLASS-DATA cv_char_util_charsize       TYPE i          READ-ONLY.
    CLASS-DATA cv_format_e_xml_attr             TYPE i          READ-ONLY.

    " RTTI type-kind / kind / visibility constants, so callers can branch on
    " stored type_kind/kind fields without referencing cl_abap_typedescr /
    " cl_abap_objectdescr directly.
    CLASS-DATA cv_typedescr_typekind_table   TYPE c LENGTH 1 READ-ONLY.
    CLASS-DATA cv_typedescr_typekind_dref    TYPE c LENGTH 1 READ-ONLY.
    CLASS-DATA cv_typedescr_typekind_oref    TYPE c LENGTH 1 READ-ONLY.
    CLASS-DATA cv_typedescr_typekind_struct1 TYPE c LENGTH 1 READ-ONLY.
    CLASS-DATA cv_typedescr_typekind_struct2 TYPE c LENGTH 1 READ-ONLY.

    " the three elementary kinds whose JSON form is not their ABAP form
    " (ISO date/time strings, ISO timestamps) - what a caller converting a
    " scalar between the two representations has to branch on
    CLASS-DATA cv_typedescr_typekind_date    TYPE c LENGTH 1 READ-ONLY.
    CLASS-DATA cv_typedescr_typekind_time    TYPE c LENGTH 1 READ-ONLY.
    CLASS-DATA cv_typedescr_typekind_packed  TYPE c LENGTH 1 READ-ONLY.

    " a float, which a JSON writer never quotes (it IS a double, see
    " rtti_check_wide_number)
    CLASS-DATA cv_typedescr_typekind_float   TYPE c LENGTH 1 READ-ONLY.

    " the elementary kinds a caller has to tell apart to write a value into
    " a file and to read it back (the XLSX reader and writer): text, a
    " NUMC with its leading zeros, bytes
    CLASS-DATA cv_typedescr_typekind_char    TYPE c LENGTH 1 READ-ONLY.
    CLASS-DATA cv_typedescr_typekind_num     TYPE c LENGTH 1 READ-ONLY.
    CLASS-DATA cv_typedescr_typekind_string  TYPE c LENGTH 1 READ-ONLY.
    CLASS-DATA cv_typedescr_typekind_hex     TYPE c LENGTH 1 READ-ONLY.
    CLASS-DATA cv_typedescr_typekind_xstring TYPE c LENGTH 1 READ-ONLY.

    CLASS-DATA cv_typedescr_kind_struct      TYPE c LENGTH 1 READ-ONLY.
    CLASS-DATA cv_typedescr_kind_elem        TYPE c LENGTH 1 READ-ONLY.
    CLASS-DATA cv_typedescr_kind_ref         TYPE c LENGTH 1 READ-ONLY.
    CLASS-DATA cv_objectdescr_public         TYPE c LENGTH 1 READ-ONLY.

    "! Fills the class data with the constants of cl_abap_char_utilities,
    "! cl_abap_typedescr and the other ERP classes the methods read
    CLASS-METHODS class_constructor.

    " Wraps the ABAP `ROLLBACK WORK` statement so the dependency on the
    " database transaction control lives in one place and can be ported once
    " for non-ABAP runtimes (e.g. transpiled JS).
    "! Rolls back the database changes of the current LUW (ROLLBACK WORK)
    CLASS-METHODS db_rollback.

    TYPES:
      BEGIN OF ty_s_name_value,
        n TYPE string,
        v TYPE string,
      END OF ty_s_name_value.
    TYPES ty_t_name_value TYPE STANDARD TABLE OF ty_s_name_value WITH EMPTY KEY.

    TYPES:
      BEGIN OF ty_s_token,
        key      TYPE string,
        text     TYPE string,
        visible  TYPE abap_bool,
        selkz    TYPE abap_bool,
        editable TYPE abap_bool,
      END OF ty_s_token.
    TYPES ty_t_token TYPE STANDARD TABLE OF ty_s_token WITH EMPTY KEY.

    TYPES:
      BEGIN OF ty_s_range,
        sign   TYPE c LENGTH 1,
        option TYPE c LENGTH 2,
        low    TYPE string,
        high   TYPE string,
      END OF ty_s_range.
    TYPES ty_t_range TYPE STANDARD TABLE OF ty_s_range WITH EMPTY KEY.

    TYPES:
      BEGIN OF ty_s_filter_multi,
        name            TYPE string,
        t_range         TYPE ty_t_range,
        t_token         TYPE ty_t_token,
        t_token_added   TYPE ty_t_token,
        t_token_removed TYPE ty_t_token,
      END OF ty_s_filter_multi.
    TYPES ty_t_filter_multi TYPE STANDARD TABLE OF ty_s_filter_multi WITH EMPTY KEY.

    TYPES:
      BEGIN OF ty_s_sql,
        tabname        TYPE string,
        check_autoload TYPE abap_bool,
        layout_name    TYPE string,
        layout_id      TYPE string,
        count          TYPE i,
        t_ref          TYPE REF TO data,
        where          TYPE string,
        t_filter       TYPE ty_t_filter_multi,
      END OF ty_s_sql.

    TYPES:
      BEGIN OF ty_s_msg,
        text       TYPE string,
        id         TYPE string,
        no         TYPE string,
        type       TYPE string,
        v1         TYPE string,
        v2         TYPE string,
        v3         TYPE string,
        v4         TYPE string,
        timestampl TYPE timestampl,
        t_meta     TYPE ty_t_name_value,
      END OF ty_s_msg,
      ty_t_msg TYPE STANDARD TABLE OF ty_s_msg WITH EMPTY KEY.

    TYPES:
      BEGIN OF ty_s_msg_box,
        text    TYPE string,
        type    TYPE string,
        title   TYPE string,
        details TYPE string,
        skip    TYPE abap_bool,
      END OF ty_s_msg_box.

    "! Maps a ERP message type (E, A, X, W, S, I) to the UI5 message type
    "! @parameter val    | the ERP message type, upper or lower case, blanks around it ignored
    "! @parameter result | the UI5 type: Error for E, A and X, Warning for W, Success for S, Information for I and for anything else
    CLASS-METHODS ui5_get_msg_type
      IMPORTING
        val           TYPE clike
      RETURNING
        VALUE(result) TYPE string.

    "! Renders messages of any kind as type, title and text of a message box; skip if none is a message.
    "! Type and title come from the most severe message. One message is
    "! the text; several give the headline `N Messages found:` as text
    "! and an HTML list of all texts as details. A plain text counts as
    "! one message of type information. Messages without a text are
    "! dropped.
    "! @parameter val    | any data msg_get_t reads: an exception, a message structure or table, a log object, a plain text
    "! @parameter result | type error, warning, success or information, title the same capitalized; with skip = abap_true all other fields are empty
    CLASS-METHODS ui5_msg_box_format
      IMPORTING
        val           TYPE any
      RETURNING
        VALUE(result) TYPE ty_s_msg_box.

    "! Everything a message box can be built from that is NOT a message.
    "! ui5_msg_box_format( ) is asked first and answers `skip` when nothing
    "! it was handed is a message - this is what runs then, so that a box
    "! the caller asked for always has something to show: a character value
    "! (its own text, markup moved into the details), a number, a table, a
    "! nested structure or tree, an object, a data reference. `text` gets a
    "! one-line headline, `details` the data itself rendered as HTML.
    "! Complex data that is initial answers `skip` - a call over an empty
    "! table stays as silent as it is over an empty message table.
    "! A character value never answers skip, not even an empty one - text
    "! is then empty. type and title are left to the caller.
    "! @parameter val    | any data: a text, a number, a structure, a table, an object or a data reference
    "! @parameter result | text and details filled, type and title always empty; skip = abap_true when there is nothing to show
    CLASS-METHODS ui5_data_box_format
      IMPORTING
        val           TYPE any
      RETURNING
        VALUE(result) TYPE ty_s_msg_box.


    TYPES:
      "! the DDIC reference field of an amount (CURR, referencing a CUKY)
      "! or a quantity (QUAN, referencing a UNIT): the component of the
      "! same structure that holds the currency or the unit
      BEGIN OF ty_s_ref_field,
        name     TYPE string,
        currency TYPE abap_bool,
      END OF ty_s_ref_field.


    "! Reads the messages out of any data (exception, BAPIRET, SYMSG, BAL, T100, tables of them) as one table.
    "! A plain text becomes one message with that text and no type. A
    "! filled structure always gives one row, also when it has no message
    "! component - its text is then empty. A table of structures without
    "! any message component gives no row at all: its rows are data, not
    "! messages, and none of them is read. A message with class and
    "! number but no text gets its text from the message class.
    "! @parameter val    | an exception, a message structure (BAPIRET2, SYMSG, ...), a table of them, a log object or a plain text
    "! @parameter val2   | fallback, read only when val gives no message - e.g. a default text
    "! @parameter result | one row per message; empty for initial data, numbers, data references, object references that are not bound and a table whose rows have no message component
    CLASS-METHODS msg_get_t
      IMPORTING
        !val          TYPE any
        !val2         TYPE any OPTIONAL
      RETURNING
        VALUE(result) TYPE ty_t_msg.


    "! Is the data object behind the reference a STANDARD table - false for
    "! a sorted or hashed table, for anything that is no table, and for a
    "! reference RTTI cannot describe.
    "! Never raises.
    "! @parameter val    | the data reference; an unbound one answers abap_false
    "! @parameter result | abap_true only for a standard table; abap_false in every other case
    CLASS-METHODS rtti_check_table_standard
      IMPORTING
        val           TYPE REF TO data
      RETURNING
        VALUE(result) TYPE abap_bool.


    " one component of a flat structure, with the one fact a JSON writer
    " decides by: json_kind is B for a boolean (abap_bool and its DDIC
    " twins, by type name - as ajson tells them apart), N for a number
    " (every numeric kind but a wide one), P for a WIDE number - one that
    " can carry more digits than a double keeps (rtti_check_wide_number) -
    " which ajson writes as a number like N, and a writer whose reader
    " parses into doubles quotes when its text needs the digits, S for a
    " string (character, numeric text, string
    " and binary - all of which |{ }| renders as ajson does), D for a date
    " and T for a time (which ajson writes as ISO text, YYYY-MM-DD and
    " HH:MM:SS, and empty when initial), U for a packed field TYPED
    " timestamp and L for one typed timestampl (by type name as well -
    " ajson writes both as an ISO instant in UTC, time_get_iso_by_stamp
    " and time_get_iso_by_stampl), and empty for a kind no such writer
    " should take on - utclong and an enumeration
    TYPES:
      BEGIN OF ty_s_flat_comp,
        name      TYPE string,
        json_kind TYPE c LENGTH 1,
      END OF ty_s_flat_comp.
    TYPES ty_t_flat_comp TYPE STANDARD TABLE OF ty_s_flat_comp WITH EMPTY KEY.

    "! The components of the FLAT structure behind a data reference - the
    "! structure itself, or the line of the table it points to -
    "! each with its json_kind (see the type). The components of an include
    "! are listed in its place, under the names the structure addresses
    "! them by (a RENAMING WITH SUFFIX applied, an include of an include
    "! resolved): the included view of the structure, which is what ajson
    "! walks. A table of any kind is asked for its row type - standard,
    "! sorted or hashed; the answer does not say which (see
    "! rtti_check_table_standard). Empty when the reference points to
    "! anything else (a scalar, a table of scalars), when any component - an
    "! included one too - is no elementary one (a nested structure, a
    "! table, a reference), or when a component has no json_kind - so a
    "! caller that gets rows can write every cell of every row as a scalar,
    "! and one that gets none takes the general road.
    "! Never raises.
    "! @parameter val    | a data reference to a structure or to a table of structures of any table kind; an unbound one gives an empty result
    "! @parameter result | one row per component in the order of the structure: its name and its json_kind - B, N, P, S, D, T, U or L
    CLASS-METHODS rtti_get_flat_components
      IMPORTING
        val           TYPE REF TO data
      RETURNING
        VALUE(result) TYPE ty_t_flat_comp.


    TYPES:
      BEGIN OF ty_s_sel_tab_type,
        tabledescr       TYPE REF TO cl_abap_tabledescr,
        check_table_line TYPE abap_bool,
      END OF ty_s_sel_tab_type.


    "! Components of a structure with its includes resolved - the included
    "! view of the structure (cl_abap_structdescr->get_included_view), which
    "! is what rtti_get_flat_components and ajson read: every component
    "! under the name the structure addresses it by, the RENAMING suffix of
    "! an include added, an include of an include resolved.
    "! Raises when the type is no structure.
    "! @parameter type   | the description of a structure - of the include (the type of a component whose as_include is abap_true) or of the structure that has includes
    "! @parameter result | one row per component, name and type; no row is an include (as_include and suffix are initial)
    CLASS-METHODS rtti_get_t_attri_by_include
      IMPORTING
        !type         TYPE REF TO cl_abap_datadescr
      RETURNING
        VALUE(result) TYPE abap_component_tab.

    TYPES:
      BEGIN OF ty_s_fix_val,
        low   TYPE string,
        high  TYPE string,
        descr TYPE string,
      END OF ty_s_fix_val.
    TYPES ty_t_fix_val TYPE STANDARD TABLE OF ty_s_fix_val WITH DEFAULT KEY.

    "! Fixed values of the domain of a data element with their texts.
    "! Never raises: the result is empty when the name is initial or
    "! unknown or the fixed values cannot be read.
    "! @parameter rollname | the name of the data element, upper or lower case; initial gives an empty result
    "! @parameter langu    | the language of the texts, one character as in sy-langu
    "! @parameter result   | low, high and descr (the text) of each fixed value; empty for an unknown name, a type that is not elementary and one without fixed values
    CLASS-METHODS rtti_get_t_ddic_fixed_values
      IMPORTING
        rollname      TYPE clike
        langu         TYPE clike DEFAULT sy-langu
      RETURNING
        VALUE(result) TYPE ty_t_fix_val ##NEEDED.


    "! Dereferences a reference to a data reference; initial if it is not bound
    "! @parameter val    | a data reference that points to another data reference
    "! @parameter result | the data reference val points to - a reference, not a copy of a value; initial when val is not bound
    CLASS-METHODS unassign_data
      IMPORTING
        val           TYPE any
      RETURNING
        VALUE(result) TYPE REF TO data.


    "! separator as in itab_get_itab_by_csv. A table of elementary lines
    "! (string_table) is one column TABLE_LINE.
    "! Raises when val is no internal table or a table whose lines are
    "! tables or references. A component that is a table, a structure or a
    "! reference gives an empty cell.
    "! @parameter val       | an internal table of structures or of elementary lines
    "! @parameter separator | the text between the cells; a cell that holds it is put in double quotes
    "! @parameter result    | the header line with the component names, then one line per row, joined with CR LF; the header alone for an empty table
    CLASS-METHODS itab_get_csv_by_itab
      IMPORTING
        val           TYPE any
        separator     TYPE string DEFAULT `;`
      RETURNING
        VALUE(result) TYPE string.


    "! Class name of an object reference.
    "! Never raises.
    "! @parameter val    | the object reference; an unbound one gives an empty name
    "! @parameter result | the class name without the CLASS= prefix of the absolute name
    CLASS-METHODS rtti_get_classname_by_ref
      IMPORTING
        val           TYPE REF TO object
      RETURNING
        VALUE(result) TYPE string.


    "! Raises zabaputil_cx_util_util_error with the given text
    "! @parameter v | the text of the exception; default CX_SY_SUBRC
    CLASS-METHODS x_raise
      IMPORTING
        v TYPE clike DEFAULT `CX_SY_SUBRC`.


    "! Deserializes asXML into ABAP data (transformation ID).
    "! Raises when the XML is broken or does not fit the target
    "! (XML_PARSE_ERROR).
    "! @parameter xml | the asXML text as xml_stringify writes it, the data under the name DATA; empty clears the target
    "! @parameter any | the target variable, typed like the data that was serialized
    CLASS-METHODS xml_parse
      IMPORTING
        !xml TYPE clike
      EXPORTING
        !any TYPE any.

    "! Serializes any ABAP data to asXML (transformation ID).
    "! Raises cx_xslt_serialization_error, not
    "! zabaputil_cx_util_util_error - the exception is passed on as the
    "! transformation raises it.
    "! @parameter any    | any data object, written under the name DATA; data references go along (data_refs = heap-or-create)
    "! @parameter result | the asXML text
    CLASS-METHODS xml_stringify
      IMPORTING
        !any          TYPE any
      RETURNING
        VALUE(result) TYPE string
      RAISING
        cx_xslt_serialization_error.


    "! Removes leading and trailing blanks and tabs and converts to upper case
    "! @parameter val    | the text; blanks and tabs at both ends are removed, a line break stays
    "! @parameter result | the trimmed text in upper case; empty for a text of blanks and tabs only
    CLASS-METHODS c_trim_upper
      IMPORTING
        val           TYPE clike
      RETURNING
        VALUE(result) TYPE string.


    "! Current UTC timestamp, long form
    "! @parameter result | the current moment in UTC, as YYYYMMDDhhmmss with seven decimals
    CLASS-METHODS time_get_timestampl
      RETURNING
        VALUE(result) TYPE timestampl.

    "! The current time stamp in whole seconds, as GET TIME STAMP fills a
    "! TIMESTAMP: truncated. time_get_timestampl assigned to a TIMESTAMP
    "! field rounds instead, and can land a second in the future.
    "! @parameter result | the current moment in UTC, as YYYYMMDDhhmmss
    CLASS-METHODS time_get_timestamp
      RETURNING
        VALUE(result) TYPE timestamp.

    "! Subtracts seconds from a timestamp.
    "! Raises for a time stamp that is no valid point in time.
    "! @parameter time    | the time stamp to go back from, e.g. of time_get_timestampl
    "! @parameter seconds | the number of whole seconds to go back
    "! @parameter result  | the time stamp that many seconds earlier
    CLASS-METHODS time_subtract_seconds
      IMPORTING
        !time         TYPE timestampl
        !seconds      TYPE i
      RETURNING
        VALUE(result) TYPE timestampl.

    "! Removes leading and trailing blanks and tabs - line breaks stay
    "! @parameter val    | the text, or any value that converts to a string; a string keeps its trailing blanks until here
    "! @parameter result | val without the blanks and tabs at both ends; the ones inside stay, a line break stays too
    CLASS-METHODS c_trim
      IMPORTING
        val           TYPE any
      RETURNING
        VALUE(result) TYPE string.


    "! All attributes of an object, public or not, with their type descriptions.
    "! Raises for a reference that is not bound.
    "! @parameter val    | a bound object reference
    "! @parameter result | the attributes table of the class description as RTTI holds it, not filtered by visibility here
    CLASS-METHODS rtti_get_t_attri_by_oref
      IMPORTING
        val           TYPE any
      RETURNING
        VALUE(result) TYPE abap_attrdescr_tab.

    "! Components of a structure, a table line or a reference to one, includes resolved.
    "! Raises for a reference that is not bound, for includes nested
    "! more than 16 levels deep and for a value that is no structure and
    "! no table of structures - an elementary value, a table of them.
    "! The result is cached per type.
    "! @parameter val    | a structure, an internal table with a structured line, or a bound data reference to one of the two
    "! @parameter result | the components, each include replaced by its components with the RENAMING suffix added to the names
    CLASS-METHODS rtti_get_t_attri_by_any
      IMPORTING
        val           TYPE any
      RETURNING
        VALUE(result) TYPE cl_abap_structdescr=>component_table.

    "! Components of a DDIC table or structure given by name.
    "! Raises for an initial name. Does not raise for an unknown one: the
    "! result is empty then, as for a type that has no columns.
    "! @parameter table_name | the name of a table, a structure or a table type, upper or lower case
    "! @parameter result     | the components, includes replaced by their components; empty for an unknown name and for a type that is no structure and no table of them
    CLASS-METHODS rtti_get_t_attri_by_table_name
      IMPORTING
        table_name    TYPE any
      RETURNING
        VALUE(result) TYPE cl_abap_structdescr=>component_table.

    "! Relative type name of an elementary data object.
    "! Never raises: the name is empty for a data object that is not
    "! elementary.
    "! @parameter val    | a data object of an elementary type
    "! @parameter result | the relative name of the type; empty for a structure, an internal table and a reference
    CLASS-METHODS rtti_get_type_name
      IMPORTING
        val           TYPE any
      RETURNING
        VALUE(result) TYPE string.

    "! The type of the name - raises zabaputil_cx_util_util_error where there is
    "! none, where describe_by_name ends the program
    "! @parameter val    | the name of the type, upper or lower case
    "! @parameter result | the type description, always bound
    CLASS-METHODS rtti_describe_by_name
      IMPORTING
        val           TYPE clike
      RETURNING
        VALUE(result) TYPE REF TO cl_abap_typedescr.

    "! True if a class of that name exists and can be loaded.
    "! Never raises. The answer is cached per name, so a class created
    "! after a negative answer stays abap_false in the same session.
    "! @parameter val    | the name of the class, upper or lower case
    "! @parameter result | abap_false for an unknown name and for the name of another type - an interface, a table, a structure, a data element
    CLASS-METHODS rtti_check_class_exists
      IMPORTING
        val           TYPE clike
      RETURNING
        VALUE(result) TYPE abap_bool.


    "! A standard table whose line is built from components - the
    "! structdescr, the tabledescr and the CREATE DATA in one call.
    "! cx_sy_struct_creation and cx_sy_table_creation reach the caller.
    "! @parameter val    | the components, e.g. from rtti_get_t_attri_by_table_name
    "! @parameter result | a reference to the new, empty table
    CLASS-METHODS rtti_create_tab_by_comps
      IMPORTING
        val           TYPE abap_component_tab
      RETURNING
        VALUE(result) TYPE REF TO data.

    " A type as a table of nodes, for a caller that reads or builds a type
    " without RTTI: the type itself is the node with parent 0, every other
    " node names the one it belongs to - a component its structure, the row
    " its table
    TYPES:
      BEGIN OF ty_s_type_node,
        "! 1, 2, 3 ... - the type itself has the first
        id       TYPE i,
        "! the structure or table the node belongs to; 0 for the type itself
        parent   TYPE i,
        "! the name of a component; empty for the type itself and a row
        name     TYPE string,
        "! S a structure, T a table, E an elementary type - and, for
        "! rtti_create_data_by_nodes, D a type of the dictionary by its name
        "! in type
        kind     TYPE string,
        "! of an elementary type its type of the language: C N D T P F I
        "! INT1 INT2 INT8 X STRING XSTRING DECFLOAT16 DECFLOAT34 UTCLONG -
        "! empty for one of another kind
        type     TYPE string,
        "! characters of C and N, bytes of P and X
        length   TYPE i,
        decimals TYPE i,
      END OF ty_s_type_node.
    TYPES ty_t_type_node TYPE STANDARD TABLE OF ty_s_type_node WITH EMPTY KEY.


    "! A standard table whose line has one string component per name - the
    "! table for a file whose columns are only known when it is read (CSV,
    "! XLSX). The names have to be valid and unique component names.
    "! The names are taken as given. cx_sy_struct_creation and
    "! cx_sy_table_creation reach the caller, as in
    "! rtti_create_tab_by_comps.
    "! @parameter val    | the component names, in the order of the columns
    "! @parameter result | a reference to the new, empty table
    CLASS-METHODS rtti_create_tab_by_names
      IMPORTING
        val           TYPE string_table
      RETURNING
        VALUE(result) TYPE REF TO data.


    "! Type kind of a data object (cl_abap_typedescr=>typekind_*)
    "! @parameter val    | any data object; only its type is looked at, a reference is not followed
    "! @parameter result | the type kind as cl_abap_datadescr - get_data_type_kind gives it for val
    CLASS-METHODS rtti_get_type_kind
      IMPORTING
        val           TYPE any
      RETURNING
        VALUE(result) TYPE string.


    "! True if the type name is one of the boolean DDIC types
    "! @parameter val    | the type name in upper case, without a path - ABAP_BOOL, XFELD, FLAG and the like
    "! @parameter result | abap_false for every other name, also for one of the names in lower case
    CLASS-METHODS boolean_check_by_name
      IMPORTING
        val           TYPE string
      RETURNING
        VALUE(result) TYPE abap_bool.


    "! Time of a timestamp in the time zone of the user.
    "! Raises for a time stamp that is no valid point in time and for a
    "! zone of the user the system does not know. time_stampl_to_tz
    "! takes the zone as a parameter.
    "! @parameter val    | the UTC time stamp; an initial one gives an initial time
    "! @parameter result | the time of day in the zone of the user: SY-ZONLO, on ABAP Cloud the time zone of the user
    CLASS-METHODS time_get_time_by_stampl
      IMPORTING
        val           TYPE timestampl
      RETURNING
        VALUE(result) TYPE t.

    "! Date of a timestamp in the time zone of the user.
    "! Raises for a time stamp that is no valid point in time and for a
    "! zone of the user the system does not know. time_stampl_to_tz
    "! takes the zone as a parameter.
    "! @parameter val    | the UTC time stamp; an initial one gives an initial date
    "! @parameter result | the date in the zone of the user: SY-ZONLO, on ABAP Cloud the time zone of the user
    CLASS-METHODS time_get_date_by_stampl
      IMPORTING
        val           TYPE timestampl
      RETURNING
        VALUE(result) TYPE d.


    TYPES:
      BEGIN OF ty_s_data_uri,
        mime_type TYPE string,
        content   TYPE xstring,
      END OF ty_s_data_uri.


    "! Run a conversion exit: CONVERSION_EXIT_&lt;convexit&gt;_INPUT, or _OUTPUT.
    "!
    "!   conv_exit( EXPORTING convexit = `MATN1` CHANGING value = lv_matnr ).
    "!   conv_exit( EXPORTING convexit = `ALPHA` from = i_vbeln CHANGING value = lv_docno ).
    "!
    "! A value the exit refuses - a unit that does not exist, a material
    "! number too long - raises zabaputil_cx_util_util_error with the exit's own
    "! message, and so does an exit that does not exist; VALUE is then left as
    "! it was. A caller that can live with the unconverted value catches it
    "! and carries on. The exception is a CX_NO_CHECK and is not declared:
    "! 7.50 and below refuse one in RAISING (abap2UI5-addons/ui-toolkit#57).
    "!
    "! @parameter convexit | the exit's name: ALPHA, MATN1, CUNIT, HUID, ...
    "! @parameter output   | abap_true: the _OUTPUT direction
    "! @parameter from     | the value to convert, when it is not VALUE itself. The
    "!                       target's type decides the result - ALPHA pads to its length
    "! @parameter value    | converted in place, or the target of FROM
    CLASS-METHODS conv_exit
      IMPORTING
        convexit TYPE clike
        output   TYPE abap_bool DEFAULT abap_false
        from     TYPE any       OPTIONAL
      CHANGING
        value    TYPE data.

    "! True if the data object is character-like
    "! @parameter val    | any data object; only its type is looked at
    "! @parameter result | abap_true for the type kinds c, string, n, d and t; abap_false for every other kind
    CLASS-METHODS rtti_check_clike
      IMPORTING
        val           TYPE any
      RETURNING
        VALUE(result) TYPE abap_bool.


    "! True if the text ends with the suffix
    "! @parameter val    | the text; a c field counts without its trailing blanks
    "! @parameter suffix | the end to compare, upper and lower case as written; an empty suffix gives abap_true
    "! @parameter result | abap_false also when val is shorter than suffix
    CLASS-METHODS c_ends_with
      IMPORTING
        val           TYPE clike
        suffix        TYPE clike
      RETURNING
        VALUE(result) TYPE abap_bool.

    "! Splits a text at a separator into a table of strings
    "! @parameter val    | the text to split; an empty text gives an empty table
    "! @parameter sep    | the separator, one or more characters taken as a whole (`::`)
    "! @parameter result | the parts in their order, empty parts included; one row with val when sep does not occur
    CLASS-METHODS c_split
      IMPORTING
        val           TYPE clike
        sep           TYPE clike
      RETURNING
        VALUE(result) TYPE string_table.

    "! Splits a text at any of several separators into its parts, each one
    "! trimmed, empty parts left out. Without t_sep the separators are line
    "! breaks (CR LF, LF, CR), tab, blank, comma and semicolon - a list typed
    "! or pasted in any of these forms: `A1, A2;A3` is A1, A2 and A3. A longer
    "! separator wins over a shorter one at the same place
    "! @parameter val    | the text to split
    "! @parameter t_sep  | the separators, each of one or more characters; empty: the default list. Empty rows are ignored
    "! @parameter result | the parts in their order, without blanks and tabs at their ends; empty when val holds nothing but separators
    CLASS-METHODS c_split_any
      IMPORTING
        val           TYPE clike
        t_sep         TYPE string_table OPTIONAL
      RETURNING
        VALUE(result) TYPE string_table.


    "! whether a type kind is a number: i, int1, int2, int8, p, f,
    "! decfloat16, decfloat34 - the one list the number checks share. int8
    "! by its value `8`, a constant lower releases do not have. Public for
    "! a caller that holds the type kind of a component, not its value
    "! @parameter val    | the type kind, as rtti_get_type_kind or the type_kind of a type description gives it
    "! @parameter result | abap_false for every other kind - numeric text (n) and the generic decfloat kind are no numbers here
    CLASS-METHODS rtti_check_typekind_number
      IMPORTING
        val           TYPE clike
      RETURNING
        VALUE(result) TYPE abap_bool.

    "! Adds seconds to a timestamp.
    "! Raises for a time stamp that is no valid point in time.
    "! @parameter time    | the time stamp to start from, e.g. of time_get_timestampl
    "! @parameter seconds | the number of whole seconds to add
    "! @parameter result  | the time stamp that many seconds later
    CLASS-METHODS time_add_seconds
      IMPORTING
        !time         TYPE timestampl
        !seconds      TYPE i
      RETURNING
        VALUE(result) TYPE timestampl.


    "! Seconds between two timestamps.
    "! For an interval below a second use time_diff_milliseconds.
    "! Raises for a time stamp that is no valid point in time and for a
    "! difference beyond the integer range (about 68 years).
    "! @parameter time_from | the time stamp to count from; initial gives 0
    "! @parameter time_to   | the time stamp to count to; initial gives 0
    "! @parameter result    | time_to minus time_from in whole seconds; negative when time_to lies before time_from
    CLASS-METHODS time_diff_seconds
      IMPORTING
        !time_from    TYPE timestampl
        !time_to      TYPE timestampl
      RETURNING
        VALUE(result) TYPE i.

    "! Parses a date given as text in the format named (default YYYY-MM-DD).
    "! Never raises. The result is not checked for a date that exists:
    "! day 31 of month 02 comes back as it was written.
    "! @parameter val    | the date as text; with separators it is read part by part (5.3.2024), a time behind it is ignored
    "! @parameter format | the letters Y, M and D in upper case give the order and the lengths (YYYY, MM or M, DD or D - one letter reads one or two digits of a part); every other character is ignored
    "! @parameter result | initial when the text has fewer digits than the format or a part longer than the format allows, and for a format without a year of four digits, a month and a day
    CLASS-METHODS conv_string_to_date
      IMPORTING
        val           TYPE clike
        format        TYPE clike DEFAULT `YYYY-MM-DD`
      RETURNING
        VALUE(result) TYPE d.

    "! Renders a date as text in the format named (default YYYY-MM-DD)
    "! @parameter val    | the date; an initial date gives zeros in place of year, month and day
    "! @parameter format | a pattern with YYYY, MM and DD in upper case; the first of each is replaced, everything else stays
    "! @parameter result | the format with YYYY, MM and DD replaced by the digits of the date; a format without them comes back unchanged
    CLASS-METHODS conv_date_to_string
      IMPORTING
        val           TYPE d
        format        TYPE clike DEFAULT `YYYY-MM-DD`
      RETURNING
        VALUE(result) TYPE string.


    " ========== String Extras ==========

    "! Fills a text on the left up to a length (default pad character 0)
    "! @parameter val    | the text; one that is already len characters or longer comes back as it is, not cut
    "! @parameter len    | the length of the result in characters
    "! @parameter pad    | the fill; a blank fills with blanks, several characters are repeated and cut to the missing length
    "! @parameter result | val with the fill in front of it
    CLASS-METHODS c_pad_left
      IMPORTING
        val           TYPE clike
        len           TYPE i
        pad           TYPE c DEFAULT '0'
      RETURNING
        VALUE(result) TYPE string.

    "! Fills a text on the right up to a length
    "! @parameter val    | the text; one that is already len characters or longer comes back as it is, not cut
    "! @parameter len    | the length of the result in characters
    "! @parameter pad    | the fill, default a blank; several characters are repeated and cut to the missing length
    "! @parameter result | val with the fill behind it
    CLASS-METHODS c_pad_right
      IMPORTING
        val           TYPE clike
        len           TYPE i
        pad           TYPE c DEFAULT ' '
      RETURNING
        VALUE(result) TYPE string.

    "! Cuts a text to a maximum length and ends it with an ellipsis
    "! @parameter val      | the text; one of at most max characters comes back unchanged
    "! @parameter max      | the length of the result in characters, the ellipsis included; 0 or less gives an empty text
    "! @parameter ellipsis | put at the end of a text that was cut; left out when max is not longer than the ellipsis itself
    "! @parameter result   | never longer than max
    CLASS-METHODS c_truncate
      IMPORTING
        val           TYPE clike
        max           TYPE i
        ellipsis      TYPE string DEFAULT `...`
      RETURNING
        VALUE(result) TYPE string.


    " ========== Number Formatting ==========

    "! Renders a number as text with a number of decimals and an optional thousands separator.
    "! sep_decimal is the decimal separator (a dot when it is initial): with
    "! sep_thousands = `.` and sep_decimal = `,` 1234.5 is `1.234,5`
    "! @parameter val           | the number, any numeric type
    "! @parameter decimals      | the number of decimals, rounded half up and filled with zeros; negative (default -1): the number as it is
    "! @parameter sep_thousands | one character between the groups of three digits; initial (default): none
    "! @parameter sep_decimal   | one character; initial gives a dot
    "! @parameter result        | the text: a leading minus for a negative number, the separators as asked for, no decimal separator when no decimals follow
    CLASS-METHODS conv_number_to_string
      IMPORTING
        val           TYPE numeric
        decimals      TYPE i DEFAULT -1
        sep_thousands TYPE c DEFAULT ''
        sep_decimal   TYPE c DEFAULT '.'
      RETURNING
        VALUE(result) TYPE string.

    "! Parses a number given as text, with either decimal separator.
    "! Never raises: the result is 0 for a text that is no number. A
    "! single dot or comma is the decimal separator (1,000 is 1); with
    "! both kinds the last one is; one kind several times is read as
    "! thousands separators.
    "! @parameter val    | the number as text; thousands separators and a minus in front or behind are accepted
    "! @parameter result | 0 for a text without a digit or with two decimal points
    CLASS-METHODS conv_string_to_number
      IMPORTING
        val           TYPE clike
      RETURNING
        VALUE(result) TYPE decfloat34.

    " ========== i18n / Text Resolution ==========

    " ========== Itab Extras ==========


    TYPES ty_t_index TYPE STANDARD TABLE OF i WITH EMPTY KEY.


    TYPES ty_t_csv_cells TYPE STANDARD TABLE OF string_table WITH EMPTY KEY.


    "! One CSV cell: wrapped in double quotes when it carries the separator,
    "! a quote or a line break, quotes doubled.
    "! @parameter val       | the text of the cell
    "! @parameter separator | the separator of the file the cell goes into; default `;`. Empty: only a quote or a line break asks for quotes
    "! @parameter result    | the cell as it is written into the file; the text unchanged when it needs no quotes
    CLASS-METHODS csv_escape_cell
      IMPORTING
        val           TYPE string
        separator     TYPE string DEFAULT `;`
      RETURNING
        VALUE(result) TYPE string.


    " ========== Validation Helpers ==========


    "! Does conv_string_to_number read val as a number, without leaving
    "! anything out: digits, one minus sign in front or behind, dots and
    "! commas as conv_string_to_number reads them (`1.234,56`, `1,000,000`,
    "! `3,14`), and blanks or apostrophes anywhere as thousands separators.
    "! A letter, a second decimal separator (`1,234.5.6`) or no digit at all
    "! is no number - conv_string_to_number answers 0 or skips the letter
    "! there, so an input from a user is checked here first.
    "! @parameter val    | the text; blanks and tabs around it are ignored
    "! @parameter result | abap_false also for an empty text and for a plus sign - the only sign it reads is the minus
    CLASS-METHODS check_is_number_text
      IMPORTING
        val           TYPE clike
      RETURNING
        VALUE(result) TYPE abap_bool.


    "! True if the text is a date of the calendar in the format named.
    "! Never raises: whatever cannot be read as a date in this format is
    "! abap_false.
    "! @parameter val    | the date as text; with separators a day or a month may have one digit (`5.3.2024`), digits in one run are as many as the format has letters
    "! @parameter format | the pattern of Y, M and D in upper case, e.g. `DD.MM.YYYY` or `YYYYMMDD`; any other character is a separator
    "! @parameter result | abap_false for a day or a month the calendar does not have (30 February), for the year 0 and for a text that is no date
    CLASS-METHODS check_is_date_valid
      IMPORTING
        val           TYPE clike
        format        TYPE clike DEFAULT `YYYY-MM-DD`
      RETURNING
        VALUE(result) TYPE abap_bool.


    " ========== Barcodes (GS1) ==========

    TYPES:
      "! one element string of a GS1 barcode (GS1-128, GS1 DataMatrix, GS1 QR)
      BEGIN OF ty_s_gs1,
        "! application identifier, e.g. `01`, `10`, `3103`
        ai       TYPE string,
        "! GS1 data title, e.g. `GTIN`, `BATCH/LOT`, `NET WEIGHT (kg)`
        title    TYPE string,
        "! the data field as scanned, without AI and separator
        value    TYPE string,
        "! implied decimal places of a measure or amount AI (31nn-36nn, 39nn)
        decimals TYPE i,
        "! the value as a date for the date AIs (11, 12, 13, 15, 16, 17, 7006)
        date     TYPE d,
      END OF ty_s_gs1.
    TYPES ty_t_gs1 TYPE STANDARD TABLE OF ty_s_gs1 WITH EMPTY KEY.

    "! Splits a GS1 barcode into its element strings. Accepts the raw scanner
    "! output (optional symbology identifier such as `]C1`/`]d2`/`]Q3`,
    "! variable-length fields terminated by the group separator GS, ASCII 29)
    "! and the human-readable form `(01)09506000134352(10)ABC123`.
    "! Raises zabaputil_cx_util_util_error for an unknown AI, a field that is too
    "! short or too long, non-digits in a numeric field, an invalid date or
    "! (check_digit = abap_true) a wrong check digit in SSCC, GTIN and GLN.
    "! Also raises for an AI without a value and, in the form with
    "! brackets, for a missing closing bracket. A date with day 00 comes
    "! back as the last day of its month.
    "! @parameter val         | the scan as received, or the form with the AIs in brackets; CR/LF and blanks around it are dropped
    "! @parameter separator   | additional group separator a scanner sends
    "! instead of GS, e.g. `|` or `~`
    "! @parameter check_digit | abap_false accepts a wrong check digit in the GS1 keys
    "! @parameter ref_date    | reference date for the century of YYMMDD dates
    "! (GS1 sliding window), default today
    "! @parameter result      | one row per element string, in the order of the barcode; empty for an empty val
    CLASS-METHODS barcode_gs1_parse
      IMPORTING
        val           TYPE clike
        separator     TYPE clike     OPTIONAL
        check_digit   TYPE abap_bool DEFAULT abap_true
        ref_date      TYPE d         OPTIONAL
      RETURNING
        VALUE(result) TYPE ty_t_gs1.


    "! The digits of a measure or amount AI with its implied decimals as a
    "! number text with a dot: `001250` with three decimals is `1.250`, with
    "! none `1250`. Pass value and decimals of a parsed element (ty_s_gs1).
    "! Never raises - the value is not checked for digits.
    "! @parameter value    | the digits of the element (ty_s_gs1-value); blanks around them are dropped, the content is not checked
    "! @parameter decimals | the implied decimals (ty_s_gs1-decimals); 0 or less gives a whole number
    "! @parameter result   | the number without leading zeros, at least one 0 before the dot; 0 for an empty value
    CLASS-METHODS barcode_gs1_get_number
      IMPORTING
        !value        TYPE clike
        decimals      TYPE i DEFAULT 0
      RETURNING
        VALUE(result) TYPE string.

    "! The GS1 check digit (modulo 10, weights 3-1 from the right) for the
    "! digits of a GTIN-8/12/13/14, GLN, SSCC etc. without the check digit.
    "! Raises for an empty value and for one that holds anything but
    "! digits.
    "! @parameter val    | the digits without the check digit; blanks around them are dropped, the number of digits is not checked
    "! @parameter result | the check digit, one character 0 to 9
    CLASS-METHODS barcode_gs1_calc_check_digit
      IMPORTING
        val           TYPE clike
      RETURNING
        VALUE(result) TYPE string.

    "! abap_true if the last digit of val is the correct GS1 check digit.
    "! Never raises: a text of fewer than two characters or with anything
    "! but digits is abap_false.
    "! @parameter val    | the whole number with its check digit at the end (GTIN, GLN, SSCC); blanks and tabs around it are ignored
    "! @parameter result | abap_false for a wrong check digit
    CLASS-METHODS check_is_gs1_check_digit
      IMPORTING
        val           TYPE clike
      RETURNING
        VALUE(result) TYPE abap_bool.

    " ========== Barcodes (own formats) ==========

    TYPES:
      "! one field of a barcode format that is not GS1 - a label of one's own
      "! or of a supplier. Which components count depends on the method:
      "! barcode_split_separator reads the fields in their order,
      "! barcode_split_position by pos and len, barcode_split_prefix by prefix
      BEGIN OF ty_s_barcode_field,
        "! name of the field in the result
        name     TYPE string,
        "! what the field starts with (barcode_split_prefix)
        prefix   TYPE string,
        "! first character of the field, counted from 1 (barcode_split_position)
        pos      TYPE i,
        "! number of characters. barcode_split_position: 0 = to the end;
        "! the other two: the most the field may hold, 0 = any number
        len      TYPE i,
        "! the field may be missing or empty
        optional TYPE abap_bool,
      END OF ty_s_barcode_field.
    TYPES ty_t_barcode_field TYPE STANDARD TABLE OF ty_s_barcode_field WITH EMPTY KEY.

    TYPES:
      "! one field of a split barcode
      BEGIN OF ty_s_barcode_value,
        name  TYPE string,
        value TYPE string,
      END OF ty_s_barcode_value.
    TYPES ty_t_barcode_value TYPE STANDARD TABLE OF ty_s_barcode_value WITH EMPTY KEY.

    "! Splits a barcode whose fields follow each other with a separator
    "! between them: `4711|LOT42|12` with the fields material, batch and
    "! quantity. The n-th part is the n-th field. A trailing CR/LF of a
    "! scanner in keyboard mode is dropped.
    "! Raises zabaputil_cx_util_util_error for more parts than fields, a missing
    "! field that is not optional and a value longer than len.
    "! Raises for an empty separator too. An empty part counts as a
    "! missing field: it raises when the field is not optional and is
    "! left out of the result when it is.
    "! @parameter val       | the scan as received
    "! @parameter separator | the text that stands between the fields; it must not be empty
    "! @parameter t_field   | the fields in the order of the parts; name, len (0 = any length) and optional are read
    "! @parameter result    | one row per field of t_field that has a value
    CLASS-METHODS barcode_split_separator
      IMPORTING
        val           TYPE clike
        separator     TYPE clike
        t_field       TYPE ty_t_barcode_field
      RETURNING
        VALUE(result) TYPE ty_t_barcode_value.

    "! Splits a barcode of fixed layout: every field has its place, given by
    "! pos (from 1) and len (0 = to the end). Blanks around a value - the
    "! padding of a fixed layout - are dropped.
    "! Raises zabaputil_cx_util_util_error for a field without pos and for a field
    "! that is not optional and lies beyond the end of the barcode or is
    "! empty.
    "! Raises for a negative len too. len is where a field ends, not a
    "! check: a barcode that ends inside a field gives the shorter value.
    "! @parameter val     | the scan as received; CR/LF is dropped before the positions are counted
    "! @parameter t_field | the fields by pos and len; name and optional are read too, prefix is not
    "! @parameter result  | one row per field of t_field that has a value
    CLASS-METHODS barcode_split_position
      IMPORTING
        val           TYPE clike
        t_field       TYPE ty_t_barcode_field
      RETURNING
        VALUE(result) TYPE ty_t_barcode_value.

    "! Splits a barcode whose fields say what they are by a prefix: `P4711`
    "! is a material, `Q12` a quantity. One scan may hold one field or
    "! several with a separator between them - the group separator GS
    "! (ASCII 29) unless another one is named. The longest matching prefix
    "! wins, so `1T` is not read as `1`.
    "! Raises zabaputil_cx_util_util_error for a part that starts with no known
    "! prefix, a field that comes twice, a missing field that is not
    "! optional and a value longer than len.
    "! The prefix is cut off the value. A part that holds only its prefix
    "! counts as a missing field.
    "! @parameter val       | the scan as received; CR/LF is dropped, empty parts between two separators are skipped
    "! @parameter t_field   | the fields by prefix, case-sensitive; a field without a prefix is ignored, also when it is not optional
    "! @parameter separator | separator a scanner sends instead of GS
    "! @parameter result    | one row per field found, in the order of t_field
    CLASS-METHODS barcode_split_prefix
      IMPORTING
        val           TYPE clike
        t_field       TYPE ty_t_barcode_field
        separator     TYPE clike OPTIONAL
      RETURNING
        VALUE(result) TYPE ty_t_barcode_value.

    " ========== Binary tables ==========


    " ========== Parallel Processing ==========

    TYPES ty_t_object TYPE STANDARD TABLE OF REF TO object WITH EMPTY KEY.
    TYPES:
      BEGIN OF ty_s_parallel,
        "! position of the task in t_task
        index   TYPE i,
        "! the task after it ran - in parallel mode the copy that came back
        "! from the parallel session, holding the results it set
        task    TYPE REF TO object,
        "! error text if the task failed, initial otherwise
        message TYPE string,
      END OF ty_s_parallel.
    TYPES ty_t_parallel TYPE STANDARD TABLE OF ty_s_parallel WITH EMPTY KEY.


    " ========== Long Texts (SAPscript) ==========

    TYPES:
      BEGIN OF ty_s_longtext_line,
        "! paragraph format: `*` new paragraph, `/` new line, `=` continuous,
        "! initial = continuation separated by a blank
        format TYPE string,
        line   TYPE string,
      END OF ty_s_longtext_line.
    TYPES ty_t_longtext_line TYPE STANDARD TABLE OF ty_s_longtext_line WITH EMPTY KEY.


    " ========== RFC ==========


    " ========== qRFC inbound queues ==========

    TYPES:
      BEGIN OF ty_s_qrfc_queue,
        client  TYPE string,
        qname   TYPE string,
        dest    TYPE string,
        "! READY, RUNNING, STOP, SYSFAIL, CPICERR, RETRY, WAITING, ...
        qstate  TYPE string,
        "! number of entries in the queue
        qdeep   TYPE i,
        errmess TYPE string,
      END OF ty_s_qrfc_queue.
    TYPES ty_t_qrfc_queue TYPE STANDARD TABLE OF ty_s_qrfc_queue WITH EMPTY KEY.


    " ========== Interface monitoring: tRFC, IDoc, short dumps ==========

    TYPES:
      BEGIN OF ty_s_trfc,
        "! the transaction id of the LUW, 24 characters
        tid        TYPE string,
        "! the number of the call within its LUW
        luw_count  TYPE string,
        dest       TYPE string,
        function   TYPE string,
        "! CPICERR, SYSFAIL, RECORDED, EXECUTED, SYSLOAD, VBRECORD, ...
        status     TYPE string,
        error_text TYPE string,
        user       TYPE string,
        date       TYPE d,
        time       TYPE t,
        "! the number of attempts made so far
        retries    TYPE i,
        "! the transaction that made the call
        tcode      TYPE string,
        "! the host the call was made on
        host       TYPE string,
      END OF ty_s_trfc.
    TYPES ty_t_trfc TYPE STANDARD TABLE OF ty_s_trfc WITH EMPTY KEY.


    TYPES:
      BEGIN OF ty_s_idoc,
        "! the IDoc number, 16 digits
        docnum           TYPE string,
        "! 03 passed to port, 12 dispatched, 51 application error,
        "! 53 posted, 64 ready for the application, ...
        status           TYPE string,
        "! 1 outbound, 2 inbound
        direction        TYPE string,
        message_type     TYPE string,
        basic_type       TYPE string,
        extension        TYPE string,
        sender_port      TYPE string,
        "! partner type of the sender: LS, KU, LI, ...
        sender_type      TYPE string,
        sender_partner   TYPE string,
        receiver_port    TYPE string,
        receiver_type    TYPE string,
        receiver_partner TYPE string,
        created_date     TYPE d,
        created_time     TYPE t,
        changed_date     TYPE d,
        changed_time     TYPE t,
      END OF ty_s_idoc.
    TYPES ty_t_idoc TYPE STANDARD TABLE OF ty_s_idoc WITH EMPTY KEY.


    TYPES:
      BEGIN OF ty_s_idoc_status,
        "! the number of the status record within its second
        counter     TYPE string,
        date        TYPE d,
        time        TYPE t,
        status      TYPE string,
        "! the description of the status in the logon language (TEDS2)
        status_text TYPE string,
        "! the message of the status record with its variables filled in
        text        TYPE string,
        "! message type: S, I, W, E, A
        msgtype     TYPE string,
        msgid       TYPE string,
        msgno       TYPE string,
        user        TYPE string,
        program     TYPE string,
        "! the number of the segment the status is about
        segment     TYPE string,
        "! the field of that segment
        field       TYPE string,
      END OF ty_s_idoc_status.
    TYPES ty_t_idoc_status TYPE STANDARD TABLE OF ty_s_idoc_status WITH EMPTY KEY.


    TYPES:
      BEGIN OF ty_s_dump,
        date          TYPE d,
        time          TYPE t,
        "! the application server the dump was written on
        host          TYPE string,
        user          TYPE string,
        client        TYPE string,
        "! the work process index, which tells apart two dumps of one second
        modno         TYPE string,
        "! the runtime error: MESSAGE_TYPE_X, TIME_OUT, ...
        runtime_error TYPE string,
        "! the program that was running
        program       TYPE string,
      END OF ty_s_dump.
    TYPES ty_t_dump TYPE STANDARD TABLE OF ty_s_dump WITH EMPTY KEY.


    " ========== Workflow inbox (ERP Business Workflow) ==========
    " The work items of a user and what an approver does with them, by the
    " SAP_WAPI_* function modules, each called by name. Standard ABAP only.
    " A module that answers with a return code other than 0 raises
    " zabaputil_cx_util_util_error with its messages. with_commit: the
    " module commits (DO_COMMIT, the default); abap_false for a caller that
    " must not commit.

    TYPES:
      BEGIN OF ty_s_wf_item,
        "! the work item id, 12 digits
        workitem_id  TYPE string,
        "! the task: TS&lt;number&gt; a standard task, WS a workflow, ...
        task_id      TYPE string,
        "! the subject of the work item
        text         TYPE string,
        "! READY, SELECTED (reserved), STARTED (in process), COMMITTED
        "! (executed, to be confirmed), ...
        status       TYPE string,
        "! 1 highest to 9 lowest, 5 is normal
        priority     TYPE string,
        created_date TYPE d,
        created_time TYPE t,
        "! the latest end, initial for an item without a deadline
        due_date     TYPE d,
        due_time     TYPE t,
        "! the user who started the workflow
        creator      TYPE string,
        "! the user who forwarded the item, initial if nobody did
        forwarded_by TYPE string,
        "! a user decision (task TS00008267): wf_get_detail lists its
        "! alternatives, wf_decide completes it
        is_decision  TYPE abap_bool,
      END OF ty_s_wf_item.
    TYPES ty_t_wf_item TYPE STANDARD TABLE OF ty_s_wf_item WITH EMPTY KEY.


    TYPES:
      BEGIN OF ty_s_wf_object,
        "! BO a business object type, CL a class
        category TYPE string,
        "! the object type: BUS2012, ...
        type     TYPE string,
        "! the key of the object
        key      TYPE string,
      END OF ty_s_wf_object.
    TYPES ty_t_wf_object TYPE STANDARD TABLE OF ty_s_wf_object WITH EMPTY KEY.

    TYPES:
      BEGIN OF ty_s_wf_alternative,
        "! the key wf_decide takes
        key  TYPE string,
        text TYPE string,
      END OF ty_s_wf_alternative.
    TYPES ty_t_wf_alternative TYPE STANDARD TABLE OF ty_s_wf_alternative WITH EMPTY KEY.

    TYPES:
      BEGIN OF ty_s_wf_detail,
        workitem_id    TYPE string,
        "! the description of the task, its lines joined by a line feed
        description    TYPE string,
        "! the container elements with a single value: n the element, v
        "! the value
        t_container    TYPE ty_t_name_value,
        "! the objects attached to the work item
        t_object       TYPE ty_t_wf_object,
        "! abap_true if the item is a user decision
        is_decision    TYPE abap_bool,
        "! the question of a user decision
        decision_title TYPE string,
        "! the alternatives of a user decision
        t_alternative  TYPE ty_t_wf_alternative,
      END OF ty_s_wf_detail.


    " ========== BAPI ==========
    " Calling BAPIs and function modules: one message table, one LUW
    " contract. The message table (ct_bapiret / it_bapiret) is ANY table
    " whose rows carry the components of BAPIRET2 - TYPE, ID, NUMBER,
    " MESSAGE, MESSAGE_V1 to MESSAGE_V4 (BAPIRET2, BAPIRET1, BAPIRETURN1 and
    " the like; a component the row type does not have stays out). No DDIC
    " type in a signature and every module called by name, so the class
    " compiles everywhere - the modules themselves are Standard ABAP.

    TYPES:
      "! One message of a BAPI: the components of BAPIRET2 with their lengths,
      "! in ABAP types - for a caller that names no DDIC type of its own
      BEGIN OF ty_s_bapiret,
        type       TYPE c LENGTH 1,
        id         TYPE c LENGTH 20,
        number     TYPE n LENGTH 3,
        message    TYPE c LENGTH 220,
        log_no     TYPE c LENGTH 20,
        log_msg_no TYPE n LENGTH 6,
        message_v1 TYPE c LENGTH 50,
        message_v2 TYPE c LENGTH 50,
        message_v3 TYPE c LENGTH 50,
        message_v4 TYPE c LENGTH 50,
        parameter  TYPE c LENGTH 32,
        row        TYPE i,
        field      TYPE c LENGTH 30,
        system     TYPE c LENGTH 10,
      END OF ty_s_bapiret.
    "! The messages of a BAPI: BAPIRETTAB in ABAP types, a standard table
    "! with the default key like the DDIC type, so it fits a parameter
    "! typed with it
    TYPES ty_t_bapiret TYPE STANDARD TABLE OF ty_s_bapiret WITH DEFAULT KEY.

    "! Ends a call of a BAPI: sets cv_is_error when ct_bapiret holds a
    "! message of type E, A or X, and with iv_commit = abap_true commits
    "! (BAPI_TRANSACTION_COMMIT, wait) on success or rolls back
    "! (BAPI_TRANSACTION_ROLLBACK) on error. Without iv_commit the caller
    "! owns the LUW and nothing is committed. cv_is_error is only ever set,
    "! never cleared - an error flagged before survives success messages.
    "! A commit that cannot be called (ABAP Cloud) is added as error.
    "! Never raises: an exception of the commit or the rollback call ends
    "! as an error message in ct_bapiret. An error message the commit
    "! itself returns is added too and sets cv_is_error.
    "! @parameter iv_commit   | abap_true commits on success and rolls back on error; abap_false (default) only sets cv_is_error
    "! @parameter ct_bapiret  | the messages of the call, rows with a component TYPE or MSGTY; a commit that fails adds its message here
    "! @parameter cv_is_error | set to abap_true on an error, never cleared - pass the flag as the calls before left it
    CLASS-METHODS bapi_finish
      IMPORTING
        iv_commit   TYPE abap_bool DEFAULT abap_false
      CHANGING
        ct_bapiret  TYPE ANY TABLE
        cv_is_error TYPE abap_bool.

    "! abap_true if the message table holds a message of type E, A or X
    "! @parameter it_bapiret | any message table whose rows have a component TYPE or MSGTY, the type in upper case
    "! @parameter rv_error   | abap_false for an empty table and for rows that have neither TYPE nor MSGTY
    CLASS-METHODS bapi_check_is_error
      IMPORTING
        it_bapiret      TYPE ANY TABLE
      RETURNING
        VALUE(rv_error) TYPE abap_bool.


    "! Adds a message with a free text.
    "! The row gets the type and the text only - no message class and no
    "! number.
    "! @parameter iv_text    | the message text, written into the component MESSAGE
    "! @parameter iv_type    | the message type, stored in upper case; default E
    "! @parameter ct_bapiret | the table to add the row to; filled by name: TYPE or MSGTY and MESSAGE
    CLASS-METHODS bapi_msg_add_text
      IMPORTING
        iv_text    TYPE clike
        iv_type    TYPE clike DEFAULT 'E'
      CHANGING
        ct_bapiret TYPE ANY TABLE.

    "! Adds an exception as one error message with its text.
    "! Adds one row of type E with get_text of the exception. Public
    "! attributes of the exception that are named like message parts
    "! (MSGID, MSGNO, MSGV1, ...) fill class, number and variables.
    "! @parameter ix_error   | the exception; a reference that is not bound adds nothing
    "! @parameter ct_bapiret | the table to add the row to; filled by name: TYPE or MSGTY, ID or MSGID, NUMBER or MSGNO, MESSAGE, MESSAGE_V1..4 or MSGV1..4
    CLASS-METHODS bapi_msg_add_exception
      IMPORTING
        ix_error   TYPE REF TO cx_root
      CHANGING
        ct_bapiret TYPE ANY TABLE.

    "! Adds a single return structure (a BAPI's RETURN parameter), if it is
    "! filled - its components move by name into a new row.
    "! Unlike bapi_msg_add_table no other names are mapped: MSGTY of
    "! is_return does not fill TYPE of the row.
    "! @parameter is_return  | a structure, e.g. BAPIRET2; initial adds nothing; only components named as in the row of ct_bapiret are taken
    "! @parameter ct_bapiret | the table to add the row to; its row type has to be a structure
    CLASS-METHODS bapi_msg_add_bapiret2
      IMPORTING
        is_return  TYPE any
      CHANGING
        ct_bapiret TYPE ANY TABLE.


    "! A document or object number in the internal format: a number padded
    "! with leading zeros to iv_length, anything else only condensed - the
    "! conversion exit ALPHA (input) with a variable length, without the
    "! module (7.02 takes no ALPHA = IN WIDTH with a variable width)
    "! @parameter iv_value  | the number as text; blanks around it are removed, also from a value that is no number
    "! @parameter iv_length | the length to pad to; a number that is already longer is not cut
    "! @parameter rv_result | the padded number, or the value without blanks around it; empty for an empty value
    CLASS-METHODS conv_alpha_in
      IMPORTING
        iv_value         TYPE clike
        iv_length        TYPE i DEFAULT 10
      RETURNING
        VALUE(rv_result) TYPE string.

    "! A range with its numbers in the internal format: low and high of every
    "! line through conv_alpha_in, except a pattern (CP, NP) - what a user
    "! typed into a select-option for a document or object number
    "! @parameter val    | the range as the user typed it
    "! @parameter length | the length the numbers are padded to with leading zeros; a longer number is not cut
    "! @parameter result | a copy of val; a value that is not digits only is not padded, an empty one stays empty
    CLASS-METHODS range_alpha_in
      IMPORTING
        val           TYPE ty_t_range
        length        TYPE i DEFAULT 10
      RETURNING
        VALUE(result) TYPE ty_t_range.

    "! A document or object number as a user reads it: a number without its
    "! leading zeros, anything else only condensed - the conversion exit
    "! ALPHA (output) without the module, the counterpart of conv_alpha_in.
    "! A number of zeros only is `0`.
    "! @parameter iv_value  | the number as text; blanks around it are removed, also from a value that is no number
    "! @parameter rv_result | the number without leading zeros, or the value without blanks around it; empty for an empty value
    CLASS-METHODS conv_alpha_out
      IMPORTING
        iv_value         TYPE clike
      RETURNING
        VALUE(rv_result) TYPE string.

    "! A number as short text for a screen: no trailing zeros after the
    "! decimal separator, no separator when nothing follows it - 12.500
    "! becomes `12,5`, 120.000 becomes `120`, -0.250 becomes `-0,25`
    "! @parameter val           | the number, any numeric type
    "! @parameter sep_decimal   | the decimal separator written; initial gives a dot
    "! @parameter zero_as_blank | abap_true: 0 is an empty text
    "! @parameter result        | the text; `0` for 0 unless zero_as_blank is set
    CLASS-METHODS conv_number_to_string_short
      IMPORTING
        val           TYPE numeric
        sep_decimal   TYPE c DEFAULT ','
        zero_as_blank TYPE abap_bool DEFAULT abap_false
      RETURNING
        VALUE(result) TYPE string.

    "! A component of a structure, by its name, as text without leading and
    "! trailing blanks - empty when the structure has no such component or
    "! the component is a table or structure. For rows whose type is only
    "! known at runtime (BAPI tables, dynamic selects).
    "! Never raises: numbers and hex values come as text, a component
    "! that is not printable - a reference and an xstring included -
    "! gives an empty text.
    "! @parameter val    | the structure to read from, e.g. one row of a table whose type is only known at runtime
    "! @parameter comp   | the name of the component; passed on as given, not converted to upper case
    "! @parameter result | the value as text, runs of blanks inside it reduced to one blank (condense)
    CLASS-METHODS rtti_get_comp_as_string
      IMPORTING
        val           TYPE any
        comp          TYPE clike
      RETURNING
        VALUE(result) TYPE string.

    " ========== MIME Repository ==========


    " ========== Spool & Forms ==========


    TYPES:
      BEGIN OF ty_s_printer,
        "! the short name (4 characters) that SUBMIT ... TO ERP-SPOOL and
        "! the spool parameters take
        short_name  TYPE string,
        "! the long name the user sees (SPAD)
        name        TYPE string,
        device_type TYPE string,
        location    TYPE string,
        "! the comment maintained in SPAD
        message     TYPE string,
      END OF ty_s_printer.
    TYPES ty_t_printer TYPE STANDARD TABLE OF ty_s_printer WITH EMPTY KEY.


    " ========== Report Variants ==========

    TYPES:
      BEGIN OF ty_s_variant,
        variant TYPE string,
        text    TYPE string,
      END OF ty_s_variant.
    TYPES ty_t_variant TYPE STANDARD TABLE OF ty_s_variant WITH EMPTY KEY.
    TYPES:
      BEGIN OF ty_s_variant_value,
        "! name of the parameter or select-option
        selname TYPE string,
        "! `P` parameter, `S` select-option
        kind    TYPE string,
        sign    TYPE string,
        option  TYPE string,
        low     TYPE string,
        high    TYPE string,
      END OF ty_s_variant_value.
    TYPES ty_t_variant_value TYPE STANDARD TABLE OF ty_s_variant_value WITH EMPTY KEY.


    " ========== ABAP Messaging Channels ==========


    " ========== Attachments (Generic Object Services) ==========

    TYPES:
      BEGIN OF ty_s_gos,
        doc_id      TYPE string,
        file_name   TYPE string,
        description TYPE string,
        file_ext    TYPE string,
        size        TYPE i,
        created_by  TYPE string,
        created_on  TYPE d,
      END OF ty_s_gos.
    TYPES ty_t_gos TYPE STANDARD TABLE OF ty_s_gos WITH EMPTY KEY.


    " ========== Business Document Service (BDS) ==========

    " One document of a BDS object (CL_BDS_DOCUMENT_SET, transaction OAOR):
    " doc_id identifies it within classname / classtype / object_key,
    " created_at and changed_at are the KPro time stamps as they are stored
    " (YYYYMMDDhhmmss).
    TYPES:
      BEGIN OF ty_s_bds,
        doc_id      TYPE string,
        file_name   TYPE string,
        description TYPE string,
        mime_type   TYPE string,
        file_ext    TYPE string,
        doc_class   TYPE string,
        doc_type    TYPE string,
        size        TYPE i,
        created_by  TYPE string,
        created_at  TYPE string,
        changed_by  TYPE string,
        changed_at  TYPE string,
      END OF ty_s_bds.
    TYPES ty_t_bds TYPE STANDARD TABLE OF ty_s_bds WITH EMPTY KEY.

    " A class registered for BDS (table BDS_LOCL) with the table that links
    " its objects to their documents.
    TYPES:
      BEGIN OF ty_s_bds_class,
        classname  TYPE string,
        classtype  TYPE string,
        link_table TYPE string,
      END OF ty_s_bds_class.
    TYPES ty_t_bds_class TYPE STANDARD TABLE OF ty_s_bds_class WITH EMPTY KEY.


    " ========== Deep Comparison ==========


    TYPES:
      BEGIN OF ty_s_field_diff,
        fieldname TYPE string,
        old_value TYPE string,
        new_value TYPE string,
      END OF ty_s_field_diff.
    TYPES ty_t_field_diff TYPE STANDARD TABLE OF ty_s_field_diff WITH EMPTY KEY.


    " ========== Stopwatch ==========


    " ========== Authorization Check ==========

    " ========== Enum/Domain Helpers ==========


    " ========== Deep Field Access ==========


    " ========== Lock Extensions ==========

    " ========== Number Range ==========

    " ========== Change Documents ==========

    " ========== Background Job ==========

    " ========== Email ==========

    TYPES:
      BEGIN OF ty_syst,
        index TYPE i,
        pagno TYPE i,
        tabix TYPE i,
        tfill TYPE i,
        tlopc TYPE i,
        tmaxl TYPE i,
        toccu TYPE i,
        ttabc TYPE i,
        tstis TYPE i,
        ttabi TYPE i,
        dbcnt TYPE i,
        fdpos TYPE i,
        colno TYPE i,
        linct TYPE i,
        linno TYPE i,
        linsz TYPE i,
        pagct TYPE i,
        macol TYPE i,
        marow TYPE i,
        tleng TYPE i,
        sfoff TYPE i,
        willi TYPE i,
        lilli TYPE i,
        subrc TYPE i,
        fleng TYPE i,
        cucol TYPE i,
        curow TYPE i,
        lsind TYPE i,
        listi TYPE i,
        stepl TYPE i,
        tpagi TYPE i,
        winx1 TYPE i,
        winy1 TYPE i,
        winx2 TYPE i,
        winy2 TYPE i,
        winco TYPE i,
        winro TYPE i,
        windi TYPE i,
        srows TYPE i,
        scols TYPE i,
        loopc TYPE i,
        folen TYPE i,
        fodec TYPE i,
        tzone TYPE i,
        dayst TYPE c LENGTH 1,
        ftype TYPE c LENGTH 1,
        appli TYPE x LENGTH 2,
        fdayw TYPE int1,
        ccurs TYPE p LENGTH 9 DECIMALS 0,
        ccurt TYPE p LENGTH 9 DECIMALS 0,
        debug TYPE c LENGTH 1,
        ctype TYPE c LENGTH 1,
        input TYPE c LENGTH 1,
        langu TYPE c LENGTH 1,
        modno TYPE i,
        batch TYPE c LENGTH 1,
        binpt TYPE c LENGTH 1,
        calld TYPE c LENGTH 1,
        dynnr TYPE c LENGTH 4,
        dyngr TYPE c LENGTH 4,
        newpa TYPE c LENGTH 1,
        pri40 TYPE c LENGTH 1,
        rstrt TYPE c LENGTH 1,
        wtitl TYPE c LENGTH 1,
        cpage TYPE i,
        dbnam TYPE c LENGTH 20,
        mandt TYPE c LENGTH 3,
        prefx TYPE c LENGTH 3,
        fmkey TYPE c LENGTH 3,
        pexpi TYPE n LENGTH 1,
        prini TYPE n LENGTH 1,
        primm TYPE c LENGTH 1,
        prrel TYPE c LENGTH 1,
        playo TYPE c LENGTH 5,
        prbig TYPE c LENGTH 1,
        playp TYPE c LENGTH 1,
        prnew TYPE c LENGTH 1,
        prlog TYPE c LENGTH 1,
        pdest TYPE c LENGTH 4,
        plist TYPE c LENGTH 12,
        pauth TYPE n LENGTH 2,
        prdsn TYPE c LENGTH 6,
        pnwpa TYPE c LENGTH 1,
        callr TYPE c LENGTH 8,
        repi2 TYPE c LENGTH 40,
        rtitl TYPE c LENGTH 70,
        prrec TYPE c LENGTH 12,
        prtxt TYPE c LENGTH 68,
        prabt TYPE c LENGTH 12,
        lpass TYPE c LENGTH 4,
        nrpag TYPE c LENGTH 1,
        paart TYPE c LENGTH 16,
        prcop TYPE n LENGTH 3,
        batzs TYPE c LENGTH 1,
        bspld TYPE c LENGTH 1,
        brep4 TYPE c LENGTH 4,
        batzo TYPE c LENGTH 1,
        batzd TYPE c LENGTH 1,
        batzw TYPE c LENGTH 1,
        batzm TYPE c LENGTH 1,
        ctabl TYPE c LENGTH 4,
        dbsys TYPE c LENGTH 10,
        dcsys TYPE c LENGTH 4,
        macdb TYPE c LENGTH 4,
        sysid TYPE c LENGTH 8,
        opsys TYPE c LENGTH 10,
        pfkey TYPE c LENGTH 20,
        saprl TYPE c LENGTH 4,
        tcode TYPE c LENGTH 20,
        ucomm TYPE c LENGTH 70,
        cfwae TYPE c LENGTH 5,
        chwae TYPE c LENGTH 5,
        spono TYPE n LENGTH 10,
        sponr TYPE n LENGTH 10,
        waers TYPE c LENGTH 5,
        cdate TYPE d,
        datum TYPE d,
        slset TYPE c LENGTH 14,
        subty TYPE x LENGTH 1,
        subcs TYPE c LENGTH 1,
        group TYPE c LENGTH 1,
        ffile TYPE c LENGTH 8,
        uzeit TYPE t,
        dsnam TYPE c LENGTH 8,
        tabid TYPE c LENGTH 8,
        tfdsn TYPE c LENGTH 8,
        uname TYPE c LENGTH 12,
        lstat TYPE c LENGTH 16,
        abcde TYPE c LENGTH 26,
        marky TYPE c LENGTH 1,
        sfnam TYPE c LENGTH 30,
        tname TYPE c LENGTH 30,
        msgli TYPE c LENGTH 60,
        title TYPE c LENGTH 70,
        entry TYPE c LENGTH 72,
        lisel TYPE c LENGTH 255,
        uline TYPE c LENGTH 255,
        xcode TYPE c LENGTH 70,
        cprog TYPE c LENGTH 40,
        xprog TYPE c LENGTH 40,
        xform TYPE c LENGTH 30,
        ldbpg TYPE c LENGTH 40,
        tvar0 TYPE c LENGTH 20,
        tvar1 TYPE c LENGTH 20,
        tvar2 TYPE c LENGTH 20,
        tvar3 TYPE c LENGTH 20,
        tvar4 TYPE c LENGTH 20,
        tvar5 TYPE c LENGTH 20,
        tvar6 TYPE c LENGTH 20,
        tvar7 TYPE c LENGTH 20,
        tvar8 TYPE c LENGTH 20,
        tvar9 TYPE c LENGTH 20,
        msgid TYPE c LENGTH 20,
        msgty TYPE c LENGTH 1,
        msgno TYPE n LENGTH 3,
        msgv1 TYPE c LENGTH 50,
        msgv2 TYPE c LENGTH 50,
        msgv3 TYPE c LENGTH 50,
        msgv4 TYPE c LENGTH 50,
        oncom TYPE c LENGTH 1,
        vline TYPE c LENGTH 1,
        winsl TYPE c LENGTH 79,
        staco TYPE i,
        staro TYPE i,
        datar TYPE c LENGTH 1,
        host  TYPE c LENGTH 32,
        locdb TYPE c LENGTH 1,
        locop TYPE c LENGTH 1,
        datlo TYPE d,
        timlo TYPE t,
        zonlo TYPE c LENGTH 6,
      END OF ty_syst.

    TYPES:
      BEGIN OF ty_s_data_element_text,
        header TYPE string,
        short  TYPE string,
        medium TYPE string,
        long   TYPE string,
      END OF ty_s_data_element_text.

    " description is not filled any more (rtti_get_classes_impl_intf lost
    " its read_description, which no consumer set). The component stays: a
    " caller that calls the lookup dynamically declares the row itself, and
    " a dynamic call takes no table of another row type
    TYPES:
      BEGIN OF ty_s_class_descr,
        classname   TYPE string,
        description TYPE string,
      END OF ty_s_class_descr.
    TYPES ty_t_classes TYPE STANDARD TABLE OF ty_s_class_descr WITH DEFAULT KEY.

    TYPES:
      BEGIN OF ty_s_stack,
        class   TYPE string,
        include TYPE string,
        method  TYPE string,
        line    TYPE string,
      END OF ty_s_stack.
    TYPES ty_t_stack TYPE STANDARD TABLE OF ty_s_stack WITH DEFAULT KEY.


    TYPES:
      BEGIN OF ty_s_tenant,
        id                TYPE string,
        guid              TYPE string,
        subaccount_id     TYPE string,
        global_account_id TYPE string,
        ui_url            TYPE string,
      END OF ty_s_tenant.


    "! The system fields (sy) as a structure.
    "! Never raises.
    "! @parameter result | every field of sy that ty_syst has, copied by name - datum, uzeit, uname, mandt, langu, sysid, tcode, cprog, ...
    CLASS-METHODS context_get_sy
      RETURNING
        VALUE(result) TYPE ty_syst.

    "! True if the system is ABAP Cloud - decided once by whether the classic DDIC can be described.
    "! Never raises.
    "! @parameter result | abap_true on ABAP Cloud, abap_false on a system with the classic DDIC
    CLASS-METHODS check_abap_cloud
      RETURNING
        VALUE(result) TYPE abap_bool.

    " the system fields sy_get hands out, in the types SYST gives them
    TYPES:
      BEGIN OF ty_s_sy,
        datum TYPE d,
        uzeit TYPE t,
        uname TYPE c LENGTH 12,
        sysid TYPE c LENGTH 8,
        saprl TYPE c LENGTH 4,
      END OF ty_s_sy.

    " THE one place that reads a system field for its VALUE - date, time,
    " user, system id, release. Every other class asks here
    " (sy_get( )-uname), for two reasons: ABAP for Cloud Development reports
    " the old system fields on every statement that names one ("The old
    " variant of SY-DATUM should not be used ..."), so one reader is one
    " finding per field instead of one per use; and the day one of them
    " has to come from another API, it changes here and nowhere else.
    " Not meant: sy-subrc, sy-tabix and sy-index - those are the result of
    " the statement before them and have to be read where it stands
    "! Date, time, user, system id and release of the current session.
    "! Never raises.
    "! @parameter result | datum, uzeit, uname, sysid and saprl as sy has them at the call
    CLASS-METHODS sy_get
      RETURNING
        VALUE(result) TYPE ty_s_sy.

    "! Technical name of the current user.
    "! Raises when the name cannot be read on ABAP Cloud.
    "! @parameter result | the user name as in sy-uname; on ABAP Cloud the technical name CL_ABAP_CONTEXT_INFO answers
    CLASS-METHODS context_get_user_tech
      RETURNING
        VALUE(result) TYPE string.

    "! Creates a UUID, 32 characters (cl_system_uuid, then GUID_CREATE).
    "! Raises when neither CL_SYSTEM_UUID nor GUID_CREATE gives a UUID.
    "! @parameter result | the UUID as 32 characters without hyphens
    CLASS-METHODS uuid_get_c32
      RETURNING
        VALUE(result) TYPE string.


    "! Short, medium and long field label and heading of a data element.
    "! Never raises: a name that is no data element gives an empty
    "! result, a data element without any text gives its own name in all
    "! four fields.
    "! @parameter val    | the name of the data element; passed on as given, not converted to upper case
    "! @parameter result | header, short, medium and long; all four hold the name itself when the data element has no texts
    CLASS-METHODS rtti_get_data_element_texts
      IMPORTING
        val           TYPE clike
      RETURNING
        VALUE(result) TYPE ty_s_data_element_text.


    "! Decodes base64 text to binary.
    "! Never raises: where the system has no base64 class the text is
    "! decoded in plain ABAP, up to the first character that is no
    "! base64.
    "! @parameter val    | the base64 text; line breaks and blanks in it are ignored
    "! @parameter result | the decoded bytes
    CLASS-METHODS conv_decode_x_base64
      IMPORTING
        val           TYPE string
      RETURNING
        VALUE(result) TYPE xstring.

    "! Encodes binary as base64 text.
    "! Never raises: where the system has no base64 class the text is
    "! built in plain ABAP.
    "! @parameter val    | the bytes to encode; no bytes give an empty text
    "! @parameter result | the base64 text, filled with = to full groups of four characters
    CLASS-METHODS conv_encode_x_base64
      IMPORTING
        val           TYPE xstring
      RETURNING
        VALUE(result) TYPE string.

    "! Converts UTF-8 binary to text.
    "! Raises when the bytes are no valid UTF-8 (INVALID_UTF8) and when
    "! the system has no code page conversion class
    "! (UNSUPPORTED_CODEPAGE_API).
    "! @parameter val    | the bytes of a text in UTF-8
    "! @parameter result | the text the bytes stand for; empty for no bytes
    CLASS-METHODS conv_get_string_by_xstring
      IMPORTING
        val           TYPE xstring
      RETURNING
        VALUE(result) TYPE string.

    "! Converts text to UTF-8 binary.
    "! Raises only when neither CL_ABAP_CONV_CODEPAGE nor
    "! CL_ABAP_CONV_OUT_CE can convert on the system
    "! (UNSUPPORTED_CODEPAGE_API).
    "! @parameter val    | the text; an empty text gives no bytes
    "! @parameter result | the bytes of the text in UTF-8, without a byte order mark
    CLASS-METHODS conv_get_xstring_by_string
      IMPORTING
        val           TYPE string
      RETURNING
        VALUE(result) TYPE xstring.


    "! Classes that implement an interface.
    "! Raises when the repository lookup fails - SEO_INTERFACE_IMPLEM_GET_ALL
    "! on Standard ABAP, XCO on ABAP Cloud - so that a lookup that failed is
    "! not read as "no class implements it". An interface the repository
    "! does not know has no classes: the result is empty.
    "! @parameter val    | the name of the interface; passed on as given, not converted to upper case
    "! @parameter result | one row per class with its classname, the description is not filled; empty when no class implements the interface
    CLASS-METHODS rtti_get_classes_impl_intf
      IMPORTING
        val           TYPE clike
      RETURNING
        VALUE(result) TYPE ty_t_classes.

    "! The one class that implements an interface - initial when there is
    "! none. More than one raises zabaputil_cx_util_util_error (naming them):
    "! which one a lookup lists first differs between systems, so none is
    "! picked. Raises as well when the repository lookup fails (see
    "! rtti_get_classes_impl_intf) - on Standard ABAP and on ABAP Cloud
    "! @parameter val    | the name of the interface; passed on as given, not converted to upper case
    "! @parameter result | the name of the class in upper case; initial when no class implements the interface
    CLASS-METHODS rtti_get_class_impl_intf
      IMPORTING
        val           TYPE clike
      RETURNING
        VALUE(result) TYPE string.

    "! An instance of the one class that implements an interface (see
    "! rtti_get_class_impl_intf) - unbound when there is none. Raises when
    "! there is more than one, the class cannot be instantiated or the
    "! repository lookup fails; cast the result to the interface
    "! @parameter val    | the name of the interface; passed on as given, not converted to upper case
    "! @parameter result | the new instance, created without constructor parameters; unbound when no class implements the interface
    CLASS-METHODS rtti_create_by_intf
      IMPORTING
        val           TYPE clike
      RETURNING
        VALUE(result) TYPE REF TO object.

    " abap_true for values that can be rendered into a text without a
    " conversion dump - the elementary types. Anything structured (struct,
    " table, reference) must be excluded before a generic `|{ val }|`.
    "! True if the value can go into a string template - character-like, hex or numeric.
    "! Never raises.
    "! @parameter val    | any data object; only its type is looked at, not its content
    "! @parameter result | abap_true for c, n, d, t, string, x and the numeric types; abap_false for xstring, structures, tables and references
    CLASS-METHODS rtti_check_printable
      IMPORTING
        val           TYPE any
      RETURNING
        VALUE(result) TYPE abap_bool.

    " The source-code position an exception was raised at, as
    " `<program> / <include> / line <n>`; empty when the runtime supplies
    " none. Wraps cx_root->get_source_position so the dependency on the ERP
    " standard exception API stays inside this class. This is what identifies
    " the failing method for exceptions that carry no text of their own -
    " a CX_SY_MOVE_CAST_ERROR only says which types did not match, the
    " position says where.
    "! Program, include and line where an exception was raised.
    "! Never raises: the result is empty for a reference that is not
    "! bound, when the runtime supplies no position and in the transpiled
    "! runtime (sy-saprl OPEN).
    "! @parameter val    | the exception; a reference that is not bound gives an empty result
    "! @parameter result | program / include / line n - the include only when it differs from the program; empty when no position is known
    CLASS-METHODS error_get_source_position
      IMPORTING
        val           TYPE REF TO cx_root
      RETURNING
        VALUE(result) TYPE string.

    " Every public, non-static, non-constant attribute of an exception that
    " has a printable value - the class-specific payload the text alone does
    " not carry (source/target type of a cast error, the offending value of a
    " conversion error, DB object of an SQL error, ...). The general cx_root
    " attributes (PREVIOUS, TEXTID, IS_RESUMABLE, KERNEL_ERRID) are skipped -
    " the caller renders them itself or they carry no information.
    "! Public attributes of an exception object as name / value rows.
    "! Lists only instance attributes with a non-initial character-like,
    "! numeric or hex value; PREVIOUS, TEXTID, IS_RESUMABLE and
    "! KERNEL_ERRID are left out. Never raises: the result is empty for a
    "! reference that is not bound and for a class that cannot be
    "! described.
    "! @parameter val    | the exception; a reference that is not bound gives an empty result
    "! @parameter result | n the attribute name, v its value as trimmed text; empty when no attribute has a value
    CLASS-METHODS error_get_attributes
      IMPORTING
        val           TYPE REF TO cx_root
      RETURNING
        VALUE(result) TYPE ty_t_name_value.

    "! Fixed values of the domain behind an elementary type descriptor.
    "! Does not raise for a type that is no DDIC type or has no fixed
    "! values: the result is empty then.
    "! @parameter elemdescr | the descriptor of an elementary DDIC type; must be bound - it is not checked
    "! @parameter langu     | the language key of the texts, one character (as sy-langu)
    "! @parameter result    | low, high and the text (descr) of each fixed value; empty for a type without fixed values or no DDIC type
    CLASS-METHODS rtti_get_t_fixvalues
      IMPORTING
        elemdescr     TYPE REF TO cl_abap_elemdescr
        langu         TYPE clike
      RETURNING
        VALUE(result) TYPE ty_t_fix_val.


    "! The texts of all messages in any data (see msg_get_t), one line
    "! each - messages without a text are left out
    "! @parameter val    | any data msg_get_t reads: an exception, a message structure or table, a log object, a plain text
    "! @parameter val2   | fallback, read only when val gives no message
    "! @parameter result | one row per message that has a text, in the order of msg_get_t; empty when there is none
    CLASS-METHODS msg_get_texts
      IMPORTING
        val           TYPE any
        val2          TYPE any OPTIONAL
      RETURNING
        VALUE(result) TYPE string_table.

    "! The rank of a message type, the worse the higher: E, A and X 4, W 3,
    "! S 2, I 1, anything else 0
    "! @parameter val    | the message type, upper or lower case, blanks around it ignored
    "! @parameter result | the rank, 0 to 4; 0 also for an empty value
    CLASS-METHODS msg_get_type_rank
      IMPORTING
        val           TYPE clike
      RETURNING
        VALUE(result) TYPE i.


    "! The messages in any data (see msg_get_t) with their UI5 message type
    "! (Error, Warning, Success, Information) - for a MessageStrip, a
    "! MessageView or a list; messages without a text are left out
    "! @parameter val    | any data msg_get_t reads: an exception, a message structure or table, a log object, a plain text
    "! @parameter val2   | fallback, read only when val gives no message
    "! @parameter result | type and text per message - Information also for a message without a known type; empty when no message has a text
    CLASS-METHODS ui5_get_msg_t
      IMPORTING
        val           TYPE any
        val2          TYPE any OPTIONAL
      RETURNING
        VALUE(result) TYPE ty_t_ui5_msg.


    "! Sets one message component (id, no, type, text, v1..4, ...) by its name in a ty_s_msg message.
    "! Also maps ARBGB, TXTNR, NO, M_SEVERITY and TIME_STMP. Never
    "! raises: a TIME_STMP value that is no number leaves the timestamp
    "! empty.
    "! @parameter name   | the component name in upper case: ID, MSGID, NUMBER, MSGNO, TYPE, MSGTY, MESSAGE, TEXT, MESSAGE_V1, MSGV1, V1 and the like
    "! @parameter val    | the value of that component; a table, a structure or a reference is ignored
    "! @parameter msg    | the message built so far; it comes back with the one component set
    "! @parameter result | msg with the component set; msg unchanged for a name that is no message component
    CLASS-METHODS msg_map
      IMPORTING
        name          TYPE clike
        val           TYPE data
        msg           TYPE ty_s_msg
      RETURNING
        VALUE(result) TYPE ty_s_msg.

    TYPES: BEGIN OF ty_usr01,
             mandt         TYPE c LENGTH 3,     " Client
             bname         TYPE c LENGTH 12,    " User Name
             stcod         TYPE c LENGTH 20,    " Start Menu (old)
             spld          TYPE c LENGTH 4,     " Output Device
             splg          TYPE c LENGTH 1,     " Print Parameter 1
             spdb          TYPE c LENGTH 1,     " Print Parameter 2
             spda          TYPE c LENGTH 1,     " Print Parameter 3
             datfm         TYPE c LENGTH 1,     " Date Format
             dcpfm         TYPE c LENGTH 1,     " Decimal Format
             hdest         TYPE c LENGTH 8,     " Host Destination
             hmand         TYPE c LENGTH 3,     " Default Host Client
             hname         TYPE c LENGTH 12,    " Default Host Username
             menon         TYPE c LENGTH 1,     " Automatic Start
             menue         TYPE c LENGTH 20,    " Menu Name
             strtt         TYPE c LENGTH 20,    " Start Menu (again)
             langu         TYPE c LENGTH 1,     " Logon Language
             cattkennz     TYPE c LENGTH 1,     " CATT Test Status
             timefm        TYPE c LENGTH 1,     " Time Format (12h/24h)
             ianatzonecode TYPE n LENGTH 4,     " IANA Timezone Code
           END OF ty_usr01.

    TYPES:
      BEGIN OF ty_s_dfies,
        tabname     TYPE c LENGTH 30,
        fieldname   TYPE c LENGTH 30,
        langu       TYPE string,
        position    TYPE n LENGTH 4,
        offset      TYPE n LENGTH 6,
        domname     TYPE c LENGTH 30,
        rollname    TYPE c LENGTH 30,
        checktable  TYPE c LENGTH 30,
        leng        TYPE n LENGTH 6,
        intlen      TYPE n LENGTH 6,
        outputlen   TYPE n LENGTH 6,
        decimals    TYPE n LENGTH 6,
        datatype    TYPE c LENGTH 4,
        inttype     TYPE c LENGTH 1,
        reftable    TYPE c LENGTH 30,
        reffield    TYPE c LENGTH 30,
        precfield   TYPE c LENGTH 30,
        authorid    TYPE c LENGTH 3,
        memoryid    TYPE c LENGTH 20,
        logflag     TYPE c LENGTH 1,
        mask        TYPE c LENGTH 20,
        masklen     TYPE n LENGTH 4,
        convexit    TYPE c LENGTH 5,
        headlen     TYPE n LENGTH 2,
        scrlen1     TYPE n LENGTH 2,
        scrlen2     TYPE n LENGTH 2,
        scrlen3     TYPE n LENGTH 2,
        fieldtext   TYPE c LENGTH 60,
        reptext     TYPE c LENGTH 55,
        scrtext_s   TYPE c LENGTH 10,
        scrtext_m   TYPE c LENGTH 20,
        scrtext_l   TYPE c LENGTH 40,
        keyflag     TYPE c LENGTH 1,
        lowercase   TYPE c LENGTH 1,
        mac         TYPE c LENGTH 1,
        genkey      TYPE c LENGTH 1,
        noforkey    TYPE c LENGTH 1,
        valexi      TYPE c LENGTH 1,
        noauthch    TYPE c LENGTH 1,
        sign        TYPE c LENGTH 1,
        dynpfld     TYPE c LENGTH 1,
        f4availabl  TYPE c LENGTH 1,
        comptype    TYPE c LENGTH 1,
        lfieldname  TYPE c LENGTH 132,
        ltrflddis   TYPE c LENGTH 1,
        bidictrlc   TYPE c LENGTH 1,
        outputstyle TYPE n LENGTH 2,
        nohistory   TYPE c LENGTH 1,
        ampmformat  TYPE c LENGTH 1,
      END OF ty_s_dfies,
      ty_t_dfies TYPE STANDARD TABLE OF ty_s_dfies WITH DEFAULT KEY.


    TYPES trobj_name     TYPE c LENGTH 120.
    TYPES sxco_transport TYPE c LENGTH 20.
    TYPES:
      BEGIN OF ty_s_transport,
        short_description TYPE string,
        transport         TYPE sxco_transport,
        task              TYPE sxco_transport,
        selkz             TYPE abap_bool,
        locl              TYPE abap_bool,
      END OF ty_s_transport.

    TYPES ty_t_data TYPE STANDARD TABLE OF ty_s_transport WITH EMPTY KEY.

    TYPES:
      BEGIN OF ty_s_dfies_2,
        tabname     TYPE c LENGTH 30,  " Table Name
        fieldname   TYPE c LENGTH 30,  " Field Name
        langu       TYPE c LENGTH 1,   " Language Key
        position    TYPE n LENGTH 4,   " Position of the field in the table
        offset      TYPE n LENGTH 6,   " Offset of a field
        domname     TYPE c LENGTH 30,  " Domain name
        rollname    TYPE c LENGTH 30,  " Data element (semantic domain)
        checktable  TYPE c LENGTH 30,  " Check Table
        leng        TYPE n LENGTH 6,   " Length (Characters)
        intlen      TYPE n LENGTH 6,   " Internal Length (Bytes)
        outputlen   TYPE n LENGTH 6,   " Output Length
        decimals    TYPE n LENGTH 6,   " Number of Decimal Places
        datatype    TYPE c LENGTH 4,   " Dynpro Data Type
        inttype     TYPE c LENGTH 1,   " ABAP Data Type (C,D,N,...)
        reftable    TYPE c LENGTH 30,  " Reference Table
        reffield    TYPE c LENGTH 30,  " Reference Field
        precfield   TYPE c LENGTH 30,  " Included Table Name
        authorid    TYPE c LENGTH 3,   " Authorization Class
        memoryid    TYPE c LENGTH 20,  " Set/Get Parameter ID
        logflag     TYPE c LENGTH 1,   " Change Documents Indicator
        mask        TYPE c LENGTH 20,  " Template
        masklen     TYPE n LENGTH 4,   " Template Length
        convexit    TYPE c LENGTH 5,   " Conversion Routine
        headlen     TYPE n LENGTH 2,   " Heading Length
        scrlen1     TYPE n LENGTH 2,   " Short Field Label Length
        scrlen2     TYPE n LENGTH 2,   " Medium Field Label Length
        scrlen3     TYPE n LENGTH 2,   " Long Field Label Length
        fieldtext   TYPE c LENGTH 60,  " Short Description
        reptext     TYPE c LENGTH 55,  " Heading
        scrtext_s   TYPE c LENGTH 10,  " Short Field Label
        scrtext_m   TYPE c LENGTH 20,  " Medium Field Label
        scrtext_l   TYPE c LENGTH 40,  " Long Field Label
        keyflag     TYPE c LENGTH 1,   " Key Field Indicator
        lowercase   TYPE c LENGTH 1,   " Lowercase Allowed
        mac         TYPE c LENGTH 1,   " Search Help Attached
        genkey      TYPE c LENGTH 1,   " Flag (X or Blank)
        noforkey    TYPE c LENGTH 1,   " Flag (X or Blank)
        valexi      TYPE c LENGTH 1,   " Fixed Values Exist
        noauthch    TYPE c LENGTH 1,   " Flag (X or Blank)
        sign        TYPE c LENGTH 1,   " Sign Flag
        dynpfld     TYPE c LENGTH 1,   " Field Displayed on Dynpro
        f4availabl  TYPE c LENGTH 1,   " Input Help Available
        comptype    TYPE c LENGTH 1,   " Component Type
        lfieldname  TYPE c LENGTH 132, " Long Field Name
        ltrflddis   TYPE c LENGTH 1,   " Left-to-Right Write Direction
        bidictrlc   TYPE c LENGTH 1,   " No BIDI Character Filtering
        outputstyle TYPE n LENGTH 2,   " Output Style (Decfloat Types)
        nohistory   TYPE c LENGTH 1,   " Input History Deactivated
        ampmformat  TYPE c LENGTH 1,   " AM/PM Time Format Indicator
      END OF ty_s_dfies_2.
    TYPES ty_t_dfies_2 TYPE STANDARD TABLE OF ty_s_dfies_2 WITH EMPTY KEY.

    TYPES:
      BEGIN OF ty_shlp_intdescr,
        issimple         TYPE c LENGTH 1,   " Elementary Search Help Flag
        hotkey           TYPE c LENGTH 1,   " Hot Key
        selmtype         TYPE c LENGTH 1,   " Category of Selection Method
        selmethod        TYPE c LENGTH 30,  " Selection Method Name
        texttab          TYPE c LENGTH 30,  " Text Table Name
        selmexit         TYPE c LENGTH 30,  " Search Help Exit
        dialogtype       TYPE c LENGTH 1,   " Dialog Type
        ddlanguage       TYPE c LENGTH 1,   " Language Key
        ddtext           TYPE c LENGTH 60,  " Short Text
        dialoginfo       TYPE c LENGTH 1,   " Flag: SELFIELDS/LISTFIELDS read
        f4state          TYPE c LENGTH 1,   " Internal Usage Only
        tabname          TYPE c LENGTH 30,  " Table Name
        fieldname        TYPE c LENGTH 30,  " Field Name
        title            TYPE c LENGTH 60,  " Title Text
        history          TYPE c LENGTH 1,   " Deprecated Usage
        handle           TYPE int4,         " Reference Handle (int4)
        autosuggest      TYPE c LENGTH 1,   " Autosuggest Flag
        fuzzy_search     TYPE c LENGTH 1,   " Fuzzy Search Flag
        fuzzy_similarity TYPE p DECIMALS 1 LENGTH 2, " Accuracy for Fuzzy Search (DEC 2,1)
      END OF ty_shlp_intdescr.

    TYPES:
      BEGIN OF ty_ddshiface,
        shlpfield  TYPE c LENGTH 30,  " Field Name for Pass by Value to F4 Help
        valtabname TYPE c LENGTH 30,  " Structure Name for Input Help Assignment
        valfield   TYPE c LENGTH 132, " Field for Input Help Assignment
        value      TYPE c LENGTH 132, " Field Content from Dynpro
        internal   TYPE c LENGTH 1,   " Flag: Internal Representation
        dispfield  TYPE c LENGTH 1,   " Display-Only Field Flag
        f4field    TYPE c LENGTH 1,   " F4 Pressed Flag
        topshlpnam TYPE c LENGTH 30,  " Higher-Level Search Help Name
        topshlpfld TYPE c LENGTH 30,  " Field of Higher-Level Search Help
      END OF ty_ddshiface.

    TYPES:
      BEGIN OF ty_ddshfprop,
        fieldname  TYPE c LENGTH 30, " Name of Search Help Parameter
        shlpinput  TYPE c LENGTH 1,  " IMPORT Parameter Flag
        shlpoutput TYPE c LENGTH 1,  " EXPORT Parameter Flag
        shlpselpos TYPE n LENGTH 2,  " Position in Dialog Box
        shlplispos TYPE n LENGTH 2,  " Position in Hit List
        shlpseldis TYPE c LENGTH 1,  " Display Field in Dialog Box
        defaultval TYPE c LENGTH 21, " Default Value
      END OF ty_ddshfprop.

    TYPES:
      BEGIN OF ty_ddshselopt,
        shlpname  TYPE c LENGTH 30, " Name of Search Help
        shlpfield TYPE c LENGTH 30, " Name of Search Help Parameter
        sign      TYPE c LENGTH 1,  " Include/Exclude Flag (I/E)
        option    TYPE c LENGTH 2,  " Selection Option (EQ/BT/CP/..)
        low       TYPE c LENGTH 45, " Low Value for Selection
        high      TYPE c LENGTH 45, " High Value for Selection
      END OF ty_ddshselopt.

    TYPES:
      BEGIN OF ty_ddshtextsearch_field,
        fieldname TYPE c LENGTH 30, " Name of a searchable field (freely chosen, system-independent)
      END OF ty_ddshtextsearch_field.

    TYPES tt_ddshtextsearch_fields TYPE STANDARD TABLE OF ty_ddshtextsearch_field WITH DEFAULT KEY.

    TYPES:
      BEGIN OF ty_ddshtextsearch,
        request TYPE c LENGTH 60,              " Text Search Request
        fields  TYPE tt_ddshtextsearch_fields, " Fields eligible for text search
      END OF ty_ddshtextsearch.

    TYPES:
      BEGIN OF ty_shlp_descr,
        shlpname   TYPE c LENGTH 30,       " Name of a Search Help
        shlptype   TYPE c LENGTH 2,        " Type of an input help (fixed values)
        intdescr   TYPE ty_shlp_intdescr,  " Placeholder for Internal Info of Search Help
        interface  TYPE STANDARD TABLE OF ty_ddshiface WITH EMPTY KEY,                      " Placeholder for Interface of Search Help
        fielddescr TYPE STANDARD TABLE OF ty_s_dfies_2 WITH EMPTY KEY,
        fieldprop  TYPE STANDARD TABLE OF ty_ddshfprop WITH EMPTY KEY,
        selopt     TYPE STANDARD TABLE OF ty_ddshselopt WITH EMPTY KEY,
        textsearch TYPE ty_ddshtextsearch,
      END OF ty_shlp_descr.


    " ========== Business Application Log (BAL) ==========

    TYPES:
      BEGIN OF ty_s_bal_header,
        log_handle  TYPE string,
        object      TYPE string,
        subobject   TYPE string,
        external_id TYPE string,
        log_date    TYPE d,
        log_time    TYPE t,
        user        TYPE string,
        "! the number of messages (BALHDR-MSG_CNT_AL); 0 on ABAP Cloud,
        "! where the search reads the headers only
        msg_count   TYPE i,
      END OF ty_s_bal_header.
    TYPES ty_t_bal_header TYPE STANDARD TABLE OF ty_s_bal_header WITH EMPTY KEY.

    TYPES:
      BEGIN OF ty_s_bal_header_count,
        log_handle TYPE string,
        "! the transaction (BALHDR-ALTCODE), the program (ALPROG), the log
        "! mode (ALMODE) and the problem class (PROBCLASS) of the log
        tcode      TYPE string,
        program    TYPE string,
        mode       TYPE string,
        probclass  TYPE string,
        "! the number of messages, of all (MSG_CNT_AL) and of each type
        cnt_all    TYPE i,
        cnt_a      TYPE i,
        cnt_e      TYPE i,
        cnt_w      TYPE i,
        cnt_i      TYPE i,
        cnt_s      TYPE i,
      END OF ty_s_bal_header_count.
    TYPES ty_t_bal_header_count TYPE STANDARD TABLE OF ty_s_bal_header_count WITH EMPTY KEY.


    "! Application logs by object, subobject, external id, date and user.
    "! Raises when the search fails - on-premise also when no criterion
    "! at all is given, BAL_DB_SEARCH takes no empty filter; no log found
    "! is an empty result. On ABAP Cloud the days are days in UTC, a
    "! date that is no day of the calendar raises, and a log whose header
    "! names no user passes the user filter.
    "! @parameter object    | the log object, compared exactly - no pattern; initial does not restrict (on-premise)
    "! @parameter subobject | the subobject, compared exactly; initial does not restrict (on-premise)
    "! @parameter id        | the external id of the log, compared exactly; initial does not restrict (on-premise)
    "! @parameter date_from | the first day of the log date; initial with date_to given: 1900-01-01
    "! @parameter date_to   | the last day, included; initial with date_from given: today on-premise, no end on ABAP Cloud
    "! @parameter user      | the user who wrote the log; initial: every user; on ABAP Cloud compared after the read, upper and lower case alike
    "! @parameter result    | one row per log with its handle, not sorted by age; empty when no log matches
    CLASS-METHODS bal_search
      IMPORTING
        object        TYPE clike OPTIONAL
        subobject     TYPE clike OPTIONAL
        id            TYPE clike OPTIONAL
        date_from     TYPE d OPTIONAL
        date_to       TYPE d OPTIONAL
        !user         TYPE clike OPTIONAL
      RETURNING
        VALUE(result) TYPE ty_t_bal_header.


    "! Messages of the application logs of an object, subobject and external id.
    "! Raises when the logs cannot be searched or loaded - on-premise
    "! also when all three keys are initial, BAL_DB_SEARCH takes no empty
    "! filter. On-premise a message that cannot be read is left out, and
    "! the logs this call loaded are taken out of the memory of the
    "! session again.
    "! @parameter object    | the log object, compared exactly; initial does not restrict (on-premise)
    "! @parameter subobject | the subobject, compared exactly; initial does not restrict (on-premise)
    "! @parameter id        | the external id of the log, compared exactly; initial does not restrict (on-premise)
    "! @parameter result    | the messages of every log found, one log after the other; empty when no log matches
    CLASS-METHODS bal_read
      IMPORTING
        object        TYPE clike
        subobject     TYPE clike
        id            TYPE clike
      RETURNING
        VALUE(result) TYPE ty_t_msg.


    "! with_commit: COMMIT WORK after the log is saved (the default, as
    "! before the parameter existed) - that commits the caller's open work
    "! too. abap_false leaves the commit to the caller, whose LUW then
    "! writes the log: a RAP handler must not commit, a program that may
    "! still roll back should not.
    "! second_db_connection: the log is written through a database
    "! connection of its own and committed there - it survives a rollback
    "! of the caller, whose work stays open (with_commit is then not used).
    "! assign_to_job: the log belongs to the running application job and
    "! shows in its log (ABAP Cloud; on-premise without effect).
    "! expiry_date: the day the log may be deleted from; keep_until_expiry:
    "! not before. result: the handle of the log.
    "! Raises when the log cannot be created, a message cannot be added
    "! or the save fails.
    "! @parameter object               | the log object, passed as given - not converted to upper case
    "! @parameter subobject            | the subobject of the log object, passed as given
    "! @parameter id                   | the external id of the log, a text of the caller - what bal_read and bal_search find it by
    "! @parameter t_log                | a row with id and no is a message with v1 to v4, any other its text (200 characters on-premise); type initial is I
    "! @parameter with_commit          | COMMIT WORK AND WAIT after the save - abap_false for a caller that must not commit; not used with second_db_connection
    "! @parameter second_db_connection | abap_true saves and commits the log on a database connection of its own; the work of the caller stays open
    "! @parameter assign_to_job        | abap_true assigns the log to the running application job on ABAP Cloud; not used on-premise
    "! @parameter expiry_date          | the day the log may be deleted from; initial sets no expiry, keep_until_expiry is then not used
    "! @parameter keep_until_expiry    | abap_true: the log is not to be deleted before expiry_date; only used together with expiry_date
    "! @parameter result               | the handle of the new log
    CLASS-METHODS bal_create
      IMPORTING
        object               TYPE clike
        subobject            TYPE clike
        id                   TYPE clike
        t_log                TYPE ty_t_msg
        with_commit          TYPE abap_bool DEFAULT abap_true
        second_db_connection TYPE abap_bool DEFAULT abap_false
        assign_to_job        TYPE abap_bool DEFAULT abap_false
        expiry_date          TYPE d OPTIONAL
        keep_until_expiry    TYPE abap_bool DEFAULT abap_false
      RETURNING
        VALUE(result)        TYPE string.

    "! Appends to the newest log of object, subobject and id (on-premise;
    "! on ABAP Cloud the first one the log API returns), or creates one.
    "! with_commit, second_db_connection and assign_to_job as in
    "! bal_create. result: the handle of the log.
    "! Raises when the search, adding a message or the save fails. A log
    "! created here has no expiry date.
    "! @parameter object               | the log object, compared exactly; initial does not restrict the search (on-premise)
    "! @parameter subobject            | the subobject, compared exactly; initial does not restrict the search (on-premise)
    "! @parameter id                   | the external id of the log, compared exactly; initial does not restrict the search (on-premise)
    "! @parameter t_log                | a row with id and no is a message with v1 to v4, any other its text (200 characters on-premise); type initial is I
    "! @parameter with_commit          | COMMIT WORK AND WAIT after the save - abap_false for a caller that must not commit; not used with second_db_connection
    "! @parameter second_db_connection | abap_true saves and commits the log on a database connection of its own; the work of the caller stays open
    "! @parameter assign_to_job        | abap_true assigns the log to the running application job on ABAP Cloud; not used on-premise
    "! @parameter result               | the handle of the log the messages went to - the one found or the new one
    CLASS-METHODS bal_update
      IMPORTING
        object               TYPE clike
        subobject            TYPE clike
        id                   TYPE clike
        t_log                TYPE ty_t_msg
        with_commit          TYPE abap_bool DEFAULT abap_true
        second_db_connection TYPE abap_bool DEFAULT abap_false
        assign_to_job        TYPE abap_bool DEFAULT abap_false
      RETURNING
        VALUE(result)        TYPE string.


    " ========== Transport Requests ==========

    TYPES:
      BEGIN OF ty_s_tr_object,
        pgmid    TYPE string,
        object   TYPE string,
        obj_name TYPE string,
      END OF ty_s_tr_object.
    TYPES ty_t_tr_object TYPE STANDARD TABLE OF ty_s_tr_object WITH EMPTY KEY.

    TYPES:
      BEGIN OF ty_s_tr_request,
        trkorr      TYPE string,
        description TYPE string,
        owner       TYPE string,
        status      TYPE string,
        type        TYPE string,
      END OF ty_s_tr_request.
    TYPES ty_t_tr_request TYPE STANDARD TABLE OF ty_s_tr_request WITH EMPTY KEY.


    TYPES:
      BEGIN OF ty_s_tr_table_key,
        tabname TYPE string,
        "! the key of the entries (E071K-TABKEY), generic with `*`
        tabkey  TYPE string,
      END OF ty_s_tr_table_key.
    TYPES ty_t_tr_table_key TYPE STANDARD TABLE OF ty_s_tr_table_key WITH EMPTY KEY.


    TYPES:
      BEGIN OF ty_s_tr_header,
        trkorr      TYPE string,
        description TYPE string,
        owner       TYPE string,
        "! D modifiable, L locked, R / N released
        status      TYPE string,
        "! K workbench, W customizing, T transport of copies, ... (E070-TRFUNCTION)
        type        TYPE string,
        target      TYPE string,
        "! the request of a task, empty for a request
        parent      TYPE string,
        date        TYPE d,
        time        TYPE t,
      END OF ty_s_tr_header.
    TYPES ty_t_tr_header TYPE STANDARD TABLE OF ty_s_tr_header WITH EMPTY KEY.


    " ========== Enqueue/Dequeue Locks ==========

    TYPES:
      BEGIN OF ty_s_lock_param,
        name  TYPE c LENGTH 30,
        value TYPE string,
      END OF ty_s_lock_param.
    TYPES ty_t_lock_param TYPE STANDARD TABLE OF ty_s_lock_param WITH DEFAULT KEY.

    TYPES:
      BEGIN OF ty_s_lock,
        lock_object TYPE string,
        argument    TYPE string,
        user        TYPE string,
        mode        TYPE string,
        client      TYPE string,
        date        TYPE d,
        time        TYPE t,
        owner       TYPE string,
        owner_vb    TYPE string,
      END OF ty_s_lock.
    TYPES ty_t_lock TYPE STANDARD TABLE OF ty_s_lock WITH DEFAULT KEY.


    TYPES:
      BEGIN OF ty_s_lock_object,
        "! the lock object (DD25L-VIEWNAME), ENQUEUE_&lt;name&gt; its module
        name    TYPE string,
        tabname TYPE string,
      END OF ty_s_lock_object.
    TYPES ty_t_lock_object TYPE STANDARD TABLE OF ty_s_lock_object WITH EMPTY KEY.


    " ========== System Services ==========

    TYPES:
      BEGIN OF ty_s_changdoc,
        changenr  TYPE string,
        username  TYPE string,
        udate     TYPE d,
        utime     TYPE t,
        tcode     TYPE string,
        fieldname TYPE string,
        old_value TYPE string,
        new_value TYPE string,
        tabname   TYPE string,
        chngind   TYPE string,
      END OF ty_s_changdoc.
    TYPES ty_t_changdoc TYPE STANDARD TABLE OF ty_s_changdoc WITH EMPTY KEY.

    "! AUTHORITY-CHECK of one field and the activity. activity initial
    "! checks the field alone - for an object without ACTVT (S_ADMI_FCD,
    "! S_TCODE), where naming ACTVT would always fail.
    "! Never raises: an object or a field that does not exist answers
    "! abap_false like a missing authorization.
    "! @parameter object   | the authorization object, passed as given - not converted to upper case; cut at 10 characters
    "! @parameter field    | the field of the object to check, passed as given; cut at 10 characters
    "! @parameter value    | the value the user needs for the field; cut at 40 characters
    "! @parameter activity | the value for ACTVT, two characters (default 03); initial leaves ACTVT out of the check
    "! @parameter result   | abap_true when the check of the current user ends with sy-subrc 0; abap_false for every other outcome
    CLASS-METHODS auth_check
      IMPORTING
        object        TYPE clike
        field         TYPE clike
        !value        TYPE clike
        activity      TYPE clike DEFAULT '03'
      RETURNING
        VALUE(result) TYPE abap_bool.


    "! The text of a message with its variables. langu: the language of
    "! the text on-premise (read from T100); on ABAP Cloud the text is the
    "! one of the logon language whatever langu says. A message that has
    "! no text comes back as `ID NO: v1 v2 v3 v4`.
    "! Never raises: a text that does not exist in langu comes in the
    "! logon language.
    "! @parameter msgid  | the message class, e.g. `SY`; at most 20 characters
    "! @parameter msgno  | the message number, at most three digits
    "! @parameter v1     | the first variable of the message; cut to 50 characters
    "! @parameter v2     | the second variable; cut to 50 characters
    "! @parameter v3     | the third variable; cut to 50 characters
    "! @parameter v4     | the fourth variable; cut to 50 characters
    "! @parameter langu  | the one-character key sy-langu holds (`E`, `D`) or the two-letter ISO code (`EN`, `de`); initial or a code that is not known reads the logon language
    "! @parameter result | the text with the variables in their places; never empty
    CLASS-METHODS text_get
      IMPORTING
        msgid         TYPE clike
        msgno         TYPE clike
        v1            TYPE clike OPTIONAL
        v2            TYPE clike OPTIONAL
        v3            TYPE clike OPTIONAL
        v4            TYPE clike OPTIONAL
        langu         TYPE clike DEFAULT sy-langu
      RETURNING
        VALUE(result) TYPE string.

    TYPES:
      BEGIN OF ty_s_mail_attachment,
        " the file name the recipient sees, with its extension
        name      TYPE string,
        " initial: from the extension of the name (file_get_mimetype)
        mime_type TYPE string,
        content   TYPE xstring,
      END OF ty_s_mail_attachment,
      ty_t_mail_attachment TYPE STANDARD TABLE OF ty_s_mail_attachment WITH EMPTY KEY.


    TYPES:
      BEGIN OF ty_s_job,
        jobname  TYPE string,
        jobcount TYPE string,
      END OF ty_s_job.

    TYPES:
      BEGIN OF ty_s_job_param,
        "! the name of the parameter or select-option of the job template
        name    TYPE string,
        "! its values as select-option rows; a row without sign and option
        "! is I EQ, a value has 255 characters at most
        t_range TYPE ty_t_range,
      END OF ty_s_job_param.
    TYPES ty_t_job_param TYPE STANDARD TABLE OF ty_s_job_param WITH EMPTY KEY.


    TYPES:
      BEGIN OF ty_s_numrange,
        number            TYPE string,
        returned_quantity TYPE i,
        returncode        TYPE string,
      END OF ty_s_numrange.


    TYPES:
      BEGIN OF ty_s_numrange_interval,
        object      TYPE string,
        subobject   TYPE string,
        "! the interval (NR_RANGE_NR)
        interval    TYPE string,
        toyear      TYPE string,
        from_number TYPE string,
        to_number   TYPE string,
        "! the last number given
        current     TYPE string,
        "! numbers are given by the caller, not by the interval
        external    TYPE abap_bool,
      END OF ty_s_numrange_interval.
    TYPES ty_t_numrange_interval TYPE STANDARD TABLE OF ty_s_numrange_interval WITH EMPTY KEY.


    " ========== Source Code / Dev Tools ==========


    " ========== Calendar / Workdays ==========

    "! Day of the week of a date, 1 (Monday) to 7 (Sunday).
    "! Never raises. Plain date arithmetic, no calendar of the system is
    "! read.
    "! @parameter date   | a valid date - it is not checked, an initial one gives a number without meaning
    "! @parameter result | 1 Monday, 2 Tuesday, 3 Wednesday, 4 Thursday, 5 Friday, 6 Saturday, 7 Sunday
    CLASS-METHODS cal_get_weekday
      IMPORTING
        !date         TYPE d
      RETURNING
        VALUE(result) TYPE i.

    "! True if the date is a Saturday or Sunday.
    "! Never raises. Plain date arithmetic, no factory or holiday
    "! calendar is read.
    "! @parameter date   | a valid date - it is not checked
    "! @parameter result | abap_true for Saturday and Sunday, abap_false for Monday to Friday; holidays are not looked at
    CLASS-METHODS cal_is_weekend
      IMPORTING
        !date         TYPE d
      RETURNING
        VALUE(result) TYPE abap_bool.


    "! True if the date is a working day: Monday to Friday, or a working
    "! day of a factory calendar - the calendar runtime of ABAP Cloud
    "! (CL_FHC_CALENDAR_RUNTIME) where the system has it, the function
    "! module DATE_CHECK_WORKINGDAY otherwise.
    "! Without calendar_id it never raises. With one it raises for an
    "! initial date, a calendar the system does not know, a date outside
    "! the validity of the calendar, and on ABAP Cloud when the calendar
    "! runtime is missing. Not yet verified on a system.
    "! @parameter date        | a valid date - it is not checked without calendar_id
    "! @parameter calendar_id | the factory calendar (SCAL, on ABAP Cloud the app Maintain Factory Calendar), trimmed and in upper case; initial: Monday to Friday, public holidays count as working days
    "! @parameter result      | abap_true for a working day
    CLASS-METHODS cal_is_workday
      IMPORTING
        !date         TYPE d
        !calendar_id  TYPE clike OPTIONAL
      RETURNING
        VALUE(result) TYPE abap_bool.

    "! Adds working days to a date - Monday to Friday, or the working days
    "! of a factory calendar (cal_is_workday).
    "! Raises for a date that is initial or not a day of the calendar
    "! (20240230), when the days lead out of the calendar (before the
    "! 01.01.0001 or behind the 31.12.9999), and as cal_is_workday for a
    "! factory calendar. Not yet verified on a system.
    "! @parameter date        | the date to start from; it is not counted and may be a weekend; an initial or invalid date raises
    "! @parameter days        | the working days to go; negative goes back, 0 returns the date unchanged, a weekend too
    "! @parameter calendar_id | the factory calendar; initial: Monday to Friday, public holidays count as working days
    "! @parameter result      | a working day that many working days away; the date itself for days 0
    CLASS-METHODS cal_add_workdays
      IMPORTING
        !date         TYPE d
        !days         TYPE i
        !calendar_id  TYPE clike OPTIONAL
      RETURNING
        VALUE(result) TYPE d.

    "! Number of working days between two dates - Monday to Friday, or the
    "! working days of a factory calendar (cal_is_workday).
    "! Raises for a date that is initial or not a day of the calendar
    "! (20240230), and as cal_is_workday for a factory calendar. Not yet
    "! verified on a system.
    "! @parameter date_from   | the start, itself not counted; an initial or invalid date raises
    "! @parameter date_to     | the end, counted when it is a working day; may lie before date_from; an initial or invalid date raises
    "! @parameter calendar_id | the factory calendar; initial: Monday to Friday, public holidays count as working days
    "! @parameter result      | the working days after date_from up to and including date_to; never negative, 0 for equal dates
    CLASS-METHODS cal_count_workdays
      IMPORTING
        !date_from    TYPE d
        !date_to      TYPE d
        !calendar_id  TYPE clike OPTIONAL
      RETURNING
        VALUE(result) TYPE i.

    " ========== XLSX / ZIP ==========

    TYPES:
      BEGIN OF ty_s_zip_file,
        name    TYPE string,
        content TYPE xstring,
      END OF ty_s_zip_file.
    TYPES ty_t_zip_file TYPE STANDARD TABLE OF ty_s_zip_file WITH EMPTY KEY.

    "! A spreadsheet workbook (OOXML) of one sheet: a header row with
    "! the component names, then one row per line of val. A number is a
    "! number cell; a date (YYYY-MM-DD), a time (HH:MM:SS) and everything
    "! else are text; a table, a structure or a reference stays empty. No
    "! abap2xlsx, no XCO - CL_ABAP_ZIP only, so it runs on every release
    "! down to 7.02 and on ABAP Cloud.
    "! Raises when the archive cannot be built with CL_ABAP_ZIP or a text
    "! cannot be converted to UTF-8. An initial date and an empty text
    "! give an empty cell.
    "! @parameter val    | the internal table; a structured line gives a column per component, an elementary line the one column TABLE_LINE
    "! @parameter result | the workbook as bytes; an empty table gives the header row only
    CLASS-METHODS conv_get_xlsx_by_itab
      IMPORTING
        val           TYPE ANY TABLE
      RETURNING
        VALUE(result) TYPE xstring.


    "! Packs files (name, content) into a ZIP archive.
    "! Raises when CL_ABAP_ZIP is missing or cannot build the archive.
    "! @parameter files  | one row per file: name is the file name in the archive, content its bytes
    "! @parameter result | the bytes of the archive
    CLASS-METHODS zip_pack
      IMPORTING
        !files        TYPE ty_t_zip_file
      RETURNING
        VALUE(result) TYPE xstring.


    "! A ZIP archive opened, its files unpacked one at a time with
    "! zip_get( ) - for an archive of which a few files are read. Raises,
    "! like zip_unpack( ), for data that is no ZIP archive.
    "! @parameter val    | the bytes of the archive, starting with PK
    "! @parameter result | the opened archive (a CL_ABAP_ZIP instance) - pass it to zip_names and zip_get
    CLASS-METHODS zip_load
      IMPORTING
        !val          TYPE xstring
      RETURNING
        VALUE(result) TYPE REF TO object.

    "! the names of the files of an archive opened with zip_load( )
    "! @parameter zip    | the object zip_load returned
    "! @parameter result | one row per file, as the archive names it; empty for an archive without files
    CLASS-METHODS zip_names
      IMPORTING
        !zip          TYPE REF TO object
      RETURNING
        VALUE(result) TYPE string_table.

    "! one file of an archive opened with zip_load( ), unpacked - raises
    "! for a name the archive does not have, or a file that cannot be unpacked
    "! @parameter zip    | the object zip_load returned
    "! @parameter name   | the name exactly as zip_names gives it
    "! @parameter result | the bytes of the file
    CLASS-METHODS zip_get
      IMPORTING
        !zip          TYPE REF TO object
        !name         TYPE clike
      RETURNING
        VALUE(result) TYPE xstring.

    " ========== XML pull reader ==========

    TYPES:
      BEGIN OF ty_s_xml_attribute,
        name  TYPE string,
        value TYPE string,
      END OF ty_s_xml_attribute.
    TYPES ty_t_xml_attribute TYPE STANDARD TABLE OF ty_s_xml_attribute WITH EMPTY KEY.

    CONSTANTS:
      "! the kinds of node xml_reader_next( ) hands out - `end` (initial) when
      "! the document is read to its end
      BEGIN OF cs_xml_node,
        open  TYPE string VALUE `O` ##NO_TEXT,
        close TYPE string VALUE `C` ##NO_TEXT,
        value TYPE string VALUE `V` ##NO_TEXT,
        end   TYPE string VALUE `` ##NO_TEXT,
      END OF cs_xml_node.

    "! A reader over an XML document, node by node and without building a
    "! tree - what a large document (the sheet of a workbook) needs. The
    "! handle goes to xml_reader_next( ); it is the sXML reader, which is
    "! there on every release down to 7.02 and released on ABAP Cloud, and
    "! this class is the only one that names it. A text of blanks only
    "! arrives where it is all an element holds; the indentation between
    "! two elements is not reported.
    "! Raises when the reader cannot be created (XML_READER_ERROR). XML
    "! that is not well-formed raises in xml_reader_next.
    "! @parameter val    | the XML document as bytes
    "! @parameter result | the handle to pass to xml_reader_next
    CLASS-METHODS xml_reader_create
      IMPORTING
        val           TYPE xstring
      RETURNING
        VALUE(result) TYPE REF TO object.

    "! The next node of the document: an element opening (name, and its
    "! attributes when t_attribute is asked for), its text (value) or its
    "! end (name). Names come without their namespace prefix. kind is
    "! initial (cs_xml_node-end) behind the last node.
    "! Raises when the document is not well-formed XML or reader is no
    "! bound handle of xml_reader_create (XML_READER_ERROR). All four
    "! results are cleared first.
    "! @parameter reader      | the handle from xml_reader_create
    "! @parameter kind        | a value of cs_xml_node: open, close or value - or end (initial) behind the last node
    "! @parameter name        | the element name for open and close; empty for a value
    "! @parameter value       | the text for kind value; empty otherwise
    "! @parameter t_attribute | name and value of each attribute of an opening element; only read when it is asked for
    CLASS-METHODS xml_reader_next
      IMPORTING
        reader      TYPE REF TO object
      EXPORTING
        kind        TYPE string
        name        TYPE string
        value       TYPE string
        t_attribute TYPE ty_t_xml_attribute.


    TYPES ty_t_codepoint TYPE STANDARD TABLE OF i WITH EMPTY KEY.

    "! The Unicode code points of a text, one row per character. A
    "! character outside the Basic Multilingual Plane, which a string
    "! holds as two UTF-16 code units, is one row.
    "! Raises when the system has neither of the two classes that convert
    "! a text to UTF-8.
    "! @parameter val    | the text
    "! @parameter result | the code points as numbers (`A` is 65), in the order of the characters; empty for an empty text
    CLASS-METHODS c_get_codepoints
      IMPORTING
        val           TYPE clike
      RETURNING
        VALUE(result) TYPE ty_t_codepoint.

    TYPES:
      BEGIN OF ty_s_http_response,
        code   TYPE i,
        reason TYPE string,
        body   TYPE string,
      END OF ty_s_http_response.

    TYPES:
      BEGIN OF ty_s_user_info,
        uname          TYPE string,
        name_formatted TYPE string,
        email          TYPE string,
        langu          TYPE string,
        timezone       TYPE string,
        date_format    TYPE string,
        decimal_format TYPE string,
        alias          TYPE string,
      END OF ty_s_user_info.

    "! Escapes a text for HTML.
    "! Escapes the ampersand, both angle brackets, the double quote and
    "! the single quote - as the entities amp, lt, gt and quot and the
    "! character reference #39. Never raises.
    "! @parameter val    | the text
    "! @parameter result | the text with the five characters escaped; a line break and every other character stay as they are
    CLASS-METHODS c_escape_html
      IMPORTING
        val           TYPE clike
      RETURNING
        VALUE(result) TYPE string.

    "! Escapes a text for a JSON string.
    "! Escapes the backslash, the double quote, LF, CR, TAB and every
    "! other control character below U+0020, each as its JSON backslash
    "! sequence; the slash and characters outside ASCII stay. Never
    "! raises: on a system without a codepage API the other control
    "! characters pass unescaped.
    "! @parameter val    | the text
    "! @parameter result | the content of the JSON string, without the quotes around it
    CLASS-METHODS c_escape_json
      IMPORTING
        val           TYPE clike
      RETURNING
        VALUE(result) TYPE string.


    "! Escape a text for an XML attribute value: `&`, `<`, `>`, `"` as
    "! entities, LF, CR and TAB as character references (attribute-value
    "! normalization would turn them into blanks), and the control
    "! characters XML 1.0 forbids outright dropped. Degrades when the
    "! codepage API is missing - see the method.
    "! The two non-characters U+FFFE and U+FFFF are dropped as well.
    "! Never raises: on a system without a codepage API the forbidden
    "! characters are not dropped, everything else is escaped all the
    "! same.
    "! @parameter val    | the text
    "! @parameter result | the escaped value, without quotes around it; the apostrophe stays as it is
    CLASS-METHODS c_escape_xml
      IMPORTING
        val           TYPE clike
      RETURNING
        VALUE(result) TYPE string.


    TYPES:
      "! count, sum, smallest and largest value, mean, standard deviation and
      "! coefficient of variation of a list of numbers (num_get_statistics)
      BEGIN OF ty_s_num_statistics,
        count     TYPE i,
        sum       TYPE decfloat34,
        min       TYPE decfloat34,
        max       TYPE decfloat34,
        mean      TYPE decfloat34,
        deviation TYPE decfloat34,
        variation TYPE decfloat34,
      END OF ty_s_num_statistics.


    "! Rounds a number to a number of decimals (half up by default).
    "! Never raises. UP rounds away from zero and DOWN toward zero;
    "! HALF_UP and HALF_DOWN decide the tie by the absolute value, so
    "! -2.5 gives -3 and -2.
    "! @parameter val      | the number to round
    "! @parameter decimals | the decimals to keep; 0 and any negative value round to a whole number
    "! @parameter mode     | one of HALF_UP, HALF_DOWN, HALF_EVEN, UP, DOWN, CEILING, FLOOR, upper or lower case; any other name rounds half up
    "! @parameter result   | the rounded number; 0 without a sign when it rounds to zero
    CLASS-METHODS num_round
      IMPORTING
        val           TYPE decfloat34
        decimals      TYPE i DEFAULT 0
        mode          TYPE clike DEFAULT `HALF_UP`
      RETURNING
        VALUE(result) TYPE decfloat34.


    "! Converts an ISO language code (EN) to the ERP language key (E).
    "! Never raises: the result is empty for a code that is neither in
    "! the built-in list nor in T002 (I_Language on ABAP Cloud), and when
    "! the table cannot be read.
    "! @parameter val    | the two-letter ISO code, upper or lower case; blanks around it are ignored
    "! @parameter result | the internal one-character language key; empty when the code is not known
    CLASS-METHODS lang_iso_to_sap
      IMPORTING
        val           TYPE clike
      RETURNING
        VALUE(result) TYPE string.

    "! Time zone of the current user.
    "! Never raises: asked from CL_ABAP_CONTEXT_INFO
    "! (GET_USER_TIME_ZONE), from SY-ZONLO where that fails, empty when
    "! neither answers.
    "! @parameter result | the time zone key, e.g. CET; empty when the system gives none
    CLASS-METHODS time_get_user_timezone
      RETURNING
        VALUE(result) TYPE string.

    TYPES:
      BEGIN OF ty_s_now,
        date       TYPE d,
        time       TYPE t,
        time_zone  TYPE string,
        timestampl TYPE timestampl,
      END OF ty_s_now.

    "! Now in the user's time zone (or in tz): the date and time the user
    "! sees, not the system's - SY-DATUM and SY-UZEIT are the system time
    "! zone's, on ABAP Cloud UTC. timestampl: the same moment in UTC.
    "! Raises for a tz of more than six characters and for one the
    "! conversion does not know, as time_stampl_to_tz does.
    "! @parameter tz     | an system time zone key (TTZZ, at most six characters, e.g. CET); initial: the zone of the user, UTC when the user has none
    "! @parameter result | date and time in the zone, time_zone the zone used, timestampl the moment in UTC
    CLASS-METHODS time_get_user_now
      IMPORTING
        tz            TYPE clike OPTIONAL
      RETURNING
        VALUE(result) TYPE ty_s_now.

    "! Now in UTC, whatever the system's and the user's time zone.
    "! The same as time_get_user_now with tz UTC.
    "! @parameter result | date and time in UTC, time_zone `UTC`, timestampl the same moment as a time stamp
    CLASS-METHODS time_get_utc_now
      RETURNING
        VALUE(result) TYPE ty_s_now.

    "! Converts a UTC time stamp to the date and time of a time zone.
    "! tz: an system time zone key (TTZZ, at most six characters: `UTC`,
    "! `CET`, `EST`) - not an IANA name like Europe/Berlin. A zone that is
    "! no key, or a conversion that fails, raises zabaputil_cx_util_util_error
    "! instead of returning an empty or wrong date and time. A time stamp
    "! that is no valid point in time raises as well.
    "! @parameter val  | the UTC time stamp to convert, e.g. of time_get_timestampl
    "! @parameter tz   | the zone to show the time stamp in; whitespace around the key is trimmed
    "! @parameter date | the date in tz; cleared at the start of the call
    "! @parameter time | the time of day in tz; cleared at the start of the call
    CLASS-METHODS time_stampl_to_tz
      IMPORTING
        val  TYPE timestampl
        tz   TYPE clike DEFAULT `UTC`
      EXPORTING
        date TYPE d
        time TYPE t.

    "! Builds the UTC time stamp of a date and a time in a time zone.
    "! tz as in time_stampl_to_tz.
    "! Raises for a tz of more than six characters, for a zone that is no
    "! key and for a date or time that is no valid one.
    "! @parameter date   | the date in the zone tz
    "! @parameter time   | the time of day in the zone tz
    "! @parameter tz     | the zone date and time are given in; whitespace around the key is trimmed
    "! @parameter result | the UTC time stamp of that moment
    CLASS-METHODS time_stampl_from_tz
      IMPORTING
        date          TYPE d
        time          TYPE t
        tz            TYPE clike DEFAULT `UTC`
      RETURNING
        VALUE(result) TYPE timestampl.

    "! Name, e-mail, language, time zone and formats of a user - initial
    "! uname is the current one. On-premise every field is the given
    "! user's (USR01, USR02, USER_ADDR, USREFUS, USR21, ADR6). ABAP Cloud
    "! answers in full for the current user only: another uname does not
    "! raise, what CL_ABAP_CONTEXT_INFO does not give for it stays empty -
    "! date_format and decimal_format always.
    "! On-premise a user that does not exist does not raise: every field
    "! but uname stays empty.
    "! @parameter uname  | the user name, upper or lower case; initial: the current user
    "! @parameter result | date_format and decimal_format are the keys of the user master (USR01-DATFM, DCPFM); a field not found stays empty
    CLASS-METHODS context_get_user_info
      IMPORTING
        uname         TYPE clike OPTIONAL
      RETURNING
        VALUE(result) TYPE ty_s_user_info.

    TYPES:
      BEGIN OF ty_s_terminal_info,
        "! network address of the front end, as text
        address  TYPE string,
        "! terminal name of the front end
        terminal TYPE string,
      END OF ty_s_terminal_info.


    "! val in unit_from as a value in unit_to. On ABAP Cloud from the SI
    "! conversion of I_UnitOfMeasure: value_SI = value * rate + additive
    "! value, so temperatures convert too; two units of different
    "! dimensions raise, as UNIT_CONVERSION_SIMPLE does on-premise.
    "! Raises with UNIT_CONVERSION_FAILED also for a unit that does not
    "! exist and, on ABAP Cloud, for one without an SI conversion rate.
    "! On-premise the value passes through a binary float (type f).
    "! @parameter val       | the value in unit_from
    "! @parameter unit_from | the internal unit key, upper or lower case
    "! @parameter unit_to   | the internal unit key, upper or lower case; written like unit_from it returns val unchanged, nothing is read
    "! @parameter result    | the value in unit_to
    CLASS-METHODS unit_convert
      IMPORTING
        val           TYPE decfloat34
        unit_from     TYPE clike
        unit_to       TYPE clike
      RETURNING
        VALUE(result) TYPE decfloat34.

    "! An amount in currency_from as an amount in currency_to, at the
    "! exchange rate of rate_type on date (today when initial). Amounts as
    "! the database keeps them (two decimals, as currency_get_decimals'
    "! cur_amount_* counterparts expect). On premise CONVERT_TO_LOCAL_CURRENCY,
    "! on ABAP Cloud CL_EXCHANGE_RATES=>CONVERT_TO_LOCAL_CURRENCY - both read
    "! TCURR with its factors and derived rates. Raises when there is no rate.
    "! Every error of the conversion raises, not only a missing rate:
    "! on-premise as CURRENCY_CONVERSION_FAILED with both currencies and
    "! the date, on ABAP Cloud with the exception of the call as cause.
    "! @parameter val           | the amount in currency_from as the database keeps it; rounded to two decimals before the conversion
    "! @parameter currency_from | the currency key, upper or lower case
    "! @parameter currency_to   | the currency key, upper or lower case; equal to currency_from it returns val unchanged, no rate is read
    "! @parameter date          | the date the rate has to be valid on; initial: today
    "! @parameter rate_type     | the exchange rate type, upper or lower case; default M
    "! @parameter result        | the amount in currency_to as the database keeps it, with two decimals
    CLASS-METHODS currency_convert
      IMPORTING
        val           TYPE decfloat34
        currency_from TYPE clike
        currency_to   TYPE clike
        !date         TYPE d OPTIONAL
        rate_type     TYPE clike DEFAULT `M`
      RETURNING
        VALUE(result) TYPE decfloat34.


    TYPES:
      BEGIN OF ty_s_job_runtime,
        jobname  TYPE string,
        jobcount TYPE string,
        "! ABAP Cloud only: the job catalog entry
        catalog  TYPE string,
        "! ABAP Cloud only: the job template
        template TYPE string,
      END OF ty_s_job_runtime.


    TYPES:
      BEGIN OF ty_s_job_info,
        jobname    TYPE string,
        jobcount   TYPE string,
        "! P scheduled, S released, Y ready, R active, F finished, A cancelled, Z put active
        status     TYPE string,
        "! the user who scheduled the job
        user       TYPE string,
        start_date TYPE d,
        start_time TYPE t,
        end_date   TYPE d,
        end_time   TYPE t,
      END OF ty_s_job_info.
    TYPES ty_t_job_info TYPE STANDARD TABLE OF ty_s_job_info WITH EMPTY KEY.


    TYPES:
      BEGIN OF ty_s_client,
        client TYPE string,
        text   TYPE string,
      END OF ty_s_client.
    TYPES ty_t_client TYPE STANDARD TABLE OF ty_s_client WITH EMPTY KEY.


    TYPES:
      BEGIN OF ty_s_client_settings,
        client     TYPE string,
        "! the role of the client (T000-CCCATEGORY)
        cccategory TYPE string,
        "! changes and transports for client-specific objects (T000-CCCORACTIV)
        cccoractiv TYPE string,
      END OF ty_s_client_settings.


    TYPES:
      BEGIN OF ty_s_ddic_table_info,
        tabname    TYPE string,
        "! abap_true when the dictionary has an active version of the table
        "! (DD02L) - the three fields below are read from it
        found      TYPE abap_bool,
        "! the table category (DD02L-TABCLASS): TRANSP, POOL, CLUSTER, INTTAB, VIEW, APPEND
        tabclass   TYPE string,
        "! the delivery class (DD02L-CONTFLAG)
        contflag   TYPE string,
        "! abap_true for a client-dependent table (DD02L-CLIDEP)
        clidep     TYPE abap_bool,
        "! the authorization group (TDDAT-CCLASS), empty when the table has none
        auth_group TYPE string,
        "! the original system of the table (TADIR-SRCSYSTEM of R3TR TABL)
        srcsystem  TYPE string,
      END OF ty_s_ddic_table_info.


    TYPES:
      BEGIN OF ty_s_user,
        name      TYPE string,
        full_name TYPE string,
      END OF ty_s_user.
    TYPES ty_t_user TYPE STANDARD TABLE OF ty_s_user WITH EMPTY KEY.


    TYPES:
      BEGIN OF ty_s_user_role,
        name       TYPE string,
        text       TYPE string,
        "! initial: no limit
        valid_from TYPE d,
        valid_to   TYPE d,
      END OF ty_s_user_role.
    TYPES ty_t_user_role TYPE STANDARD TABLE OF ty_s_user_role WITH EMPTY KEY.


    TYPES:
      BEGIN OF ty_s_job_log,
        date    TYPE d,
        time    TYPE t,
        msgtype TYPE string,
        msgid   TYPE string,
        msgno   TYPE string,
        text    TYPE string,
      END OF ty_s_job_log.
    TYPES ty_t_job_log TYPE STANDARD TABLE OF ty_s_job_log WITH EMPTY KEY.


    TYPES:
      BEGIN OF ty_s_work_process,
        "! number of the work process in the instance, as SM50 shows it
        number TYPE i,
        "! process id of the work process in the operating system
        pid    TYPE i,
      END OF ty_s_work_process.


    "! A digest of a text for EQUALITY comparisons only - a fixed 64
    "! characters standing in for a text nobody has to read back (the
    "! client-model snapshot a draft carries, z2ui5_cl_ui5_app_cont). SHA-256
    "! over the characters through cl_abap_message_digest (7.02 and up,
    "! released in ABAP Cloud, open-abap-core has it too; named dynamically);
    "! where the class is absent or cannot answer, the text itself is the
    "! answer, so a comparison still holds. The same input always gives the
    "! same answer within one system; it is never stored for longer than a
    "! draft lives.
    "! Never raises.
    "! @parameter val    | the text, of any length - a c field is read without its trailing blanks
    "! @parameter result | the digest, or val unchanged where no digest is available - so the length is not always 64
    CLASS-METHODS hash_string
      IMPORTING
        val           TYPE clike
      RETURNING
        VALUE(result) TYPE string.


    " abap_true when the class exists AND implements the interface. The
    " question to ask before a CREATE OBJECT ... TYPE (name) whose name came
    " from outside (a URL parameter, a hash route, a typed-in class name):
    " answered from the class descriptor, which loads and instantiates
    " nothing, so a class that is no app is refused before its class pool
    " is ever touched. The descriptor's list carries the interfaces a
    " superclass implements as well, so an app that inherits its
    " z2ui5_if_app passes. abap_false for a name that is not a class at all
    " (an interface, a data type, nothing)
    "! True if the class implements the interface.
    "! Never raises: abap_false for a name that is not a class - an
    "! interface, a data type, nothing - and for a class that cannot be
    "! loaded; rtti_get_class_load_error says why. Loads and instantiates
    "! nothing; the answer is cached per class and interface.
    "! @parameter class  | the name of the class, upper or lower case
    "! @parameter intf   | the name of the interface, upper or lower case
    "! @parameter result | abap_true also for an interface a superclass implements; abap_false for a name that is no class or a class that cannot be loaded
    CLASS-METHODS rtti_check_class_impl_intf
      IMPORTING
        class         TYPE clike
        intf          TYPE clike
      RETURNING
        VALUE(result) TYPE abap_bool.

    " why a class cannot be described - the exception describe_by_name
    " raised for a class that exists but cannot be loaded (a syntax error in
    " it, a missing dependency); unbound when the class describes fine or
    " does not exist at all. The follow-up question to a "no" of
    " rtti_check_class_impl_intf, so a caller can say "broken" instead of
    " "does not exist". Not cached: it is asked once, after a failure
    "! The exception that loading a class raises; initial if it loads or does not exist.
    "! Never raises: the exception is returned, not raised.
    "! @parameter class  | the name of the class, upper or lower case
    "! @parameter result | the exception caught while the class was described; unbound when it describes fine or no type of that name exists
    CLASS-METHODS rtti_get_class_load_error
      IMPORTING
        class         TYPE clike
      RETURNING
        VALUE(result) TYPE REF TO cx_root.

    " the name of the class or interface an UNBOUND object reference
    " variable is typed with, upper case: `DATA li TYPE REF TO zif_any.`
    " answers `ZIF_ANY`. The way to hand an object name to a dynamic lookup
    " without spelling it as a string literal - the declaration is a
    " reference the compiler, abaplint and a namespace rename (`abaplint
    " --rename`) all see and rewrite, a literal is none of the three. Pass
    " the variable unbound: the transpiled runtime describes a bound one by
    " the class of the object it points to
    "! Name of the type a reference variable is typed with.
    "! Raises when val is not a reference variable.
    "! @parameter val    | a reference variable, passed unbound - typed with a class, an interface or a data type (DATA li TYPE REF TO zif_any)
    "! @parameter result | the relative name of the referenced type in upper case, e.g. ZIF_ANY
    CLASS-METHODS rtti_get_ref_type_name
      IMPORTING
        val           TYPE any
      RETURNING
        VALUE(result) TYPE string.


    "! Milliseconds from time_from to time_to - two time_get_timestampl( )
    "! readings - negative when time_to lies before time_from, 0 when either
    "! is initial. Meant for intervals: one beyond the integer range (about
    "! 24 days) raises a conversion overflow. Raises for a time stamp that
    "! has not the 14 digits of YYYYMMDDhhmmss in front of its decimals.
    "! @parameter time_from | the first reading, a UTC time stamp; initial gives 0
    "! @parameter time_to   | the second reading, a UTC time stamp; initial gives 0
    "! @parameter result    | time_to minus time_from in whole milliseconds
    CLASS-METHODS time_diff_milliseconds
      IMPORTING
        time_from     TYPE timestampl
        time_to       TYPE timestampl
      RETURNING
        VALUE(result) TYPE i.


    "! The decimals of a currency: TCURX on premise, I_Currency on ABAP
    "! Cloud - 2 for one the system does not list (ERP's rule: a currency
    "! without an entry has two).
    "! Never raises. Where the table cannot be read the decimals come
    "! from a built-in ISO 4217 list: 0 for JPY, KRW and the like, 3 for
    "! BHD, KWD and the like, else 2.
    "! @parameter currency | the currency key, upper or lower case; an empty key gives 2
    "! @parameter result   | the decimals; 2 when the currency has no entry
    CLASS-METHODS currency_get_decimals
      IMPORTING
        currency      TYPE clike
      RETURNING
        VALUE(result) TYPE i.

    "! The decimals a unit of measure is shown with: T006-DECAN on premise,
    "! I_UnitOfMeasure on ABAP Cloud - -1 for a unit the system does not
    "! list, or that cannot be read.
    "! Never raises.
    "! @parameter unit   | the internal unit key, upper or lower case; an empty key gives -1
    "! @parameter result | the decimals for display; -1 when the unit is not known
    CLASS-METHODS unit_get_decimals
      IMPORTING
        unit          TYPE clike
      RETURNING
        VALUE(result) TYPE i.

    " ---- report runtime helpers, synced back from abap-cloud-gui (2026-11): the
    " field catalog of a table, a select-option as text and as a check, the
    " value helps (fixed values, value tables, search helps, CDS entities), F1
    " texts of a data element, and the conversions a report needs on every
    " release and in the transpiled runtime

    TYPES:
      BEGIN OF ty_s_comp,
        name      TYPE string,
        label     TYPE string,
        type_kind TYPE string,
        " the decimals of a packed number, the output length of the type
        " and whether it is an ABAP boolean - what the ALV formats a
        " column with
        decimals  TYPE i,
        length    TYPE i,
        boolean   TYPE abap_bool,
      END OF ty_s_comp.

    TYPES ty_t_comp TYPE STANDARD TABLE OF ty_s_comp WITH EMPTY KEY.

    TYPES:
      BEGIN OF ty_s_fix_value,
        low  TYPE string,
        high TYPE string,
        text TYPE string,
      END OF ty_s_fix_value.

    TYPES ty_t_fix_value TYPE STANDARD TABLE OF ty_s_fix_value WITH EMPTY KEY.

    TYPES:
      "! the value table of a domain: the table, its key field with the
      "! domain, and the fields worth showing - every field but the client
      BEGIN OF ty_s_value_table,
        table  TYPE string,
        field  TYPE string,
        fields TYPE string_table,
      END OF ty_s_value_table.


    TYPES:
      "! the elementary search help of a data element - name and the field
      "! of the search help the value is taken from; empty when there is
      "! none (and always on ABAP Cloud)
      BEGIN OF ty_s_search_help,
        name  TYPE string,
        field TYPE string,
      END OF ty_s_search_help.


    " val IN range - the semantics of a select-option (an empty range
    " matches everything, E lines exclude), written out so it also runs where
    " IN is not complete: the transpiled JavaScript runtime only knows I/EQ,
    " E/EQ and I/CP. On an ERP system IN and SELECT ... WHERE IN do the same
    "! True if a value matches a range table (like IN).
    "! An empty option counts as EQ, a row with an unknown option matches
    "! nothing; option and sign are read in any case. With excluding rows
    "! only, every value they do not match is abap_true.
    "! @parameter val    | the value to test
    "! @parameter range  | a range table - rows with SIGN, OPTION, LOW and HIGH; a row without these components is skipped
    "! @parameter result | abap_true for an empty range, and when an including row matches and no excluding one does
    CLASS-METHODS range_check
      IMPORTING
        val           TYPE any
        range         TYPE ANY TABLE
      RETURNING
        VALUE(result) TYPE abap_bool.


    " ========== Base64url, HMAC, tokens, AES ==========


    TYPES ty_unix_seconds TYPE p LENGTH 16 DECIMALS 0.

    "! Seconds since 1970-01-01 00:00:00 UTC of a UTC time stamp, of now
    "! without one - UNIX time, the NumericDate of a token (`exp`, `iat`).
    "! Raises for a time stamp that is no valid point in time.
    "! @parameter val    | a UTC time stamp in whole seconds; initial (the default): the current moment
    "! @parameter result | the seconds as a whole number, without fraction
    CLASS-METHODS time_get_unix_by_stamp
      IMPORTING
        val           TYPE timestamp OPTIONAL
      RETURNING
        VALUE(result) TYPE ty_unix_seconds.

    TYPES:
      BEGIN OF ty_s_jwt,
        "! the header as JSON
        header    TYPE string,
        "! the payload as it was signed - JSON for a JWT
        payload   TYPE string,
        "! the signature as it is in the token (base64url)
        signature TYPE string,
        "! `alg` of the header
        algorithm TYPE string,
        "! a secret was given and the signature is the one it makes
        verified  TYPE abap_bool,
        "! the payload has an `exp` and it is over
        expired   TYPE abap_bool,
      END OF ty_s_jwt.


    " ========== Random values ==========


    " ========== Names, IBAN, text comparison ==========


    TYPES:
      BEGIN OF ty_s_text_diff,
        "! `=` in both texts, `+` only in the new one, `-` only in the old one
        operation TYPE string,
        line      TYPE string,
        "! the number of the line in the old text, 0 for an added line
        old_index TYPE i,
        "! the number of the line in the new text, 0 for a removed line
        new_index TYPE i,
      END OF ty_s_text_diff.
    TYPES ty_t_text_diff TYPE STANDARD TABLE OF ty_s_text_diff WITH EMPTY KEY.


    " ========== File content ==========

    TYPES:
      BEGIN OF ty_s_file_type,
        "! `pdf`, `png`, `xlsx`, ... - initial for bytes that are not known
        extension TYPE string,
        mimetype  TYPE string,
      END OF ty_s_file_type.


    TYPES:
      BEGIN OF ty_s_oauth_token,
        access_token  TYPE string,
        "! as the server names it, usually Bearer
        token_type    TYPE string,
        "! seconds the access token is valid for, 0 when the server does not say
        expires_in    TYPE i,
        "! UTC time stamp the access token expires at, initial without expires_in
        expires_at    TYPE timestamp,
        refresh_token TYPE string,
        scope         TYPE string,
        id_token      TYPE string,
        "! the answer of the token endpoint as it came
        raw           TYPE string,
      END OF ty_s_oauth_token.


    TYPES:
      BEGIN OF ty_s_source_hit,
        program TYPE string,
        "! the number of the line in the program, counted from 1
        line    TYPE i,
        text    TYPE string,
      END OF ty_s_source_hit.
    TYPES ty_t_source_hit TYPE STANDARD TABLE OF ty_s_source_hit WITH EMPTY KEY.


    TYPES:
      BEGIN OF ty_s_where_used,
        "! the kind of the use as the index names it - global types: TY
        "! type, ME method, DA data, EV event; classic index: F function
        "! module, R program, T transaction, N message, ...
        kind    TYPE string,
        "! the used object as the index writes it, a member of a class as
        "! class, backslash, kind, colon and member
        name    TYPE string,
        "! the include the use is in
        include TYPE string,
        "! the main program of that include, where the index knows it
        program TYPE string,
      END OF ty_s_where_used.
    TYPES ty_t_where_used TYPE STANDARD TABLE OF ty_s_where_used WITH EMPTY KEY.


    TYPES:
      BEGIN OF ty_s_aunit_result,
        program   TYPE string,
        class     TYPE string,
        "! initial for an alert of the test class or of the program
        method    TYPE string,
        "! no alert at all - a warning and a skipped test are alerts too
        passed    TYPE abap_bool,
        "! the texts of the alerts, each led by its kind in brackets
        t_message TYPE string_table,
      END OF ty_s_aunit_result.
    TYPES ty_t_aunit_result TYPE STANDARD TABLE OF ty_s_aunit_result WITH EMPTY KEY.


    TYPES:
      BEGIN OF ty_s_cds_annotation,
        "! the element the annotation is at, initial for one of the entity
        element TYPE string,
        "! in upper case as the dictionary stores it, an array position
        "! between dollar signs: UI.LINEITEM$1$.POSITION
        name    TYPE string,
        "! a text without its quotes
        value   TYPE string,
      END OF ty_s_cds_annotation.
    TYPES ty_t_cds_annotation TYPE STANDARD TABLE OF ty_s_cds_annotation WITH EMPTY KEY.


    TYPES:
      BEGIN OF ty_s_enhancement,
        "! ENHANCEMENT an object of an enhancement implementation, BADI a
        "! BAdI implementation in one, CLASSIC_BADI an implementation of a
        "! classic BAdI, CUSTOMER_EXIT an enhancement of a customer exit
        "! project
        kind        TYPE string,
        "! the enhancement implementation, the classic implementation, the
        "! project
        name        TYPE string,
        "! the type of the enhanced object, where the kind knows one
        object_type TYPE string,
        "! what is enhanced: the enhanced object, the BAdI definition, the
        "! enhancement of the customer exit
        object      TYPE string,
        "! the BAdI implementation within the enhancement implementation
        element     TYPE string,
        "! the implementing class of a BAdI implementation
        class       TYPE string,
      END OF ty_s_enhancement.
    TYPES ty_t_enhancement TYPE STANDARD TABLE OF ty_s_enhancement WITH EMPTY KEY.


    TYPES:
      BEGIN OF ty_s_bdc,
        program  TYPE string,
        dynpro   TYPE string,
        "! abap_true in the row that starts a screen
        dynbegin TYPE abap_bool,
        fnam     TYPE string,
        fval     TYPE string,
      END OF ty_s_bdc.
    TYPES ty_t_bdc TYPE STANDARD TABLE OF ty_s_bdc WITH EMPTY KEY.


    TYPES:
      BEGIN OF ty_s_idoc_segment,
        "! the segment type: E1MARAM, E1EDK01, ...
        segnam TYPE string,
        "! the data of the segment as one text in the layout of the segment
        "! type - move the segment structure into it
        sdata  TYPE string,
      END OF ty_s_idoc_segment.
    TYPES ty_t_idoc_segment TYPE STANDARD TABLE OF ty_s_idoc_segment WITH EMPTY KEY.


    TYPES:
      BEGIN OF ty_s_certificate,
        subject     TYPE string,
        issuer      TYPE string,
        serial      TYPE string,
        "! valid from / to as the parser gives it: a UTC time stamp
        "! YYYYMMDDHHMMSS
        valid_from  TYPE string,
        valid_to    TYPE string,
        "! the certificate itself, DER encoded
        certificate TYPE xstring,
      END OF ty_s_certificate.
    TYPES ty_t_certificate TYPE STANDARD TABLE OF ty_s_certificate WITH EMPTY KEY.


  PROTECTED SECTION.

    " Whether an elementary type can carry more significant digits than the
    " 15 a double keeps - a packed number longer than 8 bytes (more than 15
    " digits: TZNTSTMPL, DEC 21), an int8 and both decfloats. A JSON reader
    " that parses numbers into doubles (every browser) rounds such a value;
    " a JSON writer quotes it when its text needs the digits. A float is no
    " wide number - it IS a double - and a timestamp is not asked: it
    " travels as ISO text (json_kind U / L)
    CLASS-METHODS rtti_check_wide_number
      IMPORTING
        val           TYPE REF TO cl_abap_datadescr
      RETURNING
        VALUE(result) TYPE abap_bool.


    " the one call of cl_abap_typedescr=>describe_by_data_ref: the
    " description of the data object behind a data reference, unbound for a
    " reference that is not bound. REFERENCE_IS_INITIAL is a classic
    " exception - a functional call ends in a runtime error no CATCH
    " reaches - so the call is written with EXCEPTIONS, and written once:
    " every method that describes a reference asks here and decides itself
    " what an unbound answer means (an empty result, or its own exception)
    CLASS-METHODS rtti_describe_by_data_ref
      IMPORTING
        val           TYPE REF TO data
      RETURNING
        VALUE(result) TYPE REF TO cl_abap_typedescr.


    CLASS-METHODS msg_get_internal
      IMPORTING
        val           TYPE any
        " the RAP-shape check of a structure is a property of its TYPE - a
        " table decides it once for its rows (msg_get_internal_tab) and hands
        " the answer down, instead of asking for every row
        iv_check_rap  TYPE abap_bool DEFAULT abap_true
      RETURNING
        VALUE(result) TYPE ty_t_msg.

    CLASS-METHODS msg_get_by_oref
      IMPORTING
        val           TYPE any
      RETURNING
        VALUE(result) TYPE ty_t_msg.

    CLASS-METHODS check_is_rap_struct
      IMPORTING
        val           TYPE any
      RETURNING
        VALUE(result) TYPE abap_bool.

    CLASS-METHODS msg_get_rap
      IMPORTING
        val           TYPE any
        entity_name   TYPE string OPTIONAL
      RETURNING
        VALUE(result) TYPE ty_t_msg.

    CLASS-METHODS msg_get_rap_row
      IMPORTING
        val         TYPE any
        entity_name TYPE string OPTIONAL
      EXPORTING
        messages    TYPE ty_t_msg
        is_row      TYPE abap_bool.

    CLASS-METHODS msg_get_rap_element
      IMPORTING
        val           TYPE any
      RETURNING
        VALUE(result) TYPE string.

    CLASS-METHODS msg_get_rap_state_area
      IMPORTING
        val           TYPE any
      RETURNING
        VALUE(result) TYPE string.

    CLASS-METHODS msg_get_rap_action
      IMPORTING
        val           TYPE any
      RETURNING
        VALUE(result) TYPE string.

    CLASS-METHODS msg_get_rap_pid
      IMPORTING
        val           TYPE any
      RETURNING
        VALUE(result) TYPE string.

    CLASS-METHODS msg_get_rap_cid
      IMPORTING
        val           TYPE any
      RETURNING
        VALUE(result) TYPE string.

    CLASS-METHODS msg_get_rap_tky
      IMPORTING
        val           TYPE any
      RETURNING
        VALUE(result) TYPE string.

    CLASS-METHODS msg_get_rap_flatten
      IMPORTING
        val           TYPE any
      RETURNING
        VALUE(result) TYPE string.

    CLASS-METHODS get_comp_str
      IMPORTING
        val           TYPE any
        comp          TYPE clike
      RETURNING
        VALUE(result) TYPE string.

    CLASS-METHODS scan_flag_prefix
      IMPORTING
        val           TYPE any
        prefix        TYPE clike
      RETURNING
        VALUE(result) TYPE string_table.

    CLASS-METHODS msg_get_rap_meta
      IMPORTING
        val           TYPE any
      RETURNING
        VALUE(result) TYPE ty_t_name_value.

    CLASS-METHODS msg_get_rap_fail_text
      IMPORTING
        cause         TYPE i
      RETURNING
        VALUE(result) TYPE string.

    " The base value of an IF_ABAP_BEHV=>T_FAIL_CAUSE value, from its name;
    " -1 for a name this release does not know.
    CLASS-METHODS msg_get_rap_cause_value
      IMPORTING
        name          TYPE clike
      RETURNING
        VALUE(result) TYPE i.

    " What a rendered box stays inside. A data dump is a diagnostic, not a
    " report: a message box that carries 10.000 rows or follows a reference
    " graph until it runs out of stack helps nobody, and the roundtrip pays
    " for every character of it. Both limits are announced in the output
    " rather than applied silently.
    CONSTANTS cv_data_max_rows  TYPE i VALUE 100.
    CONSTANTS cv_data_max_depth TYPE i VALUE 5.
    " the headline is one line of a message box - what does not fit there is
    " in the details anyway
    CONSTANTS cv_data_max_text  TYPE i VALUE 200.

    "! Render any value into the HTML fragment the box details show. Depth
    "! is the recursion level, checked against cv_data_max_depth.
    CLASS-METHODS data_render
      IMPORTING
        val           TYPE any
        depth         TYPE i
      RETURNING
        VALUE(result) TYPE string.

    CLASS-METHODS data_render_tab
      IMPORTING
        val           TYPE any
        depth         TYPE i
      RETURNING
        VALUE(result) TYPE string.

    CLASS-METHODS data_render_struc
      IMPORTING
        val           TYPE any
        depth         TYPE i
      RETURNING
        VALUE(result) TYPE string.

    CLASS-METHODS data_render_oref
      IMPORTING
        val           TYPE any
        depth         TYPE i
      RETURNING
        VALUE(result) TYPE string.

    CLASS-METHODS data_render_dref
      IMPORTING
        val           TYPE any
        depth         TYPE i
      RETURNING
        VALUE(result) TYPE string.

    "! One named value as a list item - the shape a component of a
    "! structure and an attribute of an object both take.
    CLASS-METHODS data_render_item
      IMPORTING
        name          TYPE clike
        val           TYPE any
        depth         TYPE i
      RETURNING
        VALUE(result) TYPE string.

    "! The one line the box shows without the details being opened.
    CLASS-METHODS data_get_headline
      IMPORTING
        val           TYPE any
      RETURNING
        VALUE(result) TYPE string.

    "! Any elementary value as its text, and never an exception.
    CLASS-METHODS data_get_string
      IMPORTING
        val           TYPE any
      RETURNING
        VALUE(result) TYPE string.

    "! The text of an exception object, empty for every other object.
    CLASS-METHODS data_get_exc_text
      IMPORTING
        val           TYPE REF TO object
      RETURNING
        VALUE(result) TYPE string.

    CLASS-METHODS html_get_list
      IMPORTING
        items         TYPE string_table
        ordered       TYPE abap_bool DEFAULT abap_false
      RETURNING
        VALUE(result) TYPE string.

    "! Does this text carry HTML markup?
    CLASS-METHODS html_check
      IMPORTING
        val           TYPE clike
      RETURNING
        VALUE(result) TYPE abap_bool.

    "! HTML as the plain text behind it, capped at cv_data_max_text.
    CLASS-METHODS html_get_plain
      IMPORTING
        val           TYPE clike
      RETURNING
        VALUE(result) TYPE string.


  PRIVATE SECTION.


    "! An instance of class, which must implement the interface intf
    CLASS-METHODS rtti_create_impl_intf
      IMPORTING
        !class        TYPE clike
        intf          TYPE clike
      RETURNING
        VALUE(result) TYPE REF TO object.

    "! The one class of a list of implementing classes, initial for none,
    "! raises for more than one
    CLASS-METHODS rtti_get_class_single
      IMPORTING
        t_class       TYPE ty_t_classes
        intf          TYPE clike
      RETURNING
        VALUE(result) TYPE string.


    CLASS-METHODS conv_decode_x_base64_abap
      IMPORTING
        val           TYPE string
      RETURNING
        VALUE(result) TYPE xstring.

    CLASS-METHODS conv_encode_x_base64_abap
      IMPORTING
        val           TYPE xstring
      RETURNING
        VALUE(result) TYPE string.


    CLASS-METHODS range_line_check
      IMPORTING
        val           TYPE any
        option        TYPE any
        low           TYPE any
        high          TYPE any
      RETURNING
        VALUE(result) TYPE abap_bool.

    " ---- Business Document Service ----


    " ERP language key : ISO 639-1 code of the common languages, read by
    " lang_sap_to_iso and lang_iso_to_sap before T002 is asked. The ERP key
    " is case-sensitive - lower-case keys are other languages (c Catalan,
    " i Indonesian, ...) and must never be upper-cased onto this list
    CONSTANTS cv_lang_map TYPE string VALUE `0:sr;1:zh;2:th;3:ko;4:ro;5:sl;6:hr;7:ms;8:uk;9:et;A:ar;B:he;C:cs;D:de;E:en;F:fr;G:el;H:hu;I:it;J:ja;K:da;L:pl;M:zf;N:nl;O:no;P:pt;Q:sk;R:ru;S:es;T:tr;U:fi;V:sv;W:bg;X:lt;Y:lv`.

    " one message of the message model as a new row of a BAPIRET-like
    " table, iv_type in place of the message's own type when given
    CLASS-METHODS bapi_msg_add
      IMPORTING
        it_msg     TYPE ty_t_msg
        iv_type    TYPE clike OPTIONAL
      CHANGING
        ct_bapiret TYPE ANY TABLE.

    " the message type of a message row: TYPE or MSGTY
    CLASS-METHODS bapi_get_type
      IMPORTING
        is_data        TYPE any
      RETURNING
        VALUE(rv_type) TYPE string.

    " the first of the components (a blank-separated list) the structure has
    CLASS-METHODS bapi_assign_component
      IMPORTING
        iv_names  TYPE string
        is_data   TYPE any
      RETURNING
        VALUE(rr) TYPE REF TO data.

    " barcode_gs1_*: one row per application identifier (or per three-digit
    " prefix of the four-digit measure/amount AIs)
    TYPES:
      BEGIN OF ty_s_gs1_rule,
        prefix   TYPE string,
        ai_len   TYPE i,
        " fixed length of the data field, or its maximum when var = abap_true
        len      TYPE i,
        var      TYPE abap_bool,
        numeric  TYPE abap_bool,
        title    TYPE string,
        is_date  TYPE abap_bool,
        " the fourth AI digit is the number of implied decimal places
        decimals TYPE abap_bool,
        " the data field is a GS1 key ending with a check digit
        check    TYPE abap_bool,
      END OF ty_s_gs1_rule.
    TYPES ty_t_gs1_rule TYPE STANDARD TABLE OF ty_s_gs1_rule WITH EMPTY KEY.

    CLASS-DATA gt_gs1_rule TYPE ty_t_gs1_rule.

    " a function module parameter as RFC_GET_FUNCTION_INTERFACE describes it
    TYPES:
      BEGIN OF ty_s_fm_param,
        " I importing, E exporting, C changing, T tables, X exception
        paramclass TYPE string,
        parameter  TYPE string,
        typename   TYPE string,
        optional   TYPE abap_bool,
        " a built-in type without a DDIC name: its ABAP type id, internal
        " length in bytes and decimals (RFC_FUNINT-EXID, -INTLENGTH,
        " -DECIMALS)
        exid       TYPE string,
        intlength  TYPE i,
        decimals   TYPE i,
      END OF ty_s_fm_param.
    TYPES ty_t_fm_param TYPE STANDARD TABLE OF ty_s_fm_param WITH EMPTY KEY.

    " what CL_APJ_RT_API=>SCHEDULE_JOB takes, in the component names of its
    " types (ty_start_info, ty_scheduling_info), so that dyn_call fills its
    " parameters by name
    TYPES:
      BEGIN OF ty_s_apj_start,
        start_immediately TYPE abap_bool,
        timestamp         TYPE p LENGTH 8 DECIMALS 0,
      END OF ty_s_apj_start.
    TYPES:
      BEGIN OF ty_s_apj_weekday,
        on_monday    TYPE abap_bool,
        on_tuesday   TYPE abap_bool,
        on_wednesday TYPE abap_bool,
        on_thursday  TYPE abap_bool,
        on_friday    TYPE abap_bool,
        on_saturday  TYPE abap_bool,
        on_sunday    TYPE abap_bool,
      END OF ty_s_apj_weekday.
    TYPES:
      BEGIN OF ty_s_apj_scheduling,
        periodic_granularity TYPE c LENGTH 2,
        periodic_value       TYPE n LENGTH 3,
        timezone             TYPE c LENGTH 6,
        weekday_info         TYPE ty_s_apj_weekday,
      END OF ty_s_apj_scheduling.
    TYPES:
      BEGIN OF ty_s_apj_request,
        template   TYPE string,
        job_text   TYPE string,
        periodic   TYPE abap_bool,
        start      TYPE ty_s_apj_start,
        scheduling TYPE ty_s_apj_scheduling,
        t_param    TYPE ty_t_job_param,
      END OF ty_s_apj_request.


    " raises "<method>: not available on ABAP Cloud" there
    CLASS-METHODS x_raise_on_cloud
      IMPORTING
        method TYPE clike.


    CLASS-METHODS sys_fm_get_interface
      IMPORTING
        function      TYPE clike
        destination   TYPE clike OPTIONAL
      RETURNING
        VALUE(result) TYPE ty_t_fm_param.

    " a data object of the type of one function module parameter
    CLASS-METHODS sys_fm_create_param
      IMPORTING
        param         TYPE ty_s_fm_param
      RETURNING
        VALUE(result) TYPE REF TO data.

    " CALL FUNCTION with parameter and exception table in this session -
    " returns sy-subrc. Never through a destination: releases below 7.57
    " refuse PARAMETER-TABLE and EXCEPTION-TABLE in RFC, and the class would
    " not activate (abap2UI5-addons/ui-toolkit#73)
    CLASS-METHODS sys_fm_call
      IMPORTING
        function      TYPE clike
        t_param       TYPE abap_func_parmbind_tab
        t_exception   TYPE abap_func_excpbind_tab
      RETURNING
        VALUE(result) TYPE i.


    " raises "<function> raised <exception>: <message>" for a sy-subrc
    " of sys_fm_call that is not 0
    CLASS-METHODS sys_fm_raise_subrc
      IMPORTING
        function    TYPE clike
        subrc       TYPE i
        t_exception TYPE abap_func_excpbind_tab.


    CLASS-METHODS sys_langu
      IMPORTING
        val           TYPE clike
      RETURNING
        VALUE(result) TYPE string.


    " barcode_split_*: the scan as a string without the CR/LF a scanner in
    " keyboard mode ends it with
    CLASS-METHODS barcode_split_get_scan
      IMPORTING
        val           TYPE clike
      RETURNING
        VALUE(result) TYPE string.

    " barcode_split_*: raises for a value that is missing though the field is
    " not optional or that is longer than the field allows; adds the others
    CLASS-METHODS barcode_split_add_value
      IMPORTING
        field  TYPE ty_s_barcode_field
        value  TYPE string
        found  TYPE abap_bool
      CHANGING
        result TYPE ty_t_barcode_value.

    CLASS-METHODS barcode_gs1_get_rules
      RETURNING
        VALUE(result) TYPE ty_t_gs1_rule.

    " the rule of the AI val starts with, initial if there is none
    CLASS-METHODS barcode_gs1_find_rule
      IMPORTING
        val           TYPE string
      RETURNING
        VALUE(result) TYPE ty_s_gs1_rule.

    CLASS-METHODS barcode_gs1_get_element
      IMPORTING
        rule          TYPE ty_s_gs1_rule
        ai            TYPE string
        value         TYPE string
        check_digit   TYPE abap_bool
        ref_date      TYPE d
      RETURNING
        VALUE(result) TYPE ty_s_gs1.

    " YYMMDD to a date: century by the GS1 sliding window, day 00 = last day
    CLASS-METHODS barcode_gs1_get_date
      IMPORTING
        val           TYPE string
        ref_date      TYPE d
      RETURNING
        VALUE(result) TYPE d.

    TYPES ty_p_seconds TYPE p LENGTH 16 DECIMALS 7.

    " hash_string: the dynamic call raised once in this roll area, so the
    " class is absent here - the text answers from then on without a
    " raise per call (two per roundtrip)
    CLASS-DATA gv_hash_absent TYPE abap_bool.

    " rtti_check_class_impl_intf, cached per class and interface the way
    " the existence check is: it is asked on every app start, and each
    " answer was TWO describes of the same class (the existence check and
    " its own) - one describe now, and none on the next start of the same
    " app in this roll area
    TYPES:
      BEGIN OF ty_s_class_impl_intf,
        name   TYPE string,
        intf   TYPE string,
        result TYPE abap_bool,
      END OF ty_s_class_impl_intf.
    CLASS-DATA gt_class_impl_intf TYPE HASHED TABLE OF ty_s_class_impl_intf WITH UNIQUE KEY name intf.

    " the json_kind of one elementary type (see ty_s_flat_comp)
    CLASS-METHODS rtti_get_json_kind
      IMPORTING
        val           TYPE REF TO cl_abap_datadescr
      RETURNING
        VALUE(result) TYPE ty_s_flat_comp-json_kind.


    " the character set c_escape_xml guards against, concatenated once per
    " roll area instead of once per attribute value. Lazily filled on first
    " use - a public class_constructor is the alternative and a known trap
    CLASS-DATA gv_xml_escape_specials TYPE string.
    CLASS-DATA gv_xml_escape_controls TYPE string.


    TYPES:
      BEGIN OF ty_s_regex_match,
        off TYPE i,
        len TYPE i,
      END OF ty_s_regex_match.
    TYPES ty_t_regex_match TYPE STANDARD TABLE OF ty_s_regex_match WITH EMPTY KEY.


    CLASS-METHODS rtti_get_classes_intf_cloud
      IMPORTING
        val           TYPE clike
      RETURNING
        VALUE(result) TYPE ty_t_classes.


    CLASS-METHODS rtti_get_classes_intf_std
      IMPORTING
        val           TYPE clike
      RETURNING
        VALUE(result) TYPE ty_t_classes.

    CLASS-METHODS rtti_get_dtel_texts_by_ddic
      IMPORTING
        name        TYPE string
      EXPORTING
        texts       TYPE ty_s_data_element_text
        do_fallback TYPE abap_bool.

    CLASS-METHODS rtti_get_dtel_texts_by_xco
      IMPORTING
        name        TYPE string
      EXPORTING
        texts       TYPE ty_s_data_element_text
        do_fallback TYPE abap_bool.

    TYPES:
      BEGIN OF ty_s_bool_cache,
        typedescr TYPE REF TO cl_abap_typedescr,
        is_bool   TYPE abap_bool,
      END OF ty_s_bool_cache.

    CLASS-DATA mt_bool_cache TYPE HASHED TABLE OF ty_s_bool_cache WITH UNIQUE KEY typedescr.

    TYPES:
      BEGIN OF ty_s_attri_cache,
        absolute_name TYPE string,
        o_struct      TYPE REF TO cl_abap_structdescr,
        t_attri       TYPE cl_abap_structdescr=>component_table,
      END OF ty_s_attri_cache.

    CLASS-DATA mt_attri_cache TYPE HASHED TABLE OF ty_s_attri_cache WITH UNIQUE KEY absolute_name.

    " answers of rtti_check_class_exists, per roll area - the repository
    " lookup behind it is not free and the same names are asked again and
    " again by callers that probe for an optional class on every call.
    " A class created at runtime after a negative answer is the one caller
    " this cache can mislead, within one roll area only - same trade as
    " gv_check_cloud below
    TYPES:
      BEGIN OF ty_s_class_exists,
        name   TYPE string,
        exists TYPE abap_bool,
      END OF ty_s_class_exists.

    CLASS-DATA gt_class_exists TYPE HASHED TABLE OF ty_s_class_exists WITH UNIQUE KEY name.


    CLASS-DATA gv_check_cloud TYPE abap_bool.
    " the user CX_ABAP_FOREIGN_LOCK named at the last failed enqueue (ABAP
    " Cloud) - lock_get_owner answers with it there
    CLASS-DATA gv_lock_owner TYPE string.
    " the handles (BAL_T_LOGH) the last bal_std_load_handles read from the
    " database itself - without the logs that were in memory already
    CLASS-DATA gr_bal_std_loaded TYPE REF TO data.
    CLASS-DATA gv_check_cloud_cached TYPE abap_bool.

    " Guards uuid_get_c32 against re-entering itself through the exception it
    " raises (zabaputil_cx_util_util_error reads a uuid for its full report).
    CLASS-DATA gv_uuid_failed TYPE abap_bool.

    " A member of an object - or, without obj, a static member of the class
    " class_name - reached dynamically, as XCO and the cloud mail API need
    " it: the method or attribute name, found on the class itself or on one
    " of the interfaces it implements (IF_...~NAME) - a dynamic call by the
    " bare name of an interface method only works where the class declares
    " an alias. result: a reference to the RETURNING value of the method,
    " or to the attribute. arg: the value of the importing parameter
    " arg_name - without arg_name of the first mandatory one not in
    " t_param, so its name need not be known - converted to its type (a
    " table line by line: object references cast, structures by their
    " component names). t_param: further parameters, passed as they are. A
    " member the object does not have raises zabaputil_cx_util_util_error.
    CLASS-METHODS dyn_call
      IMPORTING
        obj           TYPE REF TO object OPTIONAL
        class_name    TYPE clike OPTIONAL
        name          TYPE clike
        arg           TYPE any OPTIONAL
        arg_name      TYPE clike OPTIONAL
        t_param       TYPE abap_parmbind_tab OPTIONAL
      RETURNING
        VALUE(result) TYPE REF TO data.

    " a new value of the type of a parameter, converted from val: a
    " reference cast, a structure by its component names, a table line by
    " line - a reference to val itself where the type is generic
    CLASS-METHODS dyn_value
      IMPORTING
        !type         TYPE REF TO cl_abap_datadescr
        val           TYPE any
      RETURNING
        VALUE(result) TYPE REF TO data.

    " a method of CL_ABAP_CONTEXT_INFO without parameters, or for the user
    " uname in its one importing parameter - raises where it has none
    CLASS-METHODS context_info_call
      IMPORTING
        method        TYPE clike
        uname         TYPE clike OPTIONAL
      RETURNING
        VALUE(result) TYPE string.

    TYPES:
      BEGIN OF ty_s_user_format,
        date_format    TYPE string,
        decimal_format TYPE string,
      END OF ty_s_user_format.

    " the current user's date and decimal format (USR01-DATFM, -DCPFM keys)
    " from what DATE = USER and NUMBER = USER write
    CLASS-METHODS user_format_derive
      RETURNING
        VALUE(result) TYPE ty_s_user_format.

    " the time zone of the local date and time: SY-ZONLO, on ABAP Cloud the
    " user's time zone
    CLASS-METHODS time_get_zone_local
      RETURNING
        VALUE(result) TYPE string.


    " dyn_call for a member that is an object: the object
    CLASS-METHODS dyn_call_obj
      IMPORTING
        obj           TYPE REF TO object OPTIONAL
        class_name    TYPE clike OPTIONAL
        name          TYPE clike
        arg           TYPE any OPTIONAL
        arg_name      TYPE clike OPTIONAL
        t_param       TYPE abap_parmbind_tab OPTIONAL
      RETURNING
        VALUE(result) TYPE REF TO object.


    " the SI conversion of a unit from I_UnitOfMeasure (value_SI = value *
    " factor + additive) and its dimension. The columns are looked up by
    " the names the view may carry (SIUnitCnvrsnRate..., UnitOfMeasureSI...)
    " - one fixed name was a failed SELECT where the view names it
    " otherwise. An unknown unit, or one without a rate, raises.
    CLASS-METHODS unit_get_si
      IMPORTING
        unit      TYPE clike
      EXPORTING
        factor    TYPE decfloat34
        additive  TYPE decfloat34
        dimension TYPE string.

    " the zone trimmed - raises when it is longer than the six characters
    " of an system time zone key: `Europe/Berlin` was cut to `Europe`
    CLASS-METHODS time_check_zone
      IMPORTING
        tz            TYPE clike
      RETURNING
        VALUE(result) TYPE string.

    CLASS-METHODS bal_cloud_add_items
      IMPORTING
        log   TYPE REF TO object
        t_log TYPE ty_t_msg.

    " CL_BALI_LOG_FILTER with the keys and, where given, the creation
    " dates - raises where the dates cannot be set
    CLASS-METHODS bal_cloud_build_filter
      IMPORTING
        object        TYPE clike
        subobject     TYPE clike
        id            TYPE clike
        date_from     TYPE d OPTIONAL
        date_to       TYPE d OPTIONAL
      RETURNING
        VALUE(result) TYPE REF TO object.

    " the logs (IF_BALI_LOG) of the keys
    CLASS-METHODS bal_cloud_load
      IMPORTING
        object        TYPE clike
        subobject     TYPE clike
        id            TYPE clike
        date_from     TYPE d OPTIONAL
        date_to       TYPE d OPTIONAL
        header_only   TYPE abap_bool DEFAULT abap_false
      RETURNING
        VALUE(result) TYPE ty_t_object.

    CLASS-METHODS bal_cloud_db
      RETURNING
        VALUE(result) TYPE REF TO object.

    CLASS-METHODS bal_cloud_save
      IMPORTING
        log                  TYPE REF TO object
        with_commit          TYPE abap_bool
        second_db_connection TYPE abap_bool
        assign_to_job        TYPE abap_bool.


    " the first of the comma-separated attributes or methods (without a
    " parameter) obj has, as text - initial when it has none of them. The
    " getters of the released APIs differ by release: an attribute in one,
    " a GET_ method in another
    CLASS-METHODS dyn_text
      IMPORTING
        obj           TYPE REF TO object
        names         TYPE clike
      RETURNING
        VALUE(result) TYPE string.

    " a time stamp from its text: a packed one or ISO 8601
    CLASS-METHODS bal_cloud_stamp
      IMPORTING
        val           TYPE clike
      RETURNING
        VALUE(result) TYPE timestampl.

    CLASS-METHODS bal_std_msg_add
      IMPORTING
        handle TYPE any
        t_log  TYPE ty_t_msg.

    " the handles (BAL_T_LOGH) of the logs loaded for the keys - unbound
    " when none matches. latest_only: only the newest one (ALDATE, ALTIME,
    " LOGNUMBER)
    "! the messages of the logs behind the handles (BAL_T_LOGH)
    CLASS-METHODS bal_std_read_msgs
      IMPORTING
        handles       TYPE ANY TABLE
      RETURNING
        VALUE(result) TYPE ty_t_msg.

    "! takes the logs behind the handles (BAL_T_LOGH) out of the memory of
    "! the session again (BAL_LOG_REFRESH) - for logs a read loaded itself
    CLASS-METHODS bal_std_refresh
      IMPORTING
        handles TYPE ANY TABLE.

    "! the messages of one log object (IF_BALI_LOG)
    CLASS-METHODS bal_cloud_read_items
      IMPORTING
        !log          TYPE REF TO object
      RETURNING
        VALUE(result) TYPE ty_t_msg.

    CLASS-METHODS bal_std_load_handles
      IMPORTING
        object        TYPE clike
        subobject     TYPE clike
        id            TYPE clike
        latest_only   TYPE abap_bool DEFAULT abap_false
      RETURNING
        VALUE(result) TYPE REF TO data.

    " BAL_DB_SAVE of the handles (BAL_T_LOGH) - through a connection of its
    " own, committed there, with second_db_connection
    CLASS-METHODS bal_std_save
      IMPORTING
        handles              TYPE ANY TABLE
        with_commit          TYPE abap_bool
        second_db_connection TYPE abap_bool.

    " the headers (BALHDR_T) BAL_DB_SEARCH finds for a BAL_S_LFIL filter -
    " unbound when none matches (LOG_NOT_FOUND); every other failure of the
    " search raises
    CLASS-METHODS bal_std_search
      IMPORTING
        filter        TYPE any
      RETURNING
        VALUE(result) TYPE REF TO data.


    CLASS-METHODS bal_std_build_filter
      IMPORTING
        object        TYPE clike
        subobject     TYPE clike
        id            TYPE clike
      RETURNING
        VALUE(result) TYPE REF TO data.

    " adds `I <option> value [high]` to the range component comp of a
    " BAL_S_LFIL filter - an initial value adds nothing
    CLASS-METHODS bal_std_filter_add
      IMPORTING
        comp   TYPE clike
        value  TYPE clike
        option TYPE clike DEFAULT `EQ`
        high   TYPE clike OPTIONAL
      CHANGING
        filter TYPE any.

    "! a message of a log (BAL_S_MSG) as ty_s_msg - its problem class goes
    "! into the meta data (t_meta, name PROBCLASS)
    CLASS-METHODS bal_std_map_msg
      IMPORTING
        msg           TYPE any
      RETURNING
        VALUE(result) TYPE ty_s_msg.


    CLASS-METHODS check_msg_container
      IMPORTING
        val           TYPE any
      RETURNING
        VALUE(result) TYPE abap_bool.


    " hash_string with the digest class named by the caller, INITIAL when
    " that class cannot answer - the test class reaches that branch through
    " a class that does not exist
    CLASS-METHODS hash_string_by_class
      IMPORTING
        val           TYPE clike
        classname     TYPE clike
      RETURNING
        VALUE(result) TYPE string.

    "! the public attributes of an object that carry a message part (TEXT,
    "! TYPE, MSGV1 ...), mapped over is_msg - see msg_map
    CLASS-METHODS msg_get_by_oref_attri
      IMPORTING
        io_obj        TYPE REF TO object
        is_msg        TYPE ty_s_msg
      RETURNING
        VALUE(result) TYPE ty_s_msg.

    "! the rows of a table. Two things are properties of the row type and
    "! decided on the first structured row: the RAP shape, and whether a row
    "! can carry a message at all (msg_check_struct) - a table whose rows
    "! cannot has no messages, and no row of it is mapped
    CLASS-METHODS msg_get_internal_tab
      IMPORTING
        it_tab        TYPE ANY TABLE
      RETURNING
        VALUE(result) TYPE ty_t_msg.

    "! the component of ty_s_msg a component name is mapped to (ID for ID,
    "! MSGID and ARBGB, V1 for MESSAGE_V1, MSGV1 and V1 ...) - empty for a
    "! name that is no message component. The one list of these names:
    "! msg_map sets by it, msg_check_struct asks it
    CLASS-METHODS msg_map_target
      IMPORTING
        name          TYPE clike
      RETURNING
        VALUE(result) TYPE string.

    "! whether a structure of this type can carry a message: it has a
    "! component msg_map maps (by name, and of a kind that is mapped - not a
    "! table, a structure or a reference) or an ITEM that holds messages
    "! (msg_get_internal). The RAP shape is asked by check_is_rap_struct
    CLASS-METHODS msg_check_struct
      IMPORTING
        val           TYPE any
      RETURNING
        VALUE(result) TYPE abap_bool.

    " a timestamp as seconds since 1970-01-01 - see time_diff_milliseconds;
    " raises for one that has not 14 digits in front of the decimals
    CLASS-METHODS time_get_seconds
      IMPORTING
        !time         TYPE timestampl
      RETURNING
        VALUE(result) TYPE ty_p_seconds.

    " The control characters below U+0020 that c_escape_json has no short
    " escape for (all but tab, line feed and carriage return), and every
    " character it escapes at all - built once, on first use: the control
    " half needs the codepage API, see gv_xml_escape_specials.
    CLASS-DATA gv_json_ctrl     TYPE string.
    CLASS-DATA gv_json_specials TYPE string.

    " Splits CSV text into rows of cells, RFC 4180: a cell may be wrapped in
    " double quotes and then carry the separator, a line break and a doubled
    " quote. Rows end with CRLF, LF or CR. Empty rows are left out.
    TYPES ty_t_csv_rows TYPE STANDARD TABLE OF string_table WITH EMPTY KEY.


    " the decimals of a currency by ISO 4217 - for a system whose currency
    " table cannot be read
    CLASS-METHODS currency_iso_decimals
      IMPORTING
        currency      TYPE string
      RETURNING
        VALUE(result) TYPE i.


    " codepage: the IANA name CL_ABAP_CONV_CODEPAGE takes; encoding: the
    " name or ERP code page number CL_ABAP_CONV_IN_CE takes. invalid is set
    " when a converter ran and rejected the bytes; no converter at all
    " raises UNSUPPORTED_CODEPAGE_API.
    CLASS-METHODS conv_get_string_by_xstring_cp
      IMPORTING
        val      TYPE xstring
        codepage TYPE string
        encoding TYPE string
      EXPORTING
        result   TYPE string
        invalid  TYPE abap_bool.


    " the kind of an XLSX column (conv_get_xlsx_by_itab): N number, D date,
    " T time, S text, empty for a type without text
    CLASS-METHODS xlsx_get_column_kind
      IMPORTING
        !type         TYPE REF TO cl_abap_datadescr
      RETURNING
        VALUE(result) TYPE string.

    " one inline-text cell of the sheet, `<c/>` for an empty text
    CLASS-METHODS xlsx_get_text_cell
      IMPORTING
        val           TYPE string
      RETURNING
        VALUE(result) TYPE string.


    " the generator of random_int, created with a seed at the first call
    CLASS-DATA go_random TYPE REF TO object.
    " the state of the generator below
    CLASS-DATA gv_random_state TYPE ty_unix_seconds.


    TYPES:
      BEGIN OF ty_s_oauth_request,
        body     TYPE string,
        t_header TYPE ty_t_name_value,
      END OF ty_s_oauth_request.


    " binds one parameter of a function module for a dynamic call, typed as
    " the interface says: the kind from the parameter class, value moved
    " into the type, ref the bound data object. A parameter the function
    " does not have raises - with optional it is left out and ref unbound
    CLASS-METHODS sys_fm_bind
      IMPORTING
        function    TYPE clike
        t_interface TYPE ty_t_fm_param
        name        TYPE clike
        value       TYPE any OPTIONAL
        optional    TYPE abap_bool DEFAULT abap_false
      EXPORTING
        ref         TYPE REF TO data
      CHANGING
        t_param     TYPE abap_func_parmbind_tab.

    " binds every mandatory parameter of the interface that is not bound
    " yet, typed and initial - a call without one of them is refused
    CLASS-METHODS sys_fm_bind_missing
      IMPORTING
        function    TYPE clike
        t_interface TYPE ty_t_fm_param
      CHANGING
        t_param     TYPE abap_func_parmbind_tab.


ENDCLASS.

CLASS zabaputil_cl_util_util_context IMPLEMENTATION.

  METHOD class_constructor.

    cv_char_util_newline        = cl_abap_char_utilities=>newline.
    cv_char_util_cr_lf          = cl_abap_char_utilities=>cr_lf.
    cv_char_util_horizontal_tab = cl_abap_char_utilities=>horizontal_tab.
    cv_char_util_charsize       = cl_abap_char_utilities=>charsize.
    cv_format_e_xml_attr        = cl_abap_format=>e_xml_attr.

    cv_typedescr_typekind_table      = cl_abap_typedescr=>typekind_table.
    cv_typedescr_typekind_dref       = cl_abap_typedescr=>typekind_dref.
    cv_typedescr_typekind_oref       = cl_abap_typedescr=>typekind_oref.
    cv_typedescr_typekind_struct1    = cl_abap_typedescr=>typekind_struct1.
    cv_typedescr_typekind_struct2    = cl_abap_typedescr=>typekind_struct2.
    cv_typedescr_typekind_date       = cl_abap_typedescr=>typekind_date.
    cv_typedescr_typekind_time       = cl_abap_typedescr=>typekind_time.
    cv_typedescr_typekind_packed     = cl_abap_typedescr=>typekind_packed.
    cv_typedescr_typekind_float      = cl_abap_typedescr=>typekind_float.
    cv_typedescr_typekind_char       = cl_abap_typedescr=>typekind_char.
    cv_typedescr_typekind_num        = cl_abap_typedescr=>typekind_num.
    cv_typedescr_typekind_string     = cl_abap_typedescr=>typekind_string.
    cv_typedescr_typekind_hex        = cl_abap_typedescr=>typekind_hex.
    cv_typedescr_typekind_xstring    = cl_abap_typedescr=>typekind_xstring.
    cv_typedescr_kind_struct         = cl_abap_typedescr=>kind_struct.
    cv_typedescr_kind_elem           = cl_abap_typedescr=>kind_elem.
    cv_typedescr_kind_ref            = cl_abap_typedescr=>kind_ref.
    cv_objectdescr_public            = cl_abap_objectdescr=>public.

  ENDMETHOD.

  METHOD db_rollback.

    ROLLBACK WORK.

  ENDMETHOD.


  METHOD boolean_check_by_name.

    CASE val.
      WHEN `ABAP_BOOL`
          OR `XSDBOOLEAN`
          OR `FLAG`
          OR `XFLAG`
          OR `XFELD`
          OR `ABAP_BOOLEAN`
          OR `WDY_BOOLEAN`
          OR `BOOLE_D`
          OR `OS_BOOLEAN`.
        result = abap_true.
    ENDCASE.

  ENDMETHOD.


  METHOD c_trim.

    result = val.
    " spaces and tabs alternate at either end (`\t \tx`) - one pass of each
    " leaves the inner layer standing, so strip until nothing changes. No
    " fixed number of passes: ten left the eleventh layer of a padded value
    " standing. Every pass that changes something shortens the string, so
    " the loop ends
    DO.
      DATA(lv_before) = result.
      result = shift_left( shift_right( result ) ).
      result = shift_right( val = result
                            sub = cv_char_util_horizontal_tab ).
      result = shift_left( val = result
                           sub = cv_char_util_horizontal_tab ).
      IF result = lv_before.
        EXIT.
      ENDIF.
    ENDDO.

  ENDMETHOD.


  METHOD c_trim_upper.

    result = to_upper( c_trim( val ) ).

  ENDMETHOD.


  METHOD itab_get_csv_by_itab.
    FIELD-SYMBOLS <tab>   TYPE table.
    FIELD-SYMBOLS <row>   TYPE any.
    FIELD-SYMBOLS <field> TYPE any.
    DATA lt_lines TYPE string_table.
    DATA lt_cells TYPE string_table.
    " the component per column, empty for a column without text
    DATA lt_names TYPE string_table.

    IF cl_abap_typedescr=>describe_by_data( val )->kind <> cl_abap_typedescr=>kind_table.
      RAISE EXCEPTION TYPE zabaputil_cx_util_util_error
        EXPORTING
          val = `ITAB_GET_CSV_BY_ITAB: val is no table`.
    ENDIF.
    ASSIGN val TO <tab>.
    DATA(tab) = CAST cl_abap_tabledescr( cl_abap_typedescr=>describe_by_data( <tab> ) ).

    " a table of elementary lines (string_table) has no components: one
    " column TABLE_LINE, as conv_get_xlsx_by_itab writes it - the cast to a
    " structure descriptor was a runtime error
    IF tab->get_table_line_type( )->kind = cl_abap_typedescr=>kind_elem.
      INSERT csv_escape_cell( val       = `TABLE_LINE`
                              separator = separator ) INTO TABLE lt_lines.
      LOOP AT <tab> ASSIGNING <row>.
        INSERT csv_escape_cell( val       = |{ <row> }|
                                separator = separator ) INTO TABLE lt_lines.
      ENDLOOP.
      result = concat_lines_of( table = lt_lines
                                sep   = cv_char_util_cr_lf ).
      RETURN.
    ENDIF.

    " a table of tables or of references has no cells: the cast below was
    " CX_SY_MOVE_CAST_ERROR, which this method declares nowhere
    IF tab->get_table_line_type( )->kind <> cl_abap_typedescr=>kind_struct.
      RAISE EXCEPTION TYPE zabaputil_cx_util_util_error
        EXPORTING
          val = `ITAB_GET_CSV_BY_ITAB: a table of tables or references has no cells`.
    ENDIF.
    DATA(struc) = CAST cl_abap_structdescr( tab->get_table_line_type( ) ).

    " the included view, not get_components( ): an include (a DDIC
    " table's .INCLUDE, an append, INCLUDE TYPE) is ONE nameless component
    " there, so the header had an empty cell where the rows had one cell
    " per field of the include, and every column behind it shifted. The
    " kind is a property of the line type - decided here once per column,
    " not described again for every cell. A table, a structure or a
    " reference has no text - in a string template it is a runtime error,
    " so its cell stays empty
    LOOP AT struc->get_included_view( ) REFERENCE INTO DATA(lr_comp).
      INSERT csv_escape_cell( val       = lr_comp->name
                              separator = separator ) INTO TABLE lt_cells.
      INSERT COND string( WHEN lr_comp->type->kind = cl_abap_typedescr=>kind_elem
                          THEN lr_comp->name ) INTO TABLE lt_names.
    ENDLOOP.
    INSERT concat_lines_of( table = lt_cells
                            sep   = separator ) INTO TABLE lt_lines.

    LOOP AT <tab> ASSIGNING <row>.

      CLEAR lt_cells.
      LOOP AT lt_names REFERENCE INTO DATA(lr_name).
        IF lr_name->* IS INITIAL.
          INSERT `` INTO TABLE lt_cells.
          CONTINUE.
        ENDIF.
        ASSIGN COMPONENT lr_name->* OF STRUCTURE <row> TO <field>.
        " the value as it is - a separator, a quote or a line break inside
        " it is quoted, not replaced
        INSERT csv_escape_cell( val       = |{ <field> }|
                                separator = separator ) INTO TABLE lt_cells.
      ENDLOOP.
      INSERT concat_lines_of( table = lt_cells
                              sep   = separator ) INTO TABLE lt_lines.
    ENDLOOP.

    result = concat_lines_of( table = lt_lines
                              sep   = cv_char_util_cr_lf ).
  ENDMETHOD.


  METHOD rtti_describe_by_name.

    " TYPE_NOT_FOUND is a classic exception: called functionally, an unknown
    " name ends the program - no CATCH sees it
    cl_abap_typedescr=>describe_by_name( EXPORTING  p_name         = to_upper( val )
                                         RECEIVING  p_descr_ref    = result
                                         EXCEPTIONS type_not_found = 1
                                                    OTHERS         = 2 ).
    IF sy-subrc <> 0 OR result IS NOT BOUND.
      RAISE EXCEPTION TYPE zabaputil_cx_util_util_error
        EXPORTING
          val = |Type { val } not found|.
    ENDIF.

  ENDMETHOD.

  METHOD rtti_check_class_exists.

    " cached per name - see gt_class_exists at the declaration
    DATA lv_name TYPE string.
    lv_name = to_upper( val ).

    ASSIGN gt_class_exists[ name = lv_name ] TO FIELD-SYMBOL(<ls_hit>).
    IF <ls_hit> IS ASSIGNED.
      result = <ls_hit>-exists.
      RETURN.
    ENDIF.

    TRY.
        " the cached spelling, not the caller's: the answer is stored under
        " the upper-case name, so the question has to be asked in it too -
        " otherwise the first caller's spelling decides every later answer
        " describe_by_name knows every type - a DDIC table, a structure, a
        " data element of that name is no class
        DATA lo_type TYPE REF TO cl_abap_typedescr.
        cl_abap_typedescr=>describe_by_name( EXPORTING  p_name         = lv_name
                                             RECEIVING  p_descr_ref    = lo_type
                                             EXCEPTIONS type_not_found = 1 ).
        IF sy-subrc = 0 AND lo_type IS BOUND.
          result = xsdbool( lo_type->kind = cl_abap_typedescr=>kind_class ).
        ENDIF.

      CATCH cx_root ##NO_HANDLER.
    ENDTRY.

    INSERT VALUE #( name   = lv_name
                    exists = result ) INTO TABLE gt_class_exists.

  ENDMETHOD.


  METHOD rtti_get_classname_by_ref.

    " an unbound reference has no class - answer with an empty name instead
    " of letting the RTTI call fail. Callers ask this while rendering (error
    " context, response header), where a half-built object graph is normal
    IF val IS NOT BOUND.
      RETURN.
    ENDIF.

    result = substring_after( val = cl_abap_classdescr=>get_class_name( val )
                              sub = `\CLASS=` ).

  ENDMETHOD.


  METHOD rtti_get_type_kind.

    result = cl_abap_datadescr=>get_data_type_kind( val ).

  ENDMETHOD.

  METHOD rtti_get_type_name.
    TRY.

        DATA(lo_descr) = cl_abap_elemdescr=>describe_by_data( val ).
        DATA(lo_ele) = CAST cl_abap_elemdescr( lo_descr ).
        result = lo_ele->get_relative_name( ).

      CATCH cx_root ##NO_HANDLER.
    ENDTRY.
  ENDMETHOD.

  METHOD rtti_get_t_attri_by_include.

    " the included view, not a walk of get_components( ) of its own: the
    " view is the one place that resolves an include - its suffix, the
    " include inside it - and the one rtti_get_flat_components, the
    " namespace and wide number checks and ajson read. Two resolutions of
    " the same structure are two chances to name a component differently
    DATA sdescr TYPE REF TO cl_abap_structdescr.
    TRY.
        sdescr ?= type.
      CATCH cx_sy_move_cast_error INTO DATA(lx_cast).
        RAISE EXCEPTION TYPE zabaputil_cx_util_util_error
          EXPORTING
            val      = |Include type '{ type->absolute_name }' is not a structure|
            previous = lx_cast.
    ENDTRY.
    LOOP AT sdescr->get_included_view( ) REFERENCE INTO DATA(lr_view).
      INSERT VALUE #( name = lr_view->name
                      type = lr_view->type ) INTO TABLE result.
    ENDLOOP.

  ENDMETHOD.

  METHOD rtti_get_t_attri_by_oref.

    DATA lo_descr TYPE REF TO cl_abap_typedescr.

    " describe_by_object_ref raises the classic exception REFERENCE_IS_INITIAL
    " for an initial reference - called functionally that is a runtime error no
    " CATCH reaches
    cl_abap_objectdescr=>describe_by_object_ref( EXPORTING  p_object_ref         = val
                                                 RECEIVING p_descr_ref           = lo_descr
                                                 EXCEPTIONS reference_is_initial = 1
                                                            OTHERS               = 2 ).
    IF sy-subrc <> 0.
      RAISE EXCEPTION TYPE zabaputil_cx_util_util_error
        EXPORTING
          val = `RTTI_REFERENCE_IS_INITIAL`.
    ENDIF.
    result = CAST cl_abap_classdescr( lo_descr )->attributes.

  ENDMETHOD.

  METHOD rtti_get_t_attri_by_any.

    DATA lo_struct        TYPE REF TO cl_abap_structdescr.
    DATA lo_type          TYPE REF TO cl_abap_typedescr.
    " declared, not CONV string( ) - see error_get_attributes
    DATA lv_absolute_name TYPE string.

    " describe_by_data never fails for a data object, and the reference case
    " is the one branch. The fallback chain that used to sit here - a second
    " describe_by_data_ref, then describe_by_name( val ) - could rescue no
    " input: the first only re-raised what the branch above had raised, and
    " a data object is no type name
    lo_type = cl_abap_typedescr=>describe_by_data( val ).
    IF lo_type->kind = cl_abap_typedescr=>kind_ref.
      lo_type = rtti_describe_by_data_ref( val ).
      IF lo_type IS NOT BOUND.
        RAISE EXCEPTION TYPE zabaputil_cx_util_util_error
          EXPORTING
            val = `RTTI_REFERENCE_IS_INITIAL`.
      ENDIF.
    ENDIF.

    " a scalar, a table of scalars and a reference to one have no
    " components: the failing cast leaves as the exception of this catalog,
    " not as CX_SY_MOVE_CAST_ERROR
    TRY.
        CASE lo_type->kind.
          WHEN cl_abap_typedescr=>kind_struct.
            lo_struct = CAST #( lo_type ).
          WHEN cl_abap_typedescr=>kind_table.
            lo_struct = CAST #( CAST cl_abap_tabledescr( lo_type )->get_table_line_type( ) ).
          WHEN OTHERS.
            lo_struct ?= lo_type.
        ENDCASE.
      CATCH cx_sy_move_cast_error INTO DATA(lx_cast).
        RAISE EXCEPTION TYPE zabaputil_cx_util_util_error
          EXPORTING
            val      = `RTTI_GET_T_ATTRI_BY_ANY: val is no structure and no table of structures`
            previous = lx_cast.
    ENDTRY.

    " descriptor instances are singletons per type, so the identity check
    " guards against absolute names reused by other (local/anonymous) types
    lv_absolute_name = lo_struct->absolute_name.
    ASSIGN mt_attri_cache[ absolute_name = lv_absolute_name ] TO FIELD-SYMBOL(<ls_attri_cache>).
    IF <ls_attri_cache> IS ASSIGNED AND <ls_attri_cache>-o_struct = lo_struct.
      result = <ls_attri_cache>-t_attri.
      RETURN.
    ENDIF.

    result = rtti_get_t_attri_by_include( lo_struct ).

    IF <ls_attri_cache> IS ASSIGNED.
      <ls_attri_cache>-o_struct = lo_struct.
      <ls_attri_cache>-t_attri  = result.
    ELSE.
      INSERT VALUE #( absolute_name = lv_absolute_name
                      o_struct      = lo_struct
                      t_attri       = result ) INTO TABLE mt_attri_cache.
    ENDIF.

  ENDMETHOD.

  METHOD rtti_get_t_ddic_fixed_values.

    IF rollname IS INITIAL.
      RETURN.
    ENDIF.

    TRY.

        " upper case, as rtti_describe_by_name and rtti_check_class_exists ask
        cl_abap_typedescr=>describe_by_name( EXPORTING  p_name         = to_upper( rollname )
                                             RECEIVING  p_descr_ref    = DATA(typedescr)
                                             EXCEPTIONS type_not_found = 1
                                                        OTHERS         = 2 ).
        IF sy-subrc <> 0.
          RETURN.
        ENDIF.

        DATA(elemdescr) = CAST cl_abap_elemdescr( typedescr ).

        result = rtti_get_t_fixvalues( elemdescr = elemdescr
                                       langu     = langu ).

      CATCH cx_root ##NO_HANDLER.
    ENDTRY.

  ENDMETHOD.


  METHOD conv_exit.

    DATA lv_message TYPE string.
    DATA lx_error   TYPE REF TO cx_root.

    DATA(conex) = COND string( WHEN output = abap_true
                               THEN |CONVERSION_EXIT_{ convexit }_OUTPUT|
                               ELSE |CONVERSION_EXIT_{ convexit }_INPUT| ).

    TRY.
        " CUNIT reads the unit in a language; the others take no such parameter
        IF from IS SUPPLIED AND convexit = `CUNIT`.
          CALL FUNCTION conex
            EXPORTING
              input    = from
              language = sy-langu
            IMPORTING
              output   = value
            EXCEPTIONS
              " a plain MESSAGE TYPE E of the exit ends the request without it
              error_message = 98
              OTHERS        = 99.
        ELSEIF from IS SUPPLIED.
          CALL FUNCTION conex
            EXPORTING
              input  = from
            IMPORTING
              output = value
            EXCEPTIONS
              error_message = 98
              OTHERS        = 99.
        ELSEIF convexit = `CUNIT`.
          CALL FUNCTION conex
            EXPORTING
              input    = value
              language = sy-langu
            IMPORTING
              output   = value
            EXCEPTIONS
              error_message = 98
              OTHERS        = 99.
        ELSE.
          CALL FUNCTION conex
            EXPORTING
              input  = value
            IMPORTING
              output = value
            EXCEPTIONS
              error_message = 98
              OTHERS        = 99.
        ENDIF.

      CATCH cx_root INTO lx_error.
        " no such exit, or a parameter it does not accept
        RAISE EXCEPTION TYPE zabaputil_cx_util_util_error
          EXPORTING
            val = lx_error.
    ENDTRY.

    IF sy-subrc <> 0.
      " the exit raised its exception with MESSAGE ... RAISING, or sent a
      " plain MESSAGE TYPE E (error_message) - both leave it in sy-msg*
      IF sy-msgid IS NOT INITIAL.
        MESSAGE ID sy-msgid TYPE `E` NUMBER sy-msgno
                WITH sy-msgv1 sy-msgv2 sy-msgv3 sy-msgv4 INTO lv_message.
      ELSE.
        lv_message = |{ conex } failed|.
      ENDIF.
      RAISE EXCEPTION TYPE zabaputil_cx_util_util_error
        EXPORTING
          val = lv_message.
    ENDIF.

  ENDMETHOD.


  METHOD time_get_date_by_stampl.
    DATA lv_tz TYPE c LENGTH 6.
    " no time stamp is no date - and no error
    IF val IS INITIAL.
      RETURN.
    ENDIF.
    lv_tz = time_get_zone_local( ).
    " 4: no zone, read as UTC; 8: the zone is not in TTZZ, 12: the time
    " stamp is no valid one - as time_stampl_to_tz
    CONVERT TIME STAMP val TIME ZONE lv_tz INTO DATE result TIME DATA(lv_dummy) ##NEEDED.
    IF sy-subrc >= 8.
      RAISE EXCEPTION TYPE zabaputil_cx_util_util_error
        EXPORTING
          val = |TIME_GET_DATE_BY_STAMPL: { val } cannot be converted to time zone { lv_tz } (sy-subrc { sy-subrc })|.
    ENDIF.
  ENDMETHOD.

  METHOD time_get_timestamp.
    GET TIME STAMP FIELD result.
  ENDMETHOD.

  METHOD time_get_timestampl.
    GET TIME STAMP FIELD result.
  ENDMETHOD.

  METHOD time_get_time_by_stampl.
    DATA lv_tz TYPE c LENGTH 6.
    " no time stamp is no time - and no error
    IF val IS INITIAL.
      RETURN.
    ENDIF.
    lv_tz = time_get_zone_local( ).
    " 4: no zone, read as UTC; 8: the zone is not in TTZZ, 12: the time
    " stamp is no valid one - as time_stampl_to_tz
    CONVERT TIME STAMP val TIME ZONE lv_tz INTO DATE DATA(lv_dummy) TIME result ##NEEDED.
    IF sy-subrc >= 8.
      RAISE EXCEPTION TYPE zabaputil_cx_util_util_error
        EXPORTING
          val = |TIME_GET_TIME_BY_STAMPL: { val } cannot be converted to time zone { lv_tz } (sy-subrc { sy-subrc })|.
    ENDIF.
  ENDMETHOD.

  METHOD time_subtract_seconds.

    TRY.
        result = cl_abap_tstmp=>subtractsecs( tstmp = time
                                              secs  = seconds ).
      CATCH cx_root INTO DATA(lx_root).
        " what the class raises for a time stamp that is none
        RAISE EXCEPTION TYPE zabaputil_cx_util_util_error
          EXPORTING
            previous = lx_root.
    ENDTRY.

  ENDMETHOD.

  METHOD unassign_data.

    FIELD-SYMBOLS <unassign> TYPE any.

    " IS ASSIGNED, not sy-subrc: on some runtimes ASSIGN ref->* of an
    " unbound reference leaves sy-subrc untouched, so a stale value from an
    " earlier statement decided the answer - a stale 4 read as "not
    " assigned" and a stale 0 let the initial field symbol through. The
    " symbol is declared fresh in this method and assigned exactly once, so
    " no UNASSIGN is needed before the test
    ASSIGN val->* TO <unassign>.
    IF <unassign> IS NOT ASSIGNED.
      RETURN.
    ENDIF.
    result = <unassign>.

  ENDMETHOD.


  METHOD xml_parse.

    IF xml IS INITIAL.
      CLEAR any.
      RETURN.
    ENDIF.

    " a broken document, or one written for a type that has changed since,
    " raises a static transformation error - out of a method without RAISING
    " it reached the caller as CX_SY_NO_HANDLER, which no CATCH of this
    " repository's one exception class sees
    TRY.
        CALL TRANSFORMATION id
             SOURCE XML xml
             RESULT data = any.
      CATCH cx_transformation_error INTO DATA(x).
        RAISE EXCEPTION TYPE zabaputil_cx_util_util_error
          EXPORTING val      = `XML_PARSE_ERROR - the XML does not fit the target`
                    previous = x.
    ENDTRY.

  ENDMETHOD.


  METHOD xml_stringify.

    CALL TRANSFORMATION id
         SOURCE data = any
         RESULT XML result
         OPTIONS data_refs = `heap-or-create`.

  ENDMETHOD.


  METHOD x_raise.

    RAISE EXCEPTION TYPE zabaputil_cx_util_util_error
      EXPORTING
        val = v.

  ENDMETHOD.

  METHOD rtti_get_t_attri_by_table_name.

    DATA lo_obj    TYPE REF TO cl_abap_typedescr.
    DATA lo_struct TYPE REF TO cl_abap_structdescr.
    DATA lv_name   TYPE string.

    IF table_name IS INITIAL.
      RAISE EXCEPTION TYPE zabaputil_cx_util_util_error
        EXPORTING
          val = `TABLE_NAME_INITIAL_ERROR`.
    ENDIF.

    " upper case, as rtti_describe_by_name and rtti_check_class_exists ask
    lv_name = table_name.
    lv_name = to_upper( lv_name ).
    cl_abap_typedescr=>describe_by_name( EXPORTING  p_name         = lv_name
                                         RECEIVING  p_descr_ref    = lo_obj
                                         EXCEPTIONS type_not_found = 1
                                                    OTHERS         = 2 ).
    IF sy-subrc <> 0.
      " an unknown name has no columns - the result stays empty, as it always
      " did (the former TABLE_NOT_FOUND raise sat inside its own CATCH cx_root)
      RETURN.
    ENDIF.

    " one describe: a structure (DDIC table, structure, view) or a table
    " type, whose line type is the structure. Anything else has no columns
    TRY.
        CASE lo_obj->kind.
          WHEN cl_abap_typedescr=>kind_struct.
            lo_struct = CAST #( lo_obj ).
          WHEN cl_abap_typedescr=>kind_table.
            lo_struct = CAST #( CAST cl_abap_tabledescr( lo_obj )->get_table_line_type( ) ).
          WHEN OTHERS.
            RETURN.
        ENDCASE.
      CATCH cx_sy_move_cast_error.
        RETURN.
    ENDTRY.

    " the included view also applies the RENAMING WITH SUFFIX of an include
    result = rtti_get_t_attri_by_include( lo_struct ).

  ENDMETHOD.


  METHOD msg_get_t.

    result = msg_get_internal( val ).
    IF result IS INITIAL AND val2 IS NOT INITIAL.
      result = msg_get_internal( val2 ).
    ENDIF.

  ENDMETHOD.

  METHOD rtti_check_clike.

    CASE rtti_get_type_kind( val ).
      " typekind_clike/_csequence are generic kinds of formal parameters and
      " can never be returned for a concrete data object - list the concrete
      " character-like kinds (c, string, n, d, t) instead
      WHEN cl_abap_datadescr=>typekind_char OR
          cl_abap_datadescr=>typekind_string OR
          cl_abap_datadescr=>typekind_num OR
          cl_abap_datadescr=>typekind_date OR
          cl_abap_datadescr=>typekind_time.
        result = abap_true.
    ENDCASE.

  ENDMETHOD.

  METHOD rtti_check_printable.

    IF rtti_check_clike( val ) = abap_true.
      result = abap_true.
      RETURN.
    ENDIF.

    DATA(lv_type_kind) = rtti_get_type_kind( val ).
    result = xsdbool( lv_type_kind = cl_abap_datadescr=>typekind_hex
                      OR rtti_check_typekind_number( lv_type_kind ) = abap_true ).

  ENDMETHOD.

  METHOD error_get_source_position.

    " typed like the EXPORTING parameters of get_source_position (syrepid is
    " CHAR40) - they are passed by reference, so a string would not be
    " type-compatible here
    DATA lv_program TYPE c LENGTH 40.
    DATA lv_include TYPE c LENGTH 40.
    DATA lv_line    TYPE i.

    IF val IS NOT BOUND.
      RETURN.
    ENDIF.

    " open-abap - the transpiled JS runtime behind the node tests - implements
    " get_source_position by reading a field that only the RAISE statement
    " writes, and fails with a JS TypeError for every other exception (a
    " runtime-thrown one, or one built with NEW). That error is not an ABAP
    " exception, so the TRY below cannot intercept it and the caller would go
    " down instead of reporting the error it was diagnosing. sy-saprl is
    " `OPEN` on that runtime and a real release everywhere else.
    IF sy_get( )-saprl = `OPEN`.
      RETURN.
    ENDIF.

    TRY.
        val->get_source_position( IMPORTING program_name = lv_program
                                            include_name = lv_include
                                            source_line  = lv_line ).
      CATCH cx_root ##NO_HANDLER.
        " never let the diagnostic be the reason a caller fails
    ENDTRY.

    IF lv_program IS INITIAL AND lv_line IS INITIAL.
      RETURN.
    ENDIF.

    result = c_trim( lv_program ).
    " the include is the interesting part for a class (...CM001 = the method
    " that raised); repeating it when it equals the program adds nothing
    IF lv_include IS NOT INITIAL AND lv_include <> lv_program.
      result = |{ result } / { c_trim( lv_include ) }|.
    ENDIF.
    IF lv_line IS NOT INITIAL.
      result = |{ result } / line { lv_line }|.
    ENDIF.

  ENDMETHOD.

  METHOD error_get_attributes.

    " declared, NOT `DATA(lv_name) = CONV string( lr_attri->name )`: a CONV
    " that is the whole right-hand side of an assignment is "Redundant
    " conversion for type STRING" in SLIN - the assignment converts by
    " itself. The variable stays a string on purpose: the RTTI name is a
    " CHAR field whose trailing blanks have no business in the rendered name
    DATA lv_name TYPE string.

    FIELD-SYMBOLS <comp> TYPE any.

    IF val IS NOT BOUND.
      RETURN.
    ENDIF.

    TRY.
        DATA(lt_attri) = rtti_get_t_attri_by_oref( val ).
      CATCH cx_root.
        RETURN.
    ENDTRY.

    LOOP AT lt_attri REFERENCE INTO DATA(lr_attri)      "#EC CI_SORTSEQ
         WHERE visibility  = cv_objectdescr_public
           AND is_constant = abap_false
           AND is_class    = abap_false.

      CASE lr_attri->name.
          " rendered by the caller (PREVIOUS as the next chain entry,
          " KERNEL_ERRID as its own line) or without information value
        WHEN `PREVIOUS` OR `TEXTID` OR `IS_RESUMABLE` OR `KERNEL_ERRID`.
          CONTINUE.
      ENDCASE.

      lv_name = lr_attri->name.
      " UNASSIGN + IS ASSIGNED, not sy-subrc - see unassign_data for the
      " release behaviour (#1937). INSIDE A LOOP the stale-subrc reading is
      " not just "skipped one attribute": a failed ASSIGN leaves the symbol
      " on the PREVIOUS iteration's attribute, so a stale 0 renders that
      " value under this attribute's name - a wrong value in the error dump,
      " which is the one place a reader has nothing else to go by
      UNASSIGN <comp>.
      ASSIGN val->(lv_name) TO <comp>.
      IF <comp> IS NOT ASSIGNED.
        CONTINUE.
      ENDIF.
      IF rtti_check_printable( <comp> ) = abap_false OR <comp> IS INITIAL.
        CONTINUE.
      ENDIF.

      INSERT VALUE #( n = lv_name
                      v = c_trim( |{ <comp> }| ) ) INTO TABLE result.
    ENDLOOP.

  ENDMETHOD.

  METHOD ui5_get_msg_type.

    " A (abort) and X (exit) are the two ERP message types above E - a
    " BAPIRET2 or SYMSG row of either is an error, never an information.
    " Upper-cased and trimmed as msg_get_type_rank does: a lower case `e`
    " was an information
    CASE to_upper( c_trim( CONV string( val ) ) ).
      WHEN `E` OR `A` OR `X`.
        result = cs_ui5_msg_type-e.
      WHEN `S`.
        result = cs_ui5_msg_type-s.
      WHEN `W`.
        result = cs_ui5_msg_type-w.
      WHEN OTHERS.
        result = cs_ui5_msg_type-i.
    ENDCASE.

  ENDMETHOD.


  METHOD rtti_create_tab_by_names.

    DATA lt_comp TYPE abap_component_tab.

    LOOP AT val INTO DATA(lv_name).
      " a string per column - a fixed length would cut every longer value
      INSERT VALUE #( name = lv_name
                      type = cl_abap_elemdescr=>get_string( ) ) INTO TABLE lt_comp.
    ENDLOOP.
    result = rtti_create_tab_by_comps( lt_comp ).

  ENDMETHOD.

  METHOD rtti_create_tab_by_comps.

    DATA lo_struct TYPE REF TO cl_abap_structdescr.
    DATA lo_table  TYPE REF TO cl_abap_tabledescr.

    lo_struct = cl_abap_structdescr=>create( val ).
    lo_table = cl_abap_tabledescr=>create( p_line_type  = lo_struct
                                           p_table_kind = cl_abap_tabledescr=>tablekind_std ).
    CREATE DATA result TYPE HANDLE lo_table.

  ENDMETHOD.


  METHOD rtti_describe_by_data_ref.

    " see the declaration: the one place this call is written
    cl_abap_typedescr=>describe_by_data_ref( EXPORTING  p_data_ref           = val
                                             RECEIVING  p_descr_ref          = result
                                             EXCEPTIONS reference_is_initial = 1
                                                        OTHERS               = 2 ).
    IF sy-subrc <> 0.
      CLEAR result.
    ENDIF.

  ENDMETHOD.


  METHOD c_ends_with.

    DATA(lv_val) = CONV string( val ).
    DATA(lv_suffix) = CONV string( suffix ).
    DATA(lv_len_suffix) = strlen( lv_suffix ).
    DATA(lv_len_val) = strlen( lv_val ).

    IF lv_len_val < lv_len_suffix.
      result = abap_false.
      RETURN.
    ENDIF.

    DATA(lv_off) = lv_len_val - lv_len_suffix.
    result = xsdbool( lv_val+lv_off(lv_len_suffix) = lv_suffix ).

  ENDMETHOD.

  METHOD c_split.

    SPLIT val AT sep INTO TABLE result.

  ENDMETHOD.

  METHOD c_split_any.

    DATA lt_sep TYPE string_table.

    lt_sep = t_sep.
    IF lt_sep IS INITIAL.
      lt_sep = VALUE #( ( CONV string( cv_char_util_cr_lf ) )
                        ( CONV string( cv_char_util_newline ) )
                        ( CONV string( cv_char_util_cr_lf(1) ) )
                        ( CONV string( cv_char_util_horizontal_tab ) )
                        ( ` ` )
                        ( `,` )
                        ( `;` ) ).
    ENDIF.
    DELETE lt_sep WHERE table_line IS INITIAL.

    DATA(lv_val) = CONV string( val ).
    DATA(lv_len) = strlen( lv_val ).
    DATA(lv_pos) = 0.
    DATA(lv_start) = 0.
    DATA lt_part TYPE string_table.

    WHILE lv_pos < lv_len.
      " the longest separator that starts here
      DATA(lv_sep_len) = 0.
      LOOP AT lt_sep INTO DATA(lv_sep).
        DATA(lv_len_sep) = strlen( lv_sep ).
        IF lv_len_sep > lv_sep_len AND lv_len - lv_pos >= lv_len_sep.
          IF substring( val = lv_val
                        off = lv_pos
                        len = lv_len_sep ) = lv_sep.
            lv_sep_len = lv_len_sep.
          ENDIF.
        ENDIF.
      ENDLOOP.
      IF lv_sep_len > 0.
        DATA(lv_piece) = substring( val = lv_val
                                    off = lv_start
                                    len = lv_pos - lv_start ).
        INSERT lv_piece INTO TABLE lt_part.
        lv_pos = lv_pos + lv_sep_len.
        lv_start = lv_pos.
      ELSE.
        lv_pos = lv_pos + 1.
      ENDIF.
    ENDWHILE.
    lv_piece = substring( val = lv_val
                          off = lv_start ).
    INSERT lv_piece INTO TABLE lt_part.

    LOOP AT lt_part INTO DATA(lv_part).
      lv_part = c_trim( lv_part ).
      IF lv_part IS NOT INITIAL.
        INSERT lv_part INTO TABLE result.
      ENDIF.
    ENDLOOP.

  ENDMETHOD.


  METHOD rtti_check_typekind_number.

    CASE val.
      WHEN cl_abap_typedescr=>typekind_int
          OR cl_abap_typedescr=>typekind_int1
          OR cl_abap_typedescr=>typekind_int2
          OR cl_abap_typedescr=>typekind_packed
          OR cl_abap_typedescr=>typekind_float
          OR cl_abap_typedescr=>typekind_decfloat16
          OR cl_abap_typedescr=>typekind_decfloat34
          OR `8`.
        result = abap_true.
    ENDCASE.

  ENDMETHOD.

  METHOD time_add_seconds.

    TRY.
        result = cl_abap_tstmp=>add( tstmp = time
                                     secs  = seconds ).
      CATCH cx_root INTO DATA(lx_root).
        " what the class raises for a time stamp that is none
        RAISE EXCEPTION TYPE zabaputil_cx_util_util_error
          EXPORTING
            previous = lx_root.
    ENDTRY.

  ENDMETHOD.


  METHOD time_diff_seconds.

    " as time_diff_milliseconds: nothing to count from or to is 0
    IF time_from IS INITIAL OR time_to IS INITIAL.
      RETURN.
    ENDIF.

    TRY.
        DATA(lv_diff) = cl_abap_tstmp=>subtract( tstmp1 = time_to
                                                  tstmp2 = time_from ).
        result = lv_diff.
      CATCH cx_root INTO DATA(lx_root).
        " a time stamp that is none, or more seconds than an integer holds
        RAISE EXCEPTION TYPE zabaputil_cx_util_util_error
          EXPORTING
            previous = lx_root.
    ENDTRY.

  ENDMETHOD.

  METHOD conv_string_to_date.

    DATA lt_val_groups TYPE string_table.
    DATA lt_fmt_groups TYPE string_table.
    DATA lv_group      TYPE string.
    DATA lv_index      TYPE i.

    DATA(lv_val) = CONV string( val ).
    DATA(lv_fmt) = CONV string( format ).

    " the digits of the value, all of them and in their runs
    DATA(lv_clean) = ``.
    DATA(lv_i) = 0.
    WHILE lv_i < strlen( lv_val ).
      DATA(lv_c) = lv_val+lv_i(1).
      IF lv_c >= `0` AND lv_c <= `9`.
        lv_clean = lv_clean && lv_c.
        lv_group = lv_group && lv_c.
      ELSEIF lv_group IS NOT INITIAL.
        INSERT lv_group INTO TABLE lt_val_groups.
        CLEAR lv_group.
      ENDIF.
      lv_i = lv_i + 1.
    ENDWHILE.
    IF lv_group IS NOT INITIAL.
      INSERT lv_group INTO TABLE lt_val_groups.
      CLEAR lv_group.
    ENDIF.

    " the letters of the format, all of them and in runs of one letter
    DATA(lv_fmt_clean) = ``.
    lv_i = 0.
    WHILE lv_i < strlen( lv_fmt ).
      lv_c = lv_fmt+lv_i(1).
      IF lv_c = `Y` OR lv_c = `M` OR lv_c = `D`.
        lv_fmt_clean = lv_fmt_clean && lv_c.
        IF lv_group IS NOT INITIAL AND lv_group(1) <> lv_c.
          INSERT lv_group INTO TABLE lt_fmt_groups.
          CLEAR lv_group.
        ENDIF.
        lv_group = lv_group && lv_c.
      ELSEIF lv_group IS NOT INITIAL.
        INSERT lv_group INTO TABLE lt_fmt_groups.
        CLEAR lv_group.
      ENDIF.
      lv_i = lv_i + 1.
    ENDWHILE.
    IF lv_group IS NOT INITIAL.
      INSERT lv_group INTO TABLE lt_fmt_groups.
    ENDIF.

    DATA(lv_year)  = ``.
    DATA(lv_month) = ``.
    DATA(lv_day)   = ``.

    " a value written with separators is read by its parts, in the order
    " the format names them: `5.3.2024` is the 5th of March, and a time
    " behind the date (`5.3.2024 10:30`) is left out. Read digit by digit,
    " the first value came out as an initial date and the second as the
    " year 2410. A day or a month may have one digit, a year its full
    " length; a part longer than the format allows is no date
    IF lines( lt_val_groups ) > 1 AND lines( lt_val_groups ) >= lines( lt_fmt_groups ).
      LOOP AT lt_fmt_groups REFERENCE INTO DATA(lr_fmt).
        lv_index = lv_index + 1.
        lv_group = lt_val_groups[ lv_index ].
        DATA(lv_len) = strlen( lr_fmt->* ).
        " one letter for the day or the month (`D.M.YYYY`, `M/D/YYYY`) is
        " the format without leading zeros: its part has one or two digits,
        " else the 15th and the months from October on were no date
        DATA(lv_len_max) = lv_len.
        IF lr_fmt->*(1) <> `Y` AND lv_len_max < 2.
          lv_len_max = 2.
        ENDIF.
        IF strlen( lv_group ) > lv_len_max OR ( lr_fmt->*(1) = `Y` AND strlen( lv_group ) < lv_len ).
          RETURN.
        ENDIF.
        WHILE strlen( lv_group ) < lv_len.
          lv_group = `0` && lv_group.
        ENDWHILE.
        " a letter the format names twice (`DD.MM.YYYY HH:MM`) counts once
        CASE lr_fmt->*(1).
          WHEN `Y`.
            IF lv_year IS INITIAL.
              lv_year = lv_group.
            ENDIF.
          WHEN `M`.
            IF lv_month IS INITIAL.
              lv_month = lv_group.
            ENDIF.
          WHEN `D`.
            IF lv_day IS INITIAL.
              lv_day = lv_group.
            ENDIF.
        ENDCASE.
      ENDLOOP.
    ELSE.

      " fewer digits than the format asks for: no date, instead of reading
      " behind the end of the value
      IF strlen( lv_clean ) < strlen( lv_fmt_clean ).
        RETURN.
      ENDIF.

      DATA(lv_pos) = 0.
      lv_i = 0.
      WHILE lv_i < strlen( lv_fmt_clean ).
        lv_c = lv_fmt_clean+lv_i(1).
        CASE lv_c.
          WHEN `Y`.
            lv_year = lv_year && lv_clean+lv_pos(1).
          WHEN `M`.
            lv_month = lv_month && lv_clean+lv_pos(1).
          WHEN `D`.
            lv_day = lv_day && lv_clean+lv_pos(1).
        ENDCASE.
        lv_pos = lv_pos + 1.
        lv_i = lv_i + 1.
      ENDWHILE.

    ENDIF.

    " the date field is year, month and day at fixed places: a month or a
    " day of one digit (format `D.M.YYYY`) gets its zero, and a format
    " without all three, or with a year of two digits, gives no date -
    " joined as read, `5.3.2024` came out as the field `202435  `
    IF strlen( lv_month ) = 1.
      lv_month = `0` && lv_month.
    ENDIF.
    IF strlen( lv_day ) = 1.
      lv_day = `0` && lv_day.
    ENDIF.
    IF strlen( lv_year ) <> 4 OR strlen( lv_month ) <> 2 OR strlen( lv_day ) <> 2.
      RETURN.
    ENDIF.

    result = lv_year && lv_month && lv_day.

  ENDMETHOD.

  METHOD conv_date_to_string.

    DATA(lv_fmt) = CONV string( format ).
    DATA(lv_date) = CONV string( val ).

    DATA(lv_year)  = lv_date(4).
    DATA(lv_month) = lv_date+4(2).
    DATA(lv_day)   = lv_date+6(2).

    result = lv_fmt.
    result = replace( val = result sub = `YYYY` with = lv_year ).
    result = replace( val = result sub = `MM` with = lv_month ).
    result = replace( val = result sub = `DD` with = lv_day ).

  ENDMETHOD.

  METHOD ui5_msg_box_format.

    DATA(lt_msg) = msg_get_t( val ).

    " a structure that carries none of the message components maps to an
    " entry with no text at all - that is not a message, it is data, and it
    " used to reach the box as a popup with a blank line in it. Dropping it
    " here is what lets `skip` mean "nothing in here is a message" and lets
    " the caller fall back to ui5_data_box_format( )
    DELETE lt_msg WHERE text IS INITIAL.

    DATA(lv_lines) = lines( lt_msg ).

    IF lv_lines = 0.
      result-skip = abap_true.
      RETURN.
    ENDIF.

    " the box takes its type/title from the MOST SEVERE message, also when
    " several are collapsed into one box below: a warning followed by an
    " error is an error box (it took the first message's type until
    " 2026-10, which opened [W, E] as a warning). Error over warning over
    " success and information, which rank the same - the first of them wins
    DATA(lv_type) = ``.
    DATA(lv_rank) = -1.
    LOOP AT lt_msg REFERENCE INTO DATA(lr_type).
      DATA(lv_type_row) = ui5_get_msg_type( lr_type->type ).
      DATA(lv_rank_row) = COND i( WHEN lv_type_row = cs_ui5_msg_type-e THEN 2
                                  WHEN lv_type_row = cs_ui5_msg_type-w THEN 1
                                  ELSE 0 ).
      IF lv_rank_row > lv_rank.
        lv_rank = lv_rank_row.
        lv_type = lv_type_row.
      ENDIF.
    ENDLOOP.
    result-title = lv_type.
    result-type  = to_lower( lv_type ).

    IF lv_lines = 1.
      result-text = lt_msg[ 1 ]-text.
      RETURN.
    ENDIF.

    " several messages: a counting headline plus every text as a bullet. No
    " blank around it - the box shows the text as written, and the template
    " used to carry one on either side
    result-text = |{ lv_lines } Messages found:|.
    DATA lt_detail_items TYPE string_table.
    " the texts are data inside markup, escaped like every sibling renderer
    " escapes its values: unescaped, `Enter a value for <MATNR>` lost its
    " token to the frontend sanitizer, which drops an unknown element
    LOOP AT lt_msg REFERENCE INTO DATA(lr_msg).
      INSERT |<li>{ c_escape_html( lr_msg->text ) }</li>| INTO TABLE lt_detail_items.
    ENDLOOP.
    result-details = html_get_list( lt_detail_items ).

  ENDMETHOD.

  METHOD ui5_data_box_format.

    " a character value is its own text, whatever is in it - an empty one
    " included, which is the shape message_box_display( lv_text ) has always
    " had and is not this method's to change
    IF rtti_check_clike( val ) = abap_true.
      IF html_check( val ) = abap_true.
        " markup in the box text would be shown as the tags it is written
        " with - a message box renders its text as plain text and its
        " DETAILS as formatted text, so that is where HTML belongs. The
        " plain text behind it stays as the headline
        result-text    = html_get_plain( val ).
        result-details = val.
      ELSE.
        result-text = val.
      ENDIF.
      RETURN.
    ENDIF.

    " a number, a date, a hex value: shown the way the runtime writes it
    IF rtti_check_printable( val ) = abap_true.
      result-text = data_get_string( val ).
      RETURN.
    ENDIF.

    " complex data that is initial stays silent. A caller that hands over
    " the result table of a call it just made expects no box when the call
    " returned nothing
    IF val IS INITIAL.
      result-skip = abap_true.
      RETURN.
    ENDIF.

    result-text    = data_get_headline( val ).
    result-details = data_render( val   = val
                                  depth = 0 ).

    IF result-text IS INITIAL AND result-details IS INITIAL.
      result-skip = abap_true.
    ENDIF.

  ENDMETHOD.

  METHOD data_render.

    " the recursion stops here rather than in every branch below, and says
    " in the output that it did
    IF depth > cv_data_max_depth.
      result = `<em>...</em>`.
      RETURN.
    ENDIF.

    CASE rtti_get_type_kind( val ).
      WHEN cl_abap_datadescr=>typekind_table.
        result = data_render_tab( val   = val
                                  depth = depth ).
      WHEN cl_abap_datadescr=>typekind_struct1 OR cl_abap_datadescr=>typekind_struct2.
        result = data_render_struc( val   = val
                                    depth = depth ).
      WHEN cl_abap_datadescr=>typekind_oref.
        result = data_render_oref( val   = val
                                   depth = depth ).
      WHEN cl_abap_datadescr=>typekind_dref.
        result = data_render_dref( val   = val
                                   depth = depth ).
      WHEN OTHERS.
        result = c_escape_html( data_get_string( val ) ).
    ENDCASE.

  ENDMETHOD.

  METHOD data_render_tab.

    DATA lt_item TYPE string_table.
    DATA lv_no   TYPE i.

    FIELD-SYMBOLS <tab> TYPE ANY TABLE.

    " IS ASSIGNED, not sy-subrc - the unassign_data rule: on some releases a
    " successful ASSIGN leaves sy-subrc as it was, and the caller chain
    " (box_resolve -> ui5_msg_box_format's DELETE ... WHERE with no hit ->
    " here) arrives with a stale 4, which rendered "Table with N entries"
    " over an empty body. The symbol is declared fresh and assigned once
    ASSIGN val TO <tab>.
    IF <tab> IS NOT ASSIGNED.
      RETURN.
    ENDIF.

    LOOP AT <tab> ASSIGNING FIELD-SYMBOL(<row>).
      lv_no = lv_no + 1.
      IF lv_no > cv_data_max_rows.
        INSERT |<li><em>... { lines( <tab> ) - cv_data_max_rows } more entries</em></li>|
               INTO TABLE lt_item.
        EXIT.
      ENDIF.
      INSERT |<li>{ data_render( val   = <row>
                                 depth = depth + 1 ) }</li>| INTO TABLE lt_item.
    ENDLOOP.

    result = html_get_list( items   = lt_item
                            ordered = abap_true ).

  ENDMETHOD.

  METHOD data_render_struc.

    DATA lt_item TYPE string_table.
    " declared, not CONV string( ) - see error_get_attributes
    DATA lv_name TYPE string.

    FIELD-SYMBOLS <comp> TYPE any.

    TRY.
        DATA(lt_attri) = rtti_get_t_attri_by_any( val ).
      CATCH cx_root.
        " a structure RTTI cannot describe still has a value - the caller
        " keeps the headline, the details stay empty
        RETURN.
    ENDTRY.

    LOOP AT lt_attri REFERENCE INTO DATA(lr_attri).
      lv_name = lr_attri->name.
      ASSIGN COMPONENT lv_name OF STRUCTURE val TO <comp>.
      IF sy-subrc <> 0.
        CONTINUE.
      ENDIF.
      INSERT data_render_item( name  = lv_name
                               val   = <comp>
                               depth = depth ) INTO TABLE lt_item.
    ENDLOOP.

    result = html_get_list( lt_item ).

  ENDMETHOD.

  METHOD data_render_oref.

    DATA lo_obj  TYPE REF TO object.
    DATA lt_item TYPE string_table.
    " declared, not CONV string( ) - see error_get_attributes
    DATA lv_name TYPE string.

    FIELD-SYMBOLS <comp> TYPE any.

    TRY.
        lo_obj = val.
      CATCH cx_root.
        RETURN.
    ENDTRY.
    IF lo_obj IS NOT BOUND.
      RETURN.
    ENDIF.

    " an exception carries its own text, and that text is the whole story -
    " its attributes are the placeholders that are already substituted in it
    result = data_get_exc_text( lo_obj ).
    IF result IS NOT INITIAL.
      result = c_escape_html( result ).
      RETURN.
    ENDIF.

    TRY.
        DATA(lt_attri) = rtti_get_t_attri_by_oref( lo_obj ).
      CATCH cx_root.
        RETURN.
    ENDTRY.

    " the public state is what an object can show of itself; a constant is
    " the type's, not this instance's, and a class attribute is nobody's
    LOOP AT lt_attri REFERENCE INTO DATA(lr_attri)      "#EC CI_SORTSEQ
         WHERE visibility  = cv_objectdescr_public
           AND is_constant = abap_false
           AND is_class    = abap_false.
      lv_name = lr_attri->name.
      " UNASSIGN + IS ASSIGNED, not sy-subrc - the loop-carried case, see
      " error_get_attributes for why the difference matters here
      UNASSIGN <comp>.
      ASSIGN lo_obj->(lv_name) TO <comp>.
      IF <comp> IS NOT ASSIGNED.
        CONTINUE.
      ENDIF.
      INSERT data_render_item( name  = lv_name
                               val   = <comp>
                               depth = depth ) INTO TABLE lt_item.
    ENDLOOP.

    result = html_get_list( lt_item ).

  ENDMETHOD.

  METHOD data_render_dref.

    DATA lr_data TYPE REF TO data.

    FIELD-SYMBOLS <val> TYPE any.

    TRY.
        lr_data = val.
      CATCH cx_root.
        RETURN.
    ENDTRY.
    IF lr_data IS NOT BOUND.
      RETURN.
    ENDIF.

    " IS ASSIGNED, not sy-subrc - see data_render_tab and unassign_data
    ASSIGN lr_data->* TO <val>.
    IF <val> IS NOT ASSIGNED.
      RETURN.
    ENDIF.

    " a reference is no level of its own for the reader, but it is one for
    " the recursion: a structure that points at itself would otherwise
    " never reach the depth limit
    result = data_render( val   = <val>
                          depth = depth + 1 ).

  ENDMETHOD.

  METHOD data_render_item.

    DATA(lv_val) = data_render( val   = val
                                depth = depth + 1 ).

    result = |<li><strong>{ c_escape_html( name ) }</strong>: { lv_val }</li>|.

  ENDMETHOD.

  METHOD data_get_headline.

    FIELD-SYMBOLS <tab> TYPE ANY TABLE.

    CASE rtti_get_type_kind( val ).

      WHEN cl_abap_datadescr=>typekind_table.
        " guarded like data_render_tab, and for the same caller chain: a
        " table the ASSIGN cannot take leaves the symbol unassigned, and
        " lines( ) on it is a GETWA_NOT_ASSIGNED dump - the headline of a
        " message box is no reason to end a request. No headline then; the
        " box falls back the way it does for an undescribable structure
        ASSIGN val TO <tab>.
        IF <tab> IS NOT ASSIGNED.
          RETURN.
        ENDIF.
        DATA(lv_lines) = lines( <tab> ).
        IF lv_lines = 1.
          result = `Table with 1 entry`.
        ELSE.
          result = |Table with { lv_lines } entries|.
        ENDIF.

      WHEN cl_abap_datadescr=>typekind_struct1 OR cl_abap_datadescr=>typekind_struct2.
        TRY.
            DATA(lt_attri) = rtti_get_t_attri_by_any( val ).
            result = |Structure with { lines( lt_attri ) } fields|.
          CATCH cx_root.
            result = `Structure`.
        ENDTRY.

      WHEN cl_abap_datadescr=>typekind_oref.
        DATA lo_obj TYPE REF TO object.
        TRY.
            lo_obj = val.
            result = |Object { rtti_get_classname_by_ref( lo_obj ) }|.
          CATCH cx_root.
            result = `Object`.
        ENDTRY.

      WHEN OTHERS.
        result = `Data`.

    ENDCASE.

  ENDMETHOD.

  METHOD data_get_string.

    " the plain assignment is what turns an elementary value into its text
    " - the same trick get_comp_str( ) uses. A value the runtime refuses to
    " convert must not be the reason a box does not appear
    TRY.
        " a number through a string template: the assignment puts the sign
        " BEHIND it - -5 came out as `5-`, a packed -12.50 as `12.50-`
        IF rtti_check_typekind_number( rtti_get_type_kind( val ) ) = abap_true.
          result = |{ val }|.
        ELSE.
          result = val.
        ENDIF.
      CATCH cx_root ##NO_HANDLER.
    ENDTRY.

    " a number reaches a character target right-aligned in the length its
    " type needs (` 12` for an i on some runtimes), and a CHAR field brings
    " its padding along - neither is what the value says
    result = c_trim( result ).

  ENDMETHOD.

  METHOD data_get_exc_text.

    TRY.
        result = CAST cx_root( val )->get_text( ).
      CATCH cx_root ##NO_HANDLER.
        " not an exception, or one that cannot render itself
    ENDTRY.

  ENDMETHOD.

  METHOD html_get_list.

    IF items IS INITIAL.
      RETURN.
    ENDIF.

    IF ordered = abap_true.
      result = |<ol>{ concat_lines_of( items ) }</ol>|.
    ELSE.
      result = |<ul>{ concat_lines_of( items ) }</ul>|.
    ENDIF.

  ENDMETHOD.

  METHOD html_check.

    " a closing tag is the one shape a business text does not produce by
    " accident; the void elements are the ones that have none. Each name
    " ends at a tag boundary: a bare CS `<br` took `Betrag <Brutto> fehlt`
    " (and `<hrs>`, `<image_id>`) for markup, and the box then cut the
    " placeholder out of the text. Case ignored, so `</DIV>` and `<BR/>`
    " count as well
    result = xsdbool( find( val   = val
                            regex = `</[a-z]|<(br|hr|img)([\s/>]|$)`
                            case  = abap_false ) >= 0 ) ##REGEX_POSIX.

  ENDMETHOD.

  METHOD html_get_plain.

    " one pass over the text: every tag becomes a blank (so that
    " `<td>a</td><td>b</td>` does not read as `ab`), and an unclosed tag
    " takes the rest of the text with it. The loop this used to be re-sliced
    " the remainder once per tag - quadratic over a long body, in the path
    " that renders an HTML message for the box. A tag starts with a letter,
    " `/` or `!` after its `<` and holds no other `<`: a `<` of the text
    " (`1 < 2<br>3`) ran to the `>` of the next tag and took the text
    " between with it, and the cut below took everything after it
    result = val.
    result = replace( val   = result
                      regex = `<[a-zA-Z/!][^<>]*>`
                      with  = ` `
                      occ   = 0 ) ##REGEX_POSIX.
    DATA(lv_open) = find( val   = result
                          regex = `<[a-zA-Z/!][^>]*$` ) ##REGEX_POSIX.
    IF lv_open >= 0.
      result = |{ substring( val = result
                             len = lv_open ) } |.
    ENDIF.

    " the entities the stripped text would otherwise show as written
    result = replace( val = result sub = `&nbsp;` with = ` ` occ = 0 ).
    result = replace( val = result sub = `&lt;` with = `<` occ = 0 ).
    result = replace( val = result sub = `&gt;` with = `>` occ = 0 ).
    result = replace( val = result sub = `&amp;` with = `&` occ = 0 ).
    result = condense( result ).

    IF strlen( result ) > cv_data_max_text.
      result = |{ substring( val = result
                             len = cv_data_max_text ) }...|.
    ENDIF.

  ENDMETHOD.

  METHOD rtti_check_table_standard.

    DATA(lo_type) = rtti_describe_by_data_ref( val ).
    IF lo_type IS NOT BOUND.
      RETURN.
    ENDIF.
    TRY.
        IF lo_type->kind <> cl_abap_typedescr=>kind_table.
          RETURN.
        ENDIF.
        result = xsdbool( CAST cl_abap_tabledescr( lo_type )->table_kind = cl_abap_tabledescr=>tablekind_std ).
      CATCH cx_root ##NO_HANDLER.
    ENDTRY.

  ENDMETHOD.

  METHOD rtti_get_flat_components.

    DATA(lo_type) = rtti_describe_by_data_ref( val ).
    IF lo_type IS NOT BOUND.
      RETURN.
    ENDIF.
    TRY.
        IF lo_type->kind = cl_abap_typedescr=>kind_table.
          " a table of any kind: the row type is all that is asked here, and
          " a sorted or a hashed table has the same one. The answer was
          " empty for them until 2026-12, so a keyed table of thousands of
          " rows took the general road of its caller, or the caller asked
          " through a line of the table. What the answer does NOT say is
          " the table kind - a caller that types a field symbol for a
          " standard table asks rtti_check_table_standard
          lo_type = CAST cl_abap_tabledescr( lo_type )->get_table_line_type( ).
        ENDIF.
        IF lo_type->kind <> cl_abap_typedescr=>kind_struct.
          RETURN.
        ENDIF.
        " the included view, not get_components( ): an include arrives
        " there as ONE component (as_include) that no cell can be read
        " by, and a row type with an include - an append, a reuse
        " structure, a DDIC table's .INCLUDE - is what many bound tables
        " are made of. The view lists every field under the name
        " ASSIGN COMPONENT takes, suffix applied and nested includes
        " resolved, and it is the very call ajson's convert_struc makes -
        " so the names are ajson's on every release, by construction. A
        " NESTED structure stays one component of a structure kind and
        " ends the fast path below, as before
        DATA(lt_comp) = CAST cl_abap_structdescr( lo_type )->get_included_view( ).
        LOOP AT lt_comp REFERENCE INTO DATA(lr_comp).
          DATA(ls_flat) = VALUE ty_s_flat_comp( name = lr_comp->name ).
          IF lr_comp->type->kind <> cl_abap_typedescr=>kind_elem.
            CLEAR result.
            RETURN.
          ENDIF.
          ls_flat-json_kind = rtti_get_json_kind( lr_comp->type ).
          IF ls_flat-json_kind IS INITIAL.
            CLEAR result.
            RETURN.
          ENDIF.
          INSERT ls_flat INTO TABLE result.
        ENDLOOP.
      CATCH cx_root.
        CLEAR result.
    ENDTRY.

  ENDMETHOD.

  METHOD rtti_get_json_kind.

    " the same distinctions ajson's lcl_abap_to_json=>convert_value
    " makes, in the same order - a boolean by its type name first, so an
    " abap_bool (a CHAR 1) is not a string
    CASE val->absolute_name.
      WHEN `\TYPE-POOL=ABAP\TYPE=ABAP_BOOL` OR `\TYPE=ABAP_BOOLEAN` OR `\TYPE=XSDBOOLEAN`
          OR `\TYPE=FLAG` OR `\TYPE=XFELD`.
        result = `B`.
        RETURN.
      WHEN `\TYPE=TIMESTAMP`.
        result = `U`.
        RETURN.
      WHEN `\TYPE=TIMESTAMPL`.
        result = `L`.
        RETURN.
    ENDCASE.
    CASE val->type_kind.
      WHEN cl_abap_typedescr=>typekind_char OR cl_abap_typedescr=>typekind_num
          OR cl_abap_typedescr=>typekind_string OR cl_abap_typedescr=>typekind_hex
          OR cl_abap_typedescr=>typekind_xstring.
        result = `S`.
      WHEN cl_abap_typedescr=>typekind_date.
        result = `D`.
      WHEN cl_abap_typedescr=>typekind_time.
        result = `T`.
      WHEN cl_abap_typedescr=>typekind_int OR cl_abap_typedescr=>typekind_int1
          OR cl_abap_typedescr=>typekind_int2 OR cl_abap_typedescr=>typekind_float
          OR cl_abap_typedescr=>typekind_packed OR cl_abap_typedescr=>typekind_decfloat16
          OR cl_abap_typedescr=>typekind_decfloat34 OR `8`.
        " `8`: typekind_int8, a constant lower releases do not have
        result = COND #( WHEN rtti_check_wide_number( val ) = abap_true THEN `P` ELSE `N` ).
    ENDCASE.

  ENDMETHOD.


  METHOD rtti_check_wide_number.

    CASE val->type_kind.
      WHEN cl_abap_typedescr=>typekind_packed.
        " 2n - 1 digits in n bytes: 8 bytes hold 15, 9 bytes 17. A
        " timestamp is wide by length and travels as ISO text - by name, as
        " ajson tells it apart
        result = xsdbool( val->length > 8
                          AND val->absolute_name <> `\TYPE=TIMESTAMPL` ).
      WHEN cl_abap_typedescr=>typekind_decfloat16 OR cl_abap_typedescr=>typekind_decfloat34 OR `8`.
        " `8`: typekind_int8, a constant lower releases do not have
        result = abap_true.
    ENDCASE.

  ENDMETHOD.


  " ========== String Extras ==========

  METHOD c_pad_left.
    result = val.
    DATA(lv_missing) = len - strlen( result ).
    IF lv_missing <= 0.
      RETURN.
    ENDIF.
    " pad is TYPE c - space value would be trimmed by && (same as c_pad_right fix)
    DATA(lv_pad) = COND string( WHEN pad IS INITIAL THEN ` ` ELSE CONV #( pad ) ).
    " exactly the missing characters, also for a pad of several characters
    result = substring( val = repeat( val = lv_pad
                                      occ = lv_missing )
                        len = lv_missing ) && result.
  ENDMETHOD.

  METHOD c_pad_right.
    result = val.
    DATA(lv_missing) = len - strlen( result ).
    IF lv_missing <= 0.
      RETURN.
    ENDIF.
    " pad is TYPE c - a space value IS INITIAL in ABAP and CONV string trims it.
    " Preserve the space explicitly via COND.
    DATA(lv_pad) = COND string( WHEN pad IS INITIAL THEN ` ` ELSE CONV #( pad ) ).
    " exactly the missing characters, also for a pad of several characters
    result = result && substring( val = repeat( val = lv_pad
                                                occ = lv_missing )
                                  len = lv_missing ).
  ENDMETHOD.

  METHOD c_truncate.

    result = val.
    IF strlen( result ) <= max.
      RETURN.
    ENDIF.
    DATA(lv_ellipsis_len) = strlen( ellipsis ).
    IF max > lv_ellipsis_len.
      result = substring( val = result
                          len = max - lv_ellipsis_len ) && ellipsis.
    ELSEIF max > 0.
      result = substring( val = result
                          len = max ).
    ELSE.
      CLEAR result.
    ENDIF.

  ENDMETHOD.


  " ========== Number Formatting ==========

  METHOD conv_number_to_string.

    DATA lv_str TYPE string.

    " the decimal separator is put in last, so a dot as thousands separator
    " (`1.234,5`) is never mistaken for it
    DATA(lv_sep_decimal) = COND string( WHEN sep_decimal IS INITIAL THEN `.`
                                        ELSE sep_decimal ).

    IF decimals >= 0.
      " rounded to the decimals asked for - cutting the digits off turned
      " 1.999 into 1.99
      DATA(lv_fmt) = |{ num_round( val      = CONV decfloat34( val )
                                   decimals = decimals ) }|.
      DATA(lv_dot_pos) = find( val = lv_fmt sub = `.` ).
      IF lv_dot_pos < 0.
        lv_str = lv_fmt.
        IF decimals > 0.
          lv_str = lv_str && `.` && repeat( val = `0` occ = decimals ).
        ENDIF.
      ELSE.
        DATA(lv_int_part) = lv_fmt(lv_dot_pos).
        DATA(lv_dec_part) = substring( val = lv_fmt off = lv_dot_pos + 1 ).
        IF strlen( lv_dec_part ) > decimals.
          lv_dec_part = lv_dec_part(decimals).
        ELSEIF strlen( lv_dec_part ) < decimals.
          lv_dec_part = lv_dec_part && repeat( val = `0` occ = decimals - strlen( lv_dec_part ) ).
        ENDIF.
        lv_str = COND #( WHEN decimals > 0 THEN lv_int_part && `.` && lv_dec_part
                                           ELSE lv_int_part ).
      ENDIF.
    ELSE.
      lv_str = |{ val }|.
    ENDIF.

    IF sep_thousands IS NOT INITIAL.
      DATA(lv_dot) = find( val = lv_str sub = `.` ).
      DATA(lv_integer) = COND string( WHEN lv_dot >= 0 THEN lv_str(lv_dot)
                                                       ELSE lv_str ).
      DATA(lv_decimal) = COND string( WHEN lv_dot >= 0 THEN lv_sep_decimal && substring( val = lv_str
                                                                                          off = lv_dot + 1 ) ).
      DATA(lv_negative) = ``.
      IF strlen( lv_integer ) > 0 AND lv_integer(1) = `-`.
        lv_negative = `-`.
        lv_integer = substring( val = lv_integer off = 1 ).
      ENDIF.
      DATA(lv_result) = ``.
      DATA(lv_count) = 0.
      DATA(lv_i) = strlen( lv_integer ) - 1.
      WHILE lv_i >= 0.
        IF lv_count > 0 AND lv_count MOD 3 = 0.
          lv_result = sep_thousands && lv_result.
        ENDIF.
        lv_result = lv_integer+lv_i(1) && lv_result.
        lv_count = lv_count + 1.
        lv_i = lv_i - 1.
      ENDWHILE.
      lv_str = lv_negative && lv_result && lv_decimal.
    ELSEIF lv_sep_decimal <> `.`.
      lv_str = replace( val  = lv_str
                        sub  = `.`
                        with = lv_sep_decimal ).
    ENDIF.

    result = lv_str.

  ENDMETHOD.

  METHOD conv_string_to_number.

    DATA(lv_val) = c_trim( CONV string( val ) ).

    " Which separator is the decimal one:
    " - both a dot and a comma occur: the one that occurs LAST
    "   (`1.234,56` and `1,234.56` are both 1234.56)
    " - only one kind, more than once: thousands separators, no decimals
    "   (`1.234.567`, `1,000,000`)
    " - only one kind, once: the decimal separator (`3,14`, `3.14`). So
    "   `1,000` is 1 (European convention) - a single separator cannot be
    "   told apart from a thousands separator, the decimal reading wins
    " Every other separator is a thousands separator and is skipped.
    DATA lv_dot_count   TYPE i.
    DATA lv_comma_count TYPE i.
    DATA lv_decimal     TYPE string.
    DATA(lv_i) = 0.
    DATA(lv_len) = strlen( lv_val ).
    DATA(lv_last) = lv_len - 1.
    WHILE lv_i < lv_len.
      CASE lv_val+lv_i(1).
        WHEN `.`.
          lv_dot_count = lv_dot_count + 1.
          lv_decimal = `.`.
        WHEN `,`.
          lv_comma_count = lv_comma_count + 1.
          lv_decimal = `,`.
      ENDCASE.
      lv_i = lv_i + 1.
    ENDWHILE.
    " lv_decimal holds the last separator - right when both kinds occur
    IF ( lv_dot_count = 0 OR lv_comma_count = 0 ) AND ( lv_dot_count > 1 OR lv_comma_count > 1 ).
      CLEAR lv_decimal.
    ENDIF.

    " Normalize: keep only digits, minus, and the decimal separator as `.`
    DATA(lv_clean) = ``.
    lv_i = 0.
    WHILE lv_i < lv_len.
      DATA(lv_c) = lv_val+lv_i(1).
      IF lv_c >= `0` AND lv_c <= `9`.
        lv_clean = lv_clean && lv_c.
      ELSEIF lv_c = `-` AND lv_i = 0.
        lv_clean = lv_clean && lv_c.
      ELSEIF lv_c = `-` AND lv_i = lv_last AND lv_val(1) <> `-`.
        " the sign behind the number, as a MOVE and WRITE put it
        lv_clean = `-` && lv_clean.
      ELSEIF lv_c = lv_decimal.
        lv_clean = lv_clean && `.`.
      ENDIF.
      " any other separator is a thousands separator - skipped
      lv_i = lv_i + 1.
    ENDWHILE.

    " Validate the normalized value explicitly: it needs at least one
    " digit and at most one decimal point (`1,234.5.6` keeps two). Return 0
    " for invalid input - the JS transpiler converts such strings leniently
    " instead of raising
    DATA(lv_point_count) = count( val = lv_clean
                                  sub = `.` ).
    IF lv_point_count > 1 OR lv_clean NA `0123456789`.
      result = 0.
      RETURN.
    ENDIF.

    TRY.
        result = lv_clean.
      CATCH cx_root.
        result = 0.
    ENDTRY.

  ENDMETHOD.

  " ========== i18n / Text Resolution ==========

  " ========== Itab Extras ==========


  " ========== Validation Helpers ==========


  METHOD check_is_date_valid.
    DATA lv_date  TYPE d.
    DATA lv_str   TYPE string.
    DATA lv_year  TYPE i.
    DATA lv_month TYPE i.
    DATA lv_day   TYPE i.
    DATA lv_max   TYPE i.
    DATA lv_fmt   TYPE string.

    " digits written in one run are the date and nothing else: one digit
    " more than the format has letters (`202403151` for YYYYMMDD) is no
    " date. conv_string_to_date reads the first eight and drops the rest,
    " as it does with a time behind a date
    lv_str = condense( CONV string( val ) ).
    IF lv_str IS NOT INITIAL AND lv_str CO `0123456789`.
      lv_fmt = format.
      lv_max = count( val = lv_fmt
                      sub = `Y` )
             + count( val = lv_fmt
                      sub = `M` )
             + count( val = lv_fmt
                      sub = `D` ).
      IF strlen( lv_str ) > lv_max.
        RETURN.
      ENDIF.
    ENDIF.

    TRY.
        lv_date = conv_string_to_date( val    = val
                                       format = format ).
      CATCH cx_root.
        RETURN.
    ENDTRY.

    " a date field takes any eight characters - `20240230` is as welcome as
    " `20240229`, nothing checks the calendar on assignment. So the month
    " and the day are checked here
    lv_str = lv_date.
    IF strlen( lv_str ) <> 8 OR lv_str CN `0123456789`.
      RETURN.
    ENDIF.
    lv_year  = lv_str(4).
    lv_month = lv_str+4(2).
    lv_day   = lv_str+6(2).
    IF lv_year < 1 OR lv_month < 1 OR lv_month > 12 OR lv_day < 1.
      RETURN.
    ENDIF.

    CASE lv_month.
      WHEN 4 OR 6 OR 9 OR 11.
        lv_max = 30.
      WHEN 2.
        IF ( lv_year MOD 4 = 0 AND lv_year MOD 100 <> 0 ) OR lv_year MOD 400 = 0.
          lv_max = 29.
        ELSE.
          lv_max = 28.
        ENDIF.
      WHEN OTHERS.
        lv_max = 31.
    ENDCASE.

    result = xsdbool( lv_day <= lv_max ).
  ENDMETHOD.


  " ========== Deep Comparison ==========


  " ========== Stopwatch ==========


  " ========== Authorization Check ==========

  " ========== Enum/Domain Helpers ==========


  " ========== Deep Field Access ==========


  " ========== BAL Extensions ==========

  " ========== Transport Extensions ==========

  " ========== Lock Extensions ==========

  " ========== Number Range ==========

  " ========== Change Documents ==========

  " ========== Background Job ==========

  " ========== Email ==========

  METHOD context_get_user_tech.

    TRY.

        DATA(lv_result) = VALUE string( ).
        DATA(lv_class) = `CL_ABAP_CONTEXT_INFO`.

        IF check_abap_cloud( ).
          CALL METHOD (lv_class)=>(`GET_USER_TECHNICAL_NAME`)
            RECEIVING
              rv_technical_name = lv_result.
        ELSE.
          " the technical name, as the cloud branch answers it - this branch
          " asked for the business partner id, which is another value and
          " needs a class that older releases do not have
          lv_result = sy-uname.
        ENDIF.

        result = lv_result.

      CATCH cx_root INTO DATA(x).
        RAISE EXCEPTION TYPE zabaputil_cx_util_util_error
          EXPORTING
            previous = x.
    ENDTRY.

  ENDMETHOD.

  METHOD check_abap_cloud.

    IF gv_check_cloud_cached = abap_true.
      result = gv_check_cloud.
      RETURN.
    ENDIF.

    TRY.
        cl_abap_typedescr=>describe_by_name( `T100` ).
        gv_check_cloud = abap_false.
      CATCH cx_root.
        gv_check_cloud = abap_true.
    ENDTRY.
    gv_check_cloud_cached = abap_true.
    result = gv_check_cloud.

  ENDMETHOD.

  METHOD sy_get.

    result-datum = sy-datum.
    result-uzeit = sy-uzeit.
    result-uname = sy-uname.
    result-sysid = sy-sysid.
    result-saprl = sy-saprl.

  ENDMETHOD.

  METHOD rtti_get_t_fixvalues.

    TYPES:
      BEGIN OF fixvalue,
        low        TYPE c LENGTH 10,
        high       TYPE c LENGTH 10,
        option     TYPE c LENGTH 2,
        ddlanguage TYPE c LENGTH 1,
        ddtext     TYPE c LENGTH 60,
      END OF fixvalue.
    TYPES fixvalues TYPE STANDARD TABLE OF fixvalue WITH DEFAULT KEY.
    DATA lt_values TYPE fixvalues.

    DATA lv_langu  TYPE c LENGTH 1.
    DATA temp1     LIKE LINE OF lt_values.
    DATA lr_fix    LIKE REF TO temp1.
    DATA temp2     TYPE ty_s_fix_val.

    lv_langu = ` `.
    lv_langu = langu.

    CALL METHOD elemdescr->(`GET_DDIC_FIXED_VALUES`)
      EXPORTING
        p_langu        = lv_langu
      RECEIVING
        p_fixed_values = lt_values
      EXCEPTIONS
        not_found      = 1
        no_ddic_type   = 2
        OTHERS         = 3.

    LOOP AT lt_values REFERENCE INTO lr_fix.

      CLEAR temp2.
      temp2-low   = lr_fix->low.
      temp2-high  = lr_fix->high.
      temp2-descr = lr_fix->ddtext.
      INSERT temp2
             INTO TABLE result.

    ENDLOOP.

  ENDMETHOD.

  METHOD conv_decode_x_base64.
    DATA lv_web_http_name TYPE c LENGTH 19.
    DATA classname        TYPE c LENGTH 15.

    " the line breaks and blanks of a wrapped encoding are no characters of it
    DATA(lv_val) = replace( val  = replace( val  = replace( val  = val
                                                             sub  = |\n|
                                                             with = ``
                                                             occ  = 0 )
                                             sub  = |\r|
                                             with = ``
                                             occ  = 0 )
                            sub  = ` `
                            with = ``
                            occ  = 0 ).

    TRY.

        lv_web_http_name = `CL_WEB_HTTP_UTILITY`.
        CALL METHOD (lv_web_http_name)=>(`DECODE_X_BASE64`)
          EXPORTING
            encoded = lv_val
          RECEIVING
            decoded = result.
        RETURN.

      CATCH cx_root ##NO_HANDLER.
        " not there - the classic class below
    ENDTRY.

    TRY.

        classname = `CL_HTTP_UTILITY`.
        CALL METHOD (classname)=>(`DECODE_X_BASE64`)
          EXPORTING
            encoded = lv_val
          RECEIVING
            decoded = result.
        RETURN.
      CATCH cx_root ##NO_HANDLER.
        " neither (the transpiled runtime) - plain ABAP below
    ENDTRY.

    result = conv_decode_x_base64_abap( lv_val ).

  ENDMETHOD.

  METHOD conv_encode_x_base64.
    DATA lv_web_http_name TYPE c LENGTH 19.
    DATA classname        TYPE c LENGTH 15.

    TRY.

        lv_web_http_name = `CL_WEB_HTTP_UTILITY`.
        CALL METHOD (lv_web_http_name)=>(`ENCODE_X_BASE64`)
          EXPORTING
            unencoded = val
          RECEIVING
            encoded   = result.
        RETURN.

      CATCH cx_root ##NO_HANDLER.
        " not there - the classic class below
    ENDTRY.

    TRY.

        classname = `CL_HTTP_UTILITY`.
        CALL METHOD (classname)=>(`ENCODE_X_BASE64`)
          EXPORTING
            unencoded = val
          RECEIVING
            encoded   = result.
        RETURN.
      CATCH cx_root ##NO_HANDLER.
        " neither (the transpiled runtime) - plain ABAP below
    ENDTRY.

    result = conv_encode_x_base64_abap( val ).

  ENDMETHOD.

  METHOD conv_get_string_by_xstring.

    DATA lv_invalid TYPE abap_bool.

    " UTF-8 through the code-page method: one implementation of the two
    " conversion APIs and their fallback, not two
    conv_get_string_by_xstring_cp( EXPORTING val      = val
                                             codepage = `UTF-8`
                                             encoding = `UTF-8`
                                   IMPORTING result   = result
                                             invalid  = lv_invalid ).
    IF lv_invalid = abap_true.
      RAISE EXCEPTION TYPE zabaputil_cx_util_util_error
        EXPORTING
          val = `INVALID_UTF8 - the bytes are no valid UTF-8`.
    ENDIF.

  ENDMETHOD.


  METHOD conv_get_xstring_by_string.

    DATA conv           TYPE REF TO object.
    DATA conv_codepage  TYPE c LENGTH 21.
    DATA conv_out_class TYPE c LENGTH 19.
    DATA lx_first       TYPE REF TO cx_root.

    TRY.

        conv_codepage = `CL_ABAP_CONV_CODEPAGE`.
        CALL METHOD (conv_codepage)=>create_out
          RECEIVING
            instance = conv.

        CALL METHOD conv->(`IF_ABAP_CONV_OUT~CONVERT`)
          EXPORTING
            source = val
          RECEIVING
            result = result.
        RETURN.

      CATCH cx_root INTO lx_first ##NO_HANDLER.
        " deliberate, same as conv_get_string_by_xstring: the capture is the
        " handling, the fall-through is the point
    ENDTRY.

    " Guarded for the same reason as its counterpart above: an unguarded
    " fallback let a raw dynamic-call exception out of a utility method.
    TRY.

        conv_out_class = `CL_ABAP_CONV_OUT_CE`.
        CALL METHOD (conv_out_class)=>create
          EXPORTING
            encoding = `UTF-8`
          RECEIVING
            conv     = conv.

        CALL METHOD conv->(`CONVERT`)
          EXPORTING
            data   = val
          IMPORTING
            buffer = result.

      CATCH cx_root.
        RAISE EXCEPTION TYPE zabaputil_cx_util_util_error
          EXPORTING
            val      = |UNSUPPORTED_CODEPAGE_API - neither CL_ABAP_CONV_CODEPAGE | &&
                       |nor CL_ABAP_CONV_OUT_CE could convert here|
            previous = lx_first.
    ENDTRY.

  ENDMETHOD.

  METHOD rtti_get_classes_impl_intf.

    IF check_abap_cloud( ).
      result = rtti_get_classes_intf_cloud( val ).
    ELSE.
      result = rtti_get_classes_intf_std( val ).
    ENDIF.

  ENDMETHOD.

  METHOD rtti_get_class_impl_intf.

    result = rtti_get_class_single( t_class = rtti_get_classes_impl_intf( val )
                                    intf    = val ).

  ENDMETHOD.

  METHOD rtti_get_class_single.

    DATA lt_name TYPE string_table.

    LOOP AT t_class INTO DATA(ls_class) WHERE classname IS NOT INITIAL.
      DATA(lv_name) = to_upper( ls_class-classname ).
      INSERT lv_name INTO TABLE lt_name.
    ENDLOOP.
    SORT lt_name BY table_line.
    DELETE ADJACENT DUPLICATES FROM lt_name.

    CASE lines( lt_name ).
      WHEN 0.
        RETURN.
      WHEN 1.
        result = lt_name[ 1 ].
      WHEN OTHERS.
        RAISE EXCEPTION TYPE zabaputil_cx_util_util_error
          EXPORTING
            val = |More than one class implements { intf }: { concat_lines_of( table = lt_name
                                                                               sep   = `, ` ) }|.
    ENDCASE.

  ENDMETHOD.

  METHOD rtti_create_by_intf.

    DATA(lv_class) = rtti_get_class_impl_intf( val ).
    IF lv_class IS INITIAL.
      RETURN.
    ENDIF.
    result = rtti_create_impl_intf( class = lv_class
                                    intf  = val ).

  ENDMETHOD.

  METHOD rtti_create_impl_intf.

    DATA(lv_class) = to_upper( c_trim( CONV string( class ) ) ).

    " asked before the class is loaded: a class that does not implement the
    " interface is never instantiated
    IF rtti_check_class_impl_intf( class = lv_class
                                   intf  = intf ) = abap_false.
      RAISE EXCEPTION TYPE zabaputil_cx_util_util_error
        EXPORTING
          val = |Class { lv_class } does not implement { intf }|.
    ENDIF.

    TRY.
        CREATE OBJECT result TYPE (lv_class).
      CATCH cx_root INTO DATA(lx_error).
        RAISE EXCEPTION TYPE zabaputil_cx_util_util_error
          EXPORTING
            val      = |Class { lv_class } cannot be instantiated: { lx_error->get_text( ) }|
            previous = lx_error.
    ENDTRY.

  ENDMETHOD.

  METHOD rtti_get_classes_intf_cloud.

    DATA obj TYPE REF TO object.
    FIELD-SYMBOLS <any> TYPE any.
    DATA lt_implementation_names TYPE string_table.
    DATA BEGIN OF ls_clskey.
    DATA clsname TYPE c LENGTH 30.
    DATA END OF ls_clskey.
    DATA xco_cp_abap         TYPE c LENGTH 11.
    DATA implementation_name LIKE LINE OF lt_implementation_names.
    DATA ls_class            LIKE LINE OF result.

    ls_clskey-clsname = val.

    xco_cp_abap = `XCO_CP_ABAP`.
    " what XCO raises leaves as the exception of this catalog - and not as
    " an empty list, which the caller reads as "nobody implements it"
    TRY.
        CALL METHOD (xco_cp_abap)=>interface
          EXPORTING
            iv_name      = ls_clskey-clsname
          RECEIVING
            ro_interface = obj.
      CATCH cx_root INTO DATA(lx_error).
        RAISE EXCEPTION TYPE zabaputil_cx_util_util_error
          EXPORTING
            val      = |RTTI_GET_CLASSES_IMPL_INTF: { val } cannot be read|
            previous = lx_error.
    ENDTRY.

    " an XCO object without the attribute knows no implementations: the
    " answer is the empty list the on-prem twin gives for an interface
    " nobody implements - not a kernel exception raised by hand
    " UNASSIGN + IS ASSIGNED, not sy-subrc - see unassign_data (#1937). The
    " SECOND hop is the one that bites: the symbol still holds the first
    " attribute when its ASSIGN fails, so a stale 0 would hand the WRONG
    " object to the GET_NAMES call below - and the caller reads the empty or
    " failed answer as "no user exit configured anywhere", the #2564 damage
    " picture, with nothing to point at
    UNASSIGN <any>.
    ASSIGN obj->(`IF_XCO_AO_INTERFACE~IMPLEMENTATIONS`) TO <any>.
    IF <any> IS NOT ASSIGNED.
      RETURN.
    ENDIF.
    obj = <any>.

    UNASSIGN <any>.
    ASSIGN obj->(`IF_XCO_INTF_IMPLEMENTATIONS_FC~ALL`) TO <any>.
    IF <any> IS NOT ASSIGNED.
      RETURN.
    ENDIF.
    obj = <any>.

    TRY.
        CALL METHOD obj->(`IF_XCO_INTF_IMPLEMENTATIONS~GET_NAMES`)
          RECEIVING
            rt_names = lt_implementation_names.
      CATCH cx_root INTO lx_error.
        RAISE EXCEPTION TYPE zabaputil_cx_util_util_error
          EXPORTING
            val      = |RTTI_GET_CLASSES_IMPL_INTF: { val } cannot be read|
            previous = lx_error.
    ENDTRY.

    LOOP AT lt_implementation_names INTO implementation_name.

      CLEAR ls_class.
      ls_class-classname = implementation_name.
      INSERT ls_class INTO TABLE result.
    ENDLOOP.

  ENDMETHOD.

  METHOD rtti_get_classes_intf_std.

    TYPES BEGIN OF ty_s_impl.
    TYPES clsname    TYPE c LENGTH 30.
    TYPES refclsname TYPE c LENGTH 30.
    TYPES END OF ty_s_impl.
    " DEFAULT KEY on purpose: this table is passed to the classic function
    " module SEO_INTERFACE_IMPLEM_GET_ALL (impkeys), whose formal parameter is
    " a STANDARD TABLE WITH DEFAULT KEY. WITH EMPTY KEY makes the table type
    " incompatible, so the CALL FUNCTION fails and no implementers are returned
    " (silently breaking user-exit discovery). Never change this key type.
    DATA lt_impl TYPE STANDARD TABLE OF ty_s_impl WITH DEFAULT KEY.
    "#EC DEFAULT_KEY
    TYPES BEGIN OF ty_s_key.
    TYPES intkey TYPE c LENGTH 30.
    TYPES END OF ty_s_key.
    DATA ls_key   TYPE ty_s_key.
    DATA lr_impl  TYPE REF TO ty_s_impl.
    DATA ls_class TYPE ty_s_class_descr.
    DATA lv_fm    TYPE string.
    DATA lv_subrc TYPE i.

    ls_key-intkey = val.

    " a lookup that fails leaves as the exception of this catalog, as on
    " ABAP Cloud (rtti_get_classes_intf_cloud) - not as an empty list, which
    " the caller reads as "nobody implements it": the user exit lookup of
    " abap2UI5 then calls no exit, and nothing says why. NOT_EXISTING is
    " the one answer that is no failure - an interface the repository does
    " not know has no classes. A runtime without the function module
    " (CX_SY_DYN_CALL_ILLEGAL_FUNC) is a lookup that failed
    lv_fm = `SEO_INTERFACE_IMPLEM_GET_ALL`.
    TRY.
        CALL FUNCTION lv_fm
          EXPORTING
            intkey        = ls_key
          IMPORTING
            impkeys       = lt_impl
          EXCEPTIONS
            not_existing  = 1
            error_message = 2
            OTHERS        = 3.
        lv_subrc = sy-subrc.
      CATCH cx_root INTO DATA(lx_error).
        RAISE EXCEPTION TYPE zabaputil_cx_util_util_error
          EXPORTING
            val      = |RTTI_GET_CLASSES_IMPL_INTF: { val } cannot be read|
            previous = lx_error.
    ENDTRY.
    IF lv_subrc = 1.
      RETURN.
    ENDIF.
    IF lv_subrc <> 0.
      RAISE EXCEPTION TYPE zabaputil_cx_util_util_error
        EXPORTING
          val = |RTTI_GET_CLASSES_IMPL_INTF: { val } cannot be read (SEO_INTERFACE_IMPLEM_GET_ALL, sy-subrc { lv_subrc })|.
    ENDIF.

    LOOP AT lt_impl REFERENCE INTO lr_impl.
      CLEAR ls_class.
      ls_class-classname = lr_impl->clsname.
      INSERT ls_class INTO TABLE result.
    ENDLOOP.

  ENDMETHOD.


  METHOD rtti_get_data_element_texts.

    DATA data_element_name TYPE string.
    DATA lv_do_fallback    TYPE abap_bool.

    data_element_name = val.

    TRY.
        rtti_get_dtel_texts_by_ddic( EXPORTING name        = data_element_name
                                     IMPORTING texts       = result
                                               do_fallback = lv_do_fallback ).
      CATCH cx_root.
        rtti_get_dtel_texts_by_xco( EXPORTING name        = data_element_name
                                    IMPORTING texts       = result
                                              do_fallback = lv_do_fallback ).
    ENDTRY.

    IF lv_do_fallback = abap_true AND result IS INITIAL.
      result-header = val.
      result-long = val.
      result-medium = val.
      result-short = val.
    ENDIF.

  ENDMETHOD.

  METHOD rtti_get_dtel_texts_by_ddic.

    DATA ddic_ref TYPE REF TO data.
    DATA: BEGIN OF ddic,
            reptext   TYPE string,
            scrtext_s TYPE string,
            scrtext_m TYPE string,
            scrtext_l TYPE string,
          END OF ddic.
    DATA struct_descr TYPE REF TO cl_abap_structdescr.
    FIELD-SYMBOLS <ddic> TYPE data.
    DATA lo_typedescr TYPE REF TO cl_abap_typedescr.

    CLEAR texts.
    do_fallback = abap_false.

    cl_abap_typedescr=>describe_by_name( `T100` ).

    struct_descr ?= cl_abap_structdescr=>describe_by_name( `DFIES` ).

    CREATE DATA ddic_ref TYPE HANDLE struct_descr.

    " IS ASSIGNED, not sy-subrc, and a RETURN rather than an ASSERT: the
    " symbol is the unassign_data shape (#1937), and an ASSERTION_FAILED
    " here is a short dump the caller's own TRY cannot take - so the XCO
    " fallback it exists for would never run. The two branches below answer
    " a failure the same way
    ASSIGN ddic_ref->* TO <ddic>.
    IF <ddic> IS NOT ASSIGNED.
      RETURN.
    ENDIF.

    cl_abap_elemdescr=>describe_by_name( EXPORTING  p_name     = name
                                         RECEIVING p_descr_ref = lo_typedescr
                                         EXCEPTIONS OTHERS     = 1 ).
    IF sy-subrc <> 0.
      RETURN.
    ENDIF.

    CALL METHOD lo_typedescr->(`GET_DDIC_FIELD`)
      RECEIVING
        p_flddescr   = <ddic>
      EXCEPTIONS
        not_found    = 1
        no_ddic_type = 2
        OTHERS       = 3.
    IF sy-subrc <> 0.
      RETURN.
    ENDIF.

    MOVE-CORRESPONDING <ddic> TO ddic.
    texts-header = ddic-reptext.
    texts-short  = ddic-scrtext_s.
    texts-medium = ddic-scrtext_m.
    texts-long   = ddic-scrtext_l.
    do_fallback  = abap_true.

  ENDMETHOD.

  METHOD rtti_get_dtel_texts_by_xco.

    DATA data_element TYPE REF TO object.
    DATA content      TYPE REF TO object.
    DATA exists       TYPE abap_bool.
    DATA lv_xco_cp_abap_dictionary TYPE string.
    " A dynamic call checks its actual parameters against the formal ones at
    " runtime and converts nothing, so both sides are typed exactly as XCO
    " declares them. The name is sxco_ad_object_name (CHAR30), passed by
    " reference - a string there raised CX_SY_DYN_CALL_ILLEGAL_TYPE. Each
    " label is if_xco_dtel_content=>ts_field_label, a text (CHAR60) and its
    " length (NUMC2) - received into a string, every one raised the same.
    " Both ended in the CATCH below, so on ABAP Cloud every data element came
    " back with empty texts (or its own name, as the caller's fallback). The
    " shapes are written out because the XCO types exist on cloud only
    DATA lv_name TYPE c LENGTH 30.
    DATA: BEGIN OF ls_label,
            text   TYPE c LENGTH 60,
            length TYPE n LENGTH 2,
          END OF ls_label.

    CLEAR texts.
    do_fallback = abap_false.

    TRY.
        lv_name = name.
        lv_xco_cp_abap_dictionary = `XCO_CP_ABAP_DICTIONARY`.
        CALL METHOD (lv_xco_cp_abap_dictionary)=>(`DATA_ELEMENT`)
          EXPORTING
            iv_name         = lv_name
          RECEIVING
            ro_data_element = data_element.

        CALL METHOD data_element->(`IF_XCO_AD_DATA_ELEMENT~EXISTS`)
          RECEIVING
            rv_exists = exists.

        IF exists = abap_false.
          RETURN.
        ENDIF.

        CALL METHOD data_element->(`IF_XCO_AD_DATA_ELEMENT~CONTENT`)
          RECEIVING
            ro_content = content.

        CALL METHOD content->(`IF_XCO_DTEL_CONTENT~GET_HEADING_FIELD_LABEL`)
          RECEIVING
            rs_heading_field_label = ls_label.
        texts-header = ls_label-text.

        CALL METHOD content->(`IF_XCO_DTEL_CONTENT~GET_SHORT_FIELD_LABEL`)
          RECEIVING
            rs_short_field_label = ls_label.
        texts-short = ls_label-text.

        CALL METHOD content->(`IF_XCO_DTEL_CONTENT~GET_MEDIUM_FIELD_LABEL`)
          RECEIVING
            rs_medium_field_label = ls_label.
        texts-medium = ls_label-text.

        CALL METHOD content->(`IF_XCO_DTEL_CONTENT~GET_LONG_FIELD_LABEL`)
          RECEIVING
            rs_long_field_label = ls_label.
        texts-long = ls_label-text.

        do_fallback = abap_true.

      CATCH cx_root.
        do_fallback = abap_true.
    ENDTRY.

  ENDMETHOD.


  METHOD uuid_get_c32.
    DATA lv_uuid      TYPE c LENGTH 32.
    DATA lv_classname TYPE string.
    DATA lv_fm        TYPE string.

    TRY.

        TRY.

            lv_classname = `CL_SYSTEM_UUID`.
            CALL METHOD (lv_classname)=>if_system_uuid_static~create_uuid_c32
              RECEIVING
                uuid = lv_uuid.

          CATCH cx_root.

            lv_fm = `GUID_CREATE`.
            " error_message: a message the module sends would otherwise end
            " the request, which no CATCH reaches
            CALL FUNCTION lv_fm
              IMPORTING
                ev_guid_32    = lv_uuid
              EXCEPTIONS
                error_message = 1
                OTHERS        = 2.
            IF sy-subrc <> 0.
              RAISE EXCEPTION TYPE zabaputil_cx_util_util_error
                EXPORTING
                  val = `GUID_CREATE_FAILED`.
            ENDIF.

        ENDTRY.

        result = lv_uuid.

      CATCH cx_root INTO DATA(lx_uuid).
        " both UUID mechanisms failed - raise the framework exception so the
        " consumer's single top-level catch can turn it into a handled error.
        " ASSERT would raise the uncatchable ASSERTION_FAILED and bypass that
        " catch (short dump instead of a handled error response).
        " zabaputil_cx_util_util_error reads a uuid when it renders its full report,
        " so a renderer running while the raise below is on its way would
        " re-enter this method. gv_uuid_failed makes that nested call return an
        " empty UUID instead of raising again.
        IF gv_uuid_failed = abap_true.
          RETURN.
        ENDIF.
        gv_uuid_failed = abap_true.
        TRY.
            RAISE EXCEPTION TYPE zabaputil_cx_util_util_error
              EXPORTING
                val = lx_uuid.
          CLEANUP.
            CLEAR gv_uuid_failed.
        ENDTRY.
    ENDTRY.
  ENDMETHOD.


  METHOD context_get_sy.

    result = CORRESPONDING #( sy ).

  ENDMETHOD.


  METHOD msg_get_texts.

    DATA(lt_msg) = msg_get_t( val  = val
                              val2 = val2 ).
    LOOP AT lt_msg INTO DATA(ls_msg) WHERE text IS NOT INITIAL.
      INSERT ls_msg-text INTO TABLE result.
    ENDLOOP.

  ENDMETHOD.

  METHOD msg_get_type_rank.

    CASE to_upper( c_trim( CONV string( val ) ) ).
      WHEN `E` OR `A` OR `X`.
        result = 4.
      WHEN `W`.
        result = 3.
      WHEN `S`.
        result = 2.
      WHEN `I`.
        result = 1.
      WHEN OTHERS.
        result = 0.
    ENDCASE.

  ENDMETHOD.


  METHOD ui5_get_msg_t.

    DATA ls_result TYPE ty_s_ui5_msg.

    DATA(lt_msg) = msg_get_t( val  = val
                              val2 = val2 ).
    LOOP AT lt_msg INTO DATA(ls_msg) WHERE text IS NOT INITIAL.
      ls_result-type = ui5_get_msg_type( ls_msg-type ).
      ls_result-text = ls_msg-text.
      INSERT ls_result INTO TABLE result.
    ENDLOOP.

  ENDMETHOD.


  METHOD msg_get_internal.

    CASE rtti_get_type_kind( val ).

      WHEN cl_abap_datadescr=>typekind_table.
        FIELD-SYMBOLS <tab> TYPE ANY TABLE.
        " guarded like data_render_tab and data_get_headline - handing an
        " UNASSIGNED symbol to the method below is a GETWA_NOT_ASSIGNED
        " dump. No messages then, which is what "nothing in here is a
        " message" means to the caller: it falls back to the data renderer
        ASSIGN val TO <tab>.
        IF <tab> IS NOT ASSIGNED.
          RETURN.
        ENDIF.
        result = msg_get_internal_tab( <tab> ).

      WHEN cl_abap_datadescr=>typekind_struct1 OR cl_abap_datadescr=>typekind_struct2.

        IF val IS INITIAL.
          RETURN.
        ENDIF.

        IF iv_check_rap = abap_true AND check_is_rap_struct( val ) = abap_true.
          result = msg_get_rap( val ).
          RETURN.
        ENDIF.

        DATA(lt_attri) = rtti_get_t_attri_by_any( val ).

        DATA(ls_result) = VALUE ty_s_msg( ).
        LOOP AT lt_attri REFERENCE INTO DATA(ls_attri).
          ASSIGN COMPONENT ls_attri->name OF STRUCTURE val TO FIELD-SYMBOL(<comp>).
          IF sy-subrc <> 0.
            CONTINUE.
          ENDIF.

          " only an ITEM that can HOLD messages is the envelope's payload -
          " a table, a structure or an object (the BALI item). A plain
          " ITEM field (a position number) became the whole message and
          " dropped the structure's other fields
          IF ls_attri->name = `ITEM` AND check_msg_container( <comp> ) = abap_true.
            result = msg_get_internal( <comp> ).
            RETURN.
          ENDIF.
          ls_result = msg_map( name = ls_attri->name
                               val  = <comp>
                               msg  = ls_result ).

        ENDLOOP.
        " a T100 message is a class AND a number. A component called ID
        " alone is the key column of any business row - built into a
        " message, it gave `I:0001:` (a missing class still answers a text)
        " and the data never reached the data renderer it was meant for
        IF ls_result-text IS INITIAL AND ls_result-id IS NOT INITIAL AND ls_result-no IS NOT INITIAL.
          ls_result-id = to_upper( ls_result-id ).
          MESSAGE ID ls_result-id TYPE `I` NUMBER ls_result-no
                  WITH ls_result-v1 ls_result-v2 ls_result-v3 ls_result-v4
                  INTO ls_result-text.
        ENDIF.
        INSERT ls_result INTO TABLE result.

      WHEN cl_abap_datadescr=>typekind_oref.
        " an unbound reference carries no message - guarded like the struct
        " and table branches guard theirs. Unguarded it fell through the
        " three handlers of msg_get_by_oref into a describe on the null
        " reference, and message_box_display( unbound ) ended in a 500
        " instead of the documented silence
        IF val IS NOT INITIAL.
          result = msg_get_by_oref( val ).
        ENDIF.

      WHEN OTHERS.

        " skip an empty character value like the struct branch does -
        " otherwise msg_get_t's val2 fallback can never take over and the
        " caller renders a message box with blank text
        IF rtti_check_clike( val ) AND val IS NOT INITIAL.
          INSERT VALUE #( text = val ) INTO TABLE result.
        ENDIF.
    ENDCASE.

  ENDMETHOD.

  METHOD msg_get_by_oref.

    " four shapes, tried in turn and each on its own level - the nested
    " TRY/CATCH pyramid this used to be carried the attribute mapping twice,
    " three CATCH blocks deep, one fix away from drifting. Every attempt
    " that fails falls through to the next; the last one cannot fail
    " quietly, it maps whatever public attributes the object has

    " 1. an exception: its text, and its public attributes over it
    TRY.
        DATA(lx) = CAST cx_root( val ).
        INSERT msg_get_by_oref_attri( io_obj = lx
                                      is_msg = VALUE #( type = `E`
                                                        text = lx->get_text( ) ) ) INTO TABLE result.
        RETURN.
      CATCH cx_root ##NO_HANDLER.
    ENDTRY.

    DATA obj TYPE REF TO object.
    obj = val.
    DATA lr_tab TYPE REF TO data.
    FIELD-SYMBOLS <tab> TYPE any.

    " 2. an application log (IF_BALI_LOG)
    TRY.
        CREATE DATA lr_tab TYPE (`if_bali_log=>ty_item_table`).
        ASSIGN lr_tab->* TO <tab>.
        CALL METHOD obj->(`IF_BALI_LOG~GET_ALL_ITEMS`)
          RECEIVING
            item_table = <tab>.
        INSERT LINES OF msg_get_internal( <tab> ) INTO TABLE result.
        RETURN.
      CATCH cx_root ##NO_HANDLER.
    ENDTRY.

    " 3. a logger (ZIF_LOGGER)
    TRY.
        CREATE DATA lr_tab TYPE (`BAPIRETTAB`).
        ASSIGN lr_tab->* TO <tab>.
        CALL METHOD obj->(`ZIF_LOGGER~EXPORT_TO_TABLE`)
          RECEIVING
            rt_bapiret = <tab>.
        INSERT LINES OF msg_get_internal( <tab> ) INTO TABLE result.
        RETURN.
      CATCH cx_root ##NO_HANDLER.
    ENDTRY.

    " 4. any object: whatever public attributes carry a message part
    INSERT msg_get_by_oref_attri( io_obj = obj
                                  is_msg = VALUE #( ) ) INTO TABLE result.

  ENDMETHOD.

  METHOD msg_map.

    result = msg.

    " the name first: most components of a business structure are no
    " message component, and the type of their value need not be asked
    DATA(lv_target) = msg_map_target( name ).
    IF lv_target IS INITIAL.
      RETURN.
    ENDIF.

    " The value is a component of an ARBITRARY structure: msg_get_internal
    " walks whatever an app hands to message_box_display( ) and maps every
    " component BY NAME. A business structure with a component that happens
    " to be called TEXT, ID, TYPE or V1 and is a TABLE, a nested structure
    " or a reference is not a message part - and the assignments below are
    " no class-based exception for it, they are a MOVE type conflict
    " (OBJECTS_MOVE_NOT_SUPPORTED on a system, "table, no header line" in
    " the transpiled runtime). So the box that was supposed to REPORT a
    " problem was the crash: nothing between here and the app's own main( )
    " catches it, and the roundtrip ended as a 500.
    " Decided BEFORE anything is assigned, which is the same rule
    " z2ui5_cl_ui5_srv_model=>delta_apply_field follows for the same reason
    " - a runtime error cannot be caught after the fact. A skipped component
    " simply is not a message part: the entry ends up without a text,
    " ui5_msg_box_format drops it, and the caller falls back to the DATA
    " renderer, which shows the whole structure including that component
    IF rtti_check_printable( val ) = abap_false.
      RETURN.
    ENDIF.

    CASE lv_target.
      WHEN `ID`.
        result-id = val.
      WHEN `NO`.
        result-no = val.
      WHEN `TEXT`.
        result-text = val.
      WHEN `TYPE`.
        result-type = val.
      WHEN `V1`.
        result-v1 = val.
      WHEN `V2`.
        result-v2 = val.
      WHEN `V3`.
        result-v3 = val.
      WHEN `V4`.
        result-v4 = val.
      WHEN `TIMESTAMPL`.
        " the one target that is not a string: a printable but non-numeric
        " value (`2026-09-16 10:00` in a char field of that name) converts
        " into the packed timestamp with CX_SY_CONVERSION_NO_NUMBER, which
        " is catchable where the MOVE conflict above is not - caught, and
        " the entry keeps no timestamp rather than costing the whole box
        TRY.
            result-timestampl = val.
          CATCH cx_root ##NO_HANDLER.
        ENDTRY.
    ENDCASE.

  ENDMETHOD.

  METHOD msg_map_target.

    CASE name.
      WHEN `ID` OR `MSGID` OR `ARBGB`.
        result = `ID`.
      WHEN `NO` OR `NUMBER` OR `MSGNO` OR `TXTNR`.
        result = `NO`.
      WHEN `MESSAGE` OR `TEXT`.
        result = `TEXT`.
      WHEN `TYPE` OR `MSGTY` OR `M_SEVERITY`.
        result = `TYPE`.
      WHEN `MESSAGE_V1` OR `MSGV1` OR `V1`.
        result = `V1`.
      WHEN `MESSAGE_V2` OR `MSGV2` OR `V2`.
        result = `V2`.
      WHEN `MESSAGE_V3` OR `MSGV3` OR `V3`.
        result = `V3`.
      WHEN `MESSAGE_V4` OR `MSGV4` OR `V4`.
        result = `V4`.
      WHEN `TIME_STMP`.
        result = `TIMESTAMPL`.
    ENDCASE.

  ENDMETHOD.

  METHOD msg_check_struct.

    " the questions msg_get_internal and msg_map ask of every component of
    " every row, asked once of the components of one row: the name and the
    " kind of a component are the same in every row of a table
    LOOP AT rtti_get_t_attri_by_any( val ) REFERENCE INTO DATA(lr_attri).
      ASSIGN COMPONENT lr_attri->name OF STRUCTURE val TO FIELD-SYMBOL(<comp>).
      IF sy-subrc <> 0.
        CONTINUE.
      ENDIF.
      IF lr_attri->name = `ITEM` AND check_msg_container( <comp> ) = abap_true.
        result = abap_true.
        RETURN.
      ENDIF.
      IF msg_map_target( lr_attri->name ) IS NOT INITIAL AND rtti_check_printable( <comp> ) = abap_true.
        result = abap_true.
        RETURN.
      ENDIF.
    ENDLOOP.

  ENDMETHOD.

  METHOD check_is_rap_struct.

    DATA(lt_attri) = rtti_get_t_attri_by_any( val ).

    LOOP AT lt_attri REFERENCE INTO DATA(ls_attri).
      CASE ls_attri->name.
        WHEN `%MSG` OR `%FAIL` OR `%OTHER`.
          result = abap_true.
          RETURN.
      ENDCASE.
    ENDLOOP.

    LOOP AT lt_attri REFERENCE INTO ls_attri.
      " the component's descriptor is already in the attribute table - no
      " ASSIGN and no describe_by_data per component
      IF ls_attri->type->kind <> cl_abap_typedescr=>kind_table.
        CONTINUE.
      ENDIF.

      TRY.
          DATA(lo_line) = CAST cl_abap_tabledescr( ls_attri->type )->get_table_line_type( ).
          IF lo_line->kind <> cl_abap_typedescr=>kind_struct.
            CONTINUE.
          ENDIF.
          DATA(lt_comps) = CAST cl_abap_structdescr( lo_line )->get_components( ).
          LOOP AT lt_comps REFERENCE INTO DATA(ls_comp).
            IF ls_comp->name = `%MSG` OR ls_comp->name = `%FAIL`.
              result = abap_true.
              RETURN.
            ENDIF.
          ENDLOOP.
        CATCH cx_root ##NO_HANDLER.
      ENDTRY.
    ENDLOOP.

  ENDMETHOD.

  METHOD msg_get_rap.

    DATA(lv_kind) = rtti_get_type_kind( val ).
    IF lv_kind <> cl_abap_datadescr=>typekind_struct1
        AND lv_kind <> cl_abap_datadescr=>typekind_struct2.
      RETURN.
    ENDIF.

    msg_get_rap_row( EXPORTING val         = val
                               entity_name = entity_name
                     IMPORTING messages    = result
                               is_row      = DATA(lv_is_row) ).
    IF lv_is_row = abap_true.
      RETURN.
    ENDIF.

    DATA(lt_attri) = rtti_get_t_attri_by_any( val ).
    LOOP AT lt_attri REFERENCE INTO DATA(ls_attri).
      ASSIGN COMPONENT ls_attri->name OF STRUCTURE val TO FIELD-SYMBOL(<tab>).
      IF sy-subrc <> 0.
        CONTINUE.
      ENDIF.
      IF rtti_get_type_kind( <tab> ) <> cl_abap_datadescr=>typekind_table.
        CONTINUE.
      ENDIF.

      " guarded like data_render_tab, msg_get_internal and
      " data_get_headline - and here the symbol is LOOP-CARRIED, so an
      " ASSIGN that fails leaves it on the PREVIOUS component's table and
      " the rows below would be read out of that one
      FIELD-SYMBOLS <ftab> TYPE ANY TABLE.
      UNASSIGN <ftab>.
      ASSIGN <tab> TO <ftab>.
      IF <ftab> IS NOT ASSIGNED.
        CONTINUE.
      ENDIF.

      " the row kind is a property of the table TYPE - decided once per
      " table, not asked of every row (same idea as msg_get_internal_tab)
      DATA(lo_line) = CAST cl_abap_tabledescr( ls_attri->type )->get_table_line_type( ).
      LOOP AT <ftab> ASSIGNING FIELD-SYMBOL(<row>).
        IF lo_line->type_kind = cl_abap_datadescr=>typekind_oref.
          IF <row> IS NOT INITIAL.
            TRY.
                INSERT LINES OF msg_get_t( <row> ) INTO TABLE result.
              CATCH cx_root ##NO_HANDLER.
            ENDTRY.
          ENDIF.
        ELSE.
          INSERT LINES OF msg_get_rap( val         = <row>
                                       entity_name = ls_attri->name ) INTO TABLE result.
        ENDIF.
      ENDLOOP.
    ENDLOOP.

  ENDMETHOD.

  METHOD msg_get_rap_row.
    CLEAR messages.
    is_row = abap_false.

    " the meta block is built LAZILY: msg_get_rap_meta walks the row's
    " components three times over (element/action/tky scans), and the
    " common row in a RAP response table carries neither a filled %MSG nor
    " a %FAIL - building the block up front threw that work away per row
    DATA lv_meta_built TYPE abap_bool.
    DATA lt_meta TYPE ty_t_name_value.

    ASSIGN COMPONENT `%MSG` OF STRUCTURE val TO FIELD-SYMBOL(<msg>).
    IF sy-subrc = 0.
      is_row = abap_true.
      IF <msg> IS NOT INITIAL.
        lt_meta = msg_get_rap_meta( val ).
        lv_meta_built = abap_true.
        TRY.
            DATA(lt_one) = msg_get_t( <msg> ).
            LOOP AT lt_one ASSIGNING FIELD-SYMBOL(<m>).
              <m>-t_meta = lt_meta.
            ENDLOOP.
            INSERT LINES OF lt_one INTO TABLE messages.
          CATCH cx_root ##NO_HANDLER.
        ENDTRY.
      ENDIF.
    ENDIF.

    ASSIGN COMPONENT `%FAIL` OF STRUCTURE val TO FIELD-SYMBOL(<fail>).
    IF sy-subrc = 0.
      is_row = abap_true.
      ASSIGN COMPONENT `CAUSE` OF STRUCTURE <fail> TO FIELD-SYMBOL(<cause>).
      IF sy-subrc = 0.
        IF lv_meta_built = abap_false.
          lt_meta = msg_get_rap_meta( val ).
        ENDIF.
        " %FAIL-CAUSE is the enumeration IF_ABAP_BEHV=>T_FAIL_CAUSE (base
        " type i). An enumerated value does not convert to i - a plain MOVE
        " is the runtime error UC_OBJECTS_NOT_CONVERTIBLE - so it is read by
        " its name (a string template writes the name) and mapped to the
        " base value. Type kind `k` is the enumeration (literal: the
        " constant typekind_enum does not exist on 7.02).
        DATA lv_cause TYPE i.
        IF cl_abap_typedescr=>describe_by_data( <cause> )->type_kind = `k`.
          lv_cause = msg_get_rap_cause_value( |{ <cause> }| ).
        ELSE.
          lv_cause = <cause>.
        ENDIF.
        DATA(lv_text) = msg_get_rap_fail_text( lv_cause ).
        IF entity_name IS NOT INITIAL.
          lv_text = |{ entity_name }: { lv_text }|.
        ENDIF.
        INSERT VALUE #( type   = `E`
                        text   = lv_text
                        t_meta = lt_meta ) INTO TABLE messages.
      ENDIF.
    ENDIF.
  ENDMETHOD.

  METHOD get_comp_str.

    " printable first, then the assignment: the component comes out of a
    " structure this class did not declare, and a table or a nested
    " structure into a string is a MOVE type conflict, not an exception -
    " see msg_map, which learnt it the expensive way.
    " One chained AND and not the nested IFs z2ui5_cl_ui5_handler=>
    " request_context_info argues for: abaplint's if_in_if refuses the
    " nesting here (nothing sits between the two tests), and the second
    " operand is safe on a failed ASSIGN either way - ABAP evaluates a
    " logical expression left to right and stops once the result is decided
    ASSIGN COMPONENT comp OF STRUCTURE val TO FIELD-SYMBOL(<comp>).
    IF sy-subrc = 0 AND rtti_check_printable( <comp> ) = abap_true.
      result = <comp>.
    ENDIF.

  ENDMETHOD.

  METHOD scan_flag_prefix.

    DATA(lv_kind) = rtti_get_type_kind( val ).
    IF lv_kind <> cl_abap_datadescr=>typekind_struct1
        AND lv_kind <> cl_abap_datadescr=>typekind_struct2.
      RETURN.
    ENDIF.

    " a `-` in the prefix is a path, not part of a component name - no
    " component name can contain one: %ELEMENT-<field> and
    " %OP-%ACTION-<name> are components of the NESTED structures %ELEMENT
    " and %OP-%ACTION. Compared against the row's own component names, the
    " two RAP prefixes never matched, and no message ever carried its
    " element or action
    DATA(lv_prefix) = CONV string( prefix ).
    DATA(lv_off) = find( val = lv_prefix
                         sub = `-` ).
    IF lv_off >= 0.
      ASSIGN COMPONENT lv_prefix(lv_off) OF STRUCTURE val TO FIELD-SYMBOL(<sub>).
      IF sy-subrc <> 0.
        RETURN.
      ENDIF.
      result = scan_flag_prefix( val    = <sub>
                                 prefix = substring( val = lv_prefix
                                                     off = lv_off + 1 ) ).
      RETURN.
    ENDIF.

    DATA(lv_len) = strlen( lv_prefix ).
    DATA(lt_attri) = rtti_get_t_attri_by_any( val ).
    LOOP AT lt_attri REFERENCE INTO DATA(ls_attri).
      IF strlen( ls_attri->name ) <= lv_len.
        CONTINUE.
      ENDIF.
      IF NOT ( lv_len = 0 OR ls_attri->name(lv_len) = lv_prefix ).
        CONTINUE.
      ENDIF.
      ASSIGN COMPONENT ls_attri->name OF STRUCTURE val TO FIELD-SYMBOL(<flag>).
      IF sy-subrc <> 0 OR <flag> IS INITIAL.
        CONTINUE.
      ENDIF.
      INSERT ls_attri->name+lv_len INTO TABLE result.
    ENDLOOP.

  ENDMETHOD.

  METHOD msg_get_rap_element.

    DATA(lt_suffix) = scan_flag_prefix( val       = val
                                        prefix = `%ELEMENT-` ).
    result = concat_lines_of( table = lt_suffix
                              sep   = `, ` ).

  ENDMETHOD.

  METHOD msg_get_rap_state_area.

    result = get_comp_str( val     = val
                           comp = `%STATE_AREA` ).

  ENDMETHOD.

  METHOD msg_get_rap_action.

    DATA(lt_suffix) = scan_flag_prefix( val       = val
                                        prefix = `%OP-%ACTION-` ).
    result = VALUE #( lt_suffix[ 1 ] OPTIONAL ).

  ENDMETHOD.

  METHOD msg_get_rap_pid.

    result = get_comp_str( val     = val
                           comp = `%PID` ).

  ENDMETHOD.

  METHOD msg_get_rap_cid.

    result = get_comp_str( val     = val
                           comp = `%CID` ).

  ENDMETHOD.

  METHOD msg_get_rap_tky.

    ASSIGN COMPONENT `%TKY` OF STRUCTURE val TO FIELD-SYMBOL(<tky>).
    IF sy-subrc <> 0 OR <tky> IS INITIAL.
      RETURN.
    ENDIF.
    result = msg_get_rap_flatten( <tky> ).

  ENDMETHOD.

  METHOD msg_get_rap_flatten.

    DATA(lv_kind) = rtti_get_type_kind( val ).
    IF lv_kind <> cl_abap_datadescr=>typekind_struct1
        AND lv_kind <> cl_abap_datadescr=>typekind_struct2.
      RETURN.
    ENDIF.

    DATA(lt_attri) = rtti_get_t_attri_by_any( val ).
    DATA lt_part TYPE string_table.

    LOOP AT lt_attri REFERENCE INTO DATA(ls_attri).
      ASSIGN COMPONENT ls_attri->name OF STRUCTURE val TO FIELD-SYMBOL(<comp>).
      IF sy-subrc <> 0.
        CONTINUE.
      ENDIF.

      DATA(lv_sub_kind) = rtti_get_type_kind( <comp> ).
      IF lv_sub_kind = cl_abap_datadescr=>typekind_struct1
          OR lv_sub_kind = cl_abap_datadescr=>typekind_struct2.
        DATA(lv_sub) = msg_get_rap_flatten( <comp> ).
        IF lv_sub IS NOT INITIAL.
          INSERT lv_sub INTO TABLE lt_part.
        ENDIF.
      ELSEIF <comp> IS NOT INITIAL AND rtti_check_printable( <comp> ) = abap_true.
        " the printable test does what the TRY around this could not: a
        " TABLE component into the string below is a MOVE type conflict and
        " therefore a runtime error, which no CATCH takes (see msg_map). The
        " TRY stays for the conversions that ARE class-based - a character
        " value the packed/numeric target refuses
        TRY.
            DATA lv_str TYPE string.
            lv_str = <comp>.
            INSERT |{ ls_attri->name }={ lv_str }| INTO TABLE lt_part.
          CATCH cx_root ##NO_HANDLER.
        ENDTRY.
      ENDIF.
    ENDLOOP.

    result = concat_lines_of( table = lt_part
                              sep   = `, ` ).

  ENDMETHOD.

  METHOD msg_get_rap_meta.

    DATA lv TYPE string.

    lv = msg_get_rap_element( val ).
    IF lv IS NOT INITIAL.
      INSERT VALUE #( n = `element` v = lv ) INTO TABLE result.
    ENDIF.

    lv = msg_get_rap_state_area( val ).
    IF lv IS NOT INITIAL.
      INSERT VALUE #( n = `state_area` v = lv ) INTO TABLE result.
    ENDIF.

    lv = msg_get_rap_action( val ).
    IF lv IS NOT INITIAL.
      INSERT VALUE #( n = `action` v = lv ) INTO TABLE result.
    ENDIF.

    lv = msg_get_rap_pid( val ).
    IF lv IS NOT INITIAL.
      INSERT VALUE #( n = `pid` v = lv ) INTO TABLE result.
    ENDIF.

    lv = msg_get_rap_cid( val ).
    IF lv IS NOT INITIAL.
      INSERT VALUE #( n = `cid` v = lv ) INTO TABLE result.
    ENDIF.

    lv = msg_get_rap_tky( val ).
    IF lv IS NOT INITIAL.
      INSERT VALUE #( n = `tky` v = lv ) INTO TABLE result.
    ENDIF.

  ENDMETHOD.

  METHOD msg_get_rap_fail_text.
    " the base values of IF_ABAP_BEHV=>T_FAIL_CAUSE, read on an ERP
    " system (2026-11-13) - HTTP-like codes, not a running number
    result = SWITCH string( cause
      WHEN 0    THEN `Operation failed`
      WHEN 401  THEN `Authorization failure`
      WHEN 404  THEN `Entity not found`
      WHEN 409  THEN `Concurrent modification`
      WHEN 423  THEN `Entity is locked`
      WHEN 424  THEN `Dependent operation failed`
      WHEN 501  THEN `Operation not implemented`
      WHEN 4221 THEN `Operation disabled`
      WHEN 4222 THEN `Entity is read-only`
      ELSE |Operation failed (cause code { cause })| ).
  ENDMETHOD.


  METHOD bal_search.

    IF check_abap_cloud( ).
      TRY.
          DATA(lt_logs_s) = bal_cloud_load( object      = object
                                            subobject   = subobject
                                            id          = id
                                            date_from   = date_from
                                            date_to     = date_to
                                            header_only = abap_true ).
          LOOP AT lt_logs_s INTO DATA(lo_log_s).
            DATA(ls_hdr_c) = VALUE ty_s_bal_header( ).
            ls_hdr_c-log_handle = dyn_text( obj   = lo_log_s
                                                  names = `GET_HANDLE` ).
            DATA(lo_header_s) = dyn_call_obj( obj  = lo_log_s
                                              name = `GET_HEADER` ).
            ls_hdr_c-object = dyn_text( obj   = lo_header_s
                                              names = `OBJECT,GET_OBJECT` ).
            ls_hdr_c-subobject = dyn_text( obj   = lo_header_s
                                                 names = `SUBOBJECT,GET_SUBOBJECT` ).
            ls_hdr_c-external_id = dyn_text( obj   = lo_header_s
                                                   names = `EXTERNAL_ID,GET_EXTERNAL_ID` ).
            ls_hdr_c-user = dyn_text( obj   = lo_header_s
                                            names = `CREATE_USER,USER_NAME,USER_ID,GET_CREATE_USER` ).
            DATA(lv_stamp_s) = bal_cloud_stamp( dyn_text( obj   = lo_header_s
                                                                names = `CREATE_TIMESTAMP,TIMESTAMP,GET_CREATE_TIMESTAMP` ) ).
            IF lv_stamp_s IS NOT INITIAL.
              CONVERT TIME STAMP lv_stamp_s TIME ZONE `UTC`
                      INTO DATE ls_hdr_c-log_date TIME ls_hdr_c-log_time.
            ENDIF.
            " the user is no criterion of the released filter: compared here,
            " where the header tells it
            IF user IS NOT INITIAL AND ls_hdr_c-user IS NOT INITIAL
                AND to_upper( ls_hdr_c-user ) <> to_upper( user ).
              CONTINUE.
            ENDIF.
            INSERT ls_hdr_c INTO TABLE result.
          ENDLOOP.

        CATCH cx_root INTO DATA(lx_search_c).
          " a failed search is no empty result - the on-premise branch and
          " bal_read raise the same way
          RAISE EXCEPTION TYPE zabaputil_cx_util_util_error
            EXPORTING
              val = lx_search_c.
      ENDTRY.
      RETURN.
    ENDIF.

    " Standard ABAP: use BAL_DB_SEARCH
    DATA lr_filter  TYPE REF TO data.
    DATA lr_headers TYPE REF TO data.
    FIELD-SYMBOLS <filter>  TYPE any.
    " generic: BALHDR_T is read by bal_std_load_handles the same way
    FIELD-SYMBOLS <headers> TYPE ANY TABLE.
    FIELD-SYMBOLS <header>  TYPE any.
    FIELD-SYMBOLS <comp>    TYPE any.

    TRY.
        lr_filter = bal_std_build_filter( object    = object
                                          subobject = subobject
                                          id        = id ).
        ASSIGN lr_filter->* TO <filter>.

        IF date_from IS NOT INITIAL OR date_to IS NOT INITIAL.
          bal_std_filter_add( EXPORTING comp   = `ALDATE`
                                        value  = COND d( WHEN date_from IS NOT INITIAL THEN date_from ELSE '19000101' )
                                        option = `BT`
                                        high   = COND d( WHEN date_to IS NOT INITIAL THEN date_to ELSE sy-datum )
                              CHANGING  filter = <filter> ).
        ENDIF.
        bal_std_filter_add( EXPORTING comp   = `ALUSER`
                                      value  = user
                            CHANGING  filter = <filter> ).

        lr_headers = bal_std_search( <filter> ).
        " LOG_NOT_FOUND: nothing matches the filter
        IF lr_headers IS NOT BOUND.
          RETURN.
        ENDIF.
        ASSIGN lr_headers->* TO <headers>.

        LOOP AT <headers> ASSIGNING <header>.
          DATA(ls_hdr) = VALUE ty_s_bal_header( ).
          ASSIGN COMPONENT `LOG_HANDLE` OF STRUCTURE <header> TO <comp>.
          IF sy-subrc = 0. ls_hdr-log_handle = <comp>. ENDIF.
          ASSIGN COMPONENT `OBJECT` OF STRUCTURE <header> TO <comp>.
          IF sy-subrc = 0. ls_hdr-object = <comp>. ENDIF.
          ASSIGN COMPONENT `SUBOBJECT` OF STRUCTURE <header> TO <comp>.
          IF sy-subrc = 0. ls_hdr-subobject = <comp>. ENDIF.
          ASSIGN COMPONENT `EXTNUMBER` OF STRUCTURE <header> TO <comp>.
          IF sy-subrc = 0. ls_hdr-external_id = <comp>. ENDIF.
          ASSIGN COMPONENT `ALDATE` OF STRUCTURE <header> TO <comp>.
          IF sy-subrc = 0. ls_hdr-log_date = <comp>. ENDIF.
          ASSIGN COMPONENT `ALTIME` OF STRUCTURE <header> TO <comp>.
          IF sy-subrc = 0. ls_hdr-log_time = <comp>. ENDIF.
          ASSIGN COMPONENT `ALUSER` OF STRUCTURE <header> TO <comp>.
          IF sy-subrc = 0. ls_hdr-user = <comp>. ENDIF.
          ASSIGN COMPONENT `MSG_CNT_AL` OF STRUCTURE <header> TO <comp>.
          IF sy-subrc = 0. ls_hdr-msg_count = <comp>. ENDIF.
          INSERT ls_hdr INTO TABLE result.
        ENDLOOP.

      CATCH cx_root INTO DATA(lx_search).
        RAISE EXCEPTION TYPE zabaputil_cx_util_util_error
          EXPORTING
            val = lx_search.
    ENDTRY.

  ENDMETHOD.


  METHOD bal_read.

    IF check_abap_cloud( ).

      TRY.
          DATA(lt_logs_r) = bal_cloud_load( object    = object
                                            subobject = subobject
                                            id        = id ).
          LOOP AT lt_logs_r INTO DATA(lo_log_r).
            INSERT LINES OF bal_cloud_read_items( lo_log_r ) INTO TABLE result.
          ENDLOOP.

        CATCH cx_root INTO DATA(lx_read_c).
          " a failed read is no empty log - as in the on-premise branch
          RAISE EXCEPTION TYPE zabaputil_cx_util_util_error
            EXPORTING
              val = lx_read_c.
      ENDTRY.

    ELSE.

      DATA lr_handles TYPE REF TO data.
      FIELD-SYMBOLS <handles> TYPE ANY TABLE.

      TRY.
          lr_handles = bal_std_load_handles( object    = object
                                             subobject = subobject
                                             id        = id ).
          IF lr_handles IS NOT BOUND.
            RETURN.
          ENDIF.
          ASSIGN lr_handles->* TO <handles>.
          result = bal_std_read_msgs( <handles> ).
          " a read keeps nothing in memory: the logs it loaded go out
          " again - a log that was there before (written or changed in this
          " session and not saved yet) stays
          IF gr_bal_std_loaded IS BOUND.
            FIELD-SYMBOLS <loaded_r> TYPE ANY TABLE.
            ASSIGN gr_bal_std_loaded->* TO <loaded_r>.
            bal_std_refresh( <loaded_r> ).
            CLEAR gr_bal_std_loaded.
          ENDIF.

        CATCH cx_root INTO DATA(lx_read).
          RAISE EXCEPTION TYPE zabaputil_cx_util_util_error
            EXPORTING
              val = lx_read.
      ENDTRY.

    ENDIF.

  ENDMETHOD.


  METHOD bal_create.

    IF check_abap_cloud( ).

      TRY.
          DATA(lv_object_c)    = CONV string( object ).
          DATA(lv_subobject_c) = CONV string( subobject ).
          DATA(lv_id_c)        = CONV string( id ).
          DATA(lo_header) = dyn_call_obj(
              class_name = `CL_BALI_HEADER_SETTER`
              name       = `CREATE`
              t_param    = VALUE #( kind = cl_abap_objectdescr=>exporting
                                    ( name = `OBJECT`      value = REF #( lv_object_c ) )
                                    ( name = `SUBOBJECT`   value = REF #( lv_subobject_c ) )
                                    ( name = `EXTERNAL_ID` value = REF #( lv_id_c ) ) ) ).
          IF expiry_date IS NOT INITIAL.
            dyn_call( obj     = lo_header
                      name    = `SET_EXPIRY`
                      t_param = VALUE #( kind = cl_abap_objectdescr=>exporting
                                         ( name = `EXPIRY_DATE`       value = REF #( expiry_date ) )
                                         ( name = `KEEP_UNTIL_EXPIRY` value = REF #( keep_until_expiry ) ) ) ).
          ENDIF.

          DATA(lo_log) = dyn_call_obj( class_name = `CL_BALI_LOG`
                                       name       = `CREATE` ).
          dyn_call( obj  = lo_log
                    name = `SET_HEADER`
                    arg  = lo_header ).

          bal_cloud_add_items( log   = lo_log
                               t_log = t_log ).
          bal_cloud_save( log                  = lo_log
                          with_commit          = with_commit
                          second_db_connection = second_db_connection
                          assign_to_job        = assign_to_job ).
          result = dyn_text( obj   = lo_log
                                   names = `GET_HANDLE` ).

        CATCH cx_root INTO DATA(lx_create_c).
          " the log was not written - the caller must not see a success
          RAISE EXCEPTION TYPE zabaputil_cx_util_util_error
            EXPORTING
              val = lx_create_c.
      ENDTRY.

    ELSE.

      " Standard ABAP / on-premise: classic Business Application Log function modules.
      DATA lv_fm      TYPE string.
      DATA lr_log     TYPE REF TO data.
      DATA lr_handle  TYPE REF TO data.
      DATA lr_handles TYPE REF TO data.
      FIELD-SYMBOLS <log>     TYPE any.
      FIELD-SYMBOLS <handle>  TYPE any.
      FIELD-SYMBOLS <handles> TYPE ANY TABLE.
      FIELD-SYMBOLS <comp>    TYPE any.

      TRY.
          CREATE DATA lr_log TYPE ('BAL_S_LOG').
          ASSIGN lr_log->* TO <log>.
          ASSIGN COMPONENT `OBJECT` OF STRUCTURE <log> TO <comp>.
          <comp> = object.
          ASSIGN COMPONENT `SUBOBJECT` OF STRUCTURE <log> TO <comp>.
          <comp> = subobject.
          ASSIGN COMPONENT `EXTNUMBER` OF STRUCTURE <log> TO <comp>.
          <comp> = id.
          IF expiry_date IS NOT INITIAL.
            ASSIGN COMPONENT `ALDATE_DEL` OF STRUCTURE <log> TO <comp>.
            <comp> = expiry_date.
            " DEL_BEFORE is "keep log until expiry date" (X: not before),
            " whatever its name suggests - the flag goes over as it is, as
            " CL_BALI_HEADER_SETTER-SET_EXPIRY takes it on ABAP Cloud
            ASSIGN COMPONENT `DEL_BEFORE` OF STRUCTURE <log> TO <comp>.
            <comp> = keep_until_expiry.
          ENDIF.

          CREATE DATA lr_handle TYPE ('BALLOGHNDL').
          ASSIGN lr_handle->* TO <handle>.

          lv_fm = `BAL_LOG_CREATE`.
          CALL FUNCTION lv_fm
            EXPORTING
              i_s_log      = <log>
            IMPORTING
              e_log_handle = <handle>
            EXCEPTIONS
              error_message = 2
              OTHERS        = 1.
          IF sy-subrc <> 0.
            RAISE EXCEPTION TYPE zabaputil_cx_util_util_error
              EXPORTING
                val = |BAL_LOG_CREATE failed (sy-subrc { sy-subrc })|.
          ENDIF.

          bal_std_msg_add( handle = <handle>
                           t_log  = t_log ).
          result = <handle>.

          CREATE DATA lr_handles TYPE ('BAL_T_LOGH').
          ASSIGN lr_handles->* TO <handles>.
          INSERT <handle> INTO TABLE <handles>.

          bal_std_save( handles              = <handles>
                        with_commit          = with_commit
                        second_db_connection = second_db_connection ).

        CATCH cx_root INTO DATA(lx_create).
          RAISE EXCEPTION TYPE zabaputil_cx_util_util_error
            EXPORTING
              val = lx_create.
      ENDTRY.

    ENDIF.

  ENDMETHOD.

  METHOD bal_update.

    IF check_abap_cloud( ).

      TRY.
          DATA(lt_logs) = bal_cloud_load( object    = object
                                          subobject = subobject
                                          id        = id ).
        CATCH cx_root INTO DATA(lx_load_c).
          RAISE EXCEPTION TYPE zabaputil_cx_util_util_error
            EXPORTING
              val = lx_load_c.
      ENDTRY.

      IF lt_logs IS INITIAL.
        result = bal_create( object               = object
                             subobject            = subobject
                             id                   = id
                             t_log                = t_log
                             with_commit          = with_commit
                             second_db_connection = second_db_connection
                             assign_to_job        = assign_to_job ).
        RETURN.
      ENDIF.

      TRY.
          " the first log the API returns - its order is not documented
          DATA(lo_log) = lt_logs[ 1 ].
          bal_cloud_add_items( log   = lo_log
                               t_log = t_log ).
          bal_cloud_save( log                  = lo_log
                          with_commit          = with_commit
                          second_db_connection = second_db_connection
                          assign_to_job        = assign_to_job ).
          result = dyn_text( obj   = lo_log
                                   names = `GET_HANDLE` ).

        CATCH cx_root INTO DATA(lx_update_c).
          " no second log with the same messages: the items may be in the
          " first one already - the caller sees the failure instead
          RAISE EXCEPTION TYPE zabaputil_cx_util_util_error
            EXPORTING
              val = lx_update_c.
      ENDTRY.

    ELSE.

      " Append the given messages to the newest persisted log; create a new one if none exists.
      DATA lr_handles TYPE REF TO data.
      FIELD-SYMBOLS <handles> TYPE ANY TABLE.
      FIELD-SYMBOLS <handle>  TYPE any.

      TRY.
          lr_handles = bal_std_load_handles( object      = object
                                             subobject   = subobject
                                             id          = id
                                             latest_only = abap_true ).
          DATA(lv_found) = abap_false.
          IF lr_handles IS BOUND.
            ASSIGN lr_handles->* TO <handles>.
            lv_found = xsdbool( <handles> IS NOT INITIAL ).
          ENDIF.
          IF lv_found = abap_false.
            result = bal_create( object               = object
                                 subobject            = subobject
                                 id                   = id
                                 t_log                = t_log
                                 with_commit          = with_commit
                                 second_db_connection = second_db_connection ).
            RETURN.
          ENDIF.

          LOOP AT <handles> ASSIGNING <handle>.
            EXIT.
          ENDLOOP.
          bal_std_msg_add( handle = <handle>
                           t_log  = t_log ).
          result = <handle>.

          bal_std_save( handles              = <handles>
                        with_commit          = with_commit
                        second_db_connection = second_db_connection ).

        CATCH cx_root INTO DATA(lx_update).
          RAISE EXCEPTION TYPE zabaputil_cx_util_util_error
            EXPORTING
              val = lx_update.
      ENDTRY.

    ENDIF.

  ENDMETHOD.


  METHOD dyn_call.

    DATA lo_descr  TYPE REF TO cl_abap_typedescr.
    DATA lo_class  TYPE REF TO cl_abap_objectdescr.
    DATA lo_owner  TYPE REF TO cl_abap_objectdescr.
    DATA lo_type   TYPE REF TO cl_abap_datadescr.
    DATA lv_member TYPE string.
    DATA lt_param  TYPE abap_parmbind_tab.
    DATA lr_arg    TYPE REF TO data.
    FIELD-SYMBOLS <ls_method> TYPE abap_methdescr.
    FIELD-SYMBOLS <ls_param>  TYPE abap_parmdescr.
    FIELD-SYMBOLS <attr>      TYPE any.
    FIELD-SYMBOLS <arg>       TYPE any.

    DATA(lv_name) = to_upper( name ).
    DATA(lv_class_name) = to_upper( CONV string( class_name ) ).
    IF obj IS BOUND.
      " REFERENCE_IS_INITIAL - see rtti_get_t_attri_by_oref
      cl_abap_typedescr=>describe_by_object_ref( EXPORTING  p_object_ref         = obj
                                                 RECEIVING  p_descr_ref          = lo_descr
                                                 EXCEPTIONS reference_is_initial = 1
                                                            OTHERS               = 2 ).
      IF sy-subrc <> 0.
        RAISE EXCEPTION TYPE zabaputil_cx_util_util_error
          EXPORTING
            val = `RTTI_REFERENCE_IS_INITIAL`.
      ENDIF.
      lo_class ?= lo_descr.
    ELSE.
      lo_class ?= rtti_describe_by_name( lv_class_name ).
    ENDIF.
    lo_owner = lo_class.

    ASSIGN lo_class->methods[ name = lv_name ] TO <ls_method>.
    IF <ls_method> IS ASSIGNED.
      lv_member = lv_name.
    ELSE.
      LOOP AT lo_class->interfaces INTO DATA(ls_intf).
        lo_owner ?= rtti_describe_by_name( ls_intf-name ).
        UNASSIGN <ls_method>.
        ASSIGN lo_owner->methods[ name = lv_name ] TO <ls_method>.
        IF <ls_method> IS ASSIGNED.
          lv_member = |{ ls_intf-name }~{ lv_name }|.
          EXIT.
        ENDIF.
      ENDLOOP.
    ENDIF.

    IF lv_member IS INITIAL.
      " no method - an attribute (XCO: `transport->objects->all`)
      IF obj IS BOUND.
        ASSIGN obj->(lv_name) TO <attr>.
      ELSE.
        DATA(lv_static) = |{ lv_class_name }=>{ lv_name }|.
        ASSIGN (lv_static) TO <attr>.
      ENDIF.
      IF <attr> IS NOT ASSIGNED AND obj IS BOUND.
        LOOP AT lo_class->interfaces INTO ls_intf.
          DATA(lv_attr) = |{ ls_intf-name }~{ lv_name }|.
          UNASSIGN <attr>.
          ASSIGN obj->(lv_attr) TO <attr>.
          IF <attr> IS ASSIGNED.
            EXIT.
          ENDIF.
        ENDLOOP.
      ENDIF.
      IF <attr> IS NOT ASSIGNED.
        RAISE EXCEPTION TYPE zabaputil_cx_util_util_error
          EXPORTING
            val = |{ lo_class->get_relative_name( ) } has no member { lv_name }|.
      ENDIF.
      result = REF #( <attr> ).
      RETURN.
    ENDIF.

    " the values the caller passes in: typed like the parameter - a dynamic
    " call does not convert, a string for a CHAR parameter is a dump
    LOOP AT t_param INTO DATA(ls_in).
      UNASSIGN <ls_param>.
      ASSIGN <ls_method>-parameters[ name = to_upper( ls_in-name ) ] TO <ls_param>.
      IF <ls_param> IS ASSIGNED AND ls_in-kind = cl_abap_objectdescr=>exporting AND ls_in-value IS BOUND.
        " PARAMETER_NOT_FOUND and METHOD_NOT_FOUND are classic exceptions:
        " called functionally, they end the program where no CATCH sees them
        lo_owner->get_method_parameter_type( EXPORTING  p_method_name       = <ls_method>-name
                                                        p_parameter_name    = <ls_param>-name
                                             RECEIVING  p_descr_ref         = lo_type
                                             EXCEPTIONS parameter_not_found = 1
                                                        method_not_found    = 2
                                                        OTHERS              = 3 ).
        IF sy-subrc <> 0.
          RAISE EXCEPTION TYPE zabaputil_cx_util_util_error
            EXPORTING
              val = |DYN_CALL: no type for parameter { <ls_param>-name } of { <ls_method>-name }|.
        ENDIF.
        ASSIGN ls_in-value->* TO <arg>.
        ls_in-value = dyn_value( type = lo_type
                                 val  = <arg> ).
        UNASSIGN <arg>.
      ENDIF.
      ls_in-name = to_upper( ls_in-name ).
      INSERT ls_in INTO TABLE lt_param.
    ENDLOOP.
    LOOP AT <ls_method>-parameters ASSIGNING <ls_param>.

      IF line_exists( lt_param[ name = <ls_param>-name ] ).
        CONTINUE.
      ENDIF.

      " every parameter of the method has a type - see the loop above
      lo_owner->get_method_parameter_type( EXPORTING  p_method_name       = <ls_method>-name
                                                      p_parameter_name    = <ls_param>-name
                                           RECEIVING  p_descr_ref         = lo_type
                                           EXCEPTIONS parameter_not_found = 1
                                                      method_not_found    = 2
                                                      OTHERS              = 3 ).
      IF sy-subrc <> 0.
        RAISE EXCEPTION TYPE zabaputil_cx_util_util_error
          EXPORTING
            val = |DYN_CALL: no type for parameter { <ls_param>-name } of { <ls_method>-name }|.
      ENDIF.

      IF <ls_param>-parm_kind = cl_abap_objectdescr=>returning.
        CREATE DATA result TYPE HANDLE lo_type.
        INSERT VALUE #( name  = <ls_param>-name
                        kind  = cl_abap_objectdescr=>receiving
                        value = result ) INTO TABLE lt_param.

      ELSEIF <ls_param>-parm_kind = cl_abap_objectdescr=>importing
          AND arg IS SUPPLIED
          AND lr_arg IS NOT BOUND
          AND ( ( arg_name IS INITIAL AND <ls_param>-is_optional = abap_false )
             OR <ls_param>-name = to_upper( arg_name ) ).
        lr_arg = dyn_value( type = lo_type
                            val  = arg ).
        INSERT VALUE #( name  = <ls_param>-name
                        kind  = cl_abap_objectdescr=>exporting
                        value = lr_arg ) INTO TABLE lt_param.
      ENDIF.

    ENDLOOP.

    IF obj IS BOUND.
      CALL METHOD obj->(lv_member)
        PARAMETER-TABLE lt_param.
    ELSE.
      CALL METHOD (lv_class_name)=>(lv_member)
        PARAMETER-TABLE lt_param.
    ENDIF.

  ENDMETHOD.

  METHOD dyn_value.

    DATA lr_line TYPE REF TO data.
    FIELD-SYMBOLS <value> TYPE any.
    FIELD-SYMBOLS <lt_out> TYPE ANY TABLE.
    FIELD-SYMBOLS <lt_in>  TYPE ANY TABLE.
    FIELD-SYMBOLS <line>   TYPE any.
    FIELD-SYMBOLS <ls_in>  TYPE any.

    TRY.
        CREATE DATA result TYPE HANDLE type.
      CATCH cx_sy_create_data_error.
        " a generic parameter (CLIKE, ANY, DATA): the value as it is
        result = REF #( val ).
        RETURN.
    ENDTRY.
    ASSIGN result->* TO <value>.

    CASE type->kind.
      WHEN cl_abap_typedescr=>kind_ref.
        <value> ?= val.
      WHEN cl_abap_typedescr=>kind_table.
        " a table of filters and the like: one cast per line
        DATA(lo_line_type) = CAST cl_abap_tabledescr( type )->get_table_line_type( ).
        ASSIGN <value> TO <lt_out>.
        ASSIGN val TO <lt_in>.
        LOOP AT <lt_in> ASSIGNING <ls_in>.
          CREATE DATA lr_line TYPE HANDLE lo_line_type.
          ASSIGN lr_line->* TO <line>.
          CASE lo_line_type->kind.
            WHEN cl_abap_typedescr=>kind_ref.
              <line> ?= <ls_in>.
            WHEN cl_abap_typedescr=>kind_struct.
              MOVE-CORRESPONDING <ls_in> TO <line>.
            WHEN OTHERS.
              <line> = <ls_in>.
          ENDCASE.
          INSERT <line> INTO TABLE <lt_out>.
        ENDLOOP.
      WHEN cl_abap_typedescr=>kind_struct.
        IF cl_abap_typedescr=>describe_by_data( val )->kind = cl_abap_typedescr=>kind_struct.
          MOVE-CORRESPONDING val TO <value>.
        ELSE.
          <value> = val.
        ENDIF.
      WHEN OTHERS.
        <value> = val.
    ENDCASE.

  ENDMETHOD.

  METHOD dyn_call_obj.

    FIELD-SYMBOLS <obj> TYPE any.

    IF arg IS SUPPLIED.
      DATA(lr_value) = dyn_call( obj        = obj
                                 class_name = class_name
                                 name       = name
                                 arg        = arg
                                 arg_name   = arg_name
                                 t_param    = t_param ).
    ELSE.
      lr_value = dyn_call( obj        = obj
                           class_name = class_name
                           name       = name
                           t_param    = t_param ).
    ENDIF.
    IF lr_value IS NOT BOUND.
      RAISE EXCEPTION TYPE zabaputil_cx_util_util_error
        EXPORTING
          val = |{ name } returns nothing|.
    ENDIF.
    ASSIGN lr_value->* TO <obj>.
    result ?= <obj>.

  ENDMETHOD.


  METHOD bal_cloud_add_items.

    DATA lo_item  TYPE REF TO object.
    DATA lv_msgty TYPE string.

    LOOP AT t_log INTO DATA(ls_log).

      " a message without a type is information - the API refuses it
      lv_msgty = COND #( WHEN ls_log-type IS INITIAL THEN `I` ELSE to_upper( ls_log-type ) ).

      IF ls_log-id IS NOT INITIAL AND ls_log-no IS NOT INITIAL.
        lo_item = dyn_call_obj(
            class_name = `CL_BALI_MESSAGE_SETTER`
            name       = `CREATE`
            t_param    = VALUE #( kind = cl_abap_objectdescr=>exporting
                                  ( name = `SEVERITY`   value = REF #( lv_msgty ) )
                                  ( name = `ID`         value = REF #( ls_log-id ) )
                                  ( name = `NUMBER`     value = REF #( ls_log-no ) )
                                  ( name = `VARIABLE_1` value = REF #( ls_log-v1 ) )
                                  ( name = `VARIABLE_2` value = REF #( ls_log-v2 ) )
                                  ( name = `VARIABLE_3` value = REF #( ls_log-v3 ) )
                                  ( name = `VARIABLE_4` value = REF #( ls_log-v4 ) ) ) ).
      ELSE.
        lo_item = dyn_call_obj(
            class_name = `CL_BALI_FREE_TEXT_SETTER`
            name       = `CREATE`
            t_param    = VALUE #( kind = cl_abap_objectdescr=>exporting
                                  ( name = `SEVERITY` value = REF #( lv_msgty ) )
                                  ( name = `TEXT`     value = REF #( ls_log-text ) ) ) ).
      ENDIF.

      dyn_call( obj  = log
                name = `ADD_ITEM`
                arg  = lo_item ).

    ENDLOOP.

  ENDMETHOD.

  METHOD bal_cloud_build_filter.

    DATA lv_ts    TYPE timestamp.
    DATA lv_tsiso TYPE string.

    DATA(lv_object)    = CONV string( object ).
    DATA(lv_subobject) = CONV string( subobject ).
    DATA(lv_id)        = CONV string( id ).

    " the interval as time stamps in UTC: a packed time stamp first, an
    " ISO text for a parameter typed UTCLONG. Checked before the filter is
    " built, as cal_add_workdays checks: a date that is no day of the
    " calendar (20240230) is not converted, and the time stamp stayed as it
    " was - an initial start (bal_search: every log up to date_to) or an
    " end equal to the start (no log at all)
    DATA(lv_from) = COND d( WHEN date_from IS NOT INITIAL THEN date_from ELSE '19000101' ).
    DATA(lv_to)   = COND d( WHEN date_to IS NOT INITIAL THEN date_to ELSE '99991231' ).
    IF check_is_date_valid( |{ lv_from(4) }-{ lv_from+4(2) }-{ lv_from+6(2) }| ) = abap_false.
      RAISE EXCEPTION TYPE zabaputil_cx_util_util_error
        EXPORTING
          val = |Application log: date_from { lv_from } is no valid date|.
    ENDIF.
    IF check_is_date_valid( |{ lv_to(4) }-{ lv_to+4(2) }-{ lv_to+6(2) }| ) = abap_false.
      RAISE EXCEPTION TYPE zabaputil_cx_util_util_error
        EXPORTING
          val = |Application log: date_to { lv_to } is no valid date|.
    ENDIF.
    CONVERT DATE lv_from TIME '000000' INTO TIME STAMP lv_ts TIME ZONE `UTC`.
    DATA(lv_ts_from) = lv_ts.
    CONVERT DATE lv_to TIME '235959' INTO TIME STAMP lv_ts TIME ZONE `UTC`.
    DATA(lv_ts_to) = lv_ts.

    result = dyn_call_obj( class_name = `CL_BALI_LOG_FILTER`
                           name       = `CREATE` ).
    dyn_call( obj     = result
              name    = `SET_DESCRIPTOR`
              t_param = VALUE #( kind = cl_abap_objectdescr=>exporting
                                 ( name = `OBJECT`      value = REF #( lv_object ) )
                                 ( name = `SUBOBJECT`   value = REF #( lv_subobject ) )
                                 ( name = `EXTERNAL_ID` value = REF #( lv_id ) ) ) ).

    IF date_from IS INITIAL AND date_to IS INITIAL.
      RETURN.
    ENDIF.

    TRY.
        dyn_call( obj     = result
                  name    = `SET_TIME_INTERVAL`
                  t_param = VALUE #( kind = cl_abap_objectdescr=>exporting
                                     ( name = `START_TIME` value = REF #( lv_ts_from ) )
                                     ( name = `END_TIME`   value = REF #( lv_ts_to ) ) ) ).
      CATCH cx_root.
        lv_tsiso = |{ lv_from(4) }-{ lv_from+4(2) }-{ lv_from+6(2) }T00:00:00|.
        DATA(lv_tsiso_to) = |{ lv_to(4) }-{ lv_to+4(2) }-{ lv_to+6(2) }T23:59:59|.
        " no fallback to an unrestricted filter: a delete would hit every log
        dyn_call( obj     = result
                  name    = `SET_TIME_INTERVAL`
                  t_param = VALUE #( kind = cl_abap_objectdescr=>exporting
                                     ( name = `START_TIME` value = REF #( lv_tsiso ) )
                                     ( name = `END_TIME`   value = REF #( lv_tsiso_to ) ) ) ).
    ENDTRY.

  ENDMETHOD.

  METHOD bal_cloud_load.

    DATA lo_log TYPE REF TO object.
    FIELD-SYMBOLS <logs> TYPE ANY TABLE.
    FIELD-SYMBOLS <log>  TYPE any.

    DATA(lo_filter) = bal_cloud_build_filter( object    = object
                                              subobject = subobject
                                              id        = id
                                              date_from = date_from
                                              date_to   = date_to ).
    DATA(lv_header_only) = header_only.
    DATA(lt_param) = VALUE abap_parmbind_tab( ).
    IF header_only = abap_true.
      INSERT VALUE #( name  = `READ_ONLY_HEADER`
                      kind  = cl_abap_objectdescr=>exporting
                      value = REF #( lv_header_only ) ) INTO TABLE lt_param.
    ENDIF.
    DATA(lr_logs) = dyn_call( obj      = bal_cloud_db( )
                              name     = `LOAD_LOGS_VIA_FILTER`
                              arg      = lo_filter
                              arg_name = `FILTER`
                              t_param  = lt_param ).
    IF lr_logs IS NOT BOUND.
      RETURN.
    ENDIF.
    ASSIGN lr_logs->* TO <logs>.
    LOOP AT <logs> ASSIGNING <log>.
      lo_log ?= <log>.
      INSERT lo_log INTO TABLE result.
    ENDLOOP.

  ENDMETHOD.

  METHOD bal_cloud_db.

    result = dyn_call_obj( class_name = `CL_BALI_LOG_DB`
                           name       = `GET_INSTANCE` ).

  ENDMETHOD.

  METHOD bal_cloud_save.

    DATA(lt_param) = VALUE abap_parmbind_tab( ).
    DATA(lv_second) = second_db_connection.
    DATA(lv_job) = assign_to_job.
    IF lv_second = abap_true.
      INSERT VALUE #( name  = `USE_2ND_DB_CONNECTION`
                      kind  = cl_abap_objectdescr=>exporting
                      value = REF #( lv_second ) ) INTO TABLE lt_param.
    ENDIF.
    IF lv_job = abap_true.
      INSERT VALUE #( name  = `ASSIGN_TO_CURRENT_APPL_JOB`
                      kind  = cl_abap_objectdescr=>exporting
                      value = REF #( lv_job ) ) INTO TABLE lt_param.
    ENDIF.
    dyn_call( obj      = bal_cloud_db( )
              name     = `SAVE_LOG`
              arg      = log
              arg_name = `LOG`
              t_param  = lt_param ).

    " through a connection of its own the log is committed there - the
    " caller's work stays open
    IF with_commit = abap_true AND lv_second = abap_false.
      COMMIT WORK AND WAIT.
    ENDIF.

  ENDMETHOD.


  METHOD dyn_text.

    FIELD-SYMBOLS <value> TYPE any.

    SPLIT names AT `,` INTO TABLE DATA(lt_names).
    LOOP AT lt_names INTO DATA(lv_name).
      TRY.
          DATA(lr_value) = dyn_call( obj  = obj
                                     name = lv_name ).
          IF lr_value IS BOUND.
            ASSIGN lr_value->* TO <value>.
            result = |{ <value> }|.
            RETURN.
          ENDIF.
        CATCH cx_root ##NO_HANDLER.
      ENDTRY.
    ENDLOOP.

  ENDMETHOD.

  METHOD bal_cloud_stamp.

    " a packed time stamp or an ISO text - the digits in their order
    " (no regex: POSIX is deprecated, PCRE is not there before 7.55)
    DATA lv_digits TYPE string.
    DATA(lv_text) = CONV string( val ).
    DATA(lv_off) = 0.
    WHILE lv_off < strlen( lv_text ).
      IF lv_text+lv_off(1) CA `0123456789`.
        lv_digits = lv_digits && lv_text+lv_off(1).
      ENDIF.
      lv_off = lv_off + 1.
    ENDWHILE.
    IF strlen( lv_digits ) < 14.
      RETURN.
    ENDIF.
    IF strlen( lv_digits ) > 21.
      lv_digits = lv_digits(21).
    ENDIF.
    IF strlen( lv_digits ) > 14.
      result = |{ lv_digits(14) }.{ lv_digits+14 }|.
    ELSE.
      result = lv_digits.
    ENDIF.

  ENDMETHOD.

  METHOD bal_std_msg_add.

    DATA lv_fm    TYPE string.
    DATA lr_msg   TYPE REF TO data.
    DATA lv_msgty TYPE c LENGTH 1.
    DATA lv_text  TYPE c LENGTH 200.
    FIELD-SYMBOLS <msg>  TYPE any.
    FIELD-SYMBOLS <comp> TYPE any.

    LOOP AT t_log INTO DATA(ls_log).

      " a message without a type is information - BAL refuses it
      lv_msgty = COND #( WHEN ls_log-type IS INITIAL THEN `I` ELSE to_upper( ls_log-type ) ).

      IF ls_log-id IS NOT INITIAL AND ls_log-no IS NOT INITIAL.

        CREATE DATA lr_msg TYPE ('BAL_S_MSG').
        ASSIGN lr_msg->* TO <msg>.
        ASSIGN COMPONENT `MSGTY` OF STRUCTURE <msg> TO <comp>.
        <comp> = lv_msgty.
        ASSIGN COMPONENT `MSGID` OF STRUCTURE <msg> TO <comp>.
        <comp> = ls_log-id.
        ASSIGN COMPONENT `MSGNO` OF STRUCTURE <msg> TO <comp>.
        <comp> = ls_log-no.
        ASSIGN COMPONENT `MSGV1` OF STRUCTURE <msg> TO <comp>.
        <comp> = ls_log-v1.
        ASSIGN COMPONENT `MSGV2` OF STRUCTURE <msg> TO <comp>.
        <comp> = ls_log-v2.
        ASSIGN COMPONENT `MSGV3` OF STRUCTURE <msg> TO <comp>.
        <comp> = ls_log-v3.
        ASSIGN COMPONENT `MSGV4` OF STRUCTURE <msg> TO <comp>.
        <comp> = ls_log-v4.

        lv_fm = `BAL_LOG_MSG_ADD`.
        CALL FUNCTION lv_fm
          EXPORTING
            i_log_handle = handle
            i_s_msg      = <msg>
          EXCEPTIONS
            error_message = 2
            OTHERS        = 1.
        IF sy-subrc <> 0.
          RAISE EXCEPTION TYPE zabaputil_cx_util_util_error
            EXPORTING
              val = |BAL_LOG_MSG_ADD failed (sy-subrc { sy-subrc })|.
        ENDIF.

      ELSE.

        lv_text  = ls_log-text.
        lv_fm    = `BAL_LOG_MSG_ADD_FREE_TEXT`.
        CALL FUNCTION lv_fm
          EXPORTING
            i_log_handle = handle
            i_msgty      = lv_msgty
            i_text       = lv_text
          EXCEPTIONS
            error_message = 2
            OTHERS        = 1.
        IF sy-subrc <> 0.
          RAISE EXCEPTION TYPE zabaputil_cx_util_util_error
            EXPORTING
              val = |BAL_LOG_MSG_ADD_FREE_TEXT failed (sy-subrc { sy-subrc })|.
        ENDIF.

      ENDIF.

    ENDLOOP.

  ENDMETHOD.

  METHOD bal_cloud_read_items.

    FIELD-SYMBOLS <items> TYPE ANY TABLE.
    FIELD-SYMBOLS <entry> TYPE any.
    FIELD-SYMBOLS <item>  TYPE any.
    DATA lo_item TYPE REF TO object.

    DATA(lr_items) = dyn_call( obj  = log
                               name = `GET_ALL_ITEMS` ).
    ASSIGN lr_items->* TO <items>.
    LOOP AT <items> ASSIGNING <entry>.
      ASSIGN COMPONENT `ITEM` OF STRUCTURE <entry> TO <item>.
      IF sy-subrc <> 0 OR <item> IS INITIAL.
        CONTINUE.
      ENDIF.
      lo_item ?= <item>.
      " the getters are attributes of the released interfaces -
      " a method of the same purpose is the fallback
      DATA(ls_msg) = VALUE ty_s_msg(
          text = dyn_text( obj   = lo_item
                                 names = `GET_MESSAGE_TEXT` )
          type = dyn_text( obj   = lo_item
                                 names = `SEVERITY,GET_SEVERITY` )
          id   = dyn_text( obj   = lo_item
                                 names = `ID,MESSAGE_ID,GET_MESSAGE_ID` )
          no   = dyn_text( obj   = lo_item
                                 names = `NUMBER,MESSAGE_NUMBER,GET_MESSAGE_NUMBER` )
          v1   = dyn_text( obj   = lo_item
                                 names = `VARIABLE_1,GET_MESSAGE_VARIABLE_1` )
          v2   = dyn_text( obj   = lo_item
                                 names = `VARIABLE_2,GET_MESSAGE_VARIABLE_2` )
          v3   = dyn_text( obj   = lo_item
                                 names = `VARIABLE_3,GET_MESSAGE_VARIABLE_3` )
          v4   = dyn_text( obj   = lo_item
                                 names = `VARIABLE_4,GET_MESSAGE_VARIABLE_4` )
          timestampl = bal_cloud_stamp( dyn_text( obj   = lo_item
                                                        names = `TIMESTAMP,GET_TIMESTAMP` ) ) ).
      IF ls_msg-no CO `0123456789` AND ls_msg-no IS NOT INITIAL.
        ls_msg-no = |{ CONV i( ls_msg-no ) WIDTH = 3 ALIGN = RIGHT PAD = `0` }|.
      ENDIF.
      INSERT ls_msg INTO TABLE result.
    ENDLOOP.

  ENDMETHOD.

  METHOD bal_std_read_msgs.

    DATA lv_fm     TYPE string.
    DATA lr_single TYPE REF TO data.
    DATA lr_msgh   TYPE REF TO data.
    DATA lr_msg    TYPE REF TO data.
    " generic: the table kinds of the DDIC types BAL_T_LOGH / BAL_T_MSGH
    " are not ours to assume - a SORTED vs STANDARD mismatch is a dump
    FIELD-SYMBOLS <handle> TYPE any.
    FIELD-SYMBOLS <single> TYPE ANY TABLE.
    FIELD-SYMBOLS <msgh>   TYPE ANY TABLE.
    FIELD-SYMBOLS <mh>     TYPE any.
    FIELD-SYMBOLS <msg>    TYPE any.

    CREATE DATA lr_single TYPE ('BAL_T_LOGH').
    ASSIGN lr_single->* TO <single>.
    CREATE DATA lr_msgh TYPE ('BAL_T_MSGH').
    ASSIGN lr_msgh->* TO <msgh>.
    CREATE DATA lr_msg TYPE ('BAL_S_MSG').
    ASSIGN lr_msg->* TO <msg>.

    LOOP AT handles ASSIGNING <handle>.

      CLEAR <single>.
      INSERT <handle> INTO TABLE <single>.

      CLEAR <msgh>.
      lv_fm = `BAL_GLB_SEARCH_MSG`.
      CALL FUNCTION lv_fm
        EXPORTING
          i_t_log_handle = <single>
        IMPORTING
          e_t_msg_handle = <msgh>
        EXCEPTIONS
          error_message  = 2
          OTHERS         = 1.
      IF sy-subrc <> 0.
        CONTINUE.
      ENDIF.

      LOOP AT <msgh> ASSIGNING <mh>.
        CLEAR <msg>.
        lv_fm = `BAL_LOG_MSG_READ`.
        CALL FUNCTION lv_fm
          EXPORTING
            i_s_msg_handle = <mh>
          IMPORTING
            e_s_msg        = <msg>
          EXCEPTIONS
            error_message  = 2
            OTHERS         = 1.
        IF sy-subrc = 0.
          INSERT bal_std_map_msg( <msg> ) INTO TABLE result.
        ENDIF.
      ENDLOOP.

    ENDLOOP.

  ENDMETHOD.

  METHOD bal_std_load_handles.

    DATA lv_fm      TYPE string.
    DATA lr_filter  TYPE REF TO data.
    DATA lr_headers TYPE REF TO data.
    DATA lr_latest  TYPE REF TO data.
    DATA lr_newest  TYPE REF TO data.
    DATA lv_newest  TYPE string.
    DATA lv_key     TYPE string.
    FIELD-SYMBOLS <filter>  TYPE any.
    " generic: BALHDR_T and BAL_T_LOGH are typed STANDARD in bal_search and
    " bal_read - with SORTED here one of the two sides could only dump
    FIELD-SYMBOLS <headers> TYPE ANY TABLE.
    FIELD-SYMBOLS <latest>  TYPE ANY TABLE.
    FIELD-SYMBOLS <header>  TYPE any.
    FIELD-SYMBOLS <comp>    TYPE any.
    FIELD-SYMBOLS <handles> TYPE ANY TABLE.

    lr_filter = bal_std_build_filter( object    = object
                                      subobject = subobject
                                      id        = id ).
    ASSIGN lr_filter->* TO <filter>.

    CLEAR gr_bal_std_loaded.
    lr_headers = bal_std_search( <filter> ).
    IF lr_headers IS NOT BOUND.
      RETURN.
    ENDIF.
    ASSIGN lr_headers->* TO <headers>.

    " the newest log by date, time and number - BAL_DB_SEARCH does not
    " return them by age, and the first one was an arbitrary old log
    IF latest_only = abap_true AND lines( <headers> ) > 1.
      LOOP AT <headers> ASSIGNING <header>.
        CLEAR lv_key.
        ASSIGN COMPONENT `ALDATE` OF STRUCTURE <header> TO <comp>.
        IF sy-subrc = 0.
          lv_key = |{ <comp> }|.
        ENDIF.
        ASSIGN COMPONENT `ALTIME` OF STRUCTURE <header> TO <comp>.
        IF sy-subrc = 0.
          lv_key = |{ lv_key }{ <comp> }|.
        ENDIF.
        ASSIGN COMPONENT `LOGNUMBER` OF STRUCTURE <header> TO <comp>.
        IF sy-subrc = 0.
          lv_key = |{ lv_key }{ <comp> }|.
        ENDIF.
        IF lr_newest IS NOT BOUND OR lv_key > lv_newest.
          lv_newest = lv_key.
          lr_newest = REF #( <header> ).
        ENDIF.
      ENDLOOP.
      CREATE DATA lr_latest TYPE ('BALHDR_T').
      ASSIGN lr_latest->* TO <latest>.
      ASSIGN lr_newest->* TO <header>.
      INSERT <header> INTO TABLE <latest>.
      ASSIGN lr_latest->* TO <headers>.
    ENDIF.

    CREATE DATA result TYPE ('BAL_T_LOGH').
    ASSIGN result->* TO <handles>.

    lv_fm = `BAL_DB_LOAD`.
    CALL FUNCTION lv_fm
      EXPORTING
        i_t_log_header = <headers>
      IMPORTING
        e_t_log_handle = <handles>
      EXCEPTIONS
        error_message  = 2
        OTHERS         = 1.
    IF sy-subrc <> 0.
      RAISE EXCEPTION TYPE zabaputil_cx_util_util_error
        EXPORTING
          val = |BAL_DB_LOAD failed (sy-subrc { sy-subrc })|.
    ENDIF.

    " what this call loaded: a read takes exactly these out of memory again
    CREATE DATA gr_bal_std_loaded TYPE ('BAL_T_LOGH').
    ASSIGN gr_bal_std_loaded->* TO FIELD-SYMBOL(<loaded>).
    <loaded> = <handles>.

    " a log already in memory (written or read before in this session) is
    " not loaded again and its handle is not returned - it comes from the
    " header, or the log would be missing from bal_read and bal_update
    " would create a second one
    LOOP AT <headers> ASSIGNING <header>.
      ASSIGN COMPONENT `LOG_HANDLE` OF STRUCTURE <header> TO <comp>.
      IF sy-subrc <> 0 OR <comp> IS INITIAL.
        CONTINUE.
      ENDIF.
      DATA(lv_found) = abap_false.
      LOOP AT <handles> ASSIGNING FIELD-SYMBOL(<known>).
        IF <known> = <comp>.
          lv_found = abap_true.
          EXIT.
        ENDIF.
      ENDLOOP.
      IF lv_found = abap_false.
        INSERT <comp> INTO TABLE <handles>.
      ENDIF.
    ENDLOOP.

  ENDMETHOD.

  METHOD bal_std_save.

    DATA lv_fm     TYPE string.
    DATA lv_second TYPE c LENGTH 1.

    lv_second = second_db_connection.
    lv_fm = `BAL_DB_SAVE`.
    CALL FUNCTION lv_fm
      EXPORTING
        i_t_log_handle       = handles
        i_2th_connection     = lv_second
        i_2th_connect_commit = lv_second
      EXCEPTIONS
        error_message        = 2
        OTHERS               = 1.
    IF sy-subrc <> 0.
      RAISE EXCEPTION TYPE zabaputil_cx_util_util_error
        EXPORTING
          val = |BAL_DB_SAVE failed (sy-subrc { sy-subrc })|.
    ENDIF.
    IF with_commit = abap_true AND second_db_connection = abap_false.
      COMMIT WORK AND WAIT.
    ENDIF.

  ENDMETHOD.

  METHOD bal_std_search.

    DATA lv_fm TYPE string.
    FIELD-SYMBOLS <headers> TYPE ANY TABLE.

    CREATE DATA result TYPE ('BALHDR_T').
    ASSIGN result->* TO <headers>.

    lv_fm = `BAL_DB_SEARCH`.
    CALL FUNCTION lv_fm
      EXPORTING
        i_s_log_filter     = filter
      IMPORTING
        e_t_log_header     = <headers>
      EXCEPTIONS
        log_not_found      = 1
        no_filter_criteria = 2
        error_message      = 3
        OTHERS             = 4.
    DATA(lv_subrc) = sy-subrc.
    " LOG_NOT_FOUND: nothing matches the filter. Every other failure is a
    " search that was not made - it read as "no log", and a delete then
    " deleted nothing without a word
    IF lv_subrc = 2.
      RAISE EXCEPTION TYPE zabaputil_cx_util_util_error
        EXPORTING
          val = `BAL_DB_SEARCH failed: no filter criteria - give an object, a subobject, an id, a date or a user`.
    ELSEIF lv_subrc > 2.
      RAISE EXCEPTION TYPE zabaputil_cx_util_util_error
        EXPORTING
          val = |BAL_DB_SEARCH failed (sy-subrc { lv_subrc })|.
    ENDIF.
    IF lv_subrc <> 0 OR <headers> IS INITIAL.
      CLEAR result.
    ENDIF.

  ENDMETHOD.


  METHOD bal_std_build_filter.

    FIELD-SYMBOLS <filter> TYPE any.

    CREATE DATA result TYPE ('BAL_S_LFIL').
    ASSIGN result->* TO <filter>.

    bal_std_filter_add( EXPORTING comp   = `OBJECT`
                                  value  = object
                        CHANGING  filter = <filter> ).
    bal_std_filter_add( EXPORTING comp   = `SUBOBJECT`
                                  value  = subobject
                        CHANGING  filter = <filter> ).
    bal_std_filter_add( EXPORTING comp   = `EXTNUMBER`
                                  value  = id
                        CHANGING  filter = <filter> ).

  ENDMETHOD.

  METHOD bal_std_filter_add.

    DATA lr_line TYPE REF TO data.
    FIELD-SYMBOLS <range> TYPE STANDARD TABLE.
    FIELD-SYMBOLS <line>  TYPE any.
    FIELD-SYMBOLS <comp>  TYPE any.

    IF value IS INITIAL.
      RETURN.
    ENDIF.

    ASSIGN COMPONENT comp OF STRUCTURE filter TO <range>.
    IF sy-subrc <> 0.
      RETURN.
    ENDIF.

    CREATE DATA lr_line LIKE LINE OF <range>.
    ASSIGN lr_line->* TO <line>.
    ASSIGN COMPONENT `SIGN` OF STRUCTURE <line> TO <comp>.
    <comp> = `I`.
    ASSIGN COMPONENT `OPTION` OF STRUCTURE <line> TO <comp>.
    <comp> = option.
    ASSIGN COMPONENT `LOW` OF STRUCTURE <line> TO <comp>.
    <comp> = value.
    IF high IS NOT INITIAL.
      ASSIGN COMPONENT `HIGH` OF STRUCTURE <line> TO <comp>.
      <comp> = high.
    ENDIF.
    INSERT <line> INTO TABLE <range>.

  ENDMETHOD.

  METHOD bal_std_map_msg.

    FIELD-SYMBOLS <comp> TYPE any.

    ASSIGN COMPONENT `MSGTY` OF STRUCTURE msg TO <comp>.
    IF sy-subrc = 0.
      result-type = <comp>.
    ENDIF.
    ASSIGN COMPONENT `MSGID` OF STRUCTURE msg TO <comp>.
    IF sy-subrc = 0.
      result-id = <comp>.
    ENDIF.
    ASSIGN COMPONENT `MSGNO` OF STRUCTURE msg TO <comp>.
    IF sy-subrc = 0.
      result-no = <comp>.
    ENDIF.
    ASSIGN COMPONENT `MSGV1` OF STRUCTURE msg TO <comp>.
    IF sy-subrc = 0.
      result-v1 = <comp>.
    ENDIF.
    ASSIGN COMPONENT `MSGV2` OF STRUCTURE msg TO <comp>.
    IF sy-subrc = 0.
      result-v2 = <comp>.
    ENDIF.
    ASSIGN COMPONENT `MSGV3` OF STRUCTURE msg TO <comp>.
    IF sy-subrc = 0.
      result-v3 = <comp>.
    ENDIF.
    ASSIGN COMPONENT `MSGV4` OF STRUCTURE msg TO <comp>.
    IF sy-subrc = 0.
      result-v4 = <comp>.
    ENDIF.
    ASSIGN COMPONENT `TIME_STMP` OF STRUCTURE msg TO <comp>.
    IF sy-subrc = 0.
      result-timestampl = <comp>.
    ENDIF.
    " the problem class of the message (1 very important ... 4 additional
    " information, initial: none given) - ty_s_msg has no field for it, so
    " it travels in the meta data, also when it is initial
    ASSIGN COMPONENT `PROBCLASS` OF STRUCTURE msg TO <comp>.
    IF sy-subrc = 0.
      INSERT VALUE #( n = `PROBCLASS`
                      v = condense( CONV string( <comp> ) ) ) INTO TABLE result-t_meta.
    ENDIF.

    " text_get types the variables as the message needs them - the
    " module got the strings of ty_s_msg
    IF result-id IS INITIAL.
      result-text = result-v1.
    ELSE.
      result-text = text_get( msgid = result-id
                              msgno = result-no
                              v1    = result-v1
                              v2    = result-v2
                              v3    = result-v3
                              v4    = result-v4 ).
    ENDIF.

  ENDMETHOD.


  METHOD auth_check.

    DATA lv_object   TYPE c LENGTH 10.
    DATA lv_field    TYPE c LENGTH 10.
    DATA lv_value    TYPE c LENGTH 40.
    DATA lv_activity TYPE c LENGTH 2.

    lv_object   = object.
    lv_field    = field.
    lv_value    = value.
    lv_activity = activity.

    " an object without the field ACTVT (S_ADMI_FCD, S_TCODE) is checked
    " with an empty activity - naming a field the object does not have is
    " a failed check, never a granted one
    IF lv_activity IS INITIAL.
      AUTHORITY-CHECK OBJECT lv_object
        ID lv_field FIELD lv_value.
    ELSE.
      AUTHORITY-CHECK OBJECT lv_object
        ID lv_field FIELD lv_value
        ID 'ACTVT' FIELD lv_activity.
    ENDIF.

    result = xsdbool( sy-subrc = 0 ).

  ENDMETHOD.


  METHOD text_get.

    DATA lv_msgid TYPE c LENGTH 20.
    DATA lv_msgno TYPE n LENGTH 3.
    DATA lv_msgv1 TYPE c LENGTH 50.
    DATA lv_msgv2 TYPE c LENGTH 50.
    DATA lv_msgv3 TYPE c LENGTH 50.
    DATA lv_msgv4 TYPE c LENGTH 50.
    DATA lv_langu TYPE c LENGTH 1.
    DATA lv_text  TYPE c LENGTH 73.

    lv_msgid = msgid.
    lv_msgno = msgno.
    lv_msgv1 = v1.
    lv_msgv2 = v2.
    lv_msgv3 = v3.
    lv_msgv4 = v4.
    " a two-letter ISO code is the ERP key first: moved as it is, `ES` was
    " cut to `E` and read the English text
    lv_langu = sys_langu( langu ).

    " another language than the logon one: the text from T100, the
    " variables put in as MESSAGE does (&1..&4, or & in their order)
    IF lv_langu IS NOT INITIAL AND lv_langu <> sy-langu AND check_abap_cloud( ) = abap_false.
      TRY.
          DATA(lv_tab) = `T100`.
          SELECT SINGLE text FROM (lv_tab)
            WHERE sprsl = @lv_langu AND arbgb = @lv_msgid AND msgnr = @lv_msgno
            INTO @lv_text.
          IF sy-subrc = 0.
            result = lv_text.
            DATA(lt_var) = VALUE string_table( ( condense( lv_msgv1 ) ) ( condense( lv_msgv2 ) )
                                               ( condense( lv_msgv3 ) ) ( condense( lv_msgv4 ) ) ).
            IF result CS `&1` OR result CS `&2` OR result CS `&3` OR result CS `&4`.
              LOOP AT lt_var INTO DATA(lv_var).
                result = replace( val  = result
                                  sub  = |&{ sy-tabix }|
                                  with = lv_var
                                  occ  = 0 ).
              ENDLOOP.
            ELSE.
              LOOP AT lt_var INTO lv_var.
                result = replace( val  = result
                                  sub  = `&`
                                  with = lv_var ).
              ENDLOOP.
            ENDIF.
            RETURN.
          ENDIF.
        CATCH cx_root ##NO_HANDLER.
      ENDTRY.
    ENDIF.

    " MESSAGE ... INTO builds the text on every release and on ABAP Cloud,
    " where MESSAGE_TEXT_BUILD is not released
    TRY.
        MESSAGE ID lv_msgid TYPE `I` NUMBER lv_msgno
                WITH lv_msgv1 lv_msgv2 lv_msgv3 lv_msgv4
                INTO result.
      CATCH cx_root ##NO_HANDLER.
    ENDTRY.

    IF result IS INITIAL.
      result = |{ lv_msgid } { lv_msgno }: { lv_msgv1 } { lv_msgv2 } { lv_msgv3 } { lv_msgv4 }|.
    ENDIF.

  ENDMETHOD.


  METHOD cal_get_weekday.

    " 1900-01-01 was a Monday, so the day distance modulo 7 yields the weekday
    DATA(lv_days) = date - CONV d( `19000101` ).
    result = lv_days MOD 7 + 1.

  ENDMETHOD.


  METHOD cal_is_weekend.

    result = xsdbool( cal_get_weekday( date ) >= 6 ).

  ENDMETHOD.

  METHOD cal_is_workday.

    CONSTANTS lc_runtime TYPE string VALUE `CL_FHC_CALENDAR_RUNTIME`.

    DATA lv_function TYPE string VALUE `DATE_CHECK_WORKINGDAY`.
    DATA lt_param    TYPE abap_func_parmbind_tab.
    FIELD-SYMBOLS <flag> TYPE any.

    IF calendar_id IS INITIAL.
      result = xsdbool( cal_is_weekend( date ) = abap_false ).
      RETURN.
    ENDIF.

    DATA(lv_calendar) = c_trim_upper( calendar_id ).
    IF lv_calendar IS INITIAL.
      result = xsdbool( cal_is_weekend( date ) = abap_false ).
      RETURN.
    ENDIF.
    IF date IS INITIAL.
      x_raise( `cal_is_workday: the date is missing` ).
    ENDIF.

    TRY.
        " the calendar runtime, released for ABAP Cloud
        IF rtti_check_class_exists( lc_runtime ) = abap_true.
          DATA(lo_calendar) = dyn_call_obj( class_name = lc_runtime
                                            name       = `CREATE_FACTORYCALENDAR_RUNTIME`
                                            arg        = lv_calendar ).
          DATA(lr_workday) = dyn_call( obj  = lo_calendar
                                       name = `IS_DATE_WORKINGDAY`
                                       arg  = date ).
          ASSIGN lr_workday->* TO <flag>.
          result = xsdbool( <flag> IS NOT INITIAL ).
          RETURN.
        ENDIF.

        x_raise_on_cloud( `cal_is_workday` ).

        DATA(lt_interface) = sys_fm_get_interface( lv_function ).
        sys_fm_bind( EXPORTING function    = lv_function
                               t_interface = lt_interface
                               name        = `DATE`
                               value       = date
                     CHANGING  t_param     = lt_param ).
        sys_fm_bind( EXPORTING function    = lv_function
                               t_interface = lt_interface
                               name        = `FACTORY_CALENDAR_ID`
                               value       = lv_calendar
                     CHANGING  t_param     = lt_param ).
        " the type of the message the module sends with an exception - none
        " reaches the user, the exceptions are caught below
        sys_fm_bind( EXPORTING function    = lv_function
                               t_interface = lt_interface
                               name        = `MESSAGE_TYPE`
                               value       = `I`
                     CHANGING  t_param     = lt_param ).
        sys_fm_bind_missing( EXPORTING function    = lv_function
                                       t_interface = lt_interface
                             CHANGING  t_param     = lt_param ).

        DATA(lt_exception) = VALUE abap_func_excpbind_tab( ( name = `DATE_AFTER_RANGE`           value = 1 )
                                                            ( name = `DATE_BEFORE_RANGE`          value = 2 )
                                                            ( name = `DATE_INVALID`               value = 3 )
                                                            ( name = `DATE_NO_WORKINGDAY`         value = 4 )
                                                            ( name = `FACTORY_CALENDAR_NOT_FOUND` value = 5 )
                                                            ( name = `MESSAGE_TYPE_INVALID`       value = 6 )
                                                            ( name = `ERROR_MESSAGE`              value = 7 )
                                                            ( name = `OTHERS`                     value = 8 ) ).
        DATA(lv_subrc) = sys_fm_call( function    = lv_function
                                      t_param     = lt_param
                                      t_exception = lt_exception ).
        " DATE_NO_WORKINGDAY is the answer, not an error
        IF lv_subrc = 4.
          result = abap_false.
          RETURN.
        ENDIF.
        sys_fm_raise_subrc( function    = lv_function
                            subrc       = lv_subrc
                            t_exception = lt_exception ).
        result = abap_true.

      CATCH zabaputil_cx_util_util_error INTO DATA(lx).
        RAISE EXCEPTION lx.
      CATCH cx_root INTO DATA(x).
        RAISE EXCEPTION TYPE zabaputil_cx_util_util_error
          EXPORTING
            val = x.
    ENDTRY.

  ENDMETHOD.

  METHOD cal_add_workdays.

    DATA(lv_remaining) = abs( days ).
    DATA(lv_step) = COND i( WHEN days < 0 THEN -1 ELSE 1 ).

    " as cal_count_workdays: an initial date or 20240230 is no day to count
    " on from
    IF check_is_date_valid( |{ date(4) }-{ date+4(2) }-{ date+6(2) }| ) = abap_false.
      RAISE EXCEPTION TYPE zabaputil_cx_util_util_error
        EXPORTING
          val = |CAL_ADD_WORKDAYS: invalid date { date }|.
    ENDIF.

    result = date.
    WHILE lv_remaining > 0.
      result = result + lv_step.
      " a step out of the calendar leaves the date initial: forward the count
      " went on from 01.01.0001, backward the loop never ended
      IF result IS INITIAL.
        RAISE EXCEPTION TYPE zabaputil_cx_util_util_error
          EXPORTING
            val = |CAL_ADD_WORKDAYS: { days } working days from { date } leave the calendar|.
      ENDIF.
      IF cal_is_workday( date = result calendar_id = calendar_id ) = abap_true.
        lv_remaining = lv_remaining - 1.
      ENDIF.
    ENDWHILE.

  ENDMETHOD.

  METHOD cal_count_workdays.

    " a date field takes any eight characters: with 20240230 or an initial
    " date the loop below never met date_to and ran forever, or for
    " hundreds of thousands of days
    IF check_is_date_valid( |{ date_from(4) }-{ date_from+4(2) }-{ date_from+6(2) }| ) = abap_false
        OR check_is_date_valid( |{ date_to(4) }-{ date_to+4(2) }-{ date_to+6(2) }| ) = abap_false.
      RAISE EXCEPTION TYPE zabaputil_cx_util_util_error
        EXPORTING
          val = |CAL_COUNT_WORKDAYS: invalid date { date_from } or { date_to }|.
    ENDIF.

    DATA(lv_date) = date_from.
    IF date_to >= date_from.
      WHILE lv_date < date_to.
        lv_date = lv_date + 1.
        IF cal_is_workday( date = lv_date calendar_id = calendar_id ) = abap_true.
          result = result + 1.
        ENDIF.
      ENDWHILE.
    ELSE.
      WHILE lv_date > date_to.
        lv_date = lv_date - 1.
        IF cal_is_workday( date = lv_date calendar_id = calendar_id ) = abap_true.
          result = result + 1.
        ENDIF.
      ENDWHILE.
    ENDIF.

  ENDMETHOD.

  METHOD conv_get_xlsx_by_itab.

    " One worksheet as XML, zipped with the four parts a workbook needs
    " (zip_pack: CL_ABAP_ZIP, released on ABAP Cloud and there on every
    " release down to 7.02). Ported from abap-cloud-gui's ALV export, with
    " its escaping: c_escape_xml drops the control characters XML 1.0
    " forbids - a legacy text carries them, and spreadsheet "repairs" a workbook
    " with one - and xml:space keeps leading and trailing blanks
    CONSTANTS lc_xml      TYPE string VALUE `<?xml version="1.0" encoding="UTF-8" standalone="yes"?>`.
    CONSTANTS lc_main     TYPE string VALUE `http://schemas.openxmlformats.org/spreadsheetml/2006/main`.
    CONSTANTS lc_rel      TYPE string VALUE `http://schemas.openxmlformats.org/officeDocument/2006/relationships`.
    CONSTANTS lc_pkg_rel  TYPE string VALUE `http://schemas.openxmlformats.org/package/2006/relationships`.
    CONSTANTS lc_ct       TYPE string VALUE `application/vnd.openxmlformats-officedocument.spreadsheetml`.
    TYPES:
      BEGIN OF ty_s_col,
        name TYPE string,
        kind TYPE string,
      END OF ty_s_col.
    DATA lt_col  TYPE STANDARD TABLE OF ty_s_col WITH EMPTY KEY.
    DATA lt_xml  TYPE string_table.
    DATA lt_cell TYPE string_table.
    DATA lv_date TYPE d.
    DATA lv_time TYPE t.
    DATA lv_text TYPE string.
    FIELD-SYMBOLS <row>  TYPE any.
    FIELD-SYMBOLS <cell> TYPE any.

    " the columns, decided once from the line type: the included view, so
    " that an include gives its fields, not one nameless column
    DATA(lo_table) = CAST cl_abap_tabledescr( cl_abap_typedescr=>describe_by_data( val ) ).
    DATA(lo_line) = lo_table->get_table_line_type( ).
    DATA(lv_elementary) = xsdbool( lo_line->kind <> cl_abap_typedescr=>kind_struct ).
    IF lv_elementary = abap_true.
      INSERT VALUE #( name = `TABLE_LINE`
                      kind = xlsx_get_column_kind( lo_line ) ) INTO TABLE lt_col.
    ELSE.
      DATA(lt_comp) = CAST cl_abap_structdescr( lo_line )->get_included_view( ).
      LOOP AT lt_comp REFERENCE INTO DATA(lr_comp).
        INSERT VALUE #( name = lr_comp->name
                        kind = xlsx_get_column_kind( lr_comp->type ) ) INTO TABLE lt_col.
      ENDLOOP.
    ENDIF.

    INSERT |{ lc_xml }<worksheet xmlns="{ lc_main }"><sheetData>| INTO TABLE lt_xml.
    LOOP AT lt_col REFERENCE INTO DATA(lr_col).
      INSERT xlsx_get_text_cell( lr_col->name ) INTO TABLE lt_cell.
    ENDLOOP.
    INSERT |<row>{ concat_lines_of( lt_cell ) }</row>| INTO TABLE lt_xml.

    LOOP AT val ASSIGNING <row>.
      CLEAR lt_cell.
      LOOP AT lt_col REFERENCE INTO lr_col.
        IF lr_col->kind IS INITIAL.
          INSERT `<c/>` INTO TABLE lt_cell.
          CONTINUE.
        ENDIF.
        IF lv_elementary = abap_true.
          ASSIGN <row> TO <cell>.
        ELSE.
          ASSIGN COMPONENT lr_col->name OF STRUCTURE <row> TO <cell>.
        ENDIF.
        CASE lr_col->kind.
          WHEN `N`.
            " a string template writes the sign in front and a period
            " as decimal separator, without thousands separators - the
            " number format of the file, whatever the user's settings
            INSERT |<c><v>{ <cell> }</v></c>| INTO TABLE lt_cell.
          WHEN `D`.
            lv_date = <cell>.
            CLEAR lv_text.
            IF lv_date IS NOT INITIAL.
              lv_text = |{ lv_date(4) }-{ lv_date+4(2) }-{ lv_date+6(2) }|.
            ENDIF.
            INSERT xlsx_get_text_cell( lv_text ) INTO TABLE lt_cell.
          WHEN `T`.
            lv_time = <cell>.
            INSERT xlsx_get_text_cell( |{ lv_time(2) }:{ lv_time+2(2) }:{ lv_time+4(2) }| ) INTO TABLE lt_cell.
          WHEN OTHERS.
            INSERT xlsx_get_text_cell( |{ <cell> }| ) INTO TABLE lt_cell.
        ENDCASE.
      ENDLOOP.
      INSERT |<row>{ concat_lines_of( lt_cell ) }</row>| INTO TABLE lt_xml.
    ENDLOOP.
    INSERT `</sheetData></worksheet>` INTO TABLE lt_xml.

    DATA(lt_files) = VALUE ty_t_zip_file(
        ( name    = `[Content_Types].xml`
          content = conv_get_xstring_by_string(
                        |{ lc_xml }<Types xmlns="http://schemas.openxmlformats.org/package/2006/content-types">|
                     && |<Default Extension="rels" ContentType="application/vnd.openxmlformats-package.relationships+xml"/>|
                     && |<Default Extension="xml" ContentType="application/xml"/>|
                     && |<Override PartName="/xl/workbook.xml" ContentType="{ lc_ct }.sheet.main+xml"/>|
                     && |<Override PartName="/xl/worksheets/sheet1.xml" ContentType="{ lc_ct }.worksheet+xml"/>|
                     && |</Types>| ) )
        ( name    = `_rels/.rels`
          content = conv_get_xstring_by_string(
                        |{ lc_xml }<Relationships xmlns="{ lc_pkg_rel }">|
                     && |<Relationship Id="rId1" Type="{ lc_rel }/officeDocument" Target="xl/workbook.xml"/>|
                     && |</Relationships>| ) )
        ( name    = `xl/workbook.xml`
          content = conv_get_xstring_by_string(
                        |{ lc_xml }<workbook xmlns="{ lc_main }" xmlns:r="{ lc_rel }">|
                     && |<sheets><sheet name="Sheet1" sheetId="1" r:id="rId1"/></sheets></workbook>| ) )
        ( name    = `xl/_rels/workbook.xml.rels`
          content = conv_get_xstring_by_string(
                        |{ lc_xml }<Relationships xmlns="{ lc_pkg_rel }">|
                     && |<Relationship Id="rId1" Type="{ lc_rel }/worksheet" Target="worksheets/sheet1.xml"/>|
                     && |</Relationships>| ) )
        ( name    = `xl/worksheets/sheet1.xml`
          content = conv_get_xstring_by_string( concat_lines_of( lt_xml ) ) ) ).

    result = zip_pack( lt_files ).

  ENDMETHOD.

  METHOD xlsx_get_column_kind.

    IF type->kind <> cl_abap_typedescr=>kind_elem.
      RETURN.
    ENDIF.
    IF type->type_kind = cl_abap_typedescr=>typekind_date.
      result = `D`.
    ELSEIF type->type_kind = cl_abap_typedescr=>typekind_time.
      result = `T`.
    ELSEIF rtti_check_typekind_number( type->type_kind ) = abap_true.
      result = `N`.
    ELSE.
      " a NUMC is text - its leading zeros are the point of it
      result = `S`.
    ENDIF.

  ENDMETHOD.

  METHOD xlsx_get_text_cell.

    IF val IS INITIAL.
      result = `<c/>`.
      RETURN.
    ENDIF.
    result = |<c t="inlineStr"><is><t xml:space="preserve">{ c_escape_xml( val ) }</t></is></c>|.

  ENDMETHOD.


  METHOD zip_pack.

    DATA lo_zip TYPE REF TO object.

    TRY.

        CREATE OBJECT lo_zip TYPE ('CL_ABAP_ZIP').
        LOOP AT files INTO DATA(ls_file).
          CALL METHOD lo_zip->('ADD')
            EXPORTING
              name    = ls_file-name
              content = ls_file-content.
        ENDLOOP.
        CALL METHOD lo_zip->('SAVE')
          RECEIVING
            zip = result.

      CATCH cx_root INTO DATA(x).
        RAISE EXCEPTION TYPE zabaputil_cx_util_util_error EXPORTING val = x.
    ENDTRY.

  ENDMETHOD.

  METHOD xml_reader_create.

    TRY.
        " no option set: as it comes, the reader reports a text of blanks
        " only where it is the whole content of an element and leaves out
        " the indentation between two elements - what a caller wants
        result = cl_sxml_string_reader=>create( val ).
      CATCH cx_root INTO DATA(x).
        RAISE EXCEPTION TYPE zabaputil_cx_util_util_error
          EXPORTING
            val      = `XML_READER_ERROR - the document cannot be read`
            previous = x.
    ENDTRY.

  ENDMETHOD.

  METHOD xml_reader_next.

    DATA lo_reader TYPE REF TO if_sxml_reader.

    CLEAR kind.
    CLEAR name.
    CLEAR value.
    CLEAR t_attribute.

    TRY.
        lo_reader ?= reader.
        lo_reader->next_node( ).

        CASE lo_reader->node_type.
          WHEN if_sxml_node=>co_nt_element_open.
            kind = cs_xml_node-open.
            name = lo_reader->name.
            IF t_attribute IS SUPPLIED.
              " next_attribute( ) walks the attributes of the element the
              " reader stands on and leaves the attribute kind behind the
              " last one - the way that is there since 7.02
              DO.
                lo_reader->next_attribute( ).
                IF lo_reader->node_type <> if_sxml_node=>co_nt_attribute.
                  EXIT.
                ENDIF.
                INSERT VALUE #( name  = lo_reader->name
                                value = lo_reader->value ) INTO TABLE t_attribute.
              ENDDO.
            ENDIF.
          WHEN if_sxml_node=>co_nt_element_close.
            kind = cs_xml_node-close.
            name = lo_reader->name.
          WHEN if_sxml_node=>co_nt_value.
            kind = cs_xml_node-value.
            value = lo_reader->value.
          WHEN OTHERS.
            " co_nt_final, and whatever a later release may add
            kind = cs_xml_node-end.
        ENDCASE.

      CATCH cx_root INTO DATA(x).
        RAISE EXCEPTION TYPE zabaputil_cx_util_util_error
          EXPORTING
            val      = `XML_READER_ERROR - the document is not well-formed XML`
            previous = x.
    ENDTRY.

  ENDMETHOD.


  METHOD zip_load.

    CONSTANTS lc_signature TYPE x LENGTH 2 VALUE '504B'.
    DATA lv_error TYPE string.

    IF xstrlen( val ) < 4 OR val(2) <> lc_signature.
      RAISE EXCEPTION TYPE zabaputil_cx_util_util_error
        EXPORTING
          val = `ZIP_PARSE_ERROR - the data is no ZIP archive`.
    ENDIF.

    TRY.
        CREATE OBJECT result TYPE ('CL_ABAP_ZIP').
        " a broken archive is reported with a classic exception, which
        " would end the program with a dump
        CALL METHOD result->('LOAD')
          EXPORTING
            zip             = val
          EXCEPTIONS
            zip_parse_error = 1
            OTHERS          = 2.
        IF sy-subrc <> 0.
          lv_error = `ZIP_PARSE_ERROR - the data is no ZIP archive`.
        ENDIF.
      CATCH cx_root INTO DATA(x).
        RAISE EXCEPTION TYPE zabaputil_cx_util_util_error
          EXPORTING
            val      = `ZIP_PARSE_ERROR - the ZIP archive cannot be read`
            previous = x.
    ENDTRY.
    IF lv_error IS NOT INITIAL.
      CLEAR result.
      RAISE EXCEPTION TYPE zabaputil_cx_util_util_error
        EXPORTING
          val = lv_error.
    ENDIF.

  ENDMETHOD.

  METHOD zip_names.

    FIELD-SYMBOLS <files> TYPE ANY TABLE.
    FIELD-SYMBOLS <file>  TYPE any.
    FIELD-SYMBOLS <name>  TYPE any.

    ASSIGN zip->('FILES') TO <files>.
    IF <files> IS NOT ASSIGNED.
      RETURN.
    ENDIF.
    LOOP AT <files> ASSIGNING <file>.
      ASSIGN COMPONENT `NAME` OF STRUCTURE <file> TO <name>.
      INSERT CONV string( <name> ) INTO TABLE result.
    ENDLOOP.

  ENDMETHOD.

  METHOD zip_get.

    DATA lv_name TYPE string.

    lv_name = name.
    TRY.
        CALL METHOD zip->('GET')
          EXPORTING
            name                    = lv_name
          IMPORTING
            content                 = result
          EXCEPTIONS
            zip_index_error         = 1
            zip_decompression_error = 2
            OTHERS                  = 3.
        DATA(lv_subrc) = sy-subrc.
      CATCH cx_root INTO DATA(x).
        RAISE EXCEPTION TYPE zabaputil_cx_util_util_error
          EXPORTING
            val      = |ZIP_PARSE_ERROR - the file { lv_name } of the archive cannot be unpacked|
            previous = x.
    ENDTRY.
    IF lv_subrc <> 0.
      CLEAR result.
      RAISE EXCEPTION TYPE zabaputil_cx_util_util_error
        EXPORTING
          val = |ZIP_PARSE_ERROR - the file { lv_name } of the archive cannot be unpacked|.
    ENDIF.

  ENDMETHOD.


  METHOD c_get_codepoints.

    DATA lv_x     TYPE xstring.
    DATA lv_byte  TYPE i.
    DATA lv_cp    TYPE i.
    DATA lv_more  TYPE i.
    DATA lv_off   TYPE i.
    DATA lv_high  TYPE i.
    DATA lv_lines TYPE i.

    " the UTF-8 bytes, decoded by hand: the one conversion every release
    " and the transpiler have, and no character-code API is needed
    lv_x = conv_get_xstring_by_string( CONV string( val ) ).
    DATA(lv_len) = xstrlen( lv_x ).

    WHILE lv_off < lv_len.

      lv_byte = lv_x+lv_off(1).
      lv_off = lv_off + 1.
      IF lv_byte < 128.
        lv_cp = lv_byte.
        lv_more = 0.
      ELSEIF lv_byte < 224.
        lv_cp = lv_byte MOD 32.
        lv_more = 1.
      ELSEIF lv_byte < 240.
        lv_cp = lv_byte MOD 16.
        lv_more = 2.
      ELSE.
        lv_cp = lv_byte MOD 8.
        lv_more = 3.
      ENDIF.

      DO lv_more TIMES.
        IF lv_off >= lv_len.
          EXIT.
        ENDIF.
        lv_byte = lv_x+lv_off(1).
        lv_off = lv_off + 1.
        lv_cp = lv_cp * 64 + ( lv_byte MOD 64 ).
      ENDDO.

      " a converter that writes a surrogate pair as two three-byte
      " sequences (CESU-8): the low half joins the high half before it
      IF lv_cp >= 56320 AND lv_cp <= 57343 AND lv_high > 0.
        lv_cp = 65536 + ( lv_high - 55296 ) * 1024 + ( lv_cp - 56320 ).
        lv_lines = lines( result ).
        DELETE result INDEX lv_lines.
      ENDIF.
      IF lv_cp >= 55296 AND lv_cp <= 56319.
        lv_high = lv_cp.
      ELSE.
        lv_high = 0.
      ENDIF.

      INSERT lv_cp INTO TABLE result.

    ENDWHILE.

  ENDMETHOD.

  METHOD c_escape_html.

    " the ampersand first: escaping it afterwards would hit the ones the
    " replacements below have just written. The common value carries none
    " of the five characters - skip the copies then
    result = val.
    IF result NA `&<>"'`.
      RETURN.
    ENDIF.
    result = replace( val = result sub = `&` with = `&amp;` occ = 0 ).
    result = replace( val = result sub = `<` with = `&lt;` occ = 0 ).
    result = replace( val = result sub = `>` with = `&gt;` occ = 0 ).
    result = replace( val = result sub = `"` with = `&quot;` occ = 0 ).
    result = replace( val = result sub = `'` with = `&#39;` occ = 0 ).

  ENDMETHOD.

  METHOD c_escape_json.
    " U+0000 included - RFC 8259 asks for every character below U+0020, and
    " a raw NUL out of a binary-to-text conversion made JSON.parse refuse
    " the whole document
    CONSTANTS lc_ctrl_hex TYPE string VALUE `0001020304050607080B0C0E0F101112131415161718191A1B1C1D1E1F`.

    IF gv_json_specials IS INITIAL.
      TRY.
          gv_json_ctrl = conv_get_string_by_xstring( CONV xstring( lc_ctrl_hex ) ).
        CATCH zabaputil_cx_util_util_error.
          " no codepage API here: the control characters pass as they did
          " before, the five common characters are escaped all the same -
          " an escape must not fail where it used to work
          CLEAR gv_json_ctrl.
      ENDTRY.
      gv_json_specials = |"\\\t\n\r| && gv_json_ctrl.
    ENDIF.

    " the backslash first: escaping it afterwards would double the ones the
    " replacements below have just written. The common value carries none
    " of these characters - one scan, and the copies are skipped
    result = val.
    IF result NA gv_json_specials.
      RETURN.
    ENDIF.
    result = replace( val  = result
                      sub  = `\`
                      with = `\\`
                      occ  = 0 ).
    result = replace( val  = result
                      sub  = |\n|
                      with = `\n`
                      occ  = 0 ).
    result = replace( val  = result
                      sub  = |\r|
                      with = `\r`
                      occ  = 0 ).
    result = replace( val  = result
                      sub  = |\t|
                      with = `\t`
                      occ  = 0 ).
    result = replace( val  = result
                      sub  = `"`
                      with = `\"`
                      occ  = 0 ).

    " every other control character has to be escaped too - a raw form feed
    " or 0x01 (legacy long texts carry them) makes the JSON unparseable
    IF gv_json_ctrl IS INITIAL OR result NA gv_json_ctrl.
      RETURN.
    ENDIF.
    DATA(lv_i) = 0.
    WHILE lv_i < strlen( gv_json_ctrl ).
      DATA(lv_code) = substring( val = lc_ctrl_hex
                                 off = lv_i * 2
                                 len = 2 ).
      DATA(lv_escape) = SWITCH string( lv_code
                                       WHEN `08` THEN `\b`
                                       WHEN `0C` THEN `\f`
                                       ELSE `\u00` && lv_code ).
      result = replace( val  = result
                        sub  = substring( val = gv_json_ctrl
                                          off = lv_i
                                          len = 1 )
                        with = lv_escape
                        occ  = 0 ).
      lv_i = lv_i + 1.
    ENDWHILE.
  ENDMETHOD.


  METHOD c_escape_xml.

    " one CA scan up front: replace( occ = 0 ) copies the whole string on
    " every call even when nothing matches, and a value without any special
    " character is the COMMON case - that made every attribute value pay for
    " seven full copies. A value that does carry one still runs all seven
    " replaces below, unchanged
    IF gv_xml_escape_specials IS INITIAL.
      " the XML-illegal control characters as one string, so the CA scan
      " stays a single statement; built from their UTF-8 bytes. Behind them
      " the two non-characters U+FFFE and U+FFFF (EF BF BE, EF BF BF): a
      " legacy long text through a broken codepage conversion carries them,
      " and the XMLView parser refuses the whole document for one of them
      TRY.
          gv_xml_escape_controls = conv_get_string_by_xstring(
              CONV xstring( `000102030405060708` && `0B0C` && `0E0F101112131415161718191A1B1C1D1E1F`
                            && `EFBFBE` && `EFBFBF` ) ).
        CATCH zabaputil_cx_util_util_error.
          " No codepage API here (UNSUPPORTED_CODEPAGE_API). Degrade instead of
          " failing: the set stays empty, the CA scan below then matches no
          " control character and the drop loop never runs, while `&`, `<`, `>`,
          " `"`, newline, CR and tab are escaped exactly as before. Dropping
          " those 30 exotic bytes is a repair for legacy long texts, not a
          " correctness requirement of the view - so losing it must not cost
          " the render. Before this, a missing class raised out of the utility
          " and took down every view on the first escape of the process.
          CLEAR gv_xml_escape_controls.
      ENDTRY.
      gv_xml_escape_specials = |&<>"{ cv_char_util_newline }{ cv_char_util_cr_lf(1) }{ cv_char_util_horizontal_tab }| &&
          gv_xml_escape_controls.
    ENDIF.
    result = val.
    IF result NA gv_xml_escape_specials.
      RETURN.
    ENDIF.

    result = replace( val  = result
                      sub  = `&`
                      with = `&amp;`
                      occ  = 0 ).
    result = replace( val  = result
                      sub  = `<`
                      with = `&lt;`
                      occ  = 0 ).
    result = replace( val  = result
                      sub  = `>`
                      with = `&gt;`
                      occ  = 0 ).
    result = replace( val  = result
                      sub  = `"`
                      with = `&quot;`
                      occ  = 0 ).
    " whitespace as character references - a literal LF/CR/TAB in an attribute
    " value is turned into a plain space by XML attribute-value normalization,
    " so line breaks (e.g. a two-line noDataText) would silently disappear
    result = replace( val  = result
                      sub  = cv_char_util_newline
                      with = `&#xA;`
                      occ  = 0 ).
    result = replace( val  = result
                      sub  = cv_char_util_cr_lf(1)
                      with = `&#xD;`
                      occ  = 0 ).
    result = replace( val  = result
                      sub  = cv_char_util_horizontal_tab
                      with = `&#x9;`
                      occ  = 0 ).

    " what is left of the control range is illegal in XML 1.0 outright -
    " U+0000-U+0008, U+000B, U+000C, U+000E-U+001F cannot even be written
    " as character references, and UI5's XMLView parser rejects the whole
    " document over one such byte (a form feed or record separator out of a
    " legacy long text blanks the view). They carry no meaning in an
    " attribute value, so they are dropped. Only reached for a value that
    " passed the CA scan above - see gv_xml_escape_specials
    IF result CA gv_xml_escape_controls.
      " one replace per character, no regex: [[:cntrl:]] is not a class every
      " runtime this code runs on knows (the transpiled one left every byte
      " in place), and this branch is the rare one
      DATA(lv_off) = 0.
      DATA(lv_len) = strlen( gv_xml_escape_controls ).
      WHILE lv_off < lv_len.
        result = replace( val  = result
                          sub  = gv_xml_escape_controls+lv_off(1)
                          with = ``
                          occ  = 0 ).
        lv_off = lv_off + 1.
      ENDWHILE.
    ENDIF.

  ENDMETHOD.


  METHOD num_round.

    DATA lv_factor TYPE decfloat34 VALUE 1.

    DO decimals TIMES.
      lv_factor = lv_factor * 10.
    ENDDO.

    DATA lv_sign TYPE decfloat34 VALUE 1.
    IF val < 0.
      lv_sign = -1.
    ENDIF.

    DATA(lv_abs) = val * lv_sign * lv_factor.
    DATA lv_rounded TYPE decfloat34.
    DATA lv_half TYPE decfloat34 VALUE '0.5'.
    DATA(lv_mode) = to_upper( CONV string( mode ) ).

    lv_rounded = trunc( lv_abs ).

    DATA(lv_frac) = frac( lv_abs ).

    CASE lv_mode.
      WHEN `UP`.
        IF lv_frac > 0.
          lv_rounded = lv_rounded + 1.
        ENDIF.
      WHEN `DOWN`.
        " truncation is already rounding toward zero
      WHEN `CEILING`.
        " toward plus infinity: away from zero for a positive value only
        IF lv_frac > 0 AND lv_sign > 0.
          lv_rounded = lv_rounded + 1.
        ENDIF.
      WHEN `FLOOR`.
        " toward minus infinity: away from zero for a negative value only
        IF lv_frac > 0 AND lv_sign < 0.
          lv_rounded = lv_rounded + 1.
        ENDIF.
      WHEN `HALF_DOWN`.
        IF lv_frac > lv_half.
          lv_rounded = lv_rounded + 1.
        ENDIF.
      WHEN `HALF_EVEN`.
        " the tie goes to the even neighbour
        IF lv_frac > lv_half
            OR ( lv_frac = lv_half AND frac( lv_rounded / 2 ) <> 0 ).
          lv_rounded = lv_rounded + 1.
        ENDIF.
      WHEN OTHERS.
        IF lv_frac >= lv_half.
          lv_rounded = lv_rounded + 1.
        ENDIF.
    ENDCASE.

    " no minus sign on a result that rounded to zero
    IF lv_rounded = 0.
      result = 0.
      RETURN.
    ENDIF.

    result = lv_rounded * lv_sign / lv_factor.

  ENDMETHOD.


  METHOD lang_iso_to_sap.

    " ISO 639-1 codes are case-insensitive, the ERP key comes back as T002
    " or the map has it
    DATA(lv_iso) = to_lower( c_trim( val ) ).

    SPLIT cv_lang_map AT `;` INTO TABLE DATA(lt_pairs).
    LOOP AT lt_pairs INTO DATA(lv_pair).
      SPLIT lv_pair AT `:` INTO DATA(lv_key) DATA(lv_map_iso).
      IF lv_map_iso = lv_iso.
        result = lv_key.
        RETURN.
      ENDIF.
    ENDLOOP.

    TRY.
        DATA(lv_laiso) = to_upper( lv_iso ).
        " the released view on ABAP Cloud, where T002 cannot be read
        IF check_abap_cloud( ) = abap_true.
          DATA(lv_view) = `I_LANGUAGE`.
          SELECT SINGLE language FROM (lv_view) WHERE languageisocode = @lv_laiso INTO @result.
        ELSE.
          DATA(lv_tab) = `T002`.
          SELECT SINGLE spras FROM (lv_tab) WHERE laiso = @lv_laiso INTO @result.
        ENDIF.
        IF sy-subrc <> 0.
          CLEAR result.
        ENDIF.
      CATCH cx_root.
        CLEAR result.
    ENDTRY.

  ENDMETHOD.

  METHOD time_get_zone_local.

    " SY-ZONLO where the system has it; on ABAP Cloud it is no released
    " field - the user's time zone of the context API
    result = context_get_sy( )-zonlo.
    IF result IS INITIAL AND check_abap_cloud( ) = abap_true.
      result = time_get_user_timezone( ).
    ENDIF.

  ENDMETHOD.

  METHOD time_get_user_now.

    DATA(lv_stamp) = time_get_timestampl( ).
    DATA(lv_tz) = COND string( WHEN tz IS NOT INITIAL THEN tz ELSE time_get_user_timezone( ) ).
    IF lv_tz IS INITIAL.
      lv_tz = `UTC`.
    ENDIF.
    time_stampl_to_tz( EXPORTING val  = lv_stamp
                                 tz   = lv_tz
                       IMPORTING date = result-date
                                 time = result-time ).
    result-time_zone = lv_tz.
    result-timestampl = lv_stamp.

  ENDMETHOD.

  METHOD time_get_utc_now.

    result = time_get_user_now( `UTC` ).

  ENDMETHOD.

  METHOD time_get_user_timezone.

    FIELD-SYMBOLS <zonlo> TYPE any.

    TRY.
        " by dyn_call - the name of the returning parameter is not ours to
        " assume
        result = context_info_call( `GET_USER_TIME_ZONE` ).
      CATCH cx_root.
        ASSIGN (`SY-ZONLO`) TO <zonlo>.
        IF <zonlo> IS ASSIGNED.
          result = <zonlo>.
        ENDIF.
    ENDTRY.

  ENDMETHOD.

  METHOD time_stampl_to_tz.

    DATA lv_tz TYPE c LENGTH 6.

    CLEAR date.
    CLEAR time.
    lv_tz = time_check_zone( tz ).

    " 8: the zone is not in TTZZ, 12: the time stamp is no valid one
    CONVERT TIME STAMP val TIME ZONE lv_tz INTO DATE date TIME time.
    IF sy-subrc >= 8.
      RAISE EXCEPTION TYPE zabaputil_cx_util_util_error
        EXPORTING
          val = |TIME_STAMPL_TO_TZ: { val } cannot be converted to time zone { lv_tz } (sy-subrc { sy-subrc })|.
    ENDIF.

  ENDMETHOD.

  METHOD time_stampl_from_tz.

    DATA lv_tz TYPE c LENGTH 6.

    lv_tz = time_check_zone( tz ).

    " 8: the zone is not in TTZZ, 12: date or time is no valid one
    CONVERT DATE date TIME time INTO TIME STAMP result TIME ZONE lv_tz.
    IF sy-subrc >= 8.
      RAISE EXCEPTION TYPE zabaputil_cx_util_util_error
        EXPORTING
          val = |TIME_STAMPL_FROM_TZ: { date } { time } cannot be converted from time zone { lv_tz } (sy-subrc { sy-subrc })|.
    ENDIF.

  ENDMETHOD.

  METHOD time_check_zone.

    result = c_trim( tz ).
    IF strlen( result ) > 6.
      RAISE EXCEPTION TYPE zabaputil_cx_util_util_error
        EXPORTING
          val = |{ result } is no system time zone key (TTZZ, at most six characters)|.
    ENDIF.

  ENDMETHOD.

  METHOD context_info_call.

    DATA lt_param TYPE abap_parmbind_tab.
    FIELD-SYMBOLS <method> TYPE abap_methdescr.
    FIELD-SYMBOLS <value>  TYPE any.

    DATA(lv_class) = `CL_ABAP_CONTEXT_INFO`.
    DATA(lv_user) = CONV string( uname ).
    IF lv_user IS NOT INITIAL.
      DATA(lo_class) = CAST cl_abap_classdescr( rtti_describe_by_name( lv_class ) ).
      ASSIGN lo_class->methods[ name = to_upper( method ) ] TO <method>.
      IF <method> IS ASSIGNED.
        LOOP AT <method>-parameters INTO DATA(ls_param)
             WHERE parm_kind = cl_abap_objectdescr=>importing.
          INSERT VALUE #( name  = ls_param-name
                          kind  = cl_abap_objectdescr=>exporting
                          value = REF #( lv_user ) ) INTO TABLE lt_param.
          EXIT.
        ENDLOOP.
      ENDIF.
      IF lt_param IS INITIAL.
        RAISE EXCEPTION TYPE zabaputil_cx_util_util_error
          EXPORTING
            val = |{ lv_class }=>{ method } answers for the current user only|.
      ENDIF.
    ENDIF.
    DATA(lr_value) = dyn_call( class_name = lv_class
                               name       = method
                               t_param    = lt_param ).
    IF lr_value IS BOUND.
      ASSIGN lr_value->* TO <value>.
      result = condense( CONV string( <value> ) ).
    ENDIF.

  ENDMETHOD.

  METHOD user_format_derive.

    " the 31st of December and 1234567.89 as the user's formatting writes
    " them, read back to the keys of the user master (USR01-DATFM, -DCPFM)
    DATA lv_date   TYPE d VALUE '20231231'.
    DATA lv_number TYPE p LENGTH 8 DECIMALS 2 VALUE '1234567.89'.

    DATA(lv_text) = |{ lv_date DATE = USER }|.
    IF strlen( lv_text ) >= 10.
      IF lv_text(4) = `2023`.
        result-date_format = SWITCH #( lv_text+4(1) WHEN `.` THEN `4` WHEN `/` THEN `5` WHEN `-` THEN `6` ).
      ELSEIF lv_text(2) = `31`.
        result-date_format = `1`.
      ELSEIF lv_text(2) = `12`.
        result-date_format = SWITCH #( lv_text+2(1) WHEN `/` THEN `2` WHEN `-` THEN `3` ).
      ENDIF.
    ENDIF.

    lv_text = |{ lv_number NUMBER = USER }|.
    IF lv_text CS `,89`.
      result-decimal_format = COND #( WHEN lv_text CS `.` THEN ` ` ELSE `Y` ).
    ELSEIF lv_text CS `.89`.
      result-decimal_format = `X`.
    ENDIF.

  ENDMETHOD.

  METHOD context_get_user_info.

    DATA lv_tab   TYPE string.

    DATA(lv_uname) = COND string( WHEN uname IS NOT INITIAL
                                  THEN to_upper( c_trim( uname ) )
                                  ELSE CONV string( sy-uname ) ).

    result-uname = lv_uname.
    DATA(lv_current) = xsdbool( lv_uname = sy-uname ).
    IF lv_current = abap_true.
      result-langu    = sy-langu.
      result-timezone = time_get_user_timezone( ).
    ENDIF.

    IF check_abap_cloud( ) = abap_true.

      " CL_ABAP_CONTEXT_INFO - for another user where the method takes one
      DATA(lv_other) = COND string( WHEN lv_current = abap_false THEN lv_uname ).
      TRY.
          result-name_formatted = context_info_call( method = `GET_USER_FORMATTED_NAME`
                                                     uname  = lv_other ).
        CATCH cx_root ##NO_HANDLER.
      ENDTRY.
      TRY.
          result-alias = context_info_call( method = `GET_USER_ALIAS`
                                            uname  = lv_other ).
        CATCH cx_root ##NO_HANDLER.
      ENDTRY.
      IF lv_current = abap_false.
        TRY.
            result-langu = context_info_call( method = `GET_USER_LANGUAGE_ABAP_FORMAT`
                                              uname  = lv_other ).
          CATCH cx_root ##NO_HANDLER.
        ENDTRY.
        TRY.
            result-timezone = context_info_call( method = `GET_USER_TIME_ZONE`
                                                 uname  = lv_other ).
          CATCH cx_root ##NO_HANDLER.
        ENDTRY.
      ELSE.
        " there is no released reader of the user's formats - the formats
        " are what the user's formatting writes
        DATA(ls_format) = user_format_derive( ).
        result-date_format    = ls_format-date_format.
        result-decimal_format = ls_format-decimal_format.
      ENDIF.

    ELSE.

      TRY.
          lv_tab = `USER_ADDR`.
          SELECT SINGLE name_textc FROM (lv_tab) WHERE bname = @lv_uname INTO @result-name_formatted.
        CATCH cx_root ##NO_HANDLER.
      ENDTRY.

      " the alias (SU01, internet user) - USREFUS
      TRY.
          DATA lv_alias TYPE c LENGTH 40.
          lv_tab = `USREFUS`.
          SELECT SINGLE useralias FROM (lv_tab) WHERE bname = @lv_uname INTO @lv_alias.
          result-alias = condense( lv_alias ).
        CATCH cx_root ##NO_HANDLER.
      ENDTRY.

      TRY.
          lv_tab = `USR01`.
          SELECT SINGLE datfm FROM (lv_tab) WHERE bname = @lv_uname INTO @result-date_format.
          SELECT SINGLE dcpfm FROM (lv_tab) WHERE bname = @lv_uname INTO @result-decimal_format.
        CATCH cx_root ##NO_HANDLER.
      ENDTRY.

      " another user's language and time zone, not the caller's
      IF lv_current = abap_false.
        TRY.
            DATA lv_langu TYPE c LENGTH 1.
            DATA lv_tzone TYPE c LENGTH 6.
            lv_tab = `USR01`.
            SELECT SINGLE langu FROM (lv_tab) WHERE bname = @lv_uname INTO @lv_langu.
            result-langu = lv_langu.
            lv_tab = `USR02`.
            SELECT SINGLE tzone FROM (lv_tab) WHERE bname = @lv_uname INTO @lv_tzone.
            result-timezone = lv_tzone.
          CATCH cx_root ##NO_HANDLER.
        ENDTRY.
      ENDIF.

      TRY.
          DATA lv_persnumber TYPE c LENGTH 10.
          DATA lv_addrnumber TYPE c LENGTH 10.
          lv_tab = `USR21`.
          SELECT SINGLE persnumber FROM (lv_tab) WHERE bname = @lv_uname INTO @lv_persnumber.
          SELECT SINGLE addrnumber FROM (lv_tab) WHERE bname = @lv_uname INTO @lv_addrnumber.
          IF sy-subrc = 0.
            lv_tab = `ADR6`.
            SELECT SINGLE smtp_addr FROM (lv_tab) WHERE persnumber = @lv_persnumber AND addrnumber = @lv_addrnumber INTO @result-email.
          ENDIF.
        CATCH cx_root ##NO_HANDLER.
      ENDTRY.

    ENDIF.

  ENDMETHOD.


  METHOD unit_convert.

    DATA lv_fm TYPE string.

    IF unit_from = unit_to.
      result = val.
      RETURN.
    ENDIF.

    IF check_abap_cloud( ) = abap_false.

      DATA lv_in  TYPE f.
      DATA lv_out TYPE f.
      DATA lv_ui  TYPE c LENGTH 3.
      DATA lv_uo  TYPE c LENGTH 3.

      lv_in = val.
      lv_ui = to_upper( c_trim( unit_from ) ).
      lv_uo = to_upper( c_trim( unit_to ) ).

      lv_fm = `UNIT_CONVERSION_SIMPLE`.
      CALL FUNCTION lv_fm
        EXPORTING
          input         = lv_in
          unit_in       = lv_ui
          unit_out      = lv_uo
        IMPORTING
          output        = lv_out
        EXCEPTIONS
          error_message = 1
          OTHERS        = 2.
      IF sy-subrc <> 0.
        x_raise( `UNIT_CONVERSION_FAILED` ).
      ENDIF.

      result = lv_out.

    ELSE.

      DATA lv_factor_from TYPE decfloat34.
      DATA lv_factor_to   TYPE decfloat34.
      DATA lv_add_from    TYPE decfloat34.
      DATA lv_add_to      TYPE decfloat34.
      DATA lv_dim_from    TYPE string.
      DATA lv_dim_to      TYPE string.

      unit_get_si( EXPORTING unit      = unit_from
                   IMPORTING factor    = lv_factor_from
                             additive  = lv_add_from
                             dimension = lv_dim_from ).
      unit_get_si( EXPORTING unit      = unit_to
                   IMPORTING factor    = lv_factor_to
                             additive  = lv_add_to
                             dimension = lv_dim_to ).

      " KG into M is no conversion - UNIT_CONVERSION_SIMPLE refuses it
      IF lv_dim_from <> lv_dim_to.
        RAISE EXCEPTION TYPE zabaputil_cx_util_util_error
          EXPORTING
            val = |UNIT_CONVERSION_FAILED: { unit_from } ({ lv_dim_from }) and { unit_to } ({ lv_dim_to }) are of different dimensions|.
      ENDIF.

      " through the SI unit, with the additive value of temperatures
      result = ( val * lv_factor_from + lv_add_from - lv_add_to ) / lv_factor_to.

    ENDIF.

  ENDMETHOD.

  METHOD currency_convert.

    " the types the function module and the class declare: a dynamic call
    " does not convert
    DATA lv_from   TYPE c LENGTH 5.
    DATA lv_to     TYPE c LENGTH 5.
    DATA lv_type   TYPE c LENGTH 4.
    DATA lv_date   TYPE d.
    DATA lv_amount TYPE p LENGTH 16 DECIMALS 2.
    DATA lv_result TYPE p LENGTH 16 DECIMALS 2.
    DATA lv_name   TYPE string.

    lv_from = to_upper( c_trim( currency_from ) ).
    lv_to   = to_upper( c_trim( currency_to ) ).
    IF lv_from = lv_to.
      result = val.
      RETURN.
    ENDIF.

    lv_type   = to_upper( c_trim( rate_type ) ).
    lv_amount = val.
    lv_date   = date.
    IF lv_date IS INITIAL.
      lv_date = time_get_date_by_stampl( time_get_timestampl( ) ).
    ENDIF.

    TRY.
        IF check_abap_cloud( ) = abap_false.

          lv_name = `CONVERT_TO_LOCAL_CURRENCY`.
          CALL FUNCTION lv_name
            EXPORTING
              date             = lv_date
              foreign_amount   = lv_amount
              foreign_currency = lv_from
              local_currency   = lv_to
              type_of_rate     = lv_type
            IMPORTING
              local_amount     = lv_result
            EXCEPTIONS
              error_message    = 1
              OTHERS           = 2.
          IF sy-subrc <> 0.
            x_raise( |CURRENCY_CONVERSION_FAILED: { lv_from } to { lv_to } on { lv_date }| ).
          ENDIF.

        ELSE.

          lv_name = `CL_EXCHANGE_RATES`.
          CALL METHOD (lv_name)=>(`CONVERT_TO_LOCAL_CURRENCY`)
            EXPORTING
              date             = lv_date
              foreign_amount   = lv_amount
              foreign_currency = lv_from
              local_currency   = lv_to
              rate_type        = lv_type
            IMPORTING
              local_amount     = lv_result.

        ENDIF.
      CATCH zabaputil_cx_util_util_error INTO DATA(lx_util).
        RAISE EXCEPTION lx_util.
      CATCH cx_root INTO DATA(x).
        RAISE EXCEPTION TYPE zabaputil_cx_util_util_error
          EXPORTING
            val = x.
    ENDTRY.

    result = lv_result.

  ENDMETHOD.

  METHOD currency_get_decimals.

    DATA lr_row TYPE REF TO data.
    FIELD-SYMBOLS <row>  TYPE any.
    FIELD-SYMBOLS <comp> TYPE any.

    result = 2.
    DATA(lv_key) = to_upper( c_trim( currency ) ).
    IF lv_key IS INITIAL.
      RETURN.
    ENDIF.

    TRY.
        IF check_abap_cloud( ) = abap_true.
          DATA(lv_tab) = `I_CURRENCY`.
        ELSE.
          lv_tab = `TCURX`.
        ENDIF.
        CREATE DATA lr_row TYPE (lv_tab).
        ASSIGN lr_row->* TO <row>.
        IF check_abap_cloud( ) = abap_true.
          SELECT SINGLE *
            FROM (lv_tab)
            WHERE currency = @lv_key
            INTO CORRESPONDING FIELDS OF @<row>.
        ELSE.
          SELECT SINGLE *
            FROM (lv_tab)
            WHERE currkey = @lv_key
            INTO CORRESPONDING FIELDS OF @<row>.
        ENDIF.
        IF sy-subrc <> 0.
          RETURN.
        ENDIF.
        ASSIGN COMPONENT `DECIMALS` OF STRUCTURE <row> TO <comp>.
        IF <comp> IS NOT ASSIGNED.
          ASSIGN COMPONENT `CURRDEC` OF STRUCTURE <row> TO <comp>.
        ENDIF.
        IF <comp> IS ASSIGNED.
          result = <comp>.
        ENDIF.
      CATCH cx_root.
        " no table to read (not released, not there): ISO 4217
        result = currency_iso_decimals( lv_key ).
    ENDTRY.

  ENDMETHOD.

  METHOD currency_iso_decimals.

    CASE currency.
      WHEN `BIF` OR `CLP` OR `DJF` OR `GNF` OR `ISK` OR `JPY` OR `KMF` OR `KRW` OR `PYG`
          OR `RWF` OR `UGX` OR `UYI` OR `VND` OR `VUV` OR `XAF` OR `XOF` OR `XPF`.
        result = 0.
      WHEN `BHD` OR `IQD` OR `JOD` OR `KWD` OR `LYD` OR `OMR` OR `TND`.
        result = 3.
      WHEN OTHERS.
        result = 2.
    ENDCASE.

  ENDMETHOD.

  METHOD unit_get_decimals.

    DATA lr_row TYPE REF TO data.
    FIELD-SYMBOLS <row>  TYPE any.
    FIELD-SYMBOLS <comp> TYPE any.

    result = -1.
    DATA(lv_key) = to_upper( c_trim( unit ) ).
    IF lv_key IS INITIAL.
      RETURN.
    ENDIF.

    TRY.
        IF check_abap_cloud( ) = abap_true.
          DATA(lv_tab) = `I_UNITOFMEASURE`.
        ELSE.
          lv_tab = `T006`.
        ENDIF.
        CREATE DATA lr_row TYPE (lv_tab).
        ASSIGN lr_row->* TO <row>.
        IF check_abap_cloud( ) = abap_true.
          SELECT SINGLE *
            FROM (lv_tab)
            WHERE unitofmeasure = @lv_key
            INTO CORRESPONDING FIELDS OF @<row>.
        ELSE.
          SELECT SINGLE *
            FROM (lv_tab)
            WHERE msehi = @lv_key
            INTO CORRESPONDING FIELDS OF @<row>.
        ENDIF.
        IF sy-subrc <> 0.
          RETURN.
        ENDIF.
        " the decimals for display - the view names them one way, T006 another
        ASSIGN COMPONENT `UNITOFMEASUREDSPNMBROFDCMLS` OF STRUCTURE <row> TO <comp>.
        IF <comp> IS NOT ASSIGNED.
          ASSIGN COMPONENT `DECAN` OF STRUCTURE <row> TO <comp>.
        ENDIF.
        IF <comp> IS ASSIGNED.
          result = <comp>.
        ENDIF.
      CATCH cx_root ##NO_HANDLER.
        " no table to read - unknown
    ENDTRY.

  ENDMETHOD.

  METHOD unit_get_si.

    DATA lr_row TYPE REF TO data.
    DATA lv_num TYPE decfloat34.
    DATA lv_den TYPE decfloat34.
    DATA lv_exp TYPE i.
    FIELD-SYMBOLS <row>  TYPE any.
    FIELD-SYMBOLS <comp> TYPE any.

    CLEAR factor.
    CLEAR additive.
    CLEAR dimension.

    DATA(lv_unit) = to_upper( c_trim( unit ) ).

    TRY.
        DATA(lv_tab) = `I_UNITOFMEASURE`.
        DATA(lo_struct) = cl_abap_structdescr=>create( rtti_get_t_attri_by_table_name( lv_tab ) ).
        CREATE DATA lr_row TYPE HANDLE lo_struct.
        ASSIGN lr_row->* TO <row>.
        SELECT SINGLE *
          FROM (lv_tab)
          WHERE unitofmeasure = @lv_unit
          INTO CORRESPONDING FIELDS OF @<row>.
        DATA(lv_subrc) = sy-subrc.
      CATCH cx_root INTO DATA(x).
        RAISE EXCEPTION TYPE zabaputil_cx_util_util_error
          EXPORTING
            val = x.
    ENDTRY.
    IF lv_subrc <> 0.
      RAISE EXCEPTION TYPE zabaputil_cx_util_util_error
        EXPORTING
          val = |UNIT_CONVERSION_FAILED: unit { lv_unit } not found|.
    ENDIF.

    " numerator, denominator, exponent, additive value, dimension - each
    " under the first of its names the view has
    DATA(lt_names) = VALUE string_table( ( `NUM:SIUNITCNVRSNRATENUMERATOR` )
                                         ( `NUM:UNITOFMEASURESINUMERATOR` )
                                         ( `DEN:SIUNITCNVRSNRATEDENOMINATOR` )
                                         ( `DEN:UNITOFMEASURESIDENOMINATOR` )
                                         ( `EXP:SIUNITCNVRSNRATEEXPONENT` )
                                         ( `EXP:UNITOFMEASURESIEXPONENT` )
                                         ( `ADD:SIUNITCNVRSNADDITIVEVALUE` )
                                         ( `ADD:UNITOFMEASURESIADDITIVEVALUE` )
                                         ( `DIM:UNITOFMEASUREDIMENSION` ) ).
    DATA(lv_found) = ``.
    LOOP AT lt_names INTO DATA(lv_entry).
      SPLIT lv_entry AT `:` INTO DATA(lv_what) DATA(lv_column).
      IF lv_found CS lv_what.
        CONTINUE.
      ENDIF.
      UNASSIGN <comp>.
      ASSIGN COMPONENT lv_column OF STRUCTURE <row> TO <comp>.
      IF <comp> IS NOT ASSIGNED.
        CONTINUE.
      ENDIF.
      lv_found = lv_found && lv_what.
      CASE lv_what.
        WHEN `NUM`.
          lv_num = <comp>.
        WHEN `DEN`.
          lv_den = <comp>.
        WHEN `EXP`.
          lv_exp = <comp>.
        WHEN `ADD`.
          additive = <comp>.
        WHEN `DIM`.
          dimension = <comp>.
      ENDCASE.
    ENDLOOP.

    IF lv_num = 0 OR lv_den = 0.
      RAISE EXCEPTION TYPE zabaputil_cx_util_util_error
        EXPORTING
          val = |UNIT_CONVERSION_FAILED: no SI conversion rate for unit { lv_unit }|.
    ENDIF.

    factor = lv_num / lv_den.
    DO abs( lv_exp ) TIMES.
      IF lv_exp > 0.
        factor = factor * 10.
      ELSE.
        factor = factor / 10.
      ENDIF.
    ENDDO.

  ENDMETHOD.


  METHOD check_msg_container.

    DATA(lv_kind) = rtti_get_type_kind( val ).
    result = xsdbool( lv_kind = cl_abap_datadescr=>typekind_table
                   OR lv_kind = cl_abap_datadescr=>typekind_struct1
                   OR lv_kind = cl_abap_datadescr=>typekind_struct2
                   OR lv_kind = cl_abap_datadescr=>typekind_oref ).

  ENDMETHOD.


  METHOD hash_string.

    IF gv_hash_absent = abap_true.
      result = val.
      RETURN.
    ENDIF.
    result = hash_string_by_class( val       = val
                                   classname = `CL_ABAP_MESSAGE_DIGEST` ).
    IF result IS INITIAL.
      " no digest class, or one that cannot answer: the text itself, which
      " compares exactly as before
      gv_hash_absent = abap_true.
      result = val.
    ENDIF.

  ENDMETHOD.

  METHOD hash_string_by_class.

    DATA lv_classname TYPE string.
    DATA lv_data      TYPE string.
    DATA lv_algorithm TYPE string.

    lv_classname = classname.
    lv_data      = val.
    lv_algorithm = `SHA256`.
    TRY.
        CALL METHOD (lv_classname)=>calculate_hash_for_char
          EXPORTING
            if_algorithm  = lv_algorithm
            if_data       = lv_data
          IMPORTING
            ef_hashstring = result.
      CATCH cx_root.
        CLEAR result.
    ENDTRY.

  ENDMETHOD.


  METHOD msg_get_by_oref_attri.

    FIELD-SYMBOLS <comp> TYPE any.

    result = is_msg.
    DATA(lt_attri_o) = rtti_get_t_attri_by_oref( io_obj ).
    LOOP AT lt_attri_o REFERENCE INTO DATA(ls_attri_o) "#EC CI_SORTSEQ
         WHERE visibility = cv_objectdescr_public.
      " UNASSIGN + IS ASSIGNED, not sy-subrc - the loop-carried case (see
      " error_get_attributes). Here a stale 0 maps the PREVIOUS attribute's
      " value onto this one's name, i.e. a message id, number or placeholder
      " taken from the wrong attribute
      UNASSIGN <comp>.
      ASSIGN io_obj->(ls_attri_o->name) TO <comp>.
      IF <comp> IS NOT ASSIGNED.
        CONTINUE.
      ENDIF.
      result = msg_map( name = ls_attri_o->name
                        val  = <comp>
                        msg  = result ).
    ENDLOOP.

  ENDMETHOD.

  METHOD msg_get_internal_tab.

    " the RAP shape is a property of the ROW TYPE: decided on the first
    " structured row and handed down, not asked of every row - the check
    " describes every table component of a row, which a business table of a
    " few thousand rows paid a few thousand times before the box even
    " decided it carries no message at all.
    " And so is "can a row carry a message": a row type without any of the
    " components msg_map looks for maps to an entry with nothing in it, row
    " by row - thousands of empty entries for a business table handed to a
    " message box, which every reader drops again before the data renderer
    " shows the first hundred rows. Such a table has no messages, and says
    " so before its first row is mapped
    DATA(lv_rap)   = abap_false.
    DATA(lv_first) = abap_true.
    LOOP AT it_tab ASSIGNING FIELD-SYMBOL(<row>).
      IF lv_first = abap_true.
        lv_first = abap_false.
        DATA(lv_row_kind) = rtti_get_type_kind( <row> ).
        IF lv_row_kind = cl_abap_datadescr=>typekind_struct1
            OR lv_row_kind = cl_abap_datadescr=>typekind_struct2.
          lv_rap = check_is_rap_struct( <row> ).
          IF lv_rap = abap_false AND msg_check_struct( <row> ) = abap_false.
            RETURN.
          ENDIF.
        ENDIF.
      ENDIF.
      IF lv_rap = abap_true AND <row> IS NOT INITIAL.
        INSERT LINES OF msg_get_rap( <row> ) INTO TABLE result.
      ELSE.
        INSERT LINES OF msg_get_internal( val          = <row>
                                          iv_check_rap = abap_false ) INTO TABLE result.
      ENDIF.
    ENDLOOP.

  ENDMETHOD.

  METHOD rtti_check_class_impl_intf.

    DATA lo_typedescr  TYPE REF TO cl_abap_typedescr.
    DATA lo_classdescr TYPE REF TO cl_abap_classdescr.
    DATA lv_class      TYPE string.
    DATA lv_intf       TYPE string.

    " cached per pair - see gt_class_impl_intf at the declaration
    lv_class = to_upper( class ).
    lv_intf  = to_upper( intf ).

    ASSIGN gt_class_impl_intf[ name = lv_class
                               intf = lv_intf ] TO FIELD-SYMBOL(<ls_hit>).
    IF <ls_hit> IS ASSIGNED.
      result = <ls_hit>-result.
      RETURN.
    ENDIF.

    " ONE describe: the non-functional form answers "no such class" with
    " sy-subrc rather than an exception, so the separate existence check
    " that used to run first (its own describe of the same class) is not
    " needed here
    TRY.
        cl_abap_classdescr=>describe_by_name( EXPORTING p_name          = lv_class
                                              RECEIVING p_descr_ref     = lo_typedescr
                                              EXCEPTIONS type_not_found = 1 ).
        IF sy-subrc = 0.
          " an interface or a data type carries the name too - the cast is
          " what says "class", and a failed one is a plain abap_false
          lo_classdescr ?= lo_typedescr.
          " a handful of rows per class - the read is not the cost here
          result = xsdbool( line_exists( lo_classdescr->interfaces[ name = lv_intf ] ) ). "#EC CI_SORTSEQ
        ENDIF.

      CATCH cx_sy_move_cast_error ##NO_HANDLER.
        " an interface or a data type - no class, a plain abap_false
      CATCH cx_root.
        " the descriptor failed - not cached, so a class fixed meanwhile is
        " checked anew; rtti_get_class_load_error( ) says why
        RETURN.
    ENDTRY.

    INSERT VALUE #( name   = lv_class
                    intf   = lv_intf
                    result = result ) INTO TABLE gt_class_impl_intf.

  ENDMETHOD.

  METHOD rtti_get_class_load_error.

    DATA lo_typedescr TYPE REF TO cl_abap_typedescr.

    TRY.
        cl_abap_classdescr=>describe_by_name( EXPORTING p_name          = to_upper( class )
                                              RECEIVING p_descr_ref     = lo_typedescr
                                              EXCEPTIONS type_not_found = 1 ).
        IF sy-subrc <> 0.
          " no such type at all - that is no load error
          CLEAR result.
        ENDIF.
      CATCH cx_root INTO result ##NO_HANDLER.
    ENDTRY.

  ENDMETHOD.


  METHOD rtti_get_ref_type_name.

    DATA lo_refdescr TYPE REF TO cl_abap_refdescr.

    TRY.
        " the relative name, not the absolute one: `\INTERFACE=ZIF_ANY` on a
        " system, `\CLASS=ZIF_ANY` in the transpiled runtime - the relative
        " name is `ZIF_ANY` on both
        lo_refdescr ?= cl_abap_typedescr=>describe_by_data( val ).
        result = lo_refdescr->get_referenced_type( )->get_relative_name( ).
      CATCH cx_root INTO DATA(lx).
        " not a reference variable - a programming error at the caller
        RAISE EXCEPTION TYPE zabaputil_cx_util_util_error
          EXPORTING
            val      = `RTTI_NOT_AN_OBJECT_REFERENCE`
            previous = lx.
    ENDTRY.

  ENDMETHOD.

  METHOD time_diff_milliseconds.

    " Plain arithmetic on the digits, and deliberately neither of the two
    " obvious candidates. cl_abap_tstmp=>subtract answers whole seconds in
    " open-abap - the runtime of the transpiled backend (npm run unit, the
    " node runtime) - so every interval under a second read 0 there. GET RUN
    " TIME counts microseconds since the first call of the internal session
    " on a system, but milliseconds since the PREVIOUS call in the transpiled
    " runtime, so the difference of two readings means something else there.
    " GET TIME STAMP plus the arithmetic below means the same everywhere -
    " standard ABAP, ABAP Cloud, 7.02 and the transpiled runtime, at whatever
    " precision the platform's clock has (milliseconds in the last one).
    IF time_from IS INITIAL OR time_to IS INITIAL.
      RETURN.
    ENDIF.

    result = ( time_get_seconds( time_to ) - time_get_seconds( time_from ) ) * 1000.

  ENDMETHOD.


  METHOD time_get_seconds.

    CONSTANTS lc_epoch TYPE d VALUE '19700101'.
    DATA lv_text TYPE string.
    DATA lv_frac TYPE string.
    DATA lv_date TYPE d.
    DATA lv_hour TYPE i.
    DATA lv_min  TYPE i.
    DATA lv_sec  TYPE i.

    " Read off the digits of YYYYMMDDhhmmss.fffffff, not computed with DIV
    " and MOD on the number: the transpiled runtime holds a packed value as
    " a JavaScript double, and fourteen integer digits leave it a resolution
    " of about 4 ms - 20261003101500.35 is 20261003101500.34765625 there -
    " while its string conversion renders the declared decimals exactly. A
    " system computes exactly either way. The date goes through the date
    " type, which then counts days - a NUMBER assigned to a date would be
    " read as days since 0001-01-01, not as YYYYMMDD
    lv_text = |{ time }|.
    SPLIT lv_text AT `.` INTO lv_text lv_frac.
    " anything else is no YYYYMMDDhhmmss - 0 for it counted it from 1970
    IF strlen( lv_text ) <> 14 OR lv_text CN `0123456789`.
      RAISE EXCEPTION TYPE zabaputil_cx_util_util_error
        EXPORTING
          val = |TIME_DIFF_MILLISECONDS: { time } is no time stamp (YYYYMMDDhhmmss)|.
    ENDIF.

    lv_date = lv_text.
    lv_hour = substring( val = lv_text
                         off = 8
                         len = 2 ).
    lv_min  = substring( val = lv_text
                         off = 10
                         len = 2 ).
    lv_sec  = substring( val = lv_text
                         off = 12
                         len = 2 ).
    lv_frac = substring( val = lv_frac && `0000000`
                         len = 7 ).

    result = ( lv_date - lc_epoch ) * 86400 + lv_hour * 3600 + lv_min * 60 + lv_sec.
    result = result + lv_frac / 10000000.

  ENDMETHOD.


  METHOD barcode_gs1_parse.

    DATA lv_gs TYPE string.
    DATA lv_value TYPE string.
    DATA lv_ai TYPE string.

    lv_gs = conv_get_string_by_xstring( CONV xstring( `1D` ) ).
    DATA(lv_val) = CONV string( val ).
    DATA(lv_sep) = CONV string( separator ).
    IF lv_sep IS NOT INITIAL.
      lv_val = replace( val  = lv_val
                        sub  = lv_sep
                        with = lv_gs
                        occ  = 0 ).
    ENDIF.
    " scanners in keyboard mode end the scan with CR/LF
    lv_val = replace( val  = lv_val
                      sub  = cv_char_util_cr_lf
                      with = ``
                      occ  = 0 ).
    lv_val = replace( val  = lv_val
                      sub  = cv_char_util_newline
                      with = ``
                      occ  = 0 ).
    lv_val = c_trim( lv_val ).

    " symbology identifier: ]C1 GS1-128, ]e0 DataBar, ]d2 DataMatrix, ]Q3 QR
    IF strlen( lv_val ) >= 3 AND lv_val(1) = `]`.
      lv_val = substring( val = lv_val
                          off = 3 ).
    ENDIF.

    DATA(lv_ref_date) = COND d( WHEN ref_date IS INITIAL THEN sy-datum ELSE ref_date ).

    IF strlen( lv_val ) > 0 AND lv_val(1) = `(`.

      " human-readable form (AI)value(AI)value
      SPLIT lv_val AT `(` INTO TABLE DATA(lt_part).
      LOOP AT lt_part INTO DATA(lv_part).
        IF lv_part IS INITIAL.
          CONTINUE.
        ENDIF.
        DATA(lv_close) = find( val = lv_part
                               sub = `)` ).
        IF lv_close <= 0.
          RAISE EXCEPTION TYPE zabaputil_cx_util_util_error
            EXPORTING
              val = |GS1: missing closing bracket after ({ lv_part }|.
        ENDIF.
        lv_ai = lv_part(lv_close).
        lv_value = substring( val = lv_part
                              off = lv_close + 1 ).
        lv_value = replace( val  = lv_value
                            sub  = lv_gs
                            with = ``
                            occ  = 0 ).
        DATA(ls_rule) = barcode_gs1_find_rule( lv_ai ).
        IF ls_rule IS INITIAL OR ls_rule-ai_len <> strlen( lv_ai ) OR lv_ai CN `0123456789`.
          RAISE EXCEPTION TYPE zabaputil_cx_util_util_error
            EXPORTING
              val = |GS1: unknown application identifier ({ lv_ai })|.
        ENDIF.
        IF ls_rule-var = abap_false AND strlen( lv_value ) <> ls_rule-len.
          RAISE EXCEPTION TYPE zabaputil_cx_util_util_error
            EXPORTING
              val = |GS1: AI ({ lv_ai }) needs exactly { ls_rule-len } characters|.
        ENDIF.
        INSERT barcode_gs1_get_element( rule        = ls_rule
                                        ai          = lv_ai
                                        value       = lv_value
                                        check_digit = check_digit
                                        ref_date    = lv_ref_date ) INTO TABLE result.
      ENDLOOP.
      RETURN.

    ENDIF.

    DATA(lv_len) = strlen( lv_val ).
    DATA(lv_pos) = 0.
    WHILE lv_pos < lv_len.

      " a separator at the start (FNC1 sent as GS) or after a fixed-length
      " field is allowed and carries no data
      IF substring( val = lv_val
                    off = lv_pos
                    len = 1 ) = lv_gs.
        lv_pos = lv_pos + 1.
        CONTINUE.
      ENDIF.

      DATA(lv_rest) = substring( val = lv_val
                                 off = lv_pos ).
      ls_rule = barcode_gs1_find_rule( lv_rest ).
      IF ls_rule IS INITIAL OR strlen( lv_rest ) < ls_rule-ai_len.
        RAISE EXCEPTION TYPE zabaputil_cx_util_util_error
          EXPORTING
            val = |GS1: unknown application identifier at position { lv_pos + 1 }: { c_truncate( val = lv_rest
                                                                                              max = 8 ) }|.
      ENDIF.
      lv_ai = lv_rest(ls_rule-ai_len).
      IF lv_ai CN `0123456789`.
        RAISE EXCEPTION TYPE zabaputil_cx_util_util_error
          EXPORTING
            val = |GS1: unknown application identifier ({ lv_ai })|.
      ENDIF.
      DATA(lv_data) = substring( val = lv_rest
                                 off = ls_rule-ai_len ).

      IF ls_rule-var = abap_false.
        IF strlen( lv_data ) < ls_rule-len.
          RAISE EXCEPTION TYPE zabaputil_cx_util_util_error
            EXPORTING
              val = |GS1: AI ({ lv_ai }) needs { ls_rule-len } characters, only { strlen( lv_data ) } left|.
        ENDIF.
        lv_value = lv_data(ls_rule-len).
      ELSE.
        DATA(lv_end) = find( val = lv_data
                             sub = lv_gs ).
        IF lv_end < 0.
          lv_value = lv_data.
        ELSE.
          lv_value = lv_data(lv_end).
        ENDIF.
      ENDIF.

      INSERT barcode_gs1_get_element( rule        = ls_rule
                                      ai          = lv_ai
                                      value       = lv_value
                                      check_digit = check_digit
                                      ref_date    = lv_ref_date ) INTO TABLE result.
      lv_pos = lv_pos + ls_rule-ai_len + strlen( lv_value ).

    ENDWHILE.

  ENDMETHOD.

  METHOD barcode_gs1_get_element.

    DATA(lv_len) = strlen( value ).
    IF lv_len = 0.
      RAISE EXCEPTION TYPE zabaputil_cx_util_util_error
        EXPORTING
          val = |GS1: AI ({ ai }) has no value|.
    ENDIF.
    IF lv_len > rule-len.
      RAISE EXCEPTION TYPE zabaputil_cx_util_util_error
        EXPORTING
          val = |GS1: AI ({ ai }) allows at most { rule-len } characters, got { lv_len }|.
    ENDIF.
    IF rule-numeric = abap_true AND value CN `0123456789`.
      RAISE EXCEPTION TYPE zabaputil_cx_util_util_error
        EXPORTING
          val = |GS1: AI ({ ai }) allows digits only: { value }|.
    ENDIF.
    IF rule-check = abap_true AND check_digit = abap_true AND check_is_gs1_check_digit( value ) = abap_false.
      RAISE EXCEPTION TYPE zabaputil_cx_util_util_error
        EXPORTING
          val = |GS1: wrong check digit in AI ({ ai }): { value }|.
    ENDIF.

    result-ai    = ai.
    result-title = rule-title.
    result-value = value.
    IF rule-decimals = abap_true.
      result-decimals = substring( val = ai
                                   off = 3
                                   len = 1 ).
    ENDIF.
    IF rule-is_date = abap_true.
      result-date = barcode_gs1_get_date( val      = value
                                          ref_date = ref_date ).
    ENDIF.

  ENDMETHOD.

  METHOD barcode_gs1_get_date.

    DATA lv_next TYPE d.

    DATA(lv_yy) = CONV i( val(2) ).
    DATA(lv_mm) = CONV i( val+2(2) ).
    DATA(lv_dd) = CONV i( val+4(2) ).

    " GS1 General Specifications 7.12: a year more than 50 years ahead is in
    " the past century, one more than 49 years back in the next century
    DATA(lv_ref_year) = CONV i( ref_date(4) ).
    DATA(lv_century) = lv_ref_year - lv_ref_year MOD 100.
    DATA(lv_diff) = lv_yy - lv_ref_year MOD 100.
    IF lv_diff >= 51.
      lv_century = lv_century - 100.
    ELSEIF lv_diff <= -50.
      lv_century = lv_century + 100.
    ENDIF.
    DATA(lv_year) = lv_century + lv_yy.

    IF lv_mm < 1 OR lv_mm > 12.
      RAISE EXCEPTION TYPE zabaputil_cx_util_util_error
        EXPORTING
          val = |GS1: invalid date { val }|.
    ENDIF.

    " last day of the month = first day of the next month - 1
    IF lv_mm = 12.
      lv_next = |{ lv_year + 1 WIDTH = 4 ALIGN = RIGHT PAD = `0` }0101|.
    ELSE.
      lv_next = |{ lv_year WIDTH = 4 ALIGN = RIGHT PAD = `0` }{ lv_mm + 1 WIDTH = 2 ALIGN = RIGHT PAD = `0` }01|.
    ENDIF.
    DATA(lv_last) = CONV d( lv_next - 1 ).
    DATA(lv_last_day) = CONV i( lv_last+6(2) ).

    IF lv_dd = 0.
      result = lv_last.
    ELSEIF lv_dd > lv_last_day.
      RAISE EXCEPTION TYPE zabaputil_cx_util_util_error
        EXPORTING
          val = |GS1: invalid date { val }|.
    ELSE.
      result = |{ lv_year WIDTH = 4 ALIGN = RIGHT PAD = `0` }{ val+2(4) }|.
    ENDIF.

  ENDMETHOD.


  METHOD barcode_gs1_get_number.

    DATA(lv_digits) = c_trim( CONV string( value ) ).
    DATA(lv_whole) = lv_digits.
    DATA(lv_fraction) = ``.
    DATA(lv_length) = strlen( lv_digits ).

    IF decimals > 0.
      IF decimals < lv_length.
        lv_whole = substring( val = lv_digits
                              len = lv_length - decimals ).
        lv_fraction = substring( val = lv_digits
                                 off = lv_length - decimals ).
      ELSE.
        lv_whole = ``.
        lv_fraction = repeat( val = `0`
                              occ = decimals - lv_length ) && lv_digits.
      ENDIF.
    ENDIF.

    lv_whole = shift_left( val = lv_whole
                           sub = `0` ).
    IF lv_whole IS INITIAL.
      lv_whole = `0`.
    ENDIF.

    result = lv_whole.
    IF lv_fraction IS NOT INITIAL.
      result = |{ lv_whole }.{ lv_fraction }|.
    ENDIF.

  ENDMETHOD.

  METHOD barcode_split_get_scan.

    result = replace( val  = CONV string( val )
                      sub  = cv_char_util_cr_lf
                      with = ``
                      occ  = 0 ).
    result = replace( val  = result
                      sub  = cv_char_util_newline
                      with = ``
                      occ  = 0 ).

  ENDMETHOD.

  METHOD barcode_split_add_value.

    IF found = abap_false OR value IS INITIAL.
      IF field-optional = abap_false.
        RAISE EXCEPTION TYPE zabaputil_cx_util_util_error
          EXPORTING
            val = |Barcode: field { field-name } is missing|.
      ENDIF.
      RETURN.
    ENDIF.

    IF field-len > 0 AND strlen( value ) > field-len.
      RAISE EXCEPTION TYPE zabaputil_cx_util_util_error
        EXPORTING
          val = |Barcode: field { field-name } allows at most { field-len } characters, got { strlen( value ) }|.
    ENDIF.

    INSERT VALUE #( name  = field-name
                    value = value ) INTO TABLE result.

  ENDMETHOD.

  METHOD barcode_split_separator.

    DATA lv_value TYPE string.

    DATA(lv_sep) = CONV string( separator ).
    IF lv_sep IS INITIAL.
      RAISE EXCEPTION TYPE zabaputil_cx_util_util_error
        EXPORTING
          val = `Barcode: no separator given`.
    ENDIF.

    DATA(lt_part) = c_split( val = barcode_split_get_scan( val )
                             sep = lv_sep ).
    IF lines( lt_part ) > lines( t_field ).
      RAISE EXCEPTION TYPE zabaputil_cx_util_util_error
        EXPORTING
          val = |Barcode: { lines( lt_part ) } parts, but only { lines( t_field ) } fields|.
    ENDIF.

    LOOP AT t_field INTO DATA(ls_field).
      DATA(lv_tabix) = sy-tabix.
      CLEAR lv_value.
      DATA(lv_found) = abap_false.
      IF lv_tabix <= lines( lt_part ).
        lv_value = lt_part[ lv_tabix ].
        lv_found = abap_true.
      ENDIF.
      barcode_split_add_value( EXPORTING field  = ls_field
                                         value  = lv_value
                                         found  = lv_found
                               CHANGING  result = result ).
    ENDLOOP.

  ENDMETHOD.

  METHOD barcode_split_position.

    DATA lv_value TYPE string.

    DATA(lv_val) = barcode_split_get_scan( val ).
    DATA(lv_len) = strlen( lv_val ).

    LOOP AT t_field INTO DATA(ls_field).
      IF ls_field-pos < 1 OR ls_field-len < 0.
        RAISE EXCEPTION TYPE zabaputil_cx_util_util_error
          EXPORTING
            val = |Barcode: field { ls_field-name } needs a position from 1 on|.
      ENDIF.

      CLEAR lv_value.
      DATA(lv_found) = abap_false.
      DATA(lv_off) = ls_field-pos - 1.
      IF lv_off < lv_len.
        lv_found = abap_true.
        DATA(lv_take) = lv_len - lv_off.
        IF ls_field-len > 0 AND ls_field-len < lv_take.
          lv_take = ls_field-len.
        ENDIF.
        " the padding of a fixed layout is no part of the value
        lv_value = c_trim( substring( val = lv_val
                                      off = lv_off
                                      len = lv_take ) ).
      ENDIF.

      " len is where the field ends here, not a limit to check a value against
      DATA(ls_check) = ls_field.
      ls_check-len = 0.
      barcode_split_add_value( EXPORTING field  = ls_check
                                         value  = lv_value
                                         found  = lv_found
                               CHANGING  result = result ).
    ENDLOOP.

  ENDMETHOD.

  METHOD barcode_split_prefix.

    DATA lt_found TYPE ty_t_barcode_value.

    DATA(lv_sep) = CONV string( separator ).
    IF lv_sep IS INITIAL.
      lv_sep = conv_get_string_by_xstring( CONV xstring( `1D` ) ).
    ENDIF.

    LOOP AT c_split( val = barcode_split_get_scan( val )
                     sep = lv_sep ) INTO DATA(lv_part).
      IF lv_part IS INITIAL.
        CONTINUE.
      ENDIF.

      " the longest prefix that fits: `1T` must not be read as `1`
      DATA(ls_hit) = VALUE ty_s_barcode_field( ).
      DATA(lv_hit) = abap_false.
      LOOP AT t_field INTO DATA(ls_field) WHERE prefix IS NOT INITIAL.
        DATA(lv_plen) = strlen( ls_field-prefix ).
        IF strlen( lv_part ) < lv_plen OR substring( val = lv_part
                                                     len = lv_plen ) <> ls_field-prefix.
          CONTINUE.
        ENDIF.
        IF lv_hit = abap_false OR lv_plen > strlen( ls_hit-prefix ).
          ls_hit = ls_field.
          lv_hit = abap_true.
        ENDIF.
      ENDLOOP.
      IF lv_hit = abap_false.
        RAISE EXCEPTION TYPE zabaputil_cx_util_util_error
          EXPORTING
            val = |Barcode: no field starts like { c_truncate( val = lv_part
                                                               max = 20 ) }|.
      ENDIF.

      IF line_exists( lt_found[ name = ls_hit-name ] ).
        RAISE EXCEPTION TYPE zabaputil_cx_util_util_error
          EXPORTING
            val = |Barcode: field { ls_hit-name } comes twice|.
      ENDIF.
      INSERT VALUE #( name  = ls_hit-name
                      value = substring( val = lv_part
                                         off = strlen( ls_hit-prefix ) ) ) INTO TABLE lt_found.
    ENDLOOP.

    LOOP AT t_field INTO ls_field WHERE prefix IS NOT INITIAL.
      DATA(lv_value) = ``.
      DATA(lv_found) = abap_false.
      IF line_exists( lt_found[ name = ls_field-name ] ).
        lv_value = lt_found[ name = ls_field-name ]-value.
        lv_found = abap_true.
      ENDIF.
      barcode_split_add_value( EXPORTING field  = ls_field
                                         value  = lv_value
                                         found  = lv_found
                               CHANGING  result = result ).
    ENDLOOP.

  ENDMETHOD.

  METHOD barcode_gs1_calc_check_digit.

    DATA lv_sum TYPE i.

    DATA(lv_val) = c_trim( CONV string( val ) ).
    IF lv_val IS INITIAL OR lv_val CN `0123456789`.
      RAISE EXCEPTION TYPE zabaputil_cx_util_util_error
        EXPORTING
          val = |GS1: check digit needs digits only: { lv_val }|.
    ENDIF.

    " weights 3, 1, 3, 1, ... starting with the rightmost digit
    DATA(lv_weight) = 3.
    DATA(lv_pos) = strlen( lv_val ) - 1.
    WHILE lv_pos >= 0.
      lv_sum = lv_sum + CONV i( substring( val = lv_val
                                           off = lv_pos
                                           len = 1 ) ) * lv_weight.
      lv_weight = 4 - lv_weight.
      lv_pos = lv_pos - 1.
    ENDWHILE.

    result = |{ ( 10 - lv_sum MOD 10 ) MOD 10 }|.

  ENDMETHOD.

  METHOD check_is_gs1_check_digit.

    DATA(lv_val) = c_trim( CONV string( val ) ).
    DATA(lv_len) = strlen( lv_val ).
    IF lv_len < 2 OR lv_val CN `0123456789`.
      result = abap_false.
      RETURN.
    ENDIF.

    DATA(lv_body) = substring( val = lv_val
                               len = lv_len - 1 ).
    DATA(lv_digit) = substring( val = lv_val
                                off = lv_len - 1 ).
    result = xsdbool( barcode_gs1_calc_check_digit( lv_body ) = lv_digit ).

  ENDMETHOD.

  METHOD barcode_gs1_find_rule.

    IF gt_gs1_rule IS INITIAL.
      gt_gs1_rule = barcode_gs1_get_rules( ).
    ENDIF.

    " the longest prefix first: 4-digit AIs (7003), then the 3-digit ones and
    " the 3-digit prefixes of the measure AIs (310n), then the 2-digit AIs
    DATA(lv_len) = 4.
    WHILE lv_len >= 2.
      IF strlen( val ) >= lv_len.
        DATA(lv_prefix) = substring( val = val
                                     len = lv_len ).
        LOOP AT gt_gs1_rule INTO result WHERE prefix = lv_prefix.
          RETURN.
        ENDLOOP.
      ENDIF.
      lv_len = lv_len - 1.
    ENDWHILE.
    CLEAR result.

  ENDMETHOD.

  METHOD barcode_gs1_get_rules.

    " GS1 General Specifications, section 3 (application identifiers):
    " len = fixed length, or the maximum length with var = abap_true
    result = VALUE #(
      ( prefix = `00`   ai_len = 2 len = 18 numeric = abap_true check = abap_true title = `SSCC` )
      ( prefix = `01`   ai_len = 2 len = 14 numeric = abap_true check = abap_true title = `GTIN` )
      ( prefix = `02`   ai_len = 2 len = 14 numeric = abap_true check = abap_true title = `CONTENT` )
      ( prefix = `03`   ai_len = 2 len = 14 numeric = abap_true check = abap_true title = `MTO GTIN` )
      ( prefix = `10`   ai_len = 2 len = 20 var = abap_true title = `BATCH/LOT` )
      ( prefix = `11`   ai_len = 2 len = 6 numeric = abap_true is_date = abap_true title = `PROD DATE` )
      ( prefix = `12`   ai_len = 2 len = 6 numeric = abap_true is_date = abap_true title = `DUE DATE` )
      ( prefix = `13`   ai_len = 2 len = 6 numeric = abap_true is_date = abap_true title = `PACK DATE` )
      ( prefix = `15`   ai_len = 2 len = 6 numeric = abap_true is_date = abap_true title = `BEST BEFORE or BEST BY` )
      ( prefix = `16`   ai_len = 2 len = 6 numeric = abap_true is_date = abap_true title = `SELL BY` )
      ( prefix = `17`   ai_len = 2 len = 6 numeric = abap_true is_date = abap_true title = `USE BY or EXPIRY` )
      ( prefix = `20`   ai_len = 2 len = 2 numeric = abap_true title = `VARIANT` )
      ( prefix = `21`   ai_len = 2 len = 20 var = abap_true title = `SERIAL` )
      ( prefix = `22`   ai_len = 2 len = 20 var = abap_true title = `CPV` )
      ( prefix = `235`  ai_len = 3 len = 28 var = abap_true title = `TPX` )
      ( prefix = `240`  ai_len = 3 len = 30 var = abap_true title = `ADDITIONAL ID` )
      ( prefix = `241`  ai_len = 3 len = 30 var = abap_true title = `CUST. PART No.` )
      ( prefix = `242`  ai_len = 3 len = 6 var = abap_true numeric = abap_true title = `MTO VARIANT` )
      ( prefix = `243`  ai_len = 3 len = 20 var = abap_true title = `PCN` )
      ( prefix = `250`  ai_len = 3 len = 30 var = abap_true title = `SECONDARY SERIAL` )
      ( prefix = `251`  ai_len = 3 len = 30 var = abap_true title = `REF. TO SOURCE` )
      ( prefix = `253`  ai_len = 3 len = 30 var = abap_true title = `GDTI` )
      ( prefix = `254`  ai_len = 3 len = 20 var = abap_true title = `GLN EXTENSION COMPONENT` )
      ( prefix = `255`  ai_len = 3 len = 25 var = abap_true numeric = abap_true title = `GCN` )
      ( prefix = `30`   ai_len = 2 len = 8 var = abap_true numeric = abap_true title = `VAR. COUNT` )
      ( prefix = `310`  ai_len = 4 len = 6 numeric = abap_true decimals = abap_true title = `NET WEIGHT (kg)` )
      ( prefix = `311`  ai_len = 4 len = 6 numeric = abap_true decimals = abap_true title = `LENGTH (m)` )
      ( prefix = `312`  ai_len = 4 len = 6 numeric = abap_true decimals = abap_true title = `WIDTH (m)` )
      ( prefix = `313`  ai_len = 4 len = 6 numeric = abap_true decimals = abap_true title = `HEIGHT (m)` )
      ( prefix = `314`  ai_len = 4 len = 6 numeric = abap_true decimals = abap_true title = `AREA (m2)` )
      ( prefix = `315`  ai_len = 4 len = 6 numeric = abap_true decimals = abap_true title = `NET VOLUME (l)` )
      ( prefix = `316`  ai_len = 4 len = 6 numeric = abap_true decimals = abap_true title = `NET VOLUME (m3)` )
      ( prefix = `320`  ai_len = 4 len = 6 numeric = abap_true decimals = abap_true title = `NET WEIGHT (lb)` )
      ( prefix = `321`  ai_len = 4 len = 6 numeric = abap_true decimals = abap_true title = `LENGTH (in)` )
      ( prefix = `322`  ai_len = 4 len = 6 numeric = abap_true decimals = abap_true title = `LENGTH (ft)` )
      ( prefix = `323`  ai_len = 4 len = 6 numeric = abap_true decimals = abap_true title = `LENGTH (yd)` )
      ( prefix = `324`  ai_len = 4 len = 6 numeric = abap_true decimals = abap_true title = `WIDTH (in)` )
      ( prefix = `325`  ai_len = 4 len = 6 numeric = abap_true decimals = abap_true title = `WIDTH (ft)` )
      ( prefix = `326`  ai_len = 4 len = 6 numeric = abap_true decimals = abap_true title = `WIDTH (yd)` )
      ( prefix = `327`  ai_len = 4 len = 6 numeric = abap_true decimals = abap_true title = `HEIGHT (in)` )
      ( prefix = `328`  ai_len = 4 len = 6 numeric = abap_true decimals = abap_true title = `HEIGHT (ft)` )
      ( prefix = `329`  ai_len = 4 len = 6 numeric = abap_true decimals = abap_true title = `HEIGHT (yd)` )
      ( prefix = `330`  ai_len = 4 len = 6 numeric = abap_true decimals = abap_true title = `GROSS WEIGHT (kg)` )
      ( prefix = `331`  ai_len = 4 len = 6 numeric = abap_true decimals = abap_true title = `LENGTH (m), log` )
      ( prefix = `332`  ai_len = 4 len = 6 numeric = abap_true decimals = abap_true title = `WIDTH (m), log` )
      ( prefix = `333`  ai_len = 4 len = 6 numeric = abap_true decimals = abap_true title = `HEIGHT (m), log` )
      ( prefix = `334`  ai_len = 4 len = 6 numeric = abap_true decimals = abap_true title = `AREA (m2), log` )
      ( prefix = `335`  ai_len = 4 len = 6 numeric = abap_true decimals = abap_true title = `VOLUME (l), log` )
      ( prefix = `336`  ai_len = 4 len = 6 numeric = abap_true decimals = abap_true title = `VOLUME (m3), log` )
      ( prefix = `337`  ai_len = 4 len = 6 numeric = abap_true decimals = abap_true title = `KG PER m2` )
      ( prefix = `340`  ai_len = 4 len = 6 numeric = abap_true decimals = abap_true title = `GROSS WEIGHT (lb)` )
      ( prefix = `341`  ai_len = 4 len = 6 numeric = abap_true decimals = abap_true title = `LENGTH (in), log` )
      ( prefix = `342`  ai_len = 4 len = 6 numeric = abap_true decimals = abap_true title = `LENGTH (ft), log` )
      ( prefix = `343`  ai_len = 4 len = 6 numeric = abap_true decimals = abap_true title = `LENGTH (yd), log` )
      ( prefix = `344`  ai_len = 4 len = 6 numeric = abap_true decimals = abap_true title = `WIDTH (in), log` )
      ( prefix = `345`  ai_len = 4 len = 6 numeric = abap_true decimals = abap_true title = `WIDTH (ft), log` )
      ( prefix = `346`  ai_len = 4 len = 6 numeric = abap_true decimals = abap_true title = `WIDTH (yd), log` )
      ( prefix = `347`  ai_len = 4 len = 6 numeric = abap_true decimals = abap_true title = `HEIGHT (in), log` )
      ( prefix = `348`  ai_len = 4 len = 6 numeric = abap_true decimals = abap_true title = `HEIGHT (ft), log` )
      ( prefix = `349`  ai_len = 4 len = 6 numeric = abap_true decimals = abap_true title = `HEIGHT (yd), log` )
      ( prefix = `350`  ai_len = 4 len = 6 numeric = abap_true decimals = abap_true title = `AREA (in2)` )
      ( prefix = `351`  ai_len = 4 len = 6 numeric = abap_true decimals = abap_true title = `AREA (ft2)` )
      ( prefix = `352`  ai_len = 4 len = 6 numeric = abap_true decimals = abap_true title = `AREA (yd2)` )
      ( prefix = `353`  ai_len = 4 len = 6 numeric = abap_true decimals = abap_true title = `AREA (in2), log` )
      ( prefix = `354`  ai_len = 4 len = 6 numeric = abap_true decimals = abap_true title = `AREA (ft2), log` )
      ( prefix = `355`  ai_len = 4 len = 6 numeric = abap_true decimals = abap_true title = `AREA (yd2), log` )
      ( prefix = `356`  ai_len = 4 len = 6 numeric = abap_true decimals = abap_true title = `NET WEIGHT (t oz)` )
      ( prefix = `357`  ai_len = 4 len = 6 numeric = abap_true decimals = abap_true title = `NET VOLUME (oz)` )
      ( prefix = `360`  ai_len = 4 len = 6 numeric = abap_true decimals = abap_true title = `NET VOLUME (qt)` )
      ( prefix = `361`  ai_len = 4 len = 6 numeric = abap_true decimals = abap_true title = `NET VOLUME (g)` )
      ( prefix = `362`  ai_len = 4 len = 6 numeric = abap_true decimals = abap_true title = `VOLUME (qt), log` )
      ( prefix = `363`  ai_len = 4 len = 6 numeric = abap_true decimals = abap_true title = `VOLUME (g), log` )
      ( prefix = `364`  ai_len = 4 len = 6 numeric = abap_true decimals = abap_true title = `VOLUME (in3)` )
      ( prefix = `365`  ai_len = 4 len = 6 numeric = abap_true decimals = abap_true title = `VOLUME (ft3)` )
      ( prefix = `366`  ai_len = 4 len = 6 numeric = abap_true decimals = abap_true title = `VOLUME (yd3)` )
      ( prefix = `367`  ai_len = 4 len = 6 numeric = abap_true decimals = abap_true title = `VOLUME (in3), log` )
      ( prefix = `368`  ai_len = 4 len = 6 numeric = abap_true decimals = abap_true title = `VOLUME (ft3), log` )
      ( prefix = `369`  ai_len = 4 len = 6 numeric = abap_true decimals = abap_true title = `VOLUME (yd3), log` )
      ( prefix = `37`   ai_len = 2 len = 8 var = abap_true numeric = abap_true title = `COUNT` )
      ( prefix = `390`  ai_len = 4 len = 15 var = abap_true numeric = abap_true decimals = abap_true title = `AMOUNT` )
      ( prefix = `391`  ai_len = 4 len = 18 var = abap_true numeric = abap_true decimals = abap_true title = `AMOUNT` )
      ( prefix = `392`  ai_len = 4 len = 15 var = abap_true numeric = abap_true decimals = abap_true title = `PRICE` )
      ( prefix = `393`  ai_len = 4 len = 18 var = abap_true numeric = abap_true decimals = abap_true title = `PRICE` )
      ( prefix = `394`  ai_len = 4 len = 4 numeric = abap_true decimals = abap_true title = `PRCNT OFF` )
      ( prefix = `395`  ai_len = 4 len = 6 numeric = abap_true decimals = abap_true title = `PRICE/UoM` )
      ( prefix = `400`  ai_len = 3 len = 30 var = abap_true title = `ORDER NUMBER` )
      ( prefix = `401`  ai_len = 3 len = 30 var = abap_true title = `GINC` )
      ( prefix = `402`  ai_len = 3 len = 17 numeric = abap_true title = `GSIN` )
      ( prefix = `403`  ai_len = 3 len = 30 var = abap_true title = `ROUTE` )
      ( prefix = `410`  ai_len = 3 len = 13 numeric = abap_true check = abap_true title = `SHIP TO LOC` )
      ( prefix = `411`  ai_len = 3 len = 13 numeric = abap_true check = abap_true title = `BILL TO` )
      ( prefix = `412`  ai_len = 3 len = 13 numeric = abap_true check = abap_true title = `PURCHASE FROM` )
      ( prefix = `413`  ai_len = 3 len = 13 numeric = abap_true check = abap_true title = `SHIP FOR LOC` )
      ( prefix = `414`  ai_len = 3 len = 13 numeric = abap_true check = abap_true title = `LOC No.` )
      ( prefix = `415`  ai_len = 3 len = 13 numeric = abap_true check = abap_true title = `PAY TO` )
      ( prefix = `416`  ai_len = 3 len = 13 numeric = abap_true check = abap_true title = `PROD/SERV LOC` )
      ( prefix = `417`  ai_len = 3 len = 13 numeric = abap_true check = abap_true title = `PARTY` )
      ( prefix = `420`  ai_len = 3 len = 20 var = abap_true title = `SHIP TO POST` )
      ( prefix = `421`  ai_len = 3 len = 12 var = abap_true title = `SHIP TO POST` )
      ( prefix = `422`  ai_len = 3 len = 3 numeric = abap_true title = `ORIGIN` )
      ( prefix = `423`  ai_len = 3 len = 15 var = abap_true numeric = abap_true title = `COUNTRY - INITIAL PROCESS.` )
      ( prefix = `424`  ai_len = 3 len = 3 numeric = abap_true title = `COUNTRY - PROCESS.` )
      ( prefix = `425`  ai_len = 3 len = 15 var = abap_true numeric = abap_true title = `COUNTRY - DISASSEMBLY` )
      ( prefix = `426`  ai_len = 3 len = 3 numeric = abap_true title = `COUNTRY - FULL PROCESS` )
      ( prefix = `7001` ai_len = 4 len = 13 numeric = abap_true title = `NSN` )
      ( prefix = `7002` ai_len = 4 len = 30 var = abap_true title = `MEAT CUT` )
      ( prefix = `7003` ai_len = 4 len = 10 numeric = abap_true title = `EXPIRY TIME` )
      ( prefix = `7004` ai_len = 4 len = 4 var = abap_true numeric = abap_true title = `ACTIVE POTENCY` )
      ( prefix = `7005` ai_len = 4 len = 12 var = abap_true title = `CATCH AREA` )
      ( prefix = `7006` ai_len = 4 len = 6 numeric = abap_true is_date = abap_true title = `FIRST FREEZE DATE` )
      ( prefix = `7007` ai_len = 4 len = 12 var = abap_true numeric = abap_true title = `HARVEST DATE` )
      ( prefix = `7008` ai_len = 4 len = 3 var = abap_true title = `AQUATIC SPECIES` )
      ( prefix = `7009` ai_len = 4 len = 10 var = abap_true title = `FISHING GEAR TYPE` )
      ( prefix = `7010` ai_len = 4 len = 2 var = abap_true title = `PROD METHOD` )
      ( prefix = `8001` ai_len = 4 len = 14 numeric = abap_true title = `DIMENSIONS` )
      ( prefix = `8002` ai_len = 4 len = 20 var = abap_true title = `CMT No.` )
      ( prefix = `8003` ai_len = 4 len = 30 var = abap_true title = `GRAI` )
      ( prefix = `8004` ai_len = 4 len = 30 var = abap_true title = `GIAI` )
      ( prefix = `8005` ai_len = 4 len = 6 numeric = abap_true title = `PRICE PER UNIT` )
      ( prefix = `8006` ai_len = 4 len = 18 numeric = abap_true title = `ITIP` )
      ( prefix = `8007` ai_len = 4 len = 34 var = abap_true title = `IBAN` )
      ( prefix = `8008` ai_len = 4 len = 12 var = abap_true numeric = abap_true title = `PROD TIME` )
      ( prefix = `8010` ai_len = 4 len = 30 var = abap_true title = `CPID` )
      ( prefix = `8011` ai_len = 4 len = 12 var = abap_true numeric = abap_true title = `CPID SERIAL` )
      ( prefix = `8012` ai_len = 4 len = 20 var = abap_true title = `VERSION` )
      ( prefix = `8013` ai_len = 4 len = 25 var = abap_true title = `GMN` )
      ( prefix = `8017` ai_len = 4 len = 18 numeric = abap_true check = abap_true title = `GSRN - PROVIDER` )
      ( prefix = `8018` ai_len = 4 len = 18 numeric = abap_true check = abap_true title = `GSRN - RECIPIENT` )
      ( prefix = `8019` ai_len = 4 len = 10 var = abap_true numeric = abap_true title = `SRIN` )
      ( prefix = `8020` ai_len = 4 len = 25 var = abap_true title = `REF No.` )
      ( prefix = `8200` ai_len = 4 len = 70 var = abap_true title = `PRODUCT URL` )
      ( prefix = `90`   ai_len = 2 len = 30 var = abap_true title = `INTERNAL` )
      ( prefix = `91`   ai_len = 2 len = 90 var = abap_true title = `INTERNAL` )
      ( prefix = `92`   ai_len = 2 len = 90 var = abap_true title = `INTERNAL` )
      ( prefix = `93`   ai_len = 2 len = 90 var = abap_true title = `INTERNAL` )
      ( prefix = `94`   ai_len = 2 len = 90 var = abap_true title = `INTERNAL` )
      ( prefix = `95`   ai_len = 2 len = 90 var = abap_true title = `INTERNAL` )
      ( prefix = `96`   ai_len = 2 len = 90 var = abap_true title = `INTERNAL` )
      ( prefix = `97`   ai_len = 2 len = 90 var = abap_true title = `INTERNAL` )
      ( prefix = `98`   ai_len = 2 len = 90 var = abap_true title = `INTERNAL` )
      ( prefix = `99`   ai_len = 2 len = 90 var = abap_true title = `INTERNAL` ) ).

  ENDMETHOD.


  METHOD x_raise_on_cloud.

    IF check_abap_cloud( ).
      RAISE EXCEPTION TYPE zabaputil_cx_util_util_error
        EXPORTING
          val = |{ method }: not available on ABAP Cloud|.
    ENDIF.

  ENDMETHOD.

  METHOD sys_langu.

    " a two-letter ISO code (EN, DE) becomes the one-letter ERP key
    DATA(lv_val) = c_trim( CONV string( val ) ).
    IF strlen( lv_val ) = 2.
      result = lang_iso_to_sap( lv_val ).
    ELSE.
      result = lv_val.
    ENDIF.

  ENDMETHOD.

  METHOD sys_fm_call.

    DATA lv_function TYPE c LENGTH 30.

    lv_function = c_trim_upper( function ).

    CALL FUNCTION lv_function
      PARAMETER-TABLE t_param
      EXCEPTION-TABLE t_exception.
    result = sy-subrc.

  ENDMETHOD.

  METHOD sys_fm_get_interface.

    DATA lr_params      TYPE REF TO data.
    DATA lv_funcname    TYPE c LENGTH 30.
    DATA lv_destination TYPE c LENGTH 32.
    DATA lv_fm          TYPE string.
    FIELD-SYMBOLS <params> TYPE STANDARD TABLE.
    FIELD-SYMBOLS <param>  TYPE any.
    FIELD-SYMBOLS <field>  TYPE any.

    lv_funcname    = c_trim_upper( function ).
    lv_destination = destination.
    CREATE DATA lr_params TYPE STANDARD TABLE OF (`RFC_FUNINT`).
    ASSIGN lr_params->* TO <params>.

    " a static parameter list: RFC takes no parameter table below 7.57
    " (sys_fm_call), the name stays dynamic for ABAP Cloud
    lv_fm = `RFC_GET_FUNCTION_INTERFACE`.
    IF lv_destination IS INITIAL.
      CALL FUNCTION lv_fm
        EXPORTING
          funcname      = lv_funcname
        TABLES
          params        = <params>
        EXCEPTIONS
          fu_not_found  = 1
          error_message = 3
          OTHERS        = 2.
    ELSE.
      CALL FUNCTION lv_fm
        DESTINATION lv_destination
        EXPORTING
          funcname              = lv_funcname
        TABLES
          params                = <params>
        EXCEPTIONS
          fu_not_found          = 1
          system_failure        = 2
          communication_failure = 2
          OTHERS                = 2.
    ENDIF.
    IF sy-subrc <> 0.
      RAISE EXCEPTION TYPE zabaputil_cx_util_util_error
        EXPORTING
          val = |function module { lv_funcname } not found|.
    ENDIF.

    LOOP AT <params> ASSIGNING <param>.
      DATA(ls_param) = VALUE ty_s_fm_param( ).
      ASSIGN COMPONENT `PARAMCLASS` OF STRUCTURE <param> TO <field>.
      ls_param-paramclass = <field>.
      ASSIGN COMPONENT `PARAMETER` OF STRUCTURE <param> TO <field>.
      ls_param-parameter = c_trim( CONV string( <field> ) ).
      ASSIGN COMPONENT `OPTIONAL` OF STRUCTURE <param> TO <field>.
      ls_param-optional = xsdbool( <field> IS NOT INITIAL ).

      ASSIGN COMPONENT `TABNAME` OF STRUCTURE <param> TO <field>.
      DATA(lv_tabname) = c_trim( CONV string( <field> ) ).
      ASSIGN COMPONENT `FIELDNAME` OF STRUCTURE <param> TO <field>.
      DATA(lv_fieldname) = c_trim( CONV string( <field> ) ).
      IF lv_tabname IS NOT INITIAL AND lv_fieldname IS NOT INITIAL.
        ls_param-typename = |{ lv_tabname }-{ lv_fieldname }|.
      ELSEIF lv_tabname IS NOT INITIAL.
        ls_param-typename = lv_tabname.
      ELSE.
        " a built-in type: EXID is the ABAP type id - C, N, D, T, P, X keep
        " their length (sys_fm_create_param), a string for them was a type
        " conflict of the dynamic call
        ASSIGN COMPONENT `EXID` OF STRUCTURE <param> TO <field>.
        ls_param-exid = <field>.
        ASSIGN COMPONENT `INTLENGTH` OF STRUCTURE <param> TO <field>.
        IF sy-subrc = 0.
          ls_param-intlength = <field>.
        ENDIF.
        ASSIGN COMPONENT `DECIMALS` OF STRUCTURE <param> TO <field>.
        IF sy-subrc = 0.
          ls_param-decimals = <field>.
        ENDIF.
        CASE ls_param-exid.
          WHEN `y`.
            ls_param-typename = `XSTRING`.
          WHEN `I`.
            ls_param-typename = `INT4`.
          WHEN `C` OR `N` OR `D` OR `T` OR `P` OR `X` OR `F`.
            " no name - sys_fm_create_param builds the type
          WHEN OTHERS.
            ls_param-typename = `STRING`.
        ENDCASE.
      ENDIF.

      INSERT ls_param INTO TABLE result.
    ENDLOOP.

  ENDMETHOD.

  METHOD sys_fm_create_param.

    DATA lo_elem TYPE REF TO cl_abap_elemdescr.

    IF param-typename IS INITIAL AND param-exid IS NOT INITIAL.
      DATA(lv_chars) = COND i( WHEN param-intlength > 0 THEN param-intlength / cv_char_util_charsize ELSE 1 ).
      DATA(lv_bytes) = COND i( WHEN param-intlength > 0 THEN param-intlength ELSE 1 ).
      CASE param-exid.
        WHEN `C`.
          lo_elem = cl_abap_elemdescr=>get_c( lv_chars ).
        WHEN `N`.
          lo_elem = cl_abap_elemdescr=>get_n( lv_chars ).
        WHEN `D`.
          lo_elem = cl_abap_elemdescr=>get_d( ).
        WHEN `T`.
          lo_elem = cl_abap_elemdescr=>get_t( ).
        WHEN `P`.
          lo_elem = cl_abap_elemdescr=>get_p( p_length   = lv_bytes
                                              p_decimals = param-decimals ).
        WHEN `X`.
          lo_elem = cl_abap_elemdescr=>get_x( lv_bytes ).
        WHEN `F`.
          lo_elem = cl_abap_elemdescr=>get_f( ).
      ENDCASE.
      IF lo_elem IS BOUND.
        IF param-paramclass = `T`.
          DATA(lo_table) = cl_abap_tabledescr=>create( lo_elem ).
          CREATE DATA result TYPE HANDLE lo_table.
        ELSE.
          CREATE DATA result TYPE HANDLE lo_elem.
        ENDIF.
        RETURN.
      ENDIF.
    ENDIF.

    IF param-paramclass = `T`.
      CREATE DATA result TYPE STANDARD TABLE OF (param-typename).
    ELSE.
      CREATE DATA result TYPE (param-typename).
    ENDIF.

  ENDMETHOD.


  METHOD bapi_finish.

    DATA lv_fm     TYPE c LENGTH 30.
    DATA lr_return TYPE REF TO data.
    FIELD-SYMBOLS <ls_return> TYPE any.

    IF bapi_check_is_error( ct_bapiret ) = abap_true.
      cv_is_error = abap_true.
    ENDIF.

    IF iv_commit = abap_false.
      RETURN.
    ENDIF.

    " called by name, so the class compiles where the modules do not exist
    TRY.
        IF cv_is_error = abap_true.
          lv_fm = `BAPI_TRANSACTION_ROLLBACK`.
          CALL FUNCTION lv_fm.
          RETURN.
        ENDIF.

        CREATE DATA lr_return TYPE (`BAPIRET2`).
        ASSIGN lr_return->* TO <ls_return>.
        lv_fm = `BAPI_TRANSACTION_COMMIT`.
        CALL FUNCTION lv_fm
          EXPORTING
            wait   = abap_true
          IMPORTING
            return = <ls_return>.
        DATA(lv_type) = bapi_get_type( <ls_return> ).
        IF lv_type CA `EAX` AND lv_type IS NOT INITIAL.
          bapi_msg_add_bapiret2( EXPORTING is_return  = <ls_return>
                                 CHANGING  ct_bapiret = ct_bapiret ).
          cv_is_error = abap_true.
        ENDIF.

      CATCH cx_root INTO DATA(lx_error).
        bapi_msg_add_exception( EXPORTING ix_error   = lx_error
                                CHANGING  ct_bapiret = ct_bapiret ).
        cv_is_error = abap_true.
    ENDTRY.

  ENDMETHOD.

  METHOD bapi_check_is_error.

    FIELD-SYMBOLS <ls_row> TYPE any.

    LOOP AT it_bapiret ASSIGNING <ls_row>.
      DATA(lv_type) = bapi_get_type( <ls_row> ).
      IF lv_type CA `EAX` AND lv_type IS NOT INITIAL.
        rv_error = abap_true.
        RETURN.
      ENDIF.
    ENDLOOP.

  ENDMETHOD.


  METHOD bapi_msg_add_text.

    bapi_msg_add( EXPORTING it_msg     = VALUE #( ( type = iv_type
                                                    text = iv_text ) )
                  CHANGING  ct_bapiret = ct_bapiret ).

  ENDMETHOD.

  METHOD bapi_msg_add_exception.

    bapi_msg_add( EXPORTING it_msg     = msg_get_t( ix_error )
                            iv_type    = `E`
                  CHANGING  ct_bapiret = ct_bapiret ).

  ENDMETHOD.

  METHOD bapi_msg_add_bapiret2.

    DATA lr_row TYPE REF TO data.
    FIELD-SYMBOLS <ls_row> TYPE any.

    IF is_return IS INITIAL.
      RETURN.
    ENDIF.

    CREATE DATA lr_row LIKE LINE OF ct_bapiret.
    ASSIGN lr_row->* TO <ls_row>.
    MOVE-CORRESPONDING is_return TO <ls_row>.
    INSERT <ls_row> INTO TABLE ct_bapiret.

  ENDMETHOD.


  METHOD bapi_msg_add.

    DATA lr_row  TYPE REF TO data.
    DATA lt_name TYPE string_table.
    DATA lv_name TYPE string.
    FIELD-SYMBOLS <ls_row> TYPE any.
    FIELD-SYMBOLS <lv_val> TYPE any.

    LOOP AT it_msg INTO DATA(ls_msg).
      CREATE DATA lr_row LIKE LINE OF ct_bapiret.
      ASSIGN lr_row->* TO <ls_row>.

      DATA(lt_value) = VALUE ty_t_name_value(
        ( n = `TYPE MSGTY`           v = COND #( WHEN iv_type IS NOT INITIAL THEN iv_type ELSE to_upper( ls_msg-type ) ) )
        ( n = `ID MSGID`             v = ls_msg-id )
        ( n = `NUMBER MSGNO`         v = ls_msg-no )
        ( n = `MESSAGE`              v = ls_msg-text )
        ( n = `MESSAGE_V1 MSGV1`     v = ls_msg-v1 )
        ( n = `MESSAGE_V2 MSGV2`     v = ls_msg-v2 )
        ( n = `MESSAGE_V3 MSGV3`     v = ls_msg-v3 )
        ( n = `MESSAGE_V4 MSGV4`     v = ls_msg-v4 ) ).

      LOOP AT lt_value INTO DATA(ls_value) WHERE v IS NOT INITIAL.
        " assigned here and not through bapi_assign_component: a reference
        " to a component of an IMPORTING parameter stays write-protected,
        " and the write through it is MOVE_TO_LIT_NOTALLOWED_NODATA
        SPLIT ls_value-n AT ` ` INTO TABLE lt_name.
        LOOP AT lt_name INTO lv_name.
          ASSIGN COMPONENT lv_name OF STRUCTURE <ls_row> TO <lv_val>.
          IF sy-subrc = 0.
            <lv_val> = ls_value-v.
            EXIT.
          ENDIF.
        ENDLOOP.
      ENDLOOP.

      IF <ls_row> IS NOT INITIAL.
        INSERT <ls_row> INTO TABLE ct_bapiret.
      ENDIF.
    ENDLOOP.

  ENDMETHOD.

  METHOD bapi_get_type.

    FIELD-SYMBOLS <lv_type> TYPE any.

    DATA(lr_type) = bapi_assign_component( iv_names = `TYPE MSGTY`
                                           is_data  = is_data ).
    IF lr_type IS BOUND.
      ASSIGN lr_type->* TO <lv_type>.
      rv_type = <lv_type>.
    ENDIF.

  ENDMETHOD.

  METHOD bapi_assign_component.

    FIELD-SYMBOLS <lv_comp> TYPE any.

    SPLIT iv_names AT ` ` INTO TABLE DATA(lt_name).
    LOOP AT lt_name INTO DATA(lv_name).
      ASSIGN COMPONENT lv_name OF STRUCTURE is_data TO <lv_comp>.
      IF sy-subrc = 0.
        rr = REF #( <lv_comp> ).
        RETURN.
      ENDIF.
    ENDLOOP.

  ENDMETHOD.


  METHOD conv_alpha_out.

    rv_result = condense( CONV string( iv_value ) ).
    IF rv_result CO `0123456789` AND rv_result IS NOT INITIAL.
      rv_result = shift_left( val = rv_result
                              sub = `0` ).
      IF rv_result IS INITIAL.
        rv_result = `0`.
      ENDIF.
    ENDIF.

  ENDMETHOD.

  METHOD conv_number_to_string_short.

    IF val = 0.
      IF zero_as_blank = abap_false.
        result = `0`.
      ENDIF.
      RETURN.
    ENDIF.

    result = condense( |{ CONV decfloat34( val ) }| ).
    IF result CA `.`.
      result = shift_right( val = result
                            sub = `0` ).
      result = shift_right( val = result
                            sub = `.` ).
      result = condense( result ).
      " an initial separator is a dot, as in conv_number_to_string - replaced
      " by nothing, 0.5 came out as `05`
      IF sep_decimal IS NOT INITIAL.
        result = replace( val  = result
                          sub  = `.`
                          with = sep_decimal ).
      ENDIF.
    ENDIF.

  ENDMETHOD.

  METHOD rtti_get_comp_as_string.

    result = condense( get_comp_str( val  = val
                                     comp = comp ) ).

  ENDMETHOD.

  METHOD conv_alpha_in.

    rv_result = condense( CONV string( iv_value ) ).
    IF rv_result CO `0123456789` AND rv_result IS NOT INITIAL.
      rv_result = c_pad_left( val = rv_result
                              len = iv_length ).
    ENDIF.

  ENDMETHOD.

  METHOD range_alpha_in.

    result = val.
    LOOP AT result ASSIGNING FIELD-SYMBOL(<ls_line>).
      IF <ls_line>-option = `CP` OR <ls_line>-option = `NP`.
        CONTINUE.
      ENDIF.
      <ls_line>-low = conv_alpha_in( iv_value  = <ls_line>-low
                                     iv_length = length ).
      <ls_line>-high = conv_alpha_in( iv_value  = <ls_line>-high
                                      iv_length = length ).
    ENDLOOP.

  ENDMETHOD.


  METHOD csv_escape_cell.

    result = val.
    " no separator, none to look for: find( ) raises CX_SY_STRG_PAR_VAL for
    " an empty sub. Quotes and line breaks still need the quotes
    IF result NA |"\n\r|.
      IF separator IS INITIAL.
        RETURN.
      ENDIF.
      IF find( val = result
               sub = separator ) < 0.
        RETURN.
      ENDIF.
    ENDIF.
    result = replace( val  = result
                      sub  = `"`
                      with = `""`
                      occ  = 0 ).
    result = |"{ result }"|.

  ENDMETHOD.


  METHOD msg_get_rap_cause_value.

    " the name of an IF_ABAP_BEHV=>T_FAIL_CAUSE value to its base value;
    " -1 for a name this release does not know, which the text keeps
    " the name in a variable: a SWITCH on to_upper( ) becomes a CASE on it
    " in the 7.02 downport, which 7.02 does not take
    DATA(lv_cause) = to_upper( name ).
    result = SWITCH i( lv_cause
      WHEN `UNSPECIFIC`      THEN 0
      WHEN `UNAUTHORIZED`    THEN 401
      WHEN `NOT_FOUND`       THEN 404
      WHEN `CONFLICT`        THEN 409
      WHEN `LOCKED`          THEN 423
      WHEN `DEPENDENCY`      THEN 424
      WHEN `NOT_IMPLEMENTED` THEN 501
      WHEN `DISABLED`        THEN 4221
      WHEN `READONLY`        THEN 4222
      ELSE -1 ).

  ENDMETHOD.


  METHOD conv_get_string_by_xstring_cp.

    DATA conv          TYPE REF TO object.
    DATA conv_codepage TYPE c LENGTH 21.
    DATA conv_in_class TYPE c LENGTH 18.
    DATA lv_encoding   TYPE c LENGTH 20.
    DATA lx_first      TYPE REF TO cx_root.

    CLEAR result.
    invalid = abap_false.

    TRY.

        conv_codepage = `CL_ABAP_CONV_CODEPAGE`.
        CALL METHOD (conv_codepage)=>create_in
          EXPORTING
            codepage = codepage
          RECEIVING
            instance = conv.

        CALL METHOD conv->(`IF_ABAP_CONV_IN~CONVERT`)
          EXPORTING
            source = val
          RECEIVING
            result = result.
        RETURN.

      CATCH cx_sy_conversion_codepage.
        " the API is there and the bytes are not valid in this code page -
        " the classic API would reject them too
        CLEAR result.
        invalid = abap_true.
        RETURN.

      CATCH cx_root INTO lx_first ##NO_HANDLER.
        " deliberate: capturing the cause IS the handling - it is chained into
        " UNSUPPORTED_CODEPAGE_API below if the classic API fails too. Falling
        " through is the point; the modern class is absent on older releases,
        " which is the whole reason both paths exist. A code page the modern
        " class does not know (CX_PARAMETER_INVALID_RANGE) falls through too
    ENDTRY.

    " The classic API. Guarded by its own TRY since 2026-09: it used to be the
    " BODY of the CATCH above, so when it failed too the dynamic-call
    " exception left this method raw. On a release that has neither class -
    " and in any runtime that is not an ERP system, where a dynamic
    " CALL METHOD resolves nothing - that reached the caller as
    " CX_SY_DYN_CALL_ILLEGAL_CLASS, which nothing here catches by name.
    " The view builder is one of those callers and builds its
    " control-character set through this method, so a missing codepage class
    " took down every view render with an exception that named a kernel
    " class rather than the framework.
    TRY.

        conv_in_class = `CL_ABAP_CONV_IN_CE`.
        lv_encoding = encoding.
        CALL METHOD (conv_in_class)=>create
          EXPORTING
            encoding = lv_encoding
          RECEIVING
            conv     = conv.

        CALL METHOD conv->(`CONVERT`)
          EXPORTING
            input = val
          IMPORTING
            data  = result.

      CATCH cx_sy_conversion_codepage.
        CLEAR result.
        invalid = abap_true.

      CATCH cx_root.
        RAISE EXCEPTION TYPE zabaputil_cx_util_util_error
          EXPORTING
            val      = |UNSUPPORTED_CODEPAGE_API - neither CL_ABAP_CONV_CODEPAGE | &&
                       |nor CL_ABAP_CONV_IN_CE could convert here|
            previous = lx_first.
    ENDTRY.

  ENDMETHOD.


  METHOD sys_fm_raise_subrc.

    IF subrc = 0.
      RETURN.
    ENDIF.

    DATA(lv_exception) = `OTHERS`.
    LOOP AT t_exception INTO DATA(ls_exception) WHERE value = subrc.
      lv_exception = ls_exception-name.
    ENDLOOP.
    DATA(lv_msg) = ``.
    IF sy-msgid IS NOT INITIAL.
      lv_msg = |: { text_get( msgid = sy-msgid
                              msgno = sy-msgno
                              v1    = sy-msgv1
                              v2    = sy-msgv2
                              v3    = sy-msgv3
                              v4    = sy-msgv4 ) }|.
    ENDIF.
    RAISE EXCEPTION TYPE zabaputil_cx_util_util_error
      EXPORTING
        val = |{ function } raised { lv_exception }{ lv_msg }|.

  ENDMETHOD.


  METHOD conv_decode_x_base64_abap.

    CONSTANTS lc_alphabet TYPE string VALUE `ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789+/`.
    DATA lv_byte  TYPE x LENGTH 1.
    DATA lv_bits  TYPE i.
    DATA lv_count TYPE i.
    DATA lv_power TYPE i.
    DATA lv_char  TYPE string.
    " the bytes as hex text, converted once at the end - an xstring has no
    " append operator but CONCATENATE ... IN BYTE MODE
    DATA lv_hex   TYPE string.

    DATA(lv_len) = strlen( val ).
    DATA(lv_off) = 0.
    WHILE lv_off < lv_len.
      lv_char = substring( val = val off = lv_off len = 1 ).
      lv_off = lv_off + 1.
      IF lv_char = `=`.
        EXIT.
      ENDIF.
      DATA(lv_value) = find( val = lc_alphabet sub = lv_char ).
      IF lv_value < 0.
        " a line break of a wrapped encoding is no character of it
        IF lv_char = |\n| OR lv_char = |\r| OR lv_char = ` `.
          CONTINUE.
        ENDIF.
        EXIT.
      ENDIF.
      lv_bits = lv_bits * 64 + lv_value.
      lv_count = lv_count + 6.
      IF lv_count >= 8.
        lv_count = lv_count - 8.
        lv_power = 1.
        DO lv_count TIMES.
          lv_power = lv_power * 2.
        ENDDO.
        lv_byte = lv_bits DIV lv_power.
        lv_bits = lv_bits MOD lv_power.
        lv_hex = lv_hex && CONV string( lv_byte ).
      ENDIF.
    ENDWHILE.
    result = lv_hex.

  ENDMETHOD.

  METHOD conv_encode_x_base64_abap.

    CONSTANTS lc_alphabet TYPE string VALUE `ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789+/`.
    DATA lt_part   TYPE string_table.
    DATA lv_byte   TYPE x LENGTH 1.
    DATA lv_off    TYPE i.
    DATA lv_rest   TYPE i.
    DATA lv_value  TYPE i.
    DATA lv_triple TYPE i.
    DATA lv_part   TYPE string.

    DATA(lv_len) = xstrlen( val ).
    WHILE lv_off < lv_len.
      lv_rest = lv_len - lv_off.
      lv_triple = 0.
      DO 3 TIMES.
        lv_triple = lv_triple * 256.
        IF sy-index <= lv_rest.
          lv_byte = val+lv_off(1).
          lv_value = lv_byte.
          lv_triple = lv_triple + lv_value.
          lv_off = lv_off + 1.
        ENDIF.
      ENDDO.
      lv_part = substring( val = lc_alphabet off = lv_triple DIV 262144 len = 1 )
             && substring( val = lc_alphabet off = ( lv_triple DIV 4096 ) MOD 64 len = 1 ).
      IF lv_rest > 1.
        lv_part = lv_part && substring( val = lc_alphabet off = ( lv_triple DIV 64 ) MOD 64 len = 1 ).
      ELSE.
        lv_part = lv_part && `=`.
      ENDIF.
      IF lv_rest > 2.
        lv_part = lv_part && substring( val = lc_alphabet off = lv_triple MOD 64 len = 1 ).
      ELSE.
        lv_part = lv_part && `=`.
      ENDIF.
      INSERT lv_part INTO TABLE lt_part.
    ENDWHILE.
    result = concat_lines_of( lt_part ).

  ENDMETHOD.


  METHOD range_check.

    FIELD-SYMBOLS <line>   TYPE any.
    FIELD-SYMBOLS <sign>   TYPE any.
    FIELD-SYMBOLS <option> TYPE any.
    FIELD-SYMBOLS <low>    TYPE any.
    FIELD-SYMBOLS <high>   TYPE any.
    DATA lv_has_include TYPE abap_bool.
    DATA lv_included    TYPE abap_bool.
    DATA lv_match       TYPE abap_bool.

    LOOP AT range ASSIGNING <line>.
      UNASSIGN: <sign>, <option>, <low>, <high>.
      ASSIGN COMPONENT `SIGN` OF STRUCTURE <line> TO <sign>.
      ASSIGN COMPONENT `OPTION` OF STRUCTURE <line> TO <option>.
      ASSIGN COMPONENT `LOW` OF STRUCTURE <line> TO <low>.
      ASSIGN COMPONENT `HIGH` OF STRUCTURE <line> TO <high>.
      IF <sign> IS NOT ASSIGNED OR <option> IS NOT ASSIGNED
          OR <low> IS NOT ASSIGNED OR <high> IS NOT ASSIGNED.
        CONTINUE.
      ENDIF.

      lv_match = range_line_check( val    = val
                                   option = <option>
                                   low    = <low>
                                   high   = <high> ).
      " `e` as the token list and the WHERE clause read it: an excluding row
      IF to_upper( CONV string( <sign> ) ) = `E`.
        IF lv_match = abap_true.
          RETURN.
        ENDIF.
      ELSE.
        lv_has_include = abap_true.
        IF lv_match = abap_true.
          lv_included = abap_true.
        ENDIF.
      ENDIF.
    ENDLOOP.

    " no include line at all selects everything the excludes left over
    result = xsdbool( lv_has_include = abap_false OR lv_included = abap_true ).

  ENDMETHOD.

  METHOD range_line_check.

    " `eq` is EQ, as the token list and the WHERE clause read it
    CASE to_upper( CONV string( option ) ).
      WHEN `EQ` OR ``.
        result = xsdbool( val = low ).
      WHEN `NE`.
        result = xsdbool( val <> low ).
      WHEN `GT`.
        result = xsdbool( val > low ).
      WHEN `GE`.
        result = xsdbool( val >= low ).
      WHEN `LT`.
        result = xsdbool( val < low ).
      WHEN `LE`.
        result = xsdbool( val <= low ).
      WHEN `BT`.
        result = xsdbool( val >= low AND val <= high ).
      WHEN `NB`.
        result = xsdbool( val < low OR val > high ).
      WHEN `CP`.
        result = xsdbool( val CP low ).
      WHEN `NP`.
        result = xsdbool( val NP low ).
    ENDCASE.

  ENDMETHOD.


  METHOD bal_std_refresh.

    DATA lv_fm TYPE string.
    FIELD-SYMBOLS <handle> TYPE any.

    lv_fm = `BAL_LOG_REFRESH`.
    LOOP AT handles ASSIGNING <handle>.
      " a log that is not in memory any more is what this asks for
      CALL FUNCTION lv_fm
        EXPORTING
          i_log_handle  = <handle>
        EXCEPTIONS
          log_not_found = 1
          error_message = 2
          OTHERS        = 3.
      IF sy-subrc <> 0.
        CONTINUE.
      ENDIF.
    ENDLOOP.

  ENDMETHOD.

  METHOD check_is_number_text.

    DATA(lv_val) = c_trim( CONV string( val ) ).
    DATA(lv_len) = strlen( lv_val ).
    DATA(lv_last) = lv_len - 1.
    DATA lv_dot_count   TYPE i.
    DATA lv_comma_count TYPE i.
    DATA lv_has_digit   TYPE abap_bool.
    DATA lv_has_sign    TYPE abap_bool.
    DATA lv_decimal     TYPE string.

    DATA(lv_i) = 0.
    WHILE lv_i < lv_len.
      DATA(lv_c) = lv_val+lv_i(1).
      IF lv_c >= `0` AND lv_c <= `9`.
        lv_has_digit = abap_true.
      ELSEIF lv_c = `-` AND ( lv_i = 0 OR lv_i = lv_last ) AND lv_has_sign = abap_false.
        lv_has_sign = abap_true.
      ELSEIF lv_c = `.`.
        lv_dot_count = lv_dot_count + 1.
        lv_decimal = `.`.
      ELSEIF lv_c = `,`.
        lv_comma_count = lv_comma_count + 1.
        lv_decimal = `,`.
      ELSEIF lv_c <> ` ` AND lv_c <> `'`.
        " a blank or an apostrophe is a thousands separator, which
        " conv_string_to_number skips - anything else is no number
        RETURN.
      ENDIF.
      lv_i = lv_i + 1.
    ENDWHILE.

    IF lv_has_digit = abap_false.
      RETURN.
    ENDIF.

    " both kinds: the last one is the decimal separator and stands once
    " (`1.234,56`) - `1,234.5.6` has two decimal points. One kind alone is
    " a decimal separator (once) or thousands separators (several times)
    IF lv_dot_count > 0 AND lv_comma_count > 0.
      IF ( lv_decimal = `.` AND lv_dot_count > 1 ) OR ( lv_decimal = `,` AND lv_comma_count > 1 ).
        RETURN.
      ENDIF.
    ENDIF.

    result = abap_true.

  ENDMETHOD.


  METHOD time_get_unix_by_stamp.

    CONSTANTS lc_utc   TYPE c LENGTH 6 VALUE 'UTC'.
    CONSTANTS lc_epoch TYPE d VALUE '19700101'.

    DATA lv_date    TYPE d.
    DATA lv_time    TYPE t.
    DATA lv_days    TYPE i.
    DATA lv_seconds TYPE i.

    DATA(lv_stamp) = val.
    IF lv_stamp IS INITIAL.
      lv_stamp = time_get_timestamp( ).
    ENDIF.

    " 12: the time stamp is no valid one - date and time stayed initial
    " and gave a large negative number
    CONVERT TIME STAMP lv_stamp TIME ZONE lc_utc
      INTO DATE lv_date TIME lv_time.
    IF sy-subrc >= 8.
      RAISE EXCEPTION TYPE zabaputil_cx_util_util_error
        EXPORTING
          val = |TIME_GET_UNIX_BY_STAMP: { lv_stamp } is no valid time stamp (sy-subrc { sy-subrc })|.
    ENDIF.
    lv_days    = lv_date - lc_epoch.
    lv_seconds = lv_time.
    result = lv_days.
    result = result * 86400 + lv_seconds.

  ENDMETHOD.


  METHOD sys_fm_bind.

    DATA ls_interface TYPE ty_s_fm_param.
    DATA lv_found     TYPE abap_bool.
    FIELD-SYMBOLS <target> TYPE any.

    CLEAR ref.
    DATA(lv_name) = c_trim_upper( name ).
    LOOP AT t_interface INTO ls_interface WHERE parameter = lv_name AND paramclass <> `X`.
      lv_found = abap_true.
      EXIT.
    ENDLOOP.

    IF lv_found = abap_true.
      TRY.
          ref = sys_fm_create_param( ls_interface ).
        CATCH cx_root.
          " a parameter without a type the dictionary knows
          CLEAR ref.
      ENDTRY.
    ENDIF.
    IF ref IS NOT BOUND.
      IF optional = abap_true.
        RETURN.
      ENDIF.
      RAISE EXCEPTION TYPE zabaputil_cx_util_util_error
        EXPORTING
          val = |{ function }: no parameter { lv_name }|.
    ENDIF.

    IF value IS SUPPLIED.
      ASSIGN ref->* TO <target>.
      <target> = value.
    ENDIF.

    INSERT VALUE #( name  = lv_name
                    kind  = SWITCH #( ls_interface-paramclass
                                      WHEN `I` THEN abap_func_exporting
                                      WHEN `E` THEN abap_func_importing
                                      WHEN `C` THEN abap_func_changing
                                      ELSE abap_func_tables )
                    value = ref ) INTO TABLE t_param.

  ENDMETHOD.

  METHOD sys_fm_bind_missing.

    " an exporting parameter of the module is never mandatory for a caller
    LOOP AT t_interface INTO DATA(ls_interface)
         WHERE optional = abap_false AND paramclass <> `X` AND paramclass <> `E`.
      IF line_exists( t_param[ name = ls_interface-parameter ] ).
        CONTINUE.
      ENDIF.
      sys_fm_bind( EXPORTING function    = function
                             t_interface = t_interface
                             name        = ls_interface-parameter
                             optional    = abap_true
                   CHANGING  t_param     = t_param ).
    ENDLOOP.

  ENDMETHOD.


ENDCLASS.
