"! <p class="shorttext synchronized" lang="en">Organizational structure - business-api</p>
"!
"! Reads the organization through business-api: company codes (T001),
"! valuation areas (T001K - the company code of a plant), plants (T001W)
"! and storage locations (T001L) with zabaputil_if_bus_ca_org, the
"! storage locations an EWM warehouse manages (/SCWM/TMAPSTLOC), the
"! description of the warehouse (/SCWM/T300T) with
"! zabaputil_if_bus_ewm_cust and its resources (/SCWM/RSRC) with
"! zabaputil_if_bus_ewm_rsrc, the users of the system with
"! zabaputil_if_bus_ca_user=>read_list. A system without EWM has no warehouses:
"! then the organization ends with the storage locations. Not confirmed on
"! a system.
CLASS zcerp_cl_99_org_source_live DEFINITION
  PUBLIC
  FINAL
  CREATE PUBLIC.

  PUBLIC SECTION.
    INTERFACES zcerp_if_99_org_source.

    "! At most that many rows of a list are read
    CONSTANTS c_max_rows TYPE i VALUE 5000.

  PROTECTED SECTION.
  PRIVATE SECTION.
    METHODS ewm_read
      CHANGING
        locations  TYPE zcerp_if_99_org_source=>ty_t_location
        warehouses TYPE zcerp_if_99_org_source=>ty_t_warehouse
        resources  TYPE zcerp_if_99_org_source=>ty_t_resource
        messages   TYPE string_table.
ENDCLASS.


CLASS zcerp_cl_99_org_source_live IMPLEMENTATION.

  METHOD zcerp_if_99_org_source~org_read.

    DATA lt_bapiret TYPE zabaputil_cl_util_util_context=>ty_t_bapiret.
    DATA lv_error   TYPE abap_bool.

    CLEAR: companies, plants, locations, warehouses, resources, messages.

    DATA(lo_org) = zabaputil_cl_bus_factory=>ca_org( ).

    lo_org->read_company_codes_list( EXPORTING iv_max_rows = c_max_rows
                                     IMPORTING et_t001     = DATA(lt_t001)
                                               ev_is_error = lv_error
                                               et_bapiret  = lt_bapiret ).
    IF lv_error = abap_true.
      INSERT LINES OF zabaputil_cl_util_util_context=>msg_get_texts( lt_bapiret ) INTO TABLE messages.
    ENDIF.
    LOOP AT lt_t001 INTO DATA(ls_t001).
      INSERT VALUE #( company  = condense( ls_t001-bukrs )
                      name     = condense( ls_t001-butxt )
                      city     = condense( ls_t001-ort01 )
                      country  = condense( ls_t001-land1 )
                      currency = condense( ls_t001-waers ) ) INTO TABLE companies.
    ENDLOOP.

    lo_org->read_valuation_areas_list( EXPORTING iv_max_rows = c_max_rows
                                       IMPORTING et_t001k    = DATA(lt_t001k)
                                                 ev_is_error = lv_error
                                                 et_bapiret  = lt_bapiret ).
    IF lv_error = abap_true.
      INSERT LINES OF zabaputil_cl_util_util_context=>msg_get_texts( lt_bapiret ) INTO TABLE messages.
    ENDIF.

    lo_org->read_plants_list( EXPORTING iv_max_rows = c_max_rows
                              IMPORTING et_t001w    = DATA(lt_t001w)
                                        ev_is_error = lv_error
                                        et_bapiret  = lt_bapiret ).
    IF lv_error = abap_true.
      INSERT LINES OF zabaputil_cl_util_util_context=>msg_get_texts( lt_bapiret ) INTO TABLE messages.
    ENDIF.
    LOOP AT lt_t001w INTO DATA(ls_t001w).
      INSERT VALUE #( plant   = condense( ls_t001w-werks )
                      name    = condense( ls_t001w-name1 )
                      street  = condense( ls_t001w-stras )
                      city    = condense( |{ ls_t001w-pstlz } { ls_t001w-ort01 }| )
                      country = condense( ls_t001w-land1 )
                      company = condense( VALUE #( lt_t001k[ bwkey = ls_t001w-bwkey ]-bukrs OPTIONAL ) ) )
             INTO TABLE plants.
    ENDLOOP.

    lo_org->read_storage_locs_list( EXPORTING iv_max_rows = c_max_rows
                                    IMPORTING et_t001l    = DATA(lt_t001l)
                                              ev_is_error = lv_error
                                              et_bapiret  = lt_bapiret ).
    IF lv_error = abap_true.
      INSERT LINES OF zabaputil_cl_util_util_context=>msg_get_texts( lt_bapiret ) INTO TABLE messages.
    ENDIF.
    LOOP AT lt_t001l INTO DATA(ls_t001l).
      INSERT VALUE #( plant    = condense( ls_t001l-werks )
                      location = condense( ls_t001l-lgort )
                      name     = condense( ls_t001l-lgobe ) ) INTO TABLE locations.
    ENDLOOP.

    " EWM may not be installed - the organization ends with the storage locations then
    TRY.
        ewm_read( CHANGING locations  = locations
                           warehouses = warehouses
                           resources  = resources
                           messages   = messages ).
      CATCH cx_root.
        CLEAR: warehouses, resources.
    ENDTRY.

  ENDMETHOD.

  METHOD ewm_read.

    DATA lt_bapiret TYPE zabaputil_cl_util_util_context=>ty_t_bapiret.
    DATA lv_error   TYPE abap_bool.

    DATA(lo_cust) = zabaputil_cl_bus_factory=>ewm_cust( ).
    lo_cust->read_storage_location_map( IMPORTING et_mapping  = DATA(lt_map)
                                                  ev_is_error = lv_error
                                                  et_bapiret  = lt_bapiret ).
    IF lv_error = abap_true.
      INSERT LINES OF zabaputil_cl_util_util_context=>msg_get_texts( lt_bapiret ) INTO TABLE messages.
      RETURN.
    ENDIF.

    LOOP AT lt_map INTO DATA(ls_map).
      DATA(lv_warehouse) = condense( CONV string( ls_map-lgnum ) ).
      DATA(lv_plant)     = condense( CONV string( ls_map-plant ) ).
      DATA(lv_location)  = condense( CONV string( ls_map-stge_loc ) ).
      LOOP AT locations ASSIGNING FIELD-SYMBOL(<ls_location>) WHERE plant = lv_plant AND location = lv_location.
        <ls_location>-warehouse = lv_warehouse.
      ENDLOOP.
      IF line_exists( warehouses[ warehouse = lv_warehouse ] ).
        CONTINUE.
      ENDIF.

      " a warehouse without a description is named by its number
      lo_cust->read_warehouse_text( EXPORTING iv_lgnum = ls_map-lgnum
                                    IMPORTING es_text  = DATA(ls_text) ).
      INSERT VALUE #( warehouse = lv_warehouse
                      name      = condense( ls_text-lnumt ) ) INTO TABLE warehouses.

      zabaputil_cl_bus_factory=>ewm_rsrc( )->read_list( EXPORTING iv_lgnum    = ls_map-lgnum
                                                                  iv_max_rows = c_max_rows
                                                        IMPORTING et_data     = DATA(lt_rsrc)
                                                                  ev_is_error = lv_error
                                                                  et_bapiret  = lt_bapiret ).
      IF lv_error = abap_true.
        INSERT LINES OF zabaputil_cl_util_util_context=>msg_get_texts( lt_bapiret ) INTO TABLE messages.
      ENDIF.
      LOOP AT lt_rsrc INTO DATA(ls_rsrc).
        INSERT VALUE #( warehouse = lv_warehouse
                        resource  = condense( ls_rsrc-rsrc )
                        type      = condense( ls_rsrc-rsrc_type )
                        group     = condense( ls_rsrc-rsrc_grp )
                        queue     = condense( ls_rsrc-queue )
                        user      = condense( ls_rsrc-user_name ) ) INTO TABLE resources.
      ENDLOOP.
    ENDLOOP.

  ENDMETHOD.

  METHOD zcerp_if_99_org_source~users_read.

    DATA lt_bapiret TYPE zabaputil_cl_util_util_context=>ty_t_bapiret.
    DATA lv_error   TYPE abap_bool.

    CLEAR: users, messages.

    zabaputil_cl_bus_factory=>ca_user( )->read_list( EXPORTING iv_max_rows = c_max_rows
                                                     IMPORTING et_data     = DATA(lt_user)
                                                               ev_is_error = lv_error
                                                               et_bapiret  = lt_bapiret ).
    IF lv_error = abap_true.
      messages = zabaputil_cl_util_util_context=>msg_get_texts( lt_bapiret ).
      RETURN.
    ENDIF.

    LOOP AT lt_user INTO DATA(ls_user).
      INSERT VALUE #( user = condense( ls_user-user_name )
                      name = condense( ls_user-fullname ) ) INTO TABLE users.
    ENDLOOP.
    SORT users BY user.

  ENDMETHOD.

ENDCLASS.
