" The host of EWM on a system and on the sample data. The sample data are
" the mock of business-api: the host, its processes, its resource and its
" lookup are the ones of a system.

CLASS ltcl_host DEFINITION FINAL FOR TESTING
  DURATION SHORT
  RISK LEVEL HARMLESS.

  PRIVATE SECTION.

    METHODS setup.

    METHODS sample_host_says_what_it_is FOR TESTING.
    METHODS default_host_uses_sample FOR TESTING.
    METHODS ten_processes_in_the_menu FOR TESTING.
    METHODS lookup_knows_the_warehouse FOR TESTING RAISING z2ui5_cx_mob_error.
    METHODS a_posting_stays_posted FOR TESTING RAISING z2ui5_cx_mob_error.
    METHODS a_new_session_starts_anew FOR TESTING.
    METHODS inbox_names_waiting_work FOR TESTING.
    METHODS inbox_without_resource FOR TESTING.
    METHODS allowed_as_one_by_one FOR TESTING.

ENDCLASS.


CLASS ltcl_host IMPLEMENTATION.

  METHOD setup.

    " what the app does in every roundtrip of a session started with
    " source=demo, and once when it starts
    zabaputil_cl_bus_mock=>reset( ).

  ENDMETHOD.

  METHOD sample_host_says_what_it_is.

    " the host of the module, whatever the source
    DATA(li_host) = zcerp_cl_99_mob_hosts=>get( ).
    DATA lo_host TYPE REF TO zcerp_cl_ewm_mob_host.

    cl_abap_unit_assert=>assert_bound( li_host ).
    lo_host ?= li_host.
    cl_abap_unit_assert=>assert_bound( lo_host ).
    cl_abap_unit_assert=>assert_equals( exp = `ZCERP_CL_EWM_MOB_HOST`
                                        act = zcerp_cl_99_mob_hosts=>class_of( ` ewm ` ) ).

    cl_abap_unit_assert=>assert_not_initial( li_host->get_label( ) ).
    cl_abap_unit_assert=>assert_equals( exp = `W100`
                                        act = li_host->get_warehouse( ) ).
    cl_abap_unit_assert=>assert_not_initial( li_host->get_hints( ) ).

    " the settings the mock starts with: every process allowed; the postings
    " are logged as on a system
    cl_abap_unit_assert=>assert_true( li_host->is_allowed( `MOVE_HU` ) ).
    cl_abap_unit_assert=>assert_equals( exp = zcerp_cl_ewm_mob_host=>c_log_object
                                        act = li_host->get_log_object( ) ).
    cl_abap_unit_assert=>assert_equals(
        exp = zcerp_cl_ewm_mob_settings=>cs_sample-process_type
        act = li_host->get_settings( )->get_parameter( iv_warehouse = li_host->get_warehouse( )
                                                       iv_process   = `MOVE_HU`
                                                       iv_name      = z2ui5_if_mob_settings=>c_parameter-process_type ) ).

  ENDMETHOD.

  METHOD default_host_uses_sample.


    DATA(li_host) = zcerp_cl_99_mob_hosts=>get( ).

    cl_abap_unit_assert=>assert_bound( li_host ).
    cl_abap_unit_assert=>assert_not_initial( li_host->get_label( ) ).
    cl_abap_unit_assert=>assert_not_initial( li_host->get_warehouse( ) ).
    cl_abap_unit_assert=>assert_not_initial( li_host->get_hints( ) ).
    " the twenty-two processes all the same, on the setup tables
    cl_abap_unit_assert=>assert_equals( exp = 22
                                        act = lines( li_host->get_processes( ) ) ).
    cl_abap_unit_assert=>assert_equals( exp = zcerp_cl_ewm_mob_host=>c_log_object
                                        act = li_host->get_log_object( ) ).
    cl_abap_unit_assert=>assert_bound( li_host->get_resource( ) ).
    cl_abap_unit_assert=>assert_bound( li_host->get_lookup( ) ).

    " a module without a host gets the one that says so
    li_host = zcerp_cl_99_mob_hosts=>get( `XX` ).
    cl_abap_unit_assert=>assert_bound( li_host ).
    cl_abap_unit_assert=>assert_not_initial( li_host->get_label( ) ).

  ENDMETHOD.

  METHOD ten_processes_in_the_menu.

    DATA(li_host) = zcerp_cl_99_mob_hosts=>get( ).

    DATA(lo_registry) = NEW z2ui5_cl_mob_registry( li_host->get_processes( ) ).
    DATA(lt_info) = lo_registry->get_list( ).

    cl_abap_unit_assert=>assert_equals( exp = 22
                                        act = lines( lt_info ) ).
    cl_abap_unit_assert=>assert_initial( lo_registry->get_messages( ) ).
    " every process of src/01/02/02 is there, on its own backend
    LOOP AT VALUE string_table( ( `WT_CONFIRM` ) ( `GOODS_RECEIPT` ) ( `MOVE_HU` ) ( `REPACK` ) ( `STOCK_INFO` ) ( `PI_COUNT` )
                                ( `GI_COST_CENTER` ) ( `GI_ORDER` ) ( `GI_SCRAP` ) ( `GI_PRODUCTION` )
                                ( `SHIP_START` ) ( `SHIP_LOAD` ) ( `SHIP_LASH` ) ( `SHIP_FINISH` ) )
         INTO DATA(lv_id).
      cl_abap_unit_assert=>assert_true( xsdbool( line_exists( lt_info[ id = lv_id ] ) ) ).
    ENDLOOP.
    " the processes of the build plan EWM-10 to EWM-15
    LOOP AT VALUE string_table( ( `WT_CREATE` ) ( `PICK_HU` ) ( `PI_ZERO` ) ( `PI_LOW` ) ( `STOCK_CHANGE` )
                                ( `FORKLIFT_CHECK` ) ( `HU_FAULT` ) ( `HU_CLEAR` ) )
         INTO lv_id.
      cl_abap_unit_assert=>assert_true( xsdbool( line_exists( lt_info[ id = lv_id ] ) ) ).
    ENDLOOP.

  ENDMETHOD.

  METHOD lookup_knows_the_warehouse.

    DATA(li_host) = zcerp_cl_99_mob_hosts=>get( ).
    DATA(li_lookup) = li_host->get_lookup( ).

    DATA(lt_hit) = li_lookup->identify(
        iv_warehouse = li_host->get_warehouse( )
        it_value     = VALUE #( ( `gr-zone` ) ( `800001` ) ( `P-100` ) ( `nothing` ) )
        it_kind      = VALUE #( ( z2ui5_if_mob_types=>c_kind-bin )
                                ( z2ui5_if_mob_types=>c_kind-hu )
                                ( z2ui5_if_mob_types=>c_kind-product ) ) ).
    DATA(lv_product) = li_lookup->resolve_gtin( `04006381333931` ).

    " one hit per value that exists, with the value as it was scanned
    cl_abap_unit_assert=>assert_equals( exp = 3
                                        act = lines( lt_hit ) ).
    cl_abap_unit_assert=>assert_equals( exp = z2ui5_if_mob_types=>c_kind-bin
                                        act = lt_hit[ value = `gr-zone` ]-kind ).
    cl_abap_unit_assert=>assert_equals( exp = z2ui5_if_mob_types=>c_kind-hu
                                        act = lt_hit[ value = `800001` ]-kind ).
    cl_abap_unit_assert=>assert_equals( exp = `P-100`
                                        act = lv_product ).

    " what the hints tell the worker to scan is in the warehouse
    lt_hit = li_lookup->identify(
        iv_warehouse = li_host->get_warehouse( )
        it_value     = VALUE #( ( `01-01-01` ) ( `01-01-04` ) ( `02-01-01` ) ( `02-01-03` ) ( `GI-ZONE` ) )
        it_kind      = VALUE #( ( z2ui5_if_mob_types=>c_kind-bin ) ) ).
    cl_abap_unit_assert=>assert_equals( exp = 5
                                        act = lines( lt_hit ) ).
    lt_hit = li_lookup->identify(
        iv_warehouse = li_host->get_warehouse( )
        it_value     = VALUE #( ( `800001` ) ( `800002` ) ( `800003` ) ( `800004` ) ( `800005` ) ( `800006` ) )
        it_kind      = VALUE #( ( z2ui5_if_mob_types=>c_kind-hu ) ) ).
    cl_abap_unit_assert=>assert_equals( exp = 6
                                        act = lines( lt_hit ) ).
    lt_hit = li_lookup->identify(
        iv_warehouse = li_host->get_warehouse( )
        it_value     = VALUE #( ( `P-100` ) ( `P-200` ) ( `P-300` ) )
        it_kind      = VALUE #( ( z2ui5_if_mob_types=>c_kind-product ) ) ).
    cl_abap_unit_assert=>assert_equals( exp = 3
                                        act = lines( lt_hit ) ).

  ENDMETHOD.

  METHOD a_posting_stays_posted.

    " the host keeps nothing: what one roundtrip posts is in the sample data,
    " and the next roundtrip - a host, a resource, a backend created anew -
    " reads it
    DATA(li_host) = zcerp_cl_99_mob_hosts=>get( ).
    DATA(lv_warehouse) = li_host->get_warehouse( ).
    DATA ls_resource TYPE z2ui5_if_mob_resource=>ty_s_resource.

    li_host->get_resource( )->logon( iv_warehouse = lv_warehouse
                                     iv_resource  = `FORK1` ).
    NEW zcerp_cl_ewm_mob_sdk_backend( li_host->get_settings( ) )->z2ui5_if_mob_ewm_backend~hu_move(
      iv_warehouse = lv_warehouse
      iv_hu        = `800002`
      iv_bin       = `02-01-03`
      iv_attempt   = `ATTEMPT1` ).

    " the next roundtrip: the sample data stay in memory
    li_host = zcerp_cl_99_mob_hosts=>get( ).

    li_host->get_resource( )->read_by_user( EXPORTING iv_warehouse = lv_warehouse
                                            IMPORTING es_resource  = ls_resource ).
    cl_abap_unit_assert=>assert_equals( exp = `FORK1`
                                        act = ls_resource-resource ).
    cl_abap_unit_assert=>assert_true( ls_resource-is_mine ).

    DATA(lv_bin) = NEW zcerp_cl_ewm_mob_sdk_backend( )->z2ui5_if_mob_ewm_backend~hu_read( iv_warehouse = lv_warehouse
                                                                                        iv_hu        = `800002` )-bin.
    cl_abap_unit_assert=>assert_equals( exp = `02-01-03`
                                        act = lv_bin ).

  ENDMETHOD.

  METHOD inbox_names_waiting_work.

    DATA lt_sent TYPE STANDARD TABLE OF zcerp_ewm_msg WITH EMPTY KEY.

    " FORK1 works the queue PUTAWAY: its warehouse order 2000001 is open
    " and assigned to nobody
    DATA(li_inbox) = CAST z2ui5_if_mob_inbox( zcerp_cl_99_mob_hosts=>get( ) ).
    DATA(lt_notice) = li_inbox->read( iv_warehouse = `W100`
                                      iv_resource  = `FORK1`
                                      iv_device    = `SCANNER-01` ).

    cl_abap_unit_assert=>assert_equals( exp = 1
                                        act = lines( lt_notice ) ).
    cl_abap_unit_assert=>assert_equals( exp = `WHO-2000001`
                                        act = lt_notice[ 1 ]-id ).
    cl_abap_unit_assert=>assert_char_cp( act = lt_notice[ 1 ]-text
                                         exp = `*warehouse order 2000001 is waiting in queue PUTAWAY*` ).

    " a message of the control station comes first
    CAST zcerp_if_ewm_ops_source( NEW zcerp_cl_ewm_ops_source_live( ) )->message_send( warehouse = `W100`
                                                                                    resource  = `FORK1`
                                                                                    text      = `Bring a pallet to door DOOR-01` ).
    lt_notice = li_inbox->read( iv_warehouse = `W100`
                                iv_resource  = `FORK1`
                                iv_device    = `SCANNER-01` ).
    cl_abap_unit_assert=>assert_equals( exp = 2
                                        act = lines( lt_notice ) ).
    cl_abap_unit_assert=>assert_equals( exp = `Control station: Bring a pallet to door DOOR-01`
                                        act = lt_notice[ 1 ]-text ).
    cl_abap_unit_assert=>assert_true( lt_notice[ 1 ]-urgent ).
    " the message is taken back
    zabaputil_cl_bus_factory=>ca_table( )->read( EXPORTING iv_table = zcerp_cl_ewm_ops_source_live=>c_table
                                                 IMPORTING et_data  = lt_sent ).
    zabaputil_cl_bus_factory=>ca_table( )->delete( iv_table = zcerp_cl_ewm_ops_source_live=>c_table
                                                   it_data  = lt_sent ).

    " an order in process is not news: FS01 has its order, the other one
    " of the queue INBOUND is waiting
    lt_notice = li_inbox->read( iv_warehouse = `W100`
                                iv_resource  = `FS01`
                                iv_device    = `` ).
    cl_abap_unit_assert=>assert_equals( exp = 1
                                        act = lines( lt_notice ) ).
    cl_abap_unit_assert=>assert_equals( exp = `WHO-2000000101`
                                        act = lt_notice[ 1 ]-id ).

  ENDMETHOD.

  METHOD inbox_without_resource.

    DATA(li_inbox) = CAST z2ui5_if_mob_inbox( zcerp_cl_99_mob_hosts=>get( ) ).

    cl_abap_unit_assert=>assert_initial( li_inbox->read( iv_warehouse = `W100`
                                                         iv_resource  = ``
                                                         iv_device    = `` ) ).
    cl_abap_unit_assert=>assert_initial( li_inbox->read( iv_warehouse = `W100`
                                                         iv_resource  = `NOSUCH`
                                                         iv_device    = `` ) ).

  ENDMETHOD.

  METHOD a_new_session_starts_anew.

    DATA(li_host) = zcerp_cl_99_mob_hosts=>get( ).
    DATA ls_resource TYPE z2ui5_if_mob_resource=>ty_s_resource.

    li_host->get_resource( )->logon( iv_warehouse = li_host->get_warehouse( )
                                     iv_resource  = `FORK1` ).

    " what the app does when it starts with source=demo
    zabaputil_cl_bus_mock=>reset( ).

    li_host->get_resource( )->read_by_user( EXPORTING iv_warehouse = li_host->get_warehouse( )
                                            IMPORTING es_resource  = ls_resource ).
    cl_abap_unit_assert=>assert_initial( ls_resource ).

  ENDMETHOD.

  METHOD allowed_as_one_by_one.

    " the whole menu in one call says what each process says on its own
    DATA lt_process TYPE string_table.
    DATA lt_single  TYPE string_table.

    DATA(li_host) = zcerp_cl_99_mob_hosts=>get( ).
    LOOP AT li_host->get_processes( ) INTO DATA(lo_process).
      DATA(lv_id) = lo_process->describe( )-id.
      INSERT lv_id INTO TABLE lt_process.
      IF li_host->is_allowed( lv_id ) = abap_true.
        INSERT lv_id INTO TABLE lt_single.
      ENDIF.
    ENDLOOP.
    INSERT `NO_SUCH_PROCESS` INTO TABLE lt_process.
    IF li_host->is_allowed( `NO_SUCH_PROCESS` ) = abap_true.
      INSERT `NO_SUCH_PROCESS` INTO TABLE lt_single.
    ENDIF.

    cl_abap_unit_assert=>assert_equals( exp = lt_single
                                        act = CAST z2ui5_if_mob_allowed( li_host )->get_allowed( lt_process ) ).

  ENDMETHOD.

ENDCLASS.


" One session of the app on the sample warehouse, as the worker goes
" through it: the processes the host names, each on its own backend, driven
" by the flow with what is scanned - and what one process posts is what the
" next one reads.
CLASS ltcl_session DEFINITION FINAL FOR TESTING
  DURATION SHORT
  RISK LEVEL HARMLESS.

  PRIVATE SECTION.

    DATA mi_host    TYPE REF TO z2ui5_if_mob_host.
    DATA mi_process TYPE REF TO z2ui5_if_mob_process.
    DATA mo_flow    TYPE REF TO z2ui5_cl_mob_flow.
    DATA ms_context TYPE z2ui5_if_mob_types=>ty_s_context.

    METHODS setup.
    METHODS teardown.

    "! a new roundtrip on a process: host, registry, process and flow anew
    METHODS open
      IMPORTING
        iv_process TYPE string
      RAISING
        z2ui5_cx_mob_error.

    METHODS scan
      IMPORTING
        iv_kind       TYPE string
        iv_value      TYPE string
        iv_unit       TYPE string OPTIONAL
      RETURNING
        VALUE(result) TYPE z2ui5_if_mob_types=>ty_s_flow_result
      RAISING
        z2ui5_cx_mob_error.

    "! scans, and fails with the message of the flow when it is not taken
    METHODS scan_ok
      IMPORTING
        iv_kind       TYPE string
        iv_value      TYPE string
        iv_unit       TYPE string OPTIONAL
      RETURNING
        VALUE(result) TYPE z2ui5_if_mob_types=>ty_s_flow_result
      RAISING
        z2ui5_cx_mob_error.

    "! posts, and fails with the messages of the process on an error
    METHODS post_ok
      RETURNING
        VALUE(result) TYPE z2ui5_if_mob_types=>ty_s_post_result
      RAISING
        z2ui5_cx_mob_error.

    "! scans as the app does: the text parsed by the scan settings of the
    "! warehouse, classified by the lookup against the kinds the flow expects
    METHODS scan_raw
      IMPORTING
        iv_raw        TYPE string
      RETURNING
        VALUE(result) TYPE z2ui5_if_mob_types=>ty_s_flow_result
      RAISING
        z2ui5_cx_mob_error.

    METHODS hu_is_moved_and_found FOR TESTING RAISING z2ui5_cx_mob_error.
    METHODS order_is_worked_off FOR TESTING RAISING z2ui5_cx_mob_error.
    METHODS task_is_scanned_and_posted FOR TESTING RAISING z2ui5_cx_mob_error.
    METHODS stock_is_repacked FOR TESTING RAISING z2ui5_cx_mob_error.
    METHODS bin_is_counted_once FOR TESTING RAISING z2ui5_cx_mob_error.

ENDCLASS.


CLASS ltcl_session IMPLEMENTATION.

  METHOD setup.

    zabaputil_cl_bus_mock=>reset( ).

  ENDMETHOD.

  METHOD teardown.

    z2ui5_cl_mob_exit=>reset( ).

  ENDMETHOD.

  METHOD open.

    mi_host = zcerp_cl_99_mob_hosts=>get( ).
    DATA(lo_registry) = NEW z2ui5_cl_mob_registry( mi_host->get_processes( ) ).

    mi_process = lo_registry->get_process( iv_process ).
    mo_flow = NEW #( io_process = mi_process
                     is_profile = lo_registry->get_info( iv_process )-s_default_profile
                     io_exit    = z2ui5_cl_mob_exit=>set_instance( ) ).
    ms_context = VALUE #( warehouse  = mi_host->get_warehouse( )
                          process    = iv_process
                          attempt_id = iv_process ).

  ENDMETHOD.

  METHOD scan.

    result = mo_flow->scan( EXPORTING it_token   = VALUE #( ( element = 1
                                                              kind    = iv_kind
                                                              value   = iv_value
                                                              unit    = iv_unit
                                                              raw     = iv_value ) )
                            CHANGING  cs_context = ms_context ).

  ENDMETHOD.

  METHOD scan_ok.

    result = scan( iv_kind  = iv_kind
                   iv_value = iv_value
                   iv_unit  = iv_unit ).
    cl_abap_unit_assert=>assert_equals( exp = z2ui5_if_mob_types=>c_flow_status-accepted
                                        act = result-status
                                        msg = |{ iv_value }: { result-message }| ).

  ENDMETHOD.

  METHOD scan_raw.

    DATA(ls_scan) = NEW z2ui5_cl_mob_scan( mi_host->get_settings( )->get_scan_config( ms_context-warehouse ) )->parse( iv_raw ).
    DATA(lt_token) = NEW z2ui5_cl_mob_scan_classify( mi_host->get_lookup( ) )->classify(
                         iv_warehouse = ms_context-warehouse
                         is_scan      = ls_scan
                         it_kind      = mo_flow->expected_kinds( ms_context ) ).
    result = mo_flow->scan( EXPORTING it_token   = lt_token
                            CHANGING  cs_context = ms_context ).
    cl_abap_unit_assert=>assert_equals( exp = z2ui5_if_mob_types=>c_flow_status-accepted
                                        act = result-status
                                        msg = |{ iv_raw }: { result-message }| ).

  ENDMETHOD.

  METHOD post_ok.

    result = mi_process->post( ms_context ).
    cl_abap_unit_assert=>assert_false( act = result-is_error
                                       msg = concat_lines_of( table = result-t_message
                                                              sep   = ` ` ) ).

  ENDMETHOD.

  METHOD hu_is_moved_and_found.

    open( `MOVE_HU` ).
    scan_ok( iv_kind  = z2ui5_if_mob_types=>c_kind-hu
             iv_value = `800002` ).
    DATA(ls_flow) = scan_ok( iv_kind  = z2ui5_if_mob_types=>c_kind-bin
                             iv_value = `02-01-03` ).
    cl_abap_unit_assert=>assert_true( ls_flow-complete ).
    post_ok( ).

    " the next process, the next roundtrip: the stock information of the bin
    open( `STOCK_INFO` ).
    scan_ok( iv_kind  = z2ui5_if_mob_types=>c_kind-bin
             iv_value = `02-01-03` ).
    DATA(ls_post) = post_ok( ).
    cl_abap_unit_assert=>assert_not_initial( ls_post-t_display ).
    " the handling unit is among what the bin shows
    DATA(lv_found) = abap_false.
    LOOP AT ls_post-t_display INTO DATA(ls_display).
      IF ls_display-value CS `800002` OR ls_display-link_value CS `800002`.
        lv_found = abap_true.
      ENDIF.
    ENDLOOP.
    cl_abap_unit_assert=>assert_true( lv_found ).

  ENDMETHOD.

  METHOD order_is_worked_off.

    " the worker logs on, and the process asks EWM for work
    DATA(li_host) = zcerp_cl_99_mob_hosts=>get( ).
    li_host->get_resource( )->logon( iv_warehouse = li_host->get_warehouse( )
                                     iv_resource  = `FORK1` ).

    open( `WT_CONFIRM` ).
    ms_context-resource = `FORK1`.
    mi_process->fetch_work( CHANGING cs_context = ms_context ).
    cl_abap_unit_assert=>assert_char_cp( exp = `*2000001`
                                         act = ms_context-warehouse_order ).
    cl_abap_unit_assert=>assert_char_cp( exp = `*3000001`
                                         act = ms_context-warehouse_task ).
    cl_abap_unit_assert=>assert_not_initial( mo_flow->current_step( ms_context )-instruction ).

    " confirmed as planned: the handling unit is put away
    post_ok( ).
    DATA(lv_bin) = NEW zcerp_cl_ewm_mob_sdk_backend( )->z2ui5_if_mob_ewm_backend~hu_read( iv_warehouse = ms_context-warehouse
                                                                                        iv_hu        = `800005` )-bin.
    cl_abap_unit_assert=>assert_equals( exp = `01-01-03`
                                        act = lv_bin ).

    " the same work is not posted twice
    DATA(ls_post) = mi_process->post( ms_context ).
    cl_abap_unit_assert=>assert_char_cp( exp = `*already confirmed*`
                                         act = concat_lines_of( table = ls_post-t_message
                                                                sep   = ` ` ) ).

    " the next roundtrip brings the second task of the order, then no more
    open( `WT_CONFIRM` ).
    ms_context-resource = `FORK1`.
    mi_process->fetch_work( CHANGING cs_context = ms_context ).
    cl_abap_unit_assert=>assert_char_cp( exp = `*3000002`
                                         act = ms_context-warehouse_task ).
    post_ok( ).

    open( `WT_CONFIRM` ).
    ms_context-resource = `FORK1`.
    TRY.
        mi_process->fetch_work( CHANGING cs_context = ms_context ).
        cl_abap_unit_assert=>fail( `The queue of the resource is empty` ).
      CATCH z2ui5_cx_mob_error INTO DATA(lx_error).
        cl_abap_unit_assert=>assert_char_cp( exp = `No work*`
                                             act = lx_error->get_text( ) ).
    ENDTRY.

  ENDMETHOD.

  METHOD task_is_scanned_and_posted.

    " "Confirm warehouse task" as the worker plays it through: every step
    " scanned, the quantity typed, then posted. The quantity of business-api
    " has 14 decimals; the step must be offered it so that it takes it.
    DATA(li_host) = zcerp_cl_99_mob_hosts=>get( ).
    li_host->get_resource( )->logon( iv_warehouse = li_host->get_warehouse( )
                                     iv_resource  = `FORK1` ).

    open( `WT_CONFIRM` ).
    ms_context-resource = `FORK1`.
    mo_flow->start( CHANGING cs_context = ms_context ).
    cl_abap_unit_assert=>assert_char_cp( exp = `*3000001`
                                         act = ms_context-warehouse_task ).

    scan_raw( `GR-ZONE` ).
    scan_raw( `800005` ).
    scan_raw( `P-100` ).
    " the instruction names the quantity as the worker counts it
    cl_abap_unit_assert=>assert_equals( exp = `Take 12 PC`
                                        act = mo_flow->current_step( ms_context )-instruction ).
    scan_raw( `12` ).
    DATA(ls_flow) = scan_raw( `01-01-03` ).
    cl_abap_unit_assert=>assert_true( act = ls_flow-complete
                                      msg = |open: { mo_flow->current_step( ms_context )-id }| ).
    post_ok( ).

    " posted: the handling unit is in the rack, the task is confirmed
    DATA(lv_bin) = NEW zcerp_cl_ewm_mob_sdk_backend( )->z2ui5_if_mob_ewm_backend~hu_read( iv_warehouse = ms_context-warehouse
                                                                                        iv_hu        = `800005` )-bin.
    cl_abap_unit_assert=>assert_equals( exp = `01-01-03`
                                        act = lv_bin ).
    cl_abap_unit_assert=>assert_false( NEW zcerp_cl_ewm_mob_wt_backend( )->read_task( iv_warehouse = ms_context-warehouse
                                                                                      iv_task      = ms_context-warehouse_task )-open ).

  ENDMETHOD.

  METHOD stock_is_repacked.

    open( `REPACK` ).
    scan_ok( iv_kind  = z2ui5_if_mob_types=>c_kind-hu
             iv_value = `800002` ).
    scan_ok( iv_kind  = z2ui5_if_mob_types=>c_kind-product
             iv_value = `P-200` ).
    " a part of the 120: the process asks, the worker says yes
    DATA(ls_flow) = scan( iv_kind  = z2ui5_if_mob_types=>c_kind-quantity
                          iv_value = `20` ).
    cl_abap_unit_assert=>assert_equals( exp = z2ui5_if_mob_types=>c_flow_status-question
                                        act = ls_flow-status ).
    mo_flow->answer( EXPORTING iv_confirmed = abap_true
                     CHANGING  cs_context   = ms_context ).
    ls_flow = scan_ok( iv_kind  = z2ui5_if_mob_types=>c_kind-hu
                       iv_value = `800003` ).
    cl_abap_unit_assert=>assert_true( ls_flow-complete ).
    post_ok( ).

    NEW zcerp_cl_ewm_mob_rp_backend( )->zcerp_if_ewm_mob_rp_backend~read_items(
      EXPORTING iv_warehouse = ms_context-warehouse
                iv_hu        = `800003`
      IMPORTING et_item      = DATA(lt_item) ).
    cl_abap_unit_assert=>assert_equals( exp = 1
                                        act = lines( lt_item ) ).
    cl_abap_unit_assert=>assert_equals( exp = 20
                                        act = lt_item[ 1 ]-quantity ).

  ENDMETHOD.

  METHOD bin_is_counted_once.

    open( `PI_COUNT` ).
    scan_ok( iv_kind  = z2ui5_if_mob_types=>c_kind-bin
             iv_value = `02-01-01` ).
    scan_ok( iv_kind  = z2ui5_if_mob_types=>c_kind-product
             iv_value = `P-300` ).
    DATA(ls_flow) = scan_ok( iv_kind  = z2ui5_if_mob_types=>c_kind-quantity
                             iv_value = `17` ).
    cl_abap_unit_assert=>assert_true( ls_flow-complete ).
    post_ok( ).

    " the next roundtrip: the bin has no open count any more
    open( `PI_COUNT` ).
    cl_abap_unit_assert=>assert_equals( exp = z2ui5_if_mob_types=>c_flow_status-rejected
                                        act = scan( iv_kind  = z2ui5_if_mob_types=>c_kind-bin
                                                    iv_value = `02-01-01` )-status ).

  ENDMETHOD.

ENDCLASS.
