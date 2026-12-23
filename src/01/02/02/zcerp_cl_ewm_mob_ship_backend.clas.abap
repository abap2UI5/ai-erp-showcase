"! The warehouse of the shipping processes of the scanner app, asked
"! through business-api:
"! <ul>
"! <li>the transport: zabaputil_if_bus_ewm_tu=>read_list (transportation
"! unit, activity, door, status), read_deliveries (its deliveries and the
"! handling units loaded onto it)</li>
"! <li>the deliveries: zabaputil_if_bus_ewm_dlv=>read_out_status_list
"! (picking, loading, goods issue), the signed delivery note as Generic
"! Object Services attachment (zabaputil_if_bus_ca_attach=>read_list) like
"! zcerp_cl_ewm_sign_source_live</li>
"! <li>the handling units of a delivery: zabaputil_if_bus_ewm_hu=>read_refs_list
"! and read_list</li>
"! <li>the postings: zabaputil_if_bus_ewm_tu=>assign_door, change,
"! set_status, zabaputil_if_bus_ewm_hu=>load,
"! zabaputil_if_bus_ewm_dlv=>post_goods_issue and, for the consumption of
"! load securing material, zabaputil_if_bus_mm_gmvt=>create (movement type
"! 201 to a cost center)</li>
"! </ul>
"! The load securing material is kept in the table zcerp_ewm_lash, through
"! zabaputil_if_bus_ca_table; in the mock it starts empty.
"!
"! Not confirmed on a system - the business-api methods of the transport
"! are mocks so far.
CLASS zcerp_cl_ewm_mob_ship_backend DEFINITION
  PUBLIC
  FINAL
  CREATE PUBLIC.

  PUBLIC SECTION.

    INTERFACES zcerp_if_ewm_mob_ship_backend.

    "! the table of the lines of load securing material
    CONSTANTS c_table TYPE string VALUE `ZCERP_EWM_LASH`.
    "! the movement type of the consumption to a cost center
    CONSTANTS c_move_type TYPE string VALUE `201`.

  PROTECTED SECTION.
  PRIVATE SECTION.

    CONSTANTS c_max_rows TYPE i VALUE 200.

    TYPES ty_t_row TYPE STANDARD TABLE OF zcerp_ewm_lash WITH EMPTY KEY.

    " the only field the vehicle changes - change( ) overwrites every field it gets
    TYPES:
      BEGIN OF ty_s_plate,
        lic_plate TYPE c LENGTH 20,
      END OF ty_s_plate.

    " the items and the header of the consumption, named as BAPI_GOODSMVT_CREATE has them
    TYPES:
      BEGIN OF ty_s_gm_item,
        material   TYPE c LENGTH 40,
        plant      TYPE c LENGTH 4,
        stge_loc   TYPE c LENGTH 4,
        move_type  TYPE c LENGTH 3,
        entry_qnt  TYPE p LENGTH 13 DECIMALS 3,
        entry_uom  TYPE c LENGTH 3,
        costcenter TYPE c LENGTH 10,
      END OF ty_s_gm_item.
    TYPES ty_t_gm_item TYPE STANDARD TABLE OF ty_s_gm_item WITH EMPTY KEY.
    TYPES:
      BEGIN OF ty_s_gm_header,
        pstng_date TYPE d,
        doc_date   TYPE d,
        header_txt TYPE c LENGTH 25,
      END OF ty_s_gm_header.

    " the outbound transportation units of the warehouse that have not departed
    METHODS units_read
      IMPORTING
        iv_warehouse TYPE string
      EXPORTING
        et_tu        TYPE zabaputil_if_bus_ewm_tu=>ty_t_tu
        ev_is_error  TYPE abap_bool
        et_message   TYPE string_table.

    METHODS transport_of
      IMPORTING
        is_tu         TYPE zabaputil_if_bus_ewm_tu=>ty_s_tu
      RETURNING
        VALUE(result) TYPE zcerp_if_ewm_mob_ship_backend=>ty_s_transport.

    " the deliveries with their status and handling units
    METHODS details_read
      IMPORTING
        iv_warehouse TYPE string
        it_link      TYPE zabaputil_if_bus_ewm_tu=>ty_t_bo_tu_dlv
      CHANGING
        cs_transport TYPE zcerp_if_ewm_mob_ship_backend=>ty_s_transport
        cv_is_error  TYPE abap_bool
        ct_message   TYPE string_table.

    METHODS links_read
      IMPORTING
        is_tu        TYPE zabaputil_if_bus_ewm_tu=>ty_s_tu
      EXPORTING
        et_link      TYPE zabaputil_if_bus_ewm_tu=>ty_t_bo_tu_dlv
        ev_is_error  TYPE abap_bool
        et_message   TYPE string_table.

    METHODS rows_read
      IMPORTING
        iv_warehouse  TYPE string
      RETURNING
        VALUE(result) TYPE ty_t_row.

    METHODS rows_add
      IMPORTING
        is_row TYPE zcerp_ewm_lash
      RAISING
        cx_static_check.

    "! The mock of the table starts empty
    CLASS-METHODS sample_register.

    METHODS messages_of
      IMPORTING
        it_bapiret    TYPE bapirettab
        iv_default    TYPE string
      RETURNING
        VALUE(result) TYPE string_table.

    CLASS-METHODS plain
      IMPORTING
        iv_value      TYPE clike
      RETURNING
        VALUE(result) TYPE string.

ENDCLASS.


CLASS zcerp_cl_ewm_mob_ship_backend IMPLEMENTATION.

  METHOD zcerp_if_ewm_mob_ship_backend~read_transport.

    DATA lt_tu   TYPE zabaputil_if_bus_ewm_tu=>ty_t_tu.
    DATA lt_link TYPE zabaputil_if_bus_ewm_tu=>ty_t_bo_tu_dlv.

    CLEAR: es_transport, ev_is_error, et_message.

    DATA(lv_value) = plain( iv_value ).
    IF lv_value IS INITIAL.
      RETURN.
    ENDIF.

    units_read( EXPORTING iv_warehouse = iv_warehouse
                IMPORTING et_tu        = lt_tu
                          ev_is_error  = ev_is_error
                          et_message   = et_message ).
    IF ev_is_error = abap_true.
      RETURN.
    ENDIF.

    " the transportation unit or its tour ...
    LOOP AT lt_tu INTO DATA(ls_tu).
      IF plain( ls_tu-tu_num ) = lv_value OR plain( ls_tu-tu_num_ext ) = lv_value.
        DATA(lv_found) = abap_true.
        EXIT.
      ENDIF.
    ENDLOOP.

    " ... or the one a delivery is assigned to
    IF lv_found = abap_false.
      LOOP AT lt_tu INTO ls_tu.
        links_read( EXPORTING is_tu       = ls_tu
                    IMPORTING et_link     = lt_link
                              ev_is_error = ev_is_error
                              et_message  = et_message ).
        IF ev_is_error = abap_true.
          RETURN.
        ENDIF.
        LOOP AT lt_link INTO DATA(ls_link).
          IF plain( ls_link-docno ) = lv_value.
            lv_found = abap_true.
          ENDIF.
        ENDLOOP.
        IF lv_found = abap_true.
          EXIT.
        ENDIF.
      ENDLOOP.
    ENDIF.
    IF lv_found = abap_false.
      RETURN.
    ENDIF.

    es_transport = transport_of( ls_tu ).
    links_read( EXPORTING is_tu       = ls_tu
                IMPORTING et_link     = lt_link
                          ev_is_error = ev_is_error
                          et_message  = et_message ).
    IF ev_is_error = abap_true.
      CLEAR es_transport.
      RETURN.
    ENDIF.
    details_read( EXPORTING iv_warehouse = iv_warehouse
                            it_link      = lt_link
                  CHANGING  cs_transport = es_transport
                            cv_is_error  = ev_is_error
                            ct_message   = et_message ).
    IF ev_is_error = abap_true.
      CLEAR es_transport.
    ENDIF.

  ENDMETHOD.

  METHOD zcerp_if_ewm_mob_ship_backend~read_open.

    DATA lt_tu TYPE zabaputil_if_bus_ewm_tu=>ty_t_tu.

    CLEAR: et_transport, ev_is_error, et_message.

    units_read( EXPORTING iv_warehouse = iv_warehouse
                IMPORTING et_tu        = lt_tu
                          ev_is_error  = ev_is_error
                          et_message   = et_message ).
    LOOP AT lt_tu INTO DATA(ls_tu).
      INSERT transport_of( ls_tu ) INTO TABLE et_transport.
    ENDLOOP.

  ENDMETHOD.

  METHOD zcerp_if_ewm_mob_ship_backend~start_loading.

    DATA lt_bapiret TYPE bapirettab.

    CLEAR: ev_is_error, et_message.
    DATA(lo_tu) = zabaputil_cl_bus_factory=>ewm_tu( ).

    IF to_upper( iv_door ) <> to_upper( is_transport-door ).
      lo_tu->assign_door( EXPORTING iv_lgnum         = iv_warehouse
                                    iv_tu_num        = is_transport-transport
                                    iv_tu_sr_act_num = is_transport-activity
                                    iv_door          = to_upper( iv_door )
                                    iv_commit        = abap_true
                          IMPORTING ev_is_error      = ev_is_error
                                    et_bapiret       = lt_bapiret ).
      IF ev_is_error = abap_true.
        et_message = messages_of( it_bapiret = lt_bapiret
                                  iv_default = |Door { iv_door } could not be assigned| ).
        RETURN.
      ENDIF.
    ENDIF.

    IF iv_vehicle IS NOT INITIAL AND to_upper( iv_vehicle ) <> to_upper( is_transport-vehicle ).
      lo_tu->change( EXPORTING iv_tu_num        = is_transport-transport
                               iv_tu_sr_act_num = is_transport-activity
                               is_tu_data       = VALUE ty_s_plate( lic_plate = to_upper( iv_vehicle ) )
                               iv_commit        = abap_true
                     IMPORTING ev_is_error      = ev_is_error
                               et_bapiret       = lt_bapiret ).
      IF ev_is_error = abap_true.
        et_message = messages_of( it_bapiret = lt_bapiret
                                  iv_default = |The vehicle { iv_vehicle } could not be noted| ).
        RETURN.
      ENDIF.
    ENDIF.

    lo_tu->set_status( EXPORTING iv_tu_num        = is_transport-transport
                                 iv_tu_sr_act_num = is_transport-activity
                                 iv_status        = zcerp_if_ewm_mob_ship_backend=>c_status-loading
                                 iv_commit        = abap_true
                       IMPORTING ev_is_error      = ev_is_error
                                 et_bapiret       = lt_bapiret ).
    IF ev_is_error = abap_true.
      et_message = messages_of( it_bapiret = lt_bapiret
                                iv_default = |The loading of transport { is_transport-transport } could not be started| ).
    ENDIF.

  ENDMETHOD.

  METHOD zcerp_if_ewm_mob_ship_backend~load_hu.

    DATA lt_bapiret TYPE bapirettab.

    CLEAR: ev_is_error, et_message.

    zabaputil_cl_bus_factory=>ewm_hu( )->load( EXPORTING iv_lgnum         = iv_warehouse
                                                         iv_huident       = iv_hu
                                                         iv_tu_num        = is_transport-transport
                                                         iv_tu_sr_act_num = is_transport-activity
                                                         iv_commit        = abap_true
                                               IMPORTING ev_is_error      = ev_is_error
                                                         et_bapiret       = lt_bapiret ).
    et_message = messages_of( it_bapiret = lt_bapiret
                              iv_default = COND #( WHEN ev_is_error = abap_true
                                                   THEN |Handling unit { iv_hu } could not be loaded| ) ).

  ENDMETHOD.

  METHOD zcerp_if_ewm_mob_ship_backend~read_lash.

    CLEAR: et_lash, ev_is_error, et_message.

    DATA(lv_transport) = plain( iv_transport ).
    LOOP AT rows_read( iv_warehouse ) INTO DATA(ls_row).
      IF plain( ls_row-tu_num ) <> lv_transport.
        CONTINUE.
      ENDIF.
      INSERT VALUE #( material   = ls_row-matnr
                      quantity   = ls_row-quantity
                      unit       = ls_row-unit
                      document   = ls_row-mblnr
                      created_by = ls_row-created_by
                      created_at = ls_row-created_at ) INTO TABLE et_lash.
    ENDLOOP.
    SORT et_lash BY created_at.

  ENDMETHOD.

  METHOD zcerp_if_ewm_mob_ship_backend~save_lash.

    DATA lt_bapiret TYPE bapirettab.
    DATA lv_mblnr   TYPE string.

    CLEAR: es_lash, ev_is_error, et_message.

    DATA(ls_row) = VALUE zcerp_ewm_lash( lgnum      = to_upper( iv_warehouse )
                                         tu_num     = zabaputil_cl_util_util_context=>conv_alpha_in(
                                                          iv_value  = plain( iv_transport )
                                                          iv_length = 18 )
                                         lash_id    = zabaputil_cl_util_util_context=>uuid_get_c32( )
                                         matnr      = to_upper( condense( iv_material ) )
                                         quantity   = iv_quantity
                                         unit       = to_upper( condense( iv_unit ) )
                                         created_by = zabaputil_cl_util_util_context=>context_get_user_tech( )
                                         created_at = zabaputil_cl_util_util_context=>time_get_timestampl( ) ).

    IF is_consumption-cost_center IS NOT INITIAL AND is_consumption-plant IS NOT INITIAL.
      DATA(lv_today) = zabaputil_cl_util_util_context=>time_get_date_by_stampl(
                           zabaputil_cl_util_util_context=>time_get_timestampl( ) ).
      DATA(lt_item) = VALUE ty_t_gm_item( ( material   = ls_row-matnr
                                            plant      = to_upper( is_consumption-plant )
                                            stge_loc   = to_upper( is_consumption-stge_loc )
                                            move_type  = c_move_type
                                            entry_qnt  = iv_quantity
                                            entry_uom  = ls_row-unit
                                            costcenter = to_upper( is_consumption-cost_center ) ) ).
      zabaputil_cl_bus_factory=>mm_gmvt( )->create( EXPORTING iv_code     = zabaputil_if_bus_mm_gmvt=>cs_code-goods_issue
                                                              is_header   = VALUE ty_s_gm_header(
                                                                  pstng_date = lv_today
                                                                  doc_date   = lv_today
                                                                  header_txt = |Load securing { plain( iv_transport ) }| )
                                                              it_item     = lt_item
                                                              iv_commit   = abap_true
                                                    IMPORTING ev_mblnr    = lv_mblnr
                                                              ev_is_error = ev_is_error
                                                              et_bapiret  = lt_bapiret ).
      IF ev_is_error = abap_true.
        et_message = messages_of( it_bapiret = lt_bapiret
                                  iv_default = |The consumption of { ls_row-matnr } could not be posted. Nothing saved| ).
        RETURN.
      ENDIF.
      ls_row-mblnr = lv_mblnr.
    ENDIF.

    TRY.
        rows_add( ls_row ).
      CATCH cx_root INTO DATA(lx_error).
        ev_is_error = abap_true.
        INSERT |The load securing material could not be saved: { lx_error->get_text( ) }| INTO TABLE et_message.
        RETURN.
    ENDTRY.

    es_lash = VALUE #( material   = ls_row-matnr
                       quantity   = ls_row-quantity
                       unit       = ls_row-unit
                       document   = ls_row-mblnr
                       created_by = ls_row-created_by
                       created_at = ls_row-created_at ).

  ENDMETHOD.

  METHOD zcerp_if_ewm_mob_ship_backend~finish.

    DATA lt_bapiret TYPE bapirettab.
    DATA lv_error   TYPE abap_bool.

    CLEAR: et_issue, ev_departed, ev_is_error, et_message.
    DATA(lo_tu) = zabaputil_cl_bus_factory=>ewm_tu( ).

    IF is_transport-status <> zcerp_if_ewm_mob_ship_backend=>c_status-loaded.
      lo_tu->set_status( EXPORTING iv_tu_num        = is_transport-transport
                                   iv_tu_sr_act_num = is_transport-activity
                                   iv_status        = zcerp_if_ewm_mob_ship_backend=>c_status-loaded
                                   iv_commit        = abap_true
                         IMPORTING ev_is_error      = ev_is_error
                                   et_bapiret       = lt_bapiret ).
      IF ev_is_error = abap_true.
        et_message = messages_of( it_bapiret = lt_bapiret
                                  iv_default = |The loading of transport { is_transport-transport } could not be ended| ).
        RETURN.
      ENDIF.
    ENDIF.

    " one delivery at a time: a delivery that cannot be posted does not
    " hold back the others
    LOOP AT is_transport-t_delivery INTO DATA(ls_delivery).
      DATA(ls_issue) = VALUE zcerp_if_ewm_mob_ship_backend=>ty_s_issue( delivery = ls_delivery-delivery ).
      IF ls_delivery-goods_issue = zcerp_if_ewm_mob_ship_backend=>c_dlv_status-done.
        INSERT |Goods issue of delivery { ls_delivery-delivery } was posted already| INTO TABLE ls_issue-t_message.
      ELSE.
        zabaputil_cl_bus_factory=>ewm_dlv( )->post_goods_issue( EXPORTING iv_lgnum    = iv_warehouse
                                                                          it_docno    = VALUE #( ( ls_delivery-delivery ) )
                                                                          iv_commit   = abap_true
                                                                IMPORTING ev_is_error = lv_error
                                                                          et_bapiret  = lt_bapiret ).
        ls_issue-is_error  = lv_error.
        ls_issue-t_message = messages_of( it_bapiret = lt_bapiret
                                          iv_default = COND #( WHEN lv_error = abap_true
                                                               THEN |The goods issue of delivery { ls_delivery-delivery } failed|
                                                               ELSE |Goods issue of delivery { ls_delivery-delivery } posted| ) ).
        IF lv_error = abap_true.
          ev_is_error = abap_true.
        ENDIF.
      ENDIF.
      INSERT ls_issue INTO TABLE et_issue.
    ENDLOOP.
    IF ev_is_error = abap_true.
      RETURN.
    ENDIF.

    lo_tu->set_status( EXPORTING iv_tu_num        = is_transport-transport
                                 iv_tu_sr_act_num = is_transport-activity
                                 iv_status        = zcerp_if_ewm_mob_ship_backend=>c_status-departed
                                 iv_commit        = abap_true
                       IMPORTING ev_is_error      = ev_is_error
                                 et_bapiret       = lt_bapiret ).
    IF ev_is_error = abap_true.
      et_message = messages_of( it_bapiret = lt_bapiret
                                iv_default = |Transport { is_transport-transport } could not be set to departed| ).
      RETURN.
    ENDIF.
    ev_departed = abap_true.

  ENDMETHOD.

  METHOD units_read.

    DATA lt_bapiret TYPE bapirettab.

    CLEAR: et_tu, ev_is_error, et_message.

    zabaputil_cl_bus_factory=>ewm_tu( )->read_list( EXPORTING iv_lgnum    = iv_warehouse
                                                              iv_max_rows = c_max_rows
                                                    IMPORTING et_data     = et_tu
                                                              ev_is_error = ev_is_error
                                                              et_bapiret  = lt_bapiret ).
    IF ev_is_error = abap_true.
      et_message = messages_of( it_bapiret = lt_bapiret
                                iv_default = |The transports of warehouse { iv_warehouse } could not be read| ).
      RETURN.
    ENDIF.

    DELETE et_tu WHERE act_dir <> zabaputil_if_bus_ewm_tu=>cs_direction-outbound
                    OR status = zabaputil_if_bus_ewm_tu=>cs_status-departed.

  ENDMETHOD.

  METHOD links_read.

    DATA lt_bapiret TYPE bapirettab.

    CLEAR: et_link, ev_is_error, et_message.

    zabaputil_cl_bus_factory=>ewm_tu( )->read_deliveries( EXPORTING iv_tu_num        = is_tu-tu_num
                                                                    iv_tu_sr_act_num = is_tu-tu_sr_act_num
                                                          IMPORTING et_deliveries    = et_link
                                                                    ev_is_error      = ev_is_error
                                                                    et_bapiret       = lt_bapiret ).
    IF ev_is_error = abap_true.
      et_message = messages_of( it_bapiret = lt_bapiret
                                iv_default = |The deliveries of transport { plain( is_tu-tu_num ) } could not be read| ).
    ENDIF.

  ENDMETHOD.

  METHOD transport_of.

    result = VALUE #( transport  = plain( is_tu-tu_num )
                      activity   = is_tu-tu_sr_act_num
                      external   = condense( is_tu-tu_num_ext )
                      carrier    = condense( is_tu-tsp )
                      door       = condense( is_tu-door )
                      vehicle    = condense( is_tu-lic_plate )
                      status     = condense( is_tu-status )
                      start_plan = is_tu-start_plan ).

  ENDMETHOD.

  METHOD details_read.

    DATA lt_docno   TYPE string_table.
    DATA lt_status  TYPE zabaputil_if_bus_ewm_dlv=>ty_t_dlv_status.
    DATA lt_ref     TYPE zabaputil_if_bus_ewm_hu=>ty_t_huref.
    DATA lt_hu      TYPE zabaputil_if_bus_ewm_hu=>ty_t_huhdr.
    DATA lt_range   TYPE zabaputil_cl_util_util_context=>ty_t_range.
    DATA lt_bapiret TYPE bapirettab.

    " the deliveries: the rows without a handling unit
    LOOP AT it_link INTO DATA(ls_link) WHERE huident IS INITIAL.
      DATA(lv_delivery) = plain( ls_link-docno ).
      IF line_exists( cs_transport-t_delivery[ delivery = lv_delivery ] ).
        CONTINUE.
      ENDIF.
      INSERT VALUE #( delivery = lv_delivery
                      doc_id   = |{ ls_link-docid }| ) INTO TABLE cs_transport-t_delivery.
      INSERT condense( ls_link-docno ) INTO TABLE lt_docno.
      INSERT VALUE #( sign = 'I' option = 'EQ' low = |{ ls_link-docid }| ) INTO TABLE lt_range.
    ENDLOOP.
    IF lt_docno IS INITIAL.
      RETURN.
    ENDIF.

    DATA(lo_dlv) = zabaputil_cl_bus_factory=>ewm_dlv( ).
    lo_dlv->read_out_status_list( EXPORTING it_docno    = lt_docno
                                  IMPORTING et_data     = lt_status
                                            ev_is_error = cv_is_error
                                            et_bapiret  = lt_bapiret ).
    IF cv_is_error = abap_true.
      ct_message = messages_of( it_bapiret = lt_bapiret
                                iv_default = `The status of the deliveries could not be read` ).
      RETURN.
    ENDIF.

    LOOP AT cs_transport-t_delivery ASSIGNING FIELD-SYMBOL(<ls_delivery>).
      LOOP AT lt_status INTO DATA(ls_status).
        IF |{ ls_status-docid }| <> <ls_delivery>-doc_id.
          CONTINUE.
        ENDIF.
        CASE ls_status-status_type.
          WHEN zabaputil_if_bus_ewm_dlv=>cs_status_type-picking.
            <ls_delivery>-picking = ls_status-status_value.
          WHEN zabaputil_if_bus_ewm_dlv=>cs_status_type-loading.
            <ls_delivery>-loading = ls_status-status_value.
          WHEN zabaputil_if_bus_ewm_dlv=>cs_status_type-goods_issue.
            <ls_delivery>-goods_issue = ls_status-status_value.
        ENDCASE.
      ENDLOOP.
      " an error reading the attachments leaves the note unsigned and unknown
      zabaputil_cl_bus_factory=>ca_attach( )->read_list(
        EXPORTING iv_object_type = zcerp_cl_ewm_sign_source_live=>c_gos_type
                  iv_object_key  = <ls_delivery>-doc_id
        IMPORTING et_data        = DATA(lt_attach)
                  ev_is_error    = DATA(lv_attach_error) ).
      IF lv_attach_error = abap_false.
        <ls_delivery>-signed       = zcerp_cl_ewm_sign_source_live=>is_signed( lt_attach ).
        <ls_delivery>-signed_known = abap_true.
      ENDIF.
    ENDLOOP.

    " the handling units of the deliveries
    DATA(lo_hu) = zabaputil_cl_bus_factory=>ewm_hu( ).
    lo_hu->read_refs_list( EXPORTING it_docid    = lt_range
                           IMPORTING et_data     = lt_ref
                                     ev_is_error = cv_is_error
                                     et_bapiret  = lt_bapiret ).
    IF cv_is_error = abap_true.
      ct_message = messages_of( it_bapiret = lt_bapiret
                                iv_default = `The handling units of the deliveries could not be read` ).
      RETURN.
    ENDIF.
    IF lt_ref IS INITIAL.
      RETURN.
    ENDIF.

    DATA(lt_selopt) = VALUE zabaputil_cl_util_util_context=>ty_t_filter_multi(
                                ( name    = `GUID_HU`
                                  t_range = VALUE #( FOR ls_ref IN lt_ref
                                                     ( sign = 'I' option = 'EQ' low = |{ ls_ref-guid_hu }| ) ) ) ).
    lo_hu->read_list( EXPORTING iv_lgnum    = iv_warehouse
                                it_selopt   = lt_selopt
                      IMPORTING et_data     = lt_hu
                                ev_is_error = cv_is_error
                                et_bapiret  = lt_bapiret ).
    IF cv_is_error = abap_true.
      ct_message = messages_of( it_bapiret = lt_bapiret
                                iv_default = `The handling units of the deliveries could not be read` ).
      RETURN.
    ENDIF.

    LOOP AT lt_ref INTO DATA(ls_hu_ref).
      READ TABLE lt_hu INTO DATA(ls_hu) WITH KEY guid_hu = ls_hu_ref-guid_hu.
      IF sy-subrc <> 0.
        CONTINUE.
      ENDIF.
      DATA(lv_hu) = condense( zabaputil_cl_util_util_context=>conv_alpha_out( ls_hu-huident ) ).
      IF line_exists( cs_transport-t_hu[ hu = lv_hu ] ).
        CONTINUE.
      ENDIF.
      DATA(lv_doc_id) = |{ ls_hu_ref-docid }|.
      READ TABLE cs_transport-t_delivery INTO DATA(ls_delivery) WITH KEY doc_id = lv_doc_id.
      IF sy-subrc <> 0.
        CONTINUE.
      ENDIF.
      DATA(lv_loaded) = abap_false.
      LOOP AT it_link INTO ls_link WHERE huident IS NOT INITIAL.
        IF plain( ls_link-huident ) = plain( lv_hu ).
          lv_loaded = abap_true.
        ENDIF.
      ENDLOOP.
      INSERT VALUE #( hu       = lv_hu
                      delivery = ls_delivery-delivery
                      loaded   = lv_loaded ) INTO TABLE cs_transport-t_hu.
    ENDLOOP.
    SORT cs_transport-t_hu BY delivery hu.

  ENDMETHOD.

  METHOD rows_read.

    sample_register( ).
    zabaputil_cl_bus_factory=>ca_table( )->read(
      EXPORTING iv_table    = c_table
                it_selopt   = VALUE #( ( name    = `LGNUM`
                                         t_range = VALUE #( ( sign = `I` option = `EQ` low = to_upper( iv_warehouse ) ) ) ) )
      IMPORTING et_data     = result
                ev_is_error = DATA(lv_error) ).
    IF lv_error = abap_true.
      CLEAR result.
      RETURN.
    ENDIF.
    SORT result BY lgnum tu_num lash_id.

  ENDMETHOD.

  METHOD rows_add.

    DATA lt_known TYPE ty_t_row.

    sample_register( ).
    zabaputil_cl_bus_factory=>ca_table( )->read(
      EXPORTING iv_table    = c_table
                it_selopt   = VALUE #( ( name    = `LGNUM`
                                         t_range = VALUE #( ( sign = `I` option = `EQ` low = is_row-lgnum ) ) )
                                       ( name    = `TU_NUM`
                                         t_range = VALUE #( ( sign = `I` option = `EQ` low = is_row-tu_num ) ) )
                                       ( name    = `LASH_ID`
                                         t_range = VALUE #( ( sign = `I` option = `EQ` low = is_row-lash_id ) ) ) )
                iv_max_rows = 1
      IMPORTING et_data     = lt_known
                ev_is_error = DATA(lv_error)
                et_bapiret  = DATA(lt_bapiret) ).
    IF lv_error = abap_false AND lt_known IS NOT INITIAL.
      RAISE EXCEPTION TYPE z2ui5_cx_mob_error
        EXPORTING
          text = `The line already exists`.
    ENDIF.
    IF lv_error = abap_false.
      zabaputil_cl_bus_factory=>ca_table( )->modify( EXPORTING iv_table    = c_table
                                                               it_data     = VALUE ty_t_row( ( is_row ) )
                                                               iv_commit   = abap_true
                                                     IMPORTING ev_is_error = lv_error
                                                               et_bapiret  = lt_bapiret ).
    ENDIF.
    IF lv_error = abap_true.
      RAISE EXCEPTION TYPE z2ui5_cx_mob_error
        EXPORTING
          text = concat_lines_of( table = zabaputil_cl_util_util_context=>msg_get_texts( lt_bapiret )
                                  sep   = ` ` ).
    ENDIF.

  ENDMETHOD.

  METHOD sample_register.

    zabaputil_cl_bus_mock=>table_sample_set( iv_table = c_table
                                             it_key   = VALUE #( ( `LGNUM` ) ( `TU_NUM` ) ( `LASH_ID` ) )
                                             it_data  = VALUE ty_t_row( ) ).

  ENDMETHOD.

  METHOD messages_of.

    result = zabaputil_cl_util_util_context=>msg_get_texts( it_bapiret ).
    IF result IS INITIAL AND iv_default IS NOT INITIAL.
      INSERT iv_default INTO TABLE result.
    ENDIF.

  ENDMETHOD.

  METHOD plain.

    result = to_upper( condense( zabaputil_cl_util_util_context=>conv_alpha_out( iv_value ) ) ).
    SHIFT result LEFT DELETING LEADING `0`.

  ENDMETHOD.

ENDCLASS.
