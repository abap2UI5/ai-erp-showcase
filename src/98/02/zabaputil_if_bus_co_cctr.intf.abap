INTERFACE zabaputil_if_bus_co_cctr
  PUBLIC.

    TYPES:
      "! A cost center: fields of CSKS with the texts of CSKT
      BEGIN OF ty_s_csks,
        kokrs TYPE c LENGTH 4,
        kostl TYPE c LENGTH 10,
        datbi TYPE d,
        datab TYPE d,
        bukrs TYPE c LENGTH 4,
        gsber TYPE c LENGTH 4,
        kosar TYPE c LENGTH 1,
        verak TYPE c LENGTH 20,
        waers TYPE c LENGTH 5,
        prctr TYPE c LENGTH 10,
        khinr TYPE c LENGTH 12,
        ktext TYPE c LENGTH 20,
        ltext TYPE c LENGTH 40,
      END OF ty_s_csks.
    "! Cost centers
    TYPES ty_t_csks TYPE STANDARD TABLE OF ty_s_csks WITH EMPTY KEY.

    TYPES:
      "! A cost element: fields of CSKB with the texts of CSKU
      BEGIN OF ty_s_csku,
        kokrs TYPE c LENGTH 4,
        kstar TYPE c LENGTH 10,
        katyp TYPE c LENGTH 2,
        ktext TYPE c LENGTH 20,
        ltext TYPE c LENGTH 40,
      END OF ty_s_csku.
    "! Cost elements
    TYPES ty_t_csku TYPE STANDARD TABLE OF ty_s_csku WITH EMPTY KEY.

    "! An amount of controlling
    TYPES ty_amount TYPE p LENGTH 15 DECIMALS 2.

    TYPES:
      "! The totals of an object per cost element and period: fields of COSP (primary costs)
      "! and COSS (secondary costs), the periods 1 to 12 in the currency of the controlling area
      BEGIN OF ty_s_cosp,
        objnr  TYPE c LENGTH 22,
        gjahr  TYPE n LENGTH 4,
        wrttp  TYPE c LENGTH 2,
        versn  TYPE c LENGTH 3,
        kstar  TYPE c LENGTH 10,
        twaer  TYPE c LENGTH 5,
        wkg001 TYPE ty_amount,
        wkg002 TYPE ty_amount,
        wkg003 TYPE ty_amount,
        wkg004 TYPE ty_amount,
        wkg005 TYPE ty_amount,
        wkg006 TYPE ty_amount,
        wkg007 TYPE ty_amount,
        wkg008 TYPE ty_amount,
        wkg009 TYPE ty_amount,
        wkg010 TYPE ty_amount,
        wkg011 TYPE ty_amount,
        wkg012 TYPE ty_amount,
      END OF ty_s_cosp.
    "! Totals per cost element and period
    TYPES ty_t_cosp TYPE STANDARD TABLE OF ty_s_cosp WITH EMPTY KEY.

    TYPES:
      "! The planned price of an activity type of a cost center in a fiscal year: fields of
      "! BAPI_CTR_GETACTIVITYPRICES with the text and the allocation cost element of CSLA
      BEGIN OF ty_s_act_price,
        co_area      TYPE c LENGTH 4,
        fisc_year    TYPE n LENGTH 4,
        costcenter   TYPE c LENGTH 10,
        acttype      TYPE c LENGTH 6,
        acttype_text TYPE c LENGTH 20,
        activityun   TYPE c LENGTH 3,
        price        TYPE p LENGTH 11 DECIMALS 2,
        price_unit   TYPE n LENGTH 5,
        currency     TYPE c LENGTH 5,
        alloc_cost_elem TYPE c LENGTH 10,
      END OF ty_s_act_price.
    "! Planned prices of activity types
    TYPES ty_t_act_price TYPE STANDARD TABLE OF ty_s_act_price WITH EMPTY KEY.

    "! Reads cost centers (CSKS, texts of CSKT in the logon language) by ranges - an empty range
    "! does not restrict its field; valid on iv_date
    "! @parameter it_selopt   | ranges for any other field of CSKS, by field name
    "! @parameter iv_date     | the day the cost centers are valid on - initial: today
    "! @parameter iv_max_rows | at most that many rows - 0: all
    "! @parameter et_csks     | the cost centers with their texts
    METHODS read_list
      IMPORTING
        it_kokrs    TYPE STANDARD TABLE OPTIONAL
        it_kostl    TYPE STANDARD TABLE OPTIONAL
        it_bukrs    TYPE STANDARD TABLE OPTIONAL
        it_selopt   TYPE zabaputil_cl_util_util_context=>ty_t_filter_multi OPTIONAL
        iv_date     TYPE d OPTIONAL
        iv_max_rows TYPE i DEFAULT 0
      EXPORTING
        et_csks     TYPE ty_t_csks
        ev_is_error TYPE abap_bool
        et_bapiret  TYPE bapirettab.

    "! Reads cost elements of a controlling area (CSKB, texts of CSKU in the logon language)
    "! @parameter iv_kokrs | the controlling area
    "! @parameter it_kstar | range of the cost elements - empty: all
    "! @parameter et_csku  | the cost elements with their category and texts
    METHODS read_cost_elements_list
      IMPORTING
        iv_kokrs    TYPE clike
        it_kstar    TYPE STANDARD TABLE OPTIONAL
      EXPORTING
        et_csku     TYPE ty_t_csku
        ev_is_error TYPE abap_bool
        et_bapiret  TYPE bapirettab.

    "! Reads the totals of cost centers per cost element and period (COSP and COSS, object
    "! number KS + controlling area + cost center): plan (WRTTP 01) and actual (WRTTP 04)
    "! @parameter iv_kokrs | the controlling area
    "! @parameter iv_gjahr | the fiscal year
    "! @parameter iv_versn | the version of the plan - the actual is always version 000
    "! @parameter it_kostl | range of the cost centers
    "! @parameter it_wrttp | range of the value types - empty: plan and actual
    "! @parameter et_cosp  | the totals, one row per cost center, value type and cost element
    METHODS read_totals
      IMPORTING
        iv_kokrs    TYPE clike
        iv_gjahr    TYPE clike
        iv_versn    TYPE clike DEFAULT '000'
        it_kostl    TYPE STANDARD TABLE
        it_wrttp    TYPE STANDARD TABLE OPTIONAL
      EXPORTING
        et_cosp     TYPE ty_t_cosp
        ev_is_error TYPE abap_bool
        et_bapiret  TYPE bapirettab.

    "! Reads the planned prices of activity types (BAPI_CTR_GETACTIVITYPRICES, per cost
    "! center and activity type of CSSL)
    "! @parameter iv_kokrs | the controlling area
    "! @parameter iv_gjahr | the fiscal year
    "! @parameter it_kostl | range of the sending cost centers - empty: all
    "! @parameter et_price | the prices, per cost center and activity type
    METHODS read_activity_prices
      IMPORTING
        iv_kokrs    TYPE clike
        iv_gjahr    TYPE clike
        it_kostl    TYPE STANDARD TABLE OPTIONAL
      EXPORTING
        et_price    TYPE ty_t_act_price
        ev_is_error TYPE abap_bool
        et_bapiret  TYPE bapirettab.

    "! Posts the plan of primary costs of cost centers (BAPI_COSTACTPLN_POSTPRIMCOST, as
    "! transaction KP06 does) - the periods given replace the plan of their cost element
    "! @parameter is_header  | CO_AREA, FISC_YEAR, PERIOD_FROM, PERIOD_TO, VERSION, DOC_HDR_TX
    "!                         (fields named like those of BAPIPLNHDR)
    "! @parameter it_value   | COSTCENTER, COST_ELEM and FIX_VAL_PER01 ... FIX_VAL_PER12
    "!                         (rows with fields named like those of BAPIPCPOBJ and BAPIPCPVAL)
    "! @parameter iv_testrun | abap_true: checks only, nothing is posted
    METHODS post_plan
      IMPORTING
        is_header   TYPE any
        it_value    TYPE STANDARD TABLE
        iv_testrun  TYPE abap_bool DEFAULT abap_false
        iv_commit   TYPE abap_bool DEFAULT abap_false
      EXPORTING
        ev_is_error TYPE abap_bool
        et_bapiret  TYPE bapirettab.

ENDINTERFACE.
