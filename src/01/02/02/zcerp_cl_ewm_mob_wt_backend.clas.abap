"! The backend of the process "Confirm warehouse task" (zcerp_cl_ewm_mob_wt_confirm):
"! every call of business-api the process makes, and nothing else. Rows come
"! back in the public types of business-api and leave this class as the flat
"! own type ty_s_task, so the process and its unit tests never see a type of
"! business-api.
"!
"! Not final on purpose: the unit tests of the process replace it by a
"! subclass that redefines every method, and the process takes an instance in
"! its constructor.
"!
"! The rows are zabaputil_if_bus_ewm_wt=>ty_s_ordim_c and ty_t_ordim_o (a
"! warehouse task), zabaputil_if_bus_ewm_rsrc=>ty_s_rsrc and
"! ty_t_rsrc_who (a resource and its warehouse orders) and
"! zabaputil_if_bus_ewm_cust=>ty_s_texcoie (an exception code); what is not
"! found is an initial row. Nothing of it has run on an ERP system.
CLASS zcerp_cl_ewm_mob_wt_backend DEFINITION
  PUBLIC
  CREATE PUBLIC.

  PUBLIC SECTION.

    TYPES:
      "! a warehouse task as the process uses it - open or confirmed
      BEGIN OF ty_s_task,
        warehouse    TYPE string,
        task         TYPE string,
        "! the warehouse order of the task
        order        TYPE string,
        "! the task exists, open or confirmed
        found        TYPE abap_bool,
        "! the task is open, i.e. not confirmed and not cancelled
        open         TYPE abap_bool,
        "! warehouse process type
        process_type TYPE string,
        source_bin   TYPE string,
        "! initial: the task moves no handling unit from the source
        source_hu    TYPE string,
        "! the product number, not the product id
        product      TYPE string,
        "! initial: the product is not handled in batches
        batch        TYPE string,
        "! the planned quantity in plain notation without trailing zeros (`12.5`) in unit
        quantity     TYPE string,
        "! the alternative unit of the task (ALTME)
        unit         TYPE string,
        dest_bin     TYPE string,
        "! initial: no destination handling unit is planned
        dest_hu      TYPE string,
      END OF ty_s_task.

    "! The warehouse order assigned to a resource
    "! (zabaputil_if_bus_ewm_rsrc=>read_assigned_who).
    "! @parameter result      | the first assigned order - initial: none
    "! @raising z2ui5_cx_mob_error | the backend could not be asked
    METHODS read_assigned_order
      IMPORTING
        iv_warehouse  TYPE string
        iv_resource   TYPE string
      RETURNING
        VALUE(result) TYPE string
      RAISING
        z2ui5_cx_mob_error.

    "! Lets EWM select the next warehouse order for a resource by its queues
    "! and assign it (zabaputil_if_bus_ewm_who=>select_for_resource), then
    "! reads the order now assigned. The assignment is a posting of its own:
    "! business-api commits it (iv_commit = abap_true).
    "! @parameter result      | the order now assigned - initial: EWM found none
    "! @raising z2ui5_cx_mob_error | the resource could not be read or the selection failed
    METHODS select_order
      IMPORTING
        iv_warehouse  TYPE string
        iv_resource   TYPE string
      RETURNING
        VALUE(result) TYPE string
      RAISING
        z2ui5_cx_mob_error.

    "! The first open warehouse task of a warehouse order, in the order the
    "! module returns them (zabaputil_if_bus_ewm_wt=>read_by_who, unbuffered,
    "! without a lock).
    "! @parameter result      | the task number - initial: the order has no open task
    "! @raising z2ui5_cx_mob_error | the backend could not be asked
    METHODS read_first_open_task
      IMPORTING
        iv_warehouse  TYPE string
        iv_order      TYPE string
      RETURNING
        VALUE(result) TYPE string
      RAISING
        z2ui5_cx_mob_error.

    "! Reads one warehouse task, open or confirmed, straight from the database
    "! (zabaputil_if_bus_ewm_wt=>read), and its product number
    "! (zabaputil_if_bus_ewm_stock=>read_product). Never buffered here.
    "! @parameter result      | found initial: the task does not exist
    "! @raising z2ui5_cx_mob_error | the backend could not be asked
    METHODS read_task
      IMPORTING
        iv_warehouse  TYPE string
        iv_task       TYPE string
      RETURNING
        VALUE(result) TYPE ty_s_task
      RAISING
        z2ui5_cx_mob_error.

    "! The exception code of the warehouse for a quantity difference: the one
    "! assigned to the internal exception code DIFF
    "! (zabaputil_if_bus_ewm_cust=>read_exception_code). That DIFF is the
    "! internal code to ask for is an assumption, not confirmed on a system.
    "! @parameter result      | never initial
    "! @raising z2ui5_cx_mob_error | none is maintained, or the backend could not be asked
    METHODS read_difference_code
      IMPORTING
        iv_warehouse  TYPE string
      RETURNING
        VALUE(result) TYPE string
      RAISING
        z2ui5_cx_mob_error.

    "! Confirms a warehouse task as planned (zabaputil_if_bus_ewm_wt=>confirm),
    "! one call with iv_commit = abap_true: committed on success, rolled back
    "! on an error.
    "! @parameter ev_is_error | the task was not confirmed
    "! @parameter et_message  | the messages of business-api, as text
    METHODS confirm
      IMPORTING
        iv_warehouse TYPE string
        iv_task      TYPE string
      EXPORTING
        ev_is_error  TYPE abap_bool
        et_message   TYPE string_table.

    "! Confirms a warehouse task with what was done differently than planned
    "! (zabaputil_if_bus_ewm_wt=>confirm_with_changes), one call with
    "! iv_commit = abap_true: committed on success, rolled back on an error.
    "! Every value left initial is confirmed as planned. Another source bin
    "! cannot be confirmed: business-api does not offer it.
    "! @parameter iv_dest_bin  | another destination bin - initial: as planned
    "! @parameter iv_dest_hu   | another destination handling unit - initial: as planned
    "! @parameter iv_source_hu | another source handling unit - initial: as planned
    "! @parameter iv_batch     | another batch of the task's product - initial: as planned
    "! @parameter iv_quantity  | the quantity moved, plain notation, in iv_unit - initial:
    "!                           the planned quantity
    "! @parameter iv_unit      | the alternative unit of the task, with iv_quantity
    "! @parameter iv_exccode   | the exception code - needed when less than planned was moved
    "! @parameter ev_is_error  | the task was not confirmed
    "! @parameter et_message   | the messages of business-api, as text
    METHODS confirm_with_changes
      IMPORTING
        iv_warehouse TYPE string
        iv_task      TYPE string
        iv_dest_bin  TYPE string OPTIONAL
        iv_dest_hu   TYPE string OPTIONAL
        iv_source_hu TYPE string OPTIONAL
        iv_batch     TYPE string OPTIONAL
        iv_quantity  TYPE string OPTIONAL
        iv_unit      TYPE string OPTIONAL
        iv_exccode   TYPE string OPTIONAL
      EXPORTING
        ev_is_error  TYPE abap_bool
        et_message   TYPE string_table.

    "! Asks EWM whether confirm_with_changes( ) with the same values would be
    "! accepted (zabaputil_if_bus_ewm_wt=>simulate_with_changes). Posts nothing.
    "! The parameters are those of confirm_with_changes( ).
    "! @parameter ev_is_error | the confirmation would be refused, or the
    "!                          simulation itself failed
    "! @parameter et_message  | the messages of business-api, as text
    METHODS simulate_with_changes
      IMPORTING
        iv_warehouse TYPE string
        iv_task      TYPE string
        iv_dest_bin  TYPE string OPTIONAL
        iv_dest_hu   TYPE string OPTIONAL
        iv_source_hu TYPE string OPTIONAL
        iv_batch     TYPE string OPTIONAL
        iv_quantity  TYPE string OPTIONAL
        iv_unit      TYPE string OPTIONAL
        iv_exccode   TYPE string OPTIONAL
      EXPORTING
        ev_is_error  TYPE abap_bool
        et_message   TYPE string_table.

  PROTECTED SECTION.
  PRIVATE SECTION.

    " a quantity: up to 15 digits before and 6 after the decimal point
    TYPES ty_quantity TYPE p LENGTH 16 DECIMALS 6.

    " iv_quantity as a number - ev_is_error and a message where it is none
    METHODS quantity_parse
      IMPORTING
        iv_quantity TYPE string
      EXPORTING
        ev_quantity TYPE ty_quantity
        ev_is_error TYPE abap_bool
        et_message  TYPE string_table.

    " raises z2ui5_cx_mob_error with the messages, or with iv_text without any
    METHODS raise
      IMPORTING
        it_bapiret TYPE zabaputil_cl_util_util_context=>ty_t_bapiret
        iv_text    TYPE string
      RAISING
        z2ui5_cx_mob_error.

ENDCLASS.


CLASS zcerp_cl_ewm_mob_wt_backend IMPLEMENTATION.

  METHOD read_assigned_order.

    DATA lt_who     TYPE zabaputil_if_bus_ewm_rsrc=>ty_t_rsrc_who.
    DATA lv_error   TYPE abap_bool.
    DATA lt_bapiret TYPE zabaputil_cl_util_util_context=>ty_t_bapiret.

    zabaputil_cl_bus_factory=>ewm_rsrc( )->read_assigned_who( EXPORTING iv_lgnum    = iv_warehouse
                                                                        iv_rsrc     = iv_resource
                                                              IMPORTING et_rsrc_who = lt_who
                                                                        ev_is_error = lv_error
                                                                        et_bapiret  = lt_bapiret ).
    IF lv_error = abap_true.
      raise( it_bapiret = lt_bapiret
             iv_text    = |The warehouse orders of resource { iv_resource } could not be read| ).
    ENDIF.

    LOOP AT lt_who INTO DATA(ls_who).
      result = condense( ls_who-who ).
      IF result IS NOT INITIAL.
        RETURN.
      ENDIF.
    ENDLOOP.

  ENDMETHOD.

  METHOD select_order.

    DATA ls_rsrc    TYPE zabaputil_if_bus_ewm_rsrc=>ty_s_rsrc.
    DATA lv_error   TYPE abap_bool.
    DATA lt_bapiret TYPE zabaputil_cl_util_util_context=>ty_t_bapiret.

    " the selection module takes the resource row: the row as read( )
    " returns it. It carries the fields of ty_s_rsrc only - business-api
    " moves them by name
    zabaputil_cl_bus_factory=>ewm_rsrc( )->read( EXPORTING iv_lgnum    = iv_warehouse
                                                           iv_rsrc     = iv_resource
                                                 IMPORTING es_resource = ls_rsrc
                                                           ev_is_error = lv_error
                                                           et_bapiret  = lt_bapiret ).
    IF lv_error = abap_true OR ls_rsrc IS INITIAL.
      raise( it_bapiret = lt_bapiret
             iv_text    = |Resource { iv_resource } not found in warehouse { iv_warehouse }| ).
    ENDIF.

    zabaputil_cl_bus_factory=>ewm_who( )->select_for_resource( EXPORTING is_rsrc       = ls_rsrc
                                                                         iv_commit     = abap_true
                                                               IMPORTING ev_is_error   = lv_error
                                                                         et_bapiret    = lt_bapiret ).
    IF lv_error = abap_true.
      raise( it_bapiret = lt_bapiret
             iv_text    = |No warehouse order could be selected for resource { iv_resource }| ).
    ENDIF.

    " what the module assigned is read back the one documented way
    result = read_assigned_order( iv_warehouse = iv_warehouse
                                  iv_resource  = iv_resource ).

  ENDMETHOD.

  METHOD read_first_open_task.

    DATA lt_task    TYPE zabaputil_if_bus_ewm_wt=>ty_t_ordim_o.
    DATA lv_error   TYPE abap_bool.
    DATA lt_bapiret TYPE zabaputil_cl_util_util_context=>ty_t_bapiret.

    zabaputil_cl_bus_factory=>ewm_wt( )->read_by_who( EXPORTING iv_lgnum    = iv_warehouse
                                                                iv_who      = iv_order
                                                      IMPORTING et_tasks    = lt_task
                                                                ev_is_error = lv_error
                                                                et_bapiret  = lt_bapiret ).
    IF lv_error = abap_true.
      raise( it_bapiret = lt_bapiret
             iv_text    = |The warehouse tasks of order { iv_order } could not be read| ).
    ENDIF.

    IF lt_task IS NOT INITIAL.
      result = |{ lt_task[ 1 ]-tanum }|.
    ENDIF.

  ENDMETHOD.

  METHOD read_task.

    DATA ls_task    TYPE zabaputil_if_bus_ewm_wt=>ty_s_ordim_c.
    DATA lv_open    TYPE abap_bool.
    DATA lv_error   TYPE abap_bool.
    DATA lt_bapiret TYPE zabaputil_cl_util_util_context=>ty_t_bapiret.
    DATA lv_matnr   TYPE string.

    zabaputil_cl_bus_factory=>ewm_wt( )->read( EXPORTING iv_lgnum    = iv_warehouse
                                                         iv_tanum    = iv_task
                                               IMPORTING es_task     = ls_task
                                                         ev_is_open  = lv_open
                                                         ev_is_error = lv_error
                                                         et_bapiret  = lt_bapiret ).
    IF lv_error = abap_true.
      raise( it_bapiret = lt_bapiret
             iv_text    = |Warehouse task { iv_task } could not be read| ).
    ENDIF.

    result-warehouse = iv_warehouse.
    result-task      = iv_task.
    " not found comes as a message without type E and an initial row
    IF ls_task IS INITIAL.
      RETURN.
    ENDIF.

    result-found        = abap_true.
    result-open         = lv_open.
    result-order        = condense( ls_task-who ).
    result-process_type = condense( ls_task-procty ).
    result-source_bin   = condense( ls_task-vlpla ).
    result-source_hu    = condense( ls_task-vlenr ).
    result-batch        = condense( ls_task-charg ).
    " plain notation with a point and without trailing zeros: the quantity
    " of business-api has 14 decimals, which a template writes out in full
    " (`12.00000000000000`) - more than a quantity step takes
    result-quantity     = zabaputil_cl_util_util_context=>conv_number_to_string_short( val         = ls_task-vsola
                                                                                    sep_decimal = '.' ).
    result-unit         = condense( ls_task-altme ).
    result-dest_bin     = condense( ls_task-nlpla ).
    result-dest_hu      = condense( ls_task-nlenr ).

    " the task holds the product id; the worker scans the product number
    IF ls_task-matid IS INITIAL.
      RETURN.
    ENDIF.
    zabaputil_cl_bus_factory=>ewm_stock( )->read_product( EXPORTING iv_matid    = ls_task-matid
                                                          IMPORTING ev_matnr    = lv_matnr
                                                                    ev_is_error = lv_error
                                                                    et_bapiret  = lt_bapiret ).
    IF lv_error = abap_true.
      raise( it_bapiret = lt_bapiret
             iv_text    = |The product of warehouse task { iv_task } could not be read| ).
    ENDIF.
    result-product = condense( lv_matnr ).

  ENDMETHOD.

  METHOD read_difference_code.

    DATA ls_code    TYPE zabaputil_if_bus_ewm_cust=>ty_s_texcoie.
    DATA lv_error   TYPE abap_bool.
    DATA lt_bapiret TYPE zabaputil_cl_util_util_context=>ty_t_bapiret.

    zabaputil_cl_bus_factory=>ewm_cust( )->read_exception_code( EXPORTING iv_lgnum          = iv_warehouse
                                                                          iv_exccode_int    = `DIFF`
                                                                IMPORTING es_exception_code = ls_code
                                                                          ev_is_error       = lv_error
                                                                          et_bapiret        = lt_bapiret ).
    IF lv_error = abap_false.
      result = condense( ls_code-exccode ).
    ENDIF.
    IF result IS INITIAL.
      raise( it_bapiret = lt_bapiret
             iv_text    = |No exception code for a quantity difference is maintained in warehouse { iv_warehouse }| ).
    ENDIF.

  ENDMETHOD.

  METHOD confirm.

    DATA lt_bapiret TYPE zabaputil_cl_util_util_context=>ty_t_bapiret.

    CLEAR: ev_is_error, et_message.

    zabaputil_cl_bus_factory=>ewm_wt( )->confirm( EXPORTING iv_lgnum    = iv_warehouse
                                                            iv_tanum    = iv_task
                                                            iv_commit   = abap_true
                                                  IMPORTING ev_is_error = ev_is_error
                                                            et_bapiret  = lt_bapiret ).
    et_message = zabaputil_cl_util_util_context=>msg_get_texts( lt_bapiret ).

  ENDMETHOD.

  METHOD confirm_with_changes.

    DATA lt_bapiret  TYPE zabaputil_cl_util_util_context=>ty_t_bapiret.
    DATA lv_quantity TYPE ty_quantity.

    CLEAR: ev_is_error, et_message.

    " business-api tells "as planned" from a quantity by whether iv_quantity
    " is supplied at all: two calls
    IF iv_quantity IS INITIAL.
      zabaputil_cl_bus_factory=>ewm_wt( )->confirm_with_changes( EXPORTING iv_lgnum    = iv_warehouse
                                                                           iv_tanum    = iv_task
                                                                           iv_nlpla    = iv_dest_bin
                                                                           iv_nlenr    = iv_dest_hu
                                                                           iv_vlenr    = iv_source_hu
                                                                           iv_charg    = iv_batch
                                                                           iv_exccode  = iv_exccode
                                                                           iv_commit   = abap_true
                                                                 IMPORTING ev_is_error = ev_is_error
                                                                           et_bapiret  = lt_bapiret ).
    ELSE.
      quantity_parse( EXPORTING iv_quantity = iv_quantity
                      IMPORTING ev_quantity = lv_quantity
                                ev_is_error = ev_is_error
                                et_message  = et_message ).
      IF ev_is_error = abap_true.
        RETURN.
      ENDIF.
      zabaputil_cl_bus_factory=>ewm_wt( )->confirm_with_changes( EXPORTING iv_lgnum    = iv_warehouse
                                                                           iv_tanum    = iv_task
                                                                           iv_nlpla    = iv_dest_bin
                                                                           iv_nlenr    = iv_dest_hu
                                                                           iv_vlenr    = iv_source_hu
                                                                           iv_charg    = iv_batch
                                                                           iv_quantity = lv_quantity
                                                                           iv_unit     = iv_unit
                                                                           iv_exccode  = iv_exccode
                                                                           iv_commit   = abap_true
                                                                 IMPORTING ev_is_error = ev_is_error
                                                                           et_bapiret  = lt_bapiret ).
    ENDIF.
    et_message = zabaputil_cl_util_util_context=>msg_get_texts( lt_bapiret ).

  ENDMETHOD.

  METHOD simulate_with_changes.

    DATA lt_bapiret  TYPE zabaputil_cl_util_util_context=>ty_t_bapiret.
    DATA lv_quantity TYPE ty_quantity.
    DATA lv_ok       TYPE abap_bool.

    CLEAR: ev_is_error, et_message.

    IF iv_quantity IS INITIAL.
      zabaputil_cl_bus_factory=>ewm_wt( )->simulate_with_changes( EXPORTING iv_lgnum    = iv_warehouse
                                                                            iv_tanum    = iv_task
                                                                            iv_nlpla    = iv_dest_bin
                                                                            iv_nlenr    = iv_dest_hu
                                                                            iv_vlenr    = iv_source_hu
                                                                            iv_charg    = iv_batch
                                                                            iv_exccode  = iv_exccode
                                                                  IMPORTING ev_ok       = lv_ok
                                                                            ev_is_error = ev_is_error
                                                                            et_bapiret  = lt_bapiret ).
    ELSE.
      quantity_parse( EXPORTING iv_quantity = iv_quantity
                      IMPORTING ev_quantity = lv_quantity
                                ev_is_error = ev_is_error
                                et_message  = et_message ).
      IF ev_is_error = abap_true.
        RETURN.
      ENDIF.
      zabaputil_cl_bus_factory=>ewm_wt( )->simulate_with_changes( EXPORTING iv_lgnum    = iv_warehouse
                                                                            iv_tanum    = iv_task
                                                                            iv_nlpla    = iv_dest_bin
                                                                            iv_nlenr    = iv_dest_hu
                                                                            iv_vlenr    = iv_source_hu
                                                                            iv_charg    = iv_batch
                                                                            iv_quantity = lv_quantity
                                                                            iv_unit     = iv_unit
                                                                            iv_exccode  = iv_exccode
                                                                  IMPORTING ev_ok       = lv_ok
                                                                            ev_is_error = ev_is_error
                                                                            et_bapiret  = lt_bapiret ).
    ENDIF.
    et_message = zabaputil_cl_util_util_context=>msg_get_texts( lt_bapiret ).

    " EV_OK of the module: without it the confirmation would not be accepted,
    " even where no message has type E
    IF ev_is_error = abap_false AND lv_ok = abap_false.
      ev_is_error = abap_true.
      IF et_message IS INITIAL.
        INSERT |Warehouse task { iv_task } cannot be confirmed with these changes| INTO TABLE et_message.
      ENDIF.
    ENDIF.

  ENDMETHOD.

  METHOD quantity_parse.

    CLEAR: ev_quantity, ev_is_error, et_message.

    " 12,5 or 12.5 or 1.000,5 - as technical-api reads a number typed by a user
    IF zabaputil_cl_util_util_context=>check_is_number_text( iv_quantity ) = abap_true.
      TRY.
          ev_quantity = zabaputil_cl_util_util_context=>conv_string_to_number( iv_quantity ).
          RETURN.
        CATCH cx_sy_conversion_error cx_sy_arithmetic_error.
          CLEAR ev_quantity.
      ENDTRY.
    ENDIF.
    ev_is_error = abap_true.
    INSERT |{ iv_quantity } is not a quantity - nothing posted| INTO TABLE et_message.

  ENDMETHOD.

  METHOD raise.

    DATA(lv_text) = concat_lines_of( table = zabaputil_cl_util_util_context=>msg_get_texts( it_bapiret )
                                     sep   = ` ` ).
    IF lv_text IS INITIAL.
      lv_text = iv_text.
    ENDIF.
    RAISE EXCEPTION TYPE z2ui5_cx_mob_error
      EXPORTING
        text = lv_text.

  ENDMETHOD.

ENDCLASS.
