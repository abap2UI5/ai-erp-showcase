CLASS zabaputil_cl_util_util_log DEFINITION
  PUBLIC
  FINAL
  CREATE PUBLIC .

  PUBLIC SECTION.

    "! Adds the messages found in any data (exception, BAPIRET, sy, text, ...) to the log.
    "! An exception is added with type E and its text. A structure that
    "! is not initial adds one message even when none of its components
    "! is a message part - the text of that message is empty.
    "! @parameter val    | an exception object, a BAPIRET, SYMSG, BAL or T100 structure, a table of them or a text; initial or unbound adds nothing
    "! @parameter result | the log itself, for chaining
    METHODS add
      IMPORTING
        val           TYPE any
      RETURNING
        VALUE(result) TYPE REF TO zabaputil_cl_util_util_log.

    "! Adds a text as information
    "! @parameter val    | the text; stored with type I and without message class and number - an empty text is added too
    "! @parameter result | the log itself, for chaining
    METHODS info
      IMPORTING
        val           TYPE clike
      RETURNING
        VALUE(result) TYPE REF TO zabaputil_cl_util_util_log.

    "! Adds a text as error
    "! @parameter val    | the text; stored with type E and without message class and number - an empty text is added too
    "! @parameter result | the log itself, for chaining
    METHODS error
      IMPORTING
        val           TYPE clike
      RETURNING
        VALUE(result) TYPE REF TO zabaputil_cl_util_util_log.

    "! Adds a text as warning
    "! @parameter val    | the text; stored with type W and without message class and number - an empty text is added too
    "! @parameter result | the log itself, for chaining
    METHODS warning
      IMPORTING
        val           TYPE clike
      RETURNING
        VALUE(result) TYPE REF TO zabaputil_cl_util_util_log.

    "! Adds a text as success message
    "! @parameter val    | the text; stored with type S and without message class and number - an empty text is added too
    "! @parameter result | the log itself, for chaining
    METHODS success
      IMPORTING
        val           TYPE clike
      RETURNING
        VALUE(result) TYPE REF TO zabaputil_cl_util_util_log.

    "! Removes all messages from the log
    "! @parameter result | the log itself, for chaining
    METHODS clear
      RETURNING
        VALUE(result) TYPE REF TO zabaputil_cl_util_util_log.

    "! True if the log holds a message of type E, A or X
    "! @parameter result | abap_false for an empty log; the type counts in upper and lower case
    METHODS has_error
      RETURNING
        VALUE(result) TYPE abap_bool.

    "! A warning or worse (W, E, A, X).
    "! @parameter result | abap_false for an empty log; the type counts in upper and lower case
    METHODS has_warning
      RETURNING
        VALUE(result) TYPE abap_bool.

    "! A message of class id with number no in the log (no compared as a
    "! number: `1` and `001` are the same).
    "! @parameter id     | the message class, upper or lower case
    "! @parameter no     | the message number, with or without leading zeros
    "! @parameter result | abap_false when no message of the log matches
    METHODS has_message
      IMPORTING
        id            TYPE clike
        !no           TYPE clike
      RETURNING
        VALUE(result) TYPE abap_bool.

    "! The messages of the other log appended to this one.
    "! @parameter log    | the other log, which stays unchanged; not bound or this log itself adds nothing
    "! @parameter result | the log itself, for chaining
    METHODS merge
      IMPORTING
        !log          TYPE REF TO zabaputil_cl_util_util_log
      RETURNING
        VALUE(result) TYPE REF TO zabaputil_cl_util_util_log.

    "! Number of messages in the log
    "! @parameter result | 0 for an empty log
    METHODS count
      RETURNING
        VALUE(result) TYPE i.

    "! Writes the messages as a new application log - each call one more
    "! log with all messages. with_commit, second_db_connection,
    "! assign_to_job, expiry_date and keep_until_expiry as in
    "! zabaputil_cl_util_util_context=>bal_create. result: the log's handle.
    "! Raises when the log cannot be created or saved. An empty log is
    "! written as a log without messages; a message without class and
    "! number is written as free text.
    "! @parameter object               | the object of the application log
    "! @parameter subobject            | the subobject of the application log
    "! @parameter id                   | the external id (external number) of the new log
    "! @parameter with_commit          | COMMIT WORK AND WAIT after the save - abap_false for a caller that must not commit
    "! @parameter second_db_connection | abap_true writes and commits the log on a database connection of its own; with_commit is then not used
    "! @parameter assign_to_job        | abap_true assigns the log to the running application job; without effect on-premise
    "! @parameter expiry_date          | the day the log may be deleted from; initial sets no expiry
    "! @parameter keep_until_expiry    | abap_true: no deletion before expiry_date; not used without an expiry_date
    "! @parameter result               | the handle of the new log
    METHODS bal_save
      IMPORTING
        object               TYPE clike
        subobject            TYPE clike
        id                   TYPE clike
        with_commit          TYPE abap_bool DEFAULT abap_true
        second_db_connection TYPE abap_bool DEFAULT abap_false
        assign_to_job        TYPE abap_bool DEFAULT abap_false
        expiry_date          TYPE d OPTIONAL
        keep_until_expiry    TYPE abap_bool DEFAULT abap_false
      RETURNING
        VALUE(result)        TYPE string.

    "! Adds the messages of an application log (BAL) to the log.
    "! Reads every log that matches, not only the newest; nothing is
    "! added when none is found. Raises when the read itself fails.
    "! @parameter object    | the object of the application logs to read
    "! @parameter subobject | the subobject of the application logs to read
    "! @parameter id        | the external id (external number) the logs were saved with
    METHODS bal_read
      IMPORTING
        object    TYPE clike
        subobject TYPE clike
        id        TYPE clike.

    "! The log as CSV.
    "! An empty log gives the header row only. The column T_META stays
    "! empty, and a cell with a separator, a quote or a line break is put
    "! in quotes.
    "! @parameter result | a header row TEXT;ID;NO;TYPE;V1;V2;V3;V4;TIMESTAMPL;T_META, then one row per message; cells separated by ; and rows by CR LF
    METHODS to_csv
      RETURNING
        VALUE(result) TYPE string.

    " the log as a spreadsheet workbook (conv_get_xlsx_by_itab). An xstring
    " since 2026-11: it was declared as a string while the method always
    " raised "not implemented", so no caller can have used its value
    "! The log as XLSX workbook.
    "! An empty log gives a workbook with the header row only.
    "! @parameter result | one sheet: a header row with the component names, then one row per message; the cells of T_META stay empty
    METHODS to_xlsx
      RETURNING
        VALUE(result) TYPE xstring.

    "! The log as message table
    "! @parameter result | a copy of the messages in the order they were added; empty for an empty log
    METHODS to_msg
      RETURNING
        VALUE(result) TYPE zabaputil_cl_util_util_context=>ty_t_msg.

    TYPES:
      BEGIN OF ty_s_bapiret,
        type       TYPE c LENGTH 1,
        id         TYPE c LENGTH 20,
        number     TYPE n LENGTH 3,
        message    TYPE c LENGTH 220,
        message_v1 TYPE c LENGTH 50,
        message_v2 TYPE c LENGTH 50,
        message_v3 TYPE c LENGTH 50,
        message_v4 TYPE c LENGTH 50,
      END OF ty_s_bapiret,
      ty_t_bapiret TYPE STANDARD TABLE OF ty_s_bapiret WITH EMPTY KEY.

    "! The messages in the shape of BAPIRET2 (the fields of the same name) -
    "! MOVE-CORRESPONDING to a BAPIRET2 table.
    "! @parameter result | one line per message; number only for a numeric no, message is the text cut to 220 characters; empty for an empty log
    METHODS to_bapiret
      RETURNING
        VALUE(result) TYPE ty_t_bapiret.

    "! The log as text, one line per message
    "! @parameter result | each line is the type in square brackets, a blank and the text; lines separated by a line feed; empty for an empty log
    METHODS to_string
      RETURNING
        VALUE(result) TYPE string.

    "! The log as an OpenTelemetry logs payload (OTLP over HTTP, JSON) - the
    "! body of a POST to the endpoint /v1/logs of a collector, content type
    "! application/json. One log record per message: the text as body, the
    "! type as severity (S and I INFO, W WARN, E ERROR, A and X FATAL), the
    "! message id, number, variables and meta data as attributes. A message
    "! without a time stamp carries the time of the export.
    "! @parameter service_name | the resource attribute service.name
    "! @parameter scope_name   | the name of the instrumentation scope
    "! @parameter result       | the JSON text; an empty log gives a payload with an empty list logRecords
    METHODS to_otlp
      IMPORTING
        service_name  TYPE clike DEFAULT `abap`
        scope_name    TYPE clike DEFAULT `log`
      RETURNING
        VALUE(result) TYPE string.

    "! The message counts of the log in the Prometheus text exposition
    "! format: one gauge sample per message type S, I, W, E, A and X with
    "! the label type, 0 for a type without messages - a message of any
    "! other type counts as I. The text is what a scrape endpoint answers
    "! or a push gateway takes.
    "! Raises when metric is empty or no metric name, and for a label
    "! name that is type, starts with a digit or holds anything but
    "! letters, digits and underscore.
    "! @parameter metric  | the metric name: letters, digits, underscore and colon
    "! @parameter t_label | labels added to every sample, n the label name and v its value
    "! @parameter result  | a HELP and a TYPE line, then six sample lines in the order S, I, W, E, A, X; every line ends with a line feed
    METHODS to_prometheus
      IMPORTING
        metric        TYPE clike DEFAULT `abap_log_messages`
        t_label       TYPE zabaputil_cl_util_util_context=>ty_t_name_value OPTIONAL
      RETURNING
        VALUE(result) TYPE string.

  PROTECTED SECTION.
    DATA mt_log TYPE zabaputil_cl_util_util_context=>ty_t_msg.

  PRIVATE SECTION.

    " one key / string value pair of an OTLP attribute list
    METHODS otlp_attribute
      IMPORTING
        key           TYPE string
        value         TYPE string
      RETURNING
        VALUE(result) TYPE string.

    " a UTC time stamp as nanoseconds since 1970, the digits as text
    METHODS otlp_time
      IMPORTING
        val           TYPE timestampl
      RETURNING
        VALUE(result) TYPE string.

    " abap_true for a Prometheus metric or label name
    METHODS prometheus_check_name
      IMPORTING
        name          TYPE string
        with_colon    TYPE abap_bool
      RETURNING
        VALUE(result) TYPE abap_bool.
ENDCLASS.


CLASS zabaputil_cl_util_util_log IMPLEMENTATION.

  METHOD add.

    DATA(lt_msg) = zabaputil_cl_util_util_context=>msg_get_t( val ).
    INSERT LINES OF lt_msg INTO TABLE mt_log.
    result = me.

  ENDMETHOD.

  METHOD info.

    INSERT VALUE #( type = `I` text = val ) INTO TABLE mt_log.
    result = me.

  ENDMETHOD.

  METHOD error.

    INSERT VALUE #( type = `E` text = val ) INTO TABLE mt_log.
    result = me.

  ENDMETHOD.

  METHOD warning.

    INSERT VALUE #( type = `W` text = val ) INTO TABLE mt_log.
    result = me.

  ENDMETHOD.

  METHOD success.

    INSERT VALUE #( type = `S` text = val ) INTO TABLE mt_log.
    result = me.

  ENDMETHOD.

  METHOD clear.

    CLEAR mt_log.
    result = me.

  ENDMETHOD.

  METHOD has_error.

    " A (abort) and X (exit) are errors as well - a log that holds only
    " an abort message reported "no error". Upper and lower case alike, as
    " to_otlp( ) and to_prometheus( ) read the type: a message of type e
    " was an error there and none here
    LOOP AT mt_log INTO DATA(ls_msg).
      DATA(lv_type) = to_upper( ls_msg-type ).
      IF lv_type = `E` OR lv_type = `A` OR lv_type = `X`.
        result = abap_true.
        RETURN.
      ENDIF.
    ENDLOOP.

  ENDMETHOD.

  METHOD has_warning.

    IF has_error( ) = abap_true.
      result = abap_true.
      RETURN.
    ENDIF.
    LOOP AT mt_log INTO DATA(ls_msg).
      IF to_upper( ls_msg-type ) = `W`.
        result = abap_true.
        RETURN.
      ENDIF.
    ENDLOOP.

  ENDMETHOD.

  METHOD has_message.

    DATA(lv_id) = to_upper( condense( CONV string( id ) ) ).
    DATA(lv_no) = condense( CONV string( no ) ).
    LOOP AT mt_log INTO DATA(ls_msg).
      IF to_upper( ls_msg-id ) <> lv_id.
        CONTINUE.
      ENDIF.
      IF ls_msg-no = lv_no
          OR ( ls_msg-no CO `0123456789` AND lv_no CO `0123456789`
               AND ls_msg-no IS NOT INITIAL AND lv_no IS NOT INITIAL
               AND CONV i( ls_msg-no ) = CONV i( lv_no ) ).
        result = abap_true.
        RETURN.
      ENDIF.
    ENDLOOP.

  ENDMETHOD.

  METHOD merge.

    IF log IS BOUND AND log <> me.
      INSERT LINES OF log->to_msg( ) INTO TABLE mt_log.
    ENDIF.
    result = me.

  ENDMETHOD.

  METHOD to_bapiret.

    LOOP AT mt_log INTO DATA(ls_msg).
      INSERT VALUE #( type       = ls_msg-type
                      id         = ls_msg-id
                      message    = ls_msg-text
                      message_v1 = ls_msg-v1
                      message_v2 = ls_msg-v2
                      message_v3 = ls_msg-v3
                      message_v4 = ls_msg-v4 ) INTO TABLE result ASSIGNING FIELD-SYMBOL(<ls_ret>).
      IF ls_msg-no CO `0123456789` AND ls_msg-no IS NOT INITIAL.
        <ls_ret>-number = ls_msg-no.
      ENDIF.
    ENDLOOP.

  ENDMETHOD.

  METHOD count.

    result = lines( mt_log ).

  ENDMETHOD.

  METHOD bal_read.

    DATA(lt_msg) = zabaputil_cl_util_util_context=>bal_read(
         object    = object
         subobject = subobject
         id        = id ).
    INSERT LINES OF lt_msg INTO TABLE mt_log.

  ENDMETHOD.

  METHOD bal_save.

    result = zabaputil_cl_util_util_context=>bal_create(
        object               = object
        subobject            = subobject
        id                   = id
        t_log                = mt_log
        with_commit          = with_commit
        second_db_connection = second_db_connection
        assign_to_job        = assign_to_job
        expiry_date          = expiry_date
        keep_until_expiry    = keep_until_expiry ).

  ENDMETHOD.

  METHOD to_csv.

    result = zabaputil_cl_util_util_context=>itab_get_csv_by_itab( mt_log ).

  ENDMETHOD.

  METHOD to_xlsx.

    result = zabaputil_cl_util_util_context=>conv_get_xlsx_by_itab( mt_log ).

  ENDMETHOD.

  METHOD to_msg.

    result = mt_log.

  ENDMETHOD.

  METHOD to_string.

    LOOP AT mt_log INTO DATA(ls_msg).
      IF result IS NOT INITIAL.
        result = |{ result }\n|.
      ENDIF.
      result = |{ result }[{ ls_msg-type }] { ls_msg-text }|.
    ENDLOOP.

  ENDMETHOD.

  METHOD to_otlp.

    DATA lt_record    TYPE string_table.
    DATA lt_attribute TYPE string_table.
    DATA lv_number    TYPE i.
    DATA lv_severity  TYPE string.

    DATA(lv_now) = zabaputil_cl_util_util_context=>time_get_timestampl( ).

    LOOP AT mt_log INTO DATA(ls_msg).

      CASE to_upper( ls_msg-type ).
        WHEN `E`.
          lv_number   = 17.
          lv_severity = `ERROR`.
        WHEN `A` OR `X`.
          lv_number   = 21.
          lv_severity = `FATAL`.
        WHEN `W`.
          lv_number   = 13.
          lv_severity = `WARN`.
        WHEN OTHERS.
          lv_number   = 9.
          lv_severity = `INFO`.
      ENDCASE.

      DATA(lv_stamp) = ls_msg-timestampl.
      IF lv_stamp IS INITIAL.
        lv_stamp = lv_now.
      ENDIF.

      CLEAR lt_attribute.
      IF ls_msg-type IS NOT INITIAL.
        INSERT otlp_attribute( key   = `message.type`
                               value = ls_msg-type ) INTO TABLE lt_attribute.
      ENDIF.
      IF ls_msg-id IS NOT INITIAL.
        INSERT otlp_attribute( key   = `message.id`
                               value = ls_msg-id ) INTO TABLE lt_attribute.
        INSERT otlp_attribute( key   = `message.number`
                               value = ls_msg-no ) INTO TABLE lt_attribute.
      ENDIF.
      IF ls_msg-v1 IS NOT INITIAL.
        INSERT otlp_attribute( key   = `message.v1`
                               value = ls_msg-v1 ) INTO TABLE lt_attribute.
      ENDIF.
      IF ls_msg-v2 IS NOT INITIAL.
        INSERT otlp_attribute( key   = `message.v2`
                               value = ls_msg-v2 ) INTO TABLE lt_attribute.
      ENDIF.
      IF ls_msg-v3 IS NOT INITIAL.
        INSERT otlp_attribute( key   = `message.v3`
                               value = ls_msg-v3 ) INTO TABLE lt_attribute.
      ENDIF.
      IF ls_msg-v4 IS NOT INITIAL.
        INSERT otlp_attribute( key   = `message.v4`
                               value = ls_msg-v4 ) INTO TABLE lt_attribute.
      ENDIF.
      LOOP AT ls_msg-t_meta INTO DATA(ls_meta) WHERE n IS NOT INITIAL.
        INSERT otlp_attribute( key   = ls_meta-n
                               value = ls_meta-v ) INTO TABLE lt_attribute.
      ENDLOOP.

      INSERT |\{"timeUnixNano":"{ otlp_time( lv_stamp ) }","severityNumber":{ lv_number },| &&
             |"severityText":"{ lv_severity }",| &&
             |"body":\{"stringValue":"{ zabaputil_cl_util_util_context=>c_escape_json( ls_msg-text ) }"\},| &&
             |"attributes":[{ concat_lines_of( table = lt_attribute
                                               sep   = `,` ) }]\}|
             INTO TABLE lt_record.

    ENDLOOP.

    result = |\{"resourceLogs":[\{"resource":\{"attributes":[| &&
             otlp_attribute( key   = `service.name`
                             value = CONV #( service_name ) ) &&
             |]\},"scopeLogs":[\{"scope":\{"name":"| &&
             zabaputil_cl_util_util_context=>c_escape_json( scope_name ) &&
             |"\},"logRecords":[{ concat_lines_of( table = lt_record
                                                   sep   = `,` ) }]\}]\}]\}|.

  ENDMETHOD.

  METHOD otlp_attribute.

    result = |\{"key":"{ zabaputil_cl_util_util_context=>c_escape_json( key ) }",| &&
             |"value":\{"stringValue":"{ zabaputil_cl_util_util_context=>c_escape_json( value ) }"\}\}|.

  ENDMETHOD.

  METHOD otlp_time.

    DATA lv_seconds TYPE timestamp.

    " the time stamp as text: the seconds before the decimal point, seven
    " digits of a second behind it - nine digits make the nanoseconds
    DATA(lv_text) = condense( |{ val }| ).
    DATA(lv_fraction) = ``.
    IF lv_text CS `.`.
      lv_fraction = substring_after( val = lv_text
                                     sub = `.` ).
      lv_text     = substring_before( val = lv_text
                                      sub = `.` ).
    ENDIF.
    IF lv_text CN `0123456789` OR lv_fraction CN `0123456789` OR strlen( lv_fraction ) > 9.
      result = `0`.
      RETURN.
    ENDIF.
    lv_seconds = lv_text.
    lv_fraction = lv_fraction && repeat( val = `0`
                                         occ = 9 - strlen( lv_fraction ) ).

    result = |{ zabaputil_cl_util_util_context=>time_get_unix_by_stamp( lv_seconds ) }{ lv_fraction }|.

  ENDMETHOD.

  METHOD to_prometheus.

    TYPES:
      BEGIN OF ty_s_count,
        type  TYPE string,
        count TYPE i,
      END OF ty_s_count.
    DATA lt_count TYPE STANDARD TABLE OF ty_s_count WITH EMPTY KEY.

    DATA(lv_metric) = zabaputil_cl_util_util_context=>c_trim( metric ).
    IF prometheus_check_name( name       = lv_metric
                              with_colon = abap_true ) = abap_false.
      RAISE EXCEPTION TYPE zabaputil_cx_util_util_error
        EXPORTING
          val = |to_prometheus: { lv_metric } is no metric name|.
    ENDIF.

    DATA(lv_labels) = ``.
    LOOP AT t_label INTO DATA(ls_label).
      IF ls_label-n = `type` OR prometheus_check_name( name       = ls_label-n
                                                       with_colon = abap_false ) = abap_false.
        RAISE EXCEPTION TYPE zabaputil_cx_util_util_error
          EXPORTING
            val = |to_prometheus: { ls_label-n } is no label name|.
      ENDIF.
      " a label value escapes the backslash, the quote and the line feed
      DATA(lv_value) = replace( val  = ls_label-v
                                sub  = `\`
                                with = `\\`
                                occ  = 0 ).
      lv_value = replace( val  = lv_value
                          sub  = `"`
                          with = `\"`
                          occ  = 0 ).
      lv_value = replace( val  = lv_value
                          sub  = |\n|
                          with = `\n`
                          occ  = 0 ).
      lv_labels = |{ lv_labels },{ ls_label-n }="{ lv_value }"|.
    ENDLOOP.

    lt_count = VALUE #( ( type = `S` ) ( type = `I` ) ( type = `W` ) ( type = `E` ) ( type = `A` ) ( type = `X` ) ).
    FIELD-SYMBOLS <ls_count> LIKE LINE OF lt_count.
    LOOP AT mt_log INTO DATA(ls_msg).
      DATA(lv_type) = to_upper( ls_msg-type ).
      UNASSIGN <ls_count>.
      ASSIGN lt_count[ type = lv_type ] TO <ls_count>.
      IF <ls_count> IS NOT ASSIGNED.
        ASSIGN lt_count[ type = `I` ] TO <ls_count>.
      ENDIF.
      <ls_count>-count = <ls_count>-count + 1.
    ENDLOOP.

    result = |# HELP { lv_metric } Messages of the log by message type\n# TYPE { lv_metric } gauge\n|.
    LOOP AT lt_count INTO DATA(ls_count).
      result = |{ result }{ lv_metric }\{type="{ ls_count-type }"{ lv_labels }\} { ls_count-count }\n|.
    ENDLOOP.

  ENDMETHOD.

  METHOD prometheus_check_name.

    CONSTANTS lc_first TYPE string VALUE `ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz_`.
    CONSTANTS lc_digit TYPE string VALUE `0123456789`.

    IF name IS INITIAL.
      RETURN.
    ENDIF.

    DATA(lv_first) = lc_first.
    IF with_colon = abap_true.
      lv_first = lv_first && `:`.
    ENDIF.
    DATA(lv_all) = lv_first && lc_digit.

    DATA(lv_head) = substring( val = name
                               len = 1 ).
    result = xsdbool( lv_head CO lv_first AND name CO lv_all ).

  ENDMETHOD.

ENDCLASS.
