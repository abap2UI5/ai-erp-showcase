"! Process "Finish shipping" of the scanner app: the
"! worker scans the transport. The step checks the list - every handling
"! unit loaded (else refused), load securing captured and the delivery
"! notes signed (else asked, zcerp_cl_ewm_mob_ship_tu). The posting ends
"! the loading, posts the goods issue of every delivery on its own and
"! lets the transport depart when all are posted; the display shows the
"! check list and per delivery what the goods issue did.
"!
"! A delivery that cannot be posted (not picked completely) does not hold
"! back the others; the transport then stays loaded and the worker
"! finishes it again once the delivery is cleared - a delivery posted
"! already is not posted twice.
"!
"! The backend is reached through zcerp_if_ewm_mob_ship_backend only.
"! Nothing of it has run on an ERP system.
CLASS zcerp_cl_ewm_mob_she DEFINITION
  PUBLIC
  FINAL
  CREATE PUBLIC.

  PUBLIC SECTION.

    INTERFACES z2ui5_if_mob_process.

    CONSTANTS c_id TYPE string VALUE `SHIP_FINISH`.

    "! @parameter io_backend | the warehouse - not supplied:
    "!                         zcerp_cl_ewm_mob_ship_backend (business-api)
    METHODS constructor
      IMPORTING
        io_backend TYPE REF TO zcerp_if_ewm_mob_ship_backend OPTIONAL.

    "! The check list of a transport, as lines of the display.
    CLASS-METHODS checklist
      IMPORTING
        is_transport  TYPE zcerp_if_ewm_mob_ship_backend=>ty_s_transport
        it_lash       TYPE zcerp_if_ewm_mob_ship_backend=>ty_t_lash
      RETURNING
        VALUE(result) TYPE z2ui5_if_mob_types=>ty_t_display.

  PROTECTED SECTION.
  PRIVATE SECTION.

    DATA mo_backend TYPE REF TO zcerp_if_ewm_mob_ship_backend.
    DATA mo_tu      TYPE REF TO zcerp_cl_ewm_mob_ship_tu.
    DATA mt_step    TYPE z2ui5_if_mob_process=>ty_t_step.

ENDCLASS.


CLASS zcerp_cl_ewm_mob_she IMPLEMENTATION.

  METHOD constructor.

    mo_backend = io_backend.
    IF mo_backend IS NOT BOUND.
      mo_backend = NEW zcerp_cl_ewm_mob_ship_backend( ).
    ENDIF.
    mo_tu = NEW #( iv_mode    = zcerp_cl_ewm_mob_ship_tu=>c_mode-finish
                   io_backend = mo_backend ).
    INSERT mo_tu INTO TABLE mt_step.

  ENDMETHOD.

  METHOD z2ui5_if_mob_process~describe.

    result = VALUE #( id                = c_id
                      area              = zcerp_cl_99_mob_hosts=>cs_module-ewm
                      title             = `Finish shipping`
                      kind              = z2ui5_if_mob_types=>c_process_kind-posting
                      needs_resource    = abap_false
                      sort              = 73
                      s_default_profile = VALUE #(
                          t_object = VALUE #( ( object     = zcerp_cl_ewm_mob_ship_tu=>c_object
                                                verify     = abap_true
                                                changeable = abap_true ) ) ) ).

  ENDMETHOD.

  METHOD z2ui5_if_mob_process~get_steps.

    result = mt_step.

  ENDMETHOD.

  METHOD z2ui5_if_mob_process~fetch_work.

    " ad-hoc work: the worker brings the transport
    CLEAR: cs_context-warehouse_order, cs_context-warehouse_task.

  ENDMETHOD.

  METHOD z2ui5_if_mob_process~post.

    DATA lt_lash     TYPE zcerp_if_ewm_mob_ship_backend=>ty_t_lash.
    DATA lt_issue    TYPE zcerp_if_ewm_mob_ship_backend=>ty_t_issue.
    DATA lv_departed TYPE abap_bool.
    DATA lv_is_error TYPE abap_bool.
    DATA lt_message  TYPE string_table.

    DATA(ls_transport) = mo_tu->read_collected( is_context = is_context
                                                iv_fresh   = abap_true ).
    IF ls_transport-status = zcerp_if_ewm_mob_ship_backend=>c_status-departed.
      INSERT |Transport { ls_transport-transport } has departed already| INTO TABLE result-t_message.
      RETURN.
    ENDIF.
    mo_backend->read_lash( EXPORTING iv_warehouse = is_context-warehouse
                                     iv_transport = ls_transport-transport
                           IMPORTING et_lash      = lt_lash ).

    mo_backend->finish( EXPORTING iv_warehouse = is_context-warehouse
                                  is_transport = ls_transport
                        IMPORTING et_issue     = lt_issue
                                  ev_departed  = lv_departed
                                  ev_is_error  = lv_is_error
                                  et_message   = lt_message ).
    result-is_error  = lv_is_error.
    result-t_message = lt_message.

    IF lv_departed = abap_true.
      INSERT |Goods issue posted - transport { ls_transport-transport } has departed| INTO TABLE result-t_message.
    ELSEIF lt_issue IS NOT INITIAL.
      INSERT |Not every goods issue was posted - transport { ls_transport-transport } stays loaded| INTO TABLE result-t_message.
    ENDIF.

    result-t_display = checklist( is_transport = ls_transport
                                  it_lash      = lt_lash ).
    LOOP AT lt_issue INTO DATA(ls_issue).
      LOOP AT ls_issue-t_message INTO DATA(lv_text).
        INSERT VALUE #( group = |Delivery { ls_issue-delivery }|
                        label = COND #( WHEN ls_issue-is_error = abap_true THEN `Error` ELSE `Goods issue` )
                        value = lv_text ) INTO TABLE result-t_display.
      ENDLOOP.
    ENDLOOP.

  ENDMETHOD.

  METHOD checklist.

    DATA(lv_group) = |Transport { is_transport-transport }|.
    DATA(lv_open)  = lines( zcerp_cl_ewm_mob_ship_tu=>open_hus( is_transport ) ).
    DATA(lv_all)   = lines( is_transport-t_hu ).

    INSERT VALUE #( group = lv_group
                    label = `Handling units loaded`
                    value = |{ lv_all - lv_open } of { lv_all }| ) INTO TABLE result.
    INSERT VALUE #( group = lv_group
                    label = `Load securing`
                    value = COND #( WHEN it_lash IS INITIAL THEN `none captured` ELSE |{ lines( it_lash ) } lines| ) )
           INTO TABLE result.
    LOOP AT is_transport-t_delivery INTO DATA(ls_delivery).
      INSERT VALUE #( group = lv_group
                      label = |Delivery note { ls_delivery-delivery }|
                      value = COND #( WHEN ls_delivery-signed = abap_true        THEN `signed`
                                      WHEN ls_delivery-signed_known = abap_false THEN `not known`
                                      ELSE                                            `not signed` ) ) INTO TABLE result.
    ENDLOOP.

  ENDMETHOD.

ENDCLASS.
