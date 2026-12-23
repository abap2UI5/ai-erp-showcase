"! <p class="shorttext synchronized" lang="en">Shipments - data source of the shipment cockpit</p>
"!
"! What the shipment cockpit (zcerp_cl_sd_shp_app) reads and posts: the
"! transportation planning points, the shipments of one of them with their
"! deliveries and how far these are picked and issued, the stages and the
"! output messages of a shipment, the open deliveries without a shipment,
"! the forwarding agents and the output devices - and the postings on a
"! shipment: status set and taken back, deliveries added and removed,
"! forwarding agent and header changed, papers printed again. Every
"! posting locks the shipment before and unlocks it after.
"! <em>zcerp_cl_sd_shp_source_live</em> reads and posts through
"! business-api - in the system, or with source=demo its mock.
"!
"! The app keeps its source over the roundtrips - hence serializable.
INTERFACE zcerp_if_sd_shp_source
  PUBLIC.

  INTERFACES if_serializable_object.

  "! A quantity or weight in the unit of its row
  TYPES ty_quantity TYPE p LENGTH 13 DECIMALS 3.

  " A key with its text: a planning point, a forwarding agent, a printer
  TYPES:
    BEGIN OF ty_s_key,
      key  TYPE string,
      text TYPE string,
    END OF ty_s_key.
  TYPES ty_t_key TYPE STANDARD TABLE OF ty_s_key WITH EMPTY KEY.

  " A shipment: its header and what its statuses say
  TYPES:
    BEGIN OF ty_s_shipment,
      shipment           TYPE string,
      shipment_type      TYPE string,
      shipment_type_text TYPE string,
      planning_point     TYPE string,
      carrier            TYPE string,
      carrier_name       TYPE string,
      " the license plate of the truck (SIGNI)
      plate              TYPE string,
      external_id        TYPE string,
      external_id2       TYPE string,
      description        TYPE string,
      text1              TYPE string,
      text2              TYPE string,
      text3              TYPE string,
      text4              TYPE string,
      " the highest status set, 0 none to 7 shipment end
      " (zcerp_cl_sd_shp_progress=>stage_of)
      stage              TYPE i,
      planned_start_date TYPE d,
      planned_start_time TYPE t,
      actual_start_date  TYPE d,
      actual_start_time  TYPE t,
      planned_end_date   TYPE d,
      planned_end_time   TYPE t,
    END OF ty_s_shipment.
  TYPES ty_t_shipment TYPE STANDARD TABLE OF ty_s_shipment WITH EMPTY KEY.

  " A delivery of a shipment, or an open delivery without one
  TYPES:
    BEGIN OF ty_s_delivery,
      " empty: in no shipment
      shipment     TYPE string,
      delivery     TYPE string,
      " the sales order of its first item
      sales_order  TYPE string,
      ship_to      TYPE string,
      ship_to_name TYPE string,
      issue_date   TYPE d,
      gross_weight TYPE ty_quantity,
      weight_unit  TYPE string,
      " the quantity of the items and how much of it is picked, in the
      " base unit
      quantity     TYPE ty_quantity,
      picked       TYPE ty_quantity,
      goods_issue  TYPE abap_bool,
      " the handling units packed for it
      hus          TYPE i,
    END OF ty_s_delivery.
  TYPES ty_t_delivery TYPE STANDARD TABLE OF ty_s_delivery WITH EMPTY KEY.

  " A stage of a shipment
  TYPES:
    BEGIN OF ty_s_stage,
      stage        TYPE string,
      departure    TYPE string,
      destination  TYPE string,
      carrier      TYPE string,
      planned_date TYPE d,
      planned_time TYPE t,
    END OF ty_s_stage.
  TYPES ty_t_stage TYPE STANDARD TABLE OF ty_s_stage WITH EMPTY KEY.

  " An output message of a shipment (V7) or of one of its deliveries (V2)
  TYPES:
    BEGIN OF ty_s_output,
      " what repeats it - application, object, output type, date, time
      key          TYPE string,
      application  TYPE string,
      object       TYPE string,
      output_type  TYPE string,
      " 0 not processed, 1 processed, 2 incorrectly processed
      status       TYPE string,
      printer      TYPE string,
      created_on   TYPE d,
      created_at   TYPE t,
      processed_on TYPE d,
    END OF ty_s_output.
  TYPES ty_t_output TYPE STANDARD TABLE OF ty_s_output WITH EMPTY KEY.

  "! The transportation planning points with their texts
  METHODS planning_points_read
    EXPORTING
      points   TYPE ty_t_key
      messages TYPE string_table.

  "! The shipments of a planning point whose loading is planned in a
  "! period, and the older ones that are not completed yet, with their
  "! deliveries
  "! @parameter messages | what went wrong, as texts
  METHODS shipments_read
    IMPORTING
      planning_point TYPE string
      date_from      TYPE d
      date_to        TYPE d
    EXPORTING
      shipments      TYPE ty_t_shipment
      deliveries     TYPE ty_t_delivery
      messages       TYPE string_table.

  "! The stages and the output messages of a shipment and its deliveries
  METHODS detail_read
    IMPORTING
      shipment TYPE string
    EXPORTING
      stages   TYPE ty_t_stage
      outputs  TYPE ty_t_output
      messages TYPE string_table.

  "! Sets a status of a shipment, or takes it back
  "! @parameter status | a value of zabaputil_if_bus_sd_ship=>cs_status
  "! @parameter reset  | abap_true: the status is taken back
  "! @parameter error  | abap_true: nothing was posted
  METHODS status_change
    IMPORTING
      shipment TYPE string
      status   TYPE string
      reset    TYPE abap_bool DEFAULT abap_false
    EXPORTING
      messages TYPE string_table
      error    TYPE abap_bool.

  "! The deliveries of the shipping point of a planning point that are in
  "! no shipment and have no goods issue
  METHODS open_deliveries_read
    IMPORTING
      planning_point TYPE string
    EXPORTING
      deliveries     TYPE ty_t_delivery
      messages       TYPE string_table.

  "! Adds deliveries to a shipment, or removes them
  "! @parameter remove | abap_true: the deliveries are removed
  METHODS deliveries_change
    IMPORTING
      shipment   TYPE string
      deliveries TYPE string_table
      remove     TYPE abap_bool DEFAULT abap_false
    EXPORTING
      messages   TYPE string_table
      error      TYPE abap_bool.

  "! The forwarding agents to choose from
  METHODS carriers_read
    EXPORTING
      carriers TYPE ty_t_key
      messages TYPE string_table.

  "! Changes the forwarding agent of a shipment
  METHODS carrier_change
    IMPORTING
      shipment TYPE string
      carrier  TYPE string
    EXPORTING
      messages TYPE string_table
      error    TYPE abap_bool.

  "! Changes license plate, external ids, description and texts of a
  "! shipment - an empty field stays as it is
  "! @parameter header | the fields plate, external_id, external_id2,
  "!                     description, text1 to text4
  METHODS header_change
    IMPORTING
      shipment TYPE string
      header   TYPE ty_s_shipment
    EXPORTING
      messages TYPE string_table
      error    TYPE abap_bool.

  "! The output devices that print from the system - without the frontend
  "! printer LOCL - and the default one of the user
  METHODS printers_read
    EXPORTING
      printers        TYPE ty_t_key
      default_printer TYPE string
      messages        TYPE string_table.

  "! Prints output messages again on a printer
  "! @parameter keys    | the keys of the messages (ty_s_output-key)
  "! @parameter printer | the output device - empty: that of each message
  METHODS outputs_repeat
    IMPORTING
      keys     TYPE string_table
      printer  TYPE string
    EXPORTING
      messages TYPE string_table
      error    TYPE abap_bool.

ENDINTERFACE.
