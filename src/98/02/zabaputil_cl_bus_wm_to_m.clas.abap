"! Mock of zabaputil_if_bus_wm_to, on the LE-WM sample warehouse of zabaputil_cl_bus_mock
"! (wm_get). An open item reserves its quantity on the source quant (AUSME); the
"! confirmation takes the planned quantity from the source quant, puts what arrived on
"! the destination bin and what is missing on the interim storage type 999 (a bin named
"! after the transfer order). The interim types 9xx need no stock at the source - their
"! quants come from the posting in inventory management - and the goods issue area 911
"! keeps none. A confirmed item of a delivery is picked in the delivery of the sample
"! (sd_get). The stock removal takes the oldest quant first (FIFO), the putaway the bin
"! that holds the material already or the first empty one.
"! The helpers are public: the mock of wm_su moves storage units with them.
CLASS zabaputil_cl_bus_wm_to_m DEFINITION
  PUBLIC
  FINAL
  CREATE PUBLIC.

  PUBLIC SECTION.

    INTERFACES zabaputil_if_bus_wm_to.

    TYPES ty_quan TYPE zabaputil_if_bus_wm_to=>ty_s_ltap-vsolm.

    "! abap_true for an interim storage type (9xx): dynamic bins, no stock needed at the source
    CLASS-METHODS is_interim
      IMPORTING
        iv_lgtyp      TYPE clike
      RETURNING
        VALUE(result) TYPE abap_bool.

    "! A new transfer order header in the sample warehouse - its number is drawn
    CLASS-METHODS header_new
      IMPORTING
        iv_bwlvs      TYPE clike
      CHANGING
        cs_wm         TYPE zabaputil_cl_bus_mock=>ty_s_wm
      RETURNING
        VALUE(result) TYPE zabaputil_if_bus_wm_to=>ty_s_ltak.

    "! Adds an item to a transfer order: numbers it, completes it and reserves its quantity
    "! on the source quant (VLQNR, else the quant of material, batch and storage unit on
    "! the source bin)
    "! @parameter cs_ltap | matnr, charg, meins, vsolm, vltyp, vlpla, nltyp, nlpla and
    "!                      what else is known; comes back numbered
    CLASS-METHODS item_add
      CHANGING
        cs_wm      TYPE zabaputil_cl_bus_mock=>ty_s_wm
        cs_ltak    TYPE zabaputil_if_bus_wm_to=>ty_s_ltak
        cs_ltap    TYPE zabaputil_if_bus_wm_to=>ty_s_ltap
        ct_bapiret TYPE bapirettab.

    "! Items that take a quantity from stock, the oldest quant first, as long as there is
    "! free stock - a quant that has too little gives what it has
    "! @parameter is_ltap  | the template of the items: material, batch (initial: any),
    "!                      unit, destination, reference
    "! @parameter result   | what found no stock
    CLASS-METHODS items_from_stock
      IMPORTING
        is_ltap       TYPE zabaputil_if_bus_wm_to=>ty_s_ltap
        iv_menge      TYPE ty_quan
      CHANGING
        cs_wm         TYPE zabaputil_cl_bus_mock=>ty_s_wm
        cs_ltak       TYPE zabaputil_if_bus_wm_to=>ty_s_ltak
        ct_bapiret    TYPE bapirettab
      RETURNING
        VALUE(result) TYPE ty_quan.

    "! The bin a putaway goes to: one of the storage type that holds the material already
    "! (shelves only), else the first empty one without an open putaway to it
    "! @parameter result | initial: no bin
    CLASS-METHODS putaway_bin
      IMPORTING
        is_wm         TYPE zabaputil_cl_bus_mock=>ty_s_wm
        iv_lgtyp      TYPE clike
        iv_matnr      TYPE clike
      RETURNING
        VALUE(result) TYPE string.

    "! Confirms an open item: the stock moves
    "! @parameter iv_menge | what arrived - initial with iv_full: the planned quantity
    "! @parameter iv_nlpla | another destination bin - initial: the planned one
    CLASS-METHODS item_confirm
      IMPORTING
        iv_tanum   TYPE clike
        iv_tapos   TYPE clike
        iv_menge   TYPE ty_quan OPTIONAL
        iv_full    TYPE abap_bool DEFAULT abap_false
        iv_nlpla   TYPE clike OPTIONAL
      CHANGING
        cs_wm      TYPE zabaputil_cl_bus_mock=>ty_s_wm
        ct_bapiret TYPE bapirettab.

    "! Saves a new transfer order: header and the items added to the sample, confirmed at
    "! once with iv_squit
    CLASS-METHODS order_save
      IMPORTING
        is_ltak    TYPE zabaputil_if_bus_wm_to=>ty_s_ltak
        iv_squit   TYPE abap_bool
      CHANGING
        cs_wm      TYPE zabaputil_cl_bus_mock=>ty_s_wm
        ct_bapiret TYPE bapirettab.

    "! Bins (quants, storage units, empty) and storage units (location, quants) as the
    "! quants are now
    CLASS-METHODS refresh
      CHANGING
        cs_wm TYPE zabaputil_cl_bus_mock=>ty_s_wm.

  PROTECTED SECTION.
  PRIVATE SECTION.

    "! the base unit of a material of inventory management - initial: no such material
    CLASS-METHODS material_unit
      IMPORTING
        iv_matnr      TYPE clike
      EXPORTING
        ev_matnr      TYPE string
        ev_xchpf      TYPE abap_bool
      RETURNING
        VALUE(result) TYPE string.

    "! puts a quantity on a bin: onto the quant of the same stock, else a new quant
    CLASS-METHODS quant_put
      IMPORTING
        is_ltap  TYPE zabaputil_if_bus_wm_to=>ty_s_ltap
        iv_lgtyp TYPE clike
        iv_lgpla TYPE clike
        iv_menge TYPE ty_quan
        iv_lenum TYPE clike OPTIONAL
        iv_wdatu TYPE d OPTIONAL
      CHANGING
        cs_wm    TYPE zabaputil_cl_bus_mock=>ty_s_wm.

    "! the picking of a delivery item in the delivery of the sample
    CLASS-METHODS delivery_pick
      IMPORTING
        is_ltap  TYPE zabaputil_if_bus_wm_to=>ty_s_ltap
        iv_menge TYPE ty_quan.

    "! abap_true when the warehouse is the sample warehouse; else an error message
    CLASS-METHODS warehouse_check
      IMPORTING
        iv_lgnum      TYPE clike
      CHANGING
        ct_bapiret    TYPE bapirettab
      RETURNING
        VALUE(result) TYPE abap_bool.

    "! the stock categories of a posting change on the same bin (321 Q to free, 322 free to Q,
    "! 343 blocked to free, 344 free to blocked) - ev_is_change abap_false: no posting change
    CLASS-METHODS posting_change
      IMPORTING
        iv_bwlvs     TYPE clike
      EXPORTING
        ev_is_change TYPE abap_bool
        ev_from      TYPE zabaputil_if_bus_wm_to=>ty_s_ltap-bestq
        ev_to        TYPE zabaputil_if_bus_wm_to=>ty_s_ltap-bestq.

    "! the transfer order of the sample warehouse - initial: none
    CLASS-METHODS order_get
      IMPORTING
        is_wm         TYPE zabaputil_cl_bus_mock=>ty_s_wm
        iv_tanum      TYPE clike
      RETURNING
        VALUE(result) TYPE zabaputil_if_bus_wm_to=>ty_s_ltak.

ENDCLASS.


CLASS zabaputil_cl_bus_wm_to_m IMPLEMENTATION.

  METHOD zabaputil_if_bus_wm_to~create.

    DATA ls_ltap TYPE zabaputil_if_bus_wm_to=>ty_s_ltap.
    DATA lv_menge TYPE ty_quan.
    " not inline: a functional call takes no inline declaration in IMPORTING
    DATA lv_matnr TYPE string.
    DATA lv_xchpf TYPE abap_bool.

    CLEAR: ev_tanum, ev_is_error, et_bapiret.

    lv_menge = iv_anfme.
    DATA(ls_wm) = zabaputil_cl_bus_mock=>wm_get( ).
    DATA(lv_unit) = material_unit( EXPORTING iv_matnr = iv_matnr
                                   IMPORTING ev_matnr = lv_matnr
                                             ev_xchpf = lv_xchpf ).
    IF warehouse_check( EXPORTING iv_lgnum   = iv_lgnum
                        CHANGING  ct_bapiret = et_bapiret ) = abap_false.
      " the message is there
      zabaputil_cl_util_util_context=>bapi_finish( CHANGING ct_bapiret  = et_bapiret
                                                            cv_is_error = ev_is_error ).
      RETURN.
    ELSEIF lv_unit IS INITIAL.
      zabaputil_cl_util_util_context=>bapi_msg_add_text( EXPORTING iv_text    = |Material { to_upper( iv_matnr ) } does not exist|
                                                         CHANGING  ct_bapiret = et_bapiret ).
    ELSEIF to_upper( iv_altme ) <> lv_unit.
      zabaputil_cl_util_util_context=>bapi_msg_add_text(
        EXPORTING iv_text    = |Unit { to_upper( iv_altme ) } is not the base unit { lv_unit } of material { lv_matnr }|
        CHANGING  ct_bapiret = et_bapiret ).
    ELSEIF lv_menge <= 0.
      zabaputil_cl_util_util_context=>bapi_msg_add_text( EXPORTING iv_text    = `Enter a quantity greater than zero`
                                                         CHANGING  ct_bapiret = et_bapiret ).
    ELSEIF iv_vltyp IS INITIAL AND iv_nltyp IS INITIAL.
      zabaputil_cl_util_util_context=>bapi_msg_add_text( EXPORTING iv_text    = `Enter a source or a destination storage type`
                                                         CHANGING  ct_bapiret = et_bapiret ).
    ELSE.

      DATA(ls_ltak) = header_new( EXPORTING iv_bwlvs = iv_bwlvs
                                  CHANGING  cs_wm    = ls_wm ).
      ls_ltap-matnr = lv_matnr.
      ls_ltap-charg = to_upper( iv_charg ).
      ls_ltap-meins = lv_unit.
      " the destination: as given, else the putaway strategy, an interim bin is named after the order
      ls_ltap-nltyp = COND #( WHEN iv_nltyp IS NOT INITIAL THEN to_upper( iv_nltyp ) ELSE '002' ).
      ls_ltap-nlpla = to_upper( iv_nlpla ).
      IF ls_ltap-nlpla IS INITIAL.
        ls_ltap-nlpla = COND #( WHEN is_interim( ls_ltap-nltyp ) = abap_true
                                THEN zabaputil_cl_bus_mock=>plain( ls_ltak-tanum )
                                ELSE putaway_bin( is_wm    = ls_wm
                                                  iv_lgtyp = ls_ltap-nltyp
                                                  iv_matnr = lv_matnr ) ).
      ENDIF.
      IF ls_ltap-nlpla IS INITIAL.
        zabaputil_cl_util_util_context=>bapi_msg_add_text(
          EXPORTING iv_text    = |No free bin in storage type { ls_ltap-nltyp }|
          CHANGING  ct_bapiret = et_bapiret ).
      ENDIF.

      IF iv_vltyp IS NOT INITIAL AND is_interim( iv_vltyp ) = abap_true.
        " from an interim area: the stock came with the posting in inventory management
        IF lv_xchpf = abap_true AND iv_charg IS INITIAL.
          zabaputil_cl_util_util_context=>bapi_msg_add_text( EXPORTING iv_text    = |Material { lv_matnr } requires a batch|
                                                             CHANGING  ct_bapiret = et_bapiret ).
        ENDIF.
        ls_ltap-vltyp = to_upper( iv_vltyp ).
        ls_ltap-vlpla = COND #( WHEN iv_vlpla IS NOT INITIAL THEN to_upper( iv_vlpla )
                                ELSE zabaputil_cl_bus_mock=>plain( ls_ltak-tanum ) ).
        ls_ltap-vsolm = lv_menge.
        IF zabaputil_cl_util_util_context=>bapi_check_is_error( et_bapiret ) = abap_false.
          item_add( CHANGING cs_wm      = ls_wm
                             cs_ltak    = ls_ltak
                             cs_ltap    = ls_ltap
                             ct_bapiret = et_bapiret ).
        ENDIF.
      ELSEIF iv_vlpla IS NOT INITIAL.
        " from the bin given - a posting change takes the stock of the category it changes from
        ls_ltap-vltyp = to_upper( iv_vltyp ).
        ls_ltap-vlpla = to_upper( iv_vlpla ).
        ls_ltap-vsolm = lv_menge.
        posting_change( EXPORTING iv_bwlvs = iv_bwlvs
                        IMPORTING ev_from  = ls_ltap-bestq ).
        IF zabaputil_cl_util_util_context=>bapi_check_is_error( et_bapiret ) = abap_false.
          item_add( CHANGING cs_wm      = ls_wm
                             cs_ltak    = ls_ltak
                             cs_ltap    = ls_ltap
                             ct_bapiret = et_bapiret ).
        ENDIF.
      ELSEIF zabaputil_cl_util_util_context=>bapi_check_is_error( et_bapiret ) = abap_false.
        " the stock removal strategy: the oldest quant first
        DATA(lv_missing) = items_from_stock( EXPORTING is_ltap    = ls_ltap
                                                       iv_menge   = lv_menge
                                             CHANGING  cs_wm      = ls_wm
                                                       cs_ltak    = ls_ltak
                                                       ct_bapiret = et_bapiret ).
        IF lv_missing > 0.
          zabaputil_cl_util_util_context=>bapi_msg_add_text(
            EXPORTING iv_text    = |Not enough stock of material { lv_matnr } in warehouse { zabaputil_cl_bus_mock=>c_wm_lgnum }|
            CHANGING  ct_bapiret = et_bapiret ).
        ENDIF.
      ENDIF.

      IF zabaputil_cl_util_util_context=>bapi_check_is_error( et_bapiret ) = abap_false.
        order_save( EXPORTING is_ltak    = ls_ltak
                              iv_squit   = iv_squit
                    CHANGING  cs_wm      = ls_wm
                              ct_bapiret = et_bapiret ).
      ENDIF.
      IF zabaputil_cl_util_util_context=>bapi_check_is_error( et_bapiret ) = abap_false.
        zabaputil_cl_bus_mock=>wm_set( is_wm     = ls_wm
                                       iv_commit = iv_commit ).
        ev_tanum = zabaputil_cl_bus_mock=>plain( ls_ltak-tanum ).
      ENDIF.
    ENDIF.

    zabaputil_cl_util_util_context=>bapi_finish( CHANGING ct_bapiret  = et_bapiret
                                                          cv_is_error = ev_is_error ).

  ENDMETHOD.

  METHOD zabaputil_if_bus_wm_to~create_from_delivery.

    DATA ls_ltap TYPE zabaputil_if_bus_wm_to=>ty_s_ltap.
    DATA lv_open TYPE ty_quan.

    CLEAR: ev_tanum, ev_is_error, et_bapiret.

    DATA(ls_wm) = zabaputil_cl_bus_mock=>wm_get( ).
    DATA(ls_sd) = zabaputil_cl_bus_mock=>sd_get( ).
    DATA(ls_likp) = zabaputil_cl_bus_mock=>sd_dlv_get( is_sd    = ls_sd
                                                      iv_vbeln = iv_vbeln ).
    IF warehouse_check( EXPORTING iv_lgnum   = iv_lgnum
                        CHANGING  ct_bapiret = et_bapiret ) = abap_false.
      " the message is there
      zabaputil_cl_util_util_context=>bapi_finish( CHANGING ct_bapiret  = et_bapiret
                                                            cv_is_error = ev_is_error ).
      RETURN.
    ELSEIF ls_likp IS INITIAL.
      zabaputil_cl_util_util_context=>bapi_msg_add_text(
        EXPORTING iv_text    = |Delivery { zabaputil_cl_bus_mock=>plain( iv_vbeln ) } does not exist|
        CHANGING  ct_bapiret = et_bapiret ).
    ELSE.

      DATA(ls_ltak) = header_new( EXPORTING iv_bwlvs = '601'
                                  CHANGING  cs_wm    = ls_wm ).
      ls_ltak-vbeln = ls_likp-vbeln.
      ls_ltak-betyp = 'L'.
      ls_ltak-benum = ls_likp-vbeln.

      LOOP AT ls_sd-t_lips INTO DATA(ls_lips) WHERE vbeln = ls_likp-vbeln.
        " only the items of the storage location the warehouse manages
        IF ls_lips-werks <> zabaputil_cl_bus_mock=>c_wm_werks
            OR ( ls_lips-lgort IS NOT INITIAL AND ls_lips-lgort <> zabaputil_cl_bus_mock=>c_wm_lgort ).
          CONTINUE.
        ENDIF.
        lv_open = ls_lips-lfimg - zabaputil_cl_bus_mock=>sd_dlv_picked( is_sd   = ls_sd
                                                                       is_lips = ls_lips ).
        LOOP AT ls_wm-t_ltap INTO DATA(ls_open) WHERE vbeln = ls_lips-vbeln AND posnr = ls_lips-posnr AND pquit IS INITIAL.
          lv_open = lv_open - ls_open-vsolm.
        ENDLOOP.
        IF lv_open <= 0.
          CONTINUE.
        ENDIF.
        CLEAR ls_ltap.
        ls_ltap-matnr = ls_lips-matnr.
        ls_ltap-charg = ls_lips-charg.
        ls_ltap-meins = COND #( WHEN ls_lips-meins IS NOT INITIAL THEN ls_lips-meins ELSE material_unit( ls_lips-matnr ) ).
        ls_ltap-maktx = ls_lips-arktx.
        ls_ltap-nltyp = '916'.
        ls_ltap-nlpla = zabaputil_cl_bus_mock=>plain( ls_likp-vbeln ).
        ls_ltap-vbeln = ls_lips-vbeln.
        ls_ltap-posnr = ls_lips-posnr.
        DATA(lv_missing) = items_from_stock( EXPORTING is_ltap    = ls_ltap
                                                       iv_menge   = lv_open
                                             CHANGING  cs_wm      = ls_wm
                                                       cs_ltak    = ls_ltak
                                                       ct_bapiret = et_bapiret ).
        IF lv_missing > 0.
          zabaputil_cl_util_util_context=>bapi_msg_add_text(
            EXPORTING iv_text    = |Item { zabaputil_cl_bus_mock=>plain( ls_lips-posnr ) }: { lv_missing } { ls_ltap-meins } of | &&
                                   |{ zabaputil_cl_bus_mock=>plain( ls_lips-matnr ) } without stock in the warehouse|
                      iv_type    = 'W'
            CHANGING  ct_bapiret = et_bapiret ).
        ENDIF.
      ENDLOOP.

      IF ls_ltak-noitm = 0.
        zabaputil_cl_util_util_context=>bapi_msg_add_text(
          EXPORTING iv_text    = |Delivery { zabaputil_cl_bus_mock=>plain( ls_likp-vbeln ) } has nothing left to pick in warehouse { zabaputil_cl_bus_mock=>c_wm_lgnum }|
          CHANGING  ct_bapiret = et_bapiret ).
      ENDIF.

      IF zabaputil_cl_util_util_context=>bapi_check_is_error( et_bapiret ) = abap_false.
        order_save( EXPORTING is_ltak    = ls_ltak
                              iv_squit   = iv_squit
                    CHANGING  cs_wm      = ls_wm
                              ct_bapiret = et_bapiret ).
      ENDIF.
      IF zabaputil_cl_util_util_context=>bapi_check_is_error( et_bapiret ) = abap_false.
        zabaputil_cl_bus_mock=>wm_set( is_wm     = ls_wm
                                       iv_commit = iv_commit ).
        ev_tanum = zabaputil_cl_bus_mock=>plain( ls_ltak-tanum ).
      ENDIF.
    ENDIF.

    zabaputil_cl_util_util_context=>bapi_finish( CHANGING ct_bapiret  = et_bapiret
                                                          cv_is_error = ev_is_error ).

  ENDMETHOD.

  METHOD zabaputil_if_bus_wm_to~create_from_requirement.

    DATA ls_ltap  TYPE zabaputil_if_bus_wm_to=>ty_s_ltap.
    DATA ls_ltbk  TYPE zabaputil_if_bus_wm_tr=>ty_s_ltbk.
    DATA lv_open  TYPE ty_quan.
    DATA lv_items TYPE i.

    CLEAR: ev_tanum, ev_is_error, et_bapiret.

    DATA(ls_wm) = zabaputil_cl_bus_mock=>wm_get( ).
    DATA(lv_tbnum) = zabaputil_cl_bus_mock=>plain( iv_tbnum ).
    LOOP AT ls_wm-t_ltbk INTO DATA(ls_found).
      IF zabaputil_cl_bus_mock=>plain( ls_found-tbnum ) = lv_tbnum.
        ls_ltbk = ls_found.
        EXIT.
      ENDIF.
    ENDLOOP.

    IF warehouse_check( EXPORTING iv_lgnum   = iv_lgnum
                        CHANGING  ct_bapiret = et_bapiret ) = abap_false.
      " the message is there
      zabaputil_cl_util_util_context=>bapi_finish( CHANGING ct_bapiret  = et_bapiret
                                                            cv_is_error = ev_is_error ).
      RETURN.
    ELSEIF ls_ltbk IS INITIAL.
      zabaputil_cl_util_util_context=>bapi_msg_add_text( EXPORTING iv_text    = |Transfer requirement { lv_tbnum } does not exist|
                                                         CHANGING  ct_bapiret = et_bapiret ).
    ELSEIF ls_ltbk-statu = 'E'.
      zabaputil_cl_util_util_context=>bapi_msg_add_text( EXPORTING iv_text    = |Transfer requirement { lv_tbnum } is processed completely|
                                                         CHANGING  ct_bapiret = et_bapiret ).
    ELSE.

      DATA(ls_ltak) = header_new( EXPORTING iv_bwlvs = ls_ltbk-bwlvs
                                  CHANGING  cs_wm    = ls_wm ).
      ls_ltak-tbnum = ls_ltbk-tbnum.
      ls_ltak-betyp = ls_ltbk-betyp.
      ls_ltak-benum = ls_ltbk-benum.
      ls_ltak-tbpri = ls_ltbk-tbpri.

      LOOP AT ls_wm-t_ltbp ASSIGNING FIELD-SYMBOL(<ls_ltbp>) WHERE tbnum = ls_ltbk-tbnum AND elikz IS INITIAL.
        lv_open = <ls_ltbp>-menge - <ls_ltbp>-tamen.
        IF lv_open <= 0.
          CONTINUE.
        ENDIF.
        CLEAR ls_ltap.
        ls_ltap-matnr = <ls_ltbp>-matnr.
        ls_ltap-charg = <ls_ltbp>-charg.
        ls_ltap-meins = <ls_ltbp>-meins.
        ls_ltap-tbpos = <ls_ltbp>-tbpos.
        ls_ltap-nltyp = COND #( WHEN ls_ltbk-nltyp IS NOT INITIAL THEN ls_ltbk-nltyp ELSE '002' ).
        ls_ltap-nlpla = ls_ltbk-nlpla.
        IF ls_ltap-nlpla IS INITIAL.
          ls_ltap-nlpla = COND #( WHEN is_interim( ls_ltap-nltyp ) = abap_true
                                  THEN zabaputil_cl_bus_mock=>plain( ls_ltak-tanum )
                                  ELSE putaway_bin( is_wm    = ls_wm
                                                    iv_lgtyp = ls_ltap-nltyp
                                                    iv_matnr = ls_ltap-matnr ) ).
        ENDIF.
        DATA(lv_before) = ls_ltak-noitm.
        IF ls_ltbk-vltyp IS NOT INITIAL AND is_interim( ls_ltbk-vltyp ) = abap_true.
          " a putaway from an interim area: the stock is there with the posting
          ls_ltap-vltyp = ls_ltbk-vltyp.
          ls_ltap-vlpla = COND #( WHEN ls_ltbk-vlpla IS NOT INITIAL THEN ls_ltbk-vlpla ELSE zabaputil_cl_bus_mock=>plain( ls_ltbk-tbnum ) ).
          ls_ltap-vsolm = lv_open.
          item_add( CHANGING cs_wm      = ls_wm
                             cs_ltak    = ls_ltak
                             cs_ltap    = ls_ltap
                             ct_bapiret = et_bapiret ).
          lv_open = 0.
        ELSE.
          lv_open = items_from_stock( EXPORTING is_ltap    = ls_ltap
                                                iv_menge   = lv_open
                                      CHANGING  cs_wm      = ls_wm
                                                cs_ltak    = ls_ltak
                                                ct_bapiret = et_bapiret ).
        ENDIF.
        IF ls_ltak-noitm > lv_before.
          <ls_ltbp>-tamen = <ls_ltbp>-menge - lv_open.
          <ls_ltbp>-tamea = <ls_ltbp>-tamen.
          <ls_ltbp>-tanum = ls_ltak-tanum.
          <ls_ltbp>-elikz = xsdbool( lv_open <= 0 ).
          lv_items = lv_items + 1.
        ENDIF.
        IF lv_open > 0.
          zabaputil_cl_util_util_context=>bapi_msg_add_text(
            EXPORTING iv_text    = |Item { zabaputil_cl_bus_mock=>plain( <ls_ltbp>-tbpos ) }: { lv_open } { <ls_ltbp>-meins } | &&
                                   |of { zabaputil_cl_bus_mock=>plain( <ls_ltbp>-matnr ) } without stock in the warehouse|
                      iv_type    = 'W'
            CHANGING  ct_bapiret = et_bapiret ).
        ENDIF.
      ENDLOOP.

      IF lv_items = 0.
        zabaputil_cl_util_util_context=>bapi_msg_add_text(
          EXPORTING iv_text    = |Transfer requirement { lv_tbnum }: no item could be processed|
          CHANGING  ct_bapiret = et_bapiret ).
      ENDIF.

      IF zabaputil_cl_util_util_context=>bapi_check_is_error( et_bapiret ) = abap_false.
        " the status of the requirement: E processed completely, T partly
        LOOP AT ls_wm-t_ltbk ASSIGNING FIELD-SYMBOL(<ls_ltbk>) WHERE tbnum = ls_ltbk-tbnum.
          <ls_ltbk>-statu = 'E'.
          LOOP AT ls_wm-t_ltbp TRANSPORTING NO FIELDS WHERE tbnum = ls_ltbk-tbnum AND elikz IS INITIAL.
            <ls_ltbk>-statu = 'T'.
            EXIT.
          ENDLOOP.
        ENDLOOP.
        order_save( EXPORTING is_ltak    = ls_ltak
                              iv_squit   = iv_squit
                    CHANGING  cs_wm      = ls_wm
                              ct_bapiret = et_bapiret ).
      ENDIF.
      IF zabaputil_cl_util_util_context=>bapi_check_is_error( et_bapiret ) = abap_false.
        zabaputil_cl_bus_mock=>wm_set( is_wm     = ls_wm
                                       iv_commit = iv_commit ).
        ev_tanum = zabaputil_cl_bus_mock=>plain( ls_ltak-tanum ).
      ENDIF.
    ENDIF.

    zabaputil_cl_util_util_context=>bapi_finish( CHANGING ct_bapiret  = et_bapiret
                                                          cv_is_error = ev_is_error ).

  ENDMETHOD.

  METHOD zabaputil_if_bus_wm_to~read.

    CLEAR: es_ltak, et_ltap, ev_is_error, et_bapiret.

    DATA(ls_wm) = zabaputil_cl_bus_mock=>wm_get( ).
    es_ltak = order_get( is_wm    = ls_wm
                         iv_tanum = iv_tanum ).
    IF es_ltak IS INITIAL OR zabaputil_cl_bus_mock=>plain( iv_lgnum ) <> zabaputil_cl_bus_mock=>plain( es_ltak-lgnum ).
      CLEAR es_ltak.
      zabaputil_cl_util_util_context=>bapi_msg_add_text(
        EXPORTING iv_text    = |Transfer order { zabaputil_cl_bus_mock=>plain( iv_tanum ) } does not exist in warehouse { to_upper( iv_lgnum ) }|
        CHANGING  ct_bapiret = et_bapiret ).
    ELSE.
      LOOP AT ls_wm-t_ltap INTO DATA(ls_ltap) WHERE tanum = es_ltak-tanum.
        INSERT ls_ltap INTO TABLE et_ltap.
      ENDLOOP.
    ENDIF.

    zabaputil_cl_util_util_context=>bapi_finish( CHANGING ct_bapiret  = et_bapiret
                                                          cv_is_error = ev_is_error ).

  ENDMETHOD.

  METHOD zabaputil_if_bus_wm_to~confirm.

    DATA lv_items TYPE i.

    CLEAR: ev_is_error, et_bapiret.

    DATA(ls_wm) = zabaputil_cl_bus_mock=>wm_get( ).
    DATA(ls_ltak) = order_get( is_wm    = ls_wm
                               iv_tanum = iv_tanum ).
    IF warehouse_check( EXPORTING iv_lgnum   = iv_lgnum
                        CHANGING  ct_bapiret = et_bapiret ) = abap_false.
      " the message is there
      zabaputil_cl_util_util_context=>bapi_finish( CHANGING ct_bapiret  = et_bapiret
                                                            cv_is_error = ev_is_error ).
      RETURN.
    ELSEIF ls_ltak IS INITIAL.
      zabaputil_cl_util_util_context=>bapi_msg_add_text(
        EXPORTING iv_text    = |Transfer order { zabaputil_cl_bus_mock=>plain( iv_tanum ) } does not exist|
        CHANGING  ct_bapiret = et_bapiret ).
    ELSE.
      LOOP AT ls_wm-t_ltap INTO DATA(ls_ltap) WHERE tanum = ls_ltak-tanum AND pquit IS INITIAL.
        item_confirm( EXPORTING iv_tanum   = ls_ltap-tanum
                                iv_tapos   = ls_ltap-tapos
                                iv_full    = abap_true
                      CHANGING  cs_wm      = ls_wm
                                ct_bapiret = et_bapiret ).
        lv_items = lv_items + 1.
      ENDLOOP.
      IF lv_items = 0.
        zabaputil_cl_util_util_context=>bapi_msg_add_text(
          EXPORTING iv_text    = |Transfer order { zabaputil_cl_bus_mock=>plain( ls_ltak-tanum ) } is confirmed already|
          CHANGING  ct_bapiret = et_bapiret ).
      ENDIF.
      IF zabaputil_cl_util_util_context=>bapi_check_is_error( et_bapiret ) = abap_false.
        zabaputil_cl_bus_mock=>wm_set( is_wm     = ls_wm
                                       iv_commit = iv_commit ).
        zabaputil_cl_util_util_context=>bapi_msg_add_text(
          EXPORTING iv_text    = |Transfer order { zabaputil_cl_bus_mock=>plain( ls_ltak-tanum ) } confirmed|
                    iv_type    = 'S'
          CHANGING  ct_bapiret = et_bapiret ).
      ENDIF.
    ENDIF.

    zabaputil_cl_util_util_context=>bapi_finish( CHANGING ct_bapiret  = et_bapiret
                                                          cv_is_error = ev_is_error ).

  ENDMETHOD.

  METHOD zabaputil_if_bus_wm_to~confirm_item.

    DATA lv_menge TYPE ty_quan.

    CLEAR: ev_is_error, et_bapiret.

    lv_menge = iv_menge.
    DATA(ls_wm) = zabaputil_cl_bus_mock=>wm_get( ).
    IF warehouse_check( EXPORTING iv_lgnum   = iv_lgnum
                        CHANGING  ct_bapiret = et_bapiret ) = abap_true.
      item_confirm( EXPORTING iv_tanum   = iv_tanum
                              iv_tapos   = iv_tapos
                              iv_menge   = lv_menge
                              iv_nlpla   = iv_nlpla
                    CHANGING  cs_wm      = ls_wm
                              ct_bapiret = et_bapiret ).
      IF zabaputil_cl_util_util_context=>bapi_check_is_error( et_bapiret ) = abap_false.
        zabaputil_cl_bus_mock=>wm_set( is_wm     = ls_wm
                                       iv_commit = iv_commit ).
        zabaputil_cl_util_util_context=>bapi_msg_add_text(
          EXPORTING iv_text    = |Transfer order { zabaputil_cl_bus_mock=>plain( iv_tanum ) } item { zabaputil_cl_bus_mock=>plain( iv_tapos ) } confirmed|
                    iv_type    = 'S'
          CHANGING  ct_bapiret = et_bapiret ).
      ENDIF.
    ENDIF.

    zabaputil_cl_util_util_context=>bapi_finish( CHANGING ct_bapiret  = et_bapiret
                                                          cv_is_error = ev_is_error ).

  ENDMETHOD.

  METHOD zabaputil_if_bus_wm_to~cancel.

    DATA lv_items TYPE i.

    CLEAR: ev_is_error, et_bapiret.

    DATA(ls_wm) = zabaputil_cl_bus_mock=>wm_get( ).
    DATA(ls_ltak) = order_get( is_wm    = ls_wm
                               iv_tanum = iv_tanum ).
    IF warehouse_check( EXPORTING iv_lgnum   = iv_lgnum
                        CHANGING  ct_bapiret = et_bapiret ) = abap_false.
      " the message is there
      zabaputil_cl_util_util_context=>bapi_finish( CHANGING ct_bapiret  = et_bapiret
                                                            cv_is_error = ev_is_error ).
      RETURN.
    ELSEIF ls_ltak IS INITIAL.
      zabaputil_cl_util_util_context=>bapi_msg_add_text(
        EXPORTING iv_text    = |Transfer order { zabaputil_cl_bus_mock=>plain( iv_tanum ) } does not exist|
        CHANGING  ct_bapiret = et_bapiret ).
    ELSE.
      LOOP AT ls_wm-t_ltap ASSIGNING FIELD-SYMBOL(<ls_ltap>) WHERE tanum = ls_ltak-tanum AND pquit IS INITIAL.
        " the reservation on the source quant goes
        LOOP AT ls_wm-t_lqua ASSIGNING FIELD-SYMBOL(<ls_lqua>) WHERE lqnum = <ls_ltap>-vlqnr.
          <ls_lqua>-ausme = <ls_lqua>-ausme - <ls_ltap>-vsolm.
          <ls_lqua>-verme = <ls_lqua>-gesme - <ls_lqua>-ausme.
        ENDLOOP.
        " and so does what the requirement got from the item
        LOOP AT ls_wm-t_ltbp ASSIGNING FIELD-SYMBOL(<ls_ltbp>)
             WHERE tbnum = ls_ltak-tbnum AND tbpos = <ls_ltap>-tbpos AND tbpos IS NOT INITIAL.
          <ls_ltbp>-tamen = <ls_ltbp>-tamen - <ls_ltap>-vsolm.
          <ls_ltbp>-tamea = <ls_ltbp>-tamen.
          <ls_ltbp>-elikz = abap_false.
          LOOP AT ls_wm-t_ltbk ASSIGNING FIELD-SYMBOL(<ls_ltbk>) WHERE tbnum = ls_ltak-tbnum.
            <ls_ltbk>-statu = COND #( WHEN <ls_ltbp>-tamen > 0 THEN 'T' ELSE ' ' ).
          ENDLOOP.
        ENDLOOP.
        <ls_ltap>-pquit = abap_true.
        <ls_ltap>-vorga = 'ST'.
        <ls_ltap>-qdatu = zabaputil_cl_util_util_context=>time_get_utc_now( )-date.
        <ls_ltap>-qname = zabaputil_cl_util_util_context=>context_get_user_tech( ).
        lv_items = lv_items + 1.
      ENDLOOP.
      IF lv_items = 0.
        zabaputil_cl_util_util_context=>bapi_msg_add_text(
          EXPORTING iv_text    = |Transfer order { zabaputil_cl_bus_mock=>plain( ls_ltak-tanum ) } has no open item|
          CHANGING  ct_bapiret = et_bapiret ).
      ELSE.
        LOOP AT ls_wm-t_ltak ASSIGNING FIELD-SYMBOL(<ls_ltak>) WHERE tanum = ls_ltak-tanum.
          <ls_ltak>-kquit = abap_true.
          <ls_ltak>-qdatu = zabaputil_cl_util_util_context=>time_get_utc_now( )-date.
        ENDLOOP.
        zabaputil_cl_bus_mock=>wm_set( is_wm     = ls_wm
                                       iv_commit = iv_commit ).
        zabaputil_cl_util_util_context=>bapi_msg_add_text(
          EXPORTING iv_text    = |Transfer order { zabaputil_cl_bus_mock=>plain( ls_ltak-tanum ) } cancelled|
                    iv_type    = 'S'
          CHANGING  ct_bapiret = et_bapiret ).
      ENDIF.
    ENDIF.

    zabaputil_cl_util_util_context=>bapi_finish( CHANGING ct_bapiret  = et_bapiret
                                                          cv_is_error = ev_is_error ).

  ENDMETHOD.

  METHOD zabaputil_if_bus_wm_to~read_list.

    CLEAR: et_ltak, ev_is_error, et_bapiret.

    LOOP AT zabaputil_cl_bus_mock=>wm_get( )-t_ltak INTO DATA(ls_ltak).
      IF iv_max_rows > 0 AND lines( et_ltak ) >= iv_max_rows.
        EXIT.
      ENDIF.
      IF zabaputil_cl_bus_mock=>range_match( iv_value = ls_ltak-lgnum
                                             it_range = it_lgnum ) = abap_false
          OR zabaputil_cl_bus_mock=>range_match( iv_value = ls_ltak-tanum
                                                 it_range = it_tanum ) = abap_false
          OR zabaputil_cl_bus_mock=>range_match( iv_value = ls_ltak-bwlvs
                                                 it_range = it_bwlvs ) = abap_false
          OR zabaputil_cl_bus_mock=>range_match( iv_value = ls_ltak-kquit
                                                 it_range = it_kquit ) = abap_false
          OR zabaputil_cl_bus_mock=>range_match( iv_value = ls_ltak-bdatu
                                                 it_range = it_bdatu ) = abap_false
          OR zabaputil_cl_bus_mock=>selopt_match( is_row    = ls_ltak
                                                  it_selopt = it_selopt ) = abap_false.
        CONTINUE.
      ENDIF.
      INSERT ls_ltak INTO TABLE et_ltak.
    ENDLOOP.

    zabaputil_cl_util_util_context=>bapi_finish( CHANGING ct_bapiret  = et_bapiret
                                                          cv_is_error = ev_is_error ).

  ENDMETHOD.

  METHOD zabaputil_if_bus_wm_to~read_items_list.

    CLEAR: et_ltap, ev_is_error, et_bapiret.

    LOOP AT zabaputil_cl_bus_mock=>wm_get( )-t_ltap INTO DATA(ls_ltap).
      IF iv_max_rows > 0 AND lines( et_ltap ) >= iv_max_rows.
        EXIT.
      ENDIF.
      IF zabaputil_cl_bus_mock=>range_match( iv_value = ls_ltap-lgnum
                                             it_range = it_lgnum ) = abap_false
          OR zabaputil_cl_bus_mock=>range_match( iv_value = ls_ltap-tanum
                                                 it_range = it_tanum ) = abap_false
          OR zabaputil_cl_bus_mock=>range_match( iv_value = ls_ltap-matnr
                                                 it_range = it_matnr ) = abap_false
          OR zabaputil_cl_bus_mock=>range_match( iv_value = ls_ltap-vltyp
                                                 it_range = it_vltyp ) = abap_false
          OR zabaputil_cl_bus_mock=>range_match( iv_value = ls_ltap-vlpla
                                                 it_range = it_vlpla ) = abap_false
          OR zabaputil_cl_bus_mock=>range_match( iv_value = ls_ltap-nltyp
                                                 it_range = it_nltyp ) = abap_false
          OR zabaputil_cl_bus_mock=>range_match( iv_value = ls_ltap-nlpla
                                                 it_range = it_nlpla ) = abap_false
          OR zabaputil_cl_bus_mock=>range_match( iv_value = ls_ltap-pquit
                                                 it_range = it_pquit ) = abap_false
          OR zabaputil_cl_bus_mock=>selopt_match( is_row    = ls_ltap
                                                  it_selopt = it_selopt ) = abap_false.
        CONTINUE.
      ENDIF.
      INSERT ls_ltap INTO TABLE et_ltap.
    ENDLOOP.

    zabaputil_cl_util_util_context=>bapi_finish( CHANGING ct_bapiret  = et_bapiret
                                                          cv_is_error = ev_is_error ).

  ENDMETHOD.

  METHOD is_interim.

    DATA(lv_lgtyp) = condense( CONV string( iv_lgtyp ) ).
    result = xsdbool( strlen( lv_lgtyp ) = 3 AND lv_lgtyp(1) = '9' ).

  ENDMETHOD.

  METHOD header_new.

    DATA(ls_now) = zabaputil_cl_util_util_context=>time_get_utc_now( ).
    cs_wm-last_tanum = cs_wm-last_tanum + 1.
    result-lgnum = zabaputil_cl_bus_mock=>c_wm_lgnum.
    result-tanum = cs_wm-last_tanum.
    result-bwlvs = iv_bwlvs.
    result-trart = 'X'.
    result-bdatu = ls_now-date.
    result-bzeit = ls_now-time.
    result-bname = zabaputil_cl_util_util_context=>context_get_user_tech( ).

  ENDMETHOD.

  METHOD item_add.

    DATA lv_found TYPE abap_bool.

    cs_ltak-noitm = cs_ltak-noitm + 1.
    cs_ltap-lgnum = cs_ltak-lgnum.
    cs_ltap-tanum = cs_ltak-tanum.
    cs_ltap-tapos = cs_ltak-noitm.
    cs_ltap-werks = zabaputil_cl_bus_mock=>c_wm_werks.
    cs_ltap-lgort = zabaputil_cl_bus_mock=>c_wm_lgort.
    cs_ltap-altme = cs_ltap-meins.
    cs_ltap-umrez = 1.
    cs_ltap-umren = 1.
    cs_ltap-vsola = cs_ltap-vsolm.
    cs_ltap-nsolm = cs_ltap-vsolm.
    cs_ltap-nsola = cs_ltap-vsolm.
    cs_ltap-matnr = to_upper( cs_ltap-matnr ).
    cs_ltap-charg = to_upper( cs_ltap-charg ).
    cs_ltap-vlpla = to_upper( cs_ltap-vlpla ).
    cs_ltap-nlpla = to_upper( cs_ltap-nlpla ).

    " the destination exists - an interim bin is made when the stock arrives
    IF is_interim( cs_ltap-nltyp ) = abap_false
        AND NOT line_exists( cs_wm-t_lagp[ lgtyp = cs_ltap-nltyp lgpla = cs_ltap-nlpla ] ).
      zabaputil_cl_util_util_context=>bapi_msg_add_text(
        EXPORTING iv_text    = |Destination bin { cs_ltap-nltyp } { cs_ltap-nlpla } does not exist|
        CHANGING  ct_bapiret = ct_bapiret ).
      RETURN.
    ENDIF.
    LOOP AT cs_wm-t_lagp INTO DATA(ls_lagp) WHERE lgtyp = cs_ltap-nltyp AND lgpla = cs_ltap-nlpla AND skzue = abap_true.
      zabaputil_cl_util_util_context=>bapi_msg_add_text(
        EXPORTING iv_text    = |Destination bin { cs_ltap-nltyp } { cs_ltap-nlpla } is blocked for putaway|
        CHANGING  ct_bapiret = ct_bapiret ).
      RETURN.
    ENDLOOP.

    " the source: an interim area needs no stock, any other bin the quant to take from
    IF is_interim( cs_ltap-vltyp ) = abap_false.
      LOOP AT cs_wm-t_lqua ASSIGNING FIELD-SYMBOL(<ls_lqua>).
        IF cs_ltap-vlqnr IS NOT INITIAL.
          IF <ls_lqua>-lqnum <> cs_ltap-vlqnr.
            CONTINUE.
          ENDIF.
        ELSEIF <ls_lqua>-lgpla <> cs_ltap-vlpla
            OR ( cs_ltap-vltyp IS NOT INITIAL AND <ls_lqua>-lgtyp <> cs_ltap-vltyp )
            OR zabaputil_cl_bus_mock=>plain( <ls_lqua>-matnr ) <> zabaputil_cl_bus_mock=>plain( cs_ltap-matnr )
            OR ( cs_ltap-charg IS NOT INITIAL AND <ls_lqua>-charg <> cs_ltap-charg )
            OR ( cs_ltap-vlenr IS NOT INITIAL AND <ls_lqua>-lenum <> cs_ltap-vlenr )
            OR <ls_lqua>-bestq <> cs_ltap-bestq
            OR <ls_lqua>-verme < cs_ltap-vsolm.
          CONTINUE.
        ENDIF.
        IF <ls_lqua>-verme < cs_ltap-vsolm.
          EXIT.
        ENDIF.
        <ls_lqua>-ausme = <ls_lqua>-ausme + cs_ltap-vsolm.
        <ls_lqua>-verme = <ls_lqua>-gesme - <ls_lqua>-ausme.
        cs_ltap-vltyp = <ls_lqua>-lgtyp.
        cs_ltap-vlqnr = <ls_lqua>-lqnum.
        cs_ltap-charg = <ls_lqua>-charg.
        cs_ltap-vlenr = <ls_lqua>-lenum.
        cs_ltap-wdatu = <ls_lqua>-wdatu.
        lv_found = abap_true.
        EXIT.
      ENDLOOP.
      IF lv_found = abap_false.
        zabaputil_cl_util_util_context=>bapi_msg_add_text(
          EXPORTING iv_text    = |Bin { cs_ltap-vltyp } { cs_ltap-vlpla } has no { cs_ltap-vsolm } { cs_ltap-meins } of | &&
                                 |{ zabaputil_cl_bus_mock=>plain( cs_ltap-matnr ) } to take|
          CHANGING  ct_bapiret = ct_bapiret ).
        RETURN.
      ENDIF.
    ENDIF.

    " a storage unit stays one where it goes to the high rack
    IF cs_ltap-nltyp = '001' AND cs_ltap-nlenr IS INITIAL.
      cs_ltap-nlenr = cs_ltap-vlenr.
    ENDIF.

    INSERT cs_ltap INTO TABLE cs_wm-t_ltap.

  ENDMETHOD.

  METHOD items_from_stock.

    DATA lt_lqua TYPE zabaputil_if_bus_wm_stock=>ty_t_lqua.
    DATA lv_take TYPE ty_quan.

    result = iv_menge.
    " the free stock of the material, the oldest first - production supply and the
    " interim areas are no source
    LOOP AT cs_wm-t_lqua INTO DATA(ls_lqua)
         WHERE lgtyp <> '100' AND bestq IS INITIAL AND verme > 0.
      IF is_interim( ls_lqua-lgtyp ) = abap_true
          OR zabaputil_cl_bus_mock=>plain( ls_lqua-matnr ) <> zabaputil_cl_bus_mock=>plain( is_ltap-matnr )
          OR ( is_ltap-charg IS NOT INITIAL AND ls_lqua-charg <> to_upper( is_ltap-charg ) )
          OR ( ls_lqua-lgtyp = is_ltap-nltyp AND ls_lqua-lgpla = is_ltap-nlpla ).
        CONTINUE.
      ENDIF.
      INSERT ls_lqua INTO TABLE lt_lqua.
    ENDLOOP.
    SORT lt_lqua BY wdatu lqnum.

    LOOP AT lt_lqua INTO ls_lqua.
      IF result <= 0.
        EXIT.
      ENDIF.
      lv_take = nmin( val1 = ls_lqua-verme
                      val2 = result ).
      DATA(ls_ltap) = is_ltap.
      ls_ltap-vltyp = ls_lqua-lgtyp.
      ls_ltap-vlpla = ls_lqua-lgpla.
      ls_ltap-vlqnr = ls_lqua-lqnum.
      ls_ltap-vsolm = lv_take.
      IF ls_ltap-meins IS INITIAL.
        ls_ltap-meins = ls_lqua-meins.
      ENDIF.
      item_add( CHANGING cs_wm      = cs_wm
                         cs_ltak    = cs_ltak
                         cs_ltap    = ls_ltap
                         ct_bapiret = ct_bapiret ).
      IF zabaputil_cl_util_util_context=>bapi_check_is_error( ct_bapiret ) = abap_true.
        RETURN.
      ENDIF.
      result = result - lv_take.
    ENDLOOP.

  ENDMETHOD.

  METHOD putaway_bin.

    DATA(lv_lgtyp) = to_upper( condense( CONV string( iv_lgtyp ) ) ).

    " the shelves: where the material lies already
    IF lv_lgtyp <> '001'.
      LOOP AT is_wm-t_lqua INTO DATA(ls_lqua) WHERE lgtyp = lv_lgtyp AND bestq IS INITIAL.
        IF zabaputil_cl_bus_mock=>plain( ls_lqua-matnr ) = zabaputil_cl_bus_mock=>plain( iv_matnr ).
          result = ls_lqua-lgpla.
          RETURN.
        ENDIF.
      ENDLOOP.
    ENDIF.

    " else the first empty bin no open item goes to
    LOOP AT is_wm-t_lagp INTO DATA(ls_lagp) WHERE lgtyp = lv_lgtyp AND kzler = abap_true AND skzue IS INITIAL.
      LOOP AT is_wm-t_ltap TRANSPORTING NO FIELDS WHERE nltyp = ls_lagp-lgtyp AND nlpla = ls_lagp-lgpla AND pquit IS INITIAL.
        EXIT.
      ENDLOOP.
      IF sy-subrc <> 0.
        result = ls_lagp-lgpla.
        RETURN.
      ENDIF.
    ENDLOOP.

  ENDMETHOD.

  METHOD item_confirm.

    DATA lv_menge TYPE ty_quan.
    DATA lv_diff  TYPE ty_quan.
    DATA lv_wdatu TYPE d.

    DATA(lv_tanum) = zabaputil_cl_bus_mock=>plain( iv_tanum ).
    DATA(lv_tapos) = zabaputil_cl_bus_mock=>plain( iv_tapos ).
    DATA(ls_now) = zabaputil_cl_util_util_context=>time_get_utc_now( ).

    FIELD-SYMBOLS <ls_ltap> LIKE LINE OF cs_wm-t_ltap.
    LOOP AT cs_wm-t_ltap ASSIGNING FIELD-SYMBOL(<ls_ltap_hit>).
      IF zabaputil_cl_bus_mock=>plain( <ls_ltap_hit>-tanum ) = lv_tanum AND zabaputil_cl_bus_mock=>plain( <ls_ltap_hit>-tapos ) = lv_tapos.
        ASSIGN <ls_ltap_hit> TO <ls_ltap>.
        EXIT.
      ENDIF.
    ENDLOOP.
    IF <ls_ltap> IS NOT ASSIGNED.
      zabaputil_cl_util_util_context=>bapi_msg_add_text( EXPORTING iv_text    = |Transfer order { lv_tanum } has no item { lv_tapos }|
                                                         CHANGING  ct_bapiret = ct_bapiret ).
      RETURN.
    ENDIF.
    IF <ls_ltap>-pquit = abap_true.
      zabaputil_cl_util_util_context=>bapi_msg_add_text( EXPORTING iv_text    = |Item { lv_tapos } of transfer order { lv_tanum } is confirmed already|
                                                         CHANGING  ct_bapiret = ct_bapiret ).
      RETURN.
    ENDIF.

    lv_menge = COND #( WHEN iv_full = abap_true THEN <ls_ltap>-vsolm ELSE iv_menge ).
    IF lv_menge < 0 OR lv_menge > <ls_ltap>-vsolm.
      zabaputil_cl_util_util_context=>bapi_msg_add_text(
        EXPORTING iv_text    = |{ lv_menge } { <ls_ltap>-meins } cannot be confirmed, the item has { <ls_ltap>-vsolm } { <ls_ltap>-meins }|
        CHANGING  ct_bapiret = ct_bapiret ).
      RETURN.
    ENDIF.
    DATA(lv_nlpla) = COND string( WHEN iv_nlpla IS NOT INITIAL THEN to_upper( condense( CONV string( iv_nlpla ) ) )
                                  ELSE <ls_ltap>-nlpla ).
    IF is_interim( <ls_ltap>-nltyp ) = abap_false AND NOT line_exists( cs_wm-t_lagp[ lgtyp = <ls_ltap>-nltyp lgpla = lv_nlpla ] ).
      zabaputil_cl_util_util_context=>bapi_msg_add_text( EXPORTING iv_text    = |Destination bin { <ls_ltap>-nltyp } { lv_nlpla } does not exist|
                                                         CHANGING  ct_bapiret = ct_bapiret ).
      RETURN.
    ENDIF.
    lv_diff = <ls_ltap>-vsolm - lv_menge.

    " the source gives the planned quantity
    IF is_interim( <ls_ltap>-vltyp ) = abap_false.
      LOOP AT cs_wm-t_lqua ASSIGNING FIELD-SYMBOL(<ls_lqua>) WHERE lqnum = <ls_ltap>-vlqnr.
        <ls_lqua>-gesme = <ls_lqua>-gesme - <ls_ltap>-vsolm.
        <ls_lqua>-ausme = <ls_lqua>-ausme - <ls_ltap>-vsolm.
        <ls_lqua>-verme = <ls_lqua>-gesme - <ls_lqua>-ausme.
        <ls_lqua>-adatu = ls_now-date.
        <ls_lqua>-azeit = ls_now-time.
        lv_wdatu = <ls_lqua>-wdatu.
      ENDLOOP.
      IF sy-subrc <> 0.
        zabaputil_cl_util_util_context=>bapi_msg_add_text(
          EXPORTING iv_text    = |The stock of item { lv_tapos } of transfer order { lv_tanum } is not on bin { <ls_ltap>-vlpla } any more|
          CHANGING  ct_bapiret = ct_bapiret ).
        RETURN.
      ENDIF.
      DELETE cs_wm-t_lqua WHERE gesme <= 0 AND ausme <= 0 AND lqnum = <ls_ltap>-vlqnr.
    ENDIF.

    " what arrived lies on the destination - the goods issue area keeps nothing, the
    " goods left the warehouse with the posting in inventory management
    " a posting change puts the stock back in the category it changes to
    DATA(ls_put) = <ls_ltap>.
    DATA(ls_ltak) = order_get( is_wm    = cs_wm
                               iv_tanum = <ls_ltap>-tanum ).
    posting_change( EXPORTING iv_bwlvs     = ls_ltak-bwlvs
                    IMPORTING ev_is_change = DATA(lv_is_change)
                              ev_to        = DATA(lv_bestq_to) ).
    IF lv_is_change = abap_true.
      ls_put-bestq = lv_bestq_to.
    ENDIF.
    IF lv_menge > 0 AND <ls_ltap>-nltyp <> '911'.
      quant_put( EXPORTING is_ltap  = ls_put
                           iv_lgtyp = <ls_ltap>-nltyp
                           iv_lgpla = lv_nlpla
                           iv_menge = lv_menge
                           iv_lenum = COND #( WHEN <ls_ltap>-nltyp = '001' THEN <ls_ltap>-nlenr )
                           iv_wdatu = lv_wdatu
                 CHANGING  cs_wm    = cs_wm ).
    ENDIF.
    " what is missing is a difference on 999
    IF lv_diff > 0.
      quant_put( EXPORTING is_ltap  = <ls_ltap>
                           iv_lgtyp = '999'
                           iv_lgpla = lv_tanum
                           iv_menge = lv_diff
                           iv_wdatu = lv_wdatu
                 CHANGING  cs_wm    = cs_wm ).
    ENDIF.

    <ls_ltap>-pquit = abap_true.
    <ls_ltap>-nlpla = lv_nlpla.
    <ls_ltap>-vistm = <ls_ltap>-vsolm.
    <ls_ltap>-vista = <ls_ltap>-vsolm.
    <ls_ltap>-nistm = lv_menge.
    <ls_ltap>-nista = lv_menge.
    <ls_ltap>-ndifm = lv_diff.
    <ls_ltap>-ndifa = lv_diff.
    <ls_ltap>-kzdif = xsdbool( lv_diff > 0 ).
    <ls_ltap>-qdatu = ls_now-date.
    <ls_ltap>-qzeit = ls_now-time.
    <ls_ltap>-qname = zabaputil_cl_util_util_context=>context_get_user_tech( ).
    IF <ls_ltap>-vbeln IS NOT INITIAL AND lv_menge > 0.
      delivery_pick( is_ltap  = <ls_ltap>
                     iv_menge = lv_menge ).
    ENDIF.

    " the order is confirmed with its last item
    LOOP AT cs_wm-t_ltak ASSIGNING FIELD-SYMBOL(<ls_ltak>) WHERE tanum = <ls_ltap>-tanum.
      <ls_ltak>-kquit = abap_true.
      LOOP AT cs_wm-t_ltap TRANSPORTING NO FIELDS WHERE tanum = <ls_ltak>-tanum AND pquit IS INITIAL.
        <ls_ltak>-kquit = abap_false.
        EXIT.
      ENDLOOP.
      IF <ls_ltak>-kquit = abap_true.
        <ls_ltak>-qdatu = ls_now-date.
      ENDIF.
    ENDLOOP.

    refresh( CHANGING cs_wm = cs_wm ).

  ENDMETHOD.

  METHOD order_save.

    INSERT is_ltak INTO TABLE cs_wm-t_ltak.
    IF iv_squit = abap_true.
      LOOP AT cs_wm-t_ltap INTO DATA(ls_ltap) WHERE tanum = is_ltak-tanum AND pquit IS INITIAL.
        item_confirm( EXPORTING iv_tanum   = ls_ltap-tanum
                                iv_tapos   = ls_ltap-tapos
                                iv_full    = abap_true
                      CHANGING  cs_wm      = cs_wm
                                ct_bapiret = ct_bapiret ).
      ENDLOOP.
    ENDIF.
    zabaputil_cl_util_util_context=>bapi_msg_add_text(
      EXPORTING iv_text    = |Transfer order { zabaputil_cl_bus_mock=>plain( is_ltak-tanum ) } created|
                iv_type    = 'S'
      CHANGING  ct_bapiret = ct_bapiret ).

  ENDMETHOD.

  METHOD refresh.

    LOOP AT cs_wm-t_lagp ASSIGNING FIELD-SYMBOL(<ls_lagp>).
      CLEAR: <ls_lagp>-anzqu, <ls_lagp>-anzle.
      LOOP AT cs_wm-t_lqua INTO DATA(ls_lqua) WHERE lgtyp = <ls_lagp>-lgtyp AND lgpla = <ls_lagp>-lgpla.
        <ls_lagp>-anzqu = <ls_lagp>-anzqu + 1.
      ENDLOOP.
      LOOP AT cs_wm-t_lein INTO DATA(ls_lein) WHERE lgtyp = <ls_lagp>-lgtyp AND lgpla = <ls_lagp>-lgpla.
        <ls_lagp>-anzle = <ls_lagp>-anzle + 1.
      ENDLOOP.
      <ls_lagp>-kzler = xsdbool( <ls_lagp>-anzqu = 0 ).
    ENDLOOP.

    " a storage unit is where its quants are; one without quants is gone
    LOOP AT cs_wm-t_lein ASSIGNING FIELD-SYMBOL(<ls_lein>).
      CLEAR <ls_lein>-anzqu.
      LOOP AT cs_wm-t_lqua INTO ls_lqua WHERE lenum = <ls_lein>-lenum.
        <ls_lein>-anzqu = <ls_lein>-anzqu + 1.
        <ls_lein>-lgtyp = ls_lqua-lgtyp.
        <ls_lein>-lgpla = ls_lqua-lgpla.
      ENDLOOP.
    ENDLOOP.
    DELETE cs_wm-t_lein WHERE anzqu = 0.

    " the bins once more: the storage units have moved
    LOOP AT cs_wm-t_lagp ASSIGNING <ls_lagp>.
      CLEAR <ls_lagp>-anzle.
      LOOP AT cs_wm-t_lein INTO ls_lein WHERE lgtyp = <ls_lagp>-lgtyp AND lgpla = <ls_lagp>-lgpla.
        <ls_lagp>-anzle = <ls_lagp>-anzle + 1.
      ENDLOOP.
    ENDLOOP.

  ENDMETHOD.

  METHOD material_unit.

    CLEAR: ev_matnr, ev_xchpf.
    DATA(lv_matnr) = zabaputil_cl_bus_mock=>plain( iv_matnr ).
    DATA(ls_mm) = zabaputil_cl_bus_mock=>mm_get( ).
    LOOP AT ls_mm-t_mara INTO DATA(ls_mara).
      IF zabaputil_cl_bus_mock=>plain( ls_mara-matnr ) = lv_matnr.
        result   = ls_mara-meins.
        ev_matnr = ls_mara-matnr.
        ev_xchpf = ls_mara-xchpf.
        RETURN.
      ENDIF.
    ENDLOOP.

  ENDMETHOD.

  METHOD quant_put.

    DATA ls_lqua TYPE zabaputil_if_bus_wm_stock=>ty_s_lqua.

    DATA(ls_now) = zabaputil_cl_util_util_context=>time_get_utc_now( ).
    DATA(lv_lgpla) = to_upper( condense( CONV string( iv_lgpla ) ) ).

    LOOP AT cs_wm-t_lqua ASSIGNING FIELD-SYMBOL(<ls_lqua>)
         WHERE lgtyp = iv_lgtyp AND lgpla = lv_lgpla AND charg = is_ltap-charg AND bestq = is_ltap-bestq AND lenum = iv_lenum.
      IF zabaputil_cl_bus_mock=>plain( <ls_lqua>-matnr ) = zabaputil_cl_bus_mock=>plain( is_ltap-matnr ).
        <ls_lqua>-gesme = <ls_lqua>-gesme + iv_menge.
        <ls_lqua>-verme = <ls_lqua>-gesme - <ls_lqua>-ausme.
        <ls_lqua>-edatu = ls_now-date.
        <ls_lqua>-ezeit = ls_now-time.
        RETURN.
      ENDIF.
    ENDLOOP.

    cs_wm-last_lqnum = cs_wm-last_lqnum + 1.
    ls_lqua-lgnum = zabaputil_cl_bus_mock=>c_wm_lgnum.
    ls_lqua-lqnum = cs_wm-last_lqnum.
    ls_lqua-matnr = is_ltap-matnr.
    ls_lqua-werks = is_ltap-werks.
    ls_lqua-lgort = is_ltap-lgort.
    ls_lqua-charg = is_ltap-charg.
    ls_lqua-bestq = is_ltap-bestq.
    ls_lqua-lgtyp = iv_lgtyp.
    ls_lqua-lgpla = lv_lgpla.
    ls_lqua-meins = is_ltap-meins.
    ls_lqua-gesme = iv_menge.
    ls_lqua-verme = iv_menge.
    ls_lqua-lenum = iv_lenum.
    ls_lqua-letyp = COND #( WHEN iv_lenum IS NOT INITIAL THEN 'E1' ).
    ls_lqua-wdatu = COND #( WHEN iv_wdatu IS NOT INITIAL THEN iv_wdatu ELSE ls_now-date ).
    ls_lqua-edatu = ls_now-date.
    ls_lqua-ezeit = ls_now-time.
    ls_lqua-btanr = is_ltap-tanum.
    ls_lqua-btaps = is_ltap-tapos.
    ls_lqua-vbeln = is_ltap-vbeln.
    ls_lqua-posnr = is_ltap-posnr.
    INSERT ls_lqua INTO TABLE cs_wm-t_lqua.

    " a new storage unit on the high rack
    IF iv_lenum IS NOT INITIAL AND NOT line_exists( cs_wm-t_lein[ lenum = iv_lenum ] ).
      INSERT VALUE #( lenum = iv_lenum
                      lgnum = zabaputil_cl_bus_mock=>c_wm_lgnum
                      letyp = 'E1'
                      lgtyp = iv_lgtyp
                      lgpla = lv_lgpla
                      bdatu = ls_now-date
                      bzeit = ls_now-time
                      btanr = is_ltap-tanum
                      btaps = is_ltap-tapos
                      gewei = 'KG' ) INTO TABLE cs_wm-t_lein.
    ENDIF.

  ENDMETHOD.

  METHOD delivery_pick.

    DATA(ls_sd) = zabaputil_cl_bus_mock=>sd_get( ).
    DATA(lv_today) = zabaputil_cl_util_util_context=>time_get_utc_now( )-date.

    LOOP AT ls_sd-t_vbfa ASSIGNING FIELD-SYMBOL(<ls_vbfa>)
         WHERE vbelv = is_ltap-vbeln AND posnv = is_ltap-posnr AND vbtyp_n = 'Q'.
      <ls_vbfa>-rfmng = <ls_vbfa>-rfmng + iv_menge.
      EXIT.
    ENDLOOP.
    IF sy-subrc <> 0.
      INSERT VALUE #( vbelv = is_ltap-vbeln posnv = is_ltap-posnr vbeln = is_ltap-vbeln posnn = is_ltap-posnr
                      vbtyp_n = 'Q' vbtyp_v = 'J' rfmng = iv_menge meins = is_ltap-meins matnr = is_ltap-matnr
                      erdat = lv_today ) INTO TABLE ls_sd-t_vbfa.
    ENDIF.
    zabaputil_cl_bus_mock=>sd_set( is_sd     = ls_sd
                                   iv_commit = abap_true ).

  ENDMETHOD.

  METHOD warehouse_check.

    result = xsdbool( zabaputil_cl_bus_mock=>plain( iv_lgnum ) = zabaputil_cl_bus_mock=>plain( zabaputil_cl_bus_mock=>c_wm_lgnum ) ).
    IF result = abap_false.
      zabaputil_cl_util_util_context=>bapi_msg_add_text( EXPORTING iv_text    = |Warehouse { to_upper( iv_lgnum ) } does not exist|
                                                         CHANGING  ct_bapiret = ct_bapiret ).
    ENDIF.

  ENDMETHOD.

  METHOD posting_change.

    CLEAR: ev_is_change, ev_from, ev_to.
    CASE condense( CONV string( iv_bwlvs ) ).
      WHEN `321`.
        ev_from = 'Q'.
      WHEN `322`.
        ev_to = 'Q'.
      WHEN `343`.
        ev_from = 'S'.
      WHEN `344`.
        ev_to = 'S'.
      WHEN OTHERS.
        RETURN.
    ENDCASE.
    ev_is_change = abap_true.

  ENDMETHOD.

  METHOD order_get.

    DATA(lv_tanum) = zabaputil_cl_bus_mock=>plain( iv_tanum ).
    LOOP AT is_wm-t_ltak INTO DATA(ls_ltak).
      IF zabaputil_cl_bus_mock=>plain( ls_ltak-tanum ) = lv_tanum.
        result = ls_ltak.
        RETURN.
      ENDIF.
    ENDLOOP.

  ENDMETHOD.

ENDCLASS.
