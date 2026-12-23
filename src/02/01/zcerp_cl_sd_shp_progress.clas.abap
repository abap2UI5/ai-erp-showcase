"! <p class="shorttext synchronized" lang="en">Shipments - stage, progress, traffic light and key figures</p>
"!
"! What the shipment cockpit (zcerp_cl_sd_shp_app) makes of the shipments
"! and deliveries a zcerp_if_sd_shp_source reads - without reading
"! anything itself:
"! <ul>
"! <li>the stage of a shipment: the highest of its seven statuses set
"! (planned, checked in, loading start, loading end, completion, shipment
"! start, shipment end), the next one to set and the one to take back</li>
"! <li>the progress of picking - the picked share of each delivery,
"! weighted with its gross weight (by number when a delivery has none) -
"! of loading by the stage, and of the goods issue (deliveries issued of
"! all)</li>
"! <li>the traffic light: red when the planned loading start is past and
"! the loading has not started, or the planned loading end is past and
"! the shipment is not completed; yellow when the loading starts in less
"! than an hour and the picking is not done; green otherwise</li>
"! <li>the key figures above the list: planned, checked in, loading,
"! completed, late</li>
"! </ul>
"! Without EWM: the progress comes from the document flow of the
"! deliveries (picking Q, goods issue R) - the staging area of EWM is not
"! read.
CLASS zcerp_cl_sd_shp_progress DEFINITION
  PUBLIC
  FINAL
  CREATE PUBLIC.

  PUBLIC SECTION.

    CONSTANTS:
      "! The traffic light - the values of an ObjectStatus state
      BEGIN OF cs_light,
        green  TYPE string VALUE `Success`,
        yellow TYPE string VALUE `Warning`,
        red    TYPE string VALUE `Error`,
      END OF cs_light.

    CONSTANTS:
      "! The key figures - and the filters of the list a click on one sets
      BEGIN OF cs_category,
        planned    TYPE string VALUE `PLANNED`,
        checked_in TYPE string VALUE `CHECKED_IN`,
        loading    TYPE string VALUE `LOADING`,
        completed  TYPE string VALUE `COMPLETED`,
        late       TYPE string VALUE `LATE`,
      END OF cs_category.

    TYPES ty_t_flag TYPE STANDARD TABLE OF abap_bool WITH EMPTY KEY.

    TYPES:
      "! What a shipment has of progress
      BEGIN OF ty_s_progress,
        deliveries   TYPE i,
        issued       TYPE i,
        gross_weight TYPE zcerp_if_sd_shp_source=>ty_quantity,
        weight_unit  TYPE string,
        " in percent
        picking      TYPE i,
        loading      TYPE i,
        goods_issue  TYPE i,
        light        TYPE string,
      END OF ty_s_progress.

    TYPES:
      "! The key figures: the number of shipments of each category
      BEGIN OF ty_s_kpi,
        planned    TYPE i,
        checked_in TYPE i,
        loading    TYPE i,
        completed  TYPE i,
        late       TYPE i,
      END OF ty_s_kpi.

    "! The stage of a shipment: the position of the highest status set
    "! @parameter flags  | the seven status flags in their order
    "!                     (STDIS, STREG, STLBG, STLAD, STABF, STTBG, STTEN)
    "! @parameter result | 0: none set
    CLASS-METHODS stage_of
      IMPORTING
        flags         TYPE ty_t_flag
      RETURNING
        VALUE(result) TYPE i.

    "! A stage in words
    CLASS-METHODS stage_text
      IMPORTING
        stage         TYPE i
      RETURNING
        VALUE(result) TYPE string.

    "! The status of business-api that sets a stage
    "! (zabaputil_if_bus_sd_ship=>cs_status)
    "! @parameter result | empty for a stage that is no status
    CLASS-METHODS status_of
      IMPORTING
        stage         TYPE i
      RETURNING
        VALUE(result) TYPE string.

    "! The progress of a shipment and its traffic light
    "! @parameter deliveries | the deliveries of all shipments - only those
    "!                         of this one count
    CLASS-METHODS progress_of
      IMPORTING
        shipment      TYPE zcerp_if_sd_shp_source=>ty_s_shipment
        deliveries    TYPE zcerp_if_sd_shp_source=>ty_t_delivery
        now_date      TYPE d
        now_time      TYPE t
      RETURNING
        VALUE(result) TYPE ty_s_progress.

    "! The picked share of deliveries in percent, rounded down, weighted with
    "! their gross weight - by their number when a delivery has no weight
    CLASS-METHODS picking_of
      IMPORTING
        deliveries    TYPE zcerp_if_sd_shp_source=>ty_t_delivery
      RETURNING
        VALUE(result) TYPE i.

    "! The traffic light of a shipment
    CLASS-METHODS light_of
      IMPORTING
        shipment      TYPE zcerp_if_sd_shp_source=>ty_s_shipment
        picking       TYPE i
        now_date      TYPE d
        now_time      TYPE t
      RETURNING
        VALUE(result) TYPE string.

    "! The category of a shipment by its stage (cs_category, without late)
    CLASS-METHODS category_of
      IMPORTING
        stage         TYPE i
      RETURNING
        VALUE(result) TYPE string.

    "! The key figures of shipments
    CLASS-METHODS kpis
      IMPORTING
        shipments     TYPE zcerp_if_sd_shp_source=>ty_t_shipment
        deliveries    TYPE zcerp_if_sd_shp_source=>ty_t_delivery
        now_date      TYPE d
        now_time      TYPE t
      RETURNING
        VALUE(result) TYPE ty_s_kpi.

    "! abap_true when a date and time lie before now
    CLASS-METHODS is_past
      IMPORTING
        date          TYPE d
        time          TYPE t
        now_date      TYPE d
        now_time      TYPE t
      RETURNING
        VALUE(result) TYPE abap_bool.

  PROTECTED SECTION.
  PRIVATE SECTION.
ENDCLASS.


CLASS zcerp_cl_sd_shp_progress IMPLEMENTATION.

  METHOD stage_of.

    LOOP AT flags INTO DATA(lv_flag).
      IF lv_flag = abap_true.
        result = sy-tabix.
      ENDIF.
    ENDLOOP.

  ENDMETHOD.

  METHOD stage_text.

    result = SWITCH #( stage
                       WHEN 0 THEN `Created`
                       WHEN 1 THEN `Planned`
                       WHEN 2 THEN `Checked in`
                       WHEN 3 THEN `Loading started`
                       WHEN 4 THEN `Loading ended`
                       WHEN 5 THEN `Completed`
                       WHEN 6 THEN `Shipment started`
                       WHEN 7 THEN `Shipment ended` ).

  ENDMETHOD.

  METHOD status_of.

    result = SWITCH #( stage
                       WHEN 1 THEN zabaputil_if_bus_sd_ship=>cs_status-planned
                       WHEN 2 THEN zabaputil_if_bus_sd_ship=>cs_status-checked_in
                       WHEN 3 THEN zabaputil_if_bus_sd_ship=>cs_status-loading_start
                       WHEN 4 THEN zabaputil_if_bus_sd_ship=>cs_status-loading_end
                       WHEN 5 THEN zabaputil_if_bus_sd_ship=>cs_status-completed
                       WHEN 6 THEN zabaputil_if_bus_sd_ship=>cs_status-shipment_start
                       WHEN 7 THEN zabaputil_if_bus_sd_ship=>cs_status-shipment_end ).

  ENDMETHOD.

  METHOD picking_of.

    DATA lv_weight  TYPE zcerp_if_sd_shp_source=>ty_quantity.
    DATA lv_picked  TYPE decfloat34.
    DATA lv_count   TYPE i.
    DATA lv_share   TYPE decfloat34.
    DATA lv_sum     TYPE decfloat34.
    DATA lv_missing TYPE abap_bool.

    IF deliveries IS INITIAL.
      RETURN.
    ENDIF.

    LOOP AT deliveries INTO DATA(ls_delivery).
      lv_share = COND #( WHEN ls_delivery-goods_issue = abap_true THEN 1
                         WHEN ls_delivery-quantity <= 0 THEN 0
                         ELSE nmin( val1 = ls_delivery-picked / ls_delivery-quantity
                                    val2 = 1 ) ).
      lv_weight = lv_weight + ls_delivery-gross_weight.
      lv_picked = lv_picked + ls_delivery-gross_weight * lv_share.
      lv_count  = lv_count + 1.
      IF ls_delivery-gross_weight <= 0.
        lv_missing = abap_true.
      ENDIF.
      " the share by number, for deliveries without a weight
      lv_sum = lv_sum + lv_share * 100.
    ENDLOOP.

    " by weight only when every delivery has one; 100 only when all is picked
    IF lv_weight > 0 AND lv_missing = abap_false.
      result = floor( lv_picked * 100 / lv_weight ).
    ELSE.
      result = floor( lv_sum / lv_count ).
    ENDIF.

  ENDMETHOD.

  METHOD progress_of.

    DATA lt_delivery TYPE zcerp_if_sd_shp_source=>ty_t_delivery.

    LOOP AT deliveries INTO DATA(ls_delivery) WHERE shipment = shipment-shipment.
      INSERT ls_delivery INTO TABLE lt_delivery.
      result-deliveries   = result-deliveries + 1.
      result-gross_weight = result-gross_weight + ls_delivery-gross_weight.
      IF ls_delivery-weight_unit IS NOT INITIAL.
        result-weight_unit = ls_delivery-weight_unit.
      ENDIF.
      IF ls_delivery-goods_issue = abap_true.
        result-issued = result-issued + 1.
      ENDIF.
    ENDLOOP.

    result-picking = picking_of( lt_delivery ).
    result-loading = COND #( WHEN shipment-stage >= 4 THEN 100
                             WHEN shipment-stage = 3 THEN 50
                             ELSE 0 ).
    IF result-deliveries > 0.
      result-goods_issue = result-issued * 100 / result-deliveries.
    ENDIF.
    result-light = light_of( shipment = shipment
                             picking  = result-picking
                             now_date = now_date
                             now_time = now_time ).

  ENDMETHOD.

  METHOD light_of.

    result = cs_light-green.
    IF shipment-stage >= 5.
      RETURN.
    ENDIF.

    IF shipment-planned_start_date IS NOT INITIAL AND shipment-stage < 3
        AND is_past( date     = shipment-planned_start_date
                     time     = shipment-planned_start_time
                     now_date = now_date
                     now_time = now_time ) = abap_true.
      result = cs_light-red.
      RETURN.
    ENDIF.
    IF shipment-planned_end_date IS NOT INITIAL
        AND is_past( date     = shipment-planned_end_date
                     time     = shipment-planned_end_time
                     now_date = now_date
                     now_time = now_time ) = abap_true.
      result = cs_light-red.
      RETURN.
    ENDIF.

    " the loading starts within the hour and the picking is not done
    IF shipment-planned_start_date IS NOT INITIAL AND shipment-stage < 3 AND picking < 100.
      DATA(lv_hour_date) = now_date.
      DATA(lv_hour_time) = now_time.
      IF now_time >= '230000'.
        lv_hour_date = lv_hour_date + 1.
        lv_hour_time = now_time - 82800.
      ELSE.
        lv_hour_time = now_time + 3600.
      ENDIF.
      IF is_past( date     = shipment-planned_start_date
                  time     = shipment-planned_start_time
                  now_date = lv_hour_date
                  now_time = lv_hour_time ) = abap_true.
        result = cs_light-yellow.
      ENDIF.
    ENDIF.

  ENDMETHOD.

  METHOD category_of.

    result = COND #( WHEN stage >= 5 THEN cs_category-completed
                     WHEN stage >= 3 THEN cs_category-loading
                     WHEN stage = 2  THEN cs_category-checked_in
                     ELSE cs_category-planned ).

  ENDMETHOD.

  METHOD kpis.

    LOOP AT shipments INTO DATA(ls_shipment).
      CASE category_of( ls_shipment-stage ).
        WHEN cs_category-planned.
          result-planned = result-planned + 1.
        WHEN cs_category-checked_in.
          result-checked_in = result-checked_in + 1.
        WHEN cs_category-loading.
          result-loading = result-loading + 1.
        WHEN cs_category-completed.
          result-completed = result-completed + 1.
      ENDCASE.
      IF progress_of( shipment   = ls_shipment
                      deliveries = deliveries
                      now_date   = now_date
                      now_time   = now_time )-light = cs_light-red.
        result-late = result-late + 1.
      ENDIF.
    ENDLOOP.

  ENDMETHOD.

  METHOD is_past.

    result = xsdbool( date < now_date OR ( date = now_date AND time < now_time ) ).

  ENDMETHOD.

ENDCLASS.
