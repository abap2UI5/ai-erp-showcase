"! The types and constants of the mobile framework. Nothing here is a type
"! of an ERP application: the framework runs, and is unit-tested, on a system
"! without one. The system is reached only by the application - its lookup
"! and the posting services of its processes.
INTERFACE z2ui5_if_mob_types
  PUBLIC.

  " ---------- tokens ----------

  "! what a scanned value is
  TYPES ty_kind TYPE string.
  TYPES ty_t_kind TYPE STANDARD TABLE OF ty_kind WITH EMPTY KEY.

  CONSTANTS:
    BEGIN OF c_kind,
      bin      TYPE string VALUE `BIN`,
      hu       TYPE string VALUE `HU`,
      product  TYPE string VALUE `PRODUCT`,
      batch    TYPE string VALUE `BATCH`,
      quantity TYPE string VALUE `QUANTITY`,
      serial   TYPE string VALUE `SERIAL`,
      "! an account assignment object: cost center or order - no lookup
      "! can confirm it, the posting checks it
      account  TYPE string VALUE `ACCOUNT`,
      "! the number of a document the work is about: transfer order,
      "! purchase order, delivery - no lookup can confirm it, the process
      "! checks it
      document TYPE string VALUE `DOCUMENT`,
      "! not identified (yet): z2ui5_cl_mob_scan_classify asks the lookup
      unknown  TYPE string VALUE `UNKNOWN`,
    END OF c_kind.

  TYPES:
    "! one value of a scan. z2ui5_cl_mob_scan delivers one token per element of
    "! the scan; z2ui5_cl_mob_scan_classify delivers token candidates, where the
    "! tokens of one element are alternatives (the same value read as a bin
    "! and as a handling unit) and at most one of them is used.
    BEGIN OF ty_s_token,
      "! number of the element in the scan, from 1
      element TYPE i,
      kind    TYPE ty_kind,
      "! the value: a quantity in plain notation with a decimal point
      "! (`12.500`), everything else as scanned
      value   TYPE string,
      "! unit of a quantity where the scan names one (`KG`, `M`, `M2`, `L`,
      "! `M3` for the GS1 measures) - initial: the step decides
      unit    TYPE string,
      "! the data field as scanned, before any conversion
      raw     TYPE string,
      "! GS1 application identifier the value came with - initial: no GS1
      ai      TYPE string,
    END OF ty_s_token.
  TYPES ty_t_token TYPE STANDARD TABLE OF ty_s_token WITH EMPTY KEY.

  CONSTANTS:
    BEGIN OF c_format,
      gs1    TYPE string VALUE `GS1`,
      "! split by a rule of the rule table
      custom TYPE string VALUE `CUSTOM`,
      "! one value, nothing known about it
      plain  TYPE string VALUE `PLAIN`,
    END OF c_format.

  TYPES:
    "! what z2ui5_cl_mob_scan made of one scan
    BEGIN OF ty_s_scan,
      "! the scan as it arrived
      raw     TYPE string,
      "! a value of c_format
      format  TYPE string,
      "! name of the rule that split a scan of format CUSTOM
      rule    TYPE string,
      "! the elements, in the order of the scan
      t_token TYPE ty_t_token,
    END OF ty_s_scan.

  " ---------- scan settings ----------

  CONSTANTS:
    BEGIN OF c_rule_method,
      "! zabaputil_cl_util_util_context=>barcode_split_prefix
      prefix    TYPE string VALUE `PREFIX`,
      "! zabaputil_cl_util_util_context=>barcode_split_separator
      separator TYPE string VALUE `SEPARATOR`,
      "! zabaputil_cl_util_util_context=>barcode_split_position
      position  TYPE string VALUE `POSITION`,
    END OF c_rule_method.

  TYPES:
    "! one label format that is not GS1
    BEGIN OF ty_s_scan_rule,
      name        TYPE string,
      "! a value of c_rule_method
      method      TYPE string,
      "! between the fields. PREFIX: initial means the group separator GS
      separator   TYPE string,
      "! the rule only applies to a scan of exactly this length - 0: any
      scan_length TYPE i,
      "! the fields. The name of a field is the token kind it delivers
      "! (a value of c_kind); any other name delivers an UNKNOWN token
      t_field     TYPE zabaputil_cl_util_util_context=>ty_t_barcode_field,
    END OF ty_s_scan_rule.
  TYPES ty_t_scan_rule TYPE STANDARD TABLE OF ty_s_scan_rule WITH EMPTY KEY.

  TYPES:
    "! the settings of z2ui5_cl_mob_scan - the later customizing per warehouse
    BEGIN OF ty_s_scan_config,
      "! the visible character the scanner sends instead of the group
      "! separator GS (ASCII 29), which keyboard output tends to lose
      gs_separator      TYPE string,
      "! abap_true: the check digit of SSCC and GTIN is not checked
      no_check_digit    TYPE abap_bool,
      "! abap_true: a scan without symbology identifier is tried as GS1 too
      "! and only read as something else when that fails. Off by default:
      "! a numeric bin or product number can look like a GS1 label
      gs1_without_ident TYPE abap_bool,
      "! tried in this order; the first rule that fits the scan wins
      t_rule            TYPE ty_t_scan_rule,
    END OF ty_s_scan_config.

  " ---------- verification profile ----------

  CONSTANTS:
    "! the objects a process verifies. A process may name an object of its
    "! own (a storage location, a work center): an object is a name the
    "! profile and the collected values are kept under, nothing more
    BEGIN OF c_object,
      product    TYPE string VALUE `PRODUCT`,
      batch      TYPE string VALUE `BATCH`,
      serial     TYPE string VALUE `SERIAL`,
      source_bin TYPE string VALUE `SOURCE_BIN`,
      dest_bin   TYPE string VALUE `DEST_BIN`,
      source_hu  TYPE string VALUE `SOURCE_HU`,
      dest_hu    TYPE string VALUE `DEST_HU`,
      quantity   TYPE string VALUE `QUANTITY`,
      "! the cost center or order a goods issue is posted to
      account    TYPE string VALUE `ACCOUNT`,
      "! the document the work is about: transfer order, purchase order,
      "! delivery
      document   TYPE string VALUE `DOCUMENT`,
    END OF c_object.

  TYPES:
    BEGIN OF ty_s_profile_object,
      "! a value of c_object
      object     TYPE string,
      "! the worker has to confirm the object by a scan
      verify     TYPE abap_bool,
      "! the worker may enter another value than the one proposed
      changeable TYPE abap_bool,
    END OF ty_s_profile_object.
  TYPES ty_t_profile_object TYPE STANDARD TABLE OF ty_s_profile_object WITH EMPTY KEY.

  TYPES:
    BEGIN OF ty_s_profile_step,
      "! id of the step (ty_s_step_info-id)
      step  TYPE string,
      "! the step may be fulfilled before it is its turn
      ahead TYPE abap_bool,
    END OF ty_s_profile_step.
  TYPES ty_t_profile_step TYPE STANDARD TABLE OF ty_s_profile_step WITH EMPTY KEY.

  TYPES:
    "! the verification profile of one warehouse and warehouse process type.
    "! An object that has no row is verified and not changeable, a step
    "! that has no row may not be scanned ahead.
    BEGIN OF ty_s_profile,
      warehouse    TYPE string,
      process_type TYPE string,
      t_object     TYPE ty_t_profile_object,
      t_step       TYPE ty_t_profile_step,
    END OF ty_s_profile.

  " ---------- steps ----------

  TYPES:
    "! what a step says about itself
    BEGIN OF ty_s_step_info,
      "! unique within the process
      id          TYPE string,
      "! the object the step collects, a value of c_object - initial: none,
      "! the step is then not governed by the profile and stores no value
      object      TYPE string,
      "! what the worker is asked to do
      instruction TYPE string,
      "! what the step collects, as the screen names it next to its value:
      "! `Destination bin` - initial: derived from the object or the
      "! instruction (z2ui5_cl_mob_flow=>label_of)
      label       TYPE string,
      "! the token kinds the step takes - a value of c_kind, or a kind of the
      "! process itself (a storage location, a work center): a kind no lookup
      "! knows is taken on trust, the step checks the value
      t_kind      TYPE ty_t_kind,
      "! the step belongs to the item of the work: once every item step is
      "! done, z2ui5_cl_mob_flow keeps their values as one item
      "! (ty_s_context-t_item) and the item steps are open again for the next
      item        TYPE abap_bool,
      "! the step takes a code that identical labels carry - twelve cartons
      "! with one EAN: while it is the step whose turn it is, the camera
      "! counts the labels, and the number of them follows the code as a
      "! quantity (z2ui5_cl_mob_feed). The step after it takes the quantity
      count       TYPE abap_bool,
    END OF ty_s_step_info.

  TYPES:
    BEGIN OF ty_s_question,
      id   TYPE string,
      text TYPE string,
    END OF ty_s_question.

  CONSTANTS:
    BEGIN OF c_step_status,
      "! token taken, the step is fulfilled
      done     TYPE string VALUE `DONE`,
      "! token taken, the step stays open and waits for more
      stay     TYPE string VALUE `STAY`,
      "! the step needs a yes or no before it takes the token
      question TYPE string VALUE `QUESTION`,
      "! the token is refused
      error    TYPE string VALUE `ERROR`,
    END OF c_step_status.

  CONSTANTS:
    "! the answer to the question a step asked
    BEGIN OF c_answer,
      yes TYPE string VALUE `YES`,
      no  TYPE string VALUE `NO`,
    END OF c_answer.

  TYPES:
    "! what a step made of a token
    BEGIN OF ty_s_step_result,
      "! a value of c_step_status
      status     TYPE string,
      "! ERROR: why the token is refused. DONE and STAY: what the step has
      "! to say about the value it took - shown before the next instruction
      message    TYPE string,
      s_question TYPE ty_s_question,
      "! the value to keep for the object of the step, where it is not the
      "! value of the token
      value      TYPE string,
      unit       TYPE string,
    END OF ty_s_step_result.

  CONSTANTS:
    "! where a step stands in the work (z2ui5_cl_mob_flow->step_states)
    BEGIN OF c_step_state,
      done    TYPE string VALUE `DONE`,
      "! the step whose turn it is
      current TYPE string VALUE `CURRENT`,
      open    TYPE string VALUE `OPEN`,
    END OF c_step_state.

  TYPES:
    "! one step as the process screen lists it
    BEGIN OF ty_s_step_state,
      id     TYPE string,
      "! readable, never initial (ty_s_step_info-label)
      label  TYPE string,
      object TYPE string,
      "! a value of c_step_state
      state  TYPE string,
      "! DONE: the value taken, with its unit
      value  TYPE string,
      "! the step belongs to the item of the work
      item   TYPE abap_bool,
    END OF ty_s_step_state.
  TYPES ty_t_step_state TYPE STANDARD TABLE OF ty_s_step_state WITH EMPTY KEY.

  " ---------- work context ----------

  TYPES:
    BEGIN OF ty_s_progress,
      step TYPE string,
      done TYPE abap_bool,
    END OF ty_s_progress.
  TYPES ty_t_progress TYPE STANDARD TABLE OF ty_s_progress WITH EMPTY KEY.

  TYPES:
    BEGIN OF ty_s_value,
      "! a value of c_object
      object TYPE string,
      value  TYPE string,
      unit   TYPE string,
    END OF ty_s_value.
  TYPES ty_t_value TYPE STANDARD TABLE OF ty_s_value WITH EMPTY KEY.

  TYPES:
    "! one item of the work: the values of the item steps, as they were
    "! when the last of them was done
    BEGIN OF ty_s_item,
      "! from 1, in the order the items were collected
      item    TYPE i,
      t_value TYPE ty_t_value,
    END OF ty_s_item.
  TYPES ty_t_item TYPE STANDARD TABLE OF ty_s_item WITH EMPTY KEY.

  TYPES:
    "! a question a step asked and nobody answered yet
    BEGIN OF ty_s_pending,
      step       TYPE string,
      s_token    TYPE ty_s_token,
      s_question TYPE ty_s_question,
    END OF ty_s_pending.

  TYPES:
    "! the work context: keys and progress only - everything else is read
    "! again when it is needed. Flat data, so it survives a roundtrip.
    BEGIN OF ty_s_context,
      "! initial for the work of an area that needs no warehouse
      "! (ty_s_area-needs_warehouse)
      warehouse       TYPE string,
      "! name of the process, for the customer exit
      process         TYPE string,
      resource        TYPE string,
      warehouse_order TYPE string,
      warehouse_task  TYPE string,
      "! one id per attempt to do this piece of work
      "! (zabaputil_cl_util_util_context=>uuid_get_c32) - the posting service
      "! protects itself against a repeated posting with it
      attempt_id      TYPE string,
      t_step          TYPE ty_t_progress,
      "! the collected value per object - of the item steps: the values of
      "! the item that is being collected
      t_value         TYPE ty_t_value,
      "! the finished items of a work with item steps
      "! (ty_s_step_info-item) - empty for every other work
      t_item          TYPE ty_t_item,
      s_pending       TYPE ty_s_pending,
      "! the warehouse process type of the work, where fetch_work knows it -
      "! the verification profile of that process type applies then
      process_type    TYPE string,
      "! the name of the device the work is done on (z2ui5_cl_mob_device) -
      "! initial: a device without a name
      device          TYPE string,
    END OF ty_s_context.

  " ---------- flow ----------

  CONSTANTS:
    BEGIN OF c_flow_status,
      "! at least one step took a value of the scan
      accepted TYPE string VALUE `ACCEPTED`,
      "! nothing was taken, the context is unchanged
      rejected TYPE string VALUE `REJECTED`,
      "! a step asks - z2ui5_cl_mob_flow->answer continues
      question TYPE string VALUE `QUESTION`,
    END OF c_flow_status.

  TYPES:
    "! what z2ui5_cl_mob_flow made of a scan or an answer
    BEGIN OF ty_s_flow_result,
      "! a value of c_flow_status
      status     TYPE string,
      "! for the worker: what is expected next, or why the scan was refused
      message    TYPE string,
      "! ACCEPTED: the values taken by this scan or answer, with their units
      "! (`1001`, `P-100 / 5 PC`) - what the screen confirms
      taken      TYPE string,
      "! ACCEPTED: what the steps said about the values they took - initial:
      "! nothing
      note       TYPE string,
      s_question TYPE ty_s_question,
      "! the step whose turn it is now - initial when nothing is open
      s_step     TYPE ty_s_step_info,
      "! nothing is open and nothing is asked: the caller may post. With item
      "! steps: at least one item is finished and none is begun - s_step
      "! then names the step that begins the next item
      complete   TYPE abap_bool,
    END OF ty_s_flow_result.

  " ---------- process ----------

  CONSTANTS:
    BEGIN OF c_process_kind,
      "! the process ends in a posting; the app fetches the next work after it
      posting TYPE string VALUE `POSTING`,
      "! the process only shows data: post( ) reads and fills t_display
      info    TYPE string VALUE `INFO`,
    END OF c_process_kind.

  TYPES:
    "! what a process says about itself - menu entry and defaults
    BEGIN OF ty_s_process_info,
      "! unique among the processes, upper case, e.g. `WT_CONFIRM`
      id                TYPE string,
      title             TYPE string,
      "! a value of c_process_kind
      kind              TYPE string,
      "! the worker has to be logged on to a resource first
      needs_resource    TYPE abap_bool,
      "! position in the menu, ascending
      sort              TYPE i,
      "! the verification profile used when nothing else is maintained;
      "! warehouse and process_type stay initial
      s_default_profile TYPE ty_s_profile,
      "! the area of the start screen the process belongs to
      "! (ty_s_area-id) - only looked at where the application names its
      "! areas (z2ui5_if_mob_areas)
      area              TYPE string,
    END OF ty_s_process_info.

  TYPES:
    "! an area of the start screen: one tile, and behind it the menu of its
    "! processes
    BEGIN OF ty_s_area,
      "! unique among the areas, upper case, e.g. `EWM`
      id              TYPE string,
      title           TYPE string,
      "! one line under the title
      info            TYPE string,
      "! an icon of UI5, e.g. `sap-icon://factory` - initial: none
      icon            TYPE string,
      "! the processes of the area work in a warehouse: the worker enters
      "! its number, and logs on to a resource where the application has
      "! them. abap_false: nothing is asked, and the warehouse of the work
      "! context stays initial - the application knows where the user works
      needs_warehouse TYPE abap_bool,
      "! position on the start screen, ascending
      sort            TYPE i,
      "! what there is to scan in this area, one line per kind of thing -
      "! shown in the menu of the area in place of the hints of the host
      "! (z2ui5_if_mob_host-get_hints), which name no area. Empty: none
      t_hint          TYPE string_table,
    END OF ty_s_area.
  TYPES ty_t_area TYPE STANDARD TABLE OF ty_s_area WITH EMPTY KEY.

  TYPES:
    "! one line of data an INFO process shows, or a POSTING process reports
    BEGIN OF ty_s_display,
      "! lines with the same group are shown together under it
      group      TYPE string,
      label      TYPE string,
      value      TYPE string,
      unit       TYPE string,
      "! the line can be tapped: it is then scanned as this kind and value
      link_kind  TYPE ty_kind,
      link_value TYPE string,
    END OF ty_s_display.
  TYPES ty_t_display TYPE STANDARD TABLE OF ty_s_display WITH EMPTY KEY.

  " ---------- posting and customer exit ----------

  TYPES:
    "! what the posting service of a process reports
    BEGIN OF ty_s_post_result,
      is_error  TYPE abap_bool,
      t_message TYPE string_table,
      "! data to show after the posting - for an INFO process the result
      t_display TYPE ty_t_display,
    END OF ty_s_post_result.

  TYPES:
    "! what the customer exit may change after a scan
    BEGIN OF ty_s_exit_scan,
      "! refuse the scan: the context stays as it was before it
      reject  TYPE abap_bool,
      "! shown to the worker instead of the message of the framework
      message TYPE string,
    END OF ty_s_exit_scan.

  TYPES:
    "! what the customer exit may change before the posting
    BEGIN OF ty_s_exit_before_post,
      "! do not post
      cancel  TYPE abap_bool,
      message TYPE string,
    END OF ty_s_exit_before_post.

  TYPES:
    "! what the customer exit may change after the posting
    BEGIN OF ty_s_exit_after_post,
      "! shown to the worker in addition to the messages of the posting
      message TYPE string,
    END OF ty_s_exit_after_post.

  " ---------- device ----------

  TYPES:
    "! what a device does beyond the scan field - its profile, as the
    "! warehouse set it up (z2ui5_if_mob_settings_dev) or the defaults of
    "! the framework (z2ui5_cl_mob_device=>default)
    BEGIN OF ty_s_device,
      "! the name the device was given; kept in the storage of its browser
      device        TYPE string,
      "! the warehouse has a profile for this device or for every device -
      "! abap_false: the defaults of the framework apply
      set_up        TYPE abap_bool,
      "! the resource proposed at the logon - initial: the worker scans it
      resource      TYPE string,
      "! the screen stays on while the scanner is shown
      wake_lock     TYPE abap_bool,
      "! online, offline and latency in the header; posting is held back
      "! while the device is offline
      network       TYPE abap_bool,
      "! the device says the next step and every error aloud
      speech_out    TYPE abap_bool,
      "! a quantity may be spoken instead of scanned
      speech_in     TYPE abap_bool,
      "! the language of the voice as a BCP 47 tag, e.g. en-US - initial: the
      "! language of the screen
      speech_lang   TYPE string,
      "! messages of the control station and new work reach the device
      "! without a refresh
      push          TYPE abap_bool,
      "! seconds between two looks for new work (the inbox of the application)
      push_interval TYPE i,
      "! the path of the ABAP push channel that sends messages to the device -
      "! initial: none, the device only looks for new work
      push_path     TYPE string,
      "! the scanner of the native shell, where the app runs in one
      native_scan   TYPE abap_bool,
      "! a button that scans with the camera of the device
      camera_scan   TYPE abap_bool,
      "! a button that reads printed text with the camera - a meter, a type
      "! plate (z2ui5_cl_cci_ocr); what it reads goes in as if it had been
      "! scanned
      ocr           TYPE abap_bool,
    END OF ty_s_device.

  TYPES:
    "! something for the worker that arrives without being asked for
    BEGIN OF ty_s_notice,
      "! unique: a notice that was shown is not shown again
      id     TYPE string,
      text   TYPE string,
      "! shown as a warning, and said aloud first
      urgent TYPE abap_bool,
    END OF ty_s_notice.
  TYPES ty_t_notice TYPE STANDARD TABLE OF ty_s_notice WITH EMPTY KEY.

ENDINTERFACE.
