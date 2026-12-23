"! <p class="shorttext synchronized" lang="en">Estimate counter readings - the calculation</p>
"!
"! A counter (operating hours, kilometres) that was not read is estimated
"! from its history: the use per day between the first and the last
"! reading of the history, times the days from the last reading to the
"! key date, added to the last reading.
"! <ul>
"! <li>at least two readings on different days, else no estimate</li>
"! <li>a counter that went down in its history (exchanged, reset) is not
"! estimated - the use per day would be wrong</li>
"! <li>a reading on or after the key date: nothing to estimate</li>
"! </ul>
"! No backend: zcerp_cl_pm_est_app hands in the readings it read.
CLASS zcerp_cl_pm_est_calc DEFINITION
  PUBLIC
  FINAL
  CREATE PUBLIC.

  PUBLIC SECTION.

    TYPES ty_value TYPE p LENGTH 16 DECIMALS 4.

    TYPES:
      BEGIN OF ty_s_reading,
        date  TYPE d,
        value TYPE ty_value,
      END OF ty_s_reading.
    TYPES ty_t_reading TYPE STANDARD TABLE OF ty_s_reading WITH EMPTY KEY.

    TYPES:
      BEGIN OF ty_s_estimate,
        " an estimate could be made - else reason says why not
        is_possible TYPE abap_bool,
        reason      TYPE string,
        " the use per day of the history
        per_day     TYPE ty_value,
        " from the last reading to the key date
        days        TYPE i,
        " the estimated reading on the key date
        value       TYPE ty_value,
        " the readings the use per day comes from
        base_count  TYPE i,
        base_from   TYPE d,
        base_to     TYPE d,
        last_value  TYPE ty_value,
      END OF ty_s_estimate.

    "! The estimate of a counter on a key date
    "! @parameter readings | the history, in any order
    "! @parameter date     | the key date
    "! @parameter decimals | the estimate is rounded to that many decimals
    CLASS-METHODS estimate
      IMPORTING
        readings      TYPE ty_t_reading
        !date         TYPE d
        decimals      TYPE i DEFAULT 0
      RETURNING
        VALUE(result) TYPE ty_s_estimate.

    "! Whether a counter misses its reading: none within the days before
    "! the key date, the key date included
    "! @parameter last_date | the last reading - initial: never read
    CLASS-METHODS is_missing
      IMPORTING
        last_date     TYPE d
        !date         TYPE d
        days          TYPE i
      RETURNING
        VALUE(result) TYPE abap_bool.

  PROTECTED SECTION.
  PRIVATE SECTION.
ENDCLASS.


CLASS zcerp_cl_pm_est_calc IMPLEMENTATION.

  METHOD estimate.

    DATA(lv_key_date) = date.
    DATA(lt_reading) = readings.
    DELETE lt_reading WHERE date IS INITIAL OR date > lv_key_date.
    SORT lt_reading BY date.

    IF lines( lt_reading ) < 2.
      result-reason = `Too few readings for a history`.
      RETURN.
    ENDIF.

    DATA(ls_first) = lt_reading[ 1 ].
    DATA(ls_last)  = lt_reading[ lines( lt_reading ) ].
    result-base_count = lines( lt_reading ).
    result-base_from  = ls_first-date.
    result-base_to    = ls_last-date.
    result-last_value = ls_last-value.
    result-days       = lv_key_date - ls_last-date.

    IF ls_last-date = ls_first-date.
      result-reason = `All readings on the same day`.
      RETURN.
    ENDIF.
    DATA(lv_before) = ls_first-value.
    LOOP AT lt_reading INTO DATA(ls_reading).
      IF ls_reading-value < lv_before.
        result-reason = |Counter reading went down on { zabaputil_cl_util_util_context=>conv_date_to_string( val    = ls_reading-date
                                                                                                             format = `DD.MM.YYYY` ) } (counter exchanged?)|.
        RETURN.
      ENDIF.
      lv_before = ls_reading-value.
    ENDLOOP.
    IF result-days <= 0.
      result-reason = `Already read on the key date`.
      RETURN.
    ENDIF.

    result-per_day = ( ls_last-value - ls_first-value ) / ( ls_last-date - ls_first-date ).
    result-value   = round( val = ls_last-value + result-per_day * result-days
                            dec = decimals ).
    result-is_possible = abap_true.

  ENDMETHOD.

  METHOD is_missing.

    DATA(lv_limit) = CONV d( date - days ).
    result = xsdbool( last_date IS INITIAL OR last_date <= lv_limit ).

  ENDMETHOD.

ENDCLASS.
