"! <p class="shorttext synchronized" lang="en">Mobile SDK - what the camera and the OCR feed in</p>
"!
"! What the app (z2ui5_cl_mob_app) makes of a picture: the entries that go
"! into the scan field one after the other, each as if it had been
"! scanned or typed.
"! <ul>
"! <li>the camera (z2ui5_cl_cci_barcode_scan) reads every code of the
"! picture once: one entry per code, in the order it read them</li>
"! <li>while the step whose turn it is takes a code that identical labels
"! carry (ty_s_step_info-count), the camera counts the labels: the code,
"! then the number of its labels as a quantity - twelve cartons with one
"! EAN are the EAN and 12. The number is fed only where the code was
"! taken</li>
"! <li>the text recognition (z2ui5_cl_cci_ocr) reads lines: one entry per
"! line that is not empty, its blanks condensed. The app takes the first
"! line a step accepts - a type plate has more lines than the step
"! wants</li>
"! </ul>
"! No backend call and no state.
CLASS z2ui5_cl_mob_feed DEFINITION
  PUBLIC
  FINAL
  CREATE PUBLIC.

  PUBLIC SECTION.

    TYPES:
      "! a code as the camera delivers it - the fields of
      "! z2ui5_cl_cci_barcode_scan=>ty_s_code
      BEGIN OF ty_s_code,
        text   TYPE string,
        format TYPE string,
        "! the labels that carry the code - 1 unless the camera counts
        count  TYPE i,
      END OF ty_s_code.
    TYPES ty_t_code TYPE STANDARD TABLE OF ty_s_code WITH EMPTY KEY.

    TYPES:
      "! one entry of the scan field
      BEGIN OF ty_s_entry,
        "! as the scan field takes it
        value   TYPE string,
        "! initial: read as a scan is read; a value of
        "! z2ui5_if_mob_types=>c_kind: taken as that kind, without parse or
        "! lookup
        kind    TYPE z2ui5_if_mob_types=>ty_kind,
        "! the entry belongs to the one before it - the count of a code: it
        "! is fed only where that one was taken
        follows TYPE abap_bool,
      END OF ty_s_entry.
    TYPES ty_t_entry TYPE STANDARD TABLE OF ty_s_entry WITH EMPTY KEY.

    "! Whether the camera counts labels now.
    "! @parameter is_step       | the step whose turn it is - initial: none
    "! @parameter iv_question   | a question is open: the answer comes
    "!                            first, the camera reads as always
    CLASS-METHODS counts
      IMPORTING
        is_step       TYPE z2ui5_if_mob_types=>ty_s_step_info
        iv_question   TYPE abap_bool DEFAULT abap_false
      RETURNING
        VALUE(result) TYPE abap_bool.

    "! The entries of the codes of the camera.
    "! @parameter it_code  | the codes, in the order the camera read them
    "! @parameter iv_count | the camera counted labels (counts( )): every
    "!                       code is followed by the number of its labels,
    "!                       at least 1, as a quantity
    CLASS-METHODS of_camera
      IMPORTING
        it_code       TYPE ty_t_code
        iv_count      TYPE abap_bool DEFAULT abap_false
      RETURNING
        VALUE(result) TYPE ty_t_entry.

    "! The entries of a recognised text: one per line that is not empty,
    "! blanks condensed, in the order of the lines.
    "! @parameter iv_text | the text, lines separated by a line feed (a
    "!                      carriage return before it is dropped)
    CLASS-METHODS of_text
      IMPORTING
        iv_text       TYPE clike
      RETURNING
        VALUE(result) TYPE ty_t_entry.

  PROTECTED SECTION.
  PRIVATE SECTION.
ENDCLASS.


CLASS z2ui5_cl_mob_feed IMPLEMENTATION.

  METHOD counts.

    result = xsdbool( is_step-count = abap_true AND iv_question = abap_false ).

  ENDMETHOD.

  METHOD of_camera.

    LOOP AT it_code INTO DATA(ls_code).
      DATA(lv_value) = condense( ls_code-text ).
      IF lv_value IS INITIAL.
        CONTINUE.
      ENDIF.
      INSERT VALUE #( value = lv_value ) INTO TABLE result.
      IF iv_count = abap_true.
        DATA(lv_labels) = nmax( val1 = ls_code-count
                                val2 = 1 ).
        INSERT VALUE #( value   = |{ lv_labels }|
                        kind    = z2ui5_if_mob_types=>c_kind-quantity
                        follows = abap_true ) INTO TABLE result.
      ENDIF.
    ENDLOOP.

  ENDMETHOD.

  METHOD of_text.

    DATA lt_line TYPE string_table.

    DATA(lv_text) = replace( val  = CONV string( iv_text )
                             sub  = |\r|
                             with = ``
                             occ  = 0 ).
    SPLIT lv_text AT cl_abap_char_utilities=>newline INTO TABLE lt_line.
    LOOP AT lt_line INTO DATA(lv_line).
      lv_line = condense( lv_line ).
      IF lv_line IS NOT INITIAL.
        INSERT VALUE #( value = lv_line ) INTO TABLE result.
      ENDIF.
    ENDLOOP.

  ENDMETHOD.

ENDCLASS.
