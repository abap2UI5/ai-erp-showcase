"! <p class="shorttext synchronized" lang="en">External warehouse - deliveries of the system</p>
"!
"! The provider of the logged-on user comes from the table zcerp_ewm_ext
"! (user, shipping point, partner), maintained in the setup of the mobile
"! solution (zcerp_cl_ewm_cfg_app). The user sees only the deliveries of
"! that shipping point: the outbound deliveries with their ship-to, their
"! names and their goods issue status come from the delivery rework source
"! of SD (zcerp_cl_sd_dlv_source_live, business-api); the delivery category
"! of the header (zabaputil_if_bus_sd_dlv=>read_list, field vbtyp, 7 =
"! inbound) tells the inbound deliveries apart. Items, picked quantities and
"! the goods issue go through the same SD source - each posting commits.
"!
"! The table is reached through zabaputil_if_bus_ca_table. In the mock of
"! business-api it starts with the logged-on user at the sample provider,
"! shipping point 2000 (sample_provider). The mock has no inbound deliveries; the partner of
"! the table is not yet checked against the partners of the delivery
"! (zabaputil_if_bus_ca_partner=>read_object_partners_list).
"! Not confirmed on a system.
CLASS zcerp_cl_ewm_ext_source_live DEFINITION
  PUBLIC
  FINAL
  CREATE PUBLIC.

  PUBLIC SECTION.
    INTERFACES zcerp_if_ewm_ext_source.
    INTERFACES zabaputil_if_bus_ca_table_smp.

    "! the table of the providers of the users
    CONSTANTS c_table TYPE string VALUE `ZCERP_EWM_EXT`.

    "! The provider of the sample data
    CLASS-METHODS sample_provider
      RETURNING
        VALUE(result) TYPE zcerp_if_ewm_ext_source=>ty_s_provider.

    "! The list stops at that many deliveries
    CONSTANTS c_max_rows TYPE i VALUE 500.

  PROTECTED SECTION.
  PRIVATE SECTION.
    "! The delivery category of an inbound delivery
    CONSTANTS c_vbtyp_inbound TYPE string VALUE `7`.

    TYPES ty_t_row TYPE STANDARD TABLE OF zcerp_ewm_ext WITH EMPTY KEY.

    "! The mock of the table starts with the logged-on user at sample_provider( )
    METHODS sample_register.
ENDCLASS.


CLASS zcerp_cl_ewm_ext_source_live IMPLEMENTATION.

  METHOD zcerp_if_ewm_ext_source~provider_read.

    DATA lt_row TYPE ty_t_row.

    CLEAR: provider, messages.

    DATA(lv_user) = to_upper( zabaputil_cl_util_util_context=>context_get_user_tech( ) ).
    sample_register( ).
    zabaputil_cl_bus_factory=>ca_table( )->read( EXPORTING iv_table    = c_table
                                                           it_selopt   = VALUE #( ( name    = `USER_NAME`
                                                                                    t_range = VALUE #( ( sign   = `I`
                                                                                                         option = `EQ`
                                                                                                         low    = lv_user ) ) ) )
                                                           iv_max_rows = 1
                                                 IMPORTING et_data     = lt_row
                                                           ev_is_error = DATA(lv_error)
                                                           et_bapiret  = DATA(lt_bapiret) ).
    IF lv_error = abap_true.
      messages = zabaputil_cl_util_util_context=>msg_get_texts( lt_bapiret ).
      RETURN.
    ENDIF.
    DATA(ls_row) = VALUE #( lt_row[ 1 ] OPTIONAL ).
    IF ls_row-vstel IS INITIAL.
      INSERT |User { lv_user } is not assigned to a logistics provider (table ZCERP_EWM_EXT).| INTO TABLE messages.
      RETURN.
    ENDIF.

    provider = VALUE #( user           = lv_user
                        shipping_point = condense( ls_row-vstel )
                        partner        = zabaputil_cl_util_util_context=>conv_alpha_out( ls_row-partner )
                        text           = condense( ls_row-ext_text ) ).

  ENDMETHOD.

  METHOD zcerp_if_ewm_ext_source~deliveries_read.

    DATA lt_vstel TYPE zabaputil_cl_util_util_context=>ty_t_range.
    DATA lv_error TYPE abap_bool.

    CLEAR: deliveries, messages.

    IF shipping_point IS INITIAL.
      INSERT `No shipping point - without a logistics provider there are no deliveries.` INTO TABLE messages.
      RETURN.
    ENDIF.
    lt_vstel = VALUE #( ( sign = `I` option = `EQ` low = to_upper( shipping_point ) ) ).

    " the headers: which delivery is an inbound one
    zabaputil_cl_bus_factory=>sd_dlv( )->read_list( EXPORTING it_vstel    = lt_vstel
                                                              iv_max_rows = c_max_rows
                                                    IMPORTING et_likp     = DATA(lt_likp)
                                                              ev_is_error = lv_error
                                                              et_bapiret  = DATA(lt_bapiret) ).
    IF lv_error = abap_true.
      messages = zabaputil_cl_util_util_context=>msg_get_texts( lt_bapiret ).
      RETURN.
    ENDIF.

    " names and goods issue status as the delivery rework reads them
    DATA(li_sd) = CAST zcerp_if_sd_dlv_source( NEW zcerp_cl_sd_dlv_source_live( ) ).
    li_sd->deliveries_read( EXPORTING filter     = VALUE #( shipping_point = lt_vstel )
                            IMPORTING deliveries = DATA(lt_sd)
                                      messages   = messages ).

    LOOP AT lt_likp INTO DATA(ls_likp).
      DATA(lv_delivery) = zabaputil_cl_util_util_context=>conv_alpha_out( ls_likp-vbeln ).
      DATA(ls_sd) = VALUE #( lt_sd[ delivery = lv_delivery ] OPTIONAL ).
      DATA(lv_inbound) = xsdbool( condense( ls_likp-vbtyp ) = c_vbtyp_inbound ).
      INSERT VALUE #( delivery      = lv_delivery
                      direction     = COND #( WHEN lv_inbound = abap_true
                                              THEN zcerp_if_ewm_ext_source=>cs_direction-inbound
                                              ELSE zcerp_if_ewm_ext_source=>cs_direction-outbound )
                      delivery_type = condense( ls_likp-lfart )
                      partner       = zabaputil_cl_util_util_context=>conv_alpha_out(
                                          COND #( WHEN lv_inbound = abap_true THEN ls_likp-lifnr ELSE ls_likp-kunnr ) )
                      partner_name  = ls_sd-ship_to_name
                      date          = COND #( WHEN lv_inbound = abap_true THEN ls_likp-lfdat ELSE ls_likp-wadat )
                      gi_status     = COND #( WHEN ls_sd-gi_status IS NOT INITIAL
                                              THEN ls_sd-gi_status
                                              ELSE condense( ls_likp-wbstk ) ) ) INTO TABLE deliveries.
    ENDLOOP.
    SORT deliveries BY direction date delivery.
    IF lines( lt_likp ) >= c_max_rows.
      INSERT |There are more than { c_max_rows } deliveries - the list is incomplete.| INTO TABLE messages.
    ENDIF.

  ENDMETHOD.

  METHOD zcerp_if_ewm_ext_source~items_read.

    CLEAR: items, messages.

    DATA(li_sd) = CAST zcerp_if_sd_dlv_source( NEW zcerp_cl_sd_dlv_source_live( ) ).
    li_sd->delivery_read( EXPORTING delivery = delivery
                          IMPORTING items    = items
                                    messages = messages ).

  ENDMETHOD.

  METHOD zcerp_if_ewm_ext_source~pick_confirm.

    CLEAR: messages, error.

    DATA(li_sd) = CAST zcerp_if_sd_dlv_source( NEW zcerp_cl_sd_dlv_source_live( ) ).
    li_sd->pick_change( EXPORTING delivery = delivery
                                  item     = item
                                  picked   = picked
                                  unit     = unit
                        IMPORTING messages = messages
                                  error    = error ).

  ENDMETHOD.

  METHOD zcerp_if_ewm_ext_source~goods_issue_post.

    CLEAR: messages, error.

    DATA(li_sd) = CAST zcerp_if_sd_dlv_source( NEW zcerp_cl_sd_dlv_source_live( ) ).
    li_sd->goods_issue_post( EXPORTING delivery = delivery
                             IMPORTING messages = messages
                                       error    = error ).

  ENDMETHOD.

  METHOD zabaputil_if_bus_ca_table_smp~rows.

    DATA lr_rows TYPE REF TO ty_t_row.

    DATA(ls_provider) = sample_provider( ).
    CREATE DATA lr_rows.
    INSERT VALUE #( user_name = to_upper( ls_provider-user )
                    vstel     = ls_provider-shipping_point
                    partner   = zabaputil_cl_util_util_context=>conv_alpha_in( ls_provider-partner )
                    ext_text  = ls_provider-text ) INTO TABLE lr_rows->*.
    result = lr_rows.

  ENDMETHOD.

  METHOD sample_register.

    zabaputil_cl_bus_mock=>table_sample_lazy( iv_table  = c_table
                                              it_key    = VALUE #( ( `USER_NAME` ) )
                                              io_sample = me ).

  ENDMETHOD.

  METHOD sample_provider.

    result = VALUE #( user           = zabaputil_cl_util_util_context=>context_get_user_tech( )
                      shipping_point = `2000`
                      partner        = `500100`
                      text           = `Carrier 003` ).

  ENDMETHOD.

ENDCLASS.
