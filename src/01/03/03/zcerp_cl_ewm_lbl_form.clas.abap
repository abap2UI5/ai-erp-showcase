"! <p class="shorttext synchronized" lang="en">Labels of handling units and bins as PDF</p>
"!
"! The labels drawn with abap-pdf, one page each:
"!
"! <ul><li>a handling unit on 100 x 150 mm: warehouse, bin and packaging,
"! the number as Code 128 with the text below, and what it holds - up to
"! eight items, product, text, batch and quantity;</li>
"! <li>a bin on 100 x 50 mm, landscape: the bin in large letters, storage
"! type and aisle, the bin as Code 128 and as QR code.</li></ul>
"!
"! There is no ERP form behind the bin label; the handling unit label is
"! what the app shows and prints in the browser where the form of EWM is
"! not at hand. The texts on the labels are German.
CLASS zcerp_cl_ewm_lbl_form DEFINITION
  PUBLIC
  FINAL
  CREATE PUBLIC.

  PUBLIC SECTION.

    "! Items on a handling unit label at most
    CONSTANTS c_max_items TYPE i VALUE 8.

    "! The labels of handling units, one page each, in the order given
    CLASS-METHODS hu_labels
      IMPORTING
        warehouse     TYPE string
        hus           TYPE zcerp_if_ewm_lbl_source=>ty_t_hu
        items         TYPE zcerp_if_ewm_lbl_source=>ty_t_item
      RETURNING
        VALUE(result) TYPE xstring
      RAISING
        cx_static_check.

    "! The labels of bins, one page each, in the order given
    CLASS-METHODS bin_labels
      IMPORTING
        warehouse     TYPE string
        bins          TYPE zcerp_if_ewm_lbl_source=>ty_t_bin
      RETURNING
        VALUE(result) TYPE xstring
      RAISING
        cx_static_check.

  PROTECTED SECTION.
  PRIVATE SECTION.
    "! Millimetres in points
    CONSTANTS c_mm TYPE f VALUE '2.834645669'.
ENDCLASS.


CLASS zcerp_cl_ewm_lbl_form IMPLEMENTATION.

  METHOD hu_labels.

    DATA(lo_pdf) = zabapdoc_cl_adoc_pdf=>create( ).
    DATA(li_font) = lo_pdf->font( ).
    DATA(li_bold) = lo_pdf->font( `Helvetica-Bold` ).
    DATA(lv_w) = 100 * c_mm.
    DATA(lv_h) = 150 * c_mm.

    LOOP AT hus INTO DATA(ls_hu).
      DATA(lo_page) = lo_pdf->add_page( width  = lv_w
                                        height = lv_h ).
      lo_page->set_line_width( '0.8' ).
      lo_page->rect( x = 8
                     y = 8
                     w = lv_w - 16
                     h = lv_h - 16 ).

      lo_page->set_font( font = li_bold
                         size = 10 ).
      lo_page->text( x   = 18
                     y   = 28
                     val = `HANDLING UNIT` ).
      lo_page->set_font( font = li_font
                         size = 9 ).
      lo_page->text( x     = lv_w - 18
                     y     = 28
                     val   = |Warehouse { warehouse }|
                     align = `R` ).
      lo_page->line( x1 = 8
                     y1 = 36
                     x2 = lv_w - 8
                     y2 = 36 ).

      lo_page->text( x   = 18
                     y   = 54
                     val = |Storage bin { ls_hu-bin } ({ ls_hu-storage_type })| ).
      lo_page->text( x   = 18
                     y   = 68
                     val = |Packaging { ls_hu-packaging }| ).
      IF ls_hu-weight IS NOT INITIAL.
        lo_page->text( x   = 18
                       y   = 82
                       val = |Gross weight { ls_hu-weight }| ).
      ENDIF.

      " the number as Code 128, the text below the bars
      zabapdoc_cl_adoc_pdf_barcode=>draw( page    = lo_page
                                           modules = zabapdoc_cl_adoc_pdf_barcode=>code128( ls_hu-hu )
                                           x       = 22
                                           y       = 96
                                           w       = lv_w - 44
                                           h       = 72 ).
      lo_page->set_font( font = li_bold
                         size = 14 ).
      lo_page->text( x     = lv_w / 2
                     y     = 186
                     val   = ls_hu-hu
                     align = `C` ).

      lo_page->line( x1 = 8
                     y1 = 198
                     x2 = lv_w - 8
                     y2 = 198 ).
      lo_page->set_font( font = li_bold
                         size = 9 ).
      lo_page->text( x   = 18
                     y   = 214
                     val = `Content` ).

      lo_page->set_font( font = li_font
                         size = 8 ).
      DATA(lv_y) = 230.
      DATA(lv_count) = 0.
      LOOP AT items INTO DATA(ls_item) WHERE hu = ls_hu-hu.
        lv_count = lv_count + 1.
        IF lv_count > c_max_items.
          lo_page->text( x   = 18
                         y   = lv_y
                         val = `... more items` ).
          EXIT.
        ENDIF.
        lo_page->text( x   = 18
                       y   = lv_y
                       val = |{ ls_item-product } { ls_item-description }| ).
        lo_page->text( x     = lv_w - 18
                       y     = lv_y
                       val   = |{ ls_item-quantity } { ls_item-unit }|
                       align = `R` ).
        IF ls_item-batch IS NOT INITIAL.
          lv_y = lv_y + 11.
          lo_page->text( x   = 26
                         y   = lv_y
                         val = |Batch { ls_item-batch }| ).
        ENDIF.
        lv_y = lv_y + 16.
      ENDLOOP.
      IF lv_count = 0.
        lo_page->text( x   = 18
                       y   = lv_y
                       val = `empty` ).
      ENDIF.
    ENDLOOP.

    result = lo_pdf->render( ).

  ENDMETHOD.

  METHOD bin_labels.

    DATA(lo_pdf) = zabapdoc_cl_adoc_pdf=>create( ).
    DATA(li_font) = lo_pdf->font( ).
    DATA(li_bold) = lo_pdf->font( `Helvetica-Bold` ).
    DATA(lv_w) = 100 * c_mm.
    DATA(lv_h) = 50 * c_mm.

    LOOP AT bins INTO DATA(ls_bin).
      DATA(lo_page) = lo_pdf->add_page( width  = lv_w
                                        height = lv_h ).
      lo_page->set_line_width( '0.8' ).
      lo_page->rect( x = 6
                     y = 6
                     w = lv_w - 12
                     h = lv_h - 12 ).

      lo_page->set_font( font = li_bold
                         size = 22 ).
      lo_page->text( x   = 16
                     y   = 36
                     val = ls_bin-bin ).
      lo_page->set_font( font = li_font
                         size = 8 ).
      lo_page->text( x   = 16
                     y   = 50
                     val = |Warehouse { warehouse } - storage type { ls_bin-storage_type }| &&
                           COND #( WHEN ls_bin-aisle IS NOT INITIAL THEN | - aisle { ls_bin-aisle }| ) ).

      " the bin as Code 128 for the scanner, as QR code for a phone
      zabapdoc_cl_adoc_pdf_barcode=>draw( page    = lo_page
                                           modules = zabapdoc_cl_adoc_pdf_barcode=>code128( ls_bin-bin )
                                           x       = 16
                                           y       = 62
                                           w       = lv_w - 120
                                           h       = 58 ).
      zabapdoc_cl_adoc_pdf_barcode=>draw_symbol( page = lo_page
                                                  type = zabapdoc_cl_adoc_pdf_barcode=>cs_type-qr
                                                  val  = ls_bin-bin
                                                  x    = lv_w - 92
                                                  y    = 18
                                                  w    = 76
                                                  h    = 76 ).
    ENDLOOP.

    result = lo_pdf->render( ).

  ENDMETHOD.

ENDCLASS.
