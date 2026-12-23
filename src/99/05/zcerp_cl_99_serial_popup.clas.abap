"! <p class="shorttext synchronized" lang="en">Serial numbers of a posting - capture and check</p>
"!
"! The serial numbers that go with a quantity, for every app that posts
"! one. The popups are those of ui-toolkit - no dialog of its own:
"! <ul>
"! <li>pick( ): the serial numbers of the stock are known - tick them in
"! z2ui5_cl_utk_pop_select</li>
"! <li>enter( ): they are not - type or scan them, one per line, in
"! z2ui5_cl_utk_pop_textedit</li>
"! </ul>
"! The app opens the popup with client->nav_app_call( ), reads what came
"! back with result( ) once it is navigated back, and asks check( ) whether
"! the serial numbers fit the quantity before it posts.
CLASS zcerp_cl_99_serial_popup DEFINITION
  PUBLIC
  FINAL
  CREATE PUBLIC.

  PUBLIC SECTION.

    TYPES:
      "! A row of the pick list - the column ZZSELKZ ticks it beforehand
      BEGIN OF ty_s_pick,
        serial  TYPE string,
        zzselkz TYPE abap_bool,
      END OF ty_s_pick.
    TYPES ty_t_pick TYPE STANDARD TABLE OF ty_s_pick WITH EMPTY KEY.

    "! A popup to tick the serial numbers out of those of the stock
    "! @parameter serials  | the serial numbers of the stock
    "! @parameter quantity | how many are to be ticked - for the title
    "! @parameter selected | ticked beforehand
    CLASS-METHODS pick
      IMPORTING
        serials       TYPE string_table
        quantity      TYPE i
        selected      TYPE string_table OPTIONAL
      RETURNING
        VALUE(result) TYPE REF TO z2ui5_if_app.

    "! A popup to type or scan the serial numbers, one per line
    "! @parameter quantity | how many are to be entered - for the title; not
    "!                       supplied: the serial numbers count themselves
    "! @parameter serials  | entered before, shown again
    CLASS-METHODS enter
      IMPORTING
        quantity      TYPE i OPTIONAL
        serials       TYPE string_table OPTIONAL
      RETURNING
        VALUE(result) TYPE REF TO z2ui5_if_app.

    "! What the popup of pick( ) or enter( ) returned
    "! @parameter app       | the popup, client->get_app_prev( )
    "! @parameter serials   | the serial numbers - initial when cancelled
    "! @parameter confirmed | the user confirmed the popup
    CLASS-METHODS result
      IMPORTING
        app       TYPE REF TO z2ui5_if_app
      EXPORTING
        serials   TYPE string_table
        confirmed TYPE abap_bool.

    "! The serial numbers of a text: one per line, or separated by commas,
    "! semicolons or blanks - trimmed, in upper case, empty ones left out
    CLASS-METHODS split
      IMPORTING
        text          TYPE string
      RETURNING
        VALUE(result) TYPE string_table.

    "! What is wrong with serial numbers for a quantity, as texts - empty
    "! when they fit: as many as the quantity, none twice, and with known
    "! only those of the stock
    CLASS-METHODS check
      IMPORTING
        serials       TYPE string_table
        quantity      TYPE i
        known         TYPE string_table OPTIONAL
      RETURNING
        VALUE(result) TYPE string_table.

  PROTECTED SECTION.
  PRIVATE SECTION.
ENDCLASS.


CLASS zcerp_cl_99_serial_popup IMPLEMENTATION.

  METHOD pick.

    DATA lt_pick TYPE ty_t_pick.

    LOOP AT serials INTO DATA(lv_serial).
      INSERT VALUE #( serial  = lv_serial
                      zzselkz = xsdbool( line_exists( selected[ table_line = lv_serial ] ) ) ) INTO TABLE lt_pick.
    ENDLOOP.

    result = z2ui5_cl_utk_pop_select=>factory( i_tab         = lt_pick
                                               i_title       = |Select { quantity } serial numbers|
                                               i_multiselect = abap_true ).

  ENDMETHOD.

  METHOD enter.

    result = z2ui5_cl_utk_pop_textedit=>factory( i_textarea       = concat_lines_of( table = serials
                                                                                     sep   = |\n| )
                                                 i_title          = COND #( WHEN quantity IS SUPPLIED
                                                                            THEN |Enter { quantity } serial numbers, one per line|
                                                                            ELSE `Enter serial numbers, one per line` )
                                                 i_check_editable = abap_true ).

  ENDMETHOD.

  METHOD result.

    FIELD-SYMBOLS <lt_pick> TYPE ty_t_pick.

    CLEAR: serials, confirmed.

    IF app IS INSTANCE OF z2ui5_cl_utk_pop_select.
      DATA(ls_select) = CAST z2ui5_cl_utk_pop_select( app )->result( ).
      confirmed = ls_select-check_confirmed.
      IF confirmed = abap_false OR ls_select-table IS NOT BOUND.
        RETURN.
      ENDIF.
      ASSIGN ls_select-table->* TO <lt_pick>.
      LOOP AT <lt_pick> INTO DATA(ls_pick).
        INSERT ls_pick-serial INTO TABLE serials.
      ENDLOOP.
    ELSEIF app IS INSTANCE OF z2ui5_cl_utk_pop_textedit.
      DATA(ls_text) = CAST z2ui5_cl_utk_pop_textedit( app )->result( ).
      confirmed = ls_text-check_confirmed.
      IF confirmed = abap_true.
        serials = split( ls_text-text ).
      ENDIF.
    ENDIF.

  ENDMETHOD.

  METHOD split.

    " serial numbers are upper case in the system
    LOOP AT zabaputil_cl_util_util_context=>c_split_any( text ) INTO DATA(lv_part).
      INSERT to_upper( lv_part ) INTO TABLE result.
    ENDLOOP.

  ENDMETHOD.

  METHOD check.

    DATA lt_seen TYPE string_table.

    IF lines( serials ) <> quantity.
      INSERT |{ lines( serials ) } serial numbers for the quantity { quantity } - there must be as many.| INTO TABLE result.
    ENDIF.

    LOOP AT serials INTO DATA(lv_serial).
      IF line_exists( lt_seen[ table_line = lv_serial ] ).
        INSERT |Serial number { lv_serial } is listed twice.| INTO TABLE result.
        CONTINUE.
      ENDIF.
      INSERT lv_serial INTO TABLE lt_seen.
      IF known IS SUPPLIED AND NOT line_exists( known[ table_line = lv_serial ] ).
        INSERT |Serial number { lv_serial } is not in stock here.| INTO TABLE result.
      ENDIF.
    ENDLOOP.

  ENDMETHOD.

ENDCLASS.
