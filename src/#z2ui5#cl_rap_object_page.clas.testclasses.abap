" The steps of the object page that decide its sections and how a child of
" the record is read and written - on metadata and a record set by hand. No
" row is read: these run transpiled in CI (npm run unit) as well as in a
" system.
CLASS ltcl_object_page DEFINITION DEFERRED.
CLASS /z2ui5/cl_rap_object_page DEFINITION LOCAL FRIENDS ltcl_object_page.

CLASS ltcl_object_page DEFINITION FINAL
  FOR TESTING RISK LEVEL HARMLESS DURATION SHORT.

  PRIVATE SECTION.
    TYPES:
      BEGIN OF ty_s_travel,
        travelid   TYPE c LENGTH 8,
        traveluuid TYPE c LENGTH 32,
        status     TYPE c LENGTH 1,
      END OF ty_s_travel.
    TYPES ty_t_travel_rows TYPE STANDARD TABLE OF ty_s_travel WITH EMPTY KEY.

    DATA mo_cut TYPE REF TO /z2ui5/cl_rap_object_page.

    METHODS setup.

    "a #LINEITEM_REFERENCE section of the association _BOOKING
    METHODS booking_child
      RETURNING
        VALUE(result) TYPE /z2ui5/cl_rap_object_page=>ty_s_child.

    METHODS sections_from_facets       FOR TESTING RAISING cx_static_check.
    METHODS child_filter_by_condition  FOR TESTING RAISING cx_static_check.
    METHODS child_filter_by_keys       FOR TESTING RAISING cx_static_check.
    METHODS child_context_composition  FOR TESTING RAISING cx_static_check.
    METHODS child_context_association  FOR TESTING RAISING cx_static_check.
    METHODS child_context_of_a_child   FOR TESTING RAISING cx_static_check.
    METHODS own_keys                   FOR TESTING RAISING cx_static_check.
    METHODS identification_by_qualifier FOR TESTING RAISING cx_static_check.
    METHODS identification_section     FOR TESTING RAISING cx_static_check.
    METHODS hidden_by_annotation       FOR TESTING RAISING cx_static_check.
    METHODS action_entries_by_position FOR TESTING RAISING cx_static_check.
    METHODS action_button_type         FOR TESTING RAISING cx_static_check.
    METHODS record_actions             FOR TESTING RAISING cx_static_check.
    METHODS field_control_in_edit      FOR TESTING RAISING cx_static_check.
    METHODS disabled_actions           FOR TESTING RAISING cx_static_check.
    METHODS identification_entry_display FOR TESTING RAISING cx_static_check.
    METHODS path_sections              FOR TESTING RAISING cx_static_check.
    METHODS path_children              FOR TESTING RAISING cx_static_check.
    METHODS token_keys                 FOR TESTING RAISING cx_static_check.
    METHODS change_info_section        FOR TESTING RAISING cx_static_check.
    METHODS row_by_keys_and_index      FOR TESTING RAISING cx_static_check.
    METHODS field_message_of_record    FOR TESTING RAISING cx_static_check.
    METHODS dirty_only_with_changes    FOR TESTING RAISING cx_static_check.
    METHODS header_group_no_section    FOR TESTING RAISING cx_static_check.
    METHODS value_list_fields          FOR TESTING RAISING cx_static_check.
    METHODS micro_charts               FOR TESTING RAISING cx_static_check.

ENDCLASS.


CLASS ltcl_object_page IMPLEMENTATION.

  METHOD setup.

    mo_cut = NEW #( val = VALUE ty_s_travel( travelid   = '00000042'
                                             traveluuid = 'ABC123'
                                             status     = 'O' ) ).
    mo_cut->mv_entity_name = `Z_TRAVEL`.
    mo_cut->ms_caps-is_rap_bo = abap_true.
    mo_cut->ms_entity = VALUE #(
      name   = `Z_TRAVEL`
      keys   = VALUE #( ( `TRAVELID` ) )
      fields = VALUE #( ( name = `TRAVELID`   label = `Travel` is_key = abap_true )
                        ( name = `TRAVELUUID` label = `UUID`   is_hidden = abap_true )
                        ( name = `STATUS`     label = `Status`
                          field_groups = VALUE #( ( qualifier = `Basic` position = 10 ) ) ) )
      facets = VALUE #( ( id = `C1` type = `#COLLECTION` label = `General` position = 10 )
                        ( id = `F1` parent_id = `C1` type = `#FIELDGROUP_REFERENCE` target_qualifier = `Basic`
                          label = `Basic data` position = 20 )
                        ( id = `B1` type = `#LINEITEM_REFERENCE` target_element = `_BOOKING`
                          label = `Bookings` position = 30 )
                        "a table without an association has nothing to show
                        ( id = `X1` type = `#LINEITEM_REFERENCE` label = `Nothing` position = 40 ) )
      associations = VALUE #( ( name = `_BOOKING` target = `Z_BOOKING` is_composition = abap_true
                                conditions = VALUE #( ( local = `TRAVELUUID` target = `PARENTUUID` ) ) )
                              ( name = `_AGENCY` target = `Z_AGENCY`
                                conditions = VALUE #( ( local = `STATUS` target = `AGENCYSTATUS` ) ) ) ) ).

  ENDMETHOD.


  METHOD booking_child.
    result = VALUE #( section_id  = `B1`
                      component   = `SECTION_1`
                      association = `_BOOKING`
                      entity      = VALUE #( name   = `Z_BOOKING`
                                             keys   = VALUE #( ( `BOOKINGID` ) )
                                             fields = VALUE #( ( name = `BOOKINGID` )
                                                               ( name = `PARENTUUID` )
                                                               ( name = `TRAVELID` ) ) ) ).
  ENDMETHOD.


  METHOD sections_from_facets.

    DATA(lt_sections) = mo_cut->get_sections( ).

    cl_abap_unit_assert=>assert_equals( act = lines( lt_sections )
                                        exp = 3 ).
    cl_abap_unit_assert=>assert_equals( act = lt_sections[ 1 ]-type
                                        exp = `COLLECTION` ).
    "the field group sits in the collection
    cl_abap_unit_assert=>assert_equals( act = lt_sections[ 2 ]-type
                                        exp = `FIELDGROUP` ).
    cl_abap_unit_assert=>assert_equals( act = lt_sections[ 2 ]-parent_id
                                        exp = `C1` ).
    cl_abap_unit_assert=>assert_equals( act = lt_sections[ 3 ]-association
                                        exp = `_BOOKING` ).

  ENDMETHOD.


  METHOD child_filter_by_condition.

    "the ON condition: the child's PARENTUUID is this record's TRAVELUUID
    mo_cut->get_child_filter( EXPORTING is_child  = booking_child( )
                              IMPORTING et_values = DATA(lt_values) ).
    cl_abap_unit_assert=>assert_equals(
      act = lt_values
      exp = VALUE /z2ui5/cl_rap_floorplan=>ty_t_name_value( ( name = `PARENTUUID` value = `ABC123` ) ) ).

  ENDMETHOD.


  METHOD child_filter_by_keys.

    "no condition known: the keys of this record under the same names
    CLEAR mo_cut->ms_entity-associations.
    mo_cut->get_child_filter( EXPORTING is_child  = booking_child( )
                              IMPORTING et_values = DATA(lt_values) ).
    cl_abap_unit_assert=>assert_equals(
      act = lt_values
      exp = VALUE /z2ui5/cl_rap_floorplan=>ty_t_name_value( ( name = `TRAVELID` value = `00000042` ) ) ).

  ENDMETHOD.


  METHOD child_context_composition.

    "a child of the root: written through the root's BDEF, created under it
    DATA(ls_context) = mo_cut->get_child_context( `_BOOKING` ).
    cl_abap_unit_assert=>assert_equals( act = ls_context-bdef
                                        exp = `Z_TRAVEL` ).
    cl_abap_unit_assert=>assert_equals(
      act = ls_context-root_keys
      exp = VALUE /z2ui5/cl_rap_floorplan=>ty_t_name_value( ( name = `TRAVELID` value = `00000042` ) ) ).
    cl_abap_unit_assert=>assert_equals( act = ls_context-parent
                                        exp = `Z_TRAVEL` ).
    cl_abap_unit_assert=>assert_equals( act = ls_context-association
                                        exp = `_BOOKING` ).
    "the composition fills the field that points at the parent
    cl_abap_unit_assert=>assert_equals( act = ls_context-parent_fields
                                        exp = VALUE string_table( ( `PARENTUUID` ) ) ).

  ENDMETHOD.


  METHOD child_context_association.

    "an association that is no composition leads to an entity of its own -
    "and so does one the DDL source does not show
    cl_abap_unit_assert=>assert_initial( mo_cut->get_child_context( `_AGENCY` ) ).
    cl_abap_unit_assert=>assert_initial( mo_cut->get_child_context( `_UNKNOWN` ) ).

  ENDMETHOD.


  METHOD child_context_of_a_child.

    "a record that is a child itself passes its root on, not itself
    mo_cut->ms_context = VALUE #( bdef      = `Z_ROOT`
                                  root_keys = VALUE #( ( name = `ROOTID` value = `7` ) ) ).
    DATA(ls_context) = mo_cut->get_child_context( `_BOOKING` ).
    cl_abap_unit_assert=>assert_equals( act = ls_context-bdef
                                        exp = `Z_ROOT` ).
    cl_abap_unit_assert=>assert_equals(
      act = ls_context-root_keys
      exp = VALUE /z2ui5/cl_rap_floorplan=>ty_t_name_value( ( name = `ROOTID` value = `7` ) ) ).
    cl_abap_unit_assert=>assert_equals( act = ls_context-parent
                                        exp = `Z_TRAVEL` ).

  ENDMETHOD.


  METHOD field_message_of_record.

    " a message about a booking's STATUS does not mark the travel's STATUS;
    " one text for two fields marks both
    mo_cut->mt_messages = VALUE #( ( text = `Status of the booking` type = `error`
                                     fields = VALUE #( ( `STATUS` ) ) target = `Z_BOOKING` )
                                   ( text = `Enter a value` type = `warning`
                                     fields = VALUE #( ( `TRAVELID` ) ( `STATUS` ) ) target = `z_travel` ) ).
    cl_abap_unit_assert=>assert_equals( act = mo_cut->get_field_message( `STATUS` )-text
                                        exp = `Enter a value` ).
    cl_abap_unit_assert=>assert_equals( act = mo_cut->get_field_message( `TRAVELID` )-type
                                        exp = `warning` ).
    cl_abap_unit_assert=>assert_initial( mo_cut->get_field_message( `TRAVELUUID` ) ).

  ENDMETHOD.


  METHOD own_keys.
    cl_abap_unit_assert=>assert_equals(
      act = mo_cut->get_own_keys( )
      exp = VALUE /z2ui5/cl_rap_floorplan=>ty_t_name_value( ( name = `TRAVELID` value = `00000042` ) ) ).
  ENDMETHOD.


  METHOD identification_by_qualifier.

    " TRAVELID is unqualified and in Admin, STATUS in Admin only
    mo_cut->ms_entity-fields[ name = `TRAVELID` ]-is_identification = abap_true.
    mo_cut->ms_entity-fields[ name = `TRAVELID` ]-identifications = VALUE #(
      ( qualifier = `` position = 10 )
      ( qualifier = `Admin` position = 20 label = `Number` ) ).
    mo_cut->ms_entity-fields[ name = `STATUS` ]-identifications = VALUE #(
      ( qualifier = `Admin` position = 10 ) ).

    DATA(lt_header) = mo_cut->get_identification_fields( ).
    cl_abap_unit_assert=>assert_equals( act = lines( lt_header )
                                        exp = 1 ).
    cl_abap_unit_assert=>assert_equals( act = lt_header[ 1 ]-name
                                        exp = `TRAVELID` ).
    cl_abap_unit_assert=>assert_equals( act = lt_header[ 1 ]-label
                                        exp = `Travel` ).

    " the qualifier's entries by their position, with their labels
    DATA(lt_admin) = mo_cut->get_identification_fields( `Admin` ).
    cl_abap_unit_assert=>assert_equals( act = lines( lt_admin )
                                        exp = 2 ).
    cl_abap_unit_assert=>assert_equals( act = lt_admin[ 1 ]-name
                                        exp = `STATUS` ).
    cl_abap_unit_assert=>assert_equals( act = lt_admin[ 2 ]-label
                                        exp = `Number` ).

    " a qualifier without fields has none - no fallback
    cl_abap_unit_assert=>assert_initial( mo_cut->get_identification_fields( `Other` ) ).

  ENDMETHOD.


  METHOD identification_section.

    " a #IDENTIFICATION_REFERENCE with targetQualifier is a section of
    " that qualifier's fields - one without any fields is none
    mo_cut->ms_entity-fields[ name = `STATUS` ]-identifications = VALUE #(
      ( qualifier = `Admin` position = 10 ) ).
    mo_cut->ms_entity-facets = VALUE #(
      ( id = `I1` type = `#IDENTIFICATION_REFERENCE` target_qualifier = `Admin` label = `Admin` position = 10 )
      ( id = `I2` type = `#IDENTIFICATION_REFERENCE` target_qualifier = `Empty` label = `Empty` position = 20 ) ).

    DATA(lt_sections) = mo_cut->get_sections( ).
    READ TABLE lt_sections INTO DATA(ls_admin) WITH KEY id = `I1`.
    cl_abap_unit_assert=>assert_subrc( ).
    cl_abap_unit_assert=>assert_equals( act = ls_admin-type
                                        exp = `IDENTIFICATION` ).
    cl_abap_unit_assert=>assert_equals( act = ls_admin-field_group
                                        exp = `Admin` ).
    cl_abap_unit_assert=>assert_false( xsdbool( line_exists( lt_sections[ id = `I2` ] ) ) ).

  ENDMETHOD.


  METHOD hidden_by_annotation.

    cl_abap_unit_assert=>assert_false( mo_cut->is_hidden_by_annotation( `` ) ).
    cl_abap_unit_assert=>assert_true( mo_cut->is_hidden_by_annotation( `TRUE` ) ).
    " a field decides by its value - without a record it hides nothing
    cl_abap_unit_assert=>assert_false( mo_cut->is_hidden_by_annotation( `STATUS` ) ).
    cl_abap_unit_assert=>assert_false( mo_cut->is_hidden_by_annotation(
      value = `STATUS`
      row   = VALUE ty_s_travel( status = 'O' ) ) ).
    cl_abap_unit_assert=>assert_true( mo_cut->is_hidden_by_annotation(
      value = `STATUS`
      row   = VALUE ty_s_travel( status = 'X' ) ) ).
    cl_abap_unit_assert=>assert_false( mo_cut->is_hidden_by_annotation(
      value = `UNKNOWN`
      row   = VALUE ty_s_travel( status = 'X' ) ) ).

  ENDMETHOD.


  METHOD action_entries_by_position.

    DATA(lt_entries) = mo_cut->get_action_entries(
      it_actions = VALUE #( ( name = `LAST`   position = 30 source = `IDENTIFICATION` )
                            ( name = `ACCEPT` position = 10 source = `IDENTIFICATION` group_id = `STATUS` )
                            ( name = `REJECT` position = 20 source = `IDENTIFICATION` group_id = `STATUS` )
                            ( name = `FIRST`  position = 5  source = `IDENTIFICATION` )
                            "a group nobody declared - the action stands alone
                            ( name = `ALONE`  position = 40 source = `IDENTIFICATION` group_id = `NONE` ) )
      it_groups  = VALUE #( ( id = `STATUS` label = `Status` position = 20 source = `IDENTIFICATION` )
                            "a group without actions shows nothing
                            ( id = `EMPTY`  label = `Empty`  position = 1  source = `IDENTIFICATION` ) ) ).

    cl_abap_unit_assert=>assert_equals( act = lines( lt_entries )
                                        exp = 4 ).
    cl_abap_unit_assert=>assert_equals( act = lt_entries[ 1 ]-action-name
                                        exp = `FIRST` ).
    cl_abap_unit_assert=>assert_equals( act = lt_entries[ 2 ]-group-id
                                        exp = `STATUS` ).
    cl_abap_unit_assert=>assert_equals( act = lines( lt_entries[ 2 ]-items )
                                        exp = 2 ).
    cl_abap_unit_assert=>assert_equals( act = lt_entries[ 3 ]-action-name
                                        exp = `LAST` ).
    cl_abap_unit_assert=>assert_equals( act = lt_entries[ 4 ]-action-name
                                        exp = `ALONE` ).

  ENDMETHOD.


  METHOD action_button_type.

    cl_abap_unit_assert=>assert_equals(
      act = mo_cut->get_action_button_type( VALUE #( name = `A` criticality = `3` ) )
      exp = `Accept` ).
    cl_abap_unit_assert=>assert_equals(
      act = mo_cut->get_action_button_type( VALUE #( name = `A` criticality = `NEGATIVE` ) )
      exp = `Reject` ).
    " a field: its value in the record, Default without one
    cl_abap_unit_assert=>assert_equals(
      act = mo_cut->get_action_button_type( VALUE #( name = `A` criticality = `STATUS` ) )
      exp = `Default` ).
    cl_abap_unit_assert=>assert_equals(
      act = mo_cut->get_action_button_type( is_action = VALUE #( name = `A` criticality = `STATUS` )
                                            row       = VALUE ty_s_travel( status = '2' ) )
      exp = `Emphasized` ).

  ENDMETHOD.


  METHOD record_actions.

    " the header's and the sections' actions - not the list's, no navigation
    mo_cut->ms_entity-actions = VALUE #(
      ( name = `HEADER`  source = `IDENTIFICATION` )
      ( name = `SECTION` source = `IDENTIFICATION` qualifier = `Admin` )
      ( name = `GROUP`   source = `FIELDGROUP` qualifier = `Basic` )
      ( name = `LIST`    source = `LINEITEM` )
      ( name = `INTENT~X~Y` source = `IDENTIFICATION` semantic_object = `X` ) ).

    DATA(lt_actions) = mo_cut->get_record_actions( ).
    cl_abap_unit_assert=>assert_equals( act = lines( lt_actions )
                                        exp = 3 ).
    cl_abap_unit_assert=>assert_false( xsdbool( line_exists( lt_actions[ name = `LIST` ] ) ) ).

    " no business object - no actions
    mo_cut->ms_caps-is_rap_bo = abap_false.
    cl_abap_unit_assert=>assert_initial( mo_cut->get_record_actions( ) ).

  ENDMETHOD.


  METHOD field_control_in_edit.

    "the static and instance field control of GET PERMISSIONS
    mo_cut->ms_perm = VALUE #( can_update = abap_true
                               fields     = VALUE #( ( name = `STATUS` mandatory = abap_true ) ) ).
    DATA(ls_status) = mo_cut->get_field_for_edit( mo_cut->ms_entity-fields[ name = `STATUS` ] ).
    cl_abap_unit_assert=>assert_true( ls_status-is_mandatory ).
    cl_abap_unit_assert=>assert_false( ls_status-is_readonly ).
    "a key is changed on create only
    cl_abap_unit_assert=>assert_true( mo_cut->get_field_for_edit( mo_cut->ms_entity-fields[ name = `TRAVELID` ] )-is_readonly ).
    mo_cut->mv_is_create = abap_true.
    cl_abap_unit_assert=>assert_false( mo_cut->get_field_for_edit( mo_cut->ms_entity-fields[ name = `TRAVELID` ] )-is_readonly ).

    "a mandatory field without a value is missing, the record's is set
    cl_abap_unit_assert=>assert_initial( mo_cut->get_missing_fields( ) ).
    mo_cut->ms_perm-fields = VALUE #( ( name = `TRAVELUUID` mandatory = abap_true )
                                      ( name = `STATUS` read_only = abap_true mandatory = abap_true ) ).
    cl_abap_unit_assert=>assert_initial( mo_cut->get_missing_fields( ) ).

  ENDMETHOD.


  METHOD disabled_actions.

    mo_cut->ms_perm-actions = VALUE #( ( name = `ACCEPTTRAVEL` enabled = abap_false )
                                       ( name = `REJECTTRAVEL` enabled = abap_true ) ).
    DATA(lt_disabled) = mo_cut->get_disabled_actions( VALUE #( ( name = `acceptTravel` )
                                                               ( name = `rejectTravel` )
                                                               ( name = `copyTravel` ) ) ).
    cl_abap_unit_assert=>assert_equals( exp = VALUE string_table( ( `acceptTravel` ) )
                                        act = lt_disabled ).

  ENDMETHOD.


  METHOD identification_entry_display.

    " the entry's criticality and importance travel with the field; a
    " hidden: #(Field) entry is left out when the record's field is true
    mo_cut->ms_entity-fields[ name = `TRAVELID` ]-is_identification = abap_true.
    mo_cut->ms_entity-fields[ name = `TRAVELID` ]-identifications = VALUE #(
      ( qualifier = `` position = 10 criticality = `3` importance = `LOW` ) ).
    mo_cut->ms_entity-fields[ name = `STATUS` ]-identifications = VALUE #(
      ( qualifier = `Admin` position = 10 hidden = `STATUS` ) ).

    DATA(lt_header) = mo_cut->get_identification_fields( ).
    cl_abap_unit_assert=>assert_equals( act = lt_header[ 1 ]-entry_criticality
                                        exp = `3` ).
    cl_abap_unit_assert=>assert_equals( act = lt_header[ 1 ]-entry_importance
                                        exp = `LOW` ).
    " STATUS 'O' shows it, 'X' hides it
    cl_abap_unit_assert=>assert_equals( act = lines( mo_cut->get_identification_fields( `Admin` ) )
                                        exp = 1 ).
    ASSIGN mo_cut->ms_data->* TO FIELD-SYMBOL(<ls_record>).
    ASSIGN COMPONENT `STATUS` OF STRUCTURE <ls_record> TO FIELD-SYMBOL(<lv_status>).
    <lv_status> = 'X'.
    cl_abap_unit_assert=>assert_initial( mo_cut->get_identification_fields( `Admin` ) ).

  ENDMETHOD.


  METHOD path_sections.

    "a field group facet whose only content is a MultiInput of a 1:n child
    "is a section - without it, none
    APPEND VALUE #( id = `T1` type = `#FIELDGROUP_REFERENCE` target_qualifier = `Tags`
                    label = `Tags` position = 50 ) TO mo_cut->ms_entity-facets.
    DATA(lt_before) = mo_cut->get_sections( ).
    cl_abap_unit_assert=>assert_false( xsdbool( line_exists( lt_before[ id = `T1` ] ) ) ).
    mo_cut->ms_entity-path_fields = VALUE #( ( path        = `_TAGS.TAGID`
                                               association = `_TAGS`
                                               element     = `TAGID`
                                               source      = `FIELDGROUP`
                                               qualifier   = `Tags` ) ).
    DATA(lt_sections) = mo_cut->get_sections( ).
    cl_abap_unit_assert=>assert_true( xsdbool( line_exists( lt_sections[ id = `T1` type = `FIELDGROUP` ] ) ) ).

  ENDMETHOD.


  METHOD path_children.

    DATA(ls_path) = VALUE /z2ui5/cl_rap_object_page=>ty_s_path_child(
      component  = `PATH_1`
      field      = VALUE #( association = `_BOOKING` element = `BOOKINGID` source = `FIELDGROUP` qualifier = `Basic` )
      entity     = booking_child( )-entity
      can_create = abap_true ).
    mo_cut->mt_path = VALUE #( ( ls_path )
                               ( component = `PATH_2`
                                 field     = VALUE #( source = `IDENTIFICATION` qualifier = `Basic` ) ) ).

    DATA(lt_children) = mo_cut->get_path_children( source    = `FIELDGROUP`
                                                   qualifier = `Basic` ).
    cl_abap_unit_assert=>assert_equals( exp = 1 act = lines( lt_children ) ).
    cl_abap_unit_assert=>assert_equals( exp = `PATH_1` act = lt_children[ 1 ]-component ).

    "read and written like a table of the association: its ON condition
    DATA(ls_child) = mo_cut->get_path_as_child( ls_path ).
    cl_abap_unit_assert=>assert_equals( exp = `_BOOKING` act = ls_child-association ).
    cl_abap_unit_assert=>assert_true( ls_child-can_create ).
    mo_cut->get_child_filter( EXPORTING is_child  = ls_child
                              IMPORTING et_values = DATA(lt_values) ).
    cl_abap_unit_assert=>assert_equals(
      act = lt_values
      exp = VALUE /z2ui5/cl_rap_floorplan=>ty_t_name_value( ( name = `PARENTUUID` value = `ABC123` ) ) ).

  ENDMETHOD.


  METHOD token_keys.

    "a token's key holds the child's key values - and gives them back
    DATA(lv_key) = mo_cut->get_token_key( it_keys = VALUE #( ( `TRAVELID` ) ( `STATUS` ) )
                                          row     = VALUE ty_s_travel( travelid = '00000042'
                                                                       status   = 'O' ) ).
    cl_abap_unit_assert=>assert_equals( exp = `00000042|O` act = lv_key ).
    cl_abap_unit_assert=>assert_equals(
      exp = VALUE /z2ui5/cl_rap_floorplan=>ty_t_name_value( ( name = `TRAVELID` value = `00000042` )
                                                           ( name = `STATUS`   value = `O` ) )
      act = mo_cut->get_token_keys( it_keys = VALUE #( ( `TRAVELID` ) ( `STATUS` ) )
                                    key     = lv_key ) ).

  ENDMETHOD.


  METHOD change_info_section.

    "the administrative fields - a section of their own at the end
    mo_cut->ms_entity-fields = VALUE #( BASE mo_cut->ms_entity-fields
      ( name = `CREATEDBY` label = `Created by` admin_field = `CREATED_BY` is_hidden = abap_true )
      ( name = `CHANGEDAT` label = `Changed at` admin_field = `LAST_CHANGED_AT` is_hidden = abap_true ) ).
    DATA(lt_sections) = mo_cut->get_sections( ).
    DATA(ls_last) = lt_sections[ lines( lt_sections ) ].
    cl_abap_unit_assert=>assert_equals( exp = /z2ui5/cl_rap_object_page=>cs_section_id-change_info
                                        act = ls_last-id ).
    cl_abap_unit_assert=>assert_equals( exp = `ADMIN` act = ls_last-type ).
    cl_abap_unit_assert=>assert_equals( exp = 2 act = lines( mo_cut->get_admin_fields( ) ) ).

    "one of them in a field group already - no second place
    mo_cut->ms_entity-fields[ name = `CREATEDBY` ]-field_groups = VALUE #( ( qualifier = `Admin` ) ).
    cl_abap_unit_assert=>assert_initial( mo_cut->get_admin_fields( ) ).
    "and none on create
    CLEAR mo_cut->ms_entity-fields[ name = `CREATEDBY` ]-field_groups.
    mo_cut->mv_is_create = abap_true.
    cl_abap_unit_assert=>assert_initial( mo_cut->get_admin_fields( ) ).

  ENDMETHOD.

  METHOD row_by_keys_and_index.

    "two new rows share their initial keys - the position decides
    DATA(lt_rows) = VALUE ty_t_travel_rows( ( travelid = '' status = 'A' )
                                            ( travelid = '' status = 'B' )
                                            ( travelid = '00000042' status = 'C' ) ).
    DATA(lt_keys) = VALUE string_table( ( `TRAVELID` ) ).
    DATA lr_row TYPE REF TO data.
    FIELD-SYMBOLS <ls_row> TYPE ty_s_travel.

    lr_row = mo_cut->find_row_by_keys( data       = REF #( lt_rows )
                                       key_fields = lt_keys
                                       key_values = VALUE #( ( `` ) )
                                       index      = 2 ).
    ASSIGN lr_row->* TO <ls_row>.
    cl_abap_unit_assert=>assert_equals( exp = 'B' act = <ls_row>-status ).

    "no index, or one whose row has other keys: the first with the keys
    lr_row = mo_cut->find_row_by_keys( data       = REF #( lt_rows )
                                       key_fields = lt_keys
                                       key_values = VALUE #( ( `` ) ) ).
    ASSIGN lr_row->* TO <ls_row>.
    cl_abap_unit_assert=>assert_equals( exp = 'A' act = <ls_row>-status ).
    lr_row = mo_cut->find_row_by_keys( data       = REF #( lt_rows )
                                       key_fields = lt_keys
                                       key_values = VALUE #( ( `` ) )
                                       index      = 3 ).
    ASSIGN lr_row->* TO <ls_row>.
    cl_abap_unit_assert=>assert_equals( exp = 'A' act = <ls_row>-status ).

  ENDMETHOD.

  METHOD dirty_only_with_changes.

    FIELD-SYMBOLS <lv_status> TYPE any.

    CREATE DATA mo_cut->ms_data_backup LIKE mo_cut->ms_data->*.
    mo_cut->ms_data_backup->* = mo_cut->ms_data->*.

    "display mode loses nothing
    cl_abap_unit_assert=>assert_false( mo_cut->is_dirty( ) ).
    mo_cut->mv_editable = abap_true.
    cl_abap_unit_assert=>assert_false( mo_cut->is_dirty( ) ).

    "a field changed on the page
    ASSIGN COMPONENT `STATUS` OF STRUCTURE mo_cut->ms_data->* TO <lv_status>.
    <lv_status> = 'X'.
    cl_abap_unit_assert=>assert_true( mo_cut->is_dirty( ) ).
    mo_cut->ms_data_backup->* = mo_cut->ms_data->*.
    cl_abap_unit_assert=>assert_false( mo_cut->is_dirty( ) ).

    "a child write waiting for Save
    APPEND VALUE #( component = `SECTION_1` operation = `DELETE` ) TO mo_cut->mt_pending.
    cl_abap_unit_assert=>assert_true( mo_cut->is_dirty( ) ).
    CLEAR mo_cut->mt_pending.
    mo_cut->mv_children_changed = abap_true.
    cl_abap_unit_assert=>assert_true( mo_cut->is_dirty( ) ).

  ENDMETHOD.

  METHOD header_group_no_section.

    "a field group only a header facet names stays in the header
    APPEND VALUE #( name = `AGENCY` label = `Agency`
                    field_groups = VALUE #( ( qualifier = `Hdr` position = 10 ) ) ) TO mo_cut->ms_entity-fields.
    APPEND VALUE #( id = `H1` type = `#FIELDGROUP_REFERENCE` target_qualifier = `Hdr` purpose = `#HEADER` )
      TO mo_cut->ms_entity-facets.
    DATA(lt_sections) = mo_cut->get_sections( ).
    cl_abap_unit_assert=>assert_false( xsdbool( line_exists( lt_sections[ field_group = `Hdr` ] ) ) ).
    cl_abap_unit_assert=>assert_equals( act = lines( lt_sections )
                                        exp = 3 ).

    "without any facet every field group is a section
    CLEAR mo_cut->ms_entity-facets.
    lt_sections = mo_cut->get_sections( ).
    cl_abap_unit_assert=>assert_true( xsdbool( line_exists( lt_sections[ field_group = `Hdr` ] ) ) ).
    cl_abap_unit_assert=>assert_true( xsdbool( line_exists( lt_sections[ field_group = `Basic` ] ) ) ).

  ENDMETHOD.

  METHOD value_list_fields.

    "a dropdown whose entries depend on STATUS (FILTER) - and one RESULT
    "binding and a constant, which name no field of the record
    mo_cut->ms_entity-fields = VALUE #(
      ( name = `TRAVELID` is_key = abap_true )
      ( name = `STATUS` )
      ( name       = `TRAVELUUID`
        value_help = VALUE #( entity_name        = `Z_VH`
                              element            = `ID`
                              is_dropdown        = abap_true
                              additional_binding = VALUE #(
                                ( element = `STATE` local_element = `Status` usage = `#FILTER` )
                                ( element = `NAME`  local_element = `TravelId` usage = `#RESULT` )
                                ( element = `KIND`  local_constant = `A` ) ) ) ) ).

    cl_abap_unit_assert=>assert_equals( act = mo_cut->get_value_list_fields( mo_cut->ms_entity-fields )
                                        exp = VALUE string_table( ( `STATUS` ) ) ).

    "the key changes with the value - the dropdowns are read again then
    DATA(ls_record) = VALUE ty_s_travel( travelid = '1' status = 'O' ).
    DATA(lv_open) = mo_cut->get_value_list_key( it_fields = mo_cut->ms_entity-fields
                                                record    = ls_record ).
    ls_record-travelid = '2'.
    cl_abap_unit_assert=>assert_equals( act = mo_cut->get_value_list_key( it_fields = mo_cut->ms_entity-fields
                                                                          record    = ls_record )
                                        exp = lv_open ).
    ls_record-status = 'A'.
    cl_abap_unit_assert=>assert_differs( act = mo_cut->get_value_list_key( it_fields = mo_cut->ms_entity-fields
                                                                           record    = ls_record )
                                         exp = lv_open ).

  ENDMETHOD.

  METHOD micro_charts.

    " which chart gets a micro chart where - the XML it renders needs the
    " core's context class, which is not transpiled here
    TYPES:
      BEGIN OF ty_s_point,
        dim    TYPE c LENGTH 4,
        amount TYPE i,
        target TYPE i,
        crit   TYPE i,
      END OF ty_s_point.
    TYPES ty_t_point TYPE STANDARD TABLE OF ty_s_point WITH EMPTY KEY.

    DATA(ls_entity) = VALUE /z2ui5/cl_rap_util=>ty_s_entity_info(
      fields = VALUE #( ( name = `AMOUNT` datapoint_target_field = `TARGET` datapoint_crit_field = `CRIT` )
                        ( name = `TARGET` )
                        ( name = `DIM` ) ) ).
    DATA(lr_record) = NEW ty_s_point( dim = 'A' amount = 40 target = 50 crit = 2 ).
    DATA(lr_rows) = NEW ty_t_point( ( dim = 'A' amount = 10 crit = 3 )
                                    ( dim = 'B' amount = 20 crit = 1 ) ).

    "one record, or the row of a table cell
    cl_abap_unit_assert=>assert_true( mo_cut->render_micro_chart(
        io_parent = /z2ui5/cl_ui5_view_builder=>factory( )
        is_chart  = VALUE #( chart_type = `#BULLET` measures = VALUE #( ( `AMOUNT` ) ) )
        is_entity = ls_entity
        record    = lr_record ) ).
    cl_abap_unit_assert=>assert_true( mo_cut->render_micro_chart(
        io_parent  = /z2ui5/cl_ui5_view_builder=>factory( )
        is_chart   = VALUE #( chart_type = `#DONUT` measures = VALUE #( ( `AMOUNT` ) ) )
        is_entity  = ls_entity
        is_binding = abap_true ) ).
    "rows
    cl_abap_unit_assert=>assert_true( mo_cut->render_micro_chart(
        io_parent = /z2ui5/cl_ui5_view_builder=>factory( )
        is_chart  = VALUE #( chart_type = `#BAR_STACKED` measures = VALUE #( ( `AMOUNT` ) ) )
        is_entity = ls_entity
        rows      = lr_rows ) ).

    "none for a chart type without one, for rows in a cell, for a record
    "chart without its record, for an unknown measure
    cl_abap_unit_assert=>assert_false( mo_cut->render_micro_chart(
        io_parent = /z2ui5/cl_ui5_view_builder=>factory( )
        is_chart  = VALUE #( chart_type = `#SCATTER` measures = VALUE #( ( `AMOUNT` ) ) )
        is_entity = ls_entity
        rows      = lr_rows ) ).
    cl_abap_unit_assert=>assert_false( mo_cut->render_micro_chart(
        io_parent  = /z2ui5/cl_ui5_view_builder=>factory( )
        is_chart   = VALUE #( chart_type = `#COLUMN` measures = VALUE #( ( `AMOUNT` ) ) )
        is_entity  = ls_entity
        is_binding = abap_true ) ).
    cl_abap_unit_assert=>assert_false( mo_cut->render_micro_chart(
        io_parent = /z2ui5/cl_ui5_view_builder=>factory( )
        is_chart  = VALUE #( chart_type = `#BULLET` measures = VALUE #( ( `AMOUNT` ) ) )
        is_entity = ls_entity ) ).
    cl_abap_unit_assert=>assert_false( mo_cut->render_micro_chart(
        io_parent = /z2ui5/cl_ui5_view_builder=>factory( )
        is_chart  = VALUE #( chart_type = `#BULLET` measures = VALUE #( ( `OTHER` ) ) )
        is_entity = ls_entity
        record    = lr_record ) ).

  ENDMETHOD.

ENDCLASS.
