"! Asks the warehouse what a scanned value is. The scan engine knows this
"! interface only, so it runs under ABAP Unit with a test double; the
"! implementation that asks the system belongs to the application.
INTERFACE z2ui5_if_mob_lookup
  PUBLIC.

  TYPES:
    "! a value exists as an object of this kind
    BEGIN OF ty_s_hit,
      value TYPE string,
      kind  TYPE z2ui5_if_mob_types=>ty_kind,
    END OF ty_s_hit.
  TYPES ty_t_hit TYPE STANDARD TABLE OF ty_s_hit WITH EMPTY KEY.

  "! Which of the values exist as a storage bin, a handling unit or a
  "! product - all values in one call, so a scan costs the backend as few
  "! calls as possible. A value that exists as several kinds comes back
  "! once per kind, a value that exists as none does not come back.
  "! @parameter iv_warehouse | the warehouse number
  "! @parameter it_value     | the values as scanned
  "! @parameter it_kind      | the kinds to ask for (BIN, HU, PRODUCT of
  "!                           z2ui5_if_mob_types=>c_kind); other kinds are ignored
  "! @parameter result       | value exactly as it was handed in
  "! @raising z2ui5_cx_mob_error  | the warehouse could not be asked
  METHODS identify
    IMPORTING
      iv_warehouse  TYPE clike
      it_value      TYPE string_table
      it_kind       TYPE z2ui5_if_mob_types=>ty_t_kind
    RETURNING
      VALUE(result) TYPE ty_t_hit
    RAISING
      z2ui5_cx_mob_error.

  "! The product number a GTIN belongs to.
  "! @parameter iv_gtin     | the GTIN as scanned, 14 digits
  "! @parameter result      | initial: no product has this GTIN, or the
  "!                          implementation cannot resolve one
  "! @raising z2ui5_cx_mob_error | the warehouse could not be asked
  METHODS resolve_gtin
    IMPORTING
      iv_gtin       TYPE clike
    RETURNING
      VALUE(result) TYPE string
    RAISING
      z2ui5_cx_mob_error.

  "! The unit of measure a GTIN belongs to - a GTIN on a case and on a
  "! single piece of the same product differ.
  "! @parameter iv_gtin     | the GTIN as scanned, 14 digits
  "! @parameter result      | initial: not resolved, or the implementation
  "!                          does not know the unit
  "! @raising z2ui5_cx_mob_error | the warehouse could not be asked
  METHODS resolve_gtin_unit
    IMPORTING
      iv_gtin       TYPE clike
    RETURNING
      VALUE(result) TYPE string
    RAISING
      z2ui5_cx_mob_error.

ENDINTERFACE.
