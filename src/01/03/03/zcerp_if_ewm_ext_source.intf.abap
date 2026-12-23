"! <p class="shorttext synchronized" lang="en">External warehouse - data source</p>
"!
"! What the app of a warehouse service provider needs: who the logged-on
"! user works for, the inbound and outbound deliveries of that provider with
"! their items, and the two postings on an outbound delivery - confirming
"! the picked quantities and posting the goods issue.
"! <em>zcerp_cl_ewm_ext_source_live</em> reads the provider of the user from
"! the table zcerp_ewm_ext and the deliveries through business-api; with
"! source=demo the mock starts with a sample provider. A test puts its own
"! double behind the interface.
INTERFACE zcerp_if_ewm_ext_source
  PUBLIC.

  INTERFACES if_serializable_object.

  "! A quantity in the unit of its row
  TYPES ty_quantity TYPE zcerp_if_sd_dlv_source=>ty_quantity.

  CONSTANTS:
    "! Whether a delivery comes into the warehouse or goes out of it
    BEGIN OF cs_direction,
      inbound  TYPE string VALUE `IN`,
      outbound TYPE string VALUE `OUT`,
    END OF cs_direction.

  " The service provider the logged-on user works for
  TYPES:
    BEGIN OF ty_s_provider,
      user           TYPE string,
      " the shipping point of the external warehouse - its deliveries
      shipping_point TYPE string,
      " the provider as a partner (vendor or forwarding agent), for the partner check
      partner        TYPE string,
      text           TYPE string,
    END OF ty_s_provider.

  " One delivery of the provider
  TYPES:
    BEGIN OF ty_s_delivery,
      delivery      TYPE string,
      " a value of cs_direction
      direction     TYPE string,
      delivery_type TYPE string,
      " the partner: the ship-to of an outbound, the vendor of an inbound delivery
      partner       TYPE string,
      partner_name  TYPE string,
      " the planned goods issue or the delivery date
      date          TYPE d,
      " zcerp_if_sd_dlv_source=>cs_gi_status - C: posted
      gi_status     TYPE string,
    END OF ty_s_delivery.
  TYPES ty_t_delivery TYPE STANDARD TABLE OF ty_s_delivery WITH EMPTY KEY.

  TYPES ty_t_item TYPE zcerp_if_sd_dlv_source=>ty_t_item.
  TYPES ty_t_message TYPE zcerp_if_sd_dlv_source=>ty_t_message.

  "! The provider of the logged-on user
  "! @parameter messages | what went wrong, as texts - then provider is initial
  METHODS provider_read
    EXPORTING
      provider TYPE ty_s_provider
      messages TYPE string_table.

  "! The inbound and outbound deliveries of a shipping point
  METHODS deliveries_read
    IMPORTING
      shipping_point TYPE string
    EXPORTING
      deliveries     TYPE ty_t_delivery
      messages       TYPE string_table.

  "! The items of a delivery with the delivery and the picked quantity
  METHODS items_read
    IMPORTING
      delivery TYPE string
    EXPORTING
      items    TYPE ty_t_item
      messages TYPE string_table.

  "! Confirms the picked quantity of an item of an outbound delivery
  "! @parameter error | abap_true: nothing was posted
  METHODS pick_confirm
    IMPORTING
      delivery TYPE string
      item     TYPE string
      picked   TYPE ty_quantity
      unit     TYPE string
    EXPORTING
      messages TYPE ty_t_message
      error    TYPE abap_bool.

  "! Posts the goods issue of an outbound delivery
  "! @parameter error | abap_true: nothing was posted
  METHODS goods_issue_post
    IMPORTING
      delivery TYPE string
    EXPORTING
      messages TYPE ty_t_message
      error    TYPE abap_bool.

ENDINTERFACE.
