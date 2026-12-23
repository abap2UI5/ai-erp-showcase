"! <p class="shorttext synchronized" lang="en">Vertical lifts - the system</p>
"!
"! Reads and posts the vertical lifts of an EWM warehouse through business-api:
"! <ul>
"! <li>the bins of the storage type (zabaputil_if_bus_ewm_bin=>read_list): a
"! bin with aisle, stack and level is a tray - lift, column and tray -, a bin
"! with an aisle only an opening of that lift; the work centers at the
"! openings (zabaputil_if_bus_ewm_cust=>read_workstation_by_bin)</li>
"! <li>the stock on the trays as the stock monitor reads it
"! (zabaputil_if_bus_ewm_stock=>read_physical)</li>
"! <li>the open warehouse tasks from or onto a tray
"! (zabaputil_if_bus_ewm_wt=>read_open_list), their products
"! (zabaputil_if_bus_ewm_stock=>read_products); a task is confirmed with
"! zabaputil_if_bus_ewm_wt=>confirm_quantity, with the exception code of the
"! warehouse for a difference (zabaputil_if_bus_ewm_cust=>read_exception_code,
"! internal code DIFF) when less was moved; goods are put away with
"! zabaputil_if_bus_ewm_wt=>create_product, confirmed at once</li>
"! <li>the height and the compartments of a tray and the templates from the own
"! tables zcerp_ewm_ltray, zcerp_ewm_ltcmp and zcerp_ewm_lttpl
"! (zabaputil_if_bus_ca_table)</li>
"! </ul>
"! With source=demo the factory returns the mocks: the vertical lifts 0030 of
"! the sample warehouse W100. The own tables then hold the rows of
"! sample_tables( ), registered with the mock in every roundtrip - what is
"! saved stays for the session. Not confirmed on a system.
CLASS zcerp_cl_ewm_lift_source_live DEFINITION
  PUBLIC
  FINAL
  CREATE PUBLIC.

  PUBLIC SECTION.
    INTERFACES zcerp_if_ewm_lift_source.

    CONSTANTS:
      BEGIN OF cs_table,
        tray        TYPE string VALUE `ZCERP_EWM_LTRAY`,
        compartment TYPE string VALUE `ZCERP_EWM_LTCMP`,
        template    TYPE string VALUE `ZCERP_EWM_LTTPL`,
      END OF cs_table.

    CONSTANTS:
      BEGIN OF cs_kind,
        pick    TYPE string VALUE `PICK`,
        putaway TYPE string VALUE `PUTAWAY`,
        move    TYPE string VALUE `MOVE`,
      END OF cs_kind.

    TYPES ty_t_ltray TYPE STANDARD TABLE OF zcerp_ewm_ltray WITH EMPTY KEY.
    TYPES ty_t_ltcmp TYPE STANDARD TABLE OF zcerp_ewm_ltcmp WITH EMPTY KEY.
    TYPES ty_t_lttpl TYPE STANDARD TABLE OF zcerp_ewm_lttpl WITH EMPTY KEY.

    "! The rows of the own tables in the sample warehouse W100: the height of
    "! every tray of the lifts, the compartments of those that hold goods or
    "! were laid out, and three templates
    CLASS-METHODS sample_tables
      EXPORTING
        trays        TYPE ty_t_ltray
        compartments TYPE ty_t_ltcmp
        templates    TYPE ty_t_lttpl.

    "! A bin of the system as a tray - initial when it has no aisle, stack or
    "! level and so is no tray
    CLASS-METHODS tray_of_bin
      IMPORTING
        row           TYPE zabaputil_if_bus_ewm_bin=>ty_s_lagp
      RETURNING
        VALUE(result) TYPE zcerp_if_ewm_lift_source=>ty_s_tray.

    "! What a task does with a tray, by its warehouse process category
    "! (1 putaway, 2 stock removal, else an internal movement)
    CLASS-METHODS kind_of
      IMPORTING
        category      TYPE clike
      RETURNING
        VALUE(result) TYPE string.

  PROTECTED SECTION.
  PRIVATE SECTION.

    "! On the sample data: the own tables are registered with the mock
    METHODS sample_register.

    METHODS messages_of
      IMPORTING
        bapiret       TYPE zabaputil_cl_util_util_context=>ty_t_bapiret
      RETURNING
        VALUE(result) TYPE string_table.

    METHODS lgnum_selopt
      IMPORTING
        warehouse     TYPE string
      RETURNING
        VALUE(result) TYPE zabaputil_cl_util_util_context=>ty_t_filter_multi.

ENDCLASS.


CLASS zcerp_cl_ewm_lift_source_live IMPLEMENTATION.

  METHOD zcerp_if_ewm_lift_source~lifts_read.

    DATA lt_bapiret  TYPE zabaputil_cl_util_util_context=>ty_t_bapiret.
    DATA lv_error    TYPE abap_bool.
    DATA lt_bin_key  TYPE HASHED TABLE OF string WITH UNIQUE KEY table_line.
    DATA lt_ltray    TYPE ty_t_ltray.
    DATA lt_ltcmp    TYPE ty_t_ltcmp.
    DATA lv_today    TYPE d.

    CLEAR: title, trays, compartments, stock, workplaces, messages.

    DATA(lv_type) = to_upper( condense( storage_type ) ).
    IF warehouse IS INITIAL OR lv_type IS INITIAL.
      INSERT `Enter the warehouse number and the storage type of the lifts.` INTO TABLE messages.
      RETURN.
    ENDIF.

    zabaputil_cl_bus_factory=>ewm_bin( )->read_list(
      EXPORTING iv_lgnum    = warehouse
                it_lgtyp    = VALUE zabaputil_cl_util_util_context=>ty_t_range( ( sign = 'I' option = 'EQ' low = lv_type ) )
      IMPORTING et_data     = DATA(lt_bin)
                ev_is_error = lv_error
                et_bapiret  = lt_bapiret ).
    IF lv_error = abap_true.
      messages = messages_of( lt_bapiret ).
      RETURN.
    ENDIF.

    LOOP AT lt_bin INTO DATA(ls_bin).
      DATA(ls_tray) = tray_of_bin( ls_bin ).
      IF ls_tray IS NOT INITIAL.
        INSERT ls_tray INTO TABLE trays.
        INSERT ls_tray-bin INTO TABLE lt_bin_key.
      ELSEIF ls_bin-aisle IS NOT INITIAL.
        " an opening of a lift - the work centers that stand at it
        zabaputil_cl_bus_factory=>ewm_cust( )->read_workstation_by_bin( EXPORTING iv_lgnum        = warehouse
                                                                                  iv_bin          = ls_bin-lgpla
                                                                        IMPORTING et_workstations = DATA(lt_workst)
                                                                                  ev_is_error     = lv_error ).
        IF lv_error = abap_false.
          LOOP AT lt_workst INTO DATA(ls_workst).
            INSERT VALUE #( workplace = condense( ls_workst-workstation )
                            lift      = condense( ls_bin-aisle )
                            opening   = condense( ls_bin-lgpla ) ) INTO TABLE workplaces.
          ENDLOOP.
        ENDIF.
      ENDIF.
    ENDLOOP.
    IF trays IS INITIAL.
      INSERT |Storage type { lv_type } has no bins with lift, column and tray.| INTO TABLE messages.
      RETURN.
    ENDIF.
    SORT trays BY lift column tray bin.
    SORT workplaces BY lift workplace.

    zabaputil_cl_bus_factory=>ewm_cust( )->read_storage_type_text( EXPORTING iv_lgnum    = warehouse
                                                                             iv_lgtyp    = lv_type
                                                                   IMPORTING es_text     = DATA(ls_text)
                                                                             ev_is_error = lv_error ).
    IF lv_error = abap_false.
      title = condense( ls_text-ltypt ).
    ENDIF.

    " what EWM does not know: the height of a tray and its compartments
    sample_register( ).
    zabaputil_cl_bus_factory=>ca_table( )->read( EXPORTING iv_table    = cs_table-tray
                                                           it_selopt   = lgnum_selopt( warehouse )
                                                 IMPORTING et_data     = lt_ltray
                                                           ev_is_error = lv_error
                                                           et_bapiret  = lt_bapiret ).
    IF lv_error = abap_true.
      messages = messages_of( lt_bapiret ).
      RETURN.
    ENDIF.
    LOOP AT trays ASSIGNING FIELD-SYMBOL(<ls_tray>).
      READ TABLE lt_ltray INTO DATA(ls_ltray) WITH KEY lgpla = <ls_tray>-bin.
      IF sy-subrc = 0.
        <ls_tray>-height   = ls_ltray-height.
        <ls_tray>-template = condense( ls_ltray-template ).
      ENDIF.
    ENDLOOP.

    zabaputil_cl_bus_factory=>ca_table( )->read( EXPORTING iv_table    = cs_table-compartment
                                                           it_selopt   = lgnum_selopt( warehouse )
                                                 IMPORTING et_data     = lt_ltcmp
                                                           ev_is_error = lv_error
                                                           et_bapiret  = lt_bapiret ).
    IF lv_error = abap_true.
      messages = messages_of( lt_bapiret ).
      RETURN.
    ENDIF.
    LOOP AT lt_ltcmp INTO DATA(ls_ltcmp).
      IF line_exists( lt_bin_key[ table_line = condense( ls_ltcmp-lgpla ) ] ).
        INSERT VALUE #( bin     = condense( ls_ltcmp-lgpla )
                        id      = condense( ls_ltcmp-cmp )
                        x       = ls_ltcmp-pos_x
                        y       = ls_ltcmp-pos_y
                        width   = ls_ltcmp-width
                        depth   = ls_ltcmp-depth
                        locked  = xsdbool( ls_ltcmp-locked IS NOT INITIAL )
                        product = condense( ls_ltcmp-matnr ) ) INTO TABLE compartments.
      ENDIF.
    ENDLOOP.
    SORT compartments BY bin id.

    " the stock monitor reads by warehouse - the quants of the trays are kept
    zabaputil_cl_bus_factory=>ewm_stock( )->read_physical( EXPORTING iv_lgnum    = warehouse
                                                           IMPORTING et_stock    = DATA(lt_stock)
                                                                     ev_is_error = lv_error
                                                                     et_bapiret  = lt_bapiret ).
    IF lv_error = abap_true.
      messages = messages_of( lt_bapiret ).
      RETURN.
    ENDIF.
    lv_today = zabaputil_cl_util_util_context=>time_get_date_by_stampl(
                   zabaputil_cl_util_util_context=>time_get_timestampl( ) ).
    LOOP AT lt_stock INTO DATA(ls_stock).
      IF NOT line_exists( lt_bin_key[ table_line = condense( ls_stock-lgpla ) ] ).
        CONTINUE.
      ENDIF.
      INSERT VALUE #( bin         = condense( ls_stock-lgpla )
                      product     = zabaputil_cl_util_util_context=>conv_alpha_out( ls_stock-matnr )
                      description = condense( ls_stock-maktx )
                      batch       = condense( ls_stock-charg )
                      quantity    = ls_stock-quan
                      unit        = condense( ls_stock-meins )
                      weight      = ls_stock-weight
                      weight_unit = condense( ls_stock-unit_w )
                      age         = COND #( WHEN ls_stock-ui_wdatu IS NOT INITIAL
                                            THEN lv_today - ls_stock-ui_wdatu ) ) INTO TABLE stock.
    ENDLOOP.
    SORT stock BY bin product batch.

  ENDMETHOD.

  METHOD zcerp_if_ewm_lift_source~tasks_read.

    DATA lt_bapiret TYPE zabaputil_cl_util_util_context=>ty_t_bapiret.
    DATA lv_error   TYPE abap_bool.
    DATA lt_product TYPE HASHED TABLE OF zabaputil_if_bus_ewm_stock=>ty_s_product WITH UNIQUE KEY matid.
    DATA lv_stamp   TYPE timestampl.

    CLEAR: tasks, messages.

    DATA(lv_type) = to_upper( condense( storage_type ) ).
    IF warehouse IS INITIAL OR lv_type IS INITIAL.
      RETURN.
    ENDIF.

    " the lift of every tray
    zabaputil_cl_bus_factory=>ewm_bin( )->read_list(
      EXPORTING iv_lgnum    = warehouse
                it_lgtyp    = VALUE zabaputil_cl_util_util_context=>ty_t_range( ( sign = 'I' option = 'EQ' low = lv_type ) )
      IMPORTING et_data     = DATA(lt_bin)
                ev_is_error = lv_error
                et_bapiret  = lt_bapiret ).
    IF lv_error = abap_true.
      messages = messages_of( lt_bapiret ).
      RETURN.
    ENDIF.

    zabaputil_cl_bus_factory=>ewm_wt( )->read_open_list( EXPORTING iv_lgnum    = warehouse
                                                         IMPORTING et_data     = DATA(lt_wt)
                                                                   ev_is_error = lv_error
                                                                   et_bapiret  = lt_bapiret ).
    IF lv_error = abap_true.
      messages = messages_of( lt_bapiret ).
      RETURN.
    ENDIF.
    DELETE lt_wt WHERE vltyp <> lv_type AND nltyp <> lv_type.
    IF lt_wt IS INITIAL.
      RETURN.
    ENDIF.

    DATA(lt_matid) = lt_wt.
    DELETE lt_matid WHERE matid IS INITIAL.
    IF lt_matid IS NOT INITIAL.
      zabaputil_cl_bus_factory=>ewm_stock( )->read_products( EXPORTING it_matid   = lt_matid
                                                             IMPORTING et_product = DATA(lt_found) ).
      LOOP AT lt_found INTO DATA(ls_found).
        INSERT ls_found INTO TABLE lt_product.
      ENDLOOP.
    ENDIF.

    DATA(lv_now) = zabaputil_cl_util_util_context=>time_get_timestampl( ).
    LOOP AT lt_wt INTO DATA(ls_wt).
      DATA(lv_kind) = kind_of( ls_wt-trart ).
      " a task onto a tray that also comes from one is about the tray it leaves
      DATA(lv_tray) = condense( COND string( WHEN ls_wt-vltyp = lv_type THEN ls_wt-vlpla ELSE ls_wt-nlpla ) ).
      IF ls_wt-vltyp <> lv_type.
        lv_kind = cs_kind-putaway.
      ENDIF.
      DATA(lv_lift) = ``.
      LOOP AT lt_bin INTO DATA(ls_bin) WHERE lgpla = lv_tray.
        lv_lift = condense( ls_bin-aisle ).
      ENDLOOP.
      READ TABLE lt_product INTO DATA(ls_product) WITH TABLE KEY matid = ls_wt-matid.
      IF sy-subrc <> 0.
        CLEAR ls_product.
      ENDIF.
      lv_stamp = ls_wt-created_at.
      INSERT VALUE #( task         = zabaputil_cl_util_util_context=>conv_alpha_out( ls_wt-tanum )
                      warehouse_order = zabaputil_cl_util_util_context=>conv_alpha_out( ls_wt-who )
                      kind         = lv_kind
                      process_type = condense( ls_wt-procty )
                      product      = zabaputil_cl_util_util_context=>conv_alpha_out( ls_product-matnr )
                      description  = condense( ls_product-maktx )
                      batch        = condense( ls_wt-charg )
                      quantity     = ls_wt-vsola
                      unit         = condense( ls_wt-altme )
                      source_bin   = condense( ls_wt-vlpla )
                      dest_bin     = condense( ls_wt-nlpla )
                      dest_hu      = zabaputil_cl_util_util_context=>conv_alpha_out( ls_wt-nlenr )
                      tray         = lv_tray
                      lift         = lv_lift
                      age          = COND #( WHEN ls_wt-created_at IS NOT INITIAL
                                             THEN nmax( val1 = 0
                                                        val2 = zabaputil_cl_util_util_context=>time_diff_seconds(
                                                                   time_from = lv_stamp
                                                                   time_to   = lv_now ) DIV 60 ) ) )
             INTO TABLE tasks.
    ENDLOOP.
    SORT tasks BY age DESCENDING warehouse_order task.

  ENDMETHOD.

  METHOD zcerp_if_ewm_lift_source~task_confirm.

    DATA lt_bapiret TYPE zabaputil_cl_util_util_context=>ty_t_bapiret.
    DATA lv_error   TYPE abap_bool.
    DATA ls_code    TYPE zabaputil_if_bus_ewm_cust=>ty_s_texcoie.
    DATA lv_exccode TYPE string.

    CLEAR messages.

    IF quantity < 0 OR quantity > task-quantity.
      INSERT |Task { task-task } moves { task-quantity } { task-unit } at most.| INTO TABLE messages.
      RETURN.
    ENDIF.

    " less than planned: the difference needs the exception code of the warehouse
    IF quantity < task-quantity.
      zabaputil_cl_bus_factory=>ewm_cust( )->read_exception_code( EXPORTING iv_lgnum          = warehouse
                                                                            iv_exccode_int    = `DIFF`
                                                                  IMPORTING es_exception_code = ls_code
                                                                            ev_is_error       = lv_error ).
      IF lv_error = abap_false.
        lv_exccode = condense( ls_code-exccode ).
      ENDIF.
      IF lv_exccode IS INITIAL.
        INSERT |No exception code for a quantity difference is maintained in warehouse { warehouse }.| INTO TABLE messages.
        RETURN.
      ENDIF.
    ENDIF.

    zabaputil_cl_bus_factory=>ewm_wt( )->confirm_quantity( EXPORTING iv_lgnum    = warehouse
                                                                     iv_tanum    = task-task
                                                                     iv_quantity = quantity
                                                                     iv_altme    = task-unit
                                                                     iv_exccode  = lv_exccode
                                                                     iv_nlenr    = dest_hu
                                                                     iv_commit   = abap_true
                                                           IMPORTING ev_is_error = lv_error
                                                                     et_bapiret  = lt_bapiret ).
    IF lv_error = abap_true.
      messages = messages_of( lt_bapiret ).
    ENDIF.

  ENDMETHOD.

  METHOD zcerp_if_ewm_lift_source~putaway.

    DATA lt_bapiret TYPE zabaputil_cl_util_util_context=>ty_t_bapiret.
    DATA lv_error   TYPE abap_bool.

    CLEAR: task, messages.

    IF product IS INITIAL OR quantity <= 0 OR from_bin IS INITIAL OR to_bin IS INITIAL.
      INSERT `Product, quantity, the bin the goods wait on and the tray are needed.` INTO TABLE messages.
      RETURN.
    ENDIF.

    zabaputil_cl_bus_factory=>ewm_wt( )->create_product( EXPORTING iv_lgnum    = warehouse
                                                                   iv_procty   = `9999`
                                                                   iv_matnr    = product
                                                                   iv_charg    = batch
                                                                   iv_quantity = quantity
                                                                   iv_unit     = unit
                                                                   iv_vlpla    = from_bin
                                                                   iv_nlpla    = to_bin
                                                                   iv_squit    = abap_true
                                                                   iv_commit   = abap_true
                                                         IMPORTING ev_tanum    = task
                                                                   ev_is_error = lv_error
                                                                   et_bapiret  = lt_bapiret ).
    IF lv_error = abap_true.
      CLEAR task.
      messages = messages_of( lt_bapiret ).
    ENDIF.

  ENDMETHOD.

  METHOD zcerp_if_ewm_lift_source~waiting_read.

    DATA lt_bapiret TYPE zabaputil_cl_util_util_context=>ty_t_bapiret.
    DATA lv_error   TYPE abap_bool.

    CLEAR: stock, messages.

    DATA(lv_type) = to_upper( condense( storage_type ) ).
    zabaputil_cl_bus_factory=>ewm_stock( )->read_physical( EXPORTING iv_lgnum    = warehouse
                                                           IMPORTING et_stock    = DATA(lt_stock)
                                                                     ev_is_error = lv_error
                                                                     et_bapiret  = lt_bapiret ).
    IF lv_error = abap_true.
      messages = messages_of( lt_bapiret ).
      RETURN.
    ENDIF.
    LOOP AT lt_stock INTO DATA(ls_stock) WHERE lgtyp = lv_type AND huident IS INITIAL.
      IF zabaputil_cl_util_util_context=>conv_alpha_out( ls_stock-matnr ) <> product.
        CONTINUE.
      ENDIF.
      IF batch IS NOT INITIAL AND condense( ls_stock-charg ) <> batch.
        CONTINUE.
      ENDIF.
      INSERT VALUE #( bin         = condense( ls_stock-lgpla )
                      product     = product
                      description = condense( ls_stock-maktx )
                      batch       = condense( ls_stock-charg )
                      quantity    = ls_stock-quan
                      unit        = condense( ls_stock-meins ) ) INTO TABLE stock.
    ENDLOOP.
    SORT stock BY quantity DESCENDING bin.

  ENDMETHOD.

  METHOD zcerp_if_ewm_lift_source~product_read.

    DATA lt_bapiret TYPE zabaputil_cl_util_util_context=>ty_t_bapiret.
    DATA lv_error   TYPE abap_bool.

    CLEAR: result, messages.

    zabaputil_cl_bus_factory=>ewm_stock( )->read_product_id( EXPORTING iv_matnr    = product
                                                             IMPORTING ev_matid    = DATA(lv_matid)
                                                                       ev_is_error = lv_error
                                                                       et_bapiret  = lt_bapiret ).
    IF lv_error = abap_true OR lv_matid IS INITIAL.
      messages = messages_of( lt_bapiret ).
      IF messages IS INITIAL.
        INSERT |Product { product } does not exist.| INTO TABLE messages.
      ENDIF.
      RETURN.
    ENDIF.

    zabaputil_cl_bus_factory=>ewm_stock( )->read_product_master( EXPORTING iv_matid    = lv_matid
                                                                 IMPORTING es_product  = DATA(ls_product)
                                                                           ev_is_error = lv_error
                                                                           et_bapiret  = lt_bapiret ).
    IF lv_error = abap_true.
      messages = messages_of( lt_bapiret ).
      RETURN.
    ENDIF.

    result = VALUE #( product     = zabaputil_cl_util_util_context=>conv_alpha_out( ls_product-matnr )
                      description = condense( ls_product-maktx )
                      unit        = condense( ls_product-meins )
                      weight      = ls_product-brgew
                      weight_unit = condense( ls_product-gewei )
                      volume      = ls_product-volum
                      volume_unit = condense( ls_product-voleh ) ).

  ENDMETHOD.

  METHOD zcerp_if_ewm_lift_source~trays_save.

    DATA lt_bapiret TYPE zabaputil_cl_util_util_context=>ty_t_bapiret.
    DATA lv_error   TYPE abap_bool.
    DATA lt_ltray   TYPE ty_t_ltray.
    DATA lt_ltcmp   TYPE ty_t_ltcmp.
    DATA lt_old     TYPE ty_t_ltcmp.
    DATA lt_bin     TYPE zabaputil_cl_util_util_context=>ty_t_range.

    CLEAR messages.

    IF trays IS INITIAL.
      RETURN.
    ENDIF.
    sample_register( ).

    LOOP AT trays INTO DATA(ls_tray).
      INSERT VALUE #( lgnum    = warehouse
                      lgpla    = ls_tray-bin
                      height   = ls_tray-height
                      template = ls_tray-template ) INTO TABLE lt_ltray.
      INSERT VALUE #( sign = 'I' option = 'EQ' low = ls_tray-bin ) INTO TABLE lt_bin.
    ENDLOOP.
    LOOP AT compartments INTO DATA(ls_cmp).
      INSERT VALUE #( lgnum  = warehouse
                      lgpla  = ls_cmp-bin
                      cmp    = ls_cmp-id
                      pos_x  = ls_cmp-x
                      pos_y  = ls_cmp-y
                      width  = ls_cmp-width
                      depth  = ls_cmp-depth
                      locked = ls_cmp-locked
                      matnr  = ls_cmp-product ) INTO TABLE lt_ltcmp.
    ENDLOOP.

    " the compartments of the trays are replaced: those there go first
    DATA(lt_selopt) = lgnum_selopt( warehouse ).
    INSERT VALUE #( name = `LGPLA` t_range = lt_bin ) INTO TABLE lt_selopt.
    zabaputil_cl_bus_factory=>ca_table( )->read( EXPORTING iv_table    = cs_table-compartment
                                                           it_selopt   = lt_selopt
                                                 IMPORTING et_data     = lt_old
                                                           ev_is_error = lv_error
                                                           et_bapiret  = lt_bapiret ).
    IF lv_error = abap_false AND lt_old IS NOT INITIAL.
      zabaputil_cl_bus_factory=>ca_table( )->delete( EXPORTING iv_table    = cs_table-compartment
                                                               it_data     = lt_old
                                                     IMPORTING ev_is_error = lv_error
                                                               et_bapiret  = lt_bapiret ).
    ENDIF.
    IF lv_error = abap_false AND lt_ltcmp IS NOT INITIAL.
      zabaputil_cl_bus_factory=>ca_table( )->modify( EXPORTING iv_table    = cs_table-compartment
                                                               it_data     = lt_ltcmp
                                                     IMPORTING ev_is_error = lv_error
                                                               et_bapiret  = lt_bapiret ).
    ENDIF.
    IF lv_error = abap_false.
      zabaputil_cl_bus_factory=>ca_table( )->modify( EXPORTING iv_table    = cs_table-tray
                                                               it_data     = lt_ltray
                                                               iv_commit   = abap_true
                                                     IMPORTING ev_is_error = lv_error
                                                               et_bapiret  = lt_bapiret ).
    ENDIF.
    IF lv_error = abap_true.
      messages = messages_of( lt_bapiret ).
    ENDIF.

  ENDMETHOD.

  METHOD zcerp_if_ewm_lift_source~templates_read.

    DATA lt_bapiret TYPE zabaputil_cl_util_util_context=>ty_t_bapiret.
    DATA lv_error   TYPE abap_bool.
    DATA lt_lttpl   TYPE ty_t_lttpl.

    CLEAR: templates, messages.

    sample_register( ).
    zabaputil_cl_bus_factory=>ca_table( )->read( EXPORTING iv_table    = cs_table-template
                                                 IMPORTING et_data     = lt_lttpl
                                                           ev_is_error = lv_error
                                                           et_bapiret  = lt_bapiret ).
    IF lv_error = abap_true.
      messages = messages_of( lt_bapiret ).
      RETURN.
    ENDIF.
    LOOP AT lt_lttpl INTO DATA(ls_lttpl).
      INSERT VALUE #( template = condense( ls_lttpl-template )
                      text     = condense( ls_lttpl-text )
                      id       = condense( ls_lttpl-cmp )
                      x        = ls_lttpl-pos_x
                      y        = ls_lttpl-pos_y
                      width    = ls_lttpl-width
                      depth    = ls_lttpl-depth ) INTO TABLE templates.
    ENDLOOP.
    SORT templates BY template id.

  ENDMETHOD.

  METHOD zcerp_if_ewm_lift_source~template_save.

    DATA lt_bapiret TYPE zabaputil_cl_util_util_context=>ty_t_bapiret.
    DATA lv_error   TYPE abap_bool.
    DATA lt_lttpl   TYPE ty_t_lttpl.
    DATA lt_old     TYPE ty_t_lttpl.

    CLEAR messages.

    DATA(lv_template) = to_upper( condense( template ) ).
    IF lv_template IS INITIAL.
      INSERT `Name the template.` INTO TABLE messages.
      RETURN.
    ENDIF.
    sample_register( ).

    LOOP AT compartments INTO DATA(ls_cmp).
      INSERT VALUE #( template = lv_template
                      cmp      = ls_cmp-id
                      pos_x    = ls_cmp-x
                      pos_y    = ls_cmp-y
                      width    = ls_cmp-width
                      depth    = ls_cmp-depth
                      text     = ls_cmp-text ) INTO TABLE lt_lttpl.
    ENDLOOP.

    zabaputil_cl_bus_factory=>ca_table( )->read(
      EXPORTING iv_table    = cs_table-template
                it_selopt   = VALUE #( ( name    = `TEMPLATE`
                                         t_range = VALUE #( ( sign = 'I' option = 'EQ' low = lv_template ) ) ) )
      IMPORTING et_data     = lt_old
                ev_is_error = lv_error
                et_bapiret  = lt_bapiret ).
    IF lv_error = abap_false AND lt_old IS NOT INITIAL.
      zabaputil_cl_bus_factory=>ca_table( )->delete( EXPORTING iv_table    = cs_table-template
                                                               it_data     = lt_old
                                                     IMPORTING ev_is_error = lv_error
                                                               et_bapiret  = lt_bapiret ).
    ENDIF.
    IF lv_error = abap_false AND lt_lttpl IS NOT INITIAL.
      zabaputil_cl_bus_factory=>ca_table( )->modify( EXPORTING iv_table    = cs_table-template
                                                               it_data     = lt_lttpl
                                                               iv_commit   = abap_true
                                                     IMPORTING ev_is_error = lv_error
                                                               et_bapiret  = lt_bapiret ).
    ENDIF.
    IF lv_error = abap_true.
      messages = messages_of( lt_bapiret ).
    ENDIF.

  ENDMETHOD.

  METHOD sample_tables.

    CLEAR: trays, compartments, templates.

    " the templates: two halves, four quarters, eight small compartments
    templates = VALUE #(
      ( template = 'HALF' cmp = 'A01' pos_x = 0 pos_y = 0 width = 6 depth = 4 text = 'Two halves' )
      ( template = 'HALF' cmp = 'A02' pos_x = 6 pos_y = 0 width = 6 depth = 4 text = 'Two halves' )
      ( template = 'QUARTER' cmp = 'A01' pos_x = 0 pos_y = 0 width = 3 depth = 4 text = 'Four quarters' )
      ( template = 'QUARTER' cmp = 'A02' pos_x = 3 pos_y = 0 width = 3 depth = 4 text = 'Four quarters' )
      ( template = 'QUARTER' cmp = 'A03' pos_x = 6 pos_y = 0 width = 3 depth = 4 text = 'Four quarters' )
      ( template = 'QUARTER' cmp = 'A04' pos_x = 9 pos_y = 0 width = 3 depth = 4 text = 'Four quarters' )
      ( template = 'SMALL8' cmp = 'A01' pos_x = 0 pos_y = 0 width = 3 depth = 2 text = 'Eight small parts' )
      ( template = 'SMALL8' cmp = 'A02' pos_x = 3 pos_y = 0 width = 3 depth = 2 text = 'Eight small parts' )
      ( template = 'SMALL8' cmp = 'A03' pos_x = 6 pos_y = 0 width = 3 depth = 2 text = 'Eight small parts' )
      ( template = 'SMALL8' cmp = 'A04' pos_x = 9 pos_y = 0 width = 3 depth = 2 text = 'Eight small parts' )
      ( template = 'SMALL8' cmp = 'B01' pos_x = 0 pos_y = 2 width = 3 depth = 2 text = 'Eight small parts' )
      ( template = 'SMALL8' cmp = 'B02' pos_x = 3 pos_y = 2 width = 3 depth = 2 text = 'Eight small parts' )
      ( template = 'SMALL8' cmp = 'B03' pos_x = 6 pos_y = 2 width = 3 depth = 2 text = 'Eight small parts' )
      ( template = 'SMALL8' cmp = 'B04' pos_x = 9 pos_y = 2 width = 3 depth = 2 text = 'Eight small parts' ) ).

    " every tray of the two lifts with its height in mm: low ones for the small
    " parts, a few high ones - and one high tray that holds little
    trays = VALUE #( lgnum = 'W100'
      ( lgpla = 'L1-01-01' height = 75  template = 'HALF' )
      ( lgpla = 'L1-01-02' height = 75  template = 'QUARTER' )
      ( lgpla = 'L1-01-03' height = 150 )
      ( lgpla = 'L1-01-04' height = 75  template = 'SMALL8' )
      ( lgpla = 'L1-01-05' height = 150 template = 'HALF' )
      ( lgpla = 'L1-01-06' height = 225 )
      ( lgpla = 'L1-01-07' height = 75 )
      ( lgpla = 'L1-01-08' height = 300 )
      ( lgpla = 'L1-01-09' height = 75 )
      ( lgpla = 'L1-01-10' height = 150 )
      ( lgpla = 'L1-02-01' height = 300 template = 'QUARTER' )
      ( lgpla = 'L1-02-02' height = 75 )
      ( lgpla = 'L2-01-01' height = 75  template = 'HALF' )
      ( lgpla = 'L2-01-02' height = 75  template = 'SMALL8' )
      ( lgpla = 'L2-01-03' height = 150 )
      ( lgpla = 'L2-01-04' height = 150 template = 'QUARTER' )
      ( lgpla = 'L2-01-05' height = 75 )
      ( lgpla = 'L2-01-06' height = 225 template = 'HALF' )
      ( lgpla = 'L2-01-07' height = 75 )
      ( lgpla = 'L2-01-08' height = 150 )
      ( lgpla = 'L2-01-09' height = 300 )
      ( lgpla = 'L2-01-10' height = 75 )
      ( lgpla = 'L2-02-01' height = 150 )
      ( lgpla = 'L2-02-02' height = 75 ) ).

    " the compartments of the trays that hold goods, with the product of each;
    " a locked one on the first tray, and a laid-out tray that is still empty
    compartments = VALUE #( lgnum = 'W100'
      ( lgpla = 'L1-01-01' cmp = 'A01' pos_x = 0 pos_y = 0 width = 6 depth = 4 matnr = 'K-110' )
      ( lgpla = 'L1-01-01' cmp = 'A02' pos_x = 6 pos_y = 0 width = 6 depth = 4 matnr = 'K-120' locked = 'X' )
      ( lgpla = 'L1-01-02' cmp = 'A01' pos_x = 0 pos_y = 0 width = 3 depth = 4 matnr = 'K-130' )
      ( lgpla = 'L1-01-02' cmp = 'A02' pos_x = 3 pos_y = 0 width = 3 depth = 4 )
      ( lgpla = 'L1-01-02' cmp = 'A03' pos_x = 6 pos_y = 0 width = 3 depth = 4 )
      ( lgpla = 'L1-01-02' cmp = 'A04' pos_x = 9 pos_y = 0 width = 3 depth = 4 )
      ( lgpla = 'L1-01-03' cmp = 'A01' pos_x = 0 pos_y = 0 width = 12 depth = 4 matnr = 'P-200' )
      ( lgpla = 'L1-01-04' cmp = 'A01' pos_x = 0 pos_y = 0 width = 3 depth = 2 )
      ( lgpla = 'L1-01-04' cmp = 'A02' pos_x = 3 pos_y = 0 width = 3 depth = 2 )
      ( lgpla = 'L1-01-04' cmp = 'A03' pos_x = 6 pos_y = 0 width = 3 depth = 2 )
      ( lgpla = 'L1-01-04' cmp = 'A04' pos_x = 9 pos_y = 0 width = 3 depth = 2 )
      ( lgpla = 'L1-01-04' cmp = 'B01' pos_x = 0 pos_y = 2 width = 3 depth = 2 )
      ( lgpla = 'L1-01-04' cmp = 'B02' pos_x = 3 pos_y = 2 width = 3 depth = 2 )
      ( lgpla = 'L1-01-04' cmp = 'B03' pos_x = 6 pos_y = 2 width = 3 depth = 2 )
      ( lgpla = 'L1-01-04' cmp = 'B04' pos_x = 9 pos_y = 2 width = 3 depth = 2 )
      ( lgpla = 'L1-01-05' cmp = 'A01' pos_x = 0 pos_y = 0 width = 6 depth = 4 matnr = 'K-140' )
      ( lgpla = 'L1-01-05' cmp = 'A02' pos_x = 6 pos_y = 0 width = 6 depth = 4 matnr = 'K-150' )
      ( lgpla = 'L1-02-01' cmp = 'A01' pos_x = 0 pos_y = 0 width = 3 depth = 4 matnr = 'K-160' )
      ( lgpla = 'L1-02-01' cmp = 'A02' pos_x = 3 pos_y = 0 width = 3 depth = 4 )
      ( lgpla = 'L1-02-01' cmp = 'A03' pos_x = 6 pos_y = 0 width = 3 depth = 4 )
      ( lgpla = 'L1-02-01' cmp = 'A04' pos_x = 9 pos_y = 0 width = 3 depth = 4 )
      ( lgpla = 'L2-01-01' cmp = 'A01' pos_x = 0 pos_y = 0 width = 6 depth = 4 matnr = 'K-110' )
      ( lgpla = 'L2-01-01' cmp = 'A02' pos_x = 6 pos_y = 0 width = 6 depth = 4 )
      ( lgpla = 'L2-01-02' cmp = 'A01' pos_x = 0 pos_y = 0 width = 3 depth = 2 matnr = 'K-150' )
      ( lgpla = 'L2-01-02' cmp = 'A02' pos_x = 3 pos_y = 0 width = 3 depth = 2 )
      ( lgpla = 'L2-01-02' cmp = 'A03' pos_x = 6 pos_y = 0 width = 3 depth = 2 )
      ( lgpla = 'L2-01-02' cmp = 'A04' pos_x = 9 pos_y = 0 width = 3 depth = 2 )
      ( lgpla = 'L2-01-02' cmp = 'B01' pos_x = 0 pos_y = 2 width = 3 depth = 2 )
      ( lgpla = 'L2-01-02' cmp = 'B02' pos_x = 3 pos_y = 2 width = 3 depth = 2 )
      ( lgpla = 'L2-01-02' cmp = 'B03' pos_x = 6 pos_y = 2 width = 3 depth = 2 )
      ( lgpla = 'L2-01-02' cmp = 'B04' pos_x = 9 pos_y = 2 width = 3 depth = 2 )
      ( lgpla = 'L2-01-04' cmp = 'A01' pos_x = 0 pos_y = 0 width = 3 depth = 4 matnr = 'K-120' )
      ( lgpla = 'L2-01-04' cmp = 'A02' pos_x = 3 pos_y = 0 width = 3 depth = 4 )
      ( lgpla = 'L2-01-04' cmp = 'A03' pos_x = 6 pos_y = 0 width = 3 depth = 4 )
      ( lgpla = 'L2-01-04' cmp = 'A04' pos_x = 9 pos_y = 0 width = 3 depth = 4 )
      ( lgpla = 'L2-01-06' cmp = 'A01' pos_x = 0 pos_y = 0 width = 6 depth = 4 matnr = 'K-130' )
      ( lgpla = 'L2-01-06' cmp = 'A02' pos_x = 6 pos_y = 0 width = 6 depth = 4 ) ).

  ENDMETHOD.

  METHOD tray_of_bin.

    IF row-aisle IS INITIAL OR row-stack IS INITIAL OR row-lvl_v IS INITIAL.
      RETURN.
    ENDIF.

    result = VALUE #( bin           = condense( row-lgpla )
                      lift          = condense( row-aisle )
                      column        = condense( row-stack )
                      tray          = condense( row-lvl_v )
                      max_weight    = row-max_weight
                      weight        = row-weight
                      weight_unit   = condense( row-unit_w )
                      max_volume    = row-max_volume
                      volume        = row-volum
                      volume_unit   = condense( row-unit_v )
                      putaway_block = xsdbool( row-skzue IS NOT INITIAL )
                      removal_block = xsdbool( row-skzua IS NOT INITIAL ) ).

  ENDMETHOD.

  METHOD kind_of.

    result = SWITCH #( condense( category )
                       WHEN `1` THEN cs_kind-putaway
                       WHEN `2` THEN cs_kind-pick
                       ELSE cs_kind-move ).

  ENDMETHOD.

  METHOD sample_register.

    sample_tables( IMPORTING trays        = DATA(lt_tray)
                             compartments = DATA(lt_cmp)
                             templates    = DATA(lt_tpl) ).
    zabaputil_cl_bus_mock=>table_sample_set( iv_table = cs_table-tray
                                             it_key   = VALUE #( ( `LGNUM` ) ( `LGPLA` ) )
                                             it_data  = lt_tray ).
    zabaputil_cl_bus_mock=>table_sample_set( iv_table = cs_table-compartment
                                             it_key   = VALUE #( ( `LGNUM` ) ( `LGPLA` ) ( `CMP` ) )
                                             it_data  = lt_cmp ).
    zabaputil_cl_bus_mock=>table_sample_set( iv_table = cs_table-template
                                             it_key   = VALUE #( ( `TEMPLATE` ) ( `CMP` ) )
                                             it_data  = lt_tpl ).

  ENDMETHOD.

  METHOD messages_of.

    result = zabaputil_cl_util_util_context=>msg_get_texts( bapiret ).
    IF result IS INITIAL.
      INSERT `The system did not answer as expected.` INTO TABLE result.
    ENDIF.

  ENDMETHOD.

  METHOD lgnum_selopt.

    result = VALUE #( ( name    = `LGNUM`
                        t_range = VALUE #( ( sign = 'I' option = 'EQ' low = warehouse ) ) ) ).

  ENDMETHOD.

ENDCLASS.
