" The source of the quality notifications against the mock of business-api:
" the twelve sample notifications of plant 1000.

CLASS ltcl_source DEFINITION FINAL FOR TESTING RISK LEVEL HARMLESS DURATION SHORT.

  PRIVATE SECTION.

    DATA mo_cut TYPE REF TO zcerp_if_qm_notif_source.

    METHODS setup.

    METHODS read_all     FOR TESTING RAISING cx_static_check.
    METHODS read_vendor  FOR TESTING RAISING cx_static_check.
    METHODS codes        FOR TESTING RAISING cx_static_check.
    METHODS create       FOR TESTING RAISING cx_static_check.
    METHODS status_steps FOR TESTING RAISING cx_static_check.

ENDCLASS.


CLASS ltcl_source IMPLEMENTATION.

  METHOD setup.

    zabaputil_cl_bus_mock=>reset( ).
    mo_cut = NEW zcerp_cl_qm_notif_source_live( ).

  ENDMETHOD.

  METHOD read_all.

    mo_cut->notifs_read( EXPORTING filter   = VALUE #( )
                         IMPORTING notifs   = DATA(lt_notif)
                                   defects  = DATA(lt_defect)
                                   messages = DATA(lt_message) ).

    cl_abap_unit_assert=>assert_initial( lt_message ).
    cl_abap_unit_assert=>assert_equals( exp = 12
                                        act = lines( lt_notif ) ).
    cl_abap_unit_assert=>assert_equals( exp = 22
                                        act = lines( lt_defect ) ).
    " the newest first
    cl_abap_unit_assert=>assert_equals( exp = `200000012`
                                        act = lt_notif[ 1 ]-notif ).
    cl_abap_unit_assert=>assert_equals( exp = zcerp_if_qm_notif_source=>c_status-open
                                        act = lt_notif[ 1 ]-status ).
    cl_abap_unit_assert=>assert_equals( exp = zcerp_if_qm_notif_source=>c_status-completed
                                        act = lt_notif[ 12 ]-status ).

  ENDMETHOD.

  METHOD read_vendor.

    mo_cut->notifs_read( EXPORTING filter = VALUE #( type     = VALUE #( ( sign = `I` option = `EQ` low = `Q2` ) )
                                                     material = VALUE #( ( sign = `I` option = `EQ` low = `SEAL-40` ) ) )
                         IMPORTING notifs = DATA(lt_notif) ).
    cl_abap_unit_assert=>assert_equals( exp = 3
                                        act = lines( lt_notif ) ).

  ENDMETHOD.

  METHOD codes.

    mo_cut->codes_read( EXPORTING catalog = zcerp_if_qm_notif_source=>c_catalog-defect
                        IMPORTING codes   = DATA(lt_code) ).
    cl_abap_unit_assert=>assert_equals( exp = 6
                                        act = lines( lt_code ) ).
    mo_cut->codes_read( EXPORTING catalog = zcerp_if_qm_notif_source=>c_catalog-location
                        IMPORTING codes   = lt_code ).
    cl_abap_unit_assert=>assert_equals( exp = 4
                                        act = lines( lt_code ) ).

  ENDMETHOD.

  METHOD create.

    mo_cut->create( EXPORTING header   = VALUE #( type = `Q3` text = `Burr on the groove` priority = `2`
                                                  material = `shaft-20` quantity = 4 unit = `ST` )
                              defects  = VALUE #( ( code_group = `QM-DEF` code = `F003`
                                                    location_group = `QM-LOC` location = `O002` ) )
                    IMPORTING notif    = DATA(lv_notif)
                              is_error = DATA(lv_error) ).
    cl_abap_unit_assert=>assert_false( lv_error ).
    cl_abap_unit_assert=>assert_equals( exp = `200000013`
                                        act = lv_notif ).

    mo_cut->defects_add( EXPORTING notif    = lv_notif
                                   defects  = VALUE #( ( code_group = `QM-DEF` code = `F001` ) )
                         IMPORTING is_error = lv_error ).
    cl_abap_unit_assert=>assert_false( lv_error ).

    mo_cut->notifs_read( EXPORTING filter  = VALUE #( material = VALUE #( ( sign = `I` option = `EQ` low = `SHAFT-20` ) ) )
                         IMPORTING notifs  = DATA(lt_notif)
                                   defects = DATA(lt_defect) ).
    cl_abap_unit_assert=>assert_equals( exp = `SHAFT-20`
                                        act = lt_notif[ notif = lv_notif ]-material ).
    DATA(lv_count) = 0.
    LOOP AT lt_defect INTO DATA(ls_defect).
      IF ls_defect-notif = lv_notif.
        lv_count = lv_count + 1.
      ENDIF.
    ENDLOOP.
    cl_abap_unit_assert=>assert_equals( exp = 2
                                        act = lv_count ).

  ENDMETHOD.

  METHOD status_steps.

    mo_cut->status_set( EXPORTING notif    = `200000009`
                                  status   = zcerp_if_qm_notif_source=>c_status-progress
                        IMPORTING is_error = DATA(lv_error) ).
    cl_abap_unit_assert=>assert_false( lv_error ).
    mo_cut->status_set( EXPORTING notif    = `200000009`
                                  status   = zcerp_if_qm_notif_source=>c_status-completed
                        IMPORTING is_error = lv_error ).
    cl_abap_unit_assert=>assert_false( lv_error ).
    " back to open: not possible
    mo_cut->status_set( EXPORTING notif    = `200000009`
                                  status   = zcerp_if_qm_notif_source=>c_status-open
                        IMPORTING is_error = lv_error ).
    cl_abap_unit_assert=>assert_true( lv_error ).

  ENDMETHOD.

ENDCLASS.
