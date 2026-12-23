"! The common entry of every app: what each app has to do in every
"! roundtrip before its own code runs, done once, here.
"!
"! <ul>
"! <li>Each roundtrip selects the embedded mock before any business call.</li>
"! <li>A standalone launch joins the current shift. Every
"! session begins with the same data. An app another app opens with a source
"! (its factory sets source_kind) goes on with the data of that one. An app
"! that decides this otherwise redefines begins_anew( ).</li>
"! <li>the message strip of the app (z2ui5_cl_utk_msg_strip of ui-toolkit):
"! the app sets it in its events (strip->set( ), set_texts( ), set_by_msg( ),
"! clear( )) and renders it in its view (strip->set_output( )). More than one
"! message: the link of the strip opens them one by one in a popup - main( )
"! takes that event before the app.</li>
"! </ul>
"!
"! An app inherits from this class and implements app_main( ) instead of
"! z2ui5_if_app~main. It neither sets nor asks the mode itself: what it
"! starts with on the sample data comes from the mock of business-api
"! (sample( ), sample_rows( )), the source it hands on to another app goes
"! with url_start( ).
CLASS zcerp_cl_99_app DEFINITION
  PUBLIC
  ABSTRACT
  CREATE PUBLIC.

  PUBLIC SECTION.
    INTERFACES z2ui5_if_app
      FINAL METHODS main.

    "! What the last step of the app has to say - public, the view binds it
    DATA strip TYPE REF TO z2ui5_cl_utk_msg_strip.

    METHODS constructor.
    DATA from_shift TYPE abap_bool.
    METHODS continue_shift.

  PROTECTED SECTION.

    "! A supplied source marks navigation from a parent app.
    DATA source_kind TYPE string.

    "! What z2ui5_if_app~main of the app did - the source is already set.
    METHODS app_main ABSTRACT
      IMPORTING
        client TYPE REF TO z2ui5_if_client.

    "! On the sample data: whether they go back to their initial state when
    "! the app starts - by default when it was started on its own. A start
    "! page leaves them as they are (it opens apps, it changes nothing); the
    "! scanner app joins the same shift.
    "! @parameter on_its_own | the app was started on its own and read the
    "!                         start parameter source - else another app
    "!                         gave it its source
    METHODS begins_anew
      IMPORTING
        on_its_own    TYPE abap_bool
      RETURNING
        VALUE(result) TYPE abap_bool.

    "! Join the shared sample data - the button of an app that offers them where the system has
    "! nothing to show
    METHODS demo_begin.

    "! The default of the user for a field, such as the plant (WRK) or the
    "! warehouse number (/SCWM/LGN) - the parameter of the user on the
    "! system, that of the test data on the sample data. An app fills an
    "! empty field with it when it starts.
    "! @parameter id     | the parameter ID
    "! @parameter result | the value; empty when the user has none
    METHODS user_default
      IMPORTING
        id            TYPE clike
      RETURNING
        VALUE(result) TYPE string.

    "! On the sample data: what the app starts with, so it shows something at
    "! once - an order, a product, a storage type. The values are those of
    "! the mock of business-api; on the system nothing.
    "! @parameter key    | the key of the mock, such as EWM_LIFT_STORAGE_TYPE
    "! @parameter result | the value; empty on the system
    METHODS sample
      IMPORTING
        key           TYPE clike
      RETURNING
        VALUE(result) TYPE string.

    "! On the sample data: the rows an input table of the app starts with -
    "! the lines of a goods movement, of an allocation. Fills the fields the
    "! mock of business-api names into the rows, from the first one, and adds
    "! rows where the table has too few; a field the row does not have is
    "! left out. On the system the rows stay as they are.
    "! @parameter key  | the key of the mock, such as IM_GM_LINES
    "! @parameter rows | the input table of the app
    METHODS sample_rows
      IMPORTING
        key  TYPE clike
      CHANGING
        !rows TYPE STANDARD TABLE.

    "! The address of an app the app opens in a new tab, with one start
    "! parameter - and the source of this app, so that the other one works
    "! on the same data.
    "! @parameter app   | the class of the app
    "! @parameter param | the name of the start parameter
    "! @parameter value | its value
    METHODS url_start
      IMPORTING
        app           TYPE clike
        param         TYPE clike
        !value        TYPE clike
      RETURNING
        VALUE(result) TYPE string.

  PRIVATE SECTION.

ENDCLASS.


CLASS zcerp_cl_99_app IMPLEMENTATION.

  METHOD continue_shift.
    from_shift = abap_true.
    source_kind = zcerp_cl_99_app_source=>c_demo.
  ENDMETHOD.

  METHOD constructor.

    strip = z2ui5_cl_utk_msg_strip=>factory( ).

  ENDMETHOD.

  METHOD z2ui5_if_app~main.

    DATA(lv_on_its_own) = xsdbool( source_kind IS INITIAL ).
    source_kind = zcerp_cl_99_app_source=>c_demo.
    IF client->check_on_init( ) = abap_true AND begins_anew( lv_on_its_own ) = abap_true.
      zcerp_cl_99_app_source=>join_shift( ).
    ENDIF.

    IF zcerp_cl_99_showcase=>prepare_journey( client ) = abap_true.
      RETURN.
    ENDIF.
    " the link of the strip: its messages one by one in a popup - back from
    " it, the app displays its view again as after any popup
    IF client->check_on_event( ) = abap_true AND strip IS BOUND AND strip->main( client ) = abap_true.
      RETURN.
    ENDIF.

    app_main( client ).

  ENDMETHOD.

  METHOD begins_anew.

    result = on_its_own.

  ENDMETHOD.

  METHOD demo_begin.

    source_kind = zcerp_cl_99_app_source=>c_demo.
    zcerp_cl_99_app_source=>join_shift( ).

  ENDMETHOD.

  METHOD user_default.

    result = zcerp_cl_99_app_source=>user_parameter( id ).

  ENDMETHOD.

  METHOD sample.

    result = zcerp_cl_99_app_source=>sample_start( key ).

  ENDMETHOD.

  METHOD sample_rows.

    FIELD-SYMBOLS <ls_row>   TYPE any.
    FIELD-SYMBOLS <lv_field> TYPE any.

    LOOP AT zcerp_cl_99_app_source=>sample_rows( key ) INTO DATA(ls_cell).
      WHILE lines( rows ) < ls_cell-row.
        APPEND INITIAL LINE TO rows.
      ENDWHILE.
      READ TABLE rows INDEX ls_cell-row ASSIGNING <ls_row>.
      IF sy-subrc <> 0.
        CONTINUE.
      ENDIF.
      ASSIGN COMPONENT ls_cell-field OF STRUCTURE <ls_row> TO <lv_field>.
      IF sy-subrc = 0.
        <lv_field> = ls_cell-value.
      ENDIF.
    ENDLOOP.

  ENDMETHOD.

  METHOD url_start.

    result = |?app_start={ app }&{ param }={ value }|.
    IF source_kind IS NOT INITIAL.
      result = |{ result }&source={ source_kind }|.
    ENDIF.

  ENDMETHOD.

ENDCLASS.
