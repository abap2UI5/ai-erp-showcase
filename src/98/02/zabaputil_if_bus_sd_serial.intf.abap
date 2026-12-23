INTERFACE zabaputil_if_bus_sd_serial
  PUBLIC.

    TYPES:
      "! The equipment master record of a serial number: fields of EQUI
      BEGIN OF ty_s_equi,
        equnr  TYPE c LENGTH 18,
        erdat  TYPE d,
        ernam  TYPE c LENGTH 12,
        aedat  TYPE d,
        aenam  TYPE c LENGTH 12,
        begru  TYPE c LENGTH 4,
        eqtyp  TYPE c LENGTH 1,
        eqart  TYPE c LENGTH 10,
        lvorm  TYPE c LENGTH 1,
        invnr  TYPE c LENGTH 25,
        groes  TYPE c LENGTH 18,
        brgew  TYPE p LENGTH 13 DECIMALS 3,
        gewei  TYPE c LENGTH 3,
        ansdt  TYPE d,
        answt  TYPE p LENGTH 13 DECIMALS 2,
        waers  TYPE c LENGTH 5,
        elief  TYPE c LENGTH 10,
        herst  TYPE c LENGTH 30,
        herld  TYPE c LENGTH 3,
        serge  TYPE c LENGTH 30,
        typbz  TYPE c LENGTH 20,
        baujj  TYPE c LENGTH 4,
        baumm  TYPE c LENGTH 2,
        matnr  TYPE c LENGTH 40,
        sernr  TYPE c LENGTH 18,
        werk   TYPE c LENGTH 4,
        lager  TYPE c LENGTH 4,
        charge TYPE c LENGTH 10,
        kunde  TYPE c LENGTH 10,
        objnr  TYPE c LENGTH 22,
      END OF ty_s_equi.
    "! Equipment master records of serial numbers
    TYPES ty_t_equi TYPE STANDARD TABLE OF ty_s_equi WITH EMPTY KEY.

    TYPES:
      "! A serial number of a delivery item: fields of SER01 (POSNR) and OBJK (MATNR, SERNR)
      BEGIN OF ty_s_serial,
        posnr TYPE n LENGTH 6,
        matnr TYPE c LENGTH 40,
        sernr TYPE c LENGTH 18,
      END OF ty_s_serial.
    "! Serial numbers of delivery items
    TYPES ty_t_serial TYPE STANDARD TABLE OF ty_s_serial WITH EMPTY KEY.

    "! Reads the equipment master record of a serial number
    "! @parameter es_equi | the equipment master record
    METHODS read
      IMPORTING
        iv_matnr    TYPE clike
        iv_sernr    TYPE clike
      EXPORTING
        es_equi     TYPE ty_s_equi
        ev_is_error TYPE abap_bool
        et_bapiret  TYPE bapirettab.

    "! Reads the serial numbers assigned to a delivery (all items or one)
    "! @parameter et_serial | the serial numbers with their item and material
    METHODS read_by_delivery
      IMPORTING
        iv_vbeln    TYPE clike
        iv_posnr    TYPE clike OPTIONAL
      EXPORTING
        et_serial   TYPE ty_t_serial
        ev_is_error TYPE abap_bool
        et_bapiret  TYPE bapirettab.


    "! Creates the master record of a serial number (BAPI_EQUI_CREATE with
    "! material and serial number)
    "! @parameter iv_eqtyp | the equipment category of the serial number
    "! @parameter iv_eqktx | the description
    "! @parameter iv_date  | valid from
    "! @parameter ev_equnr | the equipment number of the serial number
    METHODS create
      IMPORTING
        iv_matnr    TYPE clike
        iv_sernr    TYPE clike
        iv_eqtyp    TYPE clike
        iv_eqktx    TYPE clike OPTIONAL
        iv_date     TYPE d DEFAULT sy-datum
        iv_commit   TYPE abap_bool DEFAULT abap_false
      EXPORTING
        ev_equnr    TYPE string
        ev_is_error TYPE abap_bool
        et_bapiret  TYPE bapirettab.

ENDINTERFACE.
