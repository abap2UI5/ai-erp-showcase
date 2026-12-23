"! Outbound deliveries. The write methods reset the delivery, HU and serial
"! number buffers before they post only with iv_commit = abap_true: with
"! abap_false the caller owns the LUW, and the buffers hold what its earlier
"! calls posted.
INTERFACE zabaputil_if_bus_sd_dlv
  PUBLIC.

    TYPES:
      "! The number of a delivery (VBELN_VL)
      BEGIN OF ty_s_vbeln,
        vbeln TYPE c LENGTH 10,
      END OF ty_s_vbeln.
    "! Numbers of deliveries
    TYPES ty_t_vbeln TYPE STANDARD TABLE OF ty_s_vbeln WITH EMPTY KEY.

    TYPES:
      "! A delivery item created for a sales order item: fields of BAPIDLVITEMCREATED
      BEGIN OF ty_s_created_item,
        ref_doc        TYPE c LENGTH 10,
        ref_item       TYPE n LENGTH 6,
        deliv_numb     TYPE c LENGTH 10,
        deliv_item     TYPE n LENGTH 6,
        material       TYPE c LENGTH 18,
        dlv_qty        TYPE p LENGTH 13 DECIMALS 3,
        sales_unit     TYPE c LENGTH 3,
        sales_unit_iso TYPE c LENGTH 3,
        material_long  TYPE c LENGTH 40,
      END OF ty_s_created_item.
    "! Delivery items created for sales order items
    TYPES ty_t_created_item TYPE STANDARD TABLE OF ty_s_created_item WITH EMPTY KEY.

    TYPES:
      "! The header of a delivery: fields of LIKP (the status fields WBSTK ... are in LIKP on ERP only)
      BEGIN OF ty_s_likp,
        vbeln     TYPE c LENGTH 10,
        ernam     TYPE c LENGTH 12,
        erzet     TYPE t,
        erdat     TYPE d,
        vstel     TYPE c LENGTH 4,
        vkorg     TYPE c LENGTH 4,
        lfart     TYPE c LENGTH 4,
        autlf     TYPE c LENGTH 1,
        kzazu     TYPE c LENGTH 1,
        wadat     TYPE d,
        lddat     TYPE d,
        tddat     TYPE d,
        lfdat     TYPE d,
        kodat     TYPE d,
        ablad     TYPE c LENGTH 25,
        inco1     TYPE c LENGTH 3,
        inco2     TYPE c LENGTH 28,
        route     TYPE c LENGTH 6,
        faksk     TYPE c LENGTH 2,
        lifsk     TYPE c LENGTH 2,
        vbtyp     TYPE c LENGTH 4,
        lprio     TYPE n LENGTH 2,
        vsbed     TYPE c LENGTH 2,
        kunnr     TYPE c LENGTH 10,
        kunag     TYPE c LENGTH 10,
        kdgrp     TYPE c LENGTH 2,
        btgew     TYPE p LENGTH 13 DECIMALS 3,
        ntgew     TYPE p LENGTH 13 DECIMALS 3,
        gewei     TYPE c LENGTH 3,
        volum     TYPE p LENGTH 13 DECIMALS 3,
        voleh     TYPE c LENGTH 3,
        anzpk     TYPE n LENGTH 5,
        berot     TYPE c LENGTH 20,
        lstel     TYPE c LENGTH 2,
        tragr     TYPE c LENGTH 4,
        waerk     TYPE c LENGTH 5,
        vkbur     TYPE c LENGTH 4,
        aenam     TYPE c LENGTH 12,
        aedat     TYPE d,
        lgnum     TYPE c LENGTH 3,
        bolnr     TYPE c LENGTH 35,
        lifnr     TYPE c LENGTH 10,
        traty     TYPE c LENGTH 4,
        traid     TYPE c LENGTH 20,
        xblnr     TYPE c LENGTH 25,
        bldat     TYPE d,
        wadat_ist TYPE d,
        werks     TYPE c LENGTH 4,
        lifex     TYPE c LENGTH 35,
        wbstk     TYPE c LENGTH 1,
        kostk     TYPE c LENGTH 1,
        lvstk     TYPE c LENGTH 1,
        gbstk     TYPE c LENGTH 1,
        pkstk     TYPE c LENGTH 1,
        fkstk     TYPE c LENGTH 1,
        trsta     TYPE c LENGTH 1,
      END OF ty_s_likp.
    "! Headers of deliveries
    TYPES ty_t_likp TYPE STANDARD TABLE OF ty_s_likp WITH EMPTY KEY.

    TYPES:
      "! An item of a delivery: fields of LIPS (the status fields WBSTA ... are in LIPS on ERP only)
      BEGIN OF ty_s_lips,
        vbeln  TYPE c LENGTH 10,
        posnr  TYPE n LENGTH 6,
        pstyv  TYPE c LENGTH 4,
        ernam  TYPE c LENGTH 12,
        erzet  TYPE t,
        erdat  TYPE d,
        matnr  TYPE c LENGTH 40,
        matwa  TYPE c LENGTH 40,
        matkl  TYPE c LENGTH 9,
        werks  TYPE c LENGTH 4,
        lgort  TYPE c LENGTH 4,
        charg  TYPE c LENGTH 10,
        lichn  TYPE c LENGTH 15,
        kdmat  TYPE c LENGTH 35,
        prodh  TYPE c LENGTH 18,
        lfimg  TYPE p LENGTH 13 DECIMALS 3,
        meins  TYPE c LENGTH 3,
        vrkme  TYPE c LENGTH 3,
        umvkz  TYPE p LENGTH 5 DECIMALS 0,
        umvkn  TYPE p LENGTH 5 DECIMALS 0,
        ntgew  TYPE p LENGTH 13 DECIMALS 3,
        brgew  TYPE p LENGTH 13 DECIMALS 3,
        gewei  TYPE c LENGTH 3,
        volum  TYPE p LENGTH 13 DECIMALS 3,
        voleh  TYPE c LENGTH 3,
        lgmng  TYPE p LENGTH 13 DECIMALS 3,
        arktx  TYPE c LENGTH 40,
        vgbel  TYPE c LENGTH 10,
        vgpos  TYPE n LENGTH 6,
        vgtyp  TYPE c LENGTH 4,
        uecha  TYPE n LENGTH 6,
        uepos  TYPE n LENGTH 6,
        bwart  TYPE c LENGTH 3,
        bwtar  TYPE c LENGTH 10,
        lgnum  TYPE c LENGTH 3,
        lgtyp  TYPE c LENGTH 3,
        lgpla  TYPE c LENGTH 10,
        sobkz  TYPE c LENGTH 1,
        serail TYPE c LENGTH 4,
        komkz  TYPE c LENGTH 1,
        posar  TYPE c LENGTH 1,
        xchpf  TYPE c LENGTH 1,
        vtweg  TYPE c LENGTH 2,
        spart  TYPE c LENGTH 2,
        mtart  TYPE c LENGTH 4,
        ean11  TYPE c LENGTH 18,
        aedat  TYPE d,
        vfdat  TYPE d,
        mbdat  TYPE d,
        insmk  TYPE c LENGTH 1,
        aufnr  TYPE c LENGTH 12,
        ladgr  TYPE c LENGTH 4,
        tragr  TYPE c LENGTH 4,
        shkzg  TYPE c LENGTH 1,
        wbsta  TYPE c LENGTH 1,
        kosta  TYPE c LENGTH 1,
        lvsta  TYPE c LENGTH 1,
        gbsta  TYPE c LENGTH 1,
        pksta  TYPE c LENGTH 1,
        fksta  TYPE c LENGTH 1,
      END OF ty_s_lips.
    "! Items of deliveries
    TYPES ty_t_lips TYPE STANDARD TABLE OF ty_s_lips WITH EMPTY KEY.

    TYPES:
      "! An item of a delivery not completely issued yet: fields of LIPS and the planned goods issue of LIKP
      BEGIN OF ty_s_open_item,
        vbeln TYPE c LENGTH 10,
        posnr TYPE n LENGTH 6,
        matnr TYPE c LENGTH 40,
        wadat TYPE d,
        volum TYPE p LENGTH 13 DECIMALS 3,
        voleh TYPE c LENGTH 3,
      END OF ty_s_open_item.
    "! Items of deliveries not completely issued yet
    TYPES ty_t_open_item TYPE STANDARD TABLE OF ty_s_open_item WITH EMPTY KEY.

    TYPES:
      "! A row of the sales document flow: fields of VBFA
      BEGIN OF ty_s_vbfa,
        vbelv   TYPE c LENGTH 10,
        posnv   TYPE n LENGTH 6,
        vbeln   TYPE c LENGTH 10,
        posnn   TYPE n LENGTH 6,
        vbtyp_n TYPE c LENGTH 4,
        rfmng   TYPE p LENGTH 13 DECIMALS 3,
        meins   TYPE c LENGTH 3,
        rfwrt   TYPE p LENGTH 13 DECIMALS 2,
        waers   TYPE c LENGTH 5,
        vbtyp_v TYPE c LENGTH 4,
        plmin   TYPE c LENGTH 1,
        taqui   TYPE c LENGTH 1,
        erdat   TYPE d,
        erzet   TYPE t,
        matnr   TYPE c LENGTH 40,
        bwart   TYPE c LENGTH 3,
        bdart   TYPE c LENGTH 2,
        plart   TYPE c LENGTH 1,
        stufe   TYPE n LENGTH 2,
        lgnum   TYPE c LENGTH 3,
        aedat   TYPE d,
        fktyp   TYPE c LENGTH 1,
        brgew   TYPE p LENGTH 13 DECIMALS 3,
        gewei   TYPE c LENGTH 3,
        volum   TYPE p LENGTH 13 DECIMALS 3,
        voleh   TYPE c LENGTH 3,
        vrkme   TYPE c LENGTH 3,
        sobkz   TYPE c LENGTH 1,
        sonum   TYPE c LENGTH 16,
        ntgew   TYPE p LENGTH 13 DECIMALS 3,
        wbsta   TYPE c LENGTH 1,
        mjahr   TYPE n LENGTH 4,
      END OF ty_s_vbfa.
    "! Rows of the sales document flow
    TYPES ty_t_vbfa TYPE STANDARD TABLE OF ty_s_vbfa WITH EMPTY KEY.

    TYPES:
      "! The goods issue status of a delivery: LIKP-WBSTK, else derived from the document flow
      BEGIN OF ty_s_gi_status,
        vbeln TYPE c LENGTH 10,
        "! A not issued, C issued
        wbstk TYPE c LENGTH 1,
      END OF ty_s_gi_status.
    "! Goods issue status of deliveries
    TYPES ty_t_gi_status TYPE STANDARD TABLE OF ty_s_gi_status WITH EMPTY KEY.

    "! a weight, as LIKP-BTGEW
    TYPES ty_weight TYPE p LENGTH 13 DECIMALS 3.

    TYPES:
      "! The weight of a delivery item from the material master: fields of LIPS and the gross
      "! weight of one sales unit (MARM-BRGEW), all weights in the unit asked for
      BEGIN OF ty_s_item_weight,
        vbeln       TYPE c LENGTH 10,
        posnr       TYPE n LENGTH 6,
        matnr       TYPE c LENGTH 40,
        lfimg       TYPE p LENGTH 13 DECIMALS 3,
        vrkme       TYPE c LENGTH 3,
        "! the gross weight of one sales unit
        brgew_unit  TYPE p LENGTH 13 DECIMALS 3,
        "! the gross weight of the item: LFIMG times BRGEW_UNIT
        brgew       TYPE p LENGTH 13 DECIMALS 3,
        gewei       TYPE c LENGTH 3,
        "! abap_false: the material master has no weight for the sales unit - the weights are zero
        known       TYPE abap_bool,
      END OF ty_s_item_weight.
    "! Weights of delivery items
    TYPES ty_t_item_weight TYPE STANDARD TABLE OF ty_s_item_weight WITH EMPTY KEY.

    TYPES:
      "! A handling unit of a delivery with the weight of its packaging: fields of VEKP, the
      "! tare in the unit asked for
      BEGIN OF ty_s_hu_weight,
        venum TYPE n LENGTH 10,
        exidv TYPE c LENGTH 20,
        vhilm TYPE c LENGTH 40,
        tarag TYPE p LENGTH 13 DECIMALS 3,
        gewei TYPE c LENGTH 3,
      END OF ty_s_hu_weight.
    "! Handling units of a delivery with their tare
    TYPES ty_t_hu_weight TYPE STANDARD TABLE OF ty_s_hu_weight WITH EMPTY KEY.

    TYPES:
      "! The header of a delivery as BAPI_DELIVERY_GETLIST returns it: fields of BAPIDLVHDR
      BEGIN OF ty_s_dlvhdr,
        vbeln     TYPE c LENGTH 10,
        ernam     TYPE c LENGTH 12,
        erzet     TYPE t,
        erdat     TYPE d,
        vstel     TYPE c LENGTH 4,
        vkorg     TYPE c LENGTH 4,
        lfart     TYPE c LENGTH 4,
        autlf     TYPE c LENGTH 1,
        kzazu     TYPE c LENGTH 1,
        wadat     TYPE d,
        lddat     TYPE d,
        tddat     TYPE d,
        lfdat     TYPE d,
        kodat     TYPE d,
        ablad     TYPE c LENGTH 25,
        inco1     TYPE c LENGTH 3,
        inco2     TYPE c LENGTH 28,
        route     TYPE c LENGTH 6,
        faksk     TYPE c LENGTH 2,
        lifsk     TYPE c LENGTH 2,
        vbtyp     TYPE c LENGTH 4,
        lprio     TYPE n LENGTH 2,
        vsbed     TYPE c LENGTH 2,
        kunnr     TYPE c LENGTH 10,
        kunag     TYPE c LENGTH 10,
        kdgrp     TYPE c LENGTH 2,
        btgew     TYPE p LENGTH 13 DECIMALS 3,
        ntgew     TYPE p LENGTH 13 DECIMALS 3,
        gewei     TYPE c LENGTH 3,
        volum     TYPE p LENGTH 13 DECIMALS 3,
        voleh     TYPE c LENGTH 3,
        anzpk     TYPE n LENGTH 5,
        berot     TYPE c LENGTH 20,
        lstel     TYPE c LENGTH 2,
        tragr     TYPE c LENGTH 4,
        waerk     TYPE c LENGTH 5,
        vkbur     TYPE c LENGTH 4,
        aenam     TYPE c LENGTH 12,
        aedat     TYPE d,
        lgnum     TYPE c LENGTH 3,
        bolnr     TYPE c LENGTH 35,
        lifnr     TYPE c LENGTH 10,
        traty     TYPE c LENGTH 4,
        traid     TYPE c LENGTH 20,
        xblnr     TYPE c LENGTH 25,
        bldat     TYPE d,
        wadat_ist TYPE d,
        werks     TYPE c LENGTH 4,
        lifex     TYPE c LENGTH 35,
      END OF ty_s_dlvhdr.
    "! Headers of deliveries (BAPIDLVHDR)
    TYPES ty_t_dlvhdr TYPE STANDARD TABLE OF ty_s_dlvhdr WITH EMPTY KEY.

    TYPES:
      "! An item of a delivery as BAPI_DELIVERY_GETLIST returns it: fields of BAPIDLVITEM
      BEGIN OF ty_s_dlvitem,
        vbeln  TYPE c LENGTH 10,
        posnr  TYPE n LENGTH 6,
        pstyv  TYPE c LENGTH 4,
        ernam  TYPE c LENGTH 12,
        erzet  TYPE t,
        erdat  TYPE d,
        matnr  TYPE c LENGTH 40,
        matwa  TYPE c LENGTH 40,
        matkl  TYPE c LENGTH 9,
        werks  TYPE c LENGTH 4,
        lgort  TYPE c LENGTH 4,
        charg  TYPE c LENGTH 10,
        lichn  TYPE c LENGTH 15,
        kdmat  TYPE c LENGTH 35,
        prodh  TYPE c LENGTH 18,
        lfimg  TYPE p LENGTH 13 DECIMALS 3,
        meins  TYPE c LENGTH 3,
        vrkme  TYPE c LENGTH 3,
        umvkz  TYPE p LENGTH 5 DECIMALS 0,
        umvkn  TYPE p LENGTH 5 DECIMALS 0,
        ntgew  TYPE p LENGTH 13 DECIMALS 3,
        brgew  TYPE p LENGTH 13 DECIMALS 3,
        gewei  TYPE c LENGTH 3,
        volum  TYPE p LENGTH 13 DECIMALS 3,
        voleh  TYPE c LENGTH 3,
        lgmng  TYPE p LENGTH 13 DECIMALS 3,
        arktx  TYPE c LENGTH 40,
        vgbel  TYPE c LENGTH 10,
        vgpos  TYPE n LENGTH 6,
        vgtyp  TYPE c LENGTH 4,
        uecha  TYPE n LENGTH 6,
        uepos  TYPE n LENGTH 6,
        bwart  TYPE c LENGTH 3,
        bwtar  TYPE c LENGTH 10,
        lgnum  TYPE c LENGTH 3,
        lgtyp  TYPE c LENGTH 3,
        lgpla  TYPE c LENGTH 10,
        sobkz  TYPE c LENGTH 1,
        serail TYPE c LENGTH 4,
        komkz  TYPE c LENGTH 1,
        posar  TYPE c LENGTH 1,
        xchpf  TYPE c LENGTH 1,
        vtweg  TYPE c LENGTH 2,
        spart  TYPE c LENGTH 2,
        mtart  TYPE c LENGTH 4,
        ean11  TYPE c LENGTH 18,
        aedat  TYPE d,
        vfdat  TYPE d,
        mbdat  TYPE d,
        insmk  TYPE c LENGTH 1,
        aufnr  TYPE c LENGTH 12,
        ladgr  TYPE c LENGTH 4,
        tragr  TYPE c LENGTH 4,
        shkzg  TYPE c LENGTH 1,
      END OF ty_s_dlvitem.
    "! Items of deliveries (BAPIDLVITEM)
    TYPES ty_t_dlvitem TYPE STANDARD TABLE OF ty_s_dlvitem WITH EMPTY KEY.

    TYPES:
      "! The status of a delivery header: fields of BAPIDLVHDRSTS
      BEGIN OF ty_s_dlvhdrsts,
        vbeln TYPE c LENGTH 10,
        rfstk TYPE c LENGTH 1,
        rfgsk TYPE c LENGTH 1,
        bestk TYPE c LENGTH 1,
        lfstk TYPE c LENGTH 1,
        lfgsk TYPE c LENGTH 1,
        wbstk TYPE c LENGTH 1,
        fkstk TYPE c LENGTH 1,
        fksak TYPE c LENGTH 1,
        buchk TYPE c LENGTH 1,
        abstk TYPE c LENGTH 1,
        gbstk TYPE c LENGTH 1,
        kostk TYPE c LENGTH 1,
        lvstk TYPE c LENGTH 1,
        uvals TYPE c LENGTH 1,
        uvvls TYPE c LENGTH 1,
        uvfas TYPE c LENGTH 1,
        uvall TYPE c LENGTH 1,
        uvvlk TYPE c LENGTH 1,
        uvfak TYPE c LENGTH 1,
        uvprs TYPE c LENGTH 1,
        vbtyp TYPE c LENGTH 4,
        aedat TYPE d,
        fkivk TYPE c LENGTH 1,
        cmgst TYPE c LENGTH 1,
        trsta TYPE c LENGTH 1,
        koquk TYPE c LENGTH 1,
        pkstk TYPE c LENGTH 1,
        pdstk TYPE c LENGTH 1,
      END OF ty_s_dlvhdrsts.
    "! Status of delivery headers (BAPIDLVHDRSTS)
    TYPES ty_t_dlvhdrsts TYPE STANDARD TABLE OF ty_s_dlvhdrsts WITH EMPTY KEY.

    TYPES:
      "! The status of a delivery item: fields of BAPIDLVITEMSTS
      BEGIN OF ty_s_dlvitemsts,
        vbeln TYPE c LENGTH 10,
        posnr TYPE n LENGTH 6,
        rfsta TYPE c LENGTH 1,
        rfgsa TYPE c LENGTH 1,
        besta TYPE c LENGTH 1,
        lfsta TYPE c LENGTH 1,
        lfgsa TYPE c LENGTH 1,
        wbsta TYPE c LENGTH 1,
        fksta TYPE c LENGTH 1,
        fksaa TYPE c LENGTH 1,
        absta TYPE c LENGTH 1,
        gbsta TYPE c LENGTH 1,
        kosta TYPE c LENGTH 1,
        lvsta TYPE c LENGTH 1,
        uvall TYPE c LENGTH 1,
        uvvlk TYPE c LENGTH 1,
        uvfak TYPE c LENGTH 1,
        uvprs TYPE c LENGTH 1,
        fkivp TYPE c LENGTH 1,
        pksta TYPE c LENGTH 1,
        koqua TYPE c LENGTH 1,
        pdsta TYPE c LENGTH 1,
      END OF ty_s_dlvitemsts.
    "! Status of delivery items (BAPIDLVITEMSTS)
    TYPES ty_t_dlvitemsts TYPE STANDARD TABLE OF ty_s_dlvitemsts WITH EMPTY KEY.

    TYPES:
      "! A partner of a delivery: fields of BAPIDLVPARTNERS
      BEGIN OF ty_s_dlvpartner,
        vbeln TYPE c LENGTH 10,
        posnr TYPE n LENGTH 6,
        parvw TYPE c LENGTH 2,
        kunnr TYPE c LENGTH 10,
        lifnr TYPE c LENGTH 10,
        pernr TYPE n LENGTH 8,
        parnr TYPE n LENGTH 10,
        adrnr TYPE c LENGTH 10,
        ablad TYPE c LENGTH 25,
        land1 TYPE c LENGTH 3,
        adrda TYPE c LENGTH 1,
        xcpdk TYPE c LENGTH 1,
      END OF ty_s_dlvpartner.
    "! Partners of deliveries (BAPIDLVPARTNERS)
    TYPES ty_t_dlvpartner TYPE STANDARD TABLE OF ty_s_dlvpartner WITH EMPTY KEY.

    TYPES:
      "! A row of the document flow of a delivery: fields of BAPIDOCFLOW
      BEGIN OF ty_s_docflow,
        vbelv   TYPE c LENGTH 10,
        posnv   TYPE n LENGTH 6,
        vbeln   TYPE c LENGTH 10,
        posnn   TYPE n LENGTH 6,
        vbtyp_n TYPE c LENGTH 4,
        rfmng   TYPE p LENGTH 13 DECIMALS 3,
        meins   TYPE c LENGTH 3,
        rfwrt   TYPE p LENGTH 13 DECIMALS 2,
        waers   TYPE c LENGTH 5,
        vbtyp_v TYPE c LENGTH 4,
        plmin   TYPE c LENGTH 1,
        taqui   TYPE c LENGTH 1,
        erdat   TYPE d,
        erzet   TYPE t,
        matnr   TYPE c LENGTH 40,
        bwart   TYPE c LENGTH 3,
        bdart   TYPE c LENGTH 2,
        plart   TYPE c LENGTH 1,
        stufe   TYPE n LENGTH 2,
        lgnum   TYPE c LENGTH 3,
        aedat   TYPE d,
        fktyp   TYPE c LENGTH 1,
        brgew   TYPE p LENGTH 13 DECIMALS 3,
        gewei   TYPE c LENGTH 3,
        volum   TYPE p LENGTH 13 DECIMALS 3,
        voleh   TYPE c LENGTH 3,
        vrkme   TYPE c LENGTH 3,
        sobkz   TYPE c LENGTH 1,
        sonum   TYPE c LENGTH 16,
        ntgew   TYPE p LENGTH 13 DECIMALS 3,
        wbsta   TYPE c LENGTH 1,
        mjahr   TYPE n LENGTH 4,
      END OF ty_s_docflow.
    "! Rows of the document flow of deliveries (BAPIDOCFLOW)
    TYPES ty_t_docflow TYPE STANDARD TABLE OF ty_s_docflow WITH EMPTY KEY.

    TYPES:
      "! The header of a handling unit of a delivery: fields of BAPIDLVHANDLINGUNITHDR
      BEGIN OF ty_s_dlvhu,
        venum    TYPE c LENGTH 10,
        exidv    TYPE c LENGTH 20,
        exida    TYPE c LENGTH 1,
        vstel    TYPE c LENGTH 4,
        lstel    TYPE c LENGTH 2,
        brgew    TYPE p LENGTH 13 DECIMALS 3,
        ntgew    TYPE p LENGTH 13 DECIMALS 3,
        magew    TYPE p LENGTH 13 DECIMALS 3,
        tarag    TYPE p LENGTH 13 DECIMALS 3,
        gewei    TYPE c LENGTH 3,
        btvol    TYPE p LENGTH 13 DECIMALS 3,
        ntvol    TYPE p LENGTH 13 DECIMALS 3,
        mavol    TYPE p LENGTH 13 DECIMALS 3,
        tavol    TYPE p LENGTH 13 DECIMALS 3,
        voleh    TYPE c LENGTH 3,
        ernam    TYPE c LENGTH 12,
        erdat    TYPE d,
        eruhr    TYPE t,
        aenam    TYPE c LENGTH 12,
        aedat    TYPE d,
        vhilm    TYPE c LENGTH 40,
        vhilm_ku TYPE c LENGTH 35,
        laeng    TYPE p LENGTH 13 DECIMALS 3,
        breit    TYPE p LENGTH 13 DECIMALS 3,
        hoehe    TYPE p LENGTH 13 DECIMALS 3,
        meabm    TYPE c LENGTH 3,
        inhalt   TYPE c LENGTH 40,
        vhart    TYPE c LENGTH 4,
        werks    TYPE c LENGTH 4,
        lgort    TYPE c LENGTH 4,
        lgnum    TYPE c LENGTH 3,
        vpobj    TYPE c LENGTH 2,
        vpobjkey TYPE c LENGTH 20,
        uevel    TYPE c LENGTH 10,
        status   TYPE c LENGTH 4,
        exidv2   TYPE c LENGTH 20,
      END OF ty_s_dlvhu.
    "! Headers of handling units of deliveries (BAPIDLVHANDLINGUNITHDR)
    TYPES ty_t_dlvhu TYPE STANDARD TABLE OF ty_s_dlvhu WITH EMPTY KEY.

    TYPES:
      "! A serial number of a delivery item: fields of BAPIDLVITMSERNO
      BEGIN OF ty_s_dlvserno,
        vbeln TYPE c LENGTH 10,
        posnr TYPE n LENGTH 6,
        sernr TYPE c LENGTH 18,
      END OF ty_s_dlvserno.
    "! Serial numbers of delivery items (BAPIDLVITMSERNO)
    TYPES ty_t_dlvserno TYPE STANDARD TABLE OF ty_s_dlvserno WITH EMPTY KEY.

    "! Creates outbound deliveries for sales order items (BAPI_OUTB_DELIVERY_CREATE_SLS).
    "! The BAPI splits the items into several deliveries where they differ in a split
    "! criterion (shipping point, ship-to party, route, ...): ev_vbeln is the first,
    "! et_vbeln has all of them, and iv_commit = abap_true commits all of them.
    "! @parameter iv_ship_point     | shipping point, initial: determined by the system
    "! @parameter iv_due_date       | selection date, default today
    "! @parameter it_item           | order items: REF_DOC, REF_ITEM, DLV_QTY, SALES_UNIT
    "!                                (rows with fields named like those of BAPIDLVREFTOSALESORDER)
    "! @parameter ev_vbeln          | the (first) delivery created
    "! @parameter et_vbeln          | every delivery created - from the BAPI's DELIVERIES
    "! @parameter et_created_items  | the BAPI's CREATED_ITEMS:
    "!                                which order item went into which delivery item -
    "!                                an order item missing from it was not delivered.
    "!                                Empty where the system's BAPI has no such table
    METHODS create_from_order
      IMPORTING
        iv_ship_point    TYPE clike OPTIONAL
        iv_due_date      TYPE d DEFAULT sy-datum
        it_item          TYPE STANDARD TABLE
        iv_commit        TYPE abap_bool DEFAULT abap_false
      EXPORTING
        ev_vbeln         TYPE string
        et_vbeln         TYPE ty_t_vbeln
        et_created_items TYPE ty_t_created_item
        ev_is_error      TYPE abap_bool
        et_bapiret       TYPE bapirettab.

    "! Reads header and items of a delivery
    "! @parameter es_likp | the header
    "! @parameter et_lips | the items
    METHODS read
      IMPORTING
        iv_vbeln    TYPE clike
      EXPORTING
        es_likp     TYPE ty_s_likp
        et_lips     TYPE ty_t_lips
        ev_is_error TYPE abap_bool
        et_bapiret  TYPE bapirettab.

    "! Changes the delivery quantity of an item (BAPI_OUTB_DELIVERY_CHANGE)
    "! @parameter iv_lfimg | the new quantity, in the sales unit of the item (LIPS-VRKME)
    "! @parameter iv_vrkme | the unit of iv_lfimg; a unit other than the sales unit of the
    "!                       item is an error, as the quantity is not converted - the base
    "!                       quantity is computed with the item's own conversion factors
    METHODS change_quantity
      IMPORTING
        iv_vbeln    TYPE clike
        iv_posnr    TYPE clike
        iv_lfimg    TYPE numeric
        iv_vrkme    TYPE clike
        iv_commit   TYPE abap_bool DEFAULT abap_false
      EXPORTING
        ev_is_error TYPE abap_bool
        et_bapiret  TYPE bapirettab.

    "! Posts the goods issue of a delivery (BAPI_OUTB_DELIVERY_CONFIRM_DEC)
    METHODS post_goods_issue
      IMPORTING
        iv_vbeln    TYPE clike
        iv_commit   TYPE abap_bool DEFAULT abap_false
      EXPORTING
        ev_is_error TYPE abap_bool
        et_bapiret  TYPE bapirettab.

    "! Reverses the goods issue of a delivery (WS_REVERSE_GOODS_ISSUE, as VL09)
    METHODS reverse_goods_issue
      IMPORTING
        iv_vbeln    TYPE clike
        iv_budat    TYPE d DEFAULT sy-datum
        iv_commit   TYPE abap_bool DEFAULT abap_false
      EXPORTING
        ev_is_error TYPE abap_bool
        et_bapiret  TYPE bapirettab.

    "! Deletes a delivery item (BAPI_OUTB_DELIVERY_CHANGE)
    METHODS delete_item
      IMPORTING
        iv_vbeln    TYPE clike
        iv_posnr    TYPE clike
        iv_commit   TYPE abap_bool DEFAULT abap_false
      EXPORTING
        ev_is_error TYPE abap_bool
        et_bapiret  TYPE bapirettab.

    "! Deletes a whole delivery (BAPI_OUTB_DELIVERY_CHANGE)
    METHODS delete
      IMPORTING
        iv_vbeln    TYPE clike
        iv_commit   TYPE abap_bool DEFAULT abap_false
      EXPORTING
        ev_is_error TYPE abap_bool
        et_bapiret  TYPE bapirettab.

    "! Reads the items of the deliveries whose planned goods issue (LIKP-WADAT)
    "! falls into a period and whose goods movement is not complete (WBSTK not
    "! C - in LIKP on ERP, in VBUK on ECC), for a plant and a warehouse
    "! number (LIPS-WERKS, LIPS-LGNUM), by planned goods issue and material
    "! @parameter et_items | the items with their planned goods issue and their volume
    METHODS read_open_items
      IMPORTING
        iv_werks    TYPE clike
        iv_lgnum    TYPE clike
        iv_date_from TYPE d
        iv_date_to   TYPE d
      EXPORTING
        et_items    TYPE ty_t_open_item
        ev_is_error TYPE abap_bool
        et_bapiret  TYPE bapirettab.

    "! Reads delivery headers (LIKP) by ranges - an empty range does not restrict its field
    "! @parameter it_selopt   | ranges for any other field of LIKP, by field name
    "! @parameter iv_max_rows | at most that many rows - 0: all, then a range is required
    "! @parameter et_likp | the headers
    METHODS read_list
      IMPORTING
        it_vbeln     TYPE STANDARD TABLE OPTIONAL
        it_lfart     TYPE STANDARD TABLE OPTIONAL
        it_vstel     TYPE STANDARD TABLE OPTIONAL
        it_kunnr     TYPE STANDARD TABLE OPTIONAL
        it_kunag     TYPE STANDARD TABLE OPTIONAL
        it_wadat     TYPE STANDARD TABLE OPTIONAL
        it_lfdat     TYPE STANDARD TABLE OPTIONAL
        it_lgnum     TYPE STANDARD TABLE OPTIONAL
        it_erdat     TYPE STANDARD TABLE OPTIONAL
        it_selopt    TYPE zabaputil_cl_util_util_context=>ty_t_filter_multi OPTIONAL
        iv_max_rows  TYPE i DEFAULT 0
      EXPORTING
        et_likp      TYPE ty_t_likp
        ev_is_error  TYPE abap_bool
        et_bapiret   TYPE bapirettab.

    "! Reads one delivery with the parts the caller asks for (BAPI_DELIVERY_GETLIST) - header,
    "! items, status, partners, document flow, handling units, serial numbers
    "! @parameter is_control | fields of BAPIDLVBUFFERCONTROL: which parts are read (ITEM, HEAD_STATUS,
    "!                        ITEM_STATUS, HEAD_PARTNER, DOC_FLOW, HU_DATA, SERNO, BYPASSING_BUFFER).
    "!                        Not supplied: the items, read past the buffer
    "! @parameter et_header  | the header
    "! @parameter et_items   | the items
    "! @parameter et_header_status | the status of the header
    "! @parameter et_item_status   | the status of the items
    "! @parameter et_partners | the partners
    "! @parameter et_flow     | the document flow
    "! @parameter et_hu_header | the headers of the handling units
    "! @parameter et_serial_numbers | the serial numbers of the items
    METHODS read_details
      IMPORTING
        iv_vbeln          TYPE clike
        is_control        TYPE any OPTIONAL
      EXPORTING
        et_header         TYPE ty_t_dlvhdr
        et_items          TYPE ty_t_dlvitem
        et_header_status  TYPE ty_t_dlvhdrsts
        et_item_status    TYPE ty_t_dlvitemsts
        et_partners       TYPE ty_t_dlvpartner
        et_flow           TYPE ty_t_docflow
        et_hu_header      TYPE ty_t_dlvhu
        et_serial_numbers TYPE ty_t_dlvserno
        ev_is_error       TYPE abap_bool
        et_bapiret        TYPE bapirettab.

    "! Reads delivery items (LIPS) by ranges - an empty range does not restrict its field
    "! @parameter it_selopt   | ranges for any other field of LIPS, by field name
    "! @parameter iv_max_rows | at most that many rows - 0: all, then a range is required
    "! @parameter et_lips | the items
    METHODS read_items_list
      IMPORTING
        it_vbeln     TYPE STANDARD TABLE OPTIONAL
        it_posnr     TYPE STANDARD TABLE OPTIONAL
        it_matnr     TYPE STANDARD TABLE OPTIONAL
        it_werks     TYPE STANDARD TABLE OPTIONAL
        it_lgort     TYPE STANDARD TABLE OPTIONAL
        it_charg     TYPE STANDARD TABLE OPTIONAL
        it_vgbel     TYPE STANDARD TABLE OPTIONAL
        it_lgnum     TYPE STANDARD TABLE OPTIONAL
        it_selopt    TYPE zabaputil_cl_util_util_context=>ty_t_filter_multi OPTIONAL
        iv_max_rows  TYPE i DEFAULT 0
      EXPORTING
        et_lips      TYPE ty_t_lips
        ev_is_error  TYPE abap_bool
        et_bapiret   TYPE bapirettab.

    "! Reads the sales document flow (VBFA) by ranges - the documents that precede (VBELV) or follow (VBELN) a
    "! delivery; an empty range does not restrict its field
    "! @parameter it_selopt   | ranges for any other field of VBFA, by field name
    "! @parameter iv_max_rows | at most that many rows - 0: all, then a range is required
    "! @parameter et_vbfa | the rows of the document flow
    METHODS read_flow_list
      IMPORTING
        it_vbelv    TYPE STANDARD TABLE OPTIONAL
        it_posnv    TYPE STANDARD TABLE OPTIONAL
        it_vbeln    TYPE STANDARD TABLE OPTIONAL
        it_posnn    TYPE STANDARD TABLE OPTIONAL
        it_vbtyp_n  TYPE STANDARD TABLE OPTIONAL
        it_vbtyp_v  TYPE STANDARD TABLE OPTIONAL
        it_selopt   TYPE zabaputil_cl_util_util_context=>ty_t_filter_multi OPTIONAL
        iv_max_rows TYPE i DEFAULT 0
      EXPORTING
        et_vbfa     TYPE ty_t_vbfa
        ev_is_error TYPE abap_bool
        et_bapiret  TYPE bapirettab.


    "! Sets the picked quantity of a delivery item (WS_DELIVERY_UPDATE_2 with
    "! UPDATE_PICKING) - for a delivery that is picked without a transfer order
    "! @parameter iv_pikmg | the picked quantity of the item in total, in the sales unit of the item
    "! @parameter iv_vrkme | the sales unit (internal format) - given: checked against the item
    METHODS change_pick_quantity
      IMPORTING
        iv_vbeln    TYPE clike
        iv_posnr    TYPE clike
        iv_pikmg    TYPE numeric
        iv_vrkme    TYPE clike OPTIONAL
        iv_commit   TYPE abap_bool DEFAULT abap_false
      EXPORTING
        ev_is_error TYPE abap_bool
        et_bapiret  TYPE bapirettab.

    "! Changes, adds or removes a partner of the header of a delivery (WS_DELIVERY_UPDATE_2,
    "! IT_PARTNER_UPDATE) - the rows of that parameter have no item, so a partner of an item
    "! cannot be changed this way
    "! @parameter iv_posnr | not used: the interface of the module knows header partners only
    "! @parameter iv_parvw | the partner function, internal format
    "! @parameter iv_parnr | the partner number, internal format
    "! @parameter iv_updkz | U changes, I adds, D removes the partner
    METHODS change_partner
      IMPORTING
        iv_vbeln    TYPE clike
        iv_posnr    TYPE clike OPTIONAL
        iv_parvw    TYPE clike
        iv_parnr    TYPE clike
        iv_updkz    TYPE clike DEFAULT 'U'
        iv_commit   TYPE abap_bool DEFAULT abap_false
      EXPORTING
        ev_is_error TYPE abap_bool
        et_bapiret  TYPE bapirettab.

    "! Assigns serial numbers to a delivery item (WS_DELIVERY_UPDATE_2, IT_SERNR_UPDATE)
    "! @parameter it_sernr | rows with fields named like those of GERNR
    METHODS add_serial_numbers
      IMPORTING
        iv_vbeln    TYPE clike
        iv_posnr    TYPE clike
        it_sernr    TYPE STANDARD TABLE
        iv_commit   TYPE abap_bool DEFAULT abap_false
      EXPORTING
        ev_is_error TYPE abap_bool
        et_bapiret  TYPE bapirettab.

    "! Changes the gross and the net weight in the header of a delivery (BAPI_OUTB_DELIVERY_CHANGE)
    "! @parameter iv_brgew | gross weight
    "! @parameter iv_ntgew | net weight - initial: left as it is
    "! @parameter iv_gewei | the unit of both weights
    METHODS change_weight
      IMPORTING
        iv_vbeln    TYPE clike
        iv_brgew    TYPE numeric
        iv_ntgew    TYPE numeric OPTIONAL
        iv_gewei    TYPE clike
        iv_commit   TYPE abap_bool DEFAULT abap_false
      EXPORTING
        ev_is_error TYPE abap_bool
        et_bapiret  TYPE bapirettab.

    "! Creates a handling unit in a delivery (WS_DELIVERY_UPDATE_2, VERKO_TAB) - unlike
    "! zabaputil_if_bus_sd_hu=>create the handling unit belongs to the delivery (packing
    "! object 01, the delivery as its key) and appears in its packing
    "! @parameter iv_vhilm | packaging material
    "! @parameter iv_exidv | external HU number, initial: from the number range
    "! @parameter ev_exidv | the handling unit created, from ET_CREATED_HUS
    "! @parameter ev_venum | its internal number
    METHODS create_hu
      IMPORTING
        iv_vbeln    TYPE clike
        iv_vhilm    TYPE clike
        iv_exidv    TYPE clike OPTIONAL
        iv_commit   TYPE abap_bool DEFAULT abap_false
      EXPORTING
        ev_exidv    TYPE string
        ev_venum    TYPE string
        ev_is_error TYPE abap_bool
        et_bapiret  TYPE bapirettab.

    "! Packs a quantity of a delivery item into a handling unit of the delivery
    "! (WS_DELIVERY_UPDATE_2, VERPO_TAB with VELIN 1)
    "! @parameter iv_exidv | the handling unit packed into
    "! @parameter iv_tmeng | the quantity, in iv_vrkme
    "! @parameter iv_vrkme | the unit of the quantity - initial: the sales unit of the item
    METHODS pack_item
      IMPORTING
        iv_vbeln    TYPE clike
        iv_posnr    TYPE clike
        iv_exidv    TYPE clike
        iv_tmeng    TYPE numeric
        iv_vrkme    TYPE clike OPTIONAL
        iv_commit   TYPE abap_bool DEFAULT abap_false
      EXPORTING
        ev_is_error TYPE abap_bool
        et_bapiret  TYPE bapirettab.

    "! Unpacks a quantity of a delivery item from a handling unit of the delivery
    "! (WS_DELIVERY_UPDATE_2, VERPO_TAB with VELIN 1 and the quantity negative, as the
    "! packing dialog of the delivery does)
    "! @parameter iv_tmeng | the quantity to take out, positive, in iv_vrkme
    METHODS unpack_item
      IMPORTING
        iv_vbeln    TYPE clike
        iv_posnr    TYPE clike
        iv_exidv    TYPE clike
        iv_tmeng    TYPE numeric
        iv_vrkme    TYPE clike OPTIONAL
        iv_commit   TYPE abap_bool DEFAULT abap_false
      EXPORTING
        ev_is_error TYPE abap_bool
        et_bapiret  TYPE bapirettab.

    "! Sets the bill of lading in the header of a delivery (WS_DELIVERY_UPDATE_2, VBKOK-BOLNR) -
    "! the field a carrier's tracking number is kept in
    "! @parameter iv_bolnr | the bill of lading - initial: the field is not changed
    METHODS change_bill_of_lading
      IMPORTING
        iv_vbeln    TYPE clike
        iv_bolnr    TYPE clike
        iv_commit   TYPE abap_bool DEFAULT abap_false
      EXPORTING
        ev_is_error TYPE abap_bool
        et_bapiret  TYPE bapirettab.

    "! Reads the goods issue status of deliveries: LIKP-WBSTK where the header has it (ERP),
    "! else derived from the document flow (VBFA) - more goods issues (VBTYP_N R) than reversals
    "! (VBTYP_N h) is C, issued, otherwise A
    "! @parameter it_vbeln  | the delivery numbers: rows with the component VBELN, ranges with option EQ
    "!                        (the component LOW), or the numbers themselves
    "! @parameter et_status | one row per delivery found
    METHODS read_goods_issue_status
      IMPORTING
        it_vbeln    TYPE STANDARD TABLE
      EXPORTING
        et_status   TYPE ty_t_gi_status
        ev_is_error TYPE abap_bool
        et_bapiret  TYPE bapirettab.

    "! Reads the weights of a delivery out of the material master (LIPS, MARM, VEKP): the gross
    "! weight of every item by the weight of its sales unit and the tare of the handling units
    "! packed for it (packing object 01). Weights are converted into iv_gewei
    "! (UNIT_CONVERSION_SIMPLE); a weight that cannot be converted counts as not known.
    "! @parameter iv_gewei | the weight unit of the result - initial: KG
    "! @parameter et_item  | the items with their weight
    "! @parameter et_hu    | the handling units with their tare
    "! @parameter ev_ntgew | the net weight: the items whose weight is known
    "! @parameter ev_brgew | the gross weight: the net weight and the tare of the handling units
    METHODS read_weights
      IMPORTING
        iv_vbeln    TYPE clike
        iv_gewei    TYPE clike OPTIONAL
      EXPORTING
        et_item     TYPE ty_t_item_weight
        et_hu       TYPE ty_t_hu_weight
        ev_ntgew    TYPE ty_weight
        ev_brgew    TYPE ty_weight
        ev_is_error TYPE abap_bool
        et_bapiret  TYPE bapirettab.

    "! Assigns serial numbers to a delivery item as add_serial_numbers( ) does, and creates the
    "! master record of a serial number of the material of the item that has none first
    "! (BAPI_EQUI_CREATE, as zabaputil_if_bus_sd_serial=>create). With iv_commit = abap_true
    "! every master record is committed on its own before the assignment: a master record
    "! created stays when the assignment fails.
    "! @parameter it_sernr   | rows with fields named like those of GERNR, or the serial numbers themselves
    "! @parameter iv_eqtyp   | the equipment category of a master record created
    "! @parameter iv_date    | valid from of a master record created - initial: today
    "! @parameter et_created | the serial numbers whose master record was created
    METHODS assign_serial_numbers
      IMPORTING
        iv_vbeln    TYPE clike
        iv_posnr    TYPE clike
        it_sernr    TYPE STANDARD TABLE
        iv_eqtyp    TYPE clike
        iv_date     TYPE d OPTIONAL
        iv_commit   TYPE abap_bool DEFAULT abap_false
      EXPORTING
        et_created  TYPE string_table
        ev_is_error TYPE abap_bool
        et_bapiret  TYPE bapirettab.

ENDINTERFACE.
