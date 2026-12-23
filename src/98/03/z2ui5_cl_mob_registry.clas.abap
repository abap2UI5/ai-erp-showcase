"! The processes of the mobile solution - what the menu offers. The
"! application names them (its list of processes for the session), the
"! customer exit may add or remove some (z2ui5_if_mob_exit->processes);
"! the registry asks each describe( ) and keeps those it can use. Nothing
"! is looked up: a process of another module never reaches the menu.
"!
"! The registry holds no state worth keeping - create it on every
"! roundtrip. A process that cannot be used never stops the others: it is
"! left out and named in get_messages( ).
CLASS z2ui5_cl_mob_registry DEFINITION
  PUBLIC
  FINAL
  CREATE PUBLIC.

  PUBLIC SECTION.

    TYPES ty_t_process TYPE STANDARD TABLE OF REF TO z2ui5_if_mob_process WITH EMPTY KEY.
    TYPES ty_t_info TYPE STANDARD TABLE OF z2ui5_if_mob_types=>ty_s_process_info WITH EMPTY KEY.

    "! Asks every process describe( ). Never raises: a describe( ) that
    "! fails, an initial id and a second process with an id already taken
    "! are left out and reported in get_messages( ).
    "! @parameter it_process | the processes of the application, unbound ones ignored
    "! @parameter it_message | what went wrong naming them - shown with the
    "!                         messages of the registry
    METHODS constructor
      IMPORTING
        it_process TYPE ty_t_process
        it_message TYPE string_table OPTIONAL.

    "! the area of the processes that belong to no area the application
    "! names
    CONSTANTS c_area_other TYPE string VALUE `OTHER`.

    "! The processes for the menu.
    "! @parameter iv_area | only the processes of this area - not supplied:
    "!                      all of them. c_area_other: those of no area of
    "!                      it_area
    "! @parameter it_area | the areas the application names
    "! @parameter result  | sorted by sort, then title; every id unique and
    "!                      not initial; empty when there is no process
    METHODS get_list
      IMPORTING
        iv_area       TYPE clike OPTIONAL
        it_area       TYPE z2ui5_if_mob_types=>ty_t_area OPTIONAL
      RETURNING
        VALUE(result) TYPE ty_t_info.

    "! The tiles of the start screen: the areas that have a process, and
    "! one more (c_area_other, in a warehouse) when a process belongs to
    "! none of them - a process is never lost for want of a tile.
    "! @parameter it_area | the areas the application names
    "! @parameter result  | sorted by sort, then title; empty when the
    "!                      application names no area - no tiles then
    METHODS get_areas
      IMPORTING
        it_area       TYPE z2ui5_if_mob_types=>ty_t_area
      RETURNING
        VALUE(result) TYPE z2ui5_if_mob_types=>ty_t_area.

    "! One process by its id.
    "! @parameter iv_id       | the id, in any case
    "! @parameter result      | always bound
    "! @raising z2ui5_cx_mob_error | no process has this id
    METHODS get_process
      IMPORTING
        iv_id         TYPE clike
      RETURNING
        VALUE(result) TYPE REF TO z2ui5_if_mob_process
      RAISING
        z2ui5_cx_mob_error.

    "! What one process said about itself in describe( ).
    "! @parameter iv_id       | the id, in any case
    "! @raising z2ui5_cx_mob_error | no process has this id
    METHODS get_info
      IMPORTING
        iv_id         TYPE clike
      RETURNING
        VALUE(result) TYPE z2ui5_if_mob_types=>ty_s_process_info
      RAISING
        z2ui5_cx_mob_error.

    "! Why processes are missing: the messages handed in, then one text per
    "! process that was left out.
    METHODS get_messages
      RETURNING
        VALUE(result) TYPE string_table.

  PROTECTED SECTION.
  PRIVATE SECTION.

    TYPES:
      BEGIN OF ty_s_entry,
        s_info  TYPE z2ui5_if_mob_types=>ty_s_process_info,
        process TYPE REF TO z2ui5_if_mob_process,
      END OF ty_s_entry.
    TYPES ty_t_entry TYPE STANDARD TABLE OF ty_s_entry WITH EMPTY KEY.

    DATA mt_entry   TYPE ty_t_entry.
    DATA mt_message TYPE string_table.

    " asks the process describe( ) and keeps it when its id is usable
    METHODS add
      IMPORTING
        io_process TYPE REF TO z2ui5_if_mob_process.

ENDCLASS.


CLASS z2ui5_cl_mob_registry IMPLEMENTATION.

  METHOD constructor.

    mt_message = it_message.

    LOOP AT it_process INTO DATA(lo_process).
      IF lo_process IS BOUND.
        add( lo_process ).
      ENDIF.
    ENDLOOP.

    SORT mt_entry BY s_info-sort s_info-title.

  ENDMETHOD.

  METHOD add.

    DATA lv_class TYPE string.

    TRY.
        lv_class = zabaputil_cl_util_util_context=>rtti_get_classname_by_ref( io_process ).
        DATA(ls_info) = io_process->describe( ).
      CATCH cx_root INTO DATA(lx_error).
        INSERT |Process class { lv_class } skipped: { lx_error->get_text( ) }| INTO TABLE mt_message.
        RETURN.
    ENDTRY.

    ls_info-id   = to_upper( condense( ls_info-id ) ).
    ls_info-area = to_upper( condense( ls_info-area ) ).
    IF ls_info-id IS INITIAL.
      INSERT |Process class { lv_class } skipped: it has no id| INTO TABLE mt_message.
      RETURN.
    ENDIF.
    IF line_exists( mt_entry[ s_info-id = ls_info-id ] ).
      " never pick one silently: the menu would depend on the lookup order
      INSERT |Process class { lv_class } skipped: the id { ls_info-id } is taken by another process| INTO TABLE mt_message.
      RETURN.
    ENDIF.
    IF ls_info-title IS INITIAL.
      ls_info-title = ls_info-id.
    ENDIF.

    INSERT VALUE #( s_info  = ls_info
                    process = io_process ) INTO TABLE mt_entry.

  ENDMETHOD.

  METHOD get_list.

    DATA(lv_area) = to_upper( condense( iv_area ) ).
    DATA(lt_area) = get_areas( it_area ).

    LOOP AT mt_entry INTO DATA(ls_entry).
      DATA(lv_named) = xsdbool( ls_entry-s_info-area <> c_area_other
                            AND line_exists( lt_area[ id = ls_entry-s_info-area ] ) ).
      IF lv_area IS INITIAL
          OR ( lv_area = c_area_other AND lv_named = abap_false )
          OR ( lv_area <> c_area_other AND lv_named = abap_true AND lv_area = ls_entry-s_info-area ).
        INSERT ls_entry-s_info INTO TABLE result.
      ENDIF.
    ENDLOOP.

  ENDMETHOD.

  METHOD get_areas.

    IF it_area IS INITIAL.
      RETURN.
    ENDIF.

    LOOP AT it_area INTO DATA(ls_area).
      ls_area-id = to_upper( condense( ls_area-id ) ).
      IF ls_area-id IS INITIAL OR ls_area-id = c_area_other OR line_exists( result[ id = ls_area-id ] )
          OR NOT line_exists( mt_entry[ s_info-area = ls_area-id ] ).
        CONTINUE.
      ENDIF.
      IF ls_area-title IS INITIAL.
        ls_area-title = ls_area-id.
      ENDIF.
      INSERT ls_area INTO TABLE result.
    ENDLOOP.
    SORT result BY sort title.

    " what belongs to none of them works as it always did: in a warehouse
    LOOP AT mt_entry INTO DATA(ls_entry).
      IF NOT line_exists( result[ id = ls_entry-s_info-area ] ).
        INSERT VALUE #( id              = c_area_other
                        title           = `Other`
                        needs_warehouse = abap_true ) INTO TABLE result.
        EXIT.
      ENDIF.
    ENDLOOP.

  ENDMETHOD.

  METHOD get_process.

    DATA(lv_id) = to_upper( condense( iv_id ) ).
    READ TABLE mt_entry INTO DATA(ls_entry) WITH KEY s_info-id = lv_id.
    IF sy-subrc <> 0.
      RAISE EXCEPTION TYPE z2ui5_cx_mob_error
        EXPORTING
          text = |Process { lv_id } is not available|.
    ENDIF.
    result = ls_entry-process.

  ENDMETHOD.

  METHOD get_info.

    DATA(lv_id) = to_upper( condense( iv_id ) ).
    READ TABLE mt_entry INTO DATA(ls_entry) WITH KEY s_info-id = lv_id.
    IF sy-subrc <> 0.
      RAISE EXCEPTION TYPE z2ui5_cx_mob_error
        EXPORTING
          text = |Process { lv_id } is not available|.
    ENDIF.
    result = ls_entry-s_info.

  ENDMETHOD.

  METHOD get_messages.

    result = mt_message.

  ENDMETHOD.

ENDCLASS.
