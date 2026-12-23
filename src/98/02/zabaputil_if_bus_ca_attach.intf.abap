"! The attachments of a business object - the files of its Generic Object Services list,
"! e.g. a signed delivery note on an outbound delivery. The object is named by its type
"! and its key, as Generic Object Services name it (BUS2012 and a purchase order number).
INTERFACE zabaputil_if_bus_ca_attach
  PUBLIC.

    TYPES:
      "! An attachment of a business object
      BEGIN OF ty_s_attach,
        doc_id      TYPE string,
        file_name   TYPE string,
        description TYPE string,
        file_ext    TYPE string,
        size        TYPE i,
        created_by  TYPE string,
        created_on  TYPE d,
      END OF ty_s_attach.
    "! Attachments
    TYPES ty_t_attach TYPE STANDARD TABLE OF ty_s_attach WITH EMPTY KEY.

    "! Reads the attachments of a business object (Generic Object Services, SO_DOCUMENT_READ_API1)
    "! @parameter iv_object_type | the object type, e.g. BUS2012
    "! @parameter iv_object_key  | the key of the object
    "! @parameter et_data        | its attachments
    METHODS read_list
      IMPORTING
        iv_object_type TYPE clike
        iv_object_key  TYPE clike
      EXPORTING
        et_data        TYPE ty_t_attach
        ev_is_error    TYPE abap_bool
        et_bapiret     TYPE bapirettab.

    "! Attaches a file to a business object (Generic Object Services, SO_DOCUMENT_INSERT_API1)
    "! @parameter iv_object_type | the object type, e.g. BUS2012
    "! @parameter iv_object_key  | the key of the object
    "! @parameter iv_file_name   | the name of the file, with its extension
    "! @parameter iv_content     | the content of the file
    "! @parameter iv_description | the title of the attachment - empty: the file name
    "! @parameter iv_commit      | abap_true: COMMIT WORK at the end, when there was no error
    "! @parameter ev_doc_id      | the id of the attachment
    METHODS create
      IMPORTING
        iv_object_type TYPE clike
        iv_object_key  TYPE clike
        iv_file_name   TYPE clike
        iv_content     TYPE xstring
        iv_description TYPE clike OPTIONAL
        iv_commit      TYPE abap_bool DEFAULT abap_false
      EXPORTING
        ev_doc_id      TYPE string
        ev_is_error    TYPE abap_bool
        et_bapiret     TYPE bapirettab.

ENDINTERFACE.
