" Offline tests for SIM parcel mapping.

CLASS ltcl_sim DEFINITION FINAL FOR TESTING RISK LEVEL HARMLESS DURATION SHORT.

  PRIVATE SECTION.

    METHODS config
      RETURNING
        VALUE(result) TYPE zcerp_cl_sd_car_carrier_sim=>ty_s_config.
    METHODS shipment
      RETURNING
        VALUE(result) TYPE zcerp_if_sd_car_carrier=>ty_s_shipment.

    METHODS request_one_parcel   FOR TESTING RAISING cx_static_check.
    METHODS request_per_parcel   FOR TESTING RAISING cx_static_check.
    METHODS billing_numbers      FOR TESTING RAISING cx_static_check.
    METHODS countries            FOR TESTING RAISING cx_static_check.
    METHODS answer_accepted      FOR TESTING RAISING cx_static_check.
    METHODS answer_refused       FOR TESTING RAISING cx_static_check.
    METHODS answer_partly        FOR TESTING RAISING cx_static_check.
    METHODS answer_problem       FOR TESTING RAISING cx_static_check.
    METHODS rules_of_the_service FOR TESTING RAISING cx_static_check.

ENDCLASS.


CLASS ltcl_sim IMPLEMENTATION.

  METHOD config.

    result = VALUE #( id            = `SIM`
                      account_id           = `3333333333`
                      participation = `01`
                      shipper       = VALUE #( name1       = `Entity 005`
                                               street      = `Street 011`
                                               house       = `1`
                                               postal_code = `30159`
                                               city        = `Hanover`
                                               country     = `DE` ) ).

  ENDMETHOD.

  METHOD shipment.

    result = VALUE #( reference = `80013001`
                      product   = `S01STD`
                      consignee = VALUE #( name1       = `Customer "A"`
                                           street      = `Street 003`
                                           house       = `5`
                                           postal_code = `34117`
                                           city        = `Kassel`
                                           country     = `de` )
                      t_parcel  = VALUE #( ( handling_unit = `HU1` weight = '12.4' ) ) ).

  ENDMETHOD.

  METHOD request_one_parcel.

    DATA(lv_json) = zcerp_cl_sd_car_carrier_sim=>request_build( shipment = shipment( )
                                                                config   = config( ) ).

    cl_abap_unit_assert=>assert_equals(
        exp = `{"profile":"DEMO_PROFILE","shipments":[{"product":"S01STD","billingNumber":"33333333330101",`
           && `"refNo":"0080013001",`
           && `"shipper":{"name1":"Entity 005","addressStreet":"Street 011","addressHouse":"1","postalCode":"30159",`
           && `"city":"Hanover","country":"DEU"},`
           && `"consignee":{"name1":"Customer \"A\"","addressStreet":"Street 003","addressHouse":"5","postalCode":"34117",`
           && `"city":"Kassel","country":"DEU"},`
           && `"details":{"weight":{"uom":"kg","value":12.4}}}]}`
        act = lv_json ).

  ENDMETHOD.

  METHOD request_per_parcel.

    DATA(ls_shipment) = shipment( ).
    ls_shipment-ship_date = '20261203'.
    INSERT VALUE #( handling_unit = `HU2` weight = 30 ) INTO TABLE ls_shipment-t_parcel.

    DATA(lv_json) = zcerp_cl_sd_car_carrier_sim=>request_build( shipment = ls_shipment
                                                                config   = config( ) ).

    " one shipment per parcel, each with the date and its own weight
    cl_abap_unit_assert=>assert_equals( exp = 2
                                        act = count( val = lv_json
                                                     sub = `"product":"S01STD"` ) ).
    cl_abap_unit_assert=>assert_equals( exp = 2
                                        act = count( val = lv_json
                                                     sub = `"shipDate":"2026-12-03"` ) ).
    cl_abap_unit_assert=>assert_true( xsdbool( lv_json CS `"value":30}` ) ).

  ENDMETHOD.

  METHOD billing_numbers.

    cl_abap_unit_assert=>assert_equals( exp = `33333333330101`
                                        act = zcerp_cl_sd_car_carrier_sim=>billing_number( product       = `S01STD`
                                                                                          account_id           = `3333333333`
                                                                                          participation = `01` ) ).
    cl_abap_unit_assert=>assert_equals( exp = `33333333336201`
                                        act = zcerp_cl_sd_car_carrier_sim=>billing_number( product       = `s62sm`
                                                                                          account_id           = `3333333333`
                                                                                          participation = `01` ) ).
    " an account ID of nine digits, a participation of letters
    cl_abap_unit_assert=>assert_initial( zcerp_cl_sd_car_carrier_sim=>billing_number( product       = `S01STD`
                                                                                     account_id           = `333333333`
                                                                                     participation = `01` ) ).
    cl_abap_unit_assert=>assert_initial( zcerp_cl_sd_car_carrier_sim=>billing_number( product       = `S01STD`
                                                                                     account_id           = `3333333333`
                                                                                     participation = `AB` ) ).

  ENDMETHOD.

  METHOD countries.

    cl_abap_unit_assert=>assert_equals( exp = `DEU`
                                        act = zcerp_cl_sd_car_carrier_sim=>country_alpha3( `DE` ) ).
    cl_abap_unit_assert=>assert_equals( exp = `AUT`
                                        act = zcerp_cl_sd_car_carrier_sim=>country_alpha3( ` at` ) ).
    cl_abap_unit_assert=>assert_initial( zcerp_cl_sd_car_carrier_sim=>country_alpha3( `XX` ) ).

  ENDMETHOD.

  METHOD answer_accepted.

    DATA(ls_result) = zcerp_cl_sd_car_carrier_sim=>response_parse(
        code    = 200
        body    = `{"status":{"title":"OK","statusCode":200},"items":[`
               && `{"shipmentNo":"340434310428091700","sstatus":{"statusCode":200},"label":{"b64":"JVBERi0x","fileFormat":"PDF"}},`
               && `{"shipmentNo":"340434310428091701","sstatus":{"statusCode":200},"label":{"b64":"JVBERi0y"},`
               && `"validationMessages":[{"validationMessage":"House number missing","validationState":"Warning"}]}]}`
        parcels = VALUE #( ( handling_unit = `HU1` weight = 1 ) ( handling_unit = `HU2` weight = 2 ) ) ).

    cl_abap_unit_assert=>assert_false( ls_result-error ).
    cl_abap_unit_assert=>assert_equals( exp = VALUE zcerp_if_sd_car_carrier=>ty_t_label(
                                                  ( handling_unit = `HU1` tracking = `340434310428091700` label = `JVBERi0x` format = `PDF` )
                                                  ( handling_unit = `HU2` tracking = `340434310428091701` label = `JVBERi0y` format = `PDF` ) )
                                        act = ls_result-t_label ).
    " a warning of the service is passed on
    cl_abap_unit_assert=>assert_equals( exp = VALUE string_table( ( `Package HU2: House number missing` ) )
                                        act = ls_result-messages ).

  ENDMETHOD.

  METHOD answer_refused.

    DATA(ls_result) = zcerp_cl_sd_car_carrier_sim=>response_parse(
        code    = 400
        body    = `{"status":{"title":"Bad Request","statusCode":400},"items":[{"sstatus":{"title":"Bad Request","statusCode":400},`
               && `"validationMessages":[{"property":"postalCode","validationMessage":"Invalid postal code","validationState":"Error"}]}]}`
        parcels = VALUE #( ( handling_unit = `HU1` weight = 1 ) ) ).

    cl_abap_unit_assert=>assert_true( ls_result-error ).
    cl_abap_unit_assert=>assert_initial( ls_result-t_label ).
    " the validation message says more than the status
    cl_abap_unit_assert=>assert_equals( exp = VALUE string_table( ( `Package HU1: Invalid postal code` ) )
                                        act = ls_result-messages ).

  ENDMETHOD.

  METHOD answer_partly.

    " the first parcel is registered, the second is not: its label is kept
    DATA(ls_result) = zcerp_cl_sd_car_carrier_sim=>response_parse(
        code    = 207
        body    = `{"items":[{"shipmentNo":"1","label":{"b64":"A"}},{"sstatus":{"title":"Weight too high","statusCode":400}}]}`
        parcels = VALUE #( ( handling_unit = `HU1` weight = 1 ) ( handling_unit = `HU2` weight = 40 ) ) ).

    cl_abap_unit_assert=>assert_true( ls_result-error ).
    cl_abap_unit_assert=>assert_equals( exp = 1
                                        act = lines( ls_result-t_label ) ).
    cl_abap_unit_assert=>assert_equals( exp = VALUE string_table( ( `Package HU2: Weight too high` ) )
                                        act = ls_result-messages ).

  ENDMETHOD.

  METHOD answer_problem.

    " the gateway answers in its own form; a body that is no JSON at all
    DATA(ls_result) = zcerp_cl_sd_car_carrier_sim=>response_parse(
        code    = 401
        body    = `{"title":"Unauthorized","status":401,"detail":"Invalid credentials"}`
        parcels = VALUE #( ( handling_unit = `HU1` weight = 1 ) ) ).
    cl_abap_unit_assert=>assert_equals( exp = VALUE string_table( ( `The parcel service reports: Invalid credentials` ) )
                                        act = ls_result-messages ).

    ls_result = zcerp_cl_sd_car_carrier_sim=>response_parse( code    = 502
                                                             body    = `<html>Bad Gateway</html>`
                                                             parcels = VALUE #( ( weight = 1 ) ) ).
    cl_abap_unit_assert=>assert_true( ls_result-error ).
    cl_abap_unit_assert=>assert_equals( exp = VALUE string_table( ( `The parcel service did not accept the shipment (HTTP 502).` ) )
                                        act = ls_result-messages ).

  ENDMETHOD.

  METHOD rules_of_the_service.

    cl_abap_unit_assert=>assert_initial( zcerp_cl_sd_car_carrier_sim=>shipment_check( shipment = shipment( )
                                                                                     config   = config( ) ) ).

    " abroad with the national product, no street, a parcel too heavy
    DATA(ls_shipment) = shipment( ).
    ls_shipment-consignee-country = `AT`.
    CLEAR ls_shipment-consignee-street.
    INSERT VALUE #( handling_unit = `HU2` weight = 40 ) INTO TABLE ls_shipment-t_parcel.
    DATA(lt_message) = zcerp_cl_sd_car_carrier_sim=>shipment_check( shipment = ls_shipment
                                                                    config   = config( ) ).
    cl_abap_unit_assert=>assert_equals( exp = 3
                                        act = lines( lt_message ) ).
    cl_abap_unit_assert=>assert_true( xsdbool( line_exists( lt_message[ table_line = `The consignee has no street.` ] ) ) ).
    cl_abap_unit_assert=>assert_true( xsdbool( line_exists( lt_message[ table_line = `Package HU2: 40 kg - at most 31,5 kg.` ] ) ) ).

    " the small parcel takes 1 kg; an unknown product and country
    ls_shipment = shipment( ).
    ls_shipment-product = `S62SM`.
    cl_abap_unit_assert=>assert_equals( exp = VALUE string_table( ( `Package HU1: 12,4 kg - at most 1 kg.` ) )
                                        act = zcerp_cl_sd_car_carrier_sim=>shipment_check( shipment = ls_shipment
                                                                                           config   = config( ) ) ).
    ls_shipment = shipment( ).
    ls_shipment-product = `XYZ`.
    ls_shipment-consignee-country = `XX`.
    cl_abap_unit_assert=>assert_equals( exp = 3
                                        act = lines( zcerp_cl_sd_car_carrier_sim=>shipment_check( shipment = ls_shipment
                                                                                                  config   = config( ) ) ) ).

  ENDMETHOD.

ENDCLASS.
