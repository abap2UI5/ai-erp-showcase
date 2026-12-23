INTERFACE zabaputil_if_bus_pm_measure
  PUBLIC.

    TYPES:
      "! A measurement document: fields of IMRG
      BEGIN OF ty_s_imrg,
        mdocm  TYPE c LENGTH 20,
        point  TYPE c LENGTH 12,
        idate  TYPE d,
        itime  TYPE t,
        erdat  TYPE d,
        eruhr  TYPE t,
        ernam  TYPE c LENGTH 12,
        aedat  TYPE d,
        aenam  TYPE c LENGTH 12,
        mdtxt  TYPE c LENGTH 40,
        kzltx  TYPE c LENGTH 1,
        readr  TYPE c LENGTH 12,
        atinn  TYPE n LENGTH 10,
        recdv  TYPE f,
        recdvi TYPE c LENGTH 1,
        recdu  TYPE c LENGTH 3,
        cntrr  TYPE f,
        cntrri TYPE c LENGTH 1,
        cdiff  TYPE f,
        cdiffi TYPE c LENGTH 1,
        idiff  TYPE c LENGTH 1,
        exchg  TYPE c LENGTH 1,
        totex  TYPE c LENGTH 1,
        codct  TYPE c LENGTH 1,
        codgr  TYPE c LENGTH 8,
        vlcod  TYPE c LENGTH 4,
        cvers  TYPE c LENGTH 6,
        docaf  TYPE c LENGTH 1,
        prest  TYPE c LENGTH 1,
        cancl  TYPE c LENGTH 1,
        woobj  TYPE c LENGTH 22,
        gener  TYPE c LENGTH 1,
      END OF ty_s_imrg.
    "! Measurement documents
    TYPES ty_t_imrg TYPE STANDARD TABLE OF ty_s_imrg WITH EMPTY KEY.

    TYPES:
      "! A measuring point: fields of IMPT
      BEGIN OF ty_s_impt,
        point  TYPE c LENGTH 12,
        mpobj  TYPE c LENGTH 22,
        erdat  TYPE d,
        ernam  TYPE c LENGTH 12,
        aedat  TYPE d,
        aenam  TYPE c LENGTH 12,
        begru  TYPE c LENGTH 4,
        psort  TYPE c LENGTH 20,
        pttxt  TYPE c LENGTH 40,
        mlang  TYPE c LENGTH 1,
        kzltx  TYPE c LENGTH 1,
        mptyp  TYPE c LENGTH 1,
        irfmp  TYPE c LENGTH 1,
        atinn  TYPE n LENGTH 10,
        expon  TYPE i,
        decim  TYPE i,
        mrngu  TYPE c LENGTH 3,
        desir  TYPE f,
        desiri TYPE c LENGTH 1,
        dstxt  TYPE c LENGTH 40,
        indct  TYPE c LENGTH 1,
        indrv  TYPE c LENGTH 1,
        indtr  TYPE c LENGTH 1,
        trans  TYPE c LENGTH 12,
        refmp  TYPE c LENGTH 12,
        codct  TYPE c LENGTH 1,
        codgr  TYPE c LENGTH 8,
        mrmin  TYPE f,
        mrmini TYPE c LENGTH 1,
        mrmax  TYPE f,
        mrmaxi TYPE c LENGTH 1,
        cdsuf  TYPE c LENGTH 1,
        modtr  TYPE c LENGTH 1,
        inact  TYPE c LENGTH 1,
        lvorm  TYPE c LENGTH 1,
      END OF ty_s_impt.

    TYPES:
      "! A measuring point: fields of IMPTT
      BEGIN OF ty_s_imptt,
        point  TYPE c LENGTH 12,
        mpobj  TYPE c LENGTH 22,
        erdat  TYPE d,
        ernam  TYPE c LENGTH 12,
        aedat  TYPE d,
        aenam  TYPE c LENGTH 12,
        begru  TYPE c LENGTH 4,
        psort  TYPE c LENGTH 20,
        pttxt  TYPE c LENGTH 40,
        mlang  TYPE c LENGTH 1,
        kzltx  TYPE c LENGTH 1,
        mptyp  TYPE c LENGTH 1,
        irfmp  TYPE c LENGTH 1,
        atinn  TYPE n LENGTH 10,
        expon  TYPE i,
        decim  TYPE i,
        mrngu  TYPE c LENGTH 3,
        desir  TYPE f,
        desiri TYPE c LENGTH 1,
        dstxt  TYPE c LENGTH 40,
        indct  TYPE c LENGTH 1,
        indrv  TYPE c LENGTH 1,
        indtr  TYPE c LENGTH 1,
        trans  TYPE c LENGTH 12,
        refmp  TYPE c LENGTH 12,
        codct  TYPE c LENGTH 1,
        codgr  TYPE c LENGTH 8,
        mrmin  TYPE f,
        mrmini TYPE c LENGTH 1,
        mrmax  TYPE f,
        mrmaxi TYPE c LENGTH 1,
        cdsuf  TYPE c LENGTH 1,
        modtr  TYPE c LENGTH 1,
        inact  TYPE c LENGTH 1,
        lvorm  TYPE c LENGTH 1,
      END OF ty_s_imptt.
    "! Measuring points
    TYPES ty_t_imptt TYPE STANDARD TABLE OF ty_s_imptt WITH EMPTY KEY.

    "! Creates a measurement document for a measuring point (MEASUREM_DOCUM_RFC_SINGLE_001)
    "! @parameter iv_value | the reading as text, with the decimal character of the user master of the
    "!                       user who posts ('12.5' or '12,5') - the module refuses the other one
    "!                       (exception VALUE_NOT_FLTP)
    METHODS create
      IMPORTING
        iv_point    TYPE clike
        iv_value    TYPE clike
        iv_unit     TYPE clike OPTIONAL
        iv_date     TYPE d DEFAULT sy-datum
        iv_time     TYPE t DEFAULT sy-uzeit
        iv_text     TYPE clike OPTIONAL
        iv_reader   TYPE clike DEFAULT sy-uname
        iv_commit   TYPE abap_bool DEFAULT abap_false
      EXPORTING
        ev_mdocm    TYPE string
        ev_is_error TYPE abap_bool
        et_bapiret  TYPE bapirettab.

    "! Reads the last valid measurement document of a measuring point
    "! @parameter es_imrg | the measurement document
    METHODS read_last
      IMPORTING
        iv_point    TYPE clike
      EXPORTING
        es_imrg     TYPE ty_s_imrg
        ev_is_error TYPE abap_bool
        et_bapiret  TYPE bapirettab.


    "! Reads a measuring point (MEASUREM_POINT_READ)
    "! @parameter es_impt | the measuring point
    METHODS read_point
      IMPORTING
        iv_point    TYPE clike
      EXPORTING
        es_impt     TYPE ty_s_impt
        ev_is_error TYPE abap_bool
        et_bapiret  TYPE bapirettab.

    "! Reads the last measurement document of a measuring point together
    "! with the point (MEASUREM_DOCUM_READ_LAST) - read_last( ) selects the
    "! document from IMRG itself
    "! @parameter es_imrg | the measurement document
    "! @parameter es_impt | the measuring point
    METHODS read_last_document
      IMPORTING
        iv_point    TYPE clike
      EXPORTING
        es_imrg     TYPE ty_s_imrg
        es_impt     TYPE ty_s_impt
        ev_is_error TYPE abap_bool
        et_bapiret  TYPE bapirettab.

    "! Reads measuring points (IMPTT) by ranges - an empty range does not restrict its field
    "! @parameter it_selopt   | ranges for any other field of IMPTT, by field name
    "! @parameter iv_max_rows | at most that many rows - 0: all, then a range is required
    "! @parameter et_imptt | the measuring points
    METHODS read_points_list
      IMPORTING
        it_point     TYPE STANDARD TABLE OPTIONAL
        it_mpobj     TYPE STANDARD TABLE OPTIONAL
        it_selopt    TYPE zabaputil_cl_util_util_context=>ty_t_filter_multi OPTIONAL
        iv_max_rows  TYPE i DEFAULT 0
      EXPORTING
        et_imptt     TYPE ty_t_imptt
        ev_is_error  TYPE abap_bool
        et_bapiret   TYPE bapirettab.

    "! Reads measurement documents - the history of a measuring point (IMRG) by ranges - an empty range does not restrict its field
    "! @parameter it_selopt   | ranges for any other field of IMRG, by field name
    "! @parameter iv_max_rows | at most that many rows - 0: all, then a range is required
    "! @parameter et_imrg | the measurement documents
    METHODS read_documents_list
      IMPORTING
        it_point     TYPE STANDARD TABLE OPTIONAL
        it_mdocm     TYPE STANDARD TABLE OPTIONAL
        it_idate     TYPE STANDARD TABLE OPTIONAL
        it_cancl     TYPE STANDARD TABLE OPTIONAL
        it_selopt    TYPE zabaputil_cl_util_util_context=>ty_t_filter_multi OPTIONAL
        iv_max_rows  TYPE i DEFAULT 0
      EXPORTING
        et_imrg      TYPE ty_t_imrg
        ev_is_error  TYPE abap_bool
        et_bapiret   TYPE bapirettab.

ENDINTERFACE.
