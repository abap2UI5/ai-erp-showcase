"! EWM customizing, read through the buffered read modules of the standard.
"! All /SCWM/ objects are reached dynamically, so the class activates in
"! systems without EWM and fails only when it is called there.
INTERFACE zabaputil_if_bus_ewm_cust
  PUBLIC.

    TYPES:
      "! The master data of a warehouse number: fields of /SCWM/S_T300_MD
      BEGIN OF ty_s_t300_md,
        lgnum   TYPE c LENGTH 4,
        scuguid TYPE x LENGTH 16,
        scu     TYPE c LENGTH 20,
      END OF ty_s_t300_md.

    TYPES:
      "! The description of a warehouse number: fields of /SCWM/T300T
      BEGIN OF ty_s_t300t,
        spras TYPE c LENGTH 1,
        lgnum TYPE c LENGTH 4,
        lnumt TYPE c LENGTH 40,
      END OF ty_s_t300t.

    TYPES:
      "! A storage type: fields of /SCWM/T331
      BEGIN OF ty_s_t331,
        lgnum   TYPE c LENGTH 4,
        lgtyp   TYPE c LENGTH 4,
        st_role TYPE c LENGTH 1,
        huobl   TYPE c LENGTH 1,
        mixbin  TYPE c LENGTH 1,
        avqlvl  TYPE c LENGTH 1,
      END OF ty_s_t331.

    TYPES:
      "! The description of a storage type: fields of /SCWM/T301T
      BEGIN OF ty_s_t301t,
        spras TYPE c LENGTH 1,
        lgnum TYPE c LENGTH 4,
        lgtyp TYPE c LENGTH 4,
        ltypt TYPE c LENGTH 40,
      END OF ty_s_t301t.

    TYPES:
      "! A warehouse process type: fields of /SCWM/T333
      BEGIN OF ty_s_t333,
        lgnum    TYPE c LENGTH 4,
        procty   TYPE c LENGTH 4,
        trart    TYPE c LENGTH 1,
        act_type TYPE c LENGTH 4,
        prces    TYPE c LENGTH 4,
        squit    TYPE c LENGTH 1,
        vltyp    TYPE c LENGTH 4,
        vlber    TYPE c LENGTH 4,
        vlpla    TYPE c LENGTH 18,
        nltyp    TYPE c LENGTH 4,
        nlber    TYPE c LENGTH 4,
        nlpla    TYPE c LENGTH 18,
      END OF ty_s_t333.

    TYPES:
      "! The warehouse number control: fields of /SCWM/T340D
      BEGIN OF ty_s_t340d,
        lgnum  TYPE c LENGTH 4,
        unit_w TYPE c LENGTH 3,
        unit_v TYPE c LENGTH 3,
        unit_l TYPE c LENGTH 3,
        unit_t TYPE c LENGTH 3,
      END OF ty_s_t340d.

    TYPES:
      "! A queue: fields of /SCWM/T346
      BEGIN OF ty_s_t346,
        lgnum TYPE c LENGTH 4,
        queue TYPE c LENGTH 10,
      END OF ty_s_t346.

    TYPES:
      "! A handling unit type: fields of /SCWM/T307
      BEGIN OF ty_s_t307,
        lgnum    TYPE c LENGTH 4,
        letyp    TYPE c LENGTH 4,
        hutypgrp TYPE c LENGTH 4,
      END OF ty_s_t307.

    TYPES:
      "! A stock type: fields of /SCWM/TCAT
      BEGIN OF ty_s_tcat,
        lgnum  TYPE c LENGTH 4,
        cat    TYPE c LENGTH 2,
        avlgrp TYPE c LENGTH 4,
      END OF ty_s_tcat.

    TYPES:
      "! The exception code of an internal exception code: fields of /SCWM/TEXCOIE
      BEGIN OF ty_s_texcoie,
        lgnum       TYPE c LENGTH 4,
        buscon      TYPE c LENGTH 3,
        execstep    TYPE c LENGTH 2,
        exccode_int TYPE c LENGTH 4,
        exccode     TYPE c LENGTH 4,
      END OF ty_s_texcoie.

    TYPES:
      "! A work center: fields of /SCWM/TWORKST
      BEGIN OF ty_s_tworkst,
        lgnum       TYPE c LENGTH 4,
        workstation TYPE c LENGTH 4,
        worksttyp   TYPE c LENGTH 4,
        lgtyp       TYPE c LENGTH 4,
        lgber       TYPE c LENGTH 4,
        lgpla       TYPE c LENGTH 18,
        procs       TYPE c LENGTH 4,
        inbsection  TYPE c LENGTH 4,
        outbsection TYPE c LENGTH 4,
      END OF ty_s_tworkst.
    "! Work centers
    TYPES ty_t_tworkst TYPE STANDARD TABLE OF ty_s_tworkst WITH EMPTY KEY.

    TYPES:
      "! A packaging material offered at a work center
      BEGIN OF ty_s_workst_pmat,
        matnr TYPE c LENGTH 40,
        maktx TYPE c LENGTH 40,
      END OF ty_s_workst_pmat.
    "! Packaging materials of a work center
    TYPES ty_t_workst_pmat TYPE STANDARD TABLE OF ty_s_workst_pmat WITH EMPTY KEY.

    TYPES:
      "! An external process step: fields of /SCWM/TPROCS
      BEGIN OF ty_s_tprocs,
        procs     TYPE c LENGTH 4,
        iproc     TYPE c LENGTH 4,
        direction TYPE c LENGTH 1,
      END OF ty_s_tprocs.

    TYPES:
      "! The warehouse number and availability group of a storage location: fields of /SCWM/TMAPSTLOC
      BEGIN OF ty_s_tmapstloc,
        plant    TYPE c LENGTH 4,
        stge_loc TYPE c LENGTH 4,
        lgnum    TYPE c LENGTH 4,
        avlgrp   TYPE c LENGTH 4,
      END OF ty_s_tmapstloc.
    "! Mapping of plants and storage locations to warehouse numbers
    TYPES ty_t_tmapstloc TYPE STANDARD TABLE OF ty_s_tmapstloc WITH EMPTY KEY.

    TYPES:
      "! A range of UTC time stamps: fields of /SCWM/S_TIMESTAMP_R
      BEGIN OF ty_s_timestamp_r,
        sign   TYPE c LENGTH 1,
        option TYPE c LENGTH 2,
        low    TYPE p LENGTH 15 DECIMALS 0,
        high   TYPE p LENGTH 15 DECIMALS 0,
      END OF ty_s_timestamp_r.

    "! Reads the master data of a warehouse number (/SCWM/T300_MD_READ_SINGLE)
    "! @parameter es_warehouse | the master data (parameter ES_T300_MD)
    METHODS read_warehouse
      IMPORTING
        iv_lgnum     TYPE clike
      EXPORTING
        es_warehouse TYPE ty_s_t300_md
        ev_is_error  TYPE abap_bool
        et_bapiret   TYPE bapirettab.

    "! Reads the description of a warehouse number (/SCWM/T300T_READ_SINGLE)
    "! @parameter es_text | the description (parameter ES_T300T)
    METHODS read_warehouse_text
      IMPORTING
        iv_lgnum    TYPE clike
      EXPORTING
        es_text     TYPE ty_s_t300t
        ev_is_error TYPE abap_bool
        et_bapiret  TYPE bapirettab.

    "! Reads a storage type (/SCWM/T331_READ_SINGLE)
    "! @parameter es_storage_type | the storage type (parameter ES_T331)
    METHODS read_storage_type
      IMPORTING
        iv_lgnum        TYPE clike
        iv_lgtyp        TYPE clike
      EXPORTING
        es_storage_type TYPE ty_s_t331
        ev_is_error     TYPE abap_bool
        et_bapiret      TYPE bapirettab.

    "! Reads the description of a storage type (/SCWM/T301T_READ_SINGLE)
    "! @parameter es_text | the description (parameter ES_T301T)
    METHODS read_storage_type_text
      IMPORTING
        iv_lgnum    TYPE clike
        iv_lgtyp    TYPE clike
      EXPORTING
        es_text     TYPE ty_s_t301t
        ev_is_error TYPE abap_bool
        et_bapiret  TYPE bapirettab.

    "! Reads a warehouse process type (/SCWM/T333_READ_SINGLE)
    "! @parameter es_process_type | the warehouse process type (parameter ES_T333)
    METHODS read_process_type
      IMPORTING
        iv_lgnum        TYPE clike
        iv_procty       TYPE clike
      EXPORTING
        es_process_type TYPE ty_s_t333
        ev_is_error     TYPE abap_bool
        et_bapiret      TYPE bapirettab.

    "! Reads the warehouse number control (/SCWM/T340D_READ_SINGLE)
    "! @parameter es_control | the warehouse number control (parameter ES_T340D)
    METHODS read_warehouse_control
      IMPORTING
        iv_lgnum    TYPE clike
      EXPORTING
        es_control  TYPE ty_s_t340d
        ev_is_error TYPE abap_bool
        et_bapiret  TYPE bapirettab.

    "! Reads a queue (/SCWM/T346_READ_SINGLE)
    "! @parameter es_queue | the queue (parameter ES_T346)
    METHODS read_queue
      IMPORTING
        iv_lgnum    TYPE clike
        iv_queue    TYPE clike
      EXPORTING
        es_queue    TYPE ty_s_t346
        ev_is_error TYPE abap_bool
        et_bapiret  TYPE bapirettab.

    "! Reads a handling unit type (/SCWM/T307_READ_SINGLE)
    "! @parameter es_hu_type | the handling unit type (parameter ES_T307)
    METHODS read_hu_type
      IMPORTING
        iv_lgnum    TYPE clike
        iv_letyp    TYPE clike
      EXPORTING
        es_hu_type  TYPE ty_s_t307
        ev_is_error TYPE abap_bool
        et_bapiret  TYPE bapirettab.

    "! Reads a stock type (/SCWM/TCAT_READ_SINGLE)
    "! @parameter es_stock_type | the stock type (parameter ES_TCAT)
    METHODS read_stock_type
      IMPORTING
        iv_lgnum      TYPE clike
        iv_cat        TYPE clike
      EXPORTING
        es_stock_type TYPE ty_s_tcat
        ev_is_error   TYPE abap_bool
        et_bapiret    TYPE bapirettab.

    "! Reads the exception code assigned to an internal exception code (/SCWM/TEXCOIE_READ_SINGLE)
    "! @parameter es_exception_code | the exception code (parameter ES_TEXCOIE)
    METHODS read_exception_code
      IMPORTING
        iv_lgnum          TYPE clike
        iv_exccode_int    TYPE clike
      EXPORTING
        es_exception_code TYPE ty_s_texcoie
        ev_is_error       TYPE abap_bool
        et_bapiret        TYPE bapirettab.

    "! Reads a work center (/SCWM/TWORKST_READ_SINGLE)
    "! @parameter es_workstation | the work center (parameter ES_WORKST)
    METHODS read_workstation
      IMPORTING
        iv_lgnum       TYPE clike
        iv_workstation TYPE clike
      EXPORTING
        es_workstation TYPE ty_s_tworkst
        ev_is_error    TYPE abap_bool
        et_bapiret     TYPE bapirettab.

    "! Reads the work centers of a storage bin (/SCWM/TWORKST_READ_BY_BIN)
    "! @parameter iv_bin          | the storage bin
    "! @parameter et_workstations | the work centers (parameter ET_TWORKST)
    METHODS read_workstation_by_bin
      IMPORTING
        iv_lgnum        TYPE clike
        iv_bin          TYPE clike
      EXPORTING
        et_workstations TYPE ty_t_tworkst
        ev_is_error     TYPE abap_bool
        et_bapiret      TYPE bapirettab.

    "! Reads the packaging materials a packer chooses from at a work center (not read on a
    "! system yet: the standard implementation answers with a message)
    "! @parameter iv_workstation | the work center
    "! @parameter et_packaging   | the packaging materials with their texts
    METHODS read_workstation_packaging
      IMPORTING
        iv_lgnum       TYPE clike
        iv_workstation TYPE clike
      EXPORTING
        et_packaging   TYPE ty_t_workst_pmat
        ev_is_error    TYPE abap_bool
        et_bapiret     TYPE bapirettab.

    "! Reads an external process step (/SCWM/TPROCS_READ_SINGLE)
    "! @parameter es_process_step | the external process step (parameter ES_TPROCS)
    METHODS read_process_step
      IMPORTING
        iv_procs        TYPE clike
      EXPORTING
        es_process_step TYPE ty_s_tprocs
        ev_is_error     TYPE abap_bool
        et_bapiret      TYPE bapirettab.

    "! Reads the mapping of plant and storage location to warehouse number and
    "! availability group (/SCWM/TMAPSTLOC). Every parameter restricts the
    "! selection, an initial one does not.
    "! @parameter iv_plant    | plant
    "! @parameter iv_stge_loc | storage location
    "! @parameter iv_avlgrp   | availability group
    "! @parameter et_mapping  | the mapping
    METHODS read_storage_location_map
      IMPORTING
        iv_lgnum    TYPE clike OPTIONAL
        iv_plant    TYPE clike OPTIONAL
        iv_stge_loc TYPE clike OPTIONAL
        iv_avlgrp   TYPE clike OPTIONAL
      EXPORTING
        et_mapping  TYPE ty_t_tmapstloc
        ev_is_error TYPE abap_bool
        et_bapiret  TYPE bapirettab.

    "! Converts a date and time interval given in the time zone of the warehouse into a
    "! range of UTC time stamps, as the EWM tables store them (/SCWM/CONVERT_DATE_TIME)
    "! @parameter is_from  | start of the interval, fields named like those of /SCWM/S_DATE_TIME (DATE, ...)
    "! @parameter is_to    | end of the interval, the same fields
    "! @parameter es_range | the range of time stamps (parameter ES_TIMESTAMP_RANGE)
    METHODS convert_date_time
      IMPORTING
        iv_lgnum    TYPE clike
        is_from     TYPE any
        is_to       TYPE any
      EXPORTING
        es_range    TYPE ty_s_timestamp_r
        ev_is_error TYPE abap_bool
        et_bapiret  TYPE bapirettab.

    "! Evaluates a measurement service of the warehouse (/SCWM/MS_EVALUATE) and returns its result,
    "! without updating the database
    "! @parameter iv_meas_serv | the measurement service
    "! @parameter iv_ms_type   | its type - T: tailored measurement service
    "! @parameter iv_alert     | abap_true: the module may raise the alert of the service
    "! @parameter ev_result    | the parameter EV_RESULT, the value measured
    METHODS evaluate_measurement
      IMPORTING
        iv_lgnum     TYPE clike
        iv_meas_serv TYPE clike
        iv_ms_type   TYPE clike DEFAULT 'T'
        iv_alert     TYPE abap_bool DEFAULT abap_false
      EXPORTING
        ev_result    TYPE decfloat34
        ev_is_error  TYPE abap_bool
        et_bapiret   TYPE bapirettab.

ENDINTERFACE.
