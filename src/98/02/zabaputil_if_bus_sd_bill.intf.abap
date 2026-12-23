"! Billing documents (SD): the invoice of an outbound delivery, its reading and its
"! cancellation. A billing document of an outbound delivery is created with
"! BAPI_BILLINGDOC_CREATEMULTIPLE and cancelled with BAPI_BILLINGDOC_CANCEL1; both
"! leave the document flow (VBFA) from the delivery to the invoice (category M) and
"! from the invoice to its cancellation (category N).
INTERFACE zabaputil_if_bus_sd_bill
  PUBLIC.

    TYPES:
      "! The header of a billing document: fields of VBRK
      BEGIN OF ty_s_vbrk,
        vbeln TYPE c LENGTH 10,
        fkart TYPE c LENGTH 4,
        fktyp TYPE c LENGTH 1,
        vbtyp TYPE c LENGTH 4,
        waerk TYPE c LENGTH 5,
        vkorg TYPE c LENGTH 4,
        vtweg TYPE c LENGTH 2,
        spart TYPE c LENGTH 2,
        fkdat TYPE d,
        bukrs TYPE c LENGTH 4,
        kunrg TYPE c LENGTH 10,
        kunag TYPE c LENGTH 10,
        land1 TYPE c LENGTH 3,
        zterm TYPE c LENGTH 4,
        netwr TYPE p LENGTH 13 DECIMALS 2,
        mwsbk TYPE p LENGTH 13 DECIMALS 2,
        xblnr TYPE c LENGTH 16,
        rfbsk TYPE c LENGTH 1,
        fksto TYPE c LENGTH 1,
        sfakn TYPE c LENGTH 10,
        ernam TYPE c LENGTH 12,
        erdat TYPE d,
        erzet TYPE t,
        aedat TYPE d,
      END OF ty_s_vbrk.
    "! Headers of billing documents
    TYPES ty_t_vbrk TYPE STANDARD TABLE OF ty_s_vbrk WITH EMPTY KEY.

    TYPES:
      "! An item of a billing document: fields of VBRP
      BEGIN OF ty_s_vbrp,
        vbeln TYPE c LENGTH 10,
        posnr TYPE n LENGTH 6,
        fkimg TYPE p LENGTH 13 DECIMALS 3,
        vrkme TYPE c LENGTH 3,
        meins TYPE c LENGTH 3,
        fklmg TYPE p LENGTH 13 DECIMALS 3,
        netwr TYPE p LENGTH 13 DECIMALS 2,
        mwsbp TYPE p LENGTH 13 DECIMALS 2,
        vgbel TYPE c LENGTH 10,
        vgpos TYPE n LENGTH 6,
        vgtyp TYPE c LENGTH 4,
        aubel TYPE c LENGTH 10,
        aupos TYPE n LENGTH 6,
        matnr TYPE c LENGTH 40,
        arktx TYPE c LENGTH 40,
        charg TYPE c LENGTH 10,
        werks TYPE c LENGTH 4,
        prsdt TYPE d,
        ernam TYPE c LENGTH 12,
        erdat TYPE d,
      END OF ty_s_vbrp.
    "! Items of billing documents
    TYPES ty_t_vbrp TYPE STANDARD TABLE OF ty_s_vbrp WITH EMPTY KEY.

    "! Creates the billing document of an outbound delivery (BAPI_BILLINGDOC_CREATEMULTIPLE):
    "! one billing document over every item of the delivery, priced by the pricing of the
    "! system. A delivery is billed only once - a second billing document needs the
    "! cancellation of the first.
    "! @parameter iv_vbeln_vl | the outbound delivery
    "! @parameter iv_fkart    | the billing type - initial: the one of the copy control
    "! @parameter iv_fkdat    | the billing date - initial: today
    "! @parameter ev_vbeln    | the billing document created
    METHODS create_from_delivery
      IMPORTING
        iv_vbeln_vl TYPE clike
        iv_fkart    TYPE clike OPTIONAL
        iv_fkdat    TYPE d OPTIONAL
        iv_commit   TYPE abap_bool DEFAULT abap_false
      EXPORTING
        ev_vbeln    TYPE string
        ev_is_error TYPE abap_bool
        et_bapiret  TYPE bapirettab.

    "! Reads header and items of a billing document (BAPI_BILLINGDOC_GETDETAIL, the items
    "! from VBRP)
    "! @parameter es_vbrk | the header
    "! @parameter et_vbrp | the items
    METHODS read
      IMPORTING
        iv_vbeln    TYPE clike
      EXPORTING
        es_vbrk     TYPE ty_s_vbrk
        et_vbrp     TYPE ty_t_vbrp
        ev_is_error TYPE abap_bool
        et_bapiret  TYPE bapirettab.

    "! Reads billing document headers (VBRK) by ranges - an empty range does not restrict its field
    "! @parameter it_fksto    | the cancellation flag: X cancelled
    "! @parameter it_selopt   | ranges for any other field of VBRK, by field name
    "! @parameter iv_max_rows | at most that many rows - 0: all, then a range is required
    "! @parameter et_vbrk | the headers
    METHODS read_list
      IMPORTING
        it_vbeln     TYPE STANDARD TABLE OPTIONAL
        it_fkart     TYPE STANDARD TABLE OPTIONAL
        it_vkorg     TYPE STANDARD TABLE OPTIONAL
        it_kunag     TYPE STANDARD TABLE OPTIONAL
        it_fkdat     TYPE STANDARD TABLE OPTIONAL
        it_fksto     TYPE STANDARD TABLE OPTIONAL
        it_selopt    TYPE zabaputil_cl_util_util_context=>ty_t_filter_multi OPTIONAL
        iv_max_rows  TYPE i DEFAULT 0
      EXPORTING
        et_vbrk      TYPE ty_t_vbrk
        ev_is_error  TYPE abap_bool
        et_bapiret   TYPE bapirettab.

    "! Reads billing document items (VBRP) by ranges - an empty range does not restrict its field
    "! @parameter it_vgbel    | the preceding document - the outbound delivery
    "! @parameter it_aubel    | the sales order
    "! @parameter it_selopt   | ranges for any other field of VBRP, by field name
    "! @parameter iv_max_rows | at most that many rows - 0: all, then a range is required
    "! @parameter et_vbrp | the items
    METHODS read_items_list
      IMPORTING
        it_vbeln     TYPE STANDARD TABLE OPTIONAL
        it_vgbel     TYPE STANDARD TABLE OPTIONAL
        it_aubel     TYPE STANDARD TABLE OPTIONAL
        it_matnr     TYPE STANDARD TABLE OPTIONAL
        it_selopt    TYPE zabaputil_cl_util_util_context=>ty_t_filter_multi OPTIONAL
        iv_max_rows  TYPE i DEFAULT 0
      EXPORTING
        et_vbrp      TYPE ty_t_vbrp
        ev_is_error  TYPE abap_bool
        et_bapiret   TYPE bapirettab.

    "! Cancels a billing document (BAPI_BILLINGDOC_CANCEL1): a cancellation document
    "! reverses it, the billing document is flagged as cancelled (VBRK-FKSTO) and its
    "! delivery can be billed again.
    "! @parameter iv_fkdat | the date of the cancellation - initial: today
    "! @parameter ev_vbeln | the cancellation document
    METHODS cancel
      IMPORTING
        iv_vbeln    TYPE clike
        iv_fkdat    TYPE d OPTIONAL
        iv_commit   TYPE abap_bool DEFAULT abap_false
      EXPORTING
        ev_vbeln    TYPE string
        ev_is_error TYPE abap_bool
        et_bapiret  TYPE bapirettab.

ENDINTERFACE.
