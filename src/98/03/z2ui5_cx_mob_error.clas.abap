"! The one exception of the mobile framework: a scan that cannot be
"! read, a customer exit that cannot be used, a backend that refuses.
CLASS z2ui5_cx_mob_error DEFINITION
  PUBLIC
  INHERITING FROM cx_static_check
  FINAL
  CREATE PUBLIC.

  PUBLIC SECTION.

    "! the text for the worker, as handed to the constructor
    DATA mv_text TYPE string READ-ONLY.

    "! @parameter text     | the text get_text( ) answers with
    "! @parameter previous | the cause, kept for the log
    METHODS constructor
      IMPORTING
        text     TYPE clike OPTIONAL
        previous TYPE REF TO cx_root OPTIONAL.

    METHODS if_message~get_text REDEFINITION.

  PROTECTED SECTION.
  PRIVATE SECTION.
ENDCLASS.


CLASS z2ui5_cx_mob_error IMPLEMENTATION.

  METHOD constructor ##ADT_SUPPRESS_GENERATION.

    super->constructor( previous = previous ).
    mv_text = text.

  ENDMETHOD.

  METHOD if_message~get_text.

    " the own text; without one the text of the cause, so that a wrapped
    " exception never ends as an empty message on the device
    result = mv_text.
    IF result IS INITIAL AND previous IS BOUND.
      result = previous->get_text( ).
    ENDIF.

  ENDMETHOD.

ENDCLASS.
