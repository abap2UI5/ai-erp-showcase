"! <p class="shorttext synchronized" lang="en">Resources - the hall plan</p>
"!
"! Turns bins and resources into the tables of the floor plan control
"! (z2ui5_cl_cci_floor_plan): a box per bin, an outline per storage type and
"! a marker per resource at the bin of its last confirmed task. It also
"! says what state a resource is in and ranks the resources by their way to
"! a bin, around the bins (z2ui5_cl_cci_floor_route) - the proposal which
"! forklift to send.
"!
"! A bin the system knows a place for is drawn there, its place being its
"! centre. The others are laid out below, one row block per storage type,
"! so that a resource on such a bin still has a place in the plan.
"!
"! Nothing here reads the system: the class works on what the source read.
"! Its tables have the components of the control's tables under the same
"! names, so the app moves them over with CORRESPONDING; only the way
"! (route_of, rank) needs the custom-controls addon at runtime.
CLASS zcerp_cl_ewm_rsrc_plan DEFINITION
  PUBLIC
  FINAL
  CREATE PUBLIC.

  PUBLIC SECTION.

    "! A resource without a confirmed task for that many minutes is idle
    CONSTANTS c_idle_minutes TYPE i VALUE 30.
    "! The size of a bin in the plan, in metres
    CONSTANTS c_bin_width TYPE zcerp_if_ewm_rsrc_source=>ty_number VALUE '2.4'.
    CONSTANTS c_bin_depth TYPE zcerp_if_ewm_rsrc_source=>ty_number VALUE '1.6'.
    "! Bins without a place: that many in one row
    CONSTANTS c_per_row TYPE i VALUE 12.

    CONSTANTS:
      "! What a resource is doing - the values are those of an ObjectStatus
      "! and of the floor plan
      BEGIN OF cs_state,
        working TYPE string VALUE `Success`,
        idle    TYPE string VALUE `Warning`,
        waiting TYPE string VALUE `Information`,
        off     TYPE string VALUE `None`,
      END OF cs_state.

    TYPES:
      BEGIN OF ty_s_place,
        bin          TYPE string,
        storage_type TYPE string,
        " the top left corner
        x            TYPE zcerp_if_ewm_rsrc_source=>ty_number,
        y            TYPE zcerp_if_ewm_rsrc_source=>ty_number,
        " abap_false: laid out here, the system knows no place
        has_position TYPE abap_bool,
      END OF ty_s_place.
    TYPES ty_t_place TYPE STANDARD TABLE OF ty_s_place WITH EMPTY KEY.

    " a box, an outline and a dot of the plan - the components of
    " z2ui5_cl_cci_floor_plan=>ty_s_item, ty_s_area and ty_s_marker this
    " plan fills, under their names
    TYPES:
      BEGIN OF ty_s_item,
        key    TYPE string,
        x      TYPE zcerp_if_ewm_rsrc_source=>ty_number,
        y      TYPE zcerp_if_ewm_rsrc_source=>ty_number,
        width  TYPE zcerp_if_ewm_rsrc_source=>ty_number,
        height TYPE zcerp_if_ewm_rsrc_source=>ty_number,
        fill   TYPE zcerp_if_ewm_rsrc_source=>ty_number,
        state  TYPE string,
        title  TYPE string,
        text   TYPE string,
        info   TYPE string,
      END OF ty_s_item,
      BEGIN OF ty_s_area,
        key    TYPE string,
        x      TYPE zcerp_if_ewm_rsrc_source=>ty_number,
        y      TYPE zcerp_if_ewm_rsrc_source=>ty_number,
        width  TYPE zcerp_if_ewm_rsrc_source=>ty_number,
        height TYPE zcerp_if_ewm_rsrc_source=>ty_number,
        title  TYPE string,
      END OF ty_s_area,
      BEGIN OF ty_s_marker,
        key   TYPE string,
        at    TYPE string,
        state TYPE string,
        text  TYPE string,
        title TYPE string,
      END OF ty_s_marker.
    TYPES ty_t_item TYPE STANDARD TABLE OF ty_s_item WITH EMPTY KEY.
    TYPES ty_t_area TYPE STANDARD TABLE OF ty_s_area WITH EMPTY KEY.
    TYPES ty_t_marker TYPE STANDARD TABLE OF ty_s_marker WITH EMPTY KEY.

    TYPES:
      BEGIN OF ty_s_rank,
        resource TYPE string,
        user     TYPE string,
        distance TYPE zcerp_if_ewm_rsrc_source=>ty_number,
      END OF ty_s_rank.
    TYPES ty_t_rank TYPE STANDARD TABLE OF ty_s_rank WITH EMPTY KEY.

    "! The state of a resource: off - nobody is logged on; idle - logged on,
    "! but no confirmed task for c_idle_minutes; working - logged on with a
    "! warehouse order; waiting - logged on without one
    CLASS-METHODS state_of
      IMPORTING
        resource      TYPE zcerp_if_ewm_rsrc_source=>ty_s_resource
      RETURNING
        VALUE(result) TYPE string.

    "! The state in words
    CLASS-METHODS state_text
      IMPORTING
        state         TYPE string
      RETURNING
        VALUE(result) TYPE string.

    "! Where each bin is drawn: at its place, or laid out below the others
    CLASS-METHODS places_of
      IMPORTING
        bins          TYPE zcerp_if_ewm_rsrc_source=>ty_t_bin
      RETURNING
        VALUE(result) TYPE ty_t_place.

    "! A box per bin; a bin with resources on it names them and takes the
    "! colour of the first one
    CLASS-METHODS items_of
      IMPORTING
        places        TYPE ty_t_place
        resources     TYPE zcerp_if_ewm_rsrc_source=>ty_t_resource
      RETURNING
        VALUE(result) TYPE ty_t_item.

    "! An outline around the bins of each storage type
    CLASS-METHODS areas_of
      IMPORTING
        places        TYPE ty_t_place
      RETURNING
        VALUE(result) TYPE ty_t_area.

    "! A marker per resource at its last bin - none for a resource without
    "! one, or whose bin is not in the plan
    CLASS-METHODS markers_of
      IMPORTING
        places        TYPE ty_t_place
        resources     TYPE zcerp_if_ewm_rsrc_source=>ty_t_resource
      RETURNING
        VALUE(result) TYPE ty_t_marker.

    "! The resources somebody is logged on to, by their way to a bin,
    "! nearest first - a resource without a way is left out
    CLASS-METHODS rank
      IMPORTING
        items         TYPE ty_t_item
        areas         TYPE ty_t_area
        resources     TYPE zcerp_if_ewm_rsrc_source=>ty_t_resource
        bin           TYPE string
      RETURNING
        VALUE(result) TYPE ty_t_rank.

    "! The way of a resource from its last bin to a bin
    CLASS-METHODS route_of
      IMPORTING
        items         TYPE ty_t_item
        areas         TYPE ty_t_area
        from          TYPE string
        to            TYPE string
      RETURNING
        VALUE(result) TYPE z2ui5_cl_cci_floor_route=>ty_s_route.

  PROTECTED SECTION.
  PRIVATE SECTION.
ENDCLASS.


CLASS zcerp_cl_ewm_rsrc_plan IMPLEMENTATION.

  METHOD state_of.

    IF resource-user IS INITIAL.
      result = cs_state-off.
    ELSEIF resource-last_bin IS INITIAL OR resource-last_minutes >= c_idle_minutes.
      result = cs_state-idle.
    ELSEIF resource-orders IS NOT INITIAL.
      result = cs_state-working.
    ELSE.
      result = cs_state-waiting.
    ENDIF.

  ENDMETHOD.

  METHOD state_text.

    CASE state.
      WHEN cs_state-working.
        result = `Working`.
      WHEN cs_state-idle.
        result = `Idle`.
      WHEN cs_state-waiting.
        result = `without an order`.
      WHEN OTHERS.
        result = `not logged on`.
    ENDCASE.

  ENDMETHOD.

  METHOD places_of.

    DATA lt_box TYPE z2ui5_cl_cci_floor_layout=>ty_t_box.

    " the bins with a place first - their centre is given; the others below
    " them, a block of rows per storage type (z2ui5_cl_cci_floor_layout)
    DATA(lt_bin) = bins.
    SORT lt_bin BY has_position DESCENDING storage_type ASCENDING bin ASCENDING.
    LOOP AT lt_bin INTO DATA(ls_bin).
      INSERT VALUE #( key    = ls_bin-bin
                      group  = ls_bin-storage_type
                      x      = COND #( WHEN ls_bin-has_position = abap_true THEN ls_bin-x - c_bin_width / 2 )
                      y      = COND #( WHEN ls_bin-has_position = abap_true THEN ls_bin-y - c_bin_depth / 2 )
                      width  = c_bin_width
                      height = c_bin_depth
                      placed = ls_bin-has_position ) INTO TABLE lt_box.
    ENDLOOP.

    LOOP AT z2ui5_cl_cci_floor_layout=>flow( boxes   = lt_box
                                             per_row = c_per_row
                                             start   = VALUE #( x = 2 y = 2 ) ) INTO DATA(ls_box).
      INSERT VALUE #( bin          = ls_box-key
                      storage_type = ls_box-group
                      x            = ls_box-x
                      y            = ls_box-y
                      has_position = ls_box-placed ) INTO TABLE result.
    ENDLOOP.

  ENDMETHOD.

  METHOD items_of.

    LOOP AT places INTO DATA(ls_place).
      DATA(ls_item) = VALUE ty_s_item( key    = ls_place-bin
                                                                x      = ls_place-x
                                                                y      = ls_place-y
                                                                width  = c_bin_width
                                                                height = c_bin_depth
                                                                title  = ls_place-bin
                                                                info   = COND #( WHEN ls_place-has_position = abap_false
                                                                                 THEN `without bin coordinates` ) ).
      LOOP AT resources INTO DATA(ls_resource) WHERE last_bin = ls_place-bin.
        ls_item-text = COND #( WHEN ls_item-text IS INITIAL THEN ls_resource-resource
                               ELSE |{ ls_item-text }, { ls_resource-resource }| ).
        IF ls_item-state IS INITIAL.
          DATA(lv_state) = state_of( ls_resource ).
          ls_item-state = COND #( WHEN lv_state = cs_state-off THEN ``
                                  ELSE lv_state ).
          ls_item-fill  = 1.
        ENDIF.
      ENDLOOP.
      INSERT ls_item INTO TABLE result.
    ENDLOOP.

  ENDMETHOD.

  METHOD areas_of.

    DATA lt_box TYPE z2ui5_cl_cci_floor_layout=>ty_t_box.

    LOOP AT places INTO DATA(ls_place).
      INSERT VALUE #( key    = ls_place-bin
                      group  = ls_place-storage_type
                      x      = ls_place-x
                      y      = ls_place-y
                      width  = c_bin_width
                      height = c_bin_depth
                      placed = abap_true ) INTO TABLE lt_box.
    ENDLOOP.

    " one outline per storage type, keyed by it
    LOOP AT z2ui5_cl_cci_floor_layout=>areas( lt_box ) INTO DATA(ls_area).
      INSERT VALUE #( key    = ls_area-key
                      title  = |Storage type { ls_area-key }|
                      x      = ls_area-x
                      y      = ls_area-y
                      width  = ls_area-width
                      height = ls_area-height ) INTO TABLE result.
    ENDLOOP.

  ENDMETHOD.

  METHOD markers_of.

    LOOP AT resources INTO DATA(ls_resource) WHERE last_bin IS NOT INITIAL.
      IF NOT line_exists( places[ bin = ls_resource-last_bin ] ).
        CONTINUE.
      ENDIF.
      DATA(lv_state) = state_of( ls_resource ).
      DATA(lv_length) = strlen( ls_resource-resource ).
      INSERT VALUE #( key   = ls_resource-resource
                      at    = ls_resource-last_bin
                      state = COND #( WHEN lv_state = cs_state-off THEN ``
                                      ELSE lv_state )
                      " the last two characters inside the dot: 01 of FS01
                      text  = COND #( WHEN lv_length > 2 THEN substring( val = ls_resource-resource
                                                                         off = lv_length - 2 )
                                      ELSE ls_resource-resource )
                      title = COND #( WHEN ls_resource-user IS INITIAL THEN ls_resource-resource
                                      ELSE |{ ls_resource-resource } ({ ls_resource-user })| ) ) INTO TABLE result.
    ENDLOOP.

  ENDMETHOD.

  METHOD rank.

    IF bin IS INITIAL OR NOT line_exists( items[ key = bin ] ).
      RETURN.
    ENDIF.

    LOOP AT resources INTO DATA(ls_resource) WHERE user IS NOT INITIAL AND last_bin IS NOT INITIAL.
      IF NOT line_exists( items[ key = ls_resource-last_bin ] ).
        CONTINUE.
      ENDIF.
      DATA(ls_route) = route_of( items = items
                                 areas = areas
                                 from  = ls_resource-last_bin
                                 to    = bin ).
      IF ls_route-found = abap_false.
        CONTINUE.
      ENDIF.
      INSERT VALUE #( resource = ls_resource-resource
                      user     = ls_resource-user
                      distance = ls_route-distance ) INTO TABLE result.
    ENDLOOP.

    SORT result BY distance ASCENDING resource ASCENDING.

  ENDMETHOD.

  METHOD route_of.

    IF from = to.
      result = VALUE #( found = abap_true ).
      RETURN.
    ENDIF.

    " cell = 1: a forklift needs about a metre - the gap between two bins of
    " a rack is no way
    result = z2ui5_cl_cci_floor_route=>shortest( items = CORRESPONDING #( items )
                                                 areas = CORRESPONDING #( areas )
                                                 from  = from
                                                 to    = to
                                                 cell  = 1 ).

  ENDMETHOD.

ENDCLASS.
