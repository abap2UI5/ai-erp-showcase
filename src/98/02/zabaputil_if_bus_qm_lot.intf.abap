INTERFACE zabaputil_if_bus_qm_lot
  PUBLIC.

    TYPES:
      "! An inspection lot: fields of QALS
      BEGIN OF ty_s_qals,
        prueflos   TYPE n LENGTH 12,
        werk       TYPE c LENGTH 4,
        art        TYPE c LENGTH 8,
        herkunft   TYPE c LENGTH 2,
        objnr      TYPE c LENGTH 22,
        enstehdat  TYPE d,
        entstezeit TYPE t,
        ersteller  TYPE c LENGTH 12,
        ersteldat  TYPE d,
        aenderer   TYPE c LENGTH 12,
        aenderdat  TYPE d,
        pastrterm  TYPE d,
        paendterm  TYPE d,
        plnty      TYPE c LENGTH 1,
        plnnr      TYPE c LENGTH 8,
        plnal      TYPE c LENGTH 2,
        aufnr      TYPE c LENGTH 12,
        kunnr      TYPE c LENGTH 10,
        lifnr      TYPE c LENGTH 10,
        hersteller TYPE c LENGTH 10,
        matnr      TYPE c LENGTH 40,
        charg      TYPE c LENGTH 10,
        lagortchrg TYPE c LENGTH 4,
        ktextlos   TYPE c LENGTH 40,
        ktextmat   TYPE c LENGTH 40,
        ebeln      TYPE c LENGTH 10,
        ebelp      TYPE n LENGTH 5,
        mjahr      TYPE n LENGTH 4,
        mblnr      TYPE c LENGTH 10,
        zeile      TYPE n LENGTH 4,
        budat      TYPE d,
        bwart      TYPE c LENGTH 3,
        werkvorg   TYPE c LENGTH 4,
        lagortvorg TYPE c LENGTH 4,
        ls_vbeln   TYPE c LENGTH 10,
        ls_posnr   TYPE n LENGTH 6,
        losmenge   TYPE p LENGTH 13 DECIMALS 3,
        mengeneinh TYPE c LENGTH 3,
        lmenge01   TYPE p LENGTH 13 DECIMALS 3,
        lmenge02   TYPE p LENGTH 13 DECIMALS 3,
        lmenge03   TYPE p LENGTH 13 DECIMALS 3,
        lmenge04   TYPE p LENGTH 13 DECIMALS 3,
        lmenge05   TYPE p LENGTH 13 DECIMALS 3,
        lmenge06   TYPE p LENGTH 13 DECIMALS 3,
        lmenge07   TYPE p LENGTH 13 DECIMALS 3,
        lmengezub  TYPE p LENGTH 13 DECIMALS 3,
        lmengeist  TYPE p LENGTH 13 DECIMALS 3,
        gesstichpr TYPE p LENGTH 13 DECIMALS 3,
        einhprobe  TYPE c LENGTH 3,
        insmk      TYPE c LENGTH 1,
        stat34     TYPE c LENGTH 1,
        stat35     TYPE c LENGTH 1,
        sellifnr   TYPE c LENGTH 10,
        selkunnr   TYPE c LENGTH 10,
      END OF ty_s_qals.
    "! Inspection lots
    TYPES ty_t_qals TYPE STANDARD TABLE OF ty_s_qals WITH EMPTY KEY.

    TYPES:
      "! An inspection characteristic of a lot: fields of QAMV
      BEGIN OF ty_s_qamv,
        prueflos   TYPE n LENGTH 12,
        vorglfnr   TYPE n LENGTH 8,
        merknr     TYPE n LENGTH 4,
        verwmerkm  TYPE c LENGTH 8,
        kurztext   TYPE c LENGTH 40,
        masseinhsw TYPE c LENGTH 3,
        stellen    TYPE i,
        sollwert   TYPE p LENGTH 16 DECIMALS 4,
        toleranzob TYPE p LENGTH 16 DECIMALS 4,
        toleranzun TYPE p LENGTH 16 DECIMALS 4,
        sollstpumf TYPE p LENGTH 13 DECIMALS 3,
        katab1     TYPE c LENGTH 1,
        katalgart1 TYPE c LENGTH 1,
        auswmenge1 TYPE c LENGTH 8,
        auswmgwrk1 TYPE c LENGTH 4,
      END OF ty_s_qamv.
    "! Inspection characteristics
    TYPES ty_t_qamv TYPE STANDARD TABLE OF ty_s_qamv WITH EMPTY KEY.

    TYPES:
      "! A single result of a characteristic, one per sample: fields of QASE
      BEGIN OF ty_s_qase,
        prueflos   TYPE n LENGTH 12,
        vorglfnr   TYPE n LENGTH 8,
        merknr     TYPE n LENGTH 4,
        detailerg  TYPE n LENGTH 4,
        messwert   TYPE p LENGTH 16 DECIMALS 4,
        mbewertg   TYPE c LENGTH 1,
        pruefer    TYPE c LENGTH 12,
        pruefdatuv TYPE d,
        pruefzeitv TYPE t,
        katalgart1 TYPE c LENGTH 1,
        gruppe1    TYPE c LENGTH 8,
        code1      TYPE c LENGTH 4,
      END OF ty_s_qase.
    "! Single results
    TYPES ty_t_qase TYPE STANDARD TABLE OF ty_s_qase WITH EMPTY KEY.

    TYPES:
      "! The usage decision of an inspection lot: fields of QAVE
      BEGIN OF ty_s_qave,
        prueflos   TYPE n LENGTH 12,
        kzart      TYPE c LENGTH 1,
        zaehler    TYPE n LENGTH 6,
        vkatart    TYPE c LENGTH 1,
        vwerks     TYPE c LENGTH 4,
        vauswahlmg TYPE c LENGTH 8,
        vcodegrp   TYPE c LENGTH 8,
        vcode      TYPE c LENGTH 4,
        vbewertung TYPE c LENGTH 1,
        vname      TYPE c LENGTH 12,
        vdatum     TYPE d,
        vezeiterf  TYPE t,
      END OF ty_s_qave.

    TYPES:
      "! A code of a selected set, the answer a coded characteristic allows: fields of
      "! QPAC and the short text of the code (QPCT-KURZTEXT)
      BEGIN OF ty_s_qpac,
        werks      TYPE c LENGTH 4,
        katalogart TYPE c LENGTH 1,
        auswahlmge TYPE c LENGTH 8,
        codegruppe TYPE c LENGTH 8,
        code       TYPE c LENGTH 4,
        bewertung  TYPE c LENGTH 1,
        fehlklasse TYPE c LENGTH 2,
        kurztext   TYPE c LENGTH 40,
      END OF ty_s_qpac.
    "! Codes of a selected set
    TYPES ty_t_qpac TYPE STANDARD TABLE OF ty_s_qpac WITH EMPTY KEY.

    "! Reads an inspection lot
    "! @parameter es_qals | the inspection lot
    METHODS read
      IMPORTING
        iv_prueflos TYPE clike
      EXPORTING
        es_qals     TYPE ty_s_qals
        ev_is_error TYPE abap_bool
        et_bapiret  TYPE bapirettab.

    "! Records the usage decision of an inspection lot (BAPI_INSPLOT_SETUSAGEDECISION)
    "! @parameter is_ud | UD_SELECTED_SET, UD_PLANT, UD_CODE_GROUP, UD_CODE, ...
    "!                    (fields named like those of BAPI2045UD)
    "! @parameter is_stock | the quantities to post from inspection stock: UNRESTRICTED_USE,
    "!                       SCRAP, BLOCKED, ... (fields named like those of BAPI2045D_IL2)
    METHODS set_usage_decision
      IMPORTING
        iv_prueflos TYPE clike
        is_ud       TYPE any
        is_stock    TYPE any OPTIONAL
        iv_commit   TYPE abap_bool DEFAULT abap_false
      EXPORTING
        ev_is_error TYPE abap_bool
        et_bapiret  TYPE bapirettab.

    "! Reads inspection lots (QALS) by ranges - an empty range does not restrict its field
    "! @parameter it_selopt   | ranges for any other field of QALS, by field name
    "! @parameter iv_max_rows | at most that many rows - 0: all, then a range is required
    "! @parameter et_qals | the inspection lots
    METHODS read_list
      IMPORTING
        it_prueflos  TYPE STANDARD TABLE OPTIONAL
        it_werk      TYPE STANDARD TABLE OPTIONAL
        it_art       TYPE STANDARD TABLE OPTIONAL
        it_matnr     TYPE STANDARD TABLE OPTIONAL
        it_charg     TYPE STANDARD TABLE OPTIONAL
        it_herkunft  TYPE STANDARD TABLE OPTIONAL
        it_selopt    TYPE zabaputil_cl_util_util_context=>ty_t_filter_multi OPTIONAL
        iv_max_rows  TYPE i DEFAULT 0
      EXPORTING
        et_qals      TYPE ty_t_qals
        ev_is_error  TYPE abap_bool
        et_bapiret   TYPE bapirettab.

    "! Reads the inspection characteristics and the single results of inspection lots
    "! (QAMV, QASE) by ranges - an empty range does not restrict its field
    "! @parameter it_prueflos | the lots
    "! @parameter it_merknr   | the characteristics, by their number in the plan
    "! @parameter et_qamv     | the characteristics, by lot, operation and number
    "! @parameter et_qase     | the single results, by lot, characteristic and sample
    METHODS read_results
      IMPORTING
        it_prueflos TYPE STANDARD TABLE
        it_merknr   TYPE STANDARD TABLE OPTIONAL
      EXPORTING
        et_qamv     TYPE ty_t_qamv
        et_qase     TYPE ty_t_qase
        ev_is_error TYPE abap_bool
        et_bapiret  TYPE bapirettab.

    "! Records single results of an inspection operation (BAPI_INSPOPER_RECORDRESULTS)
    "! - a result of a sample that is there already is replaced
    "! @parameter iv_vorglfnr | the operation (INSPOPER)
    "! @parameter it_single   | INSPCHAR, RES_NO, RES_VALUE, ... (rows with fields named
    "!                          like those of BAPI2045D4); a coded characteristic
    "!                          (QAMV-KATAB1) takes CODE_GRP1 and CODE1, a code of its
    "!                          selected set, instead of RES_VALUE
    METHODS record_results
      IMPORTING
        iv_prueflos TYPE clike
        iv_vorglfnr TYPE clike
        it_single   TYPE STANDARD TABLE
        iv_commit   TYPE abap_bool DEFAULT abap_false
      EXPORTING
        ev_is_error TYPE abap_bool
        et_bapiret  TYPE bapirettab.

    "! Reads the usage decision of an inspection lot (BAPI_INSPLOT_GETDETAIL, USAGEDECISION)
    "! @parameter es_qave | the usage decision - initial while none is made
    METHODS read_usage_decision
      IMPORTING
        iv_prueflos TYPE clike
      EXPORTING
        es_qave     TYPE ty_s_qave
        ev_is_error TYPE abap_bool
        et_bapiret  TYPE bapirettab.

    "! Reads the codes of a selected set with their texts (QPAC, QPCT) - the answers a
    "! coded characteristic allows: its QAMV-AUSWMENGE1 in plant QAMV-AUSWMGWRK1
    "! @parameter iv_werks      | the plant of the selected set
    "! @parameter iv_auswahlmge | the selected set
    "! @parameter iv_katalogart | the catalog type, 1 for characteristic attributes
    "! @parameter et_qpac       | the codes, by code group and code
    METHODS read_selected_set
      IMPORTING
        iv_werks      TYPE clike
        iv_auswahlmge TYPE clike
        iv_katalogart TYPE clike DEFAULT '1'
      EXPORTING
        et_qpac       TYPE ty_t_qpac
        ev_is_error   TYPE abap_bool
        et_bapiret    TYPE bapirettab.

ENDINTERFACE.
