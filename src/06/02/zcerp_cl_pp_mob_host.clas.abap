"! <p class="shorttext synchronized" lang="en">Scanner app - the host of PP</p>
"!
"! The host of the scanner app for the module PP (found by
"! zcerp_cl_99_mob_hosts by its name): the process "Confirm handling unit
"! to order" of mobile-sdk (z2ui5_cl_mob_pp_hu_confirm) on the production
"! orders of the system (zcerp_cl_pp_mob_backend), no resource, a lookup
"! that knows the handling units and no settings of its own - the process
"! runs with its default profile and the scan engine reads GS1 and plain
"! values. Production needs no warehouse: the order of the handling unit
"! says where. Every user may start the process - the confirmation checks
"! the authorization. The postings are written to the application log
"! (c_log_object). It keeps no state.
"!
"! With <em>source=demo</em> the app has switched business-api to its mock
"! (zcerp_cl_99_app_source) before it asks the host: the label and the
"! hints of the mock, and what there is to scan, then come with it.
CLASS zcerp_cl_pp_mob_host DEFINITION
  PUBLIC
  FINAL
  CREATE PUBLIC.

  PUBLIC SECTION.
    INTERFACES z2ui5_if_mob_host.
    INTERFACES z2ui5_if_mob_lookup.
    INTERFACES z2ui5_if_mob_settings.

    "! The object of the application log the postings are written to
    CONSTANTS c_log_object TYPE string VALUE `ZCERP_PP_MOB`.

    "! @parameter io_backend | the handling units and orders - not supplied:
    "!                         those of the system (zcerp_cl_pp_mob_backend)
    METHODS constructor
      IMPORTING
        io_backend TYPE REF TO zcerp_cl_pp_mob_backend OPTIONAL.

  PROTECTED SECTION.
  PRIVATE SECTION.
    DATA mo_backend TYPE REF TO zcerp_cl_pp_mob_backend.

ENDCLASS.


CLASS zcerp_cl_pp_mob_host IMPLEMENTATION.

  METHOD constructor.

    mo_backend = io_backend.
    IF mo_backend IS NOT BOUND.
      mo_backend = NEW zcerp_cl_pp_mob_backend( ).
    ENDIF.

  ENDMETHOD.

  METHOD z2ui5_if_mob_host~get_processes.

    result = VALUE #( ( NEW z2ui5_cl_mob_pp_hu_confirm( mo_backend ) ) ).

  ENDMETHOD.

  METHOD z2ui5_if_mob_host~get_resource.

    " production works without resources
    CLEAR result.

  ENDMETHOD.

  METHOD z2ui5_if_mob_host~get_lookup.

    result = me.

  ENDMETHOD.

  METHOD z2ui5_if_mob_host~get_label.

    result = zabaputil_cl_bus_mock=>sample_label( `PP` ).

  ENDMETHOD.

  METHOD z2ui5_if_mob_host~get_warehouse.

    " production asks for no warehouse number
    CLEAR result.

  ENDMETHOD.

  METHOD z2ui5_if_mob_host~get_hints.

    result = zabaputil_cl_bus_mock=>sample_hints( `PP` ).

    " what the sample orders hold, and how the process takes them - on the
    " sample data only: a system has no start value
    DATA(lv_order) = zcerp_cl_99_app_source=>sample_start( `PP_ORDER` ).
    IF lv_order IS INITIAL.
      RETURN.
    ENDIF.
    INSERT |Scan the outer handling unit packed for a released production order such as { lv_order }: its quantity is confirmed to the last operation, then received| INTO TABLE result.
    TRY.
        DATA(lt_hu) = mo_backend->find_order_hus( 5 ).
      CATCH z2ui5_cx_mob_error.
        CLEAR lt_hu.
    ENDTRY.
    IF lt_hu IS INITIAL.
      INSERT `The sample holds no handling unit packed for a production order yet` INTO TABLE result.
    ELSE.
      INSERT |Handling units of an order: { concat_lines_of( table = lt_hu sep = `, ` ) }| INTO TABLE result.
    ENDIF.
    INSERT `Refused: a handling unit of a delivery such as 112345678000000200 (no production order), an inner handling unit, one confirmed and received already` INTO TABLE result.

  ENDMETHOD.

  METHOD z2ui5_if_mob_host~get_settings.

    result = me.

  ENDMETHOD.

  METHOD z2ui5_if_mob_host~is_allowed.

    " the confirmation checks the authorization when it posts
    result = abap_true.

  ENDMETHOD.

  METHOD z2ui5_if_mob_host~get_log_object.

    result = c_log_object.

  ENDMETHOD.

  METHOD z2ui5_if_mob_settings~get_profile.

    " the default profile of the process
    CLEAR result.

  ENDMETHOD.

  METHOD z2ui5_if_mob_settings~get_scan_config.

    " GS1 and plain values
    CLEAR result.

  ENDMETHOD.

  METHOD z2ui5_if_mob_settings~get_parameter.

    CLEAR result.

  ENDMETHOD.

  METHOD z2ui5_if_mob_lookup~identify.

    " the handling units only - the process asks for nothing else
    IF NOT line_exists( it_kind[ table_line = z2ui5_if_mob_types=>c_kind-hu ] ).
      RETURN.
    ENDIF.
    LOOP AT mo_backend->find_hus( it_value ) INTO DATA(lv_value).
      INSERT VALUE #( value = lv_value
                      kind  = z2ui5_if_mob_types=>c_kind-hu ) INTO TABLE result.
    ENDLOOP.

  ENDMETHOD.

  METHOD z2ui5_if_mob_lookup~resolve_gtin.

    " the process scans no product
    CLEAR result.

  ENDMETHOD.

  METHOD z2ui5_if_mob_lookup~resolve_gtin_unit.

    CLEAR result.

  ENDMETHOD.

ENDCLASS.
