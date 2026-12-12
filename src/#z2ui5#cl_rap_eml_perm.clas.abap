"! GET PERMISSIONS in its dynamic form - this one statement and nothing
"! else. abaplint parses it since 2.120.125, so this file is checked in
"! full; its syntax was verified by the system test on an ABAP Cloud
"! system, 2026-11-17 (docs/system-test.md, 1). z2ui5_cl_rap_eml calls
"! it dynamically (cs_dynamic-permissions) inside a TRY: where it does not
"! activate, the floorplans only lose feature control.
CLASS /z2ui5/cl_rap_eml_perm DEFINITION
  PUBLIC
  FINAL
  CREATE PUBLIC.

  PUBLIC SECTION.

    "! the permissions of every line of operations: ENTITY_NAME, INSTANCES
    "! (TABLE FOR PERMISSIONS KEY), REQUEST (STRUCTURE FOR PERMISSIONS
    "! REQUEST), RESULTS (STRUCTURE FOR PERMISSIONS RESULT) - global,
    "! instance and static
    CLASS-METHODS get
      CHANGING
        operations TYPE abp_behv_permissions_tab
        failed     TYPE abp_behv_response_tab
        reported   TYPE abp_behv_response_tab.

  PROTECTED SECTION.
  PRIVATE SECTION.
ENDCLASS.



CLASS /z2ui5/cl_rap_eml_perm IMPLEMENTATION.

  METHOD get.
    GET PERMISSIONS OPERATIONS operations
      FAILED failed
      REPORTED reported.
  ENDMETHOD.

ENDCLASS.
