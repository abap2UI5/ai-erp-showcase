"! The host of EWM: the twenty-two processes of the mobile EWM solution, the
"! resource and the lookup that ask EWM through business-api, the settings
"! of the setup tables (zcerp_cl_ewm_mob_settings). It keeps no state.
"!
"! Who may work with a process is checked as the setup says
"! (zcerp_cl_ewm_mob_settings->is_allowed; for the whole menu at once
"! z2ui5_if_mob_allowed, which reads the setup once). The postings are written to the
"! application log object c_log_object, one subobject per process id
"! (WT_CONFIRM, GOODS_RECEIPT, MOVE_HU, REPACK, STOCK_INFO, PI_COUNT,
"! GI_COST_CENTER, GI_ORDER, GI_SCRAP, GI_PRODUCTION, SHIP_START, SHIP_LOAD,
"! SHIP_LASH, SHIP_FINISH, WT_CREATE, PICK_HU, PI_ZERO, PI_LOW, STOCK_CHANGE,
"! FORKLIFT_CHECK, HU_FAULT, HU_CLEAR) - object and
"! subobjects have to be created in the system (SLG0).
"!
"! What reaches a device without a refresh (z2ui5_if_mob_inbox): first
"! the messages of today the operations left for the resource or for every
"! device (zcerp_cl_ewm_ops_app, table zcerp_ewm_msg) - urgent, and marked
"! read once fetched; then the work waiting in the queue of the resource:
"! every warehouse order of the queue that is open and assigned to no
"! resource, the oldest first - one whose latest start date has passed is
"! urgent.
"!
"! With <em>source=demo</em> the app has switched business-api to its mock
"! (zcerp_cl_99_app_source) before it asks the host. The processes, the
"! resource and the lookup are the same - only what they reach is the
"! sample warehouse of business-api (zabaputil_cl_bus_mock) instead of a
"! system, the settings are those the mock of the setup tables starts with.
"! The host proposes the warehouse number of the user (parameter /SCWM/LGN,
"! in the mock the sample warehouse); the label and the hints of the mock say
"! what there is to scan.
CLASS zcerp_cl_ewm_mob_host DEFINITION
  PUBLIC
  FINAL
  CREATE PUBLIC.

  PUBLIC SECTION.

    INTERFACES z2ui5_if_mob_host.
    INTERFACES z2ui5_if_mob_inbox.
    INTERFACES z2ui5_if_mob_allowed.

    "! the object of the application log the postings are written to
    CONSTANTS c_log_object TYPE string VALUE `ZCERP_EWM_MOB`.

  PROTECTED SECTION.
  PRIVATE SECTION.

ENDCLASS.


CLASS zcerp_cl_ewm_mob_host IMPLEMENTATION.

  METHOD z2ui5_if_mob_host~get_processes.

    " a process of one's own comes through the customer exit
    " (z2ui5_if_mob_exit->processes)
    result = VALUE #( ( NEW zcerp_cl_ewm_mob_wt_confirm( ) )
                      ( NEW zcerp_cl_ewm_mob_gr( io_settings = z2ui5_if_mob_host~get_settings( ) ) )
                      ( NEW z2ui5_cl_mob_ewm_hu_move( NEW zcerp_cl_ewm_mob_sdk_backend( z2ui5_if_mob_host~get_settings( ) ) ) )
                      ( NEW zcerp_cl_ewm_mob_repack( ) )
                      ( NEW z2ui5_cl_mob_ewm_stock_info( NEW zcerp_cl_ewm_mob_sdk_backend( ) ) )
                      ( NEW zcerp_cl_ewm_mob_pi_count( ) )
                      ( NEW zcerp_cl_ewm_mob_gi( iv_id       = zcerp_cl_ewm_mob_gi=>c_id-cost_center
                                                 io_settings = z2ui5_if_mob_host~get_settings( ) ) )
                      ( NEW zcerp_cl_ewm_mob_gi( iv_id       = zcerp_cl_ewm_mob_gi=>c_id-order
                                                 io_settings = z2ui5_if_mob_host~get_settings( ) ) )
                      ( NEW zcerp_cl_ewm_mob_gi( iv_id       = zcerp_cl_ewm_mob_gi=>c_id-scrap
                                                 io_settings = z2ui5_if_mob_host~get_settings( ) ) )
                      ( NEW zcerp_cl_ewm_mob_gi( iv_id       = zcerp_cl_ewm_mob_gi=>c_id-production
                                                 io_settings = z2ui5_if_mob_host~get_settings( ) ) )
                      ( NEW zcerp_cl_ewm_mob_shs( ) )
                      ( NEW zcerp_cl_ewm_mob_load( ) )
                      ( NEW zcerp_cl_ewm_mob_lash( io_settings = z2ui5_if_mob_host~get_settings( ) ) )
                      ( NEW zcerp_cl_ewm_mob_she( ) )
                      ( NEW zcerp_cl_ewm_mob_wtc( io_settings = z2ui5_if_mob_host~get_settings( ) ) )
                      ( NEW zcerp_cl_ewm_mob_phu( io_settings = z2ui5_if_mob_host~get_settings( ) ) )
                      ( NEW zcerp_cl_ewm_mob_low( iv_id       = zcerp_cl_ewm_mob_low=>c_id-zero
                                                  io_settings = z2ui5_if_mob_host~get_settings( ) ) )
                      ( NEW zcerp_cl_ewm_mob_low( iv_id       = zcerp_cl_ewm_mob_low=>c_id-low
                                                  io_settings = z2ui5_if_mob_host~get_settings( ) ) )
                      ( NEW zcerp_cl_ewm_mob_chg( io_settings = z2ui5_if_mob_host~get_settings( ) ) )
                      ( NEW zcerp_cl_ewm_mob_chk( ) )
                      ( NEW zcerp_cl_ewm_mob_err( iv_id       = zcerp_cl_ewm_mob_err=>c_id-fault
                                                  io_settings = z2ui5_if_mob_host~get_settings( ) ) )
                      ( NEW zcerp_cl_ewm_mob_err( iv_id       = zcerp_cl_ewm_mob_err=>c_id-clear
                                                  io_settings = z2ui5_if_mob_host~get_settings( ) ) ) ).

  ENDMETHOD.

  METHOD z2ui5_if_mob_host~get_resource.

    result = NEW zcerp_cl_ewm_mob_resource( ).

  ENDMETHOD.

  METHOD z2ui5_if_mob_host~get_lookup.

    result = NEW zcerp_cl_ewm_mob_lookup_bus( ).

  ENDMETHOD.

  METHOD z2ui5_if_mob_host~get_label.

    result = zabaputil_cl_bus_mock=>sample_label( `EWM` ).

  ENDMETHOD.

  METHOD z2ui5_if_mob_host~get_warehouse.

    result = zcerp_cl_99_app_source=>user_parameter( `/SCWM/LGN` ).

  ENDMETHOD.

  METHOD z2ui5_if_mob_host~get_hints.

    " what the test data hold, and how the processes take it
    result = zabaputil_cl_bus_mock=>sample_hints( `EWM` ).
    IF result IS INITIAL.
      RETURN.
    ENDIF.
    INSERT LINES OF VALUE string_table(
        ( `Devices: name this device SCANNER-01 (proposes FORK1) or VOICE-01 (proposes HAND1, says every step aloud and takes a spoken quantity)` )
        ( `Quantities are typed. A process says what it expects next.` )
        ( `Goods issue and scrapping: cost center or order as typed, e.g. 4711` )
        ( `Goods receipt: a new pallet label such as 900001, then a bin such as 01-09-01` )
        ( `Load securing: material as typed, e.g. LS-STRAP, LS-EDGE, LS-PALLET` )
        ( `Create warehouse task: a handling unit (01-01-02, 800002) or loose stock (01-01-04, P-200) to another bin, e.g. 02-01-03` )
        ( `Pick handling unit: * for a new number` )
        ( `Zero and low stock check, change stock type (F2, Q4, B6): e.g. 01-01-03, 01-01-04` )
        ( `Faulty handling unit: reasons DAMG, LABL, WGHT, MIXD, QUAL` ) ) INTO TABLE result.

  ENDMETHOD.

  METHOD z2ui5_if_mob_host~get_settings.

    result = NEW zcerp_cl_ewm_mob_settings( ).

  ENDMETHOD.

  METHOD z2ui5_if_mob_host~is_allowed.

    result = NEW zcerp_cl_ewm_mob_settings( )->is_allowed( iv_process ).

  ENDMETHOD.

  METHOD z2ui5_if_mob_allowed~get_allowed.

    " the menu asks for every process at once: the setup is read once
    result = NEW zcerp_cl_ewm_mob_settings( )->allowed( it_process ).

  ENDMETHOD.

  METHOD z2ui5_if_mob_inbox~read.

    DATA ls_resource TYPE z2ui5_if_mob_resource=>ty_s_resource.
    DATA lv_is_error TYPE abap_bool.
    DATA lt_who      TYPE zabaputil_if_bus_ewm_who=>ty_t_who.
    DATA lv_now      TYPE p LENGTH 15 DECIMALS 0.

    CLEAR result.
    IF iv_warehouse IS INITIAL OR iv_resource IS INITIAL.
      RETURN.
    ENDIF.

    " what the control station said
    CAST zcerp_if_ewm_ops_source( NEW zcerp_cl_ewm_ops_source_live( ) )->messages_fetch(
      EXPORTING warehouse = to_upper( iv_warehouse )
                resource  = to_upper( iv_resource )
      IMPORTING result    = DATA(lt_message) ).
    LOOP AT lt_message INTO DATA(ls_message).
      INSERT VALUE #( id     = |MSG-{ ls_message-id }|
                      urgent = abap_true
                      text   = |Control station: { ls_message-text }| ) INTO TABLE result.
    ENDLOOP.

    z2ui5_if_mob_host~get_resource( )->read( EXPORTING iv_warehouse = iv_warehouse
                                                         iv_resource  = iv_resource
                                               IMPORTING es_resource  = ls_resource
                                                         ev_is_error  = lv_is_error ).
    IF lv_is_error = abap_true OR ls_resource-queue IS INITIAL.
      RETURN.
    ENDIF.

    zabaputil_cl_bus_factory=>ewm_who( )->read_list(
      EXPORTING it_lgnum    = VALUE zabaputil_cl_util_util_context=>ty_t_range( ( sign = `I` option = `EQ` low = to_upper( iv_warehouse ) ) )
                it_queue    = VALUE zabaputil_cl_util_util_context=>ty_t_range( ( sign = `I` option = `EQ` low = ls_resource-queue ) )
      IMPORTING et_data     = lt_who
                ev_is_error = lv_is_error ).
    IF lv_is_error = abap_true.
      RETURN.
    ENDIF.

    " open and nobody's - an order in process belongs to its resource
    DELETE lt_who WHERE status IS NOT INITIAL OR rsrc IS NOT INITIAL.
    SORT lt_who BY created_at who.

    GET TIME STAMP FIELD lv_now.
    LOOP AT lt_who INTO DATA(ls_who).
      DATA(lv_order) = zabaputil_cl_util_util_context=>conv_alpha_out( ls_who-who ).
      DATA(lv_urgent) = xsdbool( ls_who-lsd IS NOT INITIAL AND ls_who-lsd < lv_now ).
      INSERT VALUE #( id     = |WHO-{ lv_order }|
                      urgent = lv_urgent
                      text   = COND #( WHEN lv_urgent = abap_true
                                       THEN |Urgent: warehouse order { lv_order } is waiting in queue { ls_resource-queue }|
                                       ELSE |New work: warehouse order { lv_order } is waiting in queue { ls_resource-queue }| ) )
             INTO TABLE result.
    ENDLOOP.

    " the urgent ones first - the messages, then the oldest work
    SORT result STABLE BY urgent DESCENDING.

  ENDMETHOD.

  METHOD z2ui5_if_mob_host~get_log_object.

    result = c_log_object.

  ENDMETHOD.

ENDCLASS.
