INTERFACE zabaputil_if_bus_ca_classif
  PUBLIC.

    TYPES:
      "! A numeric characteristic value: fields of BAPI1003_ALLOC_VALUES_NUM
      BEGIN OF ty_s_value_num,
        charact        TYPE c LENGTH 30,
        value_from     TYPE f,
        value_to       TYPE f,
        value_relation TYPE c LENGTH 1,
        unit_from      TYPE c LENGTH 3,
        unit_to        TYPE c LENGTH 3,
        unit_from_iso  TYPE c LENGTH 3,
        unit_to_iso    TYPE c LENGTH 3,
        inherited      TYPE c LENGTH 1,
        instance       TYPE n LENGTH 3,
        charact_descr  TYPE c LENGTH 30,
      END OF ty_s_value_num.
    "! Numeric characteristic values
    TYPES ty_t_value_num TYPE STANDARD TABLE OF ty_s_value_num WITH EMPTY KEY.

    TYPES:
      "! A character characteristic value: fields of BAPI1003_ALLOC_VALUES_CHAR
      BEGIN OF ty_s_value_char,
        charact            TYPE c LENGTH 30,
        value_char         TYPE c LENGTH 30,
        inherited          TYPE c LENGTH 1,
        instance           TYPE n LENGTH 3,
        value_neutral      TYPE c LENGTH 30,
        charact_descr      TYPE c LENGTH 30,
        value_char_long    TYPE c LENGTH 70,
        value_neutral_long TYPE c LENGTH 70,
      END OF ty_s_value_char.
    "! Character characteristic values
    TYPES ty_t_value_char TYPE STANDARD TABLE OF ty_s_value_char WITH EMPTY KEY.

    TYPES:
      "! A currency characteristic value: fields of BAPI1003_ALLOC_VALUES_CURR
      BEGIN OF ty_s_value_curr,
        charact           TYPE c LENGTH 30,
        value_from        TYPE f,
        value_to          TYPE f,
        value_relation    TYPE c LENGTH 1,
        currency_from     TYPE c LENGTH 5,
        currency_to       TYPE c LENGTH 5,
        currency_from_iso TYPE c LENGTH 3,
        currency_to_iso   TYPE c LENGTH 3,
        inherited         TYPE c LENGTH 1,
        instance          TYPE n LENGTH 3,
        charact_descr     TYPE c LENGTH 30,
      END OF ty_s_value_curr.
    "! Currency characteristic values
    TYPES ty_t_value_curr TYPE STANDARD TABLE OF ty_s_value_curr WITH EMPTY KEY.

    TYPES:
      "! A numeric value of a characteristic of a material's configuration: MARC-MATNR, CABN-ATNAM, IBSYMBOL-ATFLV
      BEGIN OF ty_s_config_value,
        matnr TYPE c LENGTH 40,
        atnam TYPE c LENGTH 30,
        atflv TYPE f,
      END OF ty_s_config_value.
    "! Numeric characteristic values of the configuration of materials
    TYPES ty_t_config_value TYPE STANDARD TABLE OF ty_s_config_value WITH EMPTY KEY.

    TYPES:
      "! A class an object is assigned to: fields of BAPI1003_ALLOC_LIST, with the
      "! description of the class (KLAT-KSCHL)
      BEGIN OF ty_s_alloc,
        classtype TYPE c LENGTH 3,
        object    TYPE c LENGTH 50,
        classnum  TYPE c LENGTH 18,
        status    TYPE c LENGTH 1,
        stdclass  TYPE c LENGTH 1,
        descript  TYPE c LENGTH 40,
      END OF ty_s_alloc.
    "! Classes of an object
    TYPES ty_t_alloc TYPE STANDARD TABLE OF ty_s_alloc WITH EMPTY KEY.

    TYPES:
      "! A characteristic of a class: fields of BAPI_CHAR (BAPI_CLASS_GET_CHARACTERISTICS)
      BEGIN OF ty_s_char,
        name_char       TYPE c LENGTH 30,
        descr_char      TYPE c LENGTH 30,
        data_type       TYPE c LENGTH 4,
        number_digits   TYPE n LENGTH 2,
        number_decimals TYPE n LENGTH 2,
        unit            TYPE c LENGTH 3,
        single_value    TYPE c LENGTH 1,
        entry_required  TYPE c LENGTH 1,
      END OF ty_s_char.
    "! Characteristics of a class
    TYPES ty_t_char TYPE STANDARD TABLE OF ty_s_char WITH EMPTY KEY.

    TYPES:
      "! An allowed value of a characteristic: fields of BAPI_CHAR_VALUES
      BEGIN OF ty_s_char_value,
        name_char  TYPE c LENGTH 30,
        char_value TYPE c LENGTH 30,
        descr_cval TYPE c LENGTH 30,
      END OF ty_s_char_value.
    "! Allowed values of characteristics
    TYPES ty_t_char_value TYPE STANDARD TABLE OF ty_s_char_value WITH EMPTY KEY.

    "! Reads the characteristic values of an object in a class (BAPI_OBJCL_GETDETAIL)
    "! @parameter iv_objectkey   | object key, e.g. the material number; a key longer than
    "!                             50 characters is passed in OBJECTKEY_LONG (ERP)
    "! @parameter iv_objecttable | object table, e.g. MARA, MCH1 (batch)
    "! @parameter iv_classtype   | class type, e.g. 001 material, 023 batch
    "! @parameter et_num | the numeric values
    "! @parameter et_char | the character values
    "! @parameter et_curr | the currency values
    METHODS read
      IMPORTING
        iv_objectkey   TYPE clike
        iv_objecttable TYPE clike
        iv_classnum    TYPE clike
        iv_classtype   TYPE clike
      EXPORTING
        et_num         TYPE ty_t_value_num
        et_char        TYPE ty_t_value_char
        et_curr        TYPE ty_t_value_curr
        ev_is_error    TYPE abap_bool
        et_bapiret     TYPE bapirettab.

    "! Replaces the characteristic values of an object in a class (BAPI_OBJCL_CHANGE) -
    "! pass all values the object shall have, values not passed are removed.
    "! A key longer than 50 characters is passed in OBJECTKEY_LONG (ERP).
    "! @parameter it_num | rows with fields named like those of BAPI1003_ALLOC_VALUES_NUM
    "! @parameter it_char | rows with fields named like those of BAPI1003_ALLOC_VALUES_CHAR
    "! @parameter it_curr | rows with fields named like those of BAPI1003_ALLOC_VALUES_CURR
    METHODS change
      IMPORTING
        iv_objectkey   TYPE clike
        iv_objecttable TYPE clike
        iv_classnum    TYPE clike
        iv_classtype   TYPE clike
        it_num         TYPE STANDARD TABLE OPTIONAL
        it_char        TYPE STANDARD TABLE OPTIONAL
        it_curr        TYPE STANDARD TABLE OPTIONAL
        iv_commit      TYPE abap_bool DEFAULT abap_false
      EXPORTING
        ev_is_error    TYPE abap_bool
        et_bapiret     TYPE bapirettab.

    "! Reads the classes an object is assigned to (BAPI_OBJCL_GETCLASSES) - an object
    "! without a class is no error
    "! @parameter iv_objectkey   | object key, e.g. the material number
    "! @parameter iv_objecttable | object table, e.g. MARA
    "! @parameter iv_classtype   | class type, e.g. 001 material
    "! @parameter et_alloc | the classes
    METHODS read_classes
      IMPORTING
        iv_objectkey   TYPE clike
        iv_objecttable TYPE clike
        iv_classtype   TYPE clike
      EXPORTING
        et_alloc       TYPE ty_t_alloc
        ev_is_error    TYPE abap_bool
        et_bapiret     TYPE bapirettab.

    "! Reads the objects assigned to a class (BAPI_CLASS_SELECT_OBJECTS, without
    "! a selection by values) - a class without objects is no error
    "! @parameter iv_classnum    | the class, e.g. PUMP
    "! @parameter iv_classtype   | class type, e.g. 001 material
    "! @parameter iv_objecttable | object table, e.g. MARA
    "! @parameter iv_max_rows    | at most that many objects - 0: all
    "! @parameter et_alloc | the objects, one row each, sorted by the object key
    METHODS read_objects
      IMPORTING
        iv_classnum    TYPE clike
        iv_classtype   TYPE clike
        iv_objecttable TYPE clike
        iv_max_rows    TYPE i DEFAULT 0
      EXPORTING
        et_alloc       TYPE ty_t_alloc
        ev_is_error    TYPE abap_bool
        et_bapiret     TYPE bapirettab.

    "! Reads the characteristics of a class with their allowed values
    "! (BAPI_CLASS_GET_CHARACTERISTICS)
    "! @parameter et_char  | the characteristics, in the order of the class (CHAR_DETAIL)
    "! @parameter et_value | the allowed values of the characteristics (CHAR_VALUES)
    METHODS read_class
      IMPORTING
        iv_classnum  TYPE clike
        iv_classtype TYPE clike
      EXPORTING
        et_char      TYPE ty_t_char
        et_value     TYPE ty_t_char_value
        ev_is_error  TYPE abap_bool
        et_bapiret   TYPE bapirettab.

    "! Reads the numeric characteristic values of the configuration of
    "! materials in a plant (MARC-CUOBJ, the configuration in IBIN, IBINVALUES,
    "! IBSYMBOL; the characteristic names from CABN), valid at a point in time
    "! @parameter it_atnam     | the characteristics - empty: all
    "!                           (rows with fields named like those of ATNAM)
    "! @parameter iv_timestamp | the point in time - initial: now
    "! @parameter et_values | the values, one row per material and characteristic
    METHODS read_by_configuration
      IMPORTING
        it_matnr     TYPE STANDARD TABLE
        iv_werks     TYPE clike
        it_atnam     TYPE STANDARD TABLE OPTIONAL
        iv_timestamp TYPE numeric OPTIONAL
      EXPORTING
        et_values    TYPE ty_t_config_value
        ev_is_error  TYPE abap_bool
        et_bapiret   TYPE bapirettab.

ENDINTERFACE.
