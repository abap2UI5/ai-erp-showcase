"! <p class="shorttext synchronized" lang="en">Parcel carrier - test mode without sending</p>
"!
"! Standard parcel in test mode: the shipment is checked by the rules of
"! zcerp_cl_sd_car_carrier_sim and its request is built as for the service,
"! but nothing is sent. The answer is made up in the form the service
"! answers - and read by the same response_parse - with a tracking number per
"! parcel and a test label as PDF that says it is one - drawn with abap-pdf,
"! the tracking number as a Code 128 barcode. A consignee with the
"! postal code 00000 is refused the way the service refuses an address.
"!
CLASS zcerp_cl_sd_car_carrier_demo DEFINITION
  PUBLIC
  FINAL
  CREATE PUBLIC.

  PUBLIC SECTION.
    INTERFACES zcerp_if_sd_car_carrier.

    "! The postal code the made-up service refuses
    CONSTANTS c_refused TYPE string VALUE `00000`.

    "! @parameter id   | the key of the carrier - DEMO when initial
    "! @parameter name | its name on the screen
    METHODS constructor
      IMPORTING
        id   TYPE clike OPTIONAL
        name TYPE clike OPTIONAL.

    "! The account of the test mode: a made-up customer number and sender
    CLASS-METHODS config
      RETURNING
        VALUE(result) TYPE zcerp_cl_sd_car_carrier_sim=>ty_s_config.

    "! The made-up tracking number of a parcel: 20 digits from the
    "! reference and the position of the parcel
    CLASS-METHODS tracking_of
      IMPORTING
        reference     TYPE clike
        position      TYPE i
      RETURNING
        VALUE(result) TYPE string.

    "! A test label as PDF (one page, 4 x 6 inch), as base64
    CLASS-METHODS label_pdf
      IMPORTING
        tracking      TYPE clike
        shipment      TYPE zcerp_if_sd_car_carrier=>ty_s_shipment
        parcel        TYPE zcerp_if_sd_car_carrier=>ty_s_parcel
      RETURNING
        VALUE(result) TYPE string.

  PROTECTED SECTION.
    DATA id   TYPE string.
    DATA name TYPE string.

  PRIVATE SECTION.
ENDCLASS.


CLASS zcerp_cl_sd_car_carrier_demo IMPLEMENTATION.

  METHOD constructor.

    me->id   = COND #( WHEN id IS INITIAL THEN `DEMO` ELSE id ).
    me->name = COND #( WHEN name IS INITIAL THEN `Standard parcel (test mode)` ELSE name ).

  ENDMETHOD.

  METHOD zcerp_if_sd_car_carrier~describe.

    result = VALUE #( id        = id
                      name      = name
                      t_product = zcerp_cl_sd_car_carrier_sim=>products( )
                      test      = abap_true ).

  ENDMETHOD.

  METHOD zcerp_if_sd_car_carrier~check.

    result = zcerp_cl_sd_car_carrier_sim=>shipment_check( shipment = shipment
                                                          config   = config( ) ).

  ENDMETHOD.

  METHOD zcerp_if_sd_car_carrier~ship.

    DATA lt_item TYPE string_table.
    DATA lv_code TYPE i.
    DATA lv_body TYPE string.

    result-messages = zcerp_if_sd_car_carrier~check( shipment ).
    IF result-messages IS NOT INITIAL.
      result-error = abap_true.
      RETURN.
    ENDIF.

    DATA(lv_request) = zcerp_cl_sd_car_carrier_sim=>request_build( shipment = shipment
                                                                   config   = config( ) ).

    IF condense( shipment-consignee-postal_code ) = c_refused.
      " as the service refuses an address: a validation message per parcel
      DO lines( shipment-t_parcel ) TIMES.
        INSERT `{"sstatus":{"title":"Bad Request","statusCode":400},"validationMessages":[{"property":"shipments[0].consignee.postalCode",`
            && `"validationMessage":"The postal code of the consignee is invalid.","validationState":"Error"}]}`
               INTO TABLE lt_item.
      ENDDO.
      lv_code = 400.
      lv_body = `{"status":{"title":"Bad Request","statusCode":400,"detail":"The shipment contains errors."},"items":[`
             && concat_lines_of( table = lt_item
                                 sep   = `,` ) && `]}`.
    ELSE.
      LOOP AT shipment-t_parcel INTO DATA(ls_parcel).
        DATA(lv_tracking) = tracking_of( reference = shipment-reference
                                         position  = sy-tabix ).
        INSERT |\{"shipmentNo":"{ lv_tracking }","sstatus":\{"title":"OK","statusCode":200\},|
            && |"label":\{"b64":"{ label_pdf( tracking = lv_tracking
                                               shipment = shipment
                                               parcel   = ls_parcel ) }","fileFormat":"PDF"\}\}|
               INTO TABLE lt_item.
      ENDLOOP.
      lv_code = 200.
      lv_body = `{"status":{"title":"OK","statusCode":200},"items":[`
             && concat_lines_of( table = lt_item
                                 sep   = `,` ) && `]}`.
    ENDIF.

    result = zcerp_cl_sd_car_carrier_sim=>response_parse( code    = lv_code
                                                          body    = lv_body
                                                          parcels = shipment-t_parcel ).
    result-request = lv_request.

  ENDMETHOD.

  METHOD config.

    result = VALUE #( id            = `DEMO`
                      name          = `Standard parcel (test mode)`
                      account_id           = `3333333333`
                      participation = `01`
                      profile       = zcerp_cl_sd_car_carrier_sim=>c_profile
                      shipper       = VALUE #( name1       = `Entity 004`
                                               street      = `Street 001`
                                               house       = `12`
                                               postal_code = `30159`
                                               city        = `Hanover`
                                               country     = `DE` ) ).

  ENDMETHOD.

  METHOD tracking_of.

    DATA(lv_reference) = condense( CONV string( reference ) ).
    IF lv_reference CN `0123456789` OR lv_reference IS INITIAL OR strlen( lv_reference ) > 10.
      lv_reference = `0000000000`.
    ELSE.
      lv_reference = repeat( val = `0`
                             occ = 10 - strlen( lv_reference ) ) && lv_reference.
    ENDIF.
    DATA(lv_position) = CONV string( position MOD 100 ).
    lv_position = condense( lv_position ).
    IF strlen( lv_position ) < 2.
      lv_position = `0` && lv_position.
    ENDIF.

    result = `00340434` && lv_reference && lv_position.

  ENDMETHOD.

  METHOD label_pdf.

    DATA(ls_to) = shipment-consignee.
    DATA(lv_tracking) = condense( CONV string( tracking ) ).

    " 4 x 6 inch, in points, drawn with abap-pdf
    DATA(lo_pdf) = zabapdoc_cl_adoc_pdf=>create( ).
    DATA(lo_page) = lo_pdf->add_page( width  = 288
                                      height = 432 ).
    DATA(li_font) = lo_pdf->font( ).
    DATA(li_bold) = lo_pdf->font( `Helvetica-Bold` ).

    lo_page->set_line_width( '0.5' ).
    lo_page->rect( x = 10
                   y = 10
                   w = 268
                   h = 412 ).
    lo_page->set_font( font = li_bold
                       size = 9 ).
    lo_page->text( x   = 20
                   y   = 30
                   val = `TEST LABEL - DO NOT SHIP` ).
    lo_page->set_font( font = li_font
                       size = 8 ).
    lo_page->text( x   = 20
                   y   = 50
                   val = |From: { config( )-shipper-name1 }| ).
    lo_page->set_font( font = li_font
                       size = 11 ).
    lo_page->text( x   = 20
                   y   = 85
                   val = `To:` ).
    lo_page->set_font( font = li_bold
                       size = 14 ).
    lo_page->text( x   = 20
                   y   = 105
                   val = ls_to-name1 ).
    lo_page->set_font( font = li_font
                       size = 12 ).
    lo_page->text( x   = 20
                   y   = 123
                   val = |{ ls_to-street } { ls_to-house }| ).
    lo_page->text( x   = 20
                   y   = 141
                   val = |{ ls_to-postal_code } { ls_to-city }| ).
    lo_page->text( x   = 20
                   y   = 159
                   val = ls_to-country ).
    lo_page->set_font( font = li_font
                       size = 9 ).
    lo_page->text( x   = 20
                   y   = 205
                   val = |Product { shipment-product }   Weight { zabaputil_cl_util_util_context=>conv_number_to_string_short( parcel-weight ) } kg| ).
    lo_page->text( x   = 20
                   y   = 220
                   val = |Reference { shipment-reference }   HU { parcel-handling_unit }| ).

    " the tracking number as Code 128, the text below the bars
    zabapdoc_cl_adoc_pdf_barcode=>draw( page    = lo_page
                                         modules = zabapdoc_cl_adoc_pdf_barcode=>code128( lv_tracking )
                                         x       = 24
                                         y       = 260
                                         w       = 240
                                         h       = 70 ).
    lo_page->set_font( font = li_bold
                       size = 12 ).
    lo_page->text( x     = 144
                   y     = 348
                   val   = lv_tracking
                   align = `C` ).
    lo_page->set_font( font = li_font
                       size = 7 ).
    lo_page->text( x   = 20
                   y   = 400
                   val = `Tracking number from the test mode - not registered with the parcel service` ).

    result = zabaputil_cl_util_util_context=>conv_encode_x_base64( lo_pdf->render( ) ).

  ENDMETHOD.

ENDCLASS.
