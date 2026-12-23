"! <p class="shorttext synchronized" lang="en">Start page menu - data source</p>
"!
"! The menu of the start page per user or per role: which modules and apps
"! of the catalogue (zcerp_cl_99_app_catalog) are hidden, which are
"! favourites, and in what order. The catalogue stays the one list of apps -
"! the menu only hides and orders. <em>zcerp_cl_99_menu_source_live</em>
"! keeps the menus in the table zcerp_99_menu and reads the roles of a user
"! through business-api; with source=demo both come from the mock of
"! business-api. A test puts its own double behind the interface.
INTERFACE zcerp_if_99_menu_source
  PUBLIC.

  INTERFACES if_serializable_object.

  CONSTANTS:
    "! For whom an entry holds - the values of SCOPE in zcerp_99_menu
    BEGIN OF cs_scope,
      user TYPE string VALUE `U`,
      role TYPE string VALUE `R`,
    END OF cs_scope.

  " One entry of a menu: a module (its key, e.g. CO) or an app (its class,
  " or MODULE/title for a planned app) of the catalogue
  TYPES:
    BEGIN OF ty_s_entry,
      " a value of cs_scope
      scope    TYPE string,
      " the user or the role
      scope_id TYPE string,
      item     TYPE string,
      hidden   TYPE abap_bool,
      favorite TYPE abap_bool,
      " the place on the page - 0: the order of the catalogue
      position TYPE i,
    END OF ty_s_entry.
  TYPES ty_t_entry TYPE STANDARD TABLE OF ty_s_entry WITH EMPTY KEY.

  " A user or a role to choose from
  TYPES:
    BEGIN OF ty_s_option,
      key  TYPE string,
      text TYPE string,
    END OF ty_s_option.
  TYPES ty_t_option TYPE STANDARD TABLE OF ty_s_option WITH EMPTY KEY.

  "! The logged-on user
  METHODS user_get
    RETURNING
      VALUE(result) TYPE string.

  "! The users of the system, with their names
  METHODS users_read
    EXPORTING
      users    TYPE ty_t_option
      messages TYPE string_table.

  "! The roles of a user
  METHODS roles_read
    IMPORTING
      user     TYPE string
    EXPORTING
      roles    TYPE ty_t_option
      messages TYPE string_table.

  "! Every entry of every menu
  METHODS entries_read
    EXPORTING
      entries  TYPE ty_t_entry
      messages TYPE string_table.

  "! Replaces the menu of one user or role by the entries given
  "! @parameter error | abap_true: nothing was saved
  METHODS entries_save
    IMPORTING
      scope    TYPE string
      scope_id TYPE string
      entries  TYPE ty_t_entry
    EXPORTING
      messages TYPE string_table
      error    TYPE abap_bool.

  "! The menu that holds for a user: his own entries over those of his roles
  "! (zcerp_cl_99_menu_source_live=>merge)
  METHODS menu_of_user
    IMPORTING
      user     TYPE string
    EXPORTING
      entries  TYPE ty_t_entry
      messages TYPE string_table.

ENDINTERFACE.
