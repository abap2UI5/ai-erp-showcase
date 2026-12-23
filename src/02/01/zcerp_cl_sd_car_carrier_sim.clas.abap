"! Offline parcel validation and sample request and response formatting.
CLASS zcerp_cl_sd_car_carrier_sim DEFINITION
  PUBLIC
  FINAL
  CREATE PRIVATE.

  PUBLIC SECTION.
    " The setting of one SIM account
    TYPES:
      BEGIN OF ty_s_config,
        " the key of the carrier in the configuration
        id            TYPE string,
        name          TYPE string,
        " customer number (account ID, 10 digits) and participation (2 digits):
        " with the procedure of the product they make the billing number
        account_id           TYPE string,
        participation TYPE string,
        profile       TYPE string,
        shipper       TYPE zcerp_if_sd_car_carrier=>ty_s_address,
      END OF ty_s_config.

    CONSTANTS c_profile TYPE string VALUE `DEMO_PROFILE`.
    "! The heaviest parcel, in kg - the small parcel takes 1 kg
    CONSTANTS c_max_weight TYPE zcerp_if_sd_car_carrier=>ty_weight VALUE '31.5'.
    CONSTANTS c_max_weight_small TYPE zcerp_if_sd_car_carrier=>ty_weight VALUE 1.

    "! The products this class knows
    CLASS-METHODS products
      RETURNING
        VALUE(result) TYPE zcerp_if_sd_car_carrier=>ty_t_product.

    "! What keeps a shipment from being accepted - the rules of the service
    "! that can be checked here, and the setting of the account
    CLASS-METHODS shipment_check
      IMPORTING
        shipment      TYPE zcerp_if_sd_car_carrier=>ty_s_shipment
        config        TYPE ty_s_config
      RETURNING
        VALUE(result) TYPE string_table.

    "! The body of POST /v2/orders: one shipment per parcel
    CLASS-METHODS request_build
      IMPORTING
        shipment      TYPE zcerp_if_sd_car_carrier=>ty_s_shipment
        config        TYPE ty_s_config
      RETURNING
        VALUE(result) TYPE string.

    "! The answer of the service: tracking number and label per parcel, in
    "! the order of the parcels; what the service says about a parcel or the
    "! whole request as messages
    "! @parameter code | the HTTP status code
    CLASS-METHODS response_parse
      IMPORTING
        code          TYPE i
        body          TYPE string
        parcels       TYPE zcerp_if_sd_car_carrier=>ty_t_parcel
      RETURNING
        VALUE(result) TYPE zcerp_if_sd_car_carrier=>ty_s_result.

    "! The billing number: account ID, the procedure of the product (the two digits
    "! in its code: S01STD - 01) and the participation - initial when one of
    "! them is not as the service wants it
    CLASS-METHODS billing_number
      IMPORTING
        product       TYPE clike
        account_id           TYPE clike
        participation TYPE clike
      RETURNING
        VALUE(result) TYPE string.

    "! The country as the service wants it (ISO 3166 alpha-3) - initial for
    "! a country this class does not know
    CLASS-METHODS country_alpha3
      IMPORTING
        alpha2        TYPE clike
      RETURNING
        VALUE(result) TYPE string.

  PROTECTED SECTION.
    " One member of a JSON object: its name, its text and how long it may be
    TYPES:
      BEGIN OF ty_s_field,
        name  TYPE string,
        value TYPE string,
        max   TYPE i,
      END OF ty_s_field.
    TYPES ty_t_field TYPE STANDARD TABLE OF ty_s_field WITH EMPTY KEY.

    "! The reference as the service takes it: 8 to 35 characters, a short
    "! number with leading zeros - initial when it cannot be made so
    CLASS-METHODS reference_of
      IMPORTING
        val           TYPE clike
      RETURNING
        VALUE(result) TYPE string.

    "! The fields of an object - an empty field left out, a long one cut
    "! to its limit
    CLASS-METHODS object_of
      IMPORTING
        fields        TYPE ty_t_field
      RETURNING
        VALUE(result) TYPE REF TO zabaputil_if_util_ajs
      RAISING
        zabaputil_cx_util_ajs_error.

    "! An address as a JSON object
    CLASS-METHODS address_json
      IMPORTING
        address       TYPE zcerp_if_sd_car_carrier=>ty_s_address
      RETURNING
        VALUE(result) TYPE REF TO zabaputil_if_util_ajs
      RAISING
        zabaputil_cx_util_ajs_error.

    "! The JSON document of an answer - an empty one for a body that is no JSON
    CLASS-METHODS json_parse
      IMPORTING
        body          TYPE string
      RETURNING
        VALUE(result) TYPE REF TO zabaputil_if_util_ajs.

  PRIVATE SECTION.
ENDCLASS.


CLASS zcerp_cl_sd_car_carrier_sim IMPLEMENTATION.

  METHOD products.

    result = VALUE #( ( code = `S01STD`  text = `Standard parcel` )
                      ( code = `S62SM`   text = `Small parcel` )
                      ( code = `S54REG` text = `Regional parcel` )
                      ( code = `S53INT` text = `International parcel` ) ).

  ENDMETHOD.

  METHOD shipment_check.

    DATA(ls_to) = shipment-consignee.
    DATA(lt_product) = products( ).

    IF NOT line_exists( lt_product[ code = shipment-product ] ).
      INSERT |The parcel service does not offer the product "{ shipment-product }".| INTO TABLE result.
    ENDIF.
    IF billing_number( product       = shipment-product
                       account_id           = config-account_id
                       participation = config-participation ) IS INITIAL.
      INSERT `Customer number (account ID, 10 digits) or participation (2 digits) is not set correctly.` INTO TABLE result.
    ENDIF.
    IF reference_of( shipment-reference ) IS INITIAL.
      INSERT `The reference must be 8 to 35 characters long.` INTO TABLE result.
    ENDIF.

    " the sender: the setting of the account
    IF config-shipper-name1 IS INITIAL OR config-shipper-street IS INITIAL
        OR config-shipper-postal_code IS INITIAL OR config-shipper-city IS INITIAL.
      INSERT `The shipper address is not set completely.` INTO TABLE result.
    ELSEIF to_upper( config-shipper-country ) <> `DE`.
      INSERT `Standard parcel ships from Germany only.` INTO TABLE result.
    ENDIF.

    " the consignee
    IF ls_to-name1 IS INITIAL.
      INSERT `The consignee has no name.` INTO TABLE result.
    ENDIF.
    IF ls_to-street IS INITIAL.
      INSERT `The consignee has no street.` INTO TABLE result.
    ENDIF.
    IF ls_to-postal_code IS INITIAL OR ls_to-city IS INITIAL.
      INSERT `The consignee has no postal code or no city.` INTO TABLE result.
    ENDIF.
    IF country_alpha3( ls_to-country ) IS INITIAL.
      INSERT |The consignee country "{ ls_to-country }" is not known.| INTO TABLE result.
    ELSEIF to_upper( ls_to-country ) <> `DE` AND ( shipment-product = `S01STD` OR shipment-product = `S62SM` ).
      INSERT `Standard parcel and small parcel ship within Germany only - for abroad choose regional parcel or international parcel.`
             INTO TABLE result.
    ELSEIF to_upper( ls_to-country ) = `DE` AND ( shipment-product = `S53INT` OR shipment-product = `S54REG` ).
      INSERT `For a consignee in Germany choose Standard parcel or small parcel.` INTO TABLE result.
    ENDIF.

    " the parcels
    IF shipment-t_parcel IS INITIAL.
      INSERT `The shipment has no package.` INTO TABLE result.
    ENDIF.
    DATA(lv_max) = COND zcerp_if_sd_car_carrier=>ty_weight( WHEN shipment-product = `S62SM`
                                                             THEN c_max_weight_small
                                                             ELSE c_max_weight ).
    LOOP AT shipment-t_parcel INTO DATA(ls_parcel).
      DATA(lv_name) = COND string( WHEN ls_parcel-handling_unit IS INITIAL
                                   THEN |Package { sy-tabix }|
                                   ELSE |Package { ls_parcel-handling_unit }| ).
      IF ls_parcel-weight <= 0.
        INSERT |{ lv_name }: no weight.| INTO TABLE result.
      ELSEIF ls_parcel-weight > lv_max.
        INSERT |{ lv_name }: { zabaputil_cl_util_util_context=>conv_number_to_string_short( ls_parcel-weight ) } kg - |
            && |at most { zabaputil_cl_util_util_context=>conv_number_to_string_short( lv_max ) } kg.| INTO TABLE result.
      ENDIF.
    ENDLOOP.

  ENDMETHOD.

  METHOD request_build.

    DATA(lv_billing) = billing_number( product       = shipment-product
                                       account_id           = config-account_id
                                       participation = config-participation ).
    DATA(lv_profile) = COND string( WHEN config-profile IS INITIAL THEN c_profile ELSE config-profile ).

    DATA li_json TYPE REF TO zabaputil_if_util_ajs.

    TRY.
        li_json = zabaputil_cl_util_ajs=>new( iv_keep_item_order = abap_true ).
        li_json->set( iv_path = `/profile`
                      iv_val  = lv_profile ).
        li_json->touch_array( `/shipments` ).

        LOOP AT shipment-t_parcel INTO DATA(ls_parcel).
          DATA(li_shipment) = object_of( VALUE #(
              ( name = `product`       value = shipment-product )
              ( name = `billingNumber` value = lv_billing )
              ( name = `refNo`         value = reference_of( shipment-reference ) )
              ( name  = `shipDate`
                value = COND #( WHEN shipment-ship_date IS NOT INITIAL
                                THEN |{ shipment-ship_date(4) }-{ shipment-ship_date+4(2) }-{ shipment-ship_date+6(2) }| ) ) ) ).
          li_shipment->set( iv_path = `/shipper`
                            iv_val  = address_json( config-shipper ) ).
          li_shipment->set( iv_path = `/consignee`
                            iv_val  = address_json( shipment-consignee ) ).

          DATA(li_weight) = object_of( VALUE #( ( name = `uom` value = `kg` ) ) ).
          li_weight->set( iv_path      = `/value`
                          iv_val       = zabaputil_cl_util_util_context=>conv_number_to_string_short( val         = ls_parcel-weight
                                                                                                   sep_decimal = '.' )
                          iv_node_type = zabaputil_if_util_ajs_types=>node_type-number ).
          DATA(li_details) = object_of( VALUE #( ) ).
          li_details->set( iv_path = `/weight`
                           iv_val  = li_weight ).
          li_shipment->set( iv_path = `/details`
                            iv_val  = li_details ).

          li_json->push( iv_path = `/shipments`
                         iv_val  = li_shipment ).
        ENDLOOP.

        result = li_json->stringify( ).

      CATCH zabaputil_cx_util_ajs_error.
        " only names and texts are set: nothing ajson refuses
        CLEAR result.
    ENDTRY.

  ENDMETHOD.

  METHOD object_of.

    result = zabaputil_cl_util_ajs=>new( iv_keep_item_order = abap_true ).
    LOOP AT fields INTO DATA(ls_field).
      DATA(lv_value) = condense( ls_field-value ).
      IF ls_field-max > 0 AND strlen( lv_value ) > ls_field-max.
        lv_value = substring( val = lv_value
                              len = ls_field-max ).
      ENDIF.
      " an empty text is left out
      result->set( iv_path = |/{ ls_field-name }|
                   iv_val  = lv_value ).
    ENDLOOP.

  ENDMETHOD.

  METHOD address_json.

    result = object_of( VALUE #( ( name = `name1`         value = address-name1       max = 50 )
                                 ( name = `name2`         value = address-name2       max = 50 )
                                 ( name = `addressStreet` value = address-street      max = 50 )
                                 ( name = `addressHouse`  value = address-house       max = 10 )
                                 ( name = `postalCode`    value = address-postal_code max = 10 )
                                 ( name = `city`          value = address-city        max = 40 )
                                 ( name = `country`       value = country_alpha3( address-country ) )
                                 ( name = `phone`         value = address-phone       max = 20 )
                                 ( name = `email`         value = address-email       max = 80 ) ) ).

  ENDMETHOD.

  METHOD json_parse.

    TRY.
        result = zabaputil_cl_util_ajs=>parse( body ).
      CATCH zabaputil_cx_util_ajs_error.
        result = zabaputil_cl_util_ajs=>new( ).
    ENDTRY.

  ENDMETHOD.

  METHOD response_parse.

    DATA(li_json) = json_parse( body ).
    DATA(lt_status) = VALUE string_table( ( `title` ) ( `detail` ) ).
    DATA(lt_path) = VALUE string_table( ( `/status/detail` ) ( `/detail` ) ( `/status/title` ) ( `/title` ) ).

    LOOP AT parcels INTO DATA(ls_parcel).
      DATA(lv_item) = |/items/{ sy-tabix }|.
      DATA(lv_name) = COND string( WHEN ls_parcel-handling_unit IS INITIAL
                                   THEN |Package { sy-tabix }|
                                   ELSE |Package { ls_parcel-handling_unit }| ).
      DATA(lv_tracking) = li_json->get( |{ lv_item }/shipmentNo| ).
      IF lv_tracking IS INITIAL.
        result-error = abap_true.
      ELSE.
        DATA(lv_format) = li_json->get( |{ lv_item }/label/fileFormat| ).
        INSERT VALUE #( handling_unit = ls_parcel-handling_unit
                        tracking      = lv_tracking
                        label         = li_json->get( |{ lv_item }/label/b64| )
                        format        = COND #( WHEN lv_format IS INITIAL THEN `PDF` ELSE lv_format ) )
               INTO TABLE result-t_label.
      ENDIF.

      " what the service says about this parcel: its validation messages,
      " else the status of a parcel it refused
      DATA(lv_said) = abap_false.
      DO.
        DATA(lv_message) = |{ lv_item }/validationMessages/{ sy-index }|.
        IF li_json->exists( lv_message ) = abap_false.
          EXIT.
        ENDIF.
        DATA(lv_text) = li_json->get( |{ lv_message }/validationMessage| ).
        IF lv_text IS NOT INITIAL.
          INSERT |{ lv_name }: { lv_text }| INTO TABLE result-messages.
          lv_said = abap_true.
        ENDIF.
      ENDDO.
      IF lv_said = abap_false AND lv_tracking IS INITIAL.
        LOOP AT lt_status INTO DATA(lv_member).
          lv_text = li_json->get( |{ lv_item }/sstatus/{ lv_member }| ).
          IF lv_text IS NOT INITIAL.
            INSERT |{ lv_name }: { lv_text }| INTO TABLE result-messages.
          ENDIF.
        ENDLOOP.
      ENDIF.
    ENDLOOP.

    IF code < 200 OR code >= 300.
      result-error = abap_true.
    ENDIF.
    IF result-error = abap_false.
      RETURN.
    ENDIF.

    " what the service says about the whole request
    IF result-messages IS INITIAL.
      LOOP AT lt_path INTO DATA(lv_path).
        lv_text = li_json->get( lv_path ).
        IF lv_text IS NOT INITIAL.
          INSERT |The parcel service reports: { lv_text }| INTO TABLE result-messages.
          EXIT.
        ENDIF.
      ENDLOOP.
    ENDIF.
    IF result-messages IS INITIAL.
      INSERT |The parcel service did not accept the shipment (HTTP { code }).| INTO TABLE result-messages.
    ENDIF.

  ENDMETHOD.

  METHOD billing_number.

    DATA(lv_product) = to_upper( condense( CONV string( product ) ) ).
    DATA(lv_account_id)     = condense( CONV string( account_id ) ).
    DATA(lv_part)    = condense( CONV string( participation ) ).

    IF strlen( lv_product ) < 3 OR strlen( lv_account_id ) <> 10 OR lv_account_id CN `0123456789`
        OR strlen( lv_part ) <> 2 OR lv_part CN `0123456789`.
      RETURN.
    ENDIF.
    DATA(lv_procedure) = substring( val = lv_product
                                    off = 1
                                    len = 2 ).
    IF lv_procedure CN `0123456789`.
      RETURN.
    ENDIF.

    result = lv_account_id && lv_procedure && lv_part.

  ENDMETHOD.

  METHOD country_alpha3.

    TYPES:
      BEGIN OF ty_s_country,
        alpha2 TYPE string,
        alpha3 TYPE string,
      END OF ty_s_country.
    DATA lt_country TYPE STANDARD TABLE OF ty_s_country WITH EMPTY KEY.

    lt_country = VALUE #( ( alpha2 = `DE` alpha3 = `DEU` ) ( alpha2 = `AT` alpha3 = `AUT` ) ( alpha2 = `CH` alpha3 = `CHE` )
                          ( alpha2 = `LI` alpha3 = `LIE` ) ( alpha2 = `NL` alpha3 = `NLD` ) ( alpha2 = `BE` alpha3 = `BEL` )
                          ( alpha2 = `LU` alpha3 = `LUX` ) ( alpha2 = `FR` alpha3 = `FRA` ) ( alpha2 = `IT` alpha3 = `ITA` )
                          ( alpha2 = `ES` alpha3 = `ESP` ) ( alpha2 = `PT` alpha3 = `PRT` ) ( alpha2 = `PL` alpha3 = `POL` )
                          ( alpha2 = `CZ` alpha3 = `CZE` ) ( alpha2 = `SK` alpha3 = `SVK` ) ( alpha2 = `HU` alpha3 = `HUN` )
                          ( alpha2 = `SI` alpha3 = `SVN` ) ( alpha2 = `HR` alpha3 = `HRV` ) ( alpha2 = `DK` alpha3 = `DNK` )
                          ( alpha2 = `SE` alpha3 = `SWE` ) ( alpha2 = `NO` alpha3 = `NOR` ) ( alpha2 = `FI` alpha3 = `FIN` )
                          ( alpha2 = `IE` alpha3 = `IRL` ) ( alpha2 = `GB` alpha3 = `GBR` ) ( alpha2 = `US` alpha3 = `USA` )
                          ( alpha2 = `RO` alpha3 = `ROU` ) ( alpha2 = `BG` alpha3 = `BGR` ) ( alpha2 = `GR` alpha3 = `GRC` )
                          ( alpha2 = `EE` alpha3 = `EST` ) ( alpha2 = `LV` alpha3 = `LVA` ) ( alpha2 = `LT` alpha3 = `LTU` ) ).

    DATA(lv_alpha2) = to_upper( condense( CONV string( alpha2 ) ) ).
    LOOP AT lt_country INTO DATA(ls_country) WHERE alpha2 = lv_alpha2.
      result = ls_country-alpha3.
      EXIT.
    ENDLOOP.

  ENDMETHOD.

  METHOD reference_of.

    " a delivery number as the system keeps it: ten digits
    result = zabaputil_cl_util_util_context=>conv_alpha_in( val ).
    IF strlen( result ) < 8.
      CLEAR result.
    ELSEIF strlen( result ) > 35.
      result = substring( val = result
                          len = 35 ).
    ENDIF.

  ENDMETHOD.

ENDCLASS.
