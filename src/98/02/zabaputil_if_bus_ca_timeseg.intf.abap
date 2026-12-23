INTERFACE zabaputil_if_bus_ca_timeseg
  PUBLIC.

    TYPES:
      "! The header of a time segment: fields of TSEGH
      BEGIN OF ty_s_tsegh,
        head_hdl TYPE c LENGTH 22,
        head_tpl TYPE c LENGTH 20,
        head_flg TYPE c LENGTH 1,
      END OF ty_s_tsegh.
    "! Headers of time segments
    TYPES ty_t_tsegh TYPE STANDARD TABLE OF ty_s_tsegh WITH EMPTY KEY.

    TYPES:
      "! An event of a time segment: fields of TSEGE
      BEGIN OF ty_s_tsege,
        head_hdl   TYPE c LENGTH 22,
        even       TYPE c LENGTH 10,
        even_cnt   TYPE n LENGTH 4,
        even_verty TYPE c LENGTH 1,
        even_vernu TYPE n LENGTH 3,
        even_sor   TYPE n LENGTH 4,
        even_tstfr TYPE p LENGTH 15 DECIMALS 0,
        even_zonfr TYPE c LENGTH 6,
        even_tstto TYPE p LENGTH 15 DECIMALS 0,
        even_zonto TYPE c LENGTH 6,
        even_flgff TYPE c LENGTH 1,
        even_flgft TYPE c LENGTH 1,
        even_xrule TYPE c LENGTH 10,
      END OF ty_s_tsege.
    "! Events of time segments
    TYPES ty_t_tsege TYPE STANDARD TABLE OF ty_s_tsege WITH EMPTY KEY.

    TYPES:
      "! An event of a time segment template: fields of TTSEGTPLE
      BEGIN OF ty_s_ttsegtple,
        tepl       TYPE c LENGTH 20,
        even       TYPE c LENGTH 10,
        even_cnt   TYPE n LENGTH 4,
        even_sor   TYPE n LENGTH 4,
        even_verty TYPE c LENGTH 1,
      END OF ty_s_ttsegtple.
    "! Events of time segment templates
    TYPES ty_t_ttsegtple TYPE STANDARD TABLE OF ty_s_ttsegtple WITH EMPTY KEY.

    "! Reads time segment headers (TSEGH) by ranges - an empty range does not restrict its field
    "! @parameter it_selopt   | ranges for any other field of TSEGH, by field name
    "! @parameter iv_max_rows | at most that many rows - 0: all, then a range is required
    "! @parameter et_tsegh | the headers
    METHODS read_headers_list
      IMPORTING
        it_head_hdl  TYPE STANDARD TABLE OPTIONAL
        it_selopt    TYPE zabaputil_cl_util_util_context=>ty_t_filter_multi OPTIONAL
        iv_max_rows  TYPE i DEFAULT 0
      EXPORTING
        et_tsegh     TYPE ty_t_tsegh
        ev_is_error  TYPE abap_bool
        et_bapiret   TYPE bapirettab.

    "! Reads time segment events (TSEGE) by ranges - an empty range does not restrict its field
    "! @parameter it_selopt   | ranges for any other field of TSEGE, by field name
    "! @parameter iv_max_rows | at most that many rows - 0: all, then a range is required
    "! @parameter et_tsege | the events
    METHODS read_events_list
      IMPORTING
        it_head_hdl  TYPE STANDARD TABLE OPTIONAL
        it_even      TYPE STANDARD TABLE OPTIONAL
        it_selopt    TYPE zabaputil_cl_util_util_context=>ty_t_filter_multi OPTIONAL
        iv_max_rows  TYPE i DEFAULT 0
      EXPORTING
        et_tsege     TYPE ty_t_tsege
        ev_is_error  TYPE abap_bool
        et_bapiret   TYPE bapirettab.

    "! Reads the events of time segment templates (TTSEGTPLE) by ranges - an empty range does not restrict its field
    "! @parameter it_selopt   | ranges for any other field of TTSEGTPLE, by field name
    "! @parameter iv_max_rows | at most that many rows - 0: all, then a range is required
    "! @parameter et_ttsegtple | the events of the templates
    METHODS read_template_events_list
      IMPORTING
        it_tepl      TYPE STANDARD TABLE OPTIONAL
        it_even      TYPE STANDARD TABLE OPTIONAL
        it_selopt    TYPE zabaputil_cl_util_util_context=>ty_t_filter_multi OPTIONAL
        iv_max_rows  TYPE i DEFAULT 0
      EXPORTING
        et_ttsegtple TYPE ty_t_ttsegtple
        ev_is_error  TYPE abap_bool
        et_bapiret   TYPE bapirettab.

ENDINTERFACE.
