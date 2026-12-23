"! EWM production supply: consumption posting for manufacturing orders and the
"! overview of production material requests. All /SCWM/ objects are reached
"! dynamically, so the class activates in systems without EWM and fails only
"! when it is called there. A posting sets the warehouse number in the
"! transaction manager first (zabaputil_cl_bus_ca_bapi=&gt;ewm_set_lgnum( )) and
"! ends with ewm_finish( ).
INTERFACE zabaputil_if_bus_ewm_mfg
  PUBLIC.

    TYPES:
      "! The stock and the quantity of a consumption: fields of /SCWM/S_RF_MFG_CON_CHG_DATA
      BEGIN OF ty_s_mfg_con_chg,
        huident  TYPE c LENGTH 20,
        lgpla    TYPE c LENGTH 18,
        matid    TYPE x LENGTH 16,
        matnr    TYPE c LENGTH 40,
        batchid  TYPE x LENGTH 16,
        charg    TYPE c LENGTH 10,
        cat      TYPE c LENGTH 2,
        owner    TYPE c LENGTH 10,
        entitled TYPE c LENGTH 10,
        quan     TYPE p LENGTH 13 DECIMALS 3,
        unit     TYPE c LENGTH 3,
      END OF ty_s_mfg_con_chg.

    TYPES:
      "! The consumption to reverse: fields of /SCWM/S_RF_MFG_CON_RVS_CHG_DAT
      BEGIN OF ty_s_mfg_con_rvs_chg,
        huident  TYPE c LENGTH 20,
        lgpla    TYPE c LENGTH 18,
        matid    TYPE x LENGTH 16,
        matnr    TYPE c LENGTH 40,
        batchid  TYPE x LENGTH 16,
        charg    TYPE c LENGTH 10,
        cat      TYPE c LENGTH 2,
        owner    TYPE c LENGTH 10,
        entitled TYPE c LENGTH 10,
        quan     TYPE p LENGTH 13 DECIMALS 3,
        unit     TYPE c LENGTH 3,
      END OF ty_s_mfg_con_rvs_chg.

    TYPES:
      "! A row of the consumption overview of production material requests: fields of the rows of the parameter ET_DATA of /SCWM/CONS_OVERVIEW_PMR_MON
      BEGIN OF ty_s_cons_overview,
        lgnum    TYPE c LENGTH 4,
        docno    TYPE c LENGTH 35,
        itemno   TYPE n LENGTH 10,
        matid    TYPE x LENGTH 16,
        matnr    TYPE c LENGTH 40,
        maktx    TYPE c LENGTH 40,
        batchid  TYPE x LENGTH 16,
        charg    TYPE c LENGTH 10,
        cat      TYPE c LENGTH 2,
        owner    TYPE c LENGTH 10,
        entitled TYPE c LENGTH 10,
        huident  TYPE c LENGTH 20,
        lgpla    TYPE c LENGTH 18,
        "! the quantity staged for the item at its production supply area (LGPLA, HUIDENT)
        quan     TYPE p LENGTH 13 DECIMALS 3,
        unit     TYPE c LENGTH 3,
        "! the manufacturing order the production material request belongs to
        aufnr    TYPE c LENGTH 12,
        "! the quantity of the item of the production material request
        quan_plan TYPE p LENGTH 13 DECIMALS 3,
        "! the quantity consumed for it so far
        quan_cons TYPE p LENGTH 13 DECIMALS 3,
      END OF ty_s_cons_overview.
    "! Consumption overview of production material requests
    TYPES ty_t_cons_overview TYPE STANDARD TABLE OF ty_s_cons_overview WITH EMPTY KEY.

    "! Posts the consumption of a component for a manufacturing order
    "! (/SCWM/CL_RF_MFG_CON, method POST_CONSUMPTION). Both structures are filled
    "! by name, so any structure with the components of the parameter serves.
    "! The warehouse number of is_static is set in the transaction manager
    "! (/SCWM/CL_TM), and with iv_commit = abap_true its buffers are cleaned up
    "! after the commit or rollback.
    "! @parameter is_static | the item of the production material request, the structure of
    "!                        the parameter IS_MFG_CON_STATIC_DATA (/SCWM/S_RF_MFG_CON_STATIC_DATA)
    "! @parameter is_change | the stock and the quantity to consume, the structure of the
    "!                        parameter CS_MFG_CON_CHG_DATA (/SCWM/S_RF_MFG_CON_CHG_DATA)
    "! @parameter es_change | CS_MFG_CON_CHG_DATA as the method returned it
    METHODS post_consumption
      IMPORTING
        is_static   TYPE any
        is_change   TYPE any
        iv_commit   TYPE abap_bool DEFAULT abap_false
      EXPORTING
        es_change   TYPE ty_s_mfg_con_chg
        ev_is_error TYPE abap_bool
        et_bapiret  TYPE bapirettab.

    "! Reverses a consumption posted for a manufacturing order
    "! (/SCWM/CL_RF_MFG_CON_RVS, method REVERSE_CONSUMPTION). The method asks
    "! IS_MFG_ORDER_COMPLETED first: for a completed order nothing is reversed,
    "! ev_is_completed is set and an error is returned. Both structures are
    "! filled by name. The warehouse number of is_static is set in the
    "! transaction manager (/SCWM/CL_TM), and with iv_commit = abap_true its
    "! buffers are cleaned up after the commit or rollback.
    "! @parameter is_static       | the item of the production material request, the structure
    "!                              of the parameter IS_MFG_CON_RVS_STATIC_DATA
    "! @parameter is_change       | the consumption to reverse, the structure of the parameter
    "!                              CS_MFG_CON_RVS_CHG_DATA (/SCWM/S_RF_MFG_CON_RVS_CHG_DAT)
    "! @parameter es_change       | CS_MFG_CON_RVS_CHG_DATA as the method returned it
    "! @parameter ev_is_completed | abap_true: the manufacturing order is completed
    METHODS reverse_consumption
      IMPORTING
        is_static       TYPE any
        is_change       TYPE any
        iv_commit       TYPE abap_bool DEFAULT abap_false
      EXPORTING
        es_change       TYPE ty_s_mfg_con_rvs_chg
        ev_is_completed TYPE abap_bool
        ev_is_error     TYPE abap_bool
        et_bapiret      TYPE bapirettab.

    "! Reads the consumption overview of production material requests as the
    "! warehouse monitor shows it (/SCWM/CONS_OVERVIEW_PMR_MON)
    "! @parameter it_data_parent | the items of the production material requests, the table
    "!                             of the parameter IT_DATA_PARENT - the rows name them by DOCNO
    "!                             or by the manufacturing order AUFNR; empty: every item of the warehouse
    "! @parameter et_data        | the overview (parameter ET_DATA)
    METHODS read_pmr_overview
      IMPORTING
        iv_lgnum       TYPE clike
        it_data_parent TYPE STANDARD TABLE
      EXPORTING
        et_data        TYPE ty_t_cons_overview
        ev_is_error    TYPE abap_bool
        et_bapiret     TYPE bapirettab.

ENDINTERFACE.
