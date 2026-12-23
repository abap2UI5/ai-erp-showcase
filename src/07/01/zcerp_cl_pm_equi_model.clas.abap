"! <p class="shorttext synchronized" lang="en">Equipment - 3D models of the equipment types</p>
"!
"! The 3D model the equipment app (zcerp_cl_pm_equi_app) shows for an
"! equipment type, and which nodes of it an object part of the catalog
"! PM-PART means. There is one model so far: the centrifugal pump of type
"! PUMP, a .gltf with everything embedded (custom-controls,
"! tools/pump-gltf.mjs) - nothing is fetched. A real system would keep the
"! models as documents of the equipment (DMS).
CLASS zcerp_cl_pm_equi_model DEFINITION
  PUBLIC
  FINAL
  CREATE PUBLIC.

  PUBLIC SECTION.

    CONSTANTS:
      "! The equipment types with a model
      BEGIN OF c_type,
        pump TYPE string VALUE `PUMP`,
      END OF c_type.

    "! The model of an equipment type, as the text of a .gltf
    "! @parameter type   | the equipment type (EQART)
    "! @parameter result | empty: there is no model for the type
    CLASS-METHODS gltf
      IMPORTING
        !type         TYPE string
      RETURNING
        VALUE(result) TYPE string.

    "! The nodes of the model of an equipment type that an object part of
    "! the catalog PM-PART means
    "! @parameter type      | the equipment type (EQART)
    "! @parameter part_code | the code of the object part
    "! @parameter result    | the names of the nodes; empty: none
    CLASS-METHODS nodes
      IMPORTING
        !type         TYPE string
        part_code     TYPE string
      RETURNING
        VALUE(result) TYPE string_table.

    "! The object part of the catalog PM-PART a node of the model is
    "! @parameter type   | the equipment type (EQART)
    "! @parameter node   | the name of the node
    "! @parameter result | the code; empty: none
    CLASS-METHODS part_code
      IMPORTING
        !type         TYPE string
        !node         TYPE string
      RETURNING
        VALUE(result) TYPE string.

  PROTECTED SECTION.
  PRIVATE SECTION.
    TYPES:
      BEGIN OF ty_s_map,
        part_code TYPE string,
        node      TYPE string,
      END OF ty_s_map.
    TYPES ty_t_map TYPE STANDARD TABLE OF ty_s_map WITH EMPTY KEY.

    "! The object parts and nodes of the pump
    CLASS-METHODS pump_map
      RETURNING
        VALUE(result) TYPE ty_t_map.

    "! The pump, written by custom-controls tools/pump-gltf.mjs
    CLASS-METHODS pump
      RETURNING
        VALUE(result) TYPE string.

ENDCLASS.


CLASS zcerp_cl_pm_equi_model IMPLEMENTATION.

  METHOD gltf.

    IF to_upper( type ) = c_type-pump.
      result = pump( ).
    ENDIF.

  ENDMETHOD.

  METHOD nodes.

    IF to_upper( type ) <> c_type-pump.
      RETURN.
    ENDIF.
    LOOP AT pump_map( ) INTO DATA(ls_map).
      IF ls_map-part_code = part_code.
        INSERT ls_map-node INTO TABLE result.
      ENDIF.
    ENDLOOP.

  ENDMETHOD.

  METHOD part_code.

    IF to_upper( type ) <> c_type-pump.
      RETURN.
    ENDIF.
    LOOP AT pump_map( ) INTO DATA(ls_map).
      IF ls_map-node = node.
        result = ls_map-part_code.
        RETURN.
      ENDIF.
    ENDLOOP.

  ENDMETHOD.

  METHOD pump_map.

    result = VALUE #( ( part_code = `0010` node = `Impeller` )
                      ( part_code = `0020` node = `Impeller_Housing` )
                      ( part_code = `0030` node = `Coupling` )
                      ( part_code = `0040` node = `Motor` )
                      ( part_code = `0040` node = `Motor_Feet` )
                      ( part_code = `0050` node = `Pump_Bracket` )
                      ( part_code = `0060` node = `Suction_Pipe` )
                      ( part_code = `0060` node = `Suction_Flange` )
                      ( part_code = `0070` node = `Discharge_Pipe` )
                      ( part_code = `0070` node = `Discharge_Flange` )
                      ( part_code = `0080` node = `Base` ) ).

  ENDMETHOD.

  METHOD pump.

    " custom-controls tools/pump-gltf.mjs - run it again rather than edit this by hand
    result = result && `{"asset":{"version":"2.0","generator":"custom-controls tools/pump-gltf.mjs"},"scene":0,"scenes":[{"n`
                    && `odes":[13]}],"nodes":[{"name":"Base","mesh":0,"scale":[1.2,0.08,0.5],"translation":[0,0.04,0]},{"nam`
                    && `e":"Motor","mesh":2,"rotation":[0,0,-0.7071068,0.7071068],"scale":[0.18,0.5,0.18],"translation":[-0.`.
    result = result && `25,0.33,0]},{"name":"Motor_Feet","mesh":0,"scale":[0.4,0.07,0.3],"translation":[-0.25,0.115,0]},{"na`
                    && `me":"Coupling","mesh":5,"rotation":[0,0,-0.7071068,0.7071068],"scale":[0.075,0.21,0.075],"translatio`
                    && `n":[0.105,0.33,0]},{"name":"Pump_Bracket","mesh":1,"scale":[0.2,0.13,0.25],"translation":[0.3,0.145,`.
    result = result && `0]},{"name":"Impeller","mesh":6,"rotation":[0,0,-0.7071068,0.7071068],"scale":[0.15,0.05,0.15],"tran`
                    && `slation":[0.3,0.33,0]},{"name":"Impeller_Housing","mesh":3,"rotation":[0,0,-0.7071068,0.7071068],"sc`
                    && `ale":[0.2,0.18,0.2],"translation":[0.3,0.33,0]},{"name":"Suction_Pipe","mesh":4,"rotation":[0,0,-0.7`.
    result = result && `071068,0.7071068],"scale":[0.06,0.13,0.06],"translation":[0.455,0.33,0]},{"name":"Suction_Flange","m`
                    && `esh":4,"rotation":[0,0,-0.7071068,0.7071068],"scale":[0.11,0.03,0.11],"translation":[0.535,0.33,0]},`
                    && `{"name":"Discharge_Pipe","mesh":4,"scale":[0.055,0.13,0.055],"translation":[0.3,0.595,0]},{"name":"D`.
    result = result && `ischarge_Flange","mesh":4,"scale":[0.1,0.03,0.1],"translation":[0.3,0.675,0]},{"name":"Motor_Unit","`
                    && `children":[1,2]},{"name":"Pump_Unit","children":[4,5,6,7,8,9,10]},{"name":"Pump","children":[0,11,3,`
                    && `12]}],"meshes":[{"name":"Box_Frame","primitives":[{"attributes":{"POSITION":0,"NORMAL":1},"indices":`.
    result = result && `2,"material":0}]},{"name":"Box_Cast","primitives":[{"attributes":{"POSITION":0,"NORMAL":1},"indices"`
                    && `:2,"material":2}]},{"name":"Cylinder_Motor","primitives":[{"attributes":{"POSITION":3,"NORMAL":4},"i`
                    && `ndices":5,"material":1}]},{"name":"Cylinder_Cast","primitives":[{"attributes":{"POSITION":3,"NORMAL"`.
    result = result && `:4},"indices":5,"material":2}]},{"name":"Cylinder_Steel","primitives":[{"attributes":{"POSITION":3,"`
                    && `NORMAL":4},"indices":5,"material":3}]},{"name":"Cylinder_Guard","primitives":[{"attributes":{"POSITI`
                    && `ON":3,"NORMAL":4},"indices":5,"material":4}]},{"name":"Cylinder_Bronze","primitives":[{"attributes":`.
    result = result && `{"POSITION":3,"NORMAL":4},"indices":5,"material":5}]}],"materials":[{"name":"Frame","pbrMetallicRoug`
                    && `hness":{"baseColorFactor":[0.16,0.17,0.19,1],"metallicFactor":0.4,"roughnessFactor":0.6}},{"name":"M`
                    && `otor","pbrMetallicRoughness":{"baseColorFactor":[0.04,0.22,0.55,1],"metallicFactor":0.3,"roughnessFa`.
    result = result && `ctor":0.45}},{"name":"Cast","pbrMetallicRoughness":{"baseColorFactor":[0.5,0.52,0.55,1],"metallicFac`
                    && `tor":0.6,"roughnessFactor":0.5}},{"name":"Steel","pbrMetallicRoughness":{"baseColorFactor":[0.72,0.7`
                    && `3,0.75,1],"metallicFactor":0.9,"roughnessFactor":0.3}},{"name":"Guard","pbrMetallicRoughness":{"base`.
    result = result && `ColorFactor":[0.95,0.55,0.04,1],"metallicFactor":0.1,"roughnessFactor":0.5}},{"name":"Bronze","pbrMe`
                    && `tallicRoughness":{"baseColorFactor":[0.7,0.45,0.2,1],"metallicFactor":0.8,"roughnessFactor":0.35}}],`
                    && `"accessors":[{"bufferView":0,"componentType":5126,"count":24,"type":"VEC3","min":[-0.5,-0.5,-0.5],"m`.
    result = result && `ax":[0.5,0.5,0.5]},{"bufferView":1,"componentType":5126,"count":24,"type":"VEC3"},{"bufferView":2,"c`
                    && `omponentType":5123,"count":36,"type":"SCALAR"},{"bufferView":3,"componentType":5126,"count":66,"type`
                    && `":"VEC3","min":[-1,-0.5,-1],"max":[1,0.5,1]},{"bufferView":4,"componentType":5126,"count":66,"type":`.
    result = result && `"VEC3"},{"bufferView":5,"componentType":5123,"count":192,"type":"SCALAR"}],"bufferViews":[{"buffer":`
                    && `0,"byteOffset":0,"byteLength":288,"target":34962},{"buffer":0,"byteOffset":288,"byteLength":288,"tar`
                    && `get":34962},{"buffer":0,"byteOffset":576,"byteLength":72,"target":34963},{"buffer":0,"byteOffset":64`.
    result = result && `8,"byteLength":792,"target":34962},{"buffer":0,"byteOffset":1440,"byteLength":792,"target":34962},{"`
                    && `buffer":0,"byteOffset":2232,"byteLength":384,"target":34963}],"buffers":[{"byteLength":2616,"uri":"d`
                    && `ata:application/octet-stream;base64,AAAAPwAAAL8AAAC/AAAAPwAAAD8AAAC/AAAAPwAAAD8AAAA/AAAAPwAAAL8AAAA/`.
    result = result && `AAAAvwAAAL8AAAC/AAAAvwAAAL8AAAA/AAAAvwAAAD8AAAA/AAAAvwAAAD8AAAC/AAAAvwAAAD8AAAC/AAAAvwAAAD8AAAA/AAAA`
                    && `PwAAAD8AAAA/AAAAPwAAAD8AAAC/AAAAvwAAAL8AAAC/AAAAPwAAAL8AAAC/AAAAPwAAAL8AAAA/AAAAvwAAAL8AAAA/AAAAvwAA`
                    && `AL8AAAA/AAAAPwAAAL8AAAA/AAAAPwAAAD8AAAA/AAAAvwAAAD8AAAA/AAAAvwAAAL8AAAC/AAAAvwAAAD8AAAC/AAAAPwAAAD8A`.
    result = result && `AAC/AAAAPwAAAL8AAAC/AACAPwAAAAAAAAAAAACAPwAAAAAAAAAAAACAPwAAAAAAAAAAAACAPwAAAAAAAAAAAACAvwAAAAAAAAAA`
                    && `AACAvwAAAAAAAAAAAACAvwAAAAAAAAAAAACAvwAAAAAAAAAAAAAAAAAAgD8AAAAAAAAAAAAAgD8AAAAAAAAAAAAAgD8AAAAAAAAA`
                    && `AAAAgD8AAAAAAAAAAAAAgL8AAAAAAAAAAAAAgL8AAAAAAAAAAAAAgL8AAAAAAAAAAAAAgL8AAAAAAAAAAAAAAAAAAIA/AAAAAAAA`.
    result = result && `AAAAAIA/AAAAAAAAAAAAAIA/AAAAAAAAAAAAAIA/AAAAAAAAAAAAAIC/AAAAAAAAAAAAAIC/AAAAAAAAAAAAAIC/AAAAAAAAAAAA`
                    && `AIC/AAABAAIAAAACAAMABAAFAAYABAAGAAcACAAJAAoACAAKAAsADAANAA4ADAAOAA8AEAARABIAEAASABMAFAAVABYAFAAWABcA`
                    && `AACAPwAAAL8AAAAAAACAPwAAAD8AAAAAXoNsPwAAAL8V78M+XoNsPwAAAD8V78M+8wQ1PwAAAL/zBDU/8wQ1PwAAAD/zBDU/Fe/D`.
    result = result && `PgAAAL9eg2w/Fe/DPgAAAD9eg2w/MjGNJAAAAL8AAIA/MjGNJAAAAD8AAIA/Fe/DvgAAAL9eg2w/Fe/DvgAAAD9eg2w/8wQ1vwAA`
                    && `AL/zBDU/8wQ1vwAAAD/zBDU/XoNsvwAAAL8V78M+XoNsvwAAAD8V78M+AACAvwAAAL8yMQ0lAACAvwAAAD8yMQ0lXoNsvwAAAL8V`
                    && `78O+XoNsvwAAAD8V78O+8wQ1vwAAAL/zBDW/8wQ1vwAAAD/zBDW/Fe/DvgAAAL9eg2y/Fe/DvgAAAD9eg2y/yslTpQAAAL8AAIC/`.
    result = result && `yslTpQAAAD8AAIC/Fe/DPgAAAL9eg2y/Fe/DPgAAAD9eg2y/8wQ1PwAAAL/zBDW/8wQ1PwAAAD/zBDW/XoNsPwAAAL8V78O+XoNs`
                    && `PwAAAD8V78O+AAAAAAAAAD8AAAAAAACAPwAAAD8AAAAAXoNsPwAAAD8V78M+8wQ1PwAAAD/zBDU/Fe/DPgAAAD9eg2w/MjGNJAAA`
                    && `AD8AAIA/Fe/DvgAAAD9eg2w/8wQ1vwAAAD/zBDU/XoNsvwAAAD8V78M+AACAvwAAAD8yMQ0lXoNsvwAAAD8V78O+8wQ1vwAAAD/z`.
    result = result && `BDW/Fe/DvgAAAD9eg2y/yslTpQAAAD8AAIC/Fe/DPgAAAD9eg2y/8wQ1PwAAAD/zBDW/XoNsPwAAAD8V78O+AAAAAAAAAL8AAAAA`
                    && `AACAPwAAAL8AAAAAXoNsPwAAAL8V78M+8wQ1PwAAAL/zBDU/Fe/DPgAAAL9eg2w/MjGNJAAAAL8AAIA/Fe/DvgAAAL9eg2w/8wQ1`
                    && `vwAAAL/zBDU/XoNsvwAAAL8V78M+AACAvwAAAL8yMQ0lXoNsvwAAAL8V78O+8wQ1vwAAAL/zBDW/Fe/DvgAAAL9eg2y/yslTpQAA`.
    result = result && `AL8AAIC/Fe/DPgAAAL9eg2y/8wQ1PwAAAL/zBDW/XoNsPwAAAL8V78O+AACAPwAAAAAAAAAAAACAPwAAAAAAAAAAXoNsPwAAAAAV`
                    && `78M+XoNsPwAAAAAV78M+8wQ1PwAAAADzBDU/8wQ1PwAAAADzBDU/Fe/DPgAAAABeg2w/Fe/DPgAAAABeg2w/MjGNJAAAAAAAAIA/`
                    && `MjGNJAAAAAAAAIA/Fe/DvgAAAABeg2w/Fe/DvgAAAABeg2w/8wQ1vwAAAADzBDU/8wQ1vwAAAADzBDU/XoNsvwAAAAAV78M+XoNs`.
    result = result && `vwAAAAAV78M+AACAvwAAAAAyMQ0lAACAvwAAAAAyMQ0lXoNsvwAAAAAV78O+XoNsvwAAAAAV78O+8wQ1vwAAAADzBDW/8wQ1vwAA`
                    && `AADzBDW/Fe/DvgAAAABeg2y/Fe/DvgAAAABeg2y/yslTpQAAAAAAAIC/yslTpQAAAAAAAIC/Fe/DPgAAAABeg2y/Fe/DPgAAAABe`
                    && `g2y/8wQ1PwAAAADzBDW/8wQ1PwAAAADzBDW/XoNsPwAAAAAV78O+XoNsPwAAAAAV78O+AAAAAAAAgD8AAAAAAAAAAAAAgD8AAAAA`.
    result = result && `AAAAAAAAgD8AAAAAAAAAAAAAgD8AAAAAAAAAAAAAgD8AAAAAAAAAAAAAgD8AAAAAAAAAAAAAgD8AAAAAAAAAAAAAgD8AAAAAAAAA`
                    && `AAAAgD8AAAAAAAAAAAAAgD8AAAAAAAAAAAAAgD8AAAAAAAAAAAAAgD8AAAAAAAAAAAAAgD8AAAAAAAAAAAAAgD8AAAAAAAAAAAAA`
                    && `gD8AAAAAAAAAAAAAgD8AAAAAAAAAAAAAgD8AAAAAAAAAAAAAgL8AAAAAAAAAAAAAgL8AAAAAAAAAAAAAgL8AAAAAAAAAAAAAgL8A`.
    result = result && `AAAAAAAAAAAAgL8AAAAAAAAAAAAAgL8AAAAAAAAAAAAAgL8AAAAAAAAAAAAAgL8AAAAAAAAAAAAAgL8AAAAAAAAAAAAAgL8AAAAA`
                    && `AAAAAAAAgL8AAAAAAAAAAAAAgL8AAAAAAAAAAAAAgL8AAAAAAAAAAAAAgL8AAAAAAAAAAAAAgL8AAAAAAAAAAAAAgL8AAAAAAAAA`
                    && `AAAAgL8AAAAAAAABAAIAAQADAAIAAgADAAQAAwAFAAQABAAFAAYABQAHAAYABgAHAAgABwAJAAgACAAJAAoACQALAAoACgALAAwA`.
    result = result && `CwANAAwADAANAA4ADQAPAA4ADgAPABAADwARABAAEAARABIAEQATABIAEgATABQAEwAVABQAFAAVABYAFQAXABYAFgAXABgAFwAZ`
                    && `ABgAGAAZABoAGQAbABoAGgAbABwAGwAdABwAHAAdAB4AHQAfAB4AHgAfAAAAHwABAAAAIAAiACEAIAAjACIAIAAkACMAIAAlACQA`
                    && `IAAmACUAIAAnACYAIAAoACcAIAApACgAIAAqACkAIAArACoAIAAsACsAIAAtACwAIAAuAC0AIAAvAC4AIAAwAC8AIAAhADAAMQAy`.
    result = result && `ADMAMQAzADQAMQA0ADUAMQA1ADYAMQA2ADcAMQA3ADgAMQA4ADkAMQA5ADoAMQA6ADsAMQA7ADwAMQA8AD0AMQA9AD4AMQA+AD8A`
                    && `MQA/AEAAMQBAAEEAMQBBADIA"}]}`.

  ENDMETHOD.

ENDCLASS.
