" The warehouse of shipping on the sample warehouse of business-api: three
" transports - 1000000001 arrived with the deliveries 80004711 (picked, two
" handling units) and 80004712 (picked partly, one), 1000000002 planned,
" 1000000003 loaded at door D02 with delivery 80004710.

CLASS ltcl_backend DEFINITION FINAL FOR TESTING
  DURATION SHORT
  RISK LEVEL HARMLESS.

  PRIVATE SECTION.

    CONSTANTS c_warehouse TYPE string VALUE `W100`.

    DATA mo_cut TYPE REF TO zcerp_if_ewm_mob_ship_backend.

    METHODS setup.

    METHODS read_by_number_tour_delivery FOR TESTING.
    METHODS read_open FOR TESTING.
    METHODS door_taken FOR TESTING.
    METHODS load_and_finish FOR TESTING.
    METHODS finish_departs FOR TESTING.
    METHODS lash_saved FOR TESTING.

    METHODS transport
      IMPORTING
        iv_value      TYPE string
      RETURNING
        VALUE(result) TYPE zcerp_if_ewm_mob_ship_backend=>ty_s_transport.

ENDCLASS.


CLASS ltcl_backend IMPLEMENTATION.

  METHOD setup.

    zabaputil_cl_bus_mock=>reset( ).
    mo_cut = NEW zcerp_cl_ewm_mob_ship_backend( ).

  ENDMETHOD.

  METHOD transport.

    DATA lv_is_error TYPE abap_bool.

    mo_cut->read_transport( EXPORTING iv_warehouse = c_warehouse
                                      iv_value     = iv_value
                            IMPORTING es_transport = result
                                      ev_is_error  = lv_is_error ).
    cl_abap_unit_assert=>assert_false( lv_is_error ).

  ENDMETHOD.

  METHOD read_by_number_tour_delivery.

    DATA(ls_transport) = transport( `1000000001` ).
    cl_abap_unit_assert=>assert_equals( exp = `1000000001`
                                        act = ls_transport-transport ).
    cl_abap_unit_assert=>assert_equals( exp = `TOUR-NORTH-1`
                                        act = ls_transport-external ).
    cl_abap_unit_assert=>assert_equals( exp = zcerp_if_ewm_mob_ship_backend=>c_status-arrived
                                        act = ls_transport-status ).
    cl_abap_unit_assert=>assert_equals( exp = 2
                                        act = lines( ls_transport-t_delivery ) ).
    cl_abap_unit_assert=>assert_equals( exp = 3
                                        act = lines( ls_transport-t_hu ) ).
    " none of them loaded yet
    cl_abap_unit_assert=>assert_equals( exp = 3
                                        act = lines( zcerp_cl_ewm_mob_ship_tu=>open_hus( ls_transport ) ) ).
    DATA(ls_delivery) = ls_transport-t_delivery[ delivery = `80004711` ].
    cl_abap_unit_assert=>assert_equals( exp = zcerp_if_ewm_mob_ship_backend=>c_dlv_status-done
                                        act = ls_delivery-picking ).
    " no delivery note is attached to it in the mock
    cl_abap_unit_assert=>assert_true( ls_delivery-signed_known ).
    cl_abap_unit_assert=>assert_false( ls_delivery-signed ).
    cl_abap_unit_assert=>assert_equals( exp = `80004711`
                                        act = ls_transport-t_hu[ hu = `112345678000000307` ]-delivery ).

    " the tour, in any case
    cl_abap_unit_assert=>assert_equals( exp = `1000000001`
                                        act = transport( `tour-north-1` )-transport ).
    " a delivery of it
    cl_abap_unit_assert=>assert_equals( exp = `1000000002`
                                        act = transport( `80004713` )-transport ).
    " nothing of the kind
    cl_abap_unit_assert=>assert_initial( transport( `NOTHING` ) ).

  ENDMETHOD.

  METHOD read_open.

    DATA lt_transport TYPE zcerp_if_ewm_mob_ship_backend=>ty_t_transport.

    mo_cut->read_open( EXPORTING iv_warehouse = c_warehouse
                       IMPORTING et_transport = lt_transport ).
    cl_abap_unit_assert=>assert_equals( exp = 3
                                        act = lines( lt_transport ) ).
    cl_abap_unit_assert=>assert_initial( lt_transport[ 1 ]-t_delivery ).

  ENDMETHOD.

  METHOD door_taken.

    DATA lv_is_error TYPE abap_bool.
    DATA lt_message  TYPE string_table.

    " 1000000003 is at door D02
    mo_cut->start_loading( EXPORTING iv_warehouse = c_warehouse
                                     is_transport = transport( `1000000001` )
                                     iv_door      = `D02`
                                     iv_vehicle   = ``
                           IMPORTING ev_is_error  = lv_is_error
                                     et_message   = lt_message ).
    cl_abap_unit_assert=>assert_true( lv_is_error ).
    cl_abap_unit_assert=>assert_not_initial( lt_message ).
    cl_abap_unit_assert=>assert_equals( exp = zcerp_if_ewm_mob_ship_backend=>c_status-arrived
                                        act = transport( `1000000001` )-status ).

  ENDMETHOD.

  METHOD load_and_finish.

    DATA lv_is_error TYPE abap_bool.
    DATA lv_departed TYPE abap_bool.
    DATA lt_issue    TYPE zcerp_if_ewm_mob_ship_backend=>ty_t_issue.

    mo_cut->start_loading( EXPORTING iv_warehouse = c_warehouse
                                     is_transport = transport( `1000000001` )
                                     iv_door      = `d01`
                                     iv_vehicle   = `xx-cd 99`
                           IMPORTING ev_is_error  = lv_is_error ).
    cl_abap_unit_assert=>assert_false( lv_is_error ).
    DATA(ls_transport) = transport( `1000000001` ).
    cl_abap_unit_assert=>assert_equals( exp = zcerp_if_ewm_mob_ship_backend=>c_status-loading
                                        act = ls_transport-status ).
    cl_abap_unit_assert=>assert_equals( exp = `D01`
                                        act = ls_transport-door ).
    cl_abap_unit_assert=>assert_equals( exp = `XX-CD 99`
                                        act = ls_transport-vehicle ).

    LOOP AT ls_transport-t_hu INTO DATA(ls_hu).
      mo_cut->load_hu( EXPORTING iv_warehouse = c_warehouse
                                 is_transport = ls_transport
                                 iv_hu        = ls_hu-hu
                       IMPORTING ev_is_error  = lv_is_error ).
      cl_abap_unit_assert=>assert_false( lv_is_error ).
    ENDLOOP.
    ls_transport = transport( `1000000001` ).
    cl_abap_unit_assert=>assert_initial( zcerp_cl_ewm_mob_ship_tu=>open_hus( ls_transport ) ).

    " 80004712 is not picked completely: posted is only 80004711
    mo_cut->finish( EXPORTING iv_warehouse = c_warehouse
                              is_transport = ls_transport
                    IMPORTING et_issue     = lt_issue
                              ev_departed  = lv_departed
                              ev_is_error  = lv_is_error ).
    cl_abap_unit_assert=>assert_true( lv_is_error ).
    cl_abap_unit_assert=>assert_false( lv_departed ).
    cl_abap_unit_assert=>assert_equals( exp = 2
                                        act = lines( lt_issue ) ).
    cl_abap_unit_assert=>assert_false( lt_issue[ delivery = `80004711` ]-is_error ).
    cl_abap_unit_assert=>assert_true( lt_issue[ delivery = `80004712` ]-is_error ).
    ls_transport = transport( `1000000001` ).
    cl_abap_unit_assert=>assert_equals( exp = zcerp_if_ewm_mob_ship_backend=>c_status-loaded
                                        act = ls_transport-status ).
    cl_abap_unit_assert=>assert_equals( exp = zcerp_if_ewm_mob_ship_backend=>c_dlv_status-done
                                        act = ls_transport-t_delivery[ delivery = `80004711` ]-goods_issue ).

  ENDMETHOD.

  METHOD finish_departs.

    DATA lv_is_error TYPE abap_bool.
    DATA lv_departed TYPE abap_bool.
    DATA lt_issue    TYPE zcerp_if_ewm_mob_ship_backend=>ty_t_issue.

    mo_cut->finish( EXPORTING iv_warehouse = c_warehouse
                              is_transport = transport( `1000000003` )
                    IMPORTING et_issue     = lt_issue
                              ev_departed  = lv_departed
                              ev_is_error  = lv_is_error ).
    cl_abap_unit_assert=>assert_false( lv_is_error ).
    cl_abap_unit_assert=>assert_true( lv_departed ).
    cl_abap_unit_assert=>assert_equals( exp = `80004710`
                                        act = lt_issue[ 1 ]-delivery ).
    " a departed transport is no longer open
    cl_abap_unit_assert=>assert_initial( transport( `1000000003` ) ).

  ENDMETHOD.

  METHOD lash_saved.

    DATA lt_before   TYPE zcerp_if_ewm_mob_ship_backend=>ty_t_lash.
    DATA lt_after    TYPE zcerp_if_ewm_mob_ship_backend=>ty_t_lash.
    DATA ls_lash     TYPE zcerp_if_ewm_mob_ship_backend=>ty_s_lash.
    DATA lv_is_error TYPE abap_bool.

    mo_cut->read_lash( EXPORTING iv_warehouse = c_warehouse
                                 iv_transport = `1000000002`
                       IMPORTING et_lash      = lt_before ).
    mo_cut->save_lash( EXPORTING iv_warehouse = c_warehouse
                                 iv_transport = `1000000002`
                                 iv_material  = `ls-strap`
                                 iv_quantity  = 4
                                 iv_unit      = `pc`
                       IMPORTING es_lash      = ls_lash
                                 ev_is_error  = lv_is_error ).
    cl_abap_unit_assert=>assert_false( lv_is_error ).
    cl_abap_unit_assert=>assert_equals( exp = `LS-STRAP`
                                        act = ls_lash-material ).
    " no consumption set up: nothing posted
    cl_abap_unit_assert=>assert_initial( ls_lash-document ).

    mo_cut->read_lash( EXPORTING iv_warehouse = c_warehouse
                                 iv_transport = `1000000002`
                       IMPORTING et_lash      = lt_after ).
    cl_abap_unit_assert=>assert_equals( exp = lines( lt_before ) + 1
                                        act = lines( lt_after ) ).
    cl_abap_unit_assert=>assert_equals( exp = `PC`
                                        act = lt_after[ lines( lt_after ) ]-unit ).

  ENDMETHOD.

ENDCLASS.
