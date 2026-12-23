"! <p class="shorttext synchronized" lang="en">Classify materials - source</p>
"!
"! What zcerp_cl_mm_cls_app reads and saves: the materials, the classes of
"! a material (class type 001), the characteristics of a class with their
"! allowed values, the values of a material in a class, the materials of a
"! class. Values travel as text: character values as they are, numbers with
"! a decimal comma.
INTERFACE zcerp_if_mm_cls_source
  PUBLIC.

  "! The class type of the material classes
  CONSTANTS c_class_type TYPE string VALUE `001`.

  CONSTANTS:
    "! Values of ty_s_char-data_type
    BEGIN OF cs_type,
      char TYPE string VALUE `CHAR`,
      num  TYPE string VALUE `NUM`,
    END OF cs_type.

  TYPES:
    BEGIN OF ty_s_material,
      material TYPE string,
      text     TYPE string,
    END OF ty_s_material.
  TYPES ty_t_material TYPE STANDARD TABLE OF ty_s_material WITH EMPTY KEY.

  TYPES:
    BEGIN OF ty_s_class,
      class TYPE string,
      text  TYPE string,
    END OF ty_s_class.
  TYPES ty_t_class TYPE STANDARD TABLE OF ty_s_class WITH EMPTY KEY.

  TYPES:
    "! An allowed value of a characteristic
    BEGIN OF ty_s_allowed,
      name  TYPE string,
      value TYPE string,
      text  TYPE string,
    END OF ty_s_allowed.
  TYPES ty_t_allowed TYPE STANDARD TABLE OF ty_s_allowed WITH EMPTY KEY.

  TYPES:
    "! A characteristic of a class, in the order of the class
    BEGIN OF ty_s_char,
      name      TYPE string,
      text      TYPE string,
      "! a value of cs_type
      data_type TYPE string,
      digits    TYPE i,
      decimals  TYPE i,
      unit      TYPE string,
      required  TYPE abap_bool,
    END OF ty_s_char.
  TYPES ty_t_char TYPE STANDARD TABLE OF ty_s_char WITH EMPTY KEY.

  TYPES:
    "! The value of a characteristic of a material
    BEGIN OF ty_s_value,
      name  TYPE string,
      value TYPE string,
    END OF ty_s_value.
  TYPES ty_t_value TYPE STANDARD TABLE OF ty_s_value WITH EMPTY KEY.

  TYPES:
    BEGIN OF ty_s_message,
      " Error, Warning, Success, Information
      type TYPE string,
      text TYPE string,
    END OF ty_s_message.
  TYPES ty_t_message TYPE STANDARD TABLE OF ty_s_message WITH EMPTY KEY.

  "! The materials whose number or text contains the search - all when it is
  "! initial; by number
  METHODS materials_find
    IMPORTING
      search    TYPE string
    EXPORTING
      materials TYPE ty_t_material
      messages  TYPE string_table.

  "! The classes a material is assigned to
  METHODS classes_read
    IMPORTING
      material TYPE string
    EXPORTING
      classes  TYPE ty_t_class
      messages TYPE string_table.

  "! The characteristics of a class with their allowed values
  METHODS class_read
    IMPORTING
      class    TYPE string
    EXPORTING
      chars    TYPE ty_t_char
      allowed  TYPE ty_t_allowed
      messages TYPE string_table.

  "! The values of a material in a class
  METHODS values_read
    IMPORTING
      material TYPE string
      class    TYPE string
    EXPORTING
      values   TYPE ty_t_value
      messages TYPE string_table.

  "! The materials assigned to a class, with their texts
  METHODS objects_read
    IMPORTING
      class     TYPE string
    EXPORTING
      materials TYPE ty_t_material
      messages  TYPE string_table.

  "! Replaces the values of a material in a class - values not passed are
  "! removed; the types of the characteristics say what is a number
  METHODS values_save
    IMPORTING
      material TYPE string
      class    TYPE string
      chars    TYPE ty_t_char
      values   TYPE ty_t_value
    EXPORTING
      messages TYPE ty_t_message
      is_error TYPE abap_bool.

ENDINTERFACE.
