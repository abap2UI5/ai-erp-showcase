"! What the shipping processes of the scanner app need of the warehouse:
"! Start shipping (zcerp_cl_ewm_mob_shs), Load list (zcerp_cl_ewm_mob_load),
"! Load securing (zcerp_cl_ewm_mob_lash) and Finish shipping
"! (zcerp_cl_ewm_mob_she). The four work on the same transport, so they
"! share one backend. The processes know this interface only and run under
"! ABAP Unit with a test double; the implementation that asks EWM through
"! business-api is zcerp_cl_ewm_mob_ship_backend.
INTERFACE zcerp_if_ewm_mob_ship_backend
  PUBLIC.

  "! a quantity: up to 12 digits before and 3 after the decimal point
  TYPES ty_quantity TYPE p LENGTH 16 DECIMALS 3.

  CONSTANTS:
    "! the status of a transport, in the order it is reached
    BEGIN OF c_status,
      planned  TYPE string VALUE `PLAN`,
      arrived  TYPE string VALUE `ARRV`,
      docked   TYPE string VALUE `DOCK`,
      loading  TYPE string VALUE `LOAD`,
      loaded   TYPE string VALUE `LEND`,
      departed TYPE string VALUE `DEPT`,
    END OF c_status.

  CONSTANTS:
    "! the status of a delivery for one step: picking, loading, goods issue
    BEGIN OF c_dlv_status,
      not_relevant TYPE string VALUE `0`,
      open         TYPE string VALUE `1`,
      partly       TYPE string VALUE `2`,
      done         TYPE string VALUE `9`,
    END OF c_dlv_status.

  TYPES:
    "! a delivery of a transport
    BEGIN OF ty_s_delivery,
      "! the number, without leading zeros
      delivery     TYPE string,
      "! the document id as its 32 hex digits
      doc_id       TYPE string,
      "! values of c_dlv_status
      picking      TYPE string,
      loading      TYPE string,
      goods_issue  TYPE string,
      "! the delivery note is known to be signed
      signed       TYPE abap_bool,
      "! abap_false: whether it is signed cannot be told (the attachments could not be read)
      signed_known TYPE abap_bool,
    END OF ty_s_delivery.
  TYPES ty_t_delivery TYPE STANDARD TABLE OF ty_s_delivery WITH EMPTY KEY.

  TYPES:
    "! a handling unit of a delivery of a transport
    BEGIN OF ty_s_hu,
      "! the handling unit as EWM shows it
      hu       TYPE string,
      delivery TYPE string,
      loaded   TYPE abap_bool,
    END OF ty_s_hu.
  TYPES ty_t_hu TYPE STANDARD TABLE OF ty_s_hu WITH EMPTY KEY.

  TYPES:
    "! a transport: the transportation unit with its activity
    BEGIN OF ty_s_transport,
      "! the number of the transportation unit, without leading zeros
      transport  TYPE string,
      "! the number of its shipping and receiving activity, internal format
      activity   TYPE string,
      "! the external number, e.g. the tour
      external   TYPE string,
      carrier    TYPE string,
      door       TYPE string,
      "! the license plate
      vehicle    TYPE string,
      "! a value of c_status
      status     TYPE string,
      "! the planned start, a time stamp
      start_plan TYPE timestamp,
      t_delivery TYPE ty_t_delivery,
      t_hu       TYPE ty_t_hu,
    END OF ty_s_transport.
  TYPES ty_t_transport TYPE STANDARD TABLE OF ty_s_transport WITH EMPTY KEY.

  TYPES:
    "! one line of load securing material
    BEGIN OF ty_s_lash,
      material   TYPE string,
      quantity   TYPE ty_quantity,
      unit       TYPE string,
      "! the material document of the consumption - initial: none posted
      document   TYPE string,
      created_by TYPE string,
      created_at TYPE timestamp,
    END OF ty_s_lash.
  TYPES ty_t_lash TYPE STANDARD TABLE OF ty_s_lash WITH EMPTY KEY.

  TYPES:
    "! the consumption of load securing material, where it is set up
    BEGIN OF ty_s_consumption,
      plant       TYPE string,
      stge_loc    TYPE string,
      cost_center TYPE string,
    END OF ty_s_consumption.

  TYPES:
    "! what the goods issue did with one delivery
    BEGIN OF ty_s_issue,
      delivery  TYPE string,
      is_error  TYPE abap_bool,
      t_message TYPE string_table,
    END OF ty_s_issue.
  TYPES ty_t_issue TYPE STANDARD TABLE OF ty_s_issue WITH EMPTY KEY.

  "! A transport with its deliveries and their handling units, read from
  "! the database.
  "! @parameter iv_warehouse | the warehouse number
  "! @parameter iv_value     | as scanned: the number of the transportation
  "!                           unit, its external number (the tour) or the
  "!                           number of one of its deliveries
  "! @parameter es_transport | initial: not found, or ev_is_error is set
  "! @parameter ev_is_error  | the warehouse could not be read
  "! @parameter et_message   | the messages of the backend, as text
  METHODS read_transport
    IMPORTING
      iv_warehouse TYPE string
      iv_value     TYPE string
    EXPORTING
      es_transport TYPE ty_s_transport
      ev_is_error  TYPE abap_bool
      et_message   TYPE string_table.

  "! The outbound transports that have not departed, by planned start -
  "! without deliveries and handling units.
  METHODS read_open
    IMPORTING
      iv_warehouse TYPE string
    EXPORTING
      et_transport TYPE ty_t_transport
      ev_is_error  TYPE abap_bool
      et_message   TYPE string_table.

  "! Starts the loading: assigns the door, notes the vehicle and sets the
  "! status loading - each saved and committed.
  "! @parameter iv_vehicle | the license plate - initial: left as it is
  METHODS start_loading
    IMPORTING
      iv_warehouse TYPE string
      is_transport TYPE ty_s_transport
      iv_door      TYPE string
      iv_vehicle   TYPE string
    EXPORTING
      ev_is_error  TYPE abap_bool
      et_message   TYPE string_table.

  "! Reports a handling unit as loaded onto the transport and commits.
  METHODS load_hu
    IMPORTING
      iv_warehouse TYPE string
      is_transport TYPE ty_s_transport
      iv_hu        TYPE string
    EXPORTING
      ev_is_error  TYPE abap_bool
      et_message   TYPE string_table.

  "! The load securing material captured for a transport.
  METHODS read_lash
    IMPORTING
      iv_warehouse TYPE string
      iv_transport TYPE string
    EXPORTING
      et_lash      TYPE ty_t_lash
      ev_is_error  TYPE abap_bool
      et_message   TYPE string_table.

  "! Saves one line of load securing material at the transport and,
  "! where is_consumption is filled, posts it as consumption to the cost
  "! center first - nothing is saved when that fails.
  "! @parameter is_consumption | initial: only saved
  "! @parameter es_lash        | the line as saved
  METHODS save_lash
    IMPORTING
      iv_warehouse   TYPE string
      iv_transport   TYPE string
      iv_material    TYPE string
      iv_quantity    TYPE ty_quantity
      iv_unit        TYPE string
      is_consumption TYPE ty_s_consumption OPTIONAL
    EXPORTING
      es_lash        TYPE ty_s_lash
      ev_is_error    TYPE abap_bool
      et_message     TYPE string_table.

  "! Finishes the shipping: ends the loading, posts the goods issue of
  "! every delivery not posted yet - each on its own - and lets the
  "! transport depart when all are posted.
  "! @parameter et_issue    | one row per delivery
  "! @parameter ev_departed | the transport has departed
  "! @parameter ev_is_error | the loading could not be ended or a goods
  "!                          issue failed
  METHODS finish
    IMPORTING
      iv_warehouse TYPE string
      is_transport TYPE ty_s_transport
    EXPORTING
      et_issue     TYPE ty_t_issue
      ev_departed  TYPE abap_bool
      ev_is_error  TYPE abap_bool
      et_message   TYPE string_table.

ENDINTERFACE.
