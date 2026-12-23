INTERFACE zabaputil_if_bus_co_alloc
  PUBLIC.

    "! Posts a direct activity allocation (BAPI_ACC_ACTIVITY_ALLOC_POST, as
    "! transaction KB21N does)
    "! @parameter is_header          | CO_AREA, DOCDATE, POSTGDATE, DOC_HDR_TX, ...
    "!                                 (fields named like those of BAPIDOCHDRP)
    "! @parameter it_item            | SEND_CCTR, ACTTYPE, ACTVTY_QTY, ACTIVITYUN and the receiver - REC_CCTR, REC_ORDER, REC_WBS_EL, ...
    "!                                 (rows with fields named like those of BAPIAAITM)
    "! @parameter iv_ignore_warnings | abap_true: posts although the check has warnings
    "! @parameter ev_belnr           | the number of the CO document
    METHODS post
      IMPORTING
        is_header          TYPE any
        it_item            TYPE STANDARD TABLE
        iv_ignore_warnings TYPE abap_bool DEFAULT abap_false
        iv_commit          TYPE abap_bool DEFAULT abap_false
      EXPORTING
        ev_belnr           TYPE string
        ev_is_error        TYPE abap_bool
        et_bapiret         TYPE bapirettab.

    "! Checks a direct activity allocation without posting it (BAPI_ACC_ACTIVITY_ALLOC_CHECK)
    "! @parameter is_header | fields named like those of BAPIDOCHDRP
    "! @parameter it_item | rows with fields named like those of BAPIAAITM
    METHODS check
      IMPORTING
        is_header          TYPE any
        it_item            TYPE STANDARD TABLE
        iv_ignore_warnings TYPE abap_bool DEFAULT abap_false
      EXPORTING
        ev_is_error        TYPE abap_bool
        et_bapiret         TYPE bapirettab.

ENDINTERFACE.
