"! <p class="shorttext synchronized" lang="en">Mobile EWM setup - access paths of the system</p>
"!
"! The sample paths come from zcerp_ewm_mob_acc. A path is tested as follows.
"! <ul>
"! <li>LOCAL - the description of the warehouse number is read through
"! business-api (zabaputil_if_bus_ewm_cust=>read_warehouse_text on
"! /SCWM/T300T): found, the EWM of the own system knows the warehouse</li>
"! <li>RFC - the destination is pinged (business-api
"! zabaputil_if_bus_ca_dest=>ping, RFC_PING). business-api has no
"! RFC path yet: the scanner app reads only the own system, the test says
"! whether the destination answers</li>
"! </ul>
"! The table is reached through zabaputil_if_bus_ca_table. In the mock of
"! business-api it starts with sample_paths( ): W100 in the own system and a
"! decentralized warehouse W200 behind a destination no system has got.
"! Not confirmed on a system.
CLASS zcerp_cl_ewm_cfg_source_live DEFINITION
  PUBLIC
  FINAL
  CREATE PUBLIC.

  PUBLIC SECTION.
    INTERFACES zcerp_if_ewm_cfg_source.

    "! The paths of the sample data
    CLASS-METHODS sample_paths
      RETURNING
        VALUE(result) TYPE zcerp_if_ewm_cfg_source=>ty_t_access.

    "! the table of the access paths
    CONSTANTS c_table TYPE string VALUE `ZCERP_EWM_MOB_ACC`.

  PROTECTED SECTION.
  PRIVATE SECTION.
    TYPES ty_t_row TYPE STANDARD TABLE OF zcerp_ewm_mob_acc WITH EMPTY KEY.

    "! The mock of the table starts with sample_paths( )
    CLASS-METHODS sample_register.
ENDCLASS.


CLASS zcerp_cl_ewm_cfg_source_live IMPLEMENTATION.

  METHOD zcerp_if_ewm_cfg_source~access_read.

    DATA lt_row TYPE ty_t_row.

    CLEAR: paths, messages.

    sample_register( ).
    zabaputil_cl_bus_factory=>ca_table( )->read( EXPORTING iv_table    = c_table
                                                 IMPORTING et_data     = lt_row
                                                           ev_is_error = DATA(lv_error)
                                                           et_bapiret  = DATA(lt_bapiret) ).
    IF lv_error = abap_true.
      messages = zabaputil_cl_util_util_context=>msg_get_texts( lt_bapiret ).
      RETURN.
    ENDIF.
    SORT lt_row BY lgnum.

    LOOP AT lt_row INTO DATA(ls_row).
      INSERT VALUE #( warehouse   = condense( ls_row-lgnum )
                      kind        = COND #( WHEN ls_row-access_kind IS INITIAL
                                            THEN zcerp_if_ewm_cfg_source=>cs_kind-local
                                            ELSE to_upper( condense( ls_row-access_kind ) ) )
                      destination = condense( ls_row-rfc_dest )
                      text        = condense( ls_row-acc_text ) ) INTO TABLE paths.
    ENDLOOP.
    IF paths IS INITIAL.
      INSERT `No access path set up - every warehouse is read in the own system.` INTO TABLE messages.
    ENDIF.

  ENDMETHOD.

  METHOD zcerp_if_ewm_cfg_source~access_test.

    DATA lt_bapiret TYPE zabaputil_cl_util_util_context=>ty_t_bapiret.

    CLEAR: is_ok, text.

    DATA(lv_warehouse) = to_upper( condense( access-warehouse ) ).
    DATA(lv_kind) = COND string( WHEN access-kind IS INITIAL
                                 THEN zcerp_if_ewm_cfg_source=>cs_kind-local
                                 ELSE to_upper( condense( access-kind ) ) ).

    CASE lv_kind.
      WHEN zcerp_if_ewm_cfg_source=>cs_kind-local.
        zabaputil_cl_bus_factory=>ewm_cust( )->read_warehouse_text( EXPORTING iv_lgnum   = lv_warehouse
                                                                    IMPORTING es_text    = DATA(ls_text)
                                                                              et_bapiret = lt_bapiret ).
        IF ls_text-lnumt IS INITIAL.
          text = |Warehouse { lv_warehouse } is not known in the own system. | &&
                 concat_lines_of( table = zabaputil_cl_util_util_context=>msg_get_texts( lt_bapiret )
                                  sep   = ` ` ).
          text = condense( text ).
          RETURN.
        ENDIF.
        is_ok = abap_true.
        text  = |Warehouse { lv_warehouse } ({ condense( ls_text-lnumt ) }) reached in the own system.|.

      WHEN zcerp_if_ewm_cfg_source=>cs_kind-rfc.
        DATA(lv_destination) = condense( access-destination ).
        IF lv_destination IS INITIAL.
          text = |Warehouse { lv_warehouse }: no RFC destination given.|.
          RETURN.
        ENDIF.
        zabaputil_cl_bus_factory=>ca_dest( )->ping( EXPORTING iv_destination = lv_destination
                                                    IMPORTING ev_is_error    = DATA(lv_error)
                                                              et_bapiret     = lt_bapiret ).
        IF lv_error = abap_true.
          text = |Destination { lv_destination } not reachable: | &&
                 concat_lines_of( table = zabaputil_cl_util_util_context=>msg_get_texts( lt_bapiret )
                                  sep   = ` ` ).
          RETURN.
        ENDIF.
        is_ok = abap_true.
        text  = |Destination { lv_destination } answers. The scanner app still reads warehouse { lv_warehouse } | &&
                `in the own system: business-api has no RFC path.`.

      WHEN OTHERS.
        text = |Warehouse { lv_warehouse }: unknown access kind "{ lv_kind }" - LOCAL or RFC.|.
    ENDCASE.

  ENDMETHOD.

  METHOD sample_paths.

    result = VALUE #( ( warehouse   = `W100`
                        kind        = zcerp_if_ewm_cfg_source=>cs_kind-local
                        text        = `Central warehouse in the own system` )
                      ( warehouse   = `W200`
                        kind        = zcerp_if_ewm_cfg_source=>cs_kind-rfc
                        destination = `EWM_W200`
                        text        = `Remote warehouse with decentralized EWM` ) ).

  ENDMETHOD.

  METHOD sample_register.

    DATA lt_row TYPE ty_t_row.

    LOOP AT sample_paths( ) INTO DATA(ls_path).
      INSERT VALUE #( lgnum       = ls_path-warehouse
                      access_kind = ls_path-kind
                      rfc_dest    = ls_path-destination
                      acc_text    = ls_path-text ) INTO TABLE lt_row.
    ENDLOOP.
    zabaputil_cl_bus_mock=>table_sample_set( iv_table = c_table
                                             it_key   = VALUE #( ( `LGNUM` ) )
                                             it_data  = lt_row ).

  ENDMETHOD.

ENDCLASS.
