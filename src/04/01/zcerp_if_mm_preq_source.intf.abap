"! <p class="shorttext synchronized" lang="en">Purchase requisitions - data source</p>
"!
"! What the mass processing of purchase requisitions reads and posts: the
"! requisition items of a plant, the vendors purchasing orders from, the
"! release and its reset per item, and the purchase order that turns
"! released items of one vendor into an order; quantity, price, delivery
"! date and fixed vendor of an item are changed.
"! <em>zcerp_cl_mm_preq_source_live</em> does it through business-api - in
"! the system, or with source=demo on the purchasing data of its mock.
"!
"! The app keeps its source over the roundtrips - hence serializable.
INTERFACE zcerp_if_mm_preq_source
  PUBLIC.

  INTERFACES if_serializable_object.

  TYPES ty_quantity TYPE p LENGTH 13 DECIMALS 3.
  TYPES ty_amount TYPE p LENGTH 15 DECIMALS 2.

  " One requisition item
  TYPES:
    BEGIN OF ty_s_requisition,
      " number and item without leading zeros
      requisition TYPE string,
      item        TYPE string,
      material    TYPE string,
      text        TYPE string,
      quantity    TYPE ty_quantity,
      unit        TYPE string,
      " the valuation price per unit
      price       TYPE ty_amount,
      currency    TYPE string,
      delivery    TYPE d,
      plant       TYPE string,
      stge_loc    TYPE string,
      " the fixed vendor, without leading zeros - initial: none
      vendor      TYPE string,
      requester   TYPE string,
      purch_org   TYPE string,
      purch_group TYPE string,
      released    TYPE abap_bool,
      " waits for its release
      to_release  TYPE abap_bool,
      " the purchase order it is ordered with - initial: not ordered
      order       TYPE string,
      deleted     TYPE abap_bool,
    END OF ty_s_requisition.
  TYPES ty_t_requisition TYPE STANDARD TABLE OF ty_s_requisition WITH EMPTY KEY.

  " A vendor
  TYPES:
    BEGIN OF ty_s_vendor,
      " without leading zeros
      vendor TYPE string,
      name   TYPE string,
      city   TYPE string,
    END OF ty_s_vendor.
  TYPES ty_t_vendor TYPE STANDARD TABLE OF ty_s_vendor WITH EMPTY KEY.

  " An item of a purchase order to create, from a requisition item
  TYPES:
    BEGIN OF ty_s_order_item,
      requisition TYPE string,
      item        TYPE string,
      material    TYPE string,
      text        TYPE string,
      quantity    TYPE ty_quantity,
      unit        TYPE string,
      price       TYPE ty_amount,
      delivery    TYPE d,
      plant       TYPE string,
      stge_loc    TYPE string,
      purch_org   TYPE string,
      purch_group TYPE string,
    END OF ty_s_order_item.
  TYPES ty_t_order_item TYPE STANDARD TABLE OF ty_s_order_item WITH EMPTY KEY.

  TYPES:
    BEGIN OF ty_s_message,
      " Error, Warning, Success, Information
      type TYPE string,
      text TYPE string,
    END OF ty_s_message.
  TYPES ty_t_message TYPE STANDARD TABLE OF ty_s_message WITH EMPTY KEY.

  "! The requisition items of a plant that are not deleted
  "! @parameter plant    | the plants - initial: every plant
  "! @parameter messages | what went wrong, as texts
  METHODS requisitions_read
    IMPORTING
      plant        TYPE zabaputil_cl_util_util_context=>ty_t_range
    EXPORTING
      requisitions TYPE ty_t_requisition
      messages     TYPE string_table.

  "! The vendors the plant buys from: those of the orders of the last year
  "! and the fixed vendors of the requisitions given
  METHODS vendors_read
    IMPORTING
      requisitions TYPE ty_t_requisition
    EXPORTING
      vendors      TYPE ty_t_vendor
      messages     TYPE string_table.

  "! Releases a requisition item with a release code
  METHODS release
    IMPORTING
      requisition TYPE string
      item        TYPE string
      code        TYPE string
    EXPORTING
      messages    TYPE ty_t_message
      is_error    TYPE abap_bool.

  "! Takes the release of a requisition item back
  METHODS release_reset
    IMPORTING
      requisition TYPE string
      item        TYPE string
      code        TYPE string
    EXPORTING
      messages    TYPE ty_t_message
      is_error    TYPE abap_bool.

  "! Changes quantity, price, delivery date and fixed vendor of a
  "! requisition item - not for an item that is ordered
  METHODS requisition_change
    IMPORTING
      requisition TYPE ty_s_requisition
    EXPORTING
      messages    TYPE ty_t_message
      is_error    TYPE abap_bool.

  "! A purchase order of one vendor from released requisition items - all
  "! items or none
  "! @parameter order | the number of the order, without leading zeros
  METHODS order_create
    IMPORTING
      vendor   TYPE string
      items    TYPE ty_t_order_item
    EXPORTING
      order    TYPE string
      messages TYPE ty_t_message
      is_error TYPE abap_bool.

ENDINTERFACE.
