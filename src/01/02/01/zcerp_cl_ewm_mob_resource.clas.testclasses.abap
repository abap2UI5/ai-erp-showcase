" The resource of the worker against the mock of business-api: the same
" class, the same calls as on a system - only the factory of business-api
" returns its mock, so the resources of the sample warehouse W100 are read
" and changed and nothing reaches a system.

CLASS ltcl_mock DEFINITION FINAL FOR TESTING
  DURATION SHORT
  RISK LEVEL HARMLESS.

  PRIVATE SECTION.

    CONSTANTS c_warehouse TYPE string VALUE `W100`.

    DATA mo_resource TYPE REF TO z2ui5_if_mob_resource.

    METHODS setup.

    "! logs on and says whether that failed
    METHODS logon
      IMPORTING
        iv_resource   TYPE string
        iv_force      TYPE abap_bool DEFAULT abap_false
      RETURNING
        VALUE(result) TYPE abap_bool.

    "! the resource the user is logged on to - initial: none
    METHODS mine
      RETURNING
        VALUE(result) TYPE z2ui5_if_mob_resource=>ty_s_resource.

    "! the warehouse order assigned to a resource - initial: none
    METHODS order_of
      IMPORTING
        iv_resource   TYPE string
      RETURNING
        VALUE(result) TYPE string.

    METHODS resource_is_read FOR TESTING.
    METHODS logon_and_take_over FOR TESTING.
    METHODS one_resource_at_a_time FOR TESTING.
    METHODS logoff_frees_the_resource FOR TESTING.
    METHODS order_is_given_back FOR TESTING RAISING z2ui5_cx_mob_error.

ENDCLASS.


CLASS ltcl_mock IMPLEMENTATION.

  METHOD setup.

    zabaputil_cl_bus_mock=>reset( ).
    mo_resource = NEW zcerp_cl_ewm_mob_resource( ).

  ENDMETHOD.

  METHOD logon.

    mo_resource->logon( EXPORTING iv_warehouse = c_warehouse
                                  iv_resource  = iv_resource
                                  iv_force     = iv_force
                        IMPORTING ev_is_error  = result ).

  ENDMETHOD.

  METHOD mine.

    mo_resource->read_by_user( EXPORTING iv_warehouse = c_warehouse
                               IMPORTING es_resource  = result ).

  ENDMETHOD.

  METHOD order_of.

    mo_resource->read_assigned_order( EXPORTING iv_warehouse       = c_warehouse
                                                iv_resource        = iv_resource
                                      IMPORTING ev_warehouse_order = result ).

  ENDMETHOD.

  METHOD resource_is_read.

    mo_resource->read( EXPORTING iv_warehouse = c_warehouse
                                 iv_resource  = `fork2`
                       IMPORTING es_resource  = DATA(ls_resource)
                                 ev_is_error  = DATA(lv_is_error) ).

    cl_abap_unit_assert=>assert_false( lv_is_error ).
    cl_abap_unit_assert=>assert_equals( exp = `FORK2`
                                        act = ls_resource-resource ).
    cl_abap_unit_assert=>assert_equals( exp = `PUTAWAY`
                                        act = ls_resource-queue ).
    " another user holds it
    cl_abap_unit_assert=>assert_equals( exp = `USER99`
                                        act = ls_resource-user ).
    cl_abap_unit_assert=>assert_true( ls_resource-logged_on ).
    cl_abap_unit_assert=>assert_false( ls_resource-is_mine ).

    mo_resource->read( EXPORTING iv_warehouse = c_warehouse
                                 iv_resource  = `FORK1`
                       IMPORTING es_resource  = ls_resource ).
    cl_abap_unit_assert=>assert_false( ls_resource-logged_on ).

    " a resource the warehouse does not have is an error with a text
    mo_resource->read( EXPORTING iv_warehouse = c_warehouse
                                 iv_resource  = `NOBODY`
                       IMPORTING es_resource  = ls_resource
                                 ev_is_error  = lv_is_error
                                 et_message   = DATA(lt_message) ).
    cl_abap_unit_assert=>assert_true( lv_is_error ).
    cl_abap_unit_assert=>assert_initial( ls_resource ).
    cl_abap_unit_assert=>assert_not_initial( lt_message ).

  ENDMETHOD.

  METHOD logon_and_take_over.

    cl_abap_unit_assert=>assert_initial( mine( ) ).

    " another user holds it: only with force
    cl_abap_unit_assert=>assert_true( logon( `FORK2` ) ).
    cl_abap_unit_assert=>assert_initial( mine( ) ).
    cl_abap_unit_assert=>assert_false( logon( iv_resource = `FORK2`
                                              iv_force    = abap_true ) ).

    DATA(ls_resource) = mine( ).
    cl_abap_unit_assert=>assert_equals( exp = `FORK2`
                                        act = ls_resource-resource ).
    cl_abap_unit_assert=>assert_true( ls_resource-is_mine ).

  ENDMETHOD.

  METHOD one_resource_at_a_time.

    cl_abap_unit_assert=>assert_false( logon( `fork1` ) ).
    " again is no error, another one is
    cl_abap_unit_assert=>assert_false( logon( `FORK1` ) ).
    cl_abap_unit_assert=>assert_true( logon( `HAND1` ) ).
    cl_abap_unit_assert=>assert_true( logon( `NOBODY` ) ).
    cl_abap_unit_assert=>assert_equals( exp = `FORK1`
                                        act = mine( )-resource ).

  ENDMETHOD.

  METHOD logoff_frees_the_resource.

    logon( `FORK1` ).

    mo_resource->logoff( EXPORTING iv_warehouse = c_warehouse
                                   iv_resource  = `FORK1`
                         IMPORTING ev_is_error  = DATA(lv_is_error) ).
    cl_abap_unit_assert=>assert_false( lv_is_error ).
    cl_abap_unit_assert=>assert_initial( mine( ) ).
    " now the other one may be taken
    cl_abap_unit_assert=>assert_false( logon( `HAND1` ) ).

    mo_resource->logoff( EXPORTING iv_warehouse = c_warehouse
                                   iv_resource  = `NOBODY`
                         IMPORTING ev_is_error  = lv_is_error ).
    cl_abap_unit_assert=>assert_true( lv_is_error ).

  ENDMETHOD.

  METHOD order_is_given_back.

    " the process "Confirm warehouse task" lets EWM assign the order
    DATA(lo_tasks) = NEW zcerp_cl_ewm_mob_wt_backend( ).

    cl_abap_unit_assert=>assert_initial( order_of( `FORK1` ) ).
    lo_tasks->select_order( iv_warehouse = c_warehouse
                            iv_resource  = `FORK1` ).
    cl_abap_unit_assert=>assert_char_cp( exp = `*2000001`
                                         act = order_of( `FORK1` ) ).

    mo_resource->give_back( EXPORTING iv_warehouse       = c_warehouse
                                      iv_warehouse_order = `2000001`
                            IMPORTING ev_is_error        = DATA(lv_is_error) ).
    cl_abap_unit_assert=>assert_false( lv_is_error ).
    cl_abap_unit_assert=>assert_initial( order_of( `FORK1` ) ).

    " it is in the queue again: the next selection takes it
    cl_abap_unit_assert=>assert_char_cp( exp = `*2000001`
                                         act = lo_tasks->select_order( iv_warehouse = c_warehouse
                                                                      iv_resource  = `FORK1` ) ).

    " an order the warehouse does not have cannot be given back
    mo_resource->give_back( EXPORTING iv_warehouse       = c_warehouse
                                      iv_warehouse_order = `2999999`
                            IMPORTING ev_is_error        = lv_is_error
                                      et_message         = DATA(lt_message) ).
    cl_abap_unit_assert=>assert_true( lv_is_error ).
    cl_abap_unit_assert=>assert_not_initial( lt_message ).

  ENDMETHOD.

ENDCLASS.
