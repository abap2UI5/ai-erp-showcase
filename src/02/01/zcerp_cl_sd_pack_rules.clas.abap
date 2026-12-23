"! <p class="shorttext synchronized" lang="en">Packing desk - what may be packed</p>
"!
"! The rules of the packing desk, apart from the screen and from where the
"! delivery comes from: how much of an item is packed and how much is
"! still open, whether a quantity, a handling unit or a deletion is
"! allowed, which item a scan means and in which order the handling units
"! are shown - a handling unit below the one it is packed into. The app
"! checks with them before it posts, the made-up deliveries answer by them.
CLASS zcerp_cl_sd_pack_rules DEFINITION
  PUBLIC
  FINAL
  CREATE PUBLIC.

  PUBLIC SECTION.

    " a handling unit and how deep it lies: 0 on top, 1 in another one ...
    TYPES:
      BEGIN OF ty_s_node,
        handling_unit TYPE string,
        level         TYPE i,
      END OF ty_s_node.
    TYPES ty_t_node TYPE STANDARD TABLE OF ty_s_node WITH EMPTY KEY.

    "! How much of an item is packed, in all handling units together
    CLASS-METHODS packed_quantity
      IMPORTING
        contents      TYPE zcerp_if_sd_pack_source=>ty_t_content
        item          TYPE string
        handling_unit TYPE string OPTIONAL
      RETURNING
        VALUE(result) TYPE zcerp_if_sd_pack_source=>ty_quantity.

    "! How much of an item is still to be packed - never below 0
    CLASS-METHODS open_quantity
      IMPORTING
        items         TYPE zcerp_if_sd_pack_source=>ty_t_item
        contents      TYPE zcerp_if_sd_pack_source=>ty_t_content
        item          TYPE string
      RETURNING
        VALUE(result) TYPE zcerp_if_sd_pack_source=>ty_quantity.

    "! Why a quantity of an item may not be packed into a handling unit -
    "! initial: it may
    CLASS-METHODS pack_check
      IMPORTING
        header        TYPE zcerp_if_sd_pack_source=>ty_s_delivery
        items         TYPE zcerp_if_sd_pack_source=>ty_t_item
        hus           TYPE zcerp_if_sd_pack_source=>ty_t_hu
        contents      TYPE zcerp_if_sd_pack_source=>ty_t_content
        handling_unit TYPE string
        item          TYPE string
        quantity      TYPE zcerp_if_sd_pack_source=>ty_quantity
      RETURNING
        VALUE(result) TYPE string.

    "! Why a quantity of an item may not be taken out of a handling unit -
    "! initial: it may
    CLASS-METHODS unpack_check
      IMPORTING
        header        TYPE zcerp_if_sd_pack_source=>ty_s_delivery
        contents      TYPE zcerp_if_sd_pack_source=>ty_t_content
        handling_unit TYPE string
        item          TYPE string
        quantity      TYPE zcerp_if_sd_pack_source=>ty_quantity
      RETURNING
        VALUE(result) TYPE string.

    "! Why a handling unit may not be packed into another one - initial: it
    "! may. Not into itself, not into one that lies in it, and not while it
    "! lies in a third one.
    "! @parameter handling_unit | the outer handling unit
    "! @parameter sub_hu        | the one to be packed into it
    CLASS-METHODS hu_pack_check
      IMPORTING
        header        TYPE zcerp_if_sd_pack_source=>ty_s_delivery
        hus           TYPE zcerp_if_sd_pack_source=>ty_t_hu
        handling_unit TYPE string
        sub_hu        TYPE string
      RETURNING
        VALUE(result) TYPE string.

    "! Why a handling unit may not be taken out of another one - initial: it may
    CLASS-METHODS hu_unpack_check
      IMPORTING
        header        TYPE zcerp_if_sd_pack_source=>ty_s_delivery
        hus           TYPE zcerp_if_sd_pack_source=>ty_t_hu
        handling_unit TYPE string
        sub_hu        TYPE string
      RETURNING
        VALUE(result) TYPE string.

    "! Why a handling unit may not be deleted - initial: it may. Only an
    "! empty one is deleted: what it holds is taken out first.
    CLASS-METHODS delete_check
      IMPORTING
        header        TYPE zcerp_if_sd_pack_source=>ty_s_delivery
        hus           TYPE zcerp_if_sd_pack_source=>ty_t_hu
        contents      TYPE zcerp_if_sd_pack_source=>ty_t_content
        handling_unit TYPE string
      RETURNING
        VALUE(result) TYPE string.

    "! The item a scan means: the first item of the material that is still
    "! open, else the item of that number, else the first item of the
    "! material at all - initial: none
    CLASS-METHODS item_of_scan
      IMPORTING
        items         TYPE zcerp_if_sd_pack_source=>ty_t_item
        contents      TYPE zcerp_if_sd_pack_source=>ty_t_content
        scan          TYPE string
      RETURNING
        VALUE(result) TYPE string.

    "! abap_true when handling_unit lies in ancestor, directly or deeper
    CLASS-METHODS is_inside
      IMPORTING
        hus           TYPE zcerp_if_sd_pack_source=>ty_t_hu
        handling_unit TYPE string
        ancestor      TYPE string
      RETURNING
        VALUE(result) TYPE abap_bool.

    "! The handling units in the order they are shown: each one followed by
    "! what is packed into it, with its depth
    CLASS-METHODS tree
      IMPORTING
        hus           TYPE zcerp_if_sd_pack_source=>ty_t_hu
      RETURNING
        VALUE(result) TYPE ty_t_node.

    "! A key as compared: upper case, no blanks, a number without leading zeros
    CLASS-METHODS key_of
      IMPORTING
        val           TYPE clike
      RETURNING
        VALUE(result) TYPE string.

  PROTECTED SECTION.

    CLASS-METHODS posted_check
      IMPORTING
        header        TYPE zcerp_if_sd_pack_source=>ty_s_delivery
      RETURNING
        VALUE(result) TYPE string.

    CLASS-METHODS tree_add
      IMPORTING
        hus    TYPE zcerp_if_sd_pack_source=>ty_t_hu
        parent TYPE string
        level  TYPE i
      CHANGING
        nodes  TYPE ty_t_node.

  PRIVATE SECTION.
ENDCLASS.


CLASS zcerp_cl_sd_pack_rules IMPLEMENTATION.

  METHOD packed_quantity.

    LOOP AT contents INTO DATA(ls_content) WHERE kind = zcerp_if_sd_pack_source=>cs_kind-material.
      IF key_of( ls_content-item ) <> key_of( item ).
        CONTINUE.
      ENDIF.
      IF handling_unit IS NOT INITIAL AND key_of( ls_content-handling_unit ) <> key_of( handling_unit ).
        CONTINUE.
      ENDIF.
      result = result + ls_content-quantity.
    ENDLOOP.

  ENDMETHOD.

  METHOD open_quantity.

    LOOP AT items INTO DATA(ls_item).
      IF key_of( ls_item-item ) = key_of( item ).
        result = ls_item-quantity - packed_quantity( contents = contents
                                                     item     = item ).
        EXIT.
      ENDIF.
    ENDLOOP.
    IF result < 0.
      result = 0.
    ENDIF.

  ENDMETHOD.

  METHOD pack_check.

    result = posted_check( header ).
    IF result IS NOT INITIAL.
      RETURN.
    ENDIF.

    IF handling_unit IS INITIAL.
      result = `Create or choose a handling unit first.`.
      RETURN.
    ENDIF.
    LOOP AT hus TRANSPORTING NO FIELDS WHERE handling_unit = handling_unit.
      EXIT.
    ENDLOOP.
    IF sy-subrc <> 0.
      result = |Handling unit { handling_unit } does not belong to the delivery.|.
      RETURN.
    ENDIF.

    LOOP AT items INTO DATA(ls_item).
      IF key_of( ls_item-item ) = key_of( item ).
        EXIT.
      ENDIF.
      CLEAR ls_item.
    ENDLOOP.
    IF ls_item IS INITIAL.
      result = |Item { item } does not exist in the delivery.|.
      RETURN.
    ENDIF.

    IF quantity <= 0.
      result = `Enter a quantity greater than 0.`.
      RETURN.
    ENDIF.

    DATA(lv_open) = open_quantity( items    = items
                                   contents = contents
                                   item     = item ).
    IF quantity > lv_open.
      result = |Item { ls_item-item } ({ ls_item-material }): only { zabaputil_cl_util_util_context=>conv_number_to_string_short( lv_open ) } { ls_item-unit } open.|.
    ENDIF.

  ENDMETHOD.

  METHOD unpack_check.

    result = posted_check( header ).
    IF result IS NOT INITIAL.
      RETURN.
    ENDIF.

    IF quantity <= 0.
      result = `Enter a quantity greater than 0.`.
      RETURN.
    ENDIF.

    DATA(lv_packed) = packed_quantity( contents      = contents
                                       item          = item
                                       handling_unit = handling_unit ).
    IF quantity > lv_packed.
      result = |Handling unit { handling_unit } holds only { zabaputil_cl_util_util_context=>conv_number_to_string_short( lv_packed ) } of item { item }.|.
    ENDIF.

  ENDMETHOD.

  METHOD hu_pack_check.

    result = posted_check( header ).
    IF result IS NOT INITIAL.
      RETURN.
    ENDIF.

    IF handling_unit IS INITIAL OR sub_hu IS INITIAL.
      result = `Enter both handling units.`.
      RETURN.
    ENDIF.
    IF handling_unit = sub_hu.
      result = |Handling unit { sub_hu } cannot be packed into itself.|.
      RETURN.
    ENDIF.

    READ TABLE hus INTO DATA(ls_outer) WITH KEY handling_unit = handling_unit.
    IF sy-subrc <> 0.
      result = |Handling unit { handling_unit } does not belong to the delivery.|.
      RETURN.
    ENDIF.
    READ TABLE hus INTO DATA(ls_inner) WITH KEY handling_unit = sub_hu.
    IF sy-subrc <> 0.
      result = |Handling unit { sub_hu } does not belong to the delivery.|.
      RETURN.
    ENDIF.

    IF ls_inner-parent = handling_unit.
      result = |Handling unit { sub_hu } is already in { handling_unit }.|.
    ELSEIF ls_inner-parent IS NOT INITIAL.
      result = |Handling unit { sub_hu } is in { ls_inner-parent } - unpack it first.|.
    ELSEIF is_inside( hus           = hus
                      handling_unit = ls_outer-handling_unit
                      ancestor      = sub_hu ) = abap_true.
      result = |Handling unit { handling_unit } is itself in { sub_hu }.|.
    ENDIF.

  ENDMETHOD.

  METHOD hu_unpack_check.

    result = posted_check( header ).
    IF result IS NOT INITIAL.
      RETURN.
    ENDIF.

    READ TABLE hus INTO DATA(ls_inner) WITH KEY handling_unit = sub_hu.
    IF sy-subrc <> 0.
      result = |Handling unit { sub_hu } does not belong to the delivery.|.
    ELSEIF ls_inner-parent <> handling_unit OR handling_unit IS INITIAL.
      result = |Handling unit { sub_hu } is not in { handling_unit }.|.
    ENDIF.

  ENDMETHOD.

  METHOD delete_check.

    result = posted_check( header ).
    IF result IS NOT INITIAL.
      RETURN.
    ENDIF.

    READ TABLE hus TRANSPORTING NO FIELDS WITH KEY handling_unit = handling_unit.
    IF sy-subrc <> 0.
      result = |Handling unit { handling_unit } does not belong to the delivery.|.
      RETURN.
    ENDIF.
    READ TABLE contents TRANSPORTING NO FIELDS WITH KEY handling_unit = handling_unit.
    IF sy-subrc = 0.
      result = |Handling unit { handling_unit } is not empty - unpack it first.|.
    ENDIF.

  ENDMETHOD.

  METHOD item_of_scan.

    DATA(lv_scan) = key_of( scan ).
    IF lv_scan IS INITIAL.
      RETURN.
    ENDIF.

    " the material, with something still to pack
    LOOP AT items INTO DATA(ls_item).
      IF key_of( ls_item-material ) = lv_scan
          AND open_quantity( items    = items
                             contents = contents
                             item     = ls_item-item ) > 0.
        result = ls_item-item.
        RETURN.
      ENDIF.
    ENDLOOP.

    " the number of an item
    LOOP AT items INTO ls_item.
      IF key_of( ls_item-item ) = lv_scan.
        result = ls_item-item.
        RETURN.
      ENDIF.
    ENDLOOP.

    " the material, packed already - the check then says so
    LOOP AT items INTO ls_item.
      IF key_of( ls_item-material ) = lv_scan.
        result = ls_item-item.
        RETURN.
      ENDIF.
    ENDLOOP.

  ENDMETHOD.

  METHOD is_inside.

    DATA lv_current TYPE string.
    DATA lv_steps   TYPE i.

    lv_current = handling_unit.
    " the steps are counted: a loop in the data must not hang the screen
    WHILE lv_current IS NOT INITIAL AND lv_steps < 100.
      lv_steps = lv_steps + 1.
      READ TABLE hus INTO DATA(ls_hu) WITH KEY handling_unit = lv_current.
      IF sy-subrc <> 0.
        RETURN.
      ENDIF.
      IF ls_hu-parent = ancestor AND ancestor IS NOT INITIAL.
        result = abap_true.
        RETURN.
      ENDIF.
      lv_current = ls_hu-parent.
    ENDWHILE.

  ENDMETHOD.

  METHOD tree.

    tree_add( EXPORTING hus    = hus
                        parent = ``
                        level  = 0
              CHANGING  nodes  = result ).

    " a handling unit whose parent is not in the list is shown on top
    LOOP AT hus INTO DATA(ls_hu).
      READ TABLE result TRANSPORTING NO FIELDS WITH KEY handling_unit = ls_hu-handling_unit.
      IF sy-subrc <> 0.
        INSERT VALUE #( handling_unit = ls_hu-handling_unit ) INTO TABLE result.
        tree_add( EXPORTING hus    = hus
                            parent = ls_hu-handling_unit
                            level  = 1
                  CHANGING  nodes  = result ).
      ENDIF.
    ENDLOOP.

  ENDMETHOD.

  METHOD tree_add.

    IF level > 20.
      RETURN.
    ENDIF.
    LOOP AT hus INTO DATA(ls_hu) WHERE parent = parent.
      READ TABLE nodes TRANSPORTING NO FIELDS WITH KEY handling_unit = ls_hu-handling_unit.
      IF sy-subrc = 0.
        CONTINUE.
      ENDIF.
      INSERT VALUE #( handling_unit = ls_hu-handling_unit
                      level         = level ) INTO TABLE nodes.
      tree_add( EXPORTING hus    = hus
                          parent = ls_hu-handling_unit
                          level  = level + 1
                CHANGING  nodes  = nodes ).
    ENDLOOP.

  ENDMETHOD.

  METHOD key_of.

    result = to_upper( replace( val  = CONV string( val )
                                sub  = ` `
                                with = ``
                                occ  = 0 ) ).
    IF result IS NOT INITIAL AND result CO `0123456789`.
      result = shift_left( val = result
                           sub = `0` ).
      IF result IS INITIAL.
        result = `0`.
      ENDIF.
    ENDIF.

  ENDMETHOD.

  METHOD posted_check.

    IF header-gi_posted = abap_true.
      result = |The goods issue of delivery { header-delivery } is posted - it cannot be packed any more.|.
    ENDIF.

  ENDMETHOD.

ENDCLASS.
