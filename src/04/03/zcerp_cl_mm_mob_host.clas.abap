"! <p class="shorttext synchronized" lang="en">Scanner app - the host of MM</p>
"!
"! The host of the scanner app for the module MM (found by
"! zcerp_cl_99_mob_hosts by its name): the process "Transfer to storage
"! location" of mobile-sdk (z2ui5_cl_mob_mm_transfer) on the inventory
"! management of the system (zcerp_cl_mm_mob_backend), no resource, a
"! lookup that knows the materials and no settings of its own - the
"! process runs with its default profile and the scan engine reads GS1 and
"! plain values; a GTIN is not resolved. Inventory needs no warehouse: the
"! plant and the storage location the goods are taken from are the user
"! parameters WRK and LAG of the user (zcerp_cl_mm_mob_backend). Every user
"! may start the process - the goods movement checks the authorization.
"! The postings are written to the application log (c_log_object). It
"! keeps no state.
"!
"! With <em>source=demo</em> the app has switched business-api to its mock
"! (zcerp_cl_99_app_source) before it asks the host: the label and the
"! hints of the mock, and what there is to scan, then come with it.
CLASS zcerp_cl_mm_mob_host DEFINITION
  PUBLIC
  FINAL
  CREATE PUBLIC.

  PUBLIC SECTION.
    INTERFACES z2ui5_if_mob_host.
    INTERFACES z2ui5_if_mob_lookup.
    INTERFACES z2ui5_if_mob_settings.

    "! The object of the application log the postings are written to
    CONSTANTS c_log_object TYPE string VALUE `ZCERP_MM_MOB`.

    "! @parameter io_backend | the stock and the postings - not supplied:
    "!                         those of the system (zcerp_cl_mm_mob_backend)
    METHODS constructor
      IMPORTING
        io_backend TYPE REF TO zcerp_cl_mm_mob_backend OPTIONAL.

  PROTECTED SECTION.
  PRIVATE SECTION.
    DATA mo_backend TYPE REF TO zcerp_cl_mm_mob_backend.

ENDCLASS.


CLASS zcerp_cl_mm_mob_host IMPLEMENTATION.

  METHOD constructor.

    mo_backend = io_backend.
    IF mo_backend IS NOT BOUND.
      mo_backend = NEW zcerp_cl_mm_mob_backend( ).
    ENDIF.

  ENDMETHOD.

  METHOD z2ui5_if_mob_host~get_processes.

    result = VALUE #( ( NEW z2ui5_cl_mob_mm_transfer( mo_backend ) ) ).

  ENDMETHOD.

  METHOD z2ui5_if_mob_host~get_resource.

    " inventory management works without resources
    CLEAR result.

  ENDMETHOD.

  METHOD z2ui5_if_mob_host~get_lookup.

    result = me.

  ENDMETHOD.

  METHOD z2ui5_if_mob_host~get_label.

    result = zabaputil_cl_bus_mock=>sample_label( `MM` ).

  ENDMETHOD.

  METHOD z2ui5_if_mob_host~get_warehouse.

    " inventory management asks for no warehouse number
    CLEAR result.

  ENDMETHOD.

  METHOD z2ui5_if_mob_host~get_hints.

    DATA ls_setup TYPE z2ui5_if_mob_mm_backend=>ty_s_setup.
    DATA ls_stock TYPE z2ui5_if_mob_mm_backend=>ty_s_stock.

    result = zabaputil_cl_bus_mock=>sample_hints( `MM` ).

    " what the sample stock holds, and how the process takes it - on the
    " sample data only: a system has no start value
    DATA(lv_material) = zcerp_cl_99_app_source=>sample_start( `IM_MATERIAL` ).
    IF lv_material IS INITIAL.
      RETURN.
    ENDIF.
    TRY.
        ls_setup = mo_backend->z2ui5_if_mob_mm_backend~setup_read( ).
        ls_stock = mo_backend->z2ui5_if_mob_mm_backend~stock_read( lv_material ).
      CATCH z2ui5_cx_mob_error.
        RETURN.
    ENDTRY.
    INSERT |Plant { ls_setup-plant }: the goods are taken from storage location { ls_setup-source_sloc } (user parameters WRK and LAG)| INTO TABLE result.
    INSERT |Scan the receiving storage location - another one of plant { ls_setup-plant }, such as 0002 -, then a material and its quantity per item; F4 posts all items| INTO TABLE result.
    IF ls_stock-product IS NOT INITIAL.
      INSERT |Material { ls_stock-product } { ls_stock-product_text }: { ls_stock-quantity } { ls_stock-unit } in { ls_setup-source_sloc }; V-500 as well - C-200 is managed in batches and refused| INTO TABLE result.
    ENDIF.

  ENDMETHOD.

  METHOD z2ui5_if_mob_host~get_settings.

    result = me.

  ENDMETHOD.

  METHOD z2ui5_if_mob_host~is_allowed.

    " the goods movement checks the authorization when it posts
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

    " the materials only - a storage location and a quantity are taken on
    " trust by the scan engine and checked by the process
    IF NOT line_exists( it_kind[ table_line = z2ui5_if_mob_types=>c_kind-product ] ).
      RETURN.
    ENDIF.
    LOOP AT mo_backend->find_products( it_value ) INTO DATA(lv_value).
      INSERT VALUE #( value = lv_value
                      kind  = z2ui5_if_mob_types=>c_kind-product ) INTO TABLE result.
    ENDLOOP.

  ENDMETHOD.

  METHOD z2ui5_if_mob_lookup~resolve_gtin.

    " a GTIN is not resolved: the material is scanned by its number
    CLEAR result.

  ENDMETHOD.

  METHOD z2ui5_if_mob_lookup~resolve_gtin_unit.

    CLEAR result.

  ENDMETHOD.

ENDCLASS.
