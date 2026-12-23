"! Optional movement-type overrides for simulated postings.
CLASS zcerp_cl_im_move_settings DEFINITION
  PUBLIC
  FINAL
  CREATE PUBLIC.

  PUBLIC SECTION.

    "! The movement type posted for each kind of posting, from the rows of
    "! the demo configuration: one row per kind of cs_movement that has a movement
    "! type, rows for other kinds or without a movement type left out
    CLASS-METHODS sets_of
      IMPORTING
        rows          TYPE zcerp_if_im_move_source=>ty_t_movement_set
      RETURNING
        VALUE(result) TYPE zcerp_if_im_move_source=>ty_t_movement_set.

    "! The movement type posted for a kind of posting - the kind itself
    "! where nothing is set up
    CLASS-METHODS posted_of
      IMPORTING
        sets          TYPE zcerp_if_im_move_source=>ty_t_movement_set
        movement_type TYPE string
      RETURNING
        VALUE(result) TYPE string.

  PROTECTED SECTION.
  PRIVATE SECTION.
ENDCLASS.


CLASS zcerp_cl_im_move_settings IMPLEMENTATION.

  METHOD sets_of.

    DATA(ls_movement) = zcerp_if_im_move_source=>cs_movement.
    DATA(lt_kind) = VALUE string_table( ( ls_movement-location )
                                        ( ls_movement-plant )
                                        ( ls_movement-from_inspection )
                                        ( ls_movement-to_inspection )
                                        ( ls_movement-from_blocked )
                                        ( ls_movement-to_blocked )
                                        ( ls_movement-cost_center )
                                        ( ls_movement-order_issue ) ).

    LOOP AT lt_kind INTO DATA(lv_kind).
      DATA(lv_posted) = VALUE string( ).
      LOOP AT rows INTO DATA(ls_row).
        IF condense( ls_row-movement_type ) = lv_kind.
          lv_posted = to_upper( condense( ls_row-posted_type ) ).
        ENDIF.
      ENDLOOP.
      INSERT VALUE #( movement_type = lv_kind
                      posted_type   = COND #( WHEN lv_posted IS INITIAL THEN lv_kind ELSE lv_posted ) ) INTO TABLE result.
    ENDLOOP.

  ENDMETHOD.

  METHOD posted_of.

    result = VALUE #( sets[ movement_type = movement_type ]-posted_type OPTIONAL ).
    IF result IS INITIAL.
      result = movement_type.
    ENDIF.

  ENDMETHOD.

ENDCLASS.
