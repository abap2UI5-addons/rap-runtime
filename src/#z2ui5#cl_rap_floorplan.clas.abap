"! What every floorplan of the addon shares: reading rows of a CDS entity,
"! the filter and search syntax, the control for a field, calling and
"! applying a value help, writing through RAP (or a database table), the
"! texts and the extension points (z2ui5_if_rap_ext).
"!
"! Everything here is PROTECTED and therefore part of the escape hatch: a
"! subclass of any floorplan can call or redefine it. The floorplans keep
"! their own steps (render_page, load_data, ...) - this class only holds
"! what used to be copied between them.
CLASS /z2ui5/cl_rap_floorplan DEFINITION
  PUBLIC
  CREATE PROTECTED.

  PUBLIC SECTION.

    CONSTANTS:
      BEGIN OF cs_floorplan,
        list_report   TYPE string VALUE `LIST_REPORT`,
        worklist      TYPE string VALUE `WORKLIST`,
        object_page   TYPE string VALUE `OBJECT_PAGE`,
        value_help    TYPE string VALUE `VALUE_HELP`,
        action_dialog TYPE string VALUE `ACTION_DIALOG`,
        overview_page TYPE string VALUE `OVERVIEW_PAGE`,
        "added 2026-10, third round: the tree and the flexible column
        "layout (z2ui5_cl_rap_tree, z2ui5_cl_rap_fcl)
        tree          TYPE string VALUE `TREE`,
        fcl           TYPE string VALUE `FCL`,
      END OF cs_floorplan.

    " The keys of get_text( ) - z2ui5_if_rap_ext~get_text translates them
    CONSTANTS:
      BEGIN OF cs_text,
        create         TYPE string VALUE `CREATE`,
        edit           TYPE string VALUE `EDIT`,
        delete         TYPE string VALUE `DELETE`,
        save           TYPE string VALUE `SAVE`,
        cancel         TYPE string VALUE `CANCEL`,
        ok             TYPE string VALUE `OK`,
        go             TYPE string VALUE `GO`,
        refresh        TYPE string VALUE `REFRESH`,
        search         TYPE string VALUE `SEARCH`,
        yes            TYPE string VALUE `YES`,
        no             TYPE string VALUE `NO`,
        all            TYPE string VALUE `ALL`,
        general        TYPE string VALUE `GENERAL`,
        items          TYPE string VALUE `ITEMS`,
        saved          TYPE string VALUE `SAVED`,
        deleted        TYPE string VALUE `DELETED`,
        refreshed      TYPE string VALUE `REFRESHED`,
        action_done    TYPE string VALUE `ACTION_DONE`,
        required       TYPE string VALUE `REQUIRED`,
        read_only      TYPE string VALUE `READ_ONLY`,
        load_error     TYPE string VALUE `LOAD_ERROR`,
        no_selection   TYPE string VALUE `NO_SELECTION`,
        filter_hint    TYPE string VALUE `FILTER_HINT`,
        create_title   TYPE string VALUE `CREATE_TITLE`,
        sort           TYPE string VALUE `SORT`,
        more           TYPE string VALUE `MORE`,
        "added 2026-10
        no_authority   TYPE string VALUE `NO_AUTHORITY`,
        locked         TYPE string VALUE `LOCKED`,
        changed        TYPE string VALUE `CHANGED`,
        discard_draft  TYPE string VALUE `DISCARD_DRAFT`,
        no_launchpad   TYPE string VALUE `NO_LAUNCHPAD`,
        not_found      TYPE string VALUE `NOT_FOUND`,
        export         TYPE string VALUE `EXPORT`,
        copy_link      TYPE string VALUE `COPY_LINK`,
        link_copied    TYPE string VALUE `LINK_COPIED`,
        standard       TYPE string VALUE `STANDARD`,
        save_view      TYPE string VALUE `SAVE_VIEW`,
        delete_view    TYPE string VALUE `DELETE_VIEW`,
        view_name      TYPE string VALUE `VIEW_NAME`,
        as_default     TYPE string VALUE `AS_DEFAULT`,
        view_saved     TYPE string VALUE `VIEW_SAVED`,
        columns        TYPE string VALUE `COLUMNS`,
        "added 2026-10, third round (RAP behaviour and draft)
        resume_draft   TYPE string VALUE `RESUME_DRAFT`,
        keep_draft     TYPE string VALUE `KEEP_DRAFT`,
        leave_draft    TYPE string VALUE `LEAVE_DRAFT`,
        own_draft      TYPE string VALUE `OWN_DRAFT`,
        "&1 is the user
        locked_by      TYPE string VALUE `LOCKED_BY`,
        editing_status TYPE string VALUE `EDITING_STATUS`,
        own_drafts     TYPE string VALUE `OWN_DRAFTS`,
        locked_other   TYPE string VALUE `LOCKED_OTHER`,
        unchanged      TYPE string VALUE `UNCHANGED`,
        not_allowed    TYPE string VALUE `NOT_ALLOWED`,
        field_read_only TYPE string VALUE `FIELD_READ_ONLY`,
        "added 2026-10, third round (messages, files)
        messages       TYPE string VALUE `MESSAGES`,
        close          TYPE string VALUE `CLOSE`,
        "&1 is the limit in KB
        file_too_large TYPE string VALUE `FILE_TOO_LARGE`,
        file_type      TYPE string VALUE `FILE_TYPE`,
        file_empty     TYPE string VALUE `FILE_EMPTY`,
        upload         TYPE string VALUE `UPLOAD`,
        download       TYPE string VALUE `DOWNLOAD`,
        no_file        TYPE string VALUE `NO_FILE`,
        file_uploaded  TYPE string VALUE `FILE_UPLOADED`,
        "added 2026-10, third round (filter bar, table, views)
        adapt_filters  TYPE string VALUE `ADAPT_FILTERS`,
        define_conditions TYPE string VALUE `DEFINE_CONDITIONS`,
        include        TYPE string VALUE `INCLUDE`,
        exclude        TYPE string VALUE `EXCLUDE`,
        add_condition  TYPE string VALUE `ADD_CONDITION`,
        op_eq          TYPE string VALUE `OP_EQ`,
        op_ne          TYPE string VALUE `OP_NE`,
        op_bt          TYPE string VALUE `OP_BT`,
        op_gt          TYPE string VALUE `OP_GT`,
        op_ge          TYPE string VALUE `OP_GE`,
        op_lt          TYPE string VALUE `OP_LT`,
        op_le          TYPE string VALUE `OP_LE`,
        op_contains    TYPE string VALUE `OP_CONTAINS`,
        op_starts      TYPE string VALUE `OP_STARTS`,
        op_ends        TYPE string VALUE `OP_ENDS`,
        op_empty       TYPE string VALUE `OP_EMPTY`,
        move_up        TYPE string VALUE `MOVE_UP`,
        move_down      TYPE string VALUE `MOVE_DOWN`,
        width          TYPE string VALUE `WIDTH`,
        group_by       TYPE string VALUE `GROUP_BY`,
        public         TYPE string VALUE `PUBLIC`,
        auto_apply     TYPE string VALUE `AUTO_APPLY`,
        press_go       TYPE string VALUE `PRESS_GO`,
        remove         TYPE string VALUE `REMOVE`,
        "added 2026-10, third round (object page)
        change_info    TYPE string VALUE `CHANGE_INFO`,
        change_docs    TYPE string VALUE `CHANGE_DOCS`,
        "added 2026-10, third round (tree, analytical list, column layout)
        expand_all     TYPE string VALUE `EXPAND_ALL`,
        collapse_all   TYPE string VALUE `COLLAPSE_ALL`,
        create_child   TYPE string VALUE `CREATE_CHILD`,
        total          TYPE string VALUE `TOTAL`,
        full_screen    TYPE string VALUE `FULL_SCREEN`,
        exit_full_screen TYPE string VALUE `EXIT_FULL_SCREEN`,
        select_one     TYPE string VALUE `SELECT_ONE`,
        has_children   TYPE string VALUE `HAS_CHILDREN`,
        open           TYPE string VALUE `OPEN`,
        toggle         TYPE string VALUE `TOGGLE`,
        "added 2026-11 (leaving or cancelling edit mode without draft)
        discard_changes TYPE string VALUE `DISCARD_CHANGES`,
        leave_changes  TYPE string VALUE `LEAVE_CHANGES`,
        "&1 is the number of rows
        export_cut     TYPE string VALUE `EXPORT_CUT`,
        "a value its value help does not have (useForValidation; since
        "2026-12)
        invalid_value  TYPE string VALUE `INVALID_VALUE`,
        "added 2026-12
        export_pdf     TYPE string VALUE `EXPORT_PDF`,
      END OF cs_text.

    " Where z2ui5_if_rap_ext~extend_view may add controls
    CONSTANTS:
      BEGIN OF cs_spot,
        "the table toolbar of the list report and the worklist
        toolbar        TYPE string VALUE `TOOLBAR`,
        "the header actions of the object page
        header_actions TYPE string VALUE `HEADER_ACTIONS`,
        "the sections of the object page - add ObjectPageSections
        sections       TYPE string VALUE `SECTIONS`,
        "the content of the action dialog, below the form
        dialog_content TYPE string VALUE `DIALOG_CONTENT`,
        "the grid of the overview page - add cards
        cards          TYPE string VALUE `CARDS`,
        "added 2026-10, third round: the content of a section of the object
        "page an extension added (z2ui5_if_rap_ext~get_custom_sections) -
        "extend_view gets its section_id
        custom_section TYPE string VALUE `CUSTOM_SECTION`,
        "the header content of the object page, behind its facets
        header_content TYPE string VALUE `HEADER_CONTENT`,
      END OF cs_spot.

    "! The selection column added to rows a table or dialog lets the user
    "! select - the name the core's own select popup uses
    CONSTANTS cv_select_column TYPE string VALUE `ZZSELKZ`.

    "! the event of an input with a value help while the user types - the
    "! suggestions (load_suggestions); arguments: the field, the text
    CONSTANTS cv_event_suggest TYPE string VALUE `SUGGEST`.

    "! the events of a file field (@Semantics.largeObject; added 2026-10,
    "! third round): the user uploaded a file - argument the field, the file
    "! in mv_file_value - or wants to download one (apply_upload,
    "! download_file)
    CONSTANTS cv_event_upload TYPE string VALUE `FILE_UPLOAD`.
    CONSTANTS cv_event_download TYPE string VALUE `FILE_DOWNLOAD`.
    "! the file of a row of a table: arg 1 the field, 2 the entity, 3... the
    "! row's keys (since 2026-12)
    CONSTANTS cv_event_row_download TYPE string VALUE `FILE_ROW_DOWNLOAD`.
    "! a quick view opens: arg 1 the id of the link, 2 the entity of the
    "! row, 3 the association, 4... the row's keys - none for the record of
    "! an object page (show_quick_view; since 2026-12)
    CONSTANTS cv_event_quick_view TYPE string VALUE `QUICK_VIEW`.

    " the input of a time stamp in local time (added 2026-12): name the
    " field, value what the DateTimePicker shows and the user changes
    " (yyyyMMddHHmmss), shown what it showed, zone the time zone
    TYPES:
      BEGIN OF ty_s_stamp_input,
        name  TYPE string,
        value TYPE string,
        shown TYPE string,
        zone  TYPE string,
      END OF ty_s_stamp_input.
    TYPES ty_t_stamp_input TYPE STANDARD TABLE OF ty_s_stamp_input WITH EMPTY KEY.

    "! the time stamps being edited, each in its time zone - bound to the
    "! DateTimePicker of render_field_input, written back by
    "! apply_stamp_input (added 2026-12)
    DATA mt_stamp_input TYPE ty_t_stamp_input.
    "! the upload dialog of a file field opens (argument the field) or is
    "! cancelled (render_upload_popup)
    CONSTANTS cv_event_upload_open TYPE string VALUE `FILE_UPLOAD_OPEN`.
    CONSTANTS cv_event_upload_cancel TYPE string VALUE `FILE_UPLOAD_CANCEL`.

    TYPES:
      BEGIN OF ty_s_capabilities,
        "a RAP business object (a BDEF with this entity as root)
        is_rap_bo  TYPE abap_bool,
        "a transparent database table - written with ABAP SQL, and only
        "where z2ui5_if_rap_ext~adjust_capabilities allows it
        is_table   TYPE abap_bool,
        can_create TYPE abap_bool,
        can_update TYPE abap_bool,
        can_delete TYPE abap_bool,
      END OF ty_s_capabilities.


    TYPES:
      BEGIN OF ty_s_name_value,
        name  TYPE string,
        value TYPE string,
      END OF ty_s_name_value.

    TYPES ty_t_name_value TYPE STANDARD TABLE OF ty_s_name_value WITH DEFAULT KEY.

    "! one message of a write, as RAP reported it: text, type (error,
    "! warning, success, information), the fields it is about (%element)
    "! and - appended 2026-10, third round - target, its entity
    TYPES ty_s_message TYPE /z2ui5/cl_rap_util=>ty_s_message.

    TYPES ty_t_message TYPE STANDARD TABLE OF ty_s_message WITH EMPTY KEY.

    TYPES:
      "! a button of the actions (get_action_entries): one action, or an
      "! action group - a menu of its actions (added 2026-10, third round)
      BEGIN OF ty_s_action_entry,
        position TYPE i,
        action   TYPE /z2ui5/cl_rap_util=>ty_s_action,
        group    TYPE /z2ui5/cl_rap_util=>ty_s_action_group,
        items    TYPE /z2ui5/cl_rap_util=>ty_t_action,
      END OF ty_s_action_entry.

    TYPES ty_t_action_entry TYPE STANDARD TABLE OF ty_s_action_entry WITH EMPTY KEY.

    TYPES:
      BEGIN OF ty_s_result,
        success  TYPE abap_bool,
        messages TYPE string_table,
        "the keys of a created instance, as RAP assigned them (MAPPED)
        keys     TYPE ty_t_name_value,
        "added 2026-10: the messages with their severity and fields
        details  TYPE ty_t_message,
      END OF ty_s_result.

    TYPES:
      "! Where a record sits in a RAP business object. Empty for the root
      "! entity, which is its own behavior definition; set for a child, which
      "! is written through the BDEF of its root - and, for a create by
      "! association, with the parent the new child is created under
      BEGIN OF ty_s_rap_context,
        "the behavior definition - the name of its root entity
        bdef        TYPE string,
        "the keys of the root instance: a draft is edited and activated there
        root_keys   TYPE ty_t_name_value,
        "a create by association: the parent entity, its keys, the composition
        parent      TYPE string,
        parent_keys TYPE ty_t_name_value,
        association TYPE string,
        "the child's fields that point at the parent - the composition
        "fills them, so a create does not send them
        parent_fields TYPE string_table,
        "the page that opened this one edits the root's draft: this one
        "works in that draft - it reads the draft instance, writes into it
        "without Edit or Activate, and Save, Cancel and Back return to the
        "caller (since 2026-12)
        in_draft      TYPE abap_bool,
      END OF ty_s_rap_context.

    "! what GET PERMISSIONS answers for an entity - global, static and per
    "! instance (z2ui5_cl_rap_util=>ty_s_permissions; added 2026-10, third
    "! round)
    TYPES ty_s_permissions TYPE /z2ui5/cl_rap_util=>ty_s_permissions.
    "! the permissions of one record, global and instance combined
    TYPES ty_s_perm_set TYPE /z2ui5/cl_rap_util=>ty_s_perm_set.

    "! The dropdown entries of the fields that have a small value help
    "! (sizeCategory #XS) - one component per field, each a table of the
    "! value help entity. PUBLIC and a REF TO data because that is what the
    "! abap2UI5 model resolves a binding into and carries through the draft.
    DATA mr_value_lists TYPE REF TO data.

    "! The suggestions of the inputs with a value help - one component per
    "! field, each a table of the value help entity, filled while the user
    "! types (load_suggestions). PUBLIC and a REF TO data for the same
    "! reason as mr_value_lists.
    DATA mr_suggestions TYPE REF TO data.

    "! the messages the message view lists (show_messages) - PUBLIC to be
    "! bound (added 2026-10, third round)
    DATA mt_message_items TYPE /z2ui5/cl_rap_util=>ty_t_message_item.

    "! the file of the last upload, as a data URI, and its name - what the
    "! upload control of a file field writes (added 2026-10, third round)
    DATA mv_file_value TYPE string.
    DATA mv_file_name TYPE string.

    "! Hand the floorplan an implementation of the extension points
    METHODS set_extension
      IMPORTING
        ext TYPE REF TO /z2ui5/if_rap_ext.

    "! What can be written to an entity - asked from the BDEF derived types
    "! (a BDEF without `delete` has no delete type). A transparent table is
    "! recognized (is_table) but answered read-only: up to 2026-10 every
    "! table a floorplan was opened on could be changed and deleted by
    "! anyone who reached the app. The writes of a table are switched on per
    "! entity by z2ui5_if_rap_ext~adjust_capabilities - what the floorplans
    "! ask is get_entity_capabilities( ), which applies it
    CLASS-METHODS get_capabilities
      IMPORTING
        entity_name   TYPE clike
        "a child entity: the BDEF of its root and, for its create, the
        "parent and composition - added 2026-10
        context       TYPE ty_s_rap_context OPTIONAL
      RETURNING
        VALUE(result) TYPE ty_s_capabilities.

    "! the built-in text for a key of cs_text, in the logon language - what
    "! get_text( ) answers before the extension changes it
    CLASS-METHODS get_default_text
      IMPORTING
        key           TYPE string
      RETURNING
        VALUE(result) TYPE string.

    "! RAP is there (IF_ABAP_BEHV exists) - answered from RTTI, so asking
    "! never loads z2ui5_cl_rap_eml
    CLASS-METHODS eml_available
      RETURNING
        VALUE(result) TYPE abap_bool.

    "! The query provider interfaces are there (IF_RAP_QUERY_PROVIDER
    "! exists) - answered from RTTI, so asking never loads
    "! z2ui5_cl_rap_query (added 2026-10, third round)
    CLASS-METHODS query_available
      RETURNING
        VALUE(result) TYPE abap_bool.

  PROTECTED SECTION.
    "! the targets has_quick_view looked at: name the entity, value
    "! whether it has #QUICK_VIEW facets (added 2026-12)
    DATA mt_quick_view TYPE ty_t_name_value.


    DATA mo_ext TYPE REF TO /z2ui5/if_rap_ext.
    "! one of cs_floorplan - set by the constructor of each floorplan
    DATA mv_floorplan TYPE string.
    "! the field a called value help fills on return
    DATA mv_vh_target TYPE string.

    "! the text element of each value help entity with suggestions - the
    "! additional text of a suggestion (prepare_value_lists)
    DATA mt_suggest_text TYPE ty_t_name_value.
    "! the text element of each dropdown value help entity - the text of
    "! its entries (prepare_value_lists; added 2026-10, third round)
    DATA mt_dropdown_text TYPE ty_t_name_value.
    "! the values of the record the dropdowns were read with - their FILTER
    "! bindings (refresh_value_lists, since 2026-12)
    DATA mv_value_list_key TYPE string.

    " what load_suggestions( ) needs of a value help entity, kept by
    " prepare_value_lists( ) so a keystroke reads no metadata (added
    " 2026-11): the field with the value help, the element and the search
    " fields of the entity, the fields its FILTER bindings name, the order
    TYPES:
      BEGIN OF ty_s_suggest_meta,
        name          TYPE string,
        fields        TYPE /z2ui5/cl_rap_util=>ty_t_field_info,
        filter_fields TYPE /z2ui5/cl_rap_util=>ty_t_field_info,
        order_by      TYPE string,
      END OF ty_s_suggest_meta.
    TYPES ty_t_suggest_meta TYPE STANDARD TABLE OF ty_s_suggest_meta WITH EMPTY KEY.
    DATA mt_suggest_meta TYPE ty_t_suggest_meta.

    "! the name select_rows( ) gives the host structure - a dynamic WHERE
    "! compares with its components as @&lt;LS_HOST&gt;-name
    CONSTANTS cv_host TYPE string VALUE `<LS_HOST>`.

    "! what this floorplan lets the user write to entity_name: the
    "! capabilities of the entity, as the extension adjusts them
    "! (z2ui5_if_rap_ext~adjust_capabilities). Every write and action goes
    "! through it, not only the buttons - an event a browser sends without
    "! the button is refused the same way
    METHODS get_entity_capabilities
      IMPORTING
        entity_name   TYPE string
        context       TYPE ty_s_rap_context OPTIONAL
      RETURNING
        VALUE(result) TYPE ty_s_capabilities.

    "! the WHERE condition that compares every field of names with the
    "! component of the same name of the host structure (select_rows,
    "! parameter host) - typed host variables instead of literals, so a RAW
    "! key (a UUID) or a date compares with a value of its own type
    METHODS build_key_condition
      IMPORTING
        names         TYPE string_table
      RETURNING
        VALUE(result) TYPE string.

    "! the rows of entity_name whose fields equal keys (name, value in
    "! the text form of create_host) - at most one, compared with typed
    "! host variables (build_key_condition); unbound when the read failed
    "! (added 2026-11)
    METHODS select_by_keys
      IMPORTING
        entity_name   TYPE string
        keys          TYPE ty_t_name_value
      RETURNING
        VALUE(result) TYPE REF TO data.

    "! a structure of the entity with the fields of values set - the host
    "! structure of a key condition (build_key_condition). A value is the
    "! text form a row, an event argument or a URL carries: a date as
    "! 2024-01-15 or 20240115, a RAW as its hex digits
    METHODS create_host
      IMPORTING
        entity_name   TYPE string
        values        TYPE ty_t_name_value
      RETURNING
        VALUE(result) TYPE REF TO data.

    "! the text for a key of cs_text - the extension can change it
    METHODS get_text
      IMPORTING
        key           TYPE string
      RETURNING
        VALUE(result) TYPE string.

    "! let the extension adjust the metadata
    METHODS adjust_entity
      CHANGING
        cs_entity TYPE /z2ui5/cl_rap_util=>ty_s_entity_info.

    "! let the extension add controls at one of the cs_spot places -
    "! section_id names the custom section of cs_spot-custom_section
    "! (added 2026-10, third round)
    METHODS render_extension
      IMPORTING
        spot         TYPE string
        io_container TYPE REF TO /z2ui5/cl_ui5_view_builder
        client       TYPE REF TO /z2ui5/if_client
        section_id   TYPE string OPTIONAL.

    "! let the extension take an event over - abap_true when it did
    METHODS ext_on_event
      IMPORTING
        client        TYPE REF TO /z2ui5/if_client
      RETURNING
        VALUE(result) TYPE abap_bool.

    "! SELECT * FROM entity_name WHERE where UP TO max_rows into a table of
    "! the entity - with_selection adds the column cv_select_column. Since
    "! 2026-10 (third round) a custom entity is read through its query
    "! provider (query_rows), and a virtual element is left out of the
    "! SELECT, the WHERE and the ORDER BY and calculated afterwards
    "! (calculate_virtual_elements). A failed read is unbound, its reason
    "! in mv_read_error
    METHODS select_rows
      IMPORTING
        entity_name    TYPE string
        where          TYPE string OPTIONAL
        max_rows       TYPE i DEFAULT 500
        with_selection TYPE abap_bool DEFAULT abap_false
        "an ABAP SQL ORDER BY list, e.g. `TRAVELID DESCENDING, STATUS`
        order_by       TYPE string OPTIONAL
        "a structure where compares with as @<LS_HOST>-name (cv_host,
        "build_key_condition) - added 2026-10
        host           TYPE REF TO data OPTIONAL
        "a custom entity: its query provider counts the rows in the same
        "call, and the count_rows( ) of the same where that follows takes
        "that number instead of calling it again (added 2026-11)
        count_too      TYPE abap_bool DEFAULT abap_false
      RETURNING
        VALUE(result)  TYPE REF TO data.

    "! where, as the extension adjusts it (z2ui5_if_rap_ext~adjust_where) -
    "! every read of rows goes through it, aggregates included
    METHODS get_ext_where
      IMPORTING
        entity_name   TYPE string
        where         TYPE string OPTIONAL
      RETURNING
        VALUE(result) TYPE string.

    "! the number of rows of entity_name that match where
    METHODS count_rows
      IMPORTING
        entity_name   TYPE string
        where         TYPE string OPTIONAL
      RETURNING
        VALUE(result) TYPE i.

    "! the WHERE condition for the user's filter text on one field - the
    "! syntax is z2ui5_cl_rap_util=>build_filter_condition's; exact =
    "! abap_true compares with the value as it is (added 2026-11)
    METHODS build_filter_condition
      IMPORTING
        is_field      TYPE /z2ui5/cl_rap_util=>ty_s_field_info
        value         TYPE string
        exact         TYPE abap_bool DEFAULT abap_false
      RETURNING
        VALUE(result) TYPE string.

    "! the WHERE condition of a free-text search over the searchable text
    "! fields (@Search.defaultSearchElement, else every visible text field)
    "! - a LIKE, or what z2ui5_if_rap_ext~build_search_condition answers
    "! instead (a fuzzy search, added 2026-10, third round)
    METHODS build_search_condition
      IMPORTING
        it_fields     TYPE /z2ui5/cl_rap_util=>ty_t_field_info
        search        TYPE string
        "the entity searched - what z2ui5_if_rap_ext~build_search_condition
        "is told (added 2026-10, third round)
        entity_name   TYPE string OPTIONAL
      RETURNING
        VALUE(result) TYPE string.

    "! the expression binding that maps a criticality field (0-3, 5) to a
    "! ValueState - for an ObjectStatus in a table cell; kind (added
    "! 2026-10, third round) ICON gives its icon, HIGHLIGHT a row's
    "! highlight (z2ui5_cl_rap_util=>criticality_binding)
    METHODS criticality_expression
      IMPORTING
        crit_field    TYPE string
        kind          TYPE string DEFAULT `STATE`
      RETURNING
        VALUE(result) TYPE string.

    "! criticality 1/2/3/5 as the ValueState Error/Warning/Success/Information
    METHODS criticality_state
      IMPORTING
        value         TYPE i
      RETURNING
        VALUE(result) TYPE string.

    "! fill mr_value_lists for every field of it_fields with a dropdown
    "! value help, and prepare mr_suggestions for every field with another
    "! value help - run it before rendering the controls of those fields
    METHODS prepare_value_lists
      IMPORTING
        it_fields TYPE /z2ui5/cl_rap_util=>ty_t_field_info
        "the structure being edited - a dropdown's additional bindings
        "with usage FILTER restrict its entries by it, as the value help
        "(since 2026-12)
        record    TYPE data OPTIONAL.

    "! read the dropdowns again when a field their FILTER bindings name
    "! has another value than when they were read (since 2026-12)
    METHODS refresh_value_lists
      IMPORTING
        it_fields TYPE /z2ui5/cl_rap_util=>ty_t_field_info
        record    TYPE data.

    "! the fields of the record the dropdowns' FILTER bindings name - a
    "! change of one of them reads the dropdowns again (since 2026-12)
    METHODS get_value_list_fields
      IMPORTING
        it_fields     TYPE /z2ui5/cl_rap_util=>ty_t_field_info
      RETURNING
        VALUE(result) TYPE string_table.

    "! the values of the fields get_value_list_fields names, as one string
    METHODS get_value_list_key
      IMPORTING
        it_fields     TYPE /z2ui5/cl_rap_util=>ty_t_field_info
        record        TYPE data
      RETURNING
        VALUE(result) TYPE string.

    "! the suggestions for what the user typed into the input of a field
    "! with a value help (cv_event_suggest): the rows of the value help
    "! entity whose element starts with it or whose texts contain it
    METHODS load_suggestions
      IMPORTING
        client    TYPE REF TO /z2ui5/if_client
        it_fields TYPE /z2ui5/cl_rap_util=>ty_t_field_info
        "the structure being edited - the additional bindings with usage
        "FILTER restrict the suggestions by it, as the value help (added
        "2026-11)
        record    TYPE data OPTIONAL.

    "! the input control for one field, bound to value (a component of a
    "! public attribute): CheckBox, DatePicker, TimePicker, TextArea,
    "! ComboBox (dropdown value help), Input with value help, Input
    METHODS render_field_input
      IMPORTING
        io_container TYPE REF TO /z2ui5/cl_ui5_view_builder
        is_field     TYPE /z2ui5/cl_rap_util=>ty_s_field_info
        client       TYPE REF TO /z2ui5/if_client
        value        TYPE data
        editable     TYPE abap_bool DEFAULT abap_true
        vh_event     TYPE string OPTIONAL
        "a sap.ui.core.ValueState (Error, Warning) and its text - a message
        "of the last save about this field (added 2026-10)
        value_state      TYPE string OPTIONAL
        value_state_text TYPE string OPTIONAL
        "the structure value is a component of - a file field names its
        "file by the file name field (added 2026-10, third round)
        record           TYPE data OPTIONAL.

    "! call the value help of is_field; source holds the values for the
    "! additional bindings with usage FILTER (the structure being edited)
    METHODS open_value_help
      IMPORTING
        client       TYPE REF TO /z2ui5/if_client
        is_field     TYPE /z2ui5/cl_rap_util=>ty_s_field_info
        source       TYPE data OPTIONAL
        multi_select TYPE abap_bool DEFAULT abap_false.

    "! the labels of the fields of record whose value their value help
    "! does not have - a value help definition with useForValidation,
    "! restricted by its FILTER bindings (since 2026-12)
    METHODS get_invalid_fields
      IMPORTING
        it_fields     TYPE /z2ui5/cl_rap_util=>ty_t_field_info
        record        TYPE data
      RETURNING
        VALUE(result) TYPE string_table.

    "! the value helps of a collective value help is_field names (the value
    "! help definitions of its element in the collective one): each with
    "! its restriction, the field's additional bindings
    "! carried over to the element they name - empty for any other value
    "! help (since 2026-12)
    METHODS get_value_help_alternatives
      IMPORTING
        is_field      TYPE /z2ui5/cl_rap_util=>ty_s_field_info
        source        TYPE data OPTIONAL
      RETURNING
        VALUE(result) TYPE /z2ui5/cl_rap_value_help=>ty_t_alternative.

    "! the value help this floorplan called, when the roundtrip is its
    "! return and the user confirmed - unbound otherwise
    METHODS get_value_help_result
      IMPORTING
        client        TYPE REF TO /z2ui5/if_client
      RETURNING
        VALUE(result) TYPE REF TO /z2ui5/cl_rap_value_help.

    "! on the return from open_value_help: write the selected value (and
    "! the additional bindings with usage RESULT) into target; value_help
    "! is the confirmed value help (get_value_help_result, added 2026-11)
    METHODS apply_value_help
      IMPORTING
        client        TYPE REF TO /z2ui5/if_client
        it_fields     TYPE /z2ui5/cl_rap_util=>ty_t_field_info
      EXPORTING
        value_help    TYPE REF TO /z2ui5/cl_rap_value_help
      CHANGING
        target        TYPE data
      RETURNING
        VALUE(result) TYPE abap_bool.

    "! the row of data (a table) whose key fields equal the event arguments
    "! arg_offset + 1 ... - how a row press identifies its row; index as
    "! in find_row_by_keys
    METHODS find_row_by_event_keys
      IMPORTING
        data          TYPE REF TO data
        key_fields    TYPE string_table
        client        TYPE REF TO /z2ui5/if_client
        arg_offset    TYPE i DEFAULT 0
        index         TYPE i DEFAULT 0
      RETURNING
        VALUE(result) TYPE REF TO data.

    "! the row of data (a table) whose key fields equal key_values - the
    "! one at index when it has them (rows not saved yet can share their
    "! keys, added 2026-11), else the first
    METHODS find_row_by_keys
      IMPORTING
        data          TYPE REF TO data
        key_fields    TYPE string_table
        key_values    TYPE string_table
        index         TYPE i DEFAULT 0
      RETURNING
        VALUE(result) TYPE REF TO data.

    "! data (a table) with the columns of it_columns added - the ones it
    "! has already are kept; data itself when none is new or the type
    "! cannot be built. The rows are copied one by one: the transpiled
    "! runtime moves no generic table into another (added 2026-11)
    METHODS add_table_columns
      IMPORTING
        data          TYPE REF TO data
        it_columns    TYPE cl_abap_structdescr=>component_table
      RETURNING
        VALUE(result) TYPE REF TO data.

    "! an empty table of the entity - with_selection adds the column
    "! cv_select_column, as select_rows( ) does
    METHODS create_entity_table
      IMPORTING
        entity_name    TYPE string
        with_selection TYPE abap_bool DEFAULT abap_false
      RETURNING
        VALUE(result)  TYPE REF TO data.

    "! the texts of is_field (@ObjectModel.text.association) for the rows of
    "! data (a table of is_entity): the @Semantics.text field of the
    "! association's target, in the logon language when it has
    "! a @Semantics.language field - name the values of the association's
    "! fields in the row joined by |, value the text (added 2026-10, third
    "! round)
    METHODS read_association_texts
      IMPORTING
        is_entity     TYPE /z2ui5/cl_rap_util=>ty_s_entity_info
        is_field      TYPE /z2ui5/cl_rap_util=>ty_s_field_info
        data          TYPE REF TO data
      RETURNING
        VALUE(result) TYPE ty_t_name_value.

    "! the key read_association_texts gives the row's text under
    METHODS get_association_text_key
      IMPORTING
        is_entity     TYPE /z2ui5/cl_rap_util=>ty_s_entity_info
        is_field      TYPE /z2ui5/cl_rap_util=>ty_s_field_info
        row           TYPE data
      RETURNING
        VALUE(result) TYPE string.

    "! navigate in the Fiori launchpad to semantic_object-action with params
    "! (cross-app navigation) - outside the launchpad the user is told so;
    "! a name given several times is an array of its values
    METHODS navigate_to_intent
      IMPORTING
        client          TYPE REF TO /z2ui5/if_client
        semantic_object TYPE string
        action          TYPE string
        params          TYPE ty_t_name_value OPTIONAL.

    "! the first record of target the association of entity_name leads to
    "! from row - its ON condition's fields filled from row; unbound when
    "! there is none or the condition is not known
    METHODS read_association_target
      IMPORTING
        is_entity     TYPE /z2ui5/cl_rap_util=>ty_s_entity_info
        association   TYPE string
        row           TYPE data
      RETURNING
        VALUE(result) TYPE REF TO data.

    "! a copy of row typed as the entity - drops the selection column
    METHODS to_entity_row
      IMPORTING
        entity_name   TYPE string
        row           TYPE data
      RETURNING
        VALUE(result) TYPE REF TO data.

    "! the rows of data (a table with the selection column) the user
    "! selected, as a table of the entity
    METHODS get_selected_rows
      IMPORTING
        entity_name   TYPE string
        data          TYPE REF TO data
      RETURNING
        VALUE(result) TYPE REF TO data.

    "! write one row: operation is CREATE, UPDATE or DELETE. Through RAP when
    "! the entity is a business object, with ABAP SQL when it is a table
    "! whose writes the extension allowed (get_entity_capabilities) - an
    "! operation the entity does not allow is refused here, whoever asks.
    "! The extension's after_save follows every write but an UPDATE of a
    "! draft (write_draft): what saves a draft's changes is its activation
    METHODS write_row
      IMPORTING
        entity_name   TYPE string
        operation     TYPE string
        row           TYPE data
        original      TYPE data OPTIONAL
        "a child entity of a business object - added 2026-10
        context       TYPE ty_s_rap_context OPTIONAL
        "a child of the draft the object page edits: written into that
        "draft, committed, not activated (added 2026-10, third round)
        in_draft      TYPE abap_bool DEFAULT abap_false
        "a business object's UPDATE or DELETE is checked against the
        "record's permissions and field control first; abap_false only
        "for an UPDATE of a draft (write_draft) - added 2026-11
        check         TYPE abap_bool DEFAULT abap_true
      RETURNING
        VALUE(result) TYPE ty_s_result.

    "! run a RAP action on rows (a table of the entity) - a static action
    "! (is_static_action) runs without rows. The keys of what a factory
    "! action created (MAPPED) are result-keys
    METHODS run_action
      IMPORTING
        entity_name   TYPE string
        action        TYPE string
        rows          TYPE REF TO data
        param         TYPE REF TO data OPTIONAL
        context       TYPE ty_s_rap_context OPTIONAL
        "ISOLATED: one request per row (ty_s_action-invocation_grouping) -
        "added 2026-10, third round
        invocation_grouping TYPE string OPTIONAL
        "the rows are drafts - the action runs on the draft instances, the
        "permissions are those of the drafts (since 2026-12)
        is_draft      TYPE abap_bool DEFAULT abap_false
      RETURNING
        VALUE(result) TYPE ty_s_result.

    "! the action is static - it needs no row: its derived type carries no
    "! key of an instance (z2ui5_cl_rap_util=>is_static_action_line)
    METHODS is_static_action
      IMPORTING
        entity_name   TYPE string
        action        TYPE string
        context       TYPE ty_s_rap_context OPTIONAL
      RETURNING
        VALUE(result) TYPE abap_bool.

    "! action is one on rows (no static action) and rows (a table of the
    "! entity) holds none - what run_action( ) refuses; asked before a
    "! parameter dialog opens and for the toolbar buttons (added 2026-11)
    METHODS lacks_action_rows
      IMPORTING
        entity_name   TYPE string
        action        TYPE string
        context       TYPE ty_s_rap_context OPTIONAL
        rows          TYPE REF TO data OPTIONAL
      RETURNING
        VALUE(result) TYPE abap_bool.

    "! an operation hidden by @UI.createHidden / .updateHidden /
    "! .deleteHidden (ty_s_entity_info-create_hidden, ...): TRUE hides it,
    "! a field hides it when the field of row is true - without a row a
    "! field hides nothing
    METHODS is_hidden_by_annotation
      IMPORTING
        value         TYPE string
        row           TYPE data OPTIONAL
      RETURNING
        VALUE(result) TYPE abap_bool.

    "! the sap.m.ButtonType of an action by its criticality - a field's
    "! value is read from row, without a row such a button is Default
    METHODS get_action_button_type
      IMPORTING
        is_action     TYPE /z2ui5/cl_rap_util=>ty_s_action
        row           TYPE data OPTIONAL
      RETURNING
        VALUE(result) TYPE string.

    "! the buttons of it_actions in their order: by position, an action
    "! alone or an action group (it_groups) with its actions - a group
    "! without one of them is left out. What render_action_buttons of the
    "! list report and the object page draw
    METHODS get_action_entries
      IMPORTING
        it_actions    TYPE /z2ui5/cl_rap_util=>ty_t_action
        it_groups     TYPE /z2ui5/cl_rap_util=>ty_t_action_group OPTIONAL
      RETURNING
        VALUE(result) TYPE ty_t_action_entry.

    "! the business object bdef (its root entity) has a draft
    METHODS is_draft_enabled
      IMPORTING
        bdef          TYPE string
      RETURNING
        VALUE(result) TYPE abap_bool.

    "! a draft action on the root instance of root_keys, committed: EDIT
    "! (a draft appears, an existing one is kept), ACTIVATE, DISCARD -
    "! is_draft addresses the draft instance (Activate, Discard)
    METHODS run_draft_action
      IMPORTING
        bdef          TYPE string
        action        TYPE string
        root_keys     TYPE ty_t_name_value
        is_draft      TYPE abap_bool DEFAULT abap_false
      RETURNING
        VALUE(result) TYPE ty_s_result.

    "! write the changes of row (against original) into its draft,
    "! committed - the draft keeps them between roundtrips until it is
    "! activated or discarded. Checked like write_row, the extension's
    "! before_save is called with operation UPDATE
    METHODS write_draft
      IMPORTING
        entity_name   TYPE string
        row           TYPE data
        original      TYPE data
        context       TYPE ty_s_rap_context OPTIONAL
        "check the record's permissions and field control first, as
        "write_row does - the rows of a child table, whose cells the browser
        "sends (added 2026-10, third round)
        check         TYPE abap_bool DEFAULT abap_false
      RETURNING
        VALUE(result) TYPE ty_s_result.

    "! the parameter structure of a RAP action, unbound when it has none
    METHODS create_action_parameter
      IMPORTING
        entity_name   TYPE string
        action        TYPE string
        context       TYPE ty_s_rap_context OPTIONAL
      RETURNING
        VALUE(result) TYPE REF TO data.

    "! the messages of a write, by their severity (since 2026-10, third
    "! round): only success and information - a toast; one message about
    "! no field and no entity - a message box; else a message view in a
    "! dialog, each message with its type, its fields and its entity.
    "! details are the
    "! messages with their severity (ty_s_result-details), messages the
    "! texts - one that is no detail is of type; a success is left out when
    "! there is an error. fields gives the labels of the fields
    METHODS show_messages
      IMPORTING
        client   TYPE REF TO /z2ui5/if_client
        messages TYPE string_table
        type     TYPE string DEFAULT `error`
        "added 2026-10, third round
        details  TYPE ty_t_message OPTIONAL
        fields   TYPE /z2ui5/cl_rap_util=>ty_t_field_info OPTIONAL.

    "! what an action that ran says: a toast when it succeeded without a
    "! message, else its messages (success or error) - a factory action's
    "! new record is opened by the caller (added 2026-11)
    METHODS show_action_result
      IMPORTING
        client    TYPE REF TO /z2ui5/if_client
        is_result TYPE ty_s_result
        fields    TYPE /z2ui5/cl_rap_util=>ty_t_field_info OPTIONAL.

    "! the parameter dialog of an action (z2ui5_cl_rap_action_dialog) with
    "! param, called - the action runs on its return (added 2026-11)
    METHODS call_action_dialog
      IMPORTING
        client TYPE REF TO /z2ui5/if_client
        param  TYPE data
        title  TYPE string.

    "! the object page of the record of entity_name with keys, called -
    "! the record a factory action created (added 2026-11)
    METHODS call_object_page
      IMPORTING
        client      TYPE REF TO /z2ui5/if_client
        entity_name TYPE string
        keys        TYPE ty_t_name_value
        context     TYPE ty_s_rap_context OPTIONAL.

    "! the object page of row (a record of its entity), called (added
    "! 2026-11)
    METHODS call_record_page
      IMPORTING
        client  TYPE REF TO /z2ui5/if_client
        row     TYPE data
        context TYPE ty_s_rap_context OPTIONAL.

    "! the object page of the row of data whose keys the event arguments
    "! arg_offset + 1 ... name (find_row_by_event_keys), typed as
    "! entity_name again - a row press (added 2026-11)
    METHODS call_row_page
      IMPORTING
        client      TYPE REF TO /z2ui5/if_client
        data        TYPE REF TO data
        key_fields  TYPE string_table
        entity_name TYPE string
        arg_offset  TYPE i DEFAULT 0
        context     TYPE ty_s_rap_context OPTIONAL.

    "! the dialog with a sap.m.MessageView of mt_message_items - grouped by
    "! entity when grouped is set (added 2026-10, third round)
    METHODS render_message_view
      IMPORTING
        client  TYPE REF TO /z2ui5/if_client
        grouped TYPE abap_bool DEFAULT abap_false.

    "! the most bytes an uploaded file may have - cv_file_max_size; redefine
    "! it for another limit, 0 is none (added 2026-10, third round)
    METHODS get_max_file_size
      RETURNING
        VALUE(result) TYPE i.

    "! the controls of a file field (@Semantics.largeObject, value the
    "! RAWSTRING): a link that downloads the file - named by the file name
    "! field of record - and, when editable, a button that opens the upload
    "! dialog (cv_event_upload_open, render_upload_popup). Plain controls,
    "! because a form in ColumnLayout takes no box (added 2026-10, third
    "! round)
    METHODS render_file_field
      IMPORTING
        io_container TYPE REF TO /z2ui5/cl_ui5_view_builder
        is_field     TYPE /z2ui5/cl_rap_util=>ty_s_field_info
        client       TYPE REF TO /z2ui5/if_client
        value        TYPE data
        record       TYPE data OPTIONAL
        editable     TYPE abap_bool DEFAULT abap_true.

    "! the upload dialog of the file field is_field: the core's upload
    "! control (z2ui5.cc.FileUploader) writes the file into mv_file_value
    "! and sends cv_event_upload, Cancel sends cv_event_upload_cancel - the
    "! floorplan shows its own view or dialog again on both (added 2026-10,
    "! third round)
    METHODS render_upload_popup
      IMPORTING
        client   TYPE REF TO /z2ui5/if_client
        is_field TYPE /z2ui5/cl_rap_util=>ty_s_field_info.

    "! on cv_event_upload: the file of mv_file_value into the file field
    "! the event names (a large object of it_fields) of target, its MIME
    "! type and file name into their fields - checked on the server: its
    "! size (get_max_file_size) and its type (acceptableMimeTypes). A file
    "! that is refused is a message; abap_true when the file was taken
    "! (added 2026-10, third round)
    METHODS apply_upload
      IMPORTING
        client        TYPE REF TO /z2ui5/if_client
        it_fields     TYPE /z2ui5/cl_rap_util=>ty_t_field_info
      CHANGING
        target        TYPE data
      RETURNING
        VALUE(result) TYPE abap_bool.

    "! on cv_event_download: the browser downloads the file of the field
    "! the event names from source, with its MIME type and file name
    "! (added 2026-10, third round)
    METHODS download_file
      IMPORTING
        client    TYPE REF TO /z2ui5/if_client
        it_fields TYPE /z2ui5/cl_rap_util=>ty_t_field_info
        source    TYPE data.

    "! whether a @UI.dataPoint shows as an indicator - #RATING or
    "! #PROGRESS (added 2026-12)
    METHODS is_visual_data_point
      IMPORTING
        is_field      TYPE /z2ui5/cl_rap_util=>ty_s_field_info
      RETURNING
        VALUE(result) TYPE abap_bool.

    "! a table cell of a @UI.dataPoint with a visualization - a
    "! RatingIndicator or a ProgressIndicator bound to the row (added
    "! 2026-12)
    METHODS render_data_point_cell
      IMPORTING
        io_cells TYPE REF TO /z2ui5/cl_ui5_view_builder
        is_field TYPE /z2ui5/cl_rap_util=>ty_s_field_info.

    "! the mailto: or tel: link of a field @Semantics calls an e-mail
    "! address or a phone number - initial for any other field and for an
    "! empty value (added 2026-12)
    METHODS get_semantic_href
      IMPORTING
        is_field      TYPE /z2ui5/cl_rap_util=>ty_s_field_info
        value         TYPE any
      RETURNING
        VALUE(result) TYPE string.

    "! whether the target of association (of is_entity) has #QUICK_VIEW
    "! facets - an @ObjectModel.foreignKey.association opens them from the
    "! field's value; remembered per target (added 2026-12)
    METHODS has_quick_view
      IMPORTING
        is_entity     TYPE /z2ui5/cl_rap_util=>ty_s_entity_info
        association   TYPE string
      RETURNING
        VALUE(result) TYPE abap_bool.

    "! a link that opens the quick view of the target of association
    "! (cv_event_quick_view) - text a text, or with is_binding the binding
    "! of a table cell; key_args the row's keys, ${KEY} in a table, none
    "! for the record of an object page (added 2026-12)
    METHODS render_quick_view_link
      IMPORTING
        io_parent   TYPE REF TO /z2ui5/cl_ui5_view_builder
        text        TYPE string
        is_binding  TYPE abap_bool OPTIONAL
        entity_name TYPE string
        association TYPE string
        key_args    TYPE string_table OPTIONAL
        client      TYPE REF TO /z2ui5/if_client.

    "! on cv_event_quick_view: the target of the association of row (a row
    "! of is_entity) read - its draft when it was never activated - and
    "! shown in a popover by the link: its #QUICK_VIEW facets, else its
    "! contact data (@Semantics), else its line item fields (added 2026-12)
    METHODS show_quick_view
      IMPORTING
        client    TYPE REF TO /z2ui5/if_client
        is_entity TYPE /z2ui5/cl_rap_util=>ty_s_entity_info
        row       TYPE any.

    "! the value of a field of row as a quick view shows it - with its
    "! text by @ObjectModel.text.element and @UI.textArrangement (added
    "! 2026-12)
    METHODS get_quick_view_text
      IMPORTING
        is_field      TYPE /z2ui5/cl_rap_util=>ty_s_field_info
        row           TYPE any
      RETURNING
        VALUE(result) TYPE string.

    "! the fields of a quick view, each its label over its value - at most
    "! twelve, skip_field (the title) left out (added 2026-12)
    METHODS render_quick_view_fields
      IMPORTING
        io_parent  TYPE REF TO /z2ui5/cl_ui5_view_builder
        it_fields  TYPE /z2ui5/cl_rap_util=>ty_t_field_info
        row        TYPE any
        skip_field TYPE string.

    "! the keys a table event carries from argument index on, named in the
    "! order of key_fields (added 2026-12)
    METHODS get_event_keys
      IMPORTING
        client        TYPE REF TO /z2ui5/if_client
        key_fields    TYPE string_table
        index         TYPE i
      RETURNING
        VALUE(result) TYPE ty_t_name_value.

    "! a table cell of an #AS_CHART column: on SAPUI5 (client) the micro
    "! chart of the chart its valueQualifier names, bound to the row
    "! (render_micro_chart), else its first measure as a progress against
    "! the target or maximum of its data point (added 2026-12)
    METHODS render_chart_cell
      IMPORTING
        io_cells  TYPE REF TO /z2ui5/cl_ui5_view_builder
        is_field  TYPE /z2ui5/cl_rap_util=>ty_s_field_info
        is_entity TYPE /z2ui5/cl_rap_util=>ty_s_entity_info
        client    TYPE REF TO /z2ui5/if_client OPTIONAL.

    "! a @UI.dataPoint with a visualization of one record: the value
    "! against its target - row is the record of a targetValueElement
    "! (added 2026-12)
    METHODS render_data_point_value
      IMPORTING
        io_parent TYPE REF TO /z2ui5/cl_ui5_view_builder
        is_field  TYPE /z2ui5/cl_rap_util=>ty_s_field_info
        value     TYPE any
        row       TYPE any OPTIONAL
        state     TYPE string OPTIONAL.

    "! a @UI.connectedFields group (qualifier) of it_fields as the text
    "! binding of a table cell: its template with each {name} bound to
    "! the row's field - without one the fields joined by a slash (added
    "! 2026-12)
    METHODS get_connected_binding
      IMPORTING
        it_fields     TYPE /z2ui5/cl_rap_util=>ty_t_field_info
        qualifier     TYPE string
      RETURNING
        VALUE(result) TYPE string.

    "! a time stamp (is_timestamp) in time_zone - else in the user's - as
    "! date and time of the user's format; initial for no time stamp
    "! (added 2026-12)
    METHODS format_timestamp
      IMPORTING
        val           TYPE data
        time_zone     TYPE clike OPTIONAL
      RETURNING
        VALUE(result) TYPE string.

    "! the date and time of a time stamp (packed or UTCLONG) in time_zone
    "! - else in the user's; date initial for no time stamp (added
    "! 2026-12)
    METHODS get_stamp_date_time
      IMPORTING
        val       TYPE data
        time_zone TYPE clike OPTIONAL
      EXPORTING
        date      TYPE d
        time      TYPE t.

    "! the time zone a time stamp field is shown and edited in: the value
    "! of its @Semantics.timeZoneReference in record, else the user's
    "! (added 2026-12)
    METHODS get_stamp_zone
      IMPORTING
        is_field      TYPE /z2ui5/cl_rap_util=>ty_s_field_info
        record        TYPE data OPTIONAL
      RETURNING
        VALUE(result) TYPE string.

    "! the time stamps the user changed in mt_stamp_input, converted from
    "! their time zone into target - call it first on every event of a
    "! page that edits them (added 2026-12)
    METHODS apply_stamp_input
      CHANGING
        target TYPE data.

    "! whether the frontend runs SAPUI5 - only it ships the libraries
    "! sap.suite.ui.microchart is one of (added 2026-12)
    METHODS is_sapui5
      IMPORTING
        client        TYPE REF TO /z2ui5/if_client
      RETURNING
        VALUE(result) TYPE abap_bool.

    "! a @UI.chart as the micro chart of sap.suite.ui.microchart Fiori
    "! elements draws for it (SAPUI5 only, is_sapui5): #BULLET, #DONUT
    "! (radial) and #PIE (harvey ball) of one record - record, or with
    "! is_binding the row of a table cell; #AREA, #LINE, #COLUMN, #BAR
    "! (comparison) and #BAR_STACKED of rows. abap_false when the chart
    "! has no micro chart in that place, so the caller draws it with
    "! sap.m (added 2026-12)
    METHODS render_micro_chart
      IMPORTING
        io_parent     TYPE REF TO /z2ui5/cl_ui5_view_builder
        is_chart      TYPE /z2ui5/cl_rap_util=>ty_s_chart
        is_entity     TYPE /z2ui5/cl_rap_util=>ty_s_entity_info
        record        TYPE REF TO data OPTIONAL
        rows          TYPE REF TO data OPTIONAL
        is_binding    TYPE abap_bool OPTIONAL
        size          TYPE string DEFAULT `M`
      RETURNING
        VALUE(result) TYPE abap_bool.

    "! a table cell of a file (@Semantics.largeObject): a link that
    "! downloads it - the table does not hold the file, the click reads
    "! the row by key_fields (download_row_file; since 2026-12)
    METHODS render_file_cell
      IMPORTING
        io_cells    TYPE REF TO /z2ui5/cl_ui5_view_builder
        is_field    TYPE /z2ui5/cl_rap_util=>ty_s_field_info
        entity_name TYPE string
        key_fields  TYPE string_table
        client      TYPE REF TO /z2ui5/if_client.

    "! on cv_event_row_download for entity_name (the caller checks it is
    "! one it shows): the row of the keys the event names read - the
    "! active instance, else its draft - and its file downloaded
    "! (download_file; since 2026-12)
    METHODS download_row_file
      IMPORTING
        client      TYPE REF TO /z2ui5/if_client
        entity_name TYPE string
        it_fields   TYPE /z2ui5/cl_rap_util=>ty_t_field_info
        key_fields  TYPE string_table.

    "! the name of the default function of action (BDEF `default function
    "! GetDefaultsFor...`) - GetDefaultsFor and the action's name, as RAP
    "! names it; redefine it for another (added 2026-10, third round)
    METHODS get_default_function_name
      IMPORTING
        action        TYPE string
      RETURNING
        VALUE(result) TYPE string.

    "! the default values of the parameter of action - what its default
    "! function answers for the first of rows (a table of the entity; a
    "! static action needs none) - into the initial fields of param.
    "! Nothing changes when the business object has no default function
    "! (z2ui5_cl_rap_eml=>read_action_defaults; added 2026-10, third round)
    METHODS apply_action_defaults
      IMPORTING
        entity_name TYPE string
        action      TYPE string
        rows        TYPE REF TO data OPTIONAL
        context     TYPE ty_s_rap_context OPTIONAL
        is_draft    TYPE abap_bool DEFAULT abap_false
      CHANGING
        param       TYPE data.

    "! the default values of a new record of entity_name into the initial
    "! fields of row - what the default function of the create answers
    "! (BDEF create { default function GetDefaultsForCreate; }, static),
    "! for a create by association (context-parent, -association) that of
    "! the association on the parent instance (association { create {
    "! default function GetDefaultsFor plus its name; } }), is_draft its
    "! draft. get_default_function_name names them: Create, the association
    "! without its underscore. Nothing changes without one (since 2026-12)
    "! the IANA code of the time zone sap_time_zone (I_TimeZoneIANACodeMap),
    "! empty where it is not known or the view is not there (since 2026-12)
    METHODS get_iana_time_zone
      IMPORTING
        sap_time_zone TYPE clike
      RETURNING
        VALUE(result) TYPE string.

    "! a time stamp (TIMESTAMP, TIMESTAMPL or - since 2026-12, second
    "! round - UTCLONG) in the time zone time_zone, with the zone's name -
    "! empty when it is no time stamp or the zone is not known (since
    "! 2026-12)
    METHODS format_in_time_zone
      IMPORTING
        val           TYPE any
        time_zone     TYPE clike
      RETURNING
        VALUE(result) TYPE string.

    METHODS apply_create_defaults
      IMPORTING
        entity_name TYPE string
        context     TYPE ty_s_rap_context OPTIONAL
        is_draft    TYPE abap_bool DEFAULT abap_false
      CHANGING
        row         TYPE data.

    "! the most bytes an uploaded file may have by default (5 MB)
    CONSTANTS cv_file_max_size TYPE i VALUE 5242880.

    "! write one row of a database table with ABAP SQL: the authorization
    "! S_TABU_NAM (activity 02) for the table, a lock (ENQUEUE_E_TABLE) on
    "! the row's key, and for UPDATE and DELETE the check that the row is
    "! still what the user saw (original) - a change of somebody else in
    "! between is reported instead of overwritten
    METHODS write_table_row
      IMPORTING
        entity_name   TYPE string
        operation     TYPE string
        row           TYPE data
        original      TYPE data OPTIONAL
      RETURNING
        VALUE(result) TYPE ty_s_result.

    "! the rows aggregate_rows reads at most - a custom entity's aggregates
    "! are computed from its rows (added 2026-10, third round)
    CONSTANTS cv_aggregate_max TYPE i VALUE 5000.

    "! why the last read failed - the text of its exception, empty after a
    "! read that worked (select_rows, count_rows; added 2026-10, third
    "! round)
    DATA mv_read_error TYPE string.

    "! the count a query provider returned with the rows (select_rows( )
    "! with count_too) and the entity and where it is of - count_rows( )
    "! takes it once
    DATA mv_query_count TYPE i.
    DATA mv_query_count_of TYPE string.

    "! How the rows of entity_name are read: through its query provider (a
    "! custom entity) or by ABAP SQL, and which of its elements are virtual
    "! - from the annotations (z2ui5_cl_rap_util=>get_read_info). A
    "! subclass can name a provider or a calculation the annotations do not
    "! show (added 2026-10, third round)
    METHODS get_read_info
      IMPORTING
        entity_name   TYPE string
      RETURNING
        VALUE(result) TYPE /z2ui5/cl_rap_util=>ty_s_read_info.

    "! Read a custom entity through its query provider (z2ui5_cl_rap_query):
    "! where becomes the filter (its search part the search expression,
    "! the host variables of host their values), order_by the sort order,
    "! max_rows the page. data (a table, bound) is filled with the rows,
    "! count_requested asks for count - what select_rows and count_rows
    "! call for such an entity (added 2026-10, third round)
    METHODS query_rows
      IMPORTING
        entity_name     TYPE string
        query_class     TYPE string
        where           TYPE string OPTIONAL
        host            TYPE REF TO data OPTIONAL
        max_rows        TYPE i DEFAULT 500
        order_by        TYPE string OPTIONAL
        data            TYPE REF TO data OPTIONAL
        count_requested TYPE abap_bool DEFAULT abap_false
      EXPORTING
        count           TYPE i
      RAISING
        cx_static_check.

    "! Fill the virtual elements of data (a table of the entity) by their
    "! classes: IF_SADL_EXIT_CALC_ELEMENT_READ~GET_CALCULATION_INFO and
    "! ~CALCULATE, called dynamically, once per class for all of its
    "! elements. A class that fails leaves its elements empty (added
    "! 2026-10, third round)
    METHODS calculate_virtual_elements
      IMPORTING
        entity_name      TYPE string
        virtual_elements TYPE /z2ui5/cl_rap_util=>ty_t_virtual_element
        data             TYPE REF TO data.

    "! order_by without the virtual elements, which have no column - one
    "! with @ObjectModel.sort.transformedBy is replaced by the elements its
    "! class names (IF_SADL_EXIT_SORT_TRANSFORM~MAP_ELEMENT, called
    "! dynamically), every other one is dropped (added 2026-10, third round)
    METHODS adjust_virtual_order_by
      IMPORTING
        entity_name      TYPE string
        order_by         TYPE string
        virtual_elements TYPE /z2ui5/cl_rap_util=>ty_t_virtual_element
      RETURNING
        VALUE(result)    TYPE string.

    "! The rows of entity_name that match where, grouped by group_by (none:
    "! one group) with method (SUM AVG MIN MAX COUNT) over measure - read
    "! with select_rows (at most cv_aggregate_max rows) and aggregated in
    "! ABAP. What the worklist's tabs and the overview's KPI and chart cards
    "! use for a custom entity, which ABAP SQL cannot aggregate (added
    "! 2026-10, third round)
    METHODS aggregate_rows
      IMPORTING
        entity_name   TYPE string
        where         TYPE string OPTIONAL
        group_by      TYPE string OPTIONAL
        measure       TYPE string OPTIONAL
        method        TYPE string DEFAULT `SUM`
      RETURNING
        VALUE(result) TYPE /z2ui5/cl_rap_util=>ty_t_aggregate.

    "! the message of a read that failed: the load error text, the entity
    "! and why (mv_read_error) - added 2026-10, third round
    METHODS get_load_error
      IMPORTING
        entity_name   TYPE string
      RETURNING
        VALUE(result) TYPE string.

    "! GET PERMISSIONS of entity_name (z2ui5_cl_rap_eml=>get_permissions):
    "! the global and static permissions, and those of the instances of rows
    "! (a table of the entity). Not answered for what is no RAP business
    "! object and where the statement's class did not activate - then the
    "! BDEF derived types alone decide, as before. A subclass can answer it
    "! itself (added 2026-10, third round). is_draft: rows are drafts -
    "! the permissions of the draft, not of the active instance (added
    "! 2026-11)
    METHODS get_permissions
      IMPORTING
        entity_name   TYPE string
        context       TYPE ty_s_rap_context OPTIONAL
        rows          TYPE REF TO data OPTIONAL
        is_draft      TYPE abap_bool DEFAULT abap_false
      RETURNING
        VALUE(result) TYPE ty_s_permissions.

    "! the permissions of the one record row - the global ones combined
    "! with the instance's (added 2026-10, third round); is_draft: row is
    "! a draft (added 2026-11)
    METHODS get_row_permissions
      IMPORTING
        entity_name   TYPE string
        context       TYPE ty_s_rap_context OPTIONAL
        row           TYPE data
        is_draft      TYPE abap_bool DEFAULT abap_false
      RETURNING
        VALUE(result) TYPE ty_s_perm_set.

    "! the fields key_fields of row with their values (upper-case names) -
    "! a field row does not have is left out (added 2026-11)
    METHODS get_key_values
      IMPORTING
        key_fields    TYPE string_table
        row           TYPE data
      RETURNING
        VALUE(result) TYPE ty_t_name_value.

    "! the key fields of entity_name with their values in row
    METHODS get_keys_of_row
      IMPORTING
        entity_name   TYPE string
        row           TYPE data
      RETURNING
        VALUE(result) TYPE ty_t_name_value.

    "! the drafts of the instances of rows (a table of the entity), read
    "! back with READ ENTITIES (z2ui5_cl_rap_eml=>read_instances): a table
    "! of the READ RESULT type with a line per draft found - unbound when
    "! the read could not be made (added 2026-10, third round)
    METHODS read_drafts
      IMPORTING
        entity_name   TYPE string
        context       TYPE ty_s_rap_context OPTIONAL
        rows          TYPE REF TO data
      RETURNING
        VALUE(result) TYPE REF TO data.

    "! the children the association of entity_name leads to from the
    "! drafts of rows (a table of the entity), read back with READ ENTITIES
    "! BY association (z2ui5_cl_rap_eml=>read_by_association) - unbound
    "! when the read could not be made (added 2026-10, third round)
    METHODS read_draft_children
      IMPORTING
        entity_name   TYPE string
        association   TYPE string
        context       TYPE ty_s_rap_context OPTIONAL
        rows          TYPE REF TO data
      RETURNING
        VALUE(result) TYPE REF TO data.

    "! the field of entity_name the optimistic check before an update
    "! compares - z2ui5_cl_rap_util=>get_etag_field. Redefine it to name
    "! the etag master field of the BDEF, which is not read (added 2026-10,
    "! third round)
    METHODS get_etag_field
      IMPORTING
        entity_name   TYPE string
      RETURNING
        VALUE(result) TYPE string.

    "! the record row (what the user saw) is still the stored one: its etag
    "! field (get_etag_field) has the value it had - abap_true when there
    "! is no such field or the record is no longer there (added 2026-10,
    "! third round)
    METHODS check_etag
      IMPORTING
        entity_name   TYPE string
        row           TYPE data
      RETURNING
        VALUE(result) TYPE abap_bool.

    "! align ABAP and JSON model representations (dates, times, padding)
    METHODS normalize_key_value
      IMPORTING
        val           TYPE string
      RETURNING
        VALUE(result) TYPE string.

  PRIVATE SECTION.

    "! a number of row for a micro chart: field's value, or with
    "! is_binding the expression binding of the row's field; initial for
    "! no field and for a value that is no number (added 2026-12)
    METHODS get_chart_number
      IMPORTING
        field         TYPE string
        row           TYPE any
        is_binding    TYPE abap_bool OPTIONAL
      RETURNING
        VALUE(result) TYPE string.

    "! the sap.m.ValueColor of a data point's value in row - by its
    "! criticality or its criticality calculation; with is_binding the
    "! expression binding of the row's criticality (added 2026-12)
    METHODS get_chart_color
      IMPORTING
        is_field      TYPE /z2ui5/cl_rap_util=>ty_s_field_info
        row           TYPE any
        is_binding    TYPE abap_bool OPTIONAL
      RETURNING
        VALUE(result) TYPE string.

    "! one series of an AreaMicroChart - an AreaMicroChartItem in
    "! io_parent (its aggregation) with a point per row: the row's index
    "! and the value of field (added 2026-12)
    METHODS render_area_item
      IMPORTING
        io_parent TYPE REF TO /z2ui5/cl_ui5_view_builder
        field     TYPE string
        color     TYPE string
        rows      TYPE REF TO data.

    "! the text of a micro chart's dimension in row - its index without
    "! one (added 2026-12)
    METHODS get_chart_dimension
      IMPORTING
        dimension     TYPE string
        row           TYPE any
        index         TYPE i
      RETURNING
        VALUE(result) TYPE string.

    "! why an update or delete of row (original: as the user saw it) is
    "! refused - the record's permissions, a changed read-only field, a
    "! changed etag; empty when it may run
    METHODS check_rap_write
      IMPORTING
        entity_name   TYPE string
        operation     TYPE string
        row           TYPE data
        original      TYPE data
        context       TYPE ty_s_rap_context
      RETURNING
        VALUE(result) TYPE string_table.

    "! the value state of the control render_field_input just added - the
    "! container's last child
    METHODS add_value_state
      IMPORTING
        io_container     TYPE REF TO /z2ui5/cl_ui5_view_builder
        value_state      TYPE string
        value_state_text TYPE string.

    CLASS-METHODS try_create_data
      IMPORTING
        name          TYPE string
      RETURNING
        VALUE(result) TYPE abap_bool.

    "! the lock argument of ENQUEUE_E_TABLE for one row: the key fields in
    "! their internal form, one after the other - empty (the whole table)
    "! when a key field is not character-like or the key is too long
    METHODS get_table_varkey
      IMPORTING
        row           TYPE data
        key_fields    TYPE /z2ui5/cl_rap_util=>ty_t_ddic_field
      RETURNING
        VALUE(result) TYPE string.

ENDCLASS.



CLASS /z2ui5/cl_rap_floorplan IMPLEMENTATION.

  METHOD set_extension.
    mo_ext = ext.
  ENDMETHOD.


  METHOD eml_available.

    DATA lo_type TYPE REF TO cl_abap_typedescr.
    cl_abap_typedescr=>describe_by_name(
      EXPORTING
        p_name         = `IF_ABAP_BEHV`
      RECEIVING
        p_descr_ref    = lo_type
      EXCEPTIONS
        type_not_found = 1
        OTHERS         = 2 ).
    result = xsdbool( sy-subrc = 0 ).

  ENDMETHOD.


  METHOD query_available.

    DATA lo_type TYPE REF TO cl_abap_typedescr.
    cl_abap_typedescr=>describe_by_name(
      EXPORTING
        p_name         = `IF_RAP_QUERY_PROVIDER`
      RECEIVING
        p_descr_ref    = lo_type
      EXCEPTIONS
        type_not_found = 1
        OTHERS         = 2 ).
    result = xsdbool( sy-subrc = 0 ).

  ENDMETHOD.


  METHOD get_capabilities.

    DATA(lv_entity) = to_upper( entity_name ).
    IF lv_entity IS INITIAL.
      RETURN.
    ENDIF.

    IF eml_available( ) = abap_true.
      DATA(lv_bdef) = COND string( WHEN context-bdef IS NOT INITIAL THEN to_upper( context-bdef ) ELSE lv_entity ).
      DATA(lv_base) = |\\BDEF={ lv_bdef }\\ENTITY={ lv_entity }|.
      result-can_create = try_create_data( lv_base && `\TYPE=CREATE` ).
      "a child is created under its parent - by association, not alone
      IF context-association IS NOT INITIAL.
        "\ASSOC= is the documented form, \ASSOCIATION= the one used up to
        "2026-10 - whichever the system knows (z2ui5_cl_rap_eml)
        DATA(lv_parent_base) = |\\BDEF={ lv_bdef }\\ENTITY={ to_upper( context-parent ) }|.
        result-can_create = xsdbool(
          try_create_data( |{ lv_parent_base }\\ASSOC={ to_upper( context-association ) }\\TYPE=CREATE| ) = abap_true
          OR try_create_data( |{ lv_parent_base }\\ASSOCIATION={ to_upper( context-association ) }\\TYPE=CREATE| ) = abap_true ).
      ENDIF.
      result-can_update = try_create_data( lv_base && `\TYPE=UPDATE` ).
      result-can_delete = try_create_data( lv_base && `\TYPE=DELETE` ).
      result-is_rap_bo = xsdbool( result-can_create = abap_true
                               OR result-can_update = abap_true
                               OR result-can_delete = abap_true
                               OR try_create_data( lv_base && `\TYPE=READ_R` ) = abap_true ).
      IF result-is_rap_bo = abap_true.
        RETURN.
      ENDIF.
    ENDIF.

    "a transparent table - what the object page wrote before RAP support.
    "A CDS view is never writable with ABAP SQL, so it ends here read-only,
    "and so does a table until get_entity_capabilities( ) is told otherwise.
    "DD02L is read in z2ui5_cl_rap_platform - not in ABAP Cloud, which
    "releases neither it nor the write path of write_table_row (S_TABU_NAM,
    "ENQUEUE_E_TABLE): a table is read-only there
    IF /z2ui5/cl_rap_util=>get_environment( ) = /z2ui5/cl_rap_util=>cs_environment-cloud.
      RETURN.
    ENDIF.
    TRY.
        "read-only until the extension allows the writes
        result-is_table = /z2ui5/cl_rap_platform=>is_transparent_table( lv_entity ).
      CATCH cx_root ##NO_HANDLER.
    ENDTRY.

  ENDMETHOD.


  METHOD add_value_state.
    IF value_state IS INITIAL.
      RETURN.
    ENDIF.
    io_container->a( n = `valueState`
                     t = value_state
        )->a( n = `valueStateText`
              t = value_state_text ).
  ENDMETHOD.


  METHOD try_create_data.
    DATA lr_data TYPE REF TO data.
    TRY.
        CREATE DATA lr_data TYPE (name).
        result = abap_true.
      CATCH cx_root.
        result = abap_false.
    ENDTRY.
  ENDMETHOD.


  METHOD get_text.

    result = get_default_text( key ).

    IF mo_ext IS BOUND.
      mo_ext->get_text( EXPORTING key  = key
                        CHANGING  text = result ).
    ENDIF.

  ENDMETHOD.


  METHOD get_default_text.

    "German for a German logon, the text pool (English, translatable in
    "SE63) otherwise - and z2ui5_if_rap_ext~get_text changes any of them
    IF sy-langu = 'D'.
      result = SWITCH #( key
        WHEN cs_text-create       THEN `Anlegen`
        WHEN cs_text-edit         THEN `Bearbeiten`
        WHEN cs_text-delete       THEN `Löschen`
        WHEN cs_text-save         THEN `Sichern`
        WHEN cs_text-cancel       THEN `Abbrechen`
        WHEN cs_text-ok           THEN `OK`
        WHEN cs_text-go           THEN `Start`
        WHEN cs_text-refresh      THEN `Aktualisieren`
        WHEN cs_text-search       THEN `Suchen`
        WHEN cs_text-yes          THEN `Ja`
        WHEN cs_text-no           THEN `Nein`
        WHEN cs_text-all          THEN `Alle`
        WHEN cs_text-general      THEN `Allgemein`
        WHEN cs_text-items        THEN `Einträge`
        WHEN cs_text-saved        THEN `Daten gesichert`
        WHEN cs_text-deleted      THEN `Daten gelöscht`
        WHEN cs_text-refreshed    THEN `Daten aktualisiert`
        WHEN cs_text-action_done  THEN `Aktion ausgeführt`
        WHEN cs_text-required     THEN `Bitte alle Pflichtfelder füllen`
        WHEN cs_text-read_only    THEN `Diese Entität kann nicht geändert werden`
        WHEN cs_text-load_error   THEN `Daten konnten nicht gelesen werden`
        WHEN cs_text-no_selection THEN `Bitte mindestens eine Zeile markieren`
        WHEN cs_text-filter_hint  THEN `abc, a*c, =abc, !abc, a..z, >x - mehrere mit ; trennen`
        WHEN cs_text-create_title THEN `Anlegen`
        WHEN cs_text-sort         THEN `Sortieren`
        WHEN cs_text-more         THEN `Mehr`
        WHEN cs_text-no_authority THEN `Keine Berechtigung`
        WHEN cs_text-locked       THEN `Der Eintrag ist gesperrt`
        WHEN cs_text-changed      THEN `Der Eintrag wurde inzwischen geändert - bitte neu lesen`
        WHEN cs_text-discard_draft THEN `Entwurf verwerfen`
        WHEN cs_text-no_launchpad THEN `Diese Navigation gibt es nur im Fiori Launchpad`
        WHEN cs_text-not_found    THEN `Kein Eintrag gefunden`
        WHEN cs_text-export       THEN `Exportieren`
        WHEN cs_text-copy_link    THEN `Link kopieren`
        WHEN cs_text-link_copied  THEN `Link kopiert`
        WHEN cs_text-standard     THEN `Standard`
        WHEN cs_text-save_view    THEN `Sicht sichern`
        WHEN cs_text-delete_view  THEN `Sicht löschen`
        WHEN cs_text-view_name    THEN `Name`
        WHEN cs_text-as_default   THEN `Als Standard verwenden`
        WHEN cs_text-view_saved   THEN `Sicht gesichert`
        WHEN cs_text-columns      THEN `Spalten`
        WHEN cs_text-resume_draft THEN `Entwurf fortsetzen`
        WHEN cs_text-keep_draft   THEN `Entwurf behalten`
        WHEN cs_text-leave_draft  THEN `Ihren Entwurf behalten oder verwerfen?`
        WHEN cs_text-own_draft    THEN `Entwurf`
        WHEN cs_text-locked_by    THEN `Gesperrt von &1`
        WHEN cs_text-editing_status THEN `Bearbeitungsstatus`
        WHEN cs_text-own_drafts   THEN `Eigener Entwurf`
        WHEN cs_text-locked_other THEN `Von anderem Benutzer gesperrt`
        WHEN cs_text-unchanged    THEN `Ungeändert`
        WHEN cs_text-not_allowed  THEN `Für diesen Eintrag nicht erlaubt`
        WHEN cs_text-field_read_only THEN `Diese Felder können nicht geändert werden`
        WHEN cs_text-messages     THEN `Meldungen`
        WHEN cs_text-close        THEN `Schließen`
        WHEN cs_text-file_too_large THEN `Die Datei ist zu groß (höchstens &1 KB)`
        WHEN cs_text-file_type    THEN `Dieser Dateityp ist nicht erlaubt`
        WHEN cs_text-file_empty   THEN `Die Datei ist leer`
        WHEN cs_text-upload       THEN `Hochladen`
        WHEN cs_text-download     THEN `Herunterladen`
        WHEN cs_text-no_file      THEN `Keine Datei`
        WHEN cs_text-file_uploaded THEN `Datei übernommen - sichern, um sie zu speichern`
        WHEN cs_text-adapt_filters THEN `Filter anpassen`
        WHEN cs_text-define_conditions THEN `Bedingungen definieren`
        WHEN cs_text-include       THEN `Einschließen`
        WHEN cs_text-exclude       THEN `Ausschließen`
        WHEN cs_text-add_condition THEN `Hinzufügen`
        WHEN cs_text-op_eq         THEN `gleich`
        WHEN cs_text-op_ne         THEN `ungleich`
        WHEN cs_text-op_bt         THEN `zwischen`
        WHEN cs_text-op_gt         THEN `größer als`
        WHEN cs_text-op_ge         THEN `größer oder gleich`
        WHEN cs_text-op_lt         THEN `kleiner als`
        WHEN cs_text-op_le         THEN `kleiner oder gleich`
        WHEN cs_text-op_contains   THEN `enthält`
        WHEN cs_text-op_starts     THEN `beginnt mit`
        WHEN cs_text-op_ends       THEN `endet mit`
        WHEN cs_text-op_empty      THEN `leer`
        WHEN cs_text-move_up       THEN `Nach oben`
        WHEN cs_text-move_down     THEN `Nach unten`
        WHEN cs_text-width         THEN `Breite`
        WHEN cs_text-group_by      THEN `Gruppieren nach`
        WHEN cs_text-public        THEN `Öffentlich`
        WHEN cs_text-auto_apply    THEN `Automatisch anwenden`
        WHEN cs_text-press_go      THEN `Filter setzen und Start drücken`
        WHEN cs_text-remove        THEN `Entfernen`
        WHEN cs_text-change_info   THEN `Änderungsinformationen`
        WHEN cs_text-change_docs   THEN `Änderungen`
        WHEN cs_text-expand_all    THEN `Alle aufklappen`
        WHEN cs_text-collapse_all  THEN `Alle zuklappen`
        WHEN cs_text-create_child  THEN `Unterknoten anlegen`
        WHEN cs_text-total         THEN `Gesamt`
        WHEN cs_text-full_screen   THEN `Vollbild`
        WHEN cs_text-exit_full_screen THEN `Vollbild beenden`
        WHEN cs_text-select_one    THEN `Wählen Sie genau eine Zeile aus`
        WHEN cs_text-has_children  THEN `Der Knoten hat Unterknoten`
        WHEN cs_text-open          THEN `Öffnen`
        WHEN cs_text-toggle        THEN `Auf- oder zuklappen`
        WHEN cs_text-discard_changes THEN `Änderungen verwerfen`
        WHEN cs_text-leave_changes THEN `Ihre Änderungen sind nicht gesichert. Verwerfen?`
        WHEN cs_text-export_cut    THEN `Nur die ersten &1 Zeilen wurden exportiert`
        WHEN cs_text-invalid_value THEN `Ungültiger Wert`
        WHEN cs_text-export_pdf    THEN `Als PDF exportieren`
        ELSE key ).
    ELSE.
      "the text pool of this class, original language English - translate
      "it in SE63; the literal stands in when a system has no text pool
      result = SWITCH #( key
        WHEN cs_text-create        THEN 'Create'(001)
        WHEN cs_text-edit          THEN 'Edit'(002)
        WHEN cs_text-delete        THEN 'Delete'(003)
        WHEN cs_text-save          THEN 'Save'(004)
        WHEN cs_text-cancel        THEN 'Cancel'(005)
        WHEN cs_text-ok            THEN 'OK'(006)
        WHEN cs_text-go            THEN 'Go'(007)
        WHEN cs_text-refresh       THEN 'Refresh'(008)
        WHEN cs_text-search        THEN 'Search'(009)
        WHEN cs_text-yes           THEN 'Yes'(010)
        WHEN cs_text-no            THEN 'No'(011)
        WHEN cs_text-all           THEN 'All'(012)
        WHEN cs_text-general       THEN 'General'(013)
        WHEN cs_text-items         THEN 'items'(014)
        WHEN cs_text-saved         THEN 'Data saved'(015)
        WHEN cs_text-deleted       THEN 'Data deleted'(016)
        WHEN cs_text-refreshed     THEN 'Data refreshed'(017)
        WHEN cs_text-action_done   THEN 'Action executed'(018)
        WHEN cs_text-required      THEN 'Fill in all required fields'(019)
        WHEN cs_text-read_only     THEN 'This entity cannot be changed'(020)
        WHEN cs_text-load_error    THEN 'Could not load data'(021)
        WHEN cs_text-no_selection  THEN 'Select at least one row'(022)
        WHEN cs_text-filter_hint   THEN 'abc, a*c, =abc, !abc, a..z, >x - separate several with ;'(023)
        WHEN cs_text-create_title  THEN 'Create'(024)
        WHEN cs_text-sort          THEN 'Sort'(025)
        WHEN cs_text-more          THEN 'More'(026)
        WHEN cs_text-no_authority  THEN 'No authorization'(027)
        WHEN cs_text-locked        THEN 'The record is locked'(028)
        WHEN cs_text-changed       THEN 'The record was changed meanwhile - read it again'(029)
        WHEN cs_text-discard_draft THEN 'Discard draft'(030)
        WHEN cs_text-no_launchpad  THEN 'This navigation is only available in the Fiori launchpad'(031)
        WHEN cs_text-not_found     THEN 'No record found'(032)
        WHEN cs_text-export        THEN 'Export'(033)
        WHEN cs_text-copy_link     THEN 'Copy link'(034)
        WHEN cs_text-link_copied   THEN 'Link copied'(035)
        WHEN cs_text-standard      THEN 'Standard'(036)
        WHEN cs_text-save_view     THEN 'Save view'(037)
        WHEN cs_text-delete_view   THEN 'Delete view'(038)
        WHEN cs_text-view_name     THEN 'Name'(039)
        WHEN cs_text-as_default    THEN 'Use as default'(040)
        WHEN cs_text-view_saved    THEN 'View saved'(041)
        WHEN cs_text-columns       THEN 'Columns'(042)
        WHEN cs_text-resume_draft  THEN 'Resume draft'(043)
        WHEN cs_text-keep_draft    THEN 'Keep draft'(044)
        WHEN cs_text-leave_draft   THEN 'Keep your draft or discard it?'(045)
        WHEN cs_text-own_draft     THEN 'Draft'(046)
        WHEN cs_text-locked_by     THEN 'Locked by &1'(047)
        WHEN cs_text-editing_status THEN 'Editing status'(048)
        WHEN cs_text-own_drafts    THEN 'Own draft'(049)
        WHEN cs_text-locked_other  THEN 'Locked by another user'(050)
        WHEN cs_text-unchanged     THEN 'Unchanged'(051)
        WHEN cs_text-not_allowed   THEN 'Not allowed for this record'(052)
        WHEN cs_text-field_read_only THEN 'These fields cannot be changed'(053)
        WHEN cs_text-messages      THEN 'Messages'(054)
        WHEN cs_text-close         THEN 'Close'(055)
        WHEN cs_text-file_too_large THEN 'The file is too large (at most &1 KB)'(056)
        WHEN cs_text-file_type     THEN 'This file type is not allowed'(057)
        WHEN cs_text-file_empty    THEN 'The file is empty'(058)
        WHEN cs_text-upload        THEN 'Upload'(059)
        WHEN cs_text-download      THEN 'Download'(060)
        WHEN cs_text-no_file       THEN 'No file'(061)
        WHEN cs_text-file_uploaded THEN 'File taken over - save to keep it'(062)
        WHEN cs_text-adapt_filters  THEN 'Adapt filters'(063)
        WHEN cs_text-define_conditions THEN 'Define conditions'(064)
        WHEN cs_text-include        THEN 'Include'(065)
        WHEN cs_text-exclude        THEN 'Exclude'(066)
        WHEN cs_text-add_condition  THEN 'Add'(067)
        WHEN cs_text-op_eq          THEN 'equal to'(068)
        WHEN cs_text-op_ne          THEN 'not equal to'(069)
        WHEN cs_text-op_bt          THEN 'between'(070)
        WHEN cs_text-op_gt          THEN 'greater than'(071)
        WHEN cs_text-op_ge          THEN 'greater than or equal to'(072)
        WHEN cs_text-op_lt          THEN 'less than'(073)
        WHEN cs_text-op_le          THEN 'less than or equal to'(074)
        WHEN cs_text-op_contains    THEN 'contains'(075)
        WHEN cs_text-op_starts      THEN 'starts with'(076)
        WHEN cs_text-op_ends        THEN 'ends with'(077)
        WHEN cs_text-op_empty       THEN 'empty'(078)
        WHEN cs_text-move_up        THEN 'Move up'(079)
        WHEN cs_text-move_down      THEN 'Move down'(080)
        WHEN cs_text-width          THEN 'Width'(081)
        WHEN cs_text-group_by       THEN 'Group by'(082)
        WHEN cs_text-public         THEN 'Public'(083)
        WHEN cs_text-auto_apply     THEN 'Apply automatically'(084)
        WHEN cs_text-press_go       THEN 'Set the filters and press Go'(085)
        WHEN cs_text-remove         THEN 'Remove'(086)
        WHEN cs_text-change_info    THEN 'Change Information'(087)
        WHEN cs_text-change_docs    THEN 'Changes'(088)
        WHEN cs_text-expand_all     THEN 'Expand all'(089)
        WHEN cs_text-collapse_all   THEN 'Collapse all'(090)
        WHEN cs_text-create_child   THEN 'Create child'(091)
        WHEN cs_text-total          THEN 'Total'(092)
        WHEN cs_text-full_screen    THEN 'Full screen'(093)
        WHEN cs_text-exit_full_screen THEN 'Exit full screen'(094)
        WHEN cs_text-select_one     THEN 'Select exactly one row'(095)
        WHEN cs_text-has_children   THEN 'The node has children'(096)
        WHEN cs_text-open           THEN 'Open'(097)
        WHEN cs_text-toggle         THEN 'Expand or collapse'(098)
        WHEN cs_text-discard_changes THEN 'Discard changes'(099)
        WHEN cs_text-leave_changes  THEN 'Your changes are not saved. Discard them?'(100)
        WHEN cs_text-export_cut     THEN 'Only the first &1 rows were exported'(101)
        WHEN cs_text-invalid_value  THEN 'Invalid value'(102)
        WHEN cs_text-export_pdf     THEN 'Export as PDF'(103)
        ELSE key ).
    ENDIF.

  ENDMETHOD.


  METHOD adjust_entity.
    IF mo_ext IS BOUND.
      mo_ext->adjust_entity( EXPORTING floorplan = mv_floorplan
                             CHANGING  entity    = cs_entity ).
    ENDIF.
  ENDMETHOD.


  METHOD render_extension.
    IF mo_ext IS BOUND.
      mo_ext->extend_view( floorplan  = mv_floorplan
                           spot       = spot
                           container  = io_container
                           client     = client
                           section_id = section_id ).
    ENDIF.
  ENDMETHOD.


  METHOD ext_on_event.
    IF mo_ext IS BOUND.
      result = mo_ext->on_event( floorplan = mv_floorplan
                                 client    = client ).
    ENDIF.
  ENDMETHOD.


  METHOD select_rows.

    FIELD-SYMBOLS <lt_data> TYPE STANDARD TABLE.
    "the host structure - a dynamic WHERE names it as @<LS_HOST>-field
    "(cv_host), so the name of this field symbol is part of the contract
    FIELD-SYMBOLS <ls_host> TYPE any.
    DATA lt_virtual TYPE string_table.
    DATA lt_columns TYPE string_table.
    DATA lv_fields TYPE string.
    DATA lv_order_by TYPE string.
    DATA lv_corresponding TYPE abap_bool.
    DATA lv_count TYPE i.

    CLEAR: mv_read_error, mv_query_count, mv_query_count_of.
    IF host IS BOUND.
      ASSIGN host->* TO <ls_host>.
    ENDIF.

    DATA(lv_where) = get_ext_where( entity_name = entity_name
                                    where       = where ).
    DATA(ls_read) = get_read_info( entity_name ).

    TRY.
        "an unknown entity raises here - its text is the read error
        DATA(lt_comp) = CAST cl_abap_structdescr( cl_abap_typedescr=>describe_by_name( entity_name ) )->get_components( ).
        result = create_entity_table( entity_name    = entity_name
                                      with_selection = with_selection ).
        IF result IS NOT BOUND.
          mv_read_error = get_text( cs_text-load_error ).
          RETURN.
        ENDIF.
        ASSIGN result->* TO <lt_data>.

        "a custom entity: its query provider reads it - ABAP SQL cannot
        IF ls_read-query_class IS NOT INITIAL.
          query_rows( EXPORTING entity_name     = entity_name
                                query_class     = ls_read-query_class
                                where           = lv_where
                                host            = host
                                max_rows        = max_rows
                                order_by        = order_by
                                data            = result
                                count_requested = count_too
                      IMPORTING count           = lv_count ).
          IF count_too = abap_true.
            mv_query_count = lv_count.
            mv_query_count_of = |{ to_upper( entity_name ) }\|{ where }|.
          ENDIF.
        ELSE.
          "a virtual element has no column: the others are selected, and
          "a condition or sort criterion on it is left out
          LOOP AT ls_read-virtual_elements INTO DATA(ls_virtual).
            APPEND ls_virtual-name TO lt_virtual.
          ENDLOOP.
          lv_fields = `*`.
          lv_order_by = order_by.
          lv_corresponding = with_selection.
          IF lt_virtual IS NOT INITIAL.
            LOOP AT lt_comp INTO DATA(ls_comp).
              IF ls_comp-name <> cv_select_column AND NOT line_exists( lt_virtual[ table_line = ls_comp-name ] ).
                APPEND ls_comp-name TO lt_columns.
              ENDIF.
            ENDLOOP.
            lv_fields = concat_lines_of( table = lt_columns sep = `, ` ).
            lv_where = /z2ui5/cl_rap_util=>remove_where_fields( where  = lv_where
                                                               fields = lt_virtual ).
            lv_order_by = adjust_virtual_order_by( entity_name      = entity_name
                                                   order_by         = order_by
                                                   virtual_elements = ls_read-virtual_elements ).
            lv_corresponding = abap_true.
          ENDIF.

          "sorted in the database - UP TO n ROWS without an ORDER BY is n
          "arbitrary rows, and sorting them afterwards sorts the wrong ones
          IF lv_corresponding = abap_true AND lv_order_by IS NOT INITIAL.
            SELECT (lv_fields) FROM (entity_name)
              WHERE (lv_where)
              ORDER BY (lv_order_by)
              INTO CORRESPONDING FIELDS OF TABLE @<lt_data>
              UP TO @max_rows ROWS.
          ELSEIF lv_corresponding = abap_true.
            SELECT (lv_fields) FROM (entity_name)
              WHERE (lv_where)
              INTO CORRESPONDING FIELDS OF TABLE @<lt_data>
              UP TO @max_rows ROWS.
          ELSEIF lv_order_by IS NOT INITIAL.
            SELECT (lv_fields) FROM (entity_name)
              WHERE (lv_where)
              ORDER BY (lv_order_by)
              INTO TABLE @<lt_data>
              UP TO @max_rows ROWS.
          ELSE.
            SELECT (lv_fields) FROM (entity_name)
              WHERE (lv_where)
              INTO TABLE @<lt_data>
              UP TO @max_rows ROWS.
          ENDIF.
        ENDIF.
      CATCH cx_root INTO DATA(lx_read).
        mv_read_error = lx_read->get_text( ).
        CLEAR result.
        RETURN.
    ENDTRY.

    IF ls_read-query_class IS INITIAL AND ls_read-virtual_elements IS NOT INITIAL.
      calculate_virtual_elements( entity_name      = entity_name
                                  virtual_elements = ls_read-virtual_elements
                                  data             = result ).
    ENDIF.

    IF mo_ext IS BOUND.
      mo_ext->after_load( floorplan   = mv_floorplan
                          entity_name = entity_name
                          data        = result ).
    ENDIF.

  ENDMETHOD.


  METHOD get_ext_where.
    result = where.
    IF mo_ext IS BOUND.
      mo_ext->adjust_where( EXPORTING floorplan   = mv_floorplan
                                      entity_name = entity_name
                            CHANGING  where       = result ).
    ENDIF.
  ENDMETHOD.


  METHOD count_rows.

    DATA lt_virtual TYPE string_table.

    CLEAR mv_read_error.
    "counted with the rows of the same where - the provider runs once
    DATA(lv_counted) = xsdbool( mv_query_count_of IS NOT INITIAL
                                AND mv_query_count_of = |{ to_upper( entity_name ) }\|{ where }| ).
    DATA(lv_query_count) = mv_query_count.
    CLEAR: mv_query_count, mv_query_count_of.
    IF lv_counted = abap_true.
      result = lv_query_count.
      RETURN.
    ENDIF.
    DATA(lv_where) = get_ext_where( entity_name = entity_name
                                    where       = where ).
    DATA(ls_read) = get_read_info( entity_name ).
    TRY.
        IF ls_read-query_class IS NOT INITIAL.
          query_rows( EXPORTING entity_name     = entity_name
                                query_class     = ls_read-query_class
                                where           = lv_where
                                count_requested = abap_true
                      IMPORTING count           = result ).
          RETURN.
        ENDIF.
        LOOP AT ls_read-virtual_elements INTO DATA(ls_virtual).
          APPEND ls_virtual-name TO lt_virtual.
        ENDLOOP.
        lv_where = /z2ui5/cl_rap_util=>remove_where_fields( where  = lv_where
                                                           fields = lt_virtual ).
        SELECT COUNT(*) FROM (entity_name)
          WHERE (lv_where)
          INTO @result.
      CATCH cx_root INTO DATA(lx_read).
        mv_read_error = lx_read->get_text( ).
        result = 0.
    ENDTRY.

  ENDMETHOD.


  METHOD get_read_info.
    result = /z2ui5/cl_rap_util=>get_read_info( entity_name ).
    "the provider is called through the query interfaces - without them
    "there is nothing to read the entity with
    IF result-query_class IS NOT INITIAL AND query_available( ) = abap_false.
      CLEAR result-query_class.
    ENDIF.
  ENDMETHOD.


  METHOD query_rows.

    FIELD-SYMBOLS <ls_host> TYPE any.
    FIELD-SYMBOLS <lv_value> TYPE any.
    DATA lt_host TYPE /z2ui5/cl_rap_util=>ty_t_name_value.
    DATA lt_elements TYPE string_table.
    DATA lv_total TYPE int8.

    CLEAR count.

    "the host variables of a key condition as their values - a provider
    "cannot read @<LS_HOST>-field
    IF host IS BOUND.
      ASSIGN host->* TO <ls_host>.
      DATA(lo_host) = CAST cl_abap_structdescr( cl_abap_typedescr=>describe_by_data( <ls_host> ) ).
      LOOP AT lo_host->components INTO DATA(ls_host_comp).
        UNASSIGN <lv_value>.
        ASSIGN COMPONENT ls_host_comp-name OF STRUCTURE <ls_host> TO <lv_value>.
        IF <lv_value> IS ASSIGNED.
          APPEND VALUE #( name  = to_upper( ls_host_comp-name )
                          value = |{ <lv_value> }| ) TO lt_host.
        ENDIF.
      ENDLOOP.
    ENDIF.

    "every element of the entity is requested
    DATA(lo_struct) = CAST cl_abap_structdescr( cl_abap_typedescr=>describe_by_name( entity_name ) ).
    LOOP AT lo_struct->components INTO DATA(ls_comp).
      IF ls_comp-name <> cv_select_column.
        APPEND |{ ls_comp-name }| TO lt_elements.
      ENDIF.
    ENDLOOP.

    /z2ui5/cl_rap_query=>select(
      EXPORTING
        query_class = query_class
        entity_name = entity_name
        filter      = /z2ui5/cl_rap_util=>build_query_filter( where       = where
                                                             host_values = lt_host )
        sort        = /z2ui5/cl_rap_util=>parse_order_by( order_by )
        elements    = lt_elements
        page_size   = max_rows
        data        = data
        count       = count_requested
      IMPORTING
        total       = lv_total ).
    count = lv_total.

  ENDMETHOD.


  METHOD calculate_virtual_elements.

    "the types of IF_SADL_EXIT_CALC_ELEMENT_READ - its parameters are
    "passed by reference, so they have to be the same
    TYPES ty_t_elements TYPE SORTED TABLE OF string WITH UNIQUE DEFAULT KEY.
    DATA lt_elements TYPE ty_t_elements.
    DATA lt_original TYPE ty_t_elements.
    DATA lt_classes TYPE string_table.
    DATA lr_calculated TYPE REF TO data.
    DATA lo_calc TYPE REF TO object.
    DATA lv_index TYPE i.
    DATA(lv_entity) = to_upper( entity_name ).
    FIELD-SYMBOLS <lt_data> TYPE STANDARD TABLE.
    FIELD-SYMBOLS <lt_calculated> TYPE STANDARD TABLE.
    FIELD-SYMBOLS <ls_row> TYPE any.
    FIELD-SYMBOLS <ls_calculated> TYPE any.
    FIELD-SYMBOLS <lv_target> TYPE any.
    FIELD-SYMBOLS <lv_source> TYPE any.

    IF data IS NOT BOUND.
      RETURN.
    ENDIF.
    ASSIGN data->* TO <lt_data>.
    IF <lt_data> IS NOT ASSIGNED OR <lt_data> IS INITIAL.
      RETURN.
    ENDIF.

    LOOP AT virtual_elements INTO DATA(ls_virtual) WHERE calc_class IS NOT INITIAL.
      IF NOT line_exists( lt_classes[ table_line = ls_virtual-calc_class ] ).
        APPEND ls_virtual-calc_class TO lt_classes.
      ENDIF.
    ENDLOOP.

    LOOP AT lt_classes INTO DATA(lv_class).
      CLEAR: lt_elements, lt_original.
      LOOP AT virtual_elements INTO ls_virtual WHERE calc_class = lv_class.
        INSERT ls_virtual-name INTO TABLE lt_elements.
      ENDLOOP.
      TRY.
          CREATE OBJECT lo_calc TYPE (lv_class).
          CALL METHOD lo_calc->('IF_SADL_EXIT_CALC_ELEMENT_READ~GET_CALCULATION_INFO')
            EXPORTING
              it_requested_calc_elements = lt_elements
              iv_entity                  = lv_entity
            IMPORTING
              et_requested_orig_elements = lt_original.
          "every column is read already - the original elements it asks for
          "are there
          CREATE DATA lr_calculated LIKE <lt_data>.
          ASSIGN lr_calculated->* TO <lt_calculated>.
          <lt_calculated> = <lt_data>.
          CALL METHOD lo_calc->('IF_SADL_EXIT_CALC_ELEMENT_READ~CALCULATE')
            EXPORTING
              it_original_data           = <lt_data>
              it_requested_calc_elements = lt_elements
            CHANGING
              ct_calculated_data         = <lt_calculated>.
        CATCH cx_root.
          "the elements of this class stay empty, the rows are shown
          CONTINUE.
      ENDTRY.

      "only the calculated elements are taken over, row by row
      LOOP AT <lt_data> ASSIGNING <ls_row>.
        lv_index = sy-tabix.
        UNASSIGN <ls_calculated>.
        READ TABLE <lt_calculated> INDEX lv_index ASSIGNING <ls_calculated>.
        IF <ls_calculated> IS NOT ASSIGNED.
          EXIT.
        ENDIF.
        LOOP AT lt_elements INTO DATA(lv_element).
          UNASSIGN: <lv_target>, <lv_source>.
          ASSIGN COMPONENT lv_element OF STRUCTURE <ls_row> TO <lv_target>.
          ASSIGN COMPONENT lv_element OF STRUCTURE <ls_calculated> TO <lv_source>.
          IF <lv_target> IS ASSIGNED AND <lv_source> IS ASSIGNED.
            <lv_target> = <lv_source>.
          ENDIF.
        ENDLOOP.
      ENDLOOP.
    ENDLOOP.

  ENDMETHOD.


  METHOD adjust_virtual_order_by.

    "the type of IF_SADL_EXIT_SORT_TRANSFORM=>TT_SORT_ELEMENTS - passed by
    "reference, so it has to be the same
    TYPES:
      BEGIN OF ty_s_sort_element,
        name    TYPE string,
        reverse TYPE abap_bool,
      END OF ty_s_sort_element.
    TYPES ty_t_sort_elements TYPE STANDARD TABLE OF ty_s_sort_element WITH DEFAULT KEY.
    DATA lt_mapped TYPE ty_t_sort_elements.
    DATA lt_sort TYPE /z2ui5/cl_rap_util=>ty_t_sort.
    DATA lo_sort TYPE REF TO object.
    DATA(lv_entity) = to_upper( entity_name ).

    LOOP AT /z2ui5/cl_rap_util=>parse_order_by( order_by ) INTO DATA(ls_sort).
      READ TABLE virtual_elements INTO DATA(ls_virtual) WITH KEY name = ls_sort-field.
      IF sy-subrc <> 0.
        APPEND ls_sort TO lt_sort.
        CONTINUE.
      ENDIF.
      IF ls_virtual-sort_class IS INITIAL.
        CONTINUE.
      ENDIF.
      CLEAR lt_mapped.
      TRY.
          CREATE OBJECT lo_sort TYPE (ls_virtual-sort_class).
          CALL METHOD lo_sort->('IF_SADL_EXIT_SORT_TRANSFORM~MAP_ELEMENT')
            EXPORTING
              iv_entity        = lv_entity
              iv_element       = ls_sort-field
            IMPORTING
              et_sort_elements = lt_mapped.
        CATCH cx_root ##NO_HANDLER.
          "not sorted by it
      ENDTRY.
      LOOP AT lt_mapped INTO DATA(ls_mapped).
        DATA(lv_name) = to_upper( ls_mapped-name ).
        IF line_exists( virtual_elements[ name = lv_name ] ) OR line_exists( lt_sort[ field = lv_name ] ).
          CONTINUE.
        ENDIF.
        "reverse: the element sorts the other way round than the virtual one
        APPEND VALUE #( field      = lv_name
                        descending = xsdbool( ls_sort-descending <> ls_mapped-reverse ) ) TO lt_sort.
      ENDLOOP.
    ENDLOOP.

    result = /z2ui5/cl_rap_util=>order_by_to_string( lt_sort ).

  ENDMETHOD.


  METHOD aggregate_rows.
    DATA(lr_rows) = select_rows( entity_name = entity_name
                                 where       = where
                                 max_rows    = cv_aggregate_max ).
    result = /z2ui5/cl_rap_util=>aggregate_rows( data     = lr_rows
                                                group_by = group_by
                                                measure  = measure
                                                method   = method ).
  ENDMETHOD.


  METHOD get_load_error.
    result = |{ get_text( cs_text-load_error ) }: { entity_name }|.
    IF mv_read_error IS NOT INITIAL.
      result = |{ result } - { mv_read_error }|.
    ENDIF.
  ENDMETHOD.


  METHOD build_filter_condition.
    result = /z2ui5/cl_rap_util=>build_filter_condition( is_field = is_field
                                                        value    = value
                                                        exact    = exact ).
  ENDMETHOD.


  METHOD build_search_condition.
    IF mo_ext IS BOUND AND condense( search ) <> ``.
      mo_ext->build_search_condition(
        EXPORTING floorplan   = mv_floorplan
                  entity_name = entity_name
                  fields      = it_fields
                  search      = search
                  threshold   = /z2ui5/cl_rap_util=>get_search_fuzziness( it_fields )
        CHANGING  condition   = result ).
      IF result IS NOT INITIAL.
        RETURN.
      ENDIF.
    ENDIF.
    result = /z2ui5/cl_rap_util=>build_search_condition( it_fields = it_fields
                                                        search    = search ).
  ENDMETHOD.


  METHOD criticality_expression.
    "5 is Information since 2026-10, third round
    result = /z2ui5/cl_rap_util=>criticality_binding( criticality = crit_field
                                                     kind        = kind ).
  ENDMETHOD.


  METHOD criticality_state.
    result = SWITCH #( value
      WHEN 1 THEN `Error`
      WHEN 2 THEN `Warning`
      WHEN 3 THEN `Success`
      WHEN 5 THEN `Information`
      ELSE `None` ).
  ENDMETHOD.


  METHOD refresh_value_lists.
    IF get_value_list_key( it_fields = it_fields
                           record    = record ) <> mv_value_list_key.
      prepare_value_lists( it_fields = it_fields
                           record    = record ).
    ENDIF.
  ENDMETHOD.


  METHOD get_value_list_fields.
    LOOP AT it_fields INTO DATA(ls_field)
      WHERE value_help-is_dropdown = abap_true AND is_hidden = abap_false.
      LOOP AT ls_field-value_help-additional_binding INTO DATA(ls_bind)
        WHERE local_element IS NOT INITIAL.
        IF ls_bind-usage IS NOT INITIAL AND to_upper( ls_bind-usage ) NS `FILTER`.
          CONTINUE.
        ENDIF.
        DATA(lv_local) = to_upper( ls_bind-local_element ).
        IF NOT line_exists( result[ table_line = lv_local ] ).
          APPEND lv_local TO result.
        ENDIF.
      ENDLOOP.
    ENDLOOP.
  ENDMETHOD.


  METHOD get_value_list_key.
    FIELD-SYMBOLS <lv_key_value> TYPE any.
    LOOP AT get_value_list_fields( it_fields ) INTO DATA(lv_name).
      ASSIGN COMPONENT lv_name OF STRUCTURE record TO <lv_key_value>.
      IF sy-subrc = 0.
        result = |{ result }{ lv_name }={ <lv_key_value> };|.
      ENDIF.
    ENDLOOP.
  ENDMETHOD.


  METHOD prepare_value_lists.

    DATA lt_comp TYPE cl_abap_structdescr=>component_table.
    DATA lt_lists TYPE STANDARD TABLE OF REF TO data WITH DEFAULT KEY.
    FIELD-SYMBOLS <ls_lists> TYPE any.
    FIELD-SYMBOLS <lt_target> TYPE any.
    FIELD-SYMBOLS <lt_source> TYPE any.

    DATA lr_rows TYPE REF TO data.
    FIELD-SYMBOLS <lt_fixed> TYPE ty_t_name_value.

    DATA lv_list_where TYPE string.
    DATA lt_list_filters TYPE /z2ui5/cl_rap_util=>ty_t_name_value.

    CLEAR: mr_value_lists, mt_dropdown_text, mv_value_list_key.
    IF record IS SUPPLIED.
      mv_value_list_key = get_value_list_key( it_fields = it_fields
                                              record    = record ).
    ENDIF.

    LOOP AT it_fields INTO DATA(ls_field)
      WHERE value_help-is_dropdown = abap_true AND is_hidden = abap_false.
      IF line_exists( lt_comp[ name = ls_field-name ] ).
        CONTINUE.
      ENDIF.
      "the fixed values of the field's domain (added 2026-10, third round)
      IF ls_field-value_help-fixed_values IS NOT INITIAL.
        CREATE DATA lr_rows TYPE ty_t_name_value.
        ASSIGN lr_rows->* TO <lt_fixed>.
        <lt_fixed> = ls_field-value_help-fixed_values.
      ELSE.
        "in the order of the element - a stable list, the same each time
        "(since 2026-11)
        DATA(ls_list_entity) = /z2ui5/cl_rap_util=>read_entity( ls_field-value_help-entity_name ).
        "restricted like the value help: the FILTER bindings, by the record
        "and by constants (since 2026-12)
        CLEAR lv_list_where.
        IF record IS SUPPLIED.
          lt_list_filters = /z2ui5/cl_rap_util=>get_value_help_filters( it_bindings = ls_field-value_help-additional_binding
                                                                      source      = record ).
        ELSE.
          lt_list_filters = /z2ui5/cl_rap_util=>get_value_help_filters( ls_field-value_help-additional_binding ).
        ENDIF.
        LOOP AT lt_list_filters INTO DATA(ls_list_filter).
          READ TABLE ls_list_entity-fields INTO DATA(ls_list_filter_field)
            WITH KEY name = to_upper( ls_list_filter-name ).
          IF sy-subrc <> 0.
            CONTINUE.
          ENDIF.
          DATA(lv_list_cond) = build_filter_condition( is_field = ls_list_filter_field
                                                       value    = ls_list_filter-value
                                                       exact    = abap_true ).
          IF lv_list_cond IS INITIAL.
            CONTINUE.
          ENDIF.
          lv_list_where = COND #( WHEN lv_list_where IS INITIAL THEN lv_list_cond
                                  ELSE |{ lv_list_where } AND { lv_list_cond }| ).
        ENDLOOP.
        lr_rows = select_rows( entity_name = ls_field-value_help-entity_name
                               where       = lv_list_where
                               order_by    = /z2ui5/cl_rap_util=>get_default_order_by(
                                               is_entity = ls_list_entity
                                               first     = ls_field-value_help-element ) ).
        IF lr_rows IS NOT BOUND.
          CONTINUE.
        ENDIF.
        "the entries' text: the text element of the value help's element
        READ TABLE ls_list_entity-fields INTO DATA(ls_list_element) WITH KEY name = ls_field-value_help-element.
        IF sy-subrc = 0 AND ls_list_element-text_element IS NOT INITIAL
          AND line_exists( ls_list_entity-fields[ name = ls_list_element-text_element ] ).
          APPEND VALUE #( name = ls_field-name value = ls_list_element-text_element ) TO mt_dropdown_text.
        ENDIF.
      ENDIF.
      APPEND VALUE #( name = ls_field-name
                      type = CAST cl_abap_datadescr( cl_abap_typedescr=>describe_by_data_ref( lr_rows ) ) )
        TO lt_comp.
      APPEND lr_rows TO lt_lists.
    ENDLOOP.

    IF lt_comp IS NOT INITIAL.
      DATA(lo_struct) = cl_abap_structdescr=>create( lt_comp ).
      CREATE DATA mr_value_lists TYPE HANDLE lo_struct.
      ASSIGN mr_value_lists->* TO <ls_lists>.
      LOOP AT lt_lists INTO DATA(lr_list).
        ASSIGN COMPONENT sy-tabix OF STRUCTURE <ls_lists> TO <lt_target>.
        ASSIGN lr_list->* TO <lt_source>.
        <lt_target> = <lt_source>.
      ENDLOOP.
    ENDIF.

    "the suggestions: an empty table per field with a value help that is
    "no dropdown - filled while the user types
    CLEAR: mr_suggestions, mt_suggest_text, mt_suggest_meta, lt_comp.
    LOOP AT it_fields INTO ls_field
      WHERE value_help-is_dropdown = abap_false AND value_help-entity_name IS NOT INITIAL
        AND value_help-element IS NOT INITIAL AND is_hidden = abap_false.
      IF line_exists( lt_comp[ name = ls_field-name ] ).
        CONTINUE.
      ENDIF.
      DATA(lr_empty) = create_entity_table( ls_field-value_help-entity_name ).
      IF lr_empty IS NOT BOUND.
        CONTINUE.
      ENDIF.
      APPEND VALUE #( name = ls_field-name
                      type = CAST cl_abap_datadescr( cl_abap_typedescr=>describe_by_data_ref( lr_empty ) ) )
        TO lt_comp.
      "the text of the element, shown next to it
      DATA(ls_vh_entity) = /z2ui5/cl_rap_util=>read_entity( ls_field-value_help-entity_name ).
      READ TABLE ls_vh_entity-fields INTO DATA(ls_element) WITH KEY name = ls_field-value_help-element.
      IF sy-subrc = 0 AND ls_element-text_element IS NOT INITIAL
        AND line_exists( ls_vh_entity-fields[ name = ls_element-text_element ] ).
        APPEND VALUE #( name = ls_field-name value = ls_element-text_element ) TO mt_suggest_text.
      ENDIF.
      "what a keystroke needs, so it reads no metadata
      DATA(ls_meta) = VALUE ty_s_suggest_meta( name     = ls_field-name
                                               order_by = /z2ui5/cl_rap_util=>get_default_order_by(
                                                            is_entity = ls_vh_entity
                                                            first     = ls_field-value_help-element ) ).
      DATA(lt_search_names) = /z2ui5/cl_rap_util=>get_search_fields( ls_vh_entity-fields ).
      LOOP AT ls_vh_entity-fields INTO DATA(ls_vh_field).
        IF ls_vh_field-name = ls_field-value_help-element
          OR line_exists( lt_search_names[ table_line = ls_vh_field-name ] ).
          APPEND ls_vh_field TO ls_meta-fields.
        ENDIF.
        IF line_exists( ls_field-value_help-additional_binding[ element = ls_vh_field-name ] ).
          APPEND ls_vh_field TO ls_meta-filter_fields.
        ENDIF.
      ENDLOOP.
      APPEND ls_meta TO mt_suggest_meta.
    ENDLOOP.
    IF lt_comp IS NOT INITIAL.
      DATA(lo_suggest) = cl_abap_structdescr=>create( lt_comp ).
      CREATE DATA mr_suggestions TYPE HANDLE lo_suggest.
    ENDIF.

  ENDMETHOD.


  METHOD load_suggestions.

    FIELD-SYMBOLS <ls_all> TYPE any.
    FIELD-SYMBOLS <lt_target> TYPE STANDARD TABLE.
    FIELD-SYMBOLS <lt_rows> TYPE STANDARD TABLE.

    DATA(lv_field) = client->get_event_arg( ).
    DATA(lv_text) = condense( client->get_event_arg( 2 ) ).
    IF mr_suggestions IS NOT BOUND.
      RETURN.
    ENDIF.
    ASSIGN mr_suggestions->* TO <ls_all>.
    ASSIGN COMPONENT lv_field OF STRUCTURE <ls_all> TO <lt_target>.
    IF sy-subrc <> 0.
      RETURN.
    ENDIF.
    CLEAR <lt_target>.
    READ TABLE it_fields INTO DATA(ls_field) WITH KEY name = lv_field.
    IF sy-subrc <> 0 OR lv_text IS INITIAL.
      RETURN.
    ENDIF.

    "the element starts with the text, or a text field contains it - the
    "fields as prepare_value_lists( ) kept them, else read
    DATA lt_or TYPE string_table.
    DATA lt_vh_fields TYPE /z2ui5/cl_rap_util=>ty_t_field_info.
    DATA lt_filter_fields TYPE /z2ui5/cl_rap_util=>ty_t_field_info.
    DATA lv_suggest_order TYPE string.
    READ TABLE mt_suggest_meta INTO DATA(ls_meta) WITH KEY name = lv_field.
    IF sy-subrc = 0.
      lt_vh_fields = ls_meta-fields.
      lt_filter_fields = ls_meta-filter_fields.
      lv_suggest_order = ls_meta-order_by.
    ELSE.
      DATA(ls_vh_entity) = /z2ui5/cl_rap_util=>read_entity( ls_field-value_help-entity_name ).
      lt_vh_fields = ls_vh_entity-fields.
      lt_filter_fields = ls_vh_entity-fields.
      lv_suggest_order = /z2ui5/cl_rap_util=>get_default_order_by( is_entity = ls_vh_entity
                                                                 first     = ls_field-value_help-element ).
    ENDIF.
    READ TABLE lt_vh_fields INTO DATA(ls_element) WITH KEY name = ls_field-value_help-element.
    IF sy-subrc = 0.
      "the user's own * and ; are text here, not the filter syntax
      DATA(lv_prefix) = replace( val = lv_text sub = `*` with = `` occ = 0 ).
      lv_prefix = replace( val = lv_prefix sub = `;` with = `` occ = 0 ).
      IF ls_element-type_kind = `CHAR` AND lv_prefix IS NOT INITIAL AND lv_prefix(1) CN `=!<>`.
        APPEND build_filter_condition( is_field = ls_element
                                       value    = |{ lv_prefix }*| ) TO lt_or.
      ENDIF.
    ENDIF.
    DATA(lv_search) = build_search_condition( it_fields = lt_vh_fields
                                              search    = lv_text ).
    IF lv_search IS NOT INITIAL.
      APPEND lv_search TO lt_or.
    ENDIF.
    DELETE lt_or WHERE table_line IS INITIAL.
    IF lt_or IS INITIAL.
      RETURN.
    ENDIF.
    DATA(lv_suggest_where) = |( { concat_lines_of( table = lt_or sep = ` OR ` ) } )|.

    "restricted like the value help: the FILTER bindings, by the record
    "being edited and by constants (since 2026-11)
    DATA lt_vh_filters TYPE /z2ui5/cl_rap_util=>ty_t_name_value.
    IF record IS SUPPLIED.
      lt_vh_filters = /z2ui5/cl_rap_util=>get_value_help_filters( it_bindings = ls_field-value_help-additional_binding
                                                                source      = record ).
    ELSE.
      lt_vh_filters = /z2ui5/cl_rap_util=>get_value_help_filters( ls_field-value_help-additional_binding ).
    ENDIF.
    LOOP AT lt_vh_filters INTO DATA(ls_vh_filter).
      READ TABLE lt_filter_fields INTO DATA(ls_filter_field) WITH KEY name = ls_vh_filter-name.
      IF sy-subrc <> 0.
        CONTINUE.
      ENDIF.
      DATA(lv_filter_cond) = build_filter_condition( is_field = ls_filter_field
                                                     value    = ls_vh_filter-value
                                                     exact    = abap_true ).
      IF lv_filter_cond IS NOT INITIAL.
        lv_suggest_where = |{ lv_suggest_where } AND { lv_filter_cond }|.
      ENDIF.
    ENDLOOP.

    DATA(lr_rows) = select_rows( entity_name = ls_field-value_help-entity_name
                                 where       = lv_suggest_where
                                 max_rows    = 20
                                 order_by    = lv_suggest_order ).
    IF lr_rows IS NOT BOUND.
      RETURN.
    ENDIF.
    ASSIGN lr_rows->* TO <lt_rows>.
    <lt_target> = <lt_rows>.

  ENDMETHOD.


  METHOD render_field_input.

    FIELD-SYMBOLS <ls_lists> TYPE any.
    FIELD-SYMBOLS <lt_list> TYPE any.

    FIELD-SYMBOLS <lv_input_text> TYPE any.

    DATA(lv_editable) = xsdbool( editable = abap_true AND is_field-is_readonly = abap_false ).

    "the text of the value beside an input (@ObjectModel.text.element of
    "record) - added 2026-10, third round
    UNASSIGN <lv_input_text>.
    IF record IS SUPPLIED AND is_field-text_element IS NOT INITIAL.
      ASSIGN COMPONENT is_field-text_element OF STRUCTURE record TO <lv_input_text>.
    ENDIF.

    "a file (@Semantics.largeObject): a download link and an upload
    "control - the RAWSTRING itself is never bound (added 2026-10, third
    "round)
    IF is_field-is_large_object = abap_true.
      IF record IS SUPPLIED.
        render_file_field( io_container = io_container
                           is_field     = is_field
                           client       = client
                           value        = value
                           record       = record
                           editable     = lv_editable ).
      ELSE.
        render_file_field( io_container = io_container
                           is_field     = is_field
                           client       = client
                           value        = value
                           editable     = lv_editable ).
      ENDIF.
      RETURN.
    ENDIF.

    IF is_field-is_boolean = abap_true.
      io_container->tag( `CheckBox`
          )->a( n = `selected`
                v = client->_bind( value )
          )->a( n = `editable`
                b = lv_editable ).
      RETURN.
    ENDIF.

    "a time stamp: a DateTimePicker in its time zone - bound to a value in
    "local time (mt_stamp_input), which apply_stamp_input writes back
    "(since 2026-12)
    IF is_field-is_timestamp = abap_true AND lv_editable = abap_true.
      DATA(lv_stamp_zone) = COND string( WHEN record IS SUPPLIED
                                         THEN get_stamp_zone( is_field = is_field
                                                              record   = record )
                                         ELSE get_stamp_zone( is_field ) ).
      IF NOT line_exists( mt_stamp_input[ name = is_field-name ] ).
        APPEND VALUE #( name = is_field-name ) TO mt_stamp_input.
      ENDIF.
      DATA(lv_stamp_index) = line_index( mt_stamp_input[ name = is_field-name ] ).
      ASSIGN mt_stamp_input[ lv_stamp_index ] TO FIELD-SYMBOL(<ls_stamp_input>).
      get_stamp_date_time( EXPORTING val       = value
                                     time_zone = lv_stamp_zone
                           IMPORTING date      = DATA(lv_stamp_date)
                                     time      = DATA(lv_stamp_time) ).
      <ls_stamp_input>-zone = lv_stamp_zone.
      <ls_stamp_input>-value = COND #( WHEN lv_stamp_date IS NOT INITIAL THEN |{ lv_stamp_date }{ lv_stamp_time }| ).
      <ls_stamp_input>-shown = <ls_stamp_input>-value.
      io_container->tag( `DateTimePicker`
          )->a( n = `value`
                v = client->_bind( val       = <ls_stamp_input>-value
                                   tab       = mt_stamp_input
                                   tab_index = lv_stamp_index )
          )->a( n = `valueFormat`
                v = `yyyyMMddHHmmss`
          )->a( n = `required`
                b = is_field-is_mandatory ).
      add_value_state( io_container     = io_container
                       value_state      = value_state
                       value_state_text = value_state_text ).
      RETURN.
    ENDIF.

    IF is_field-type_kind = `DATS`.
      "the model carries a date as 2024-01-15 (the core's JSON)
      io_container->tag( `DatePicker`
          )->a( n = `value`
                v = client->_bind( value )
          )->a( n = `valueFormat`
                v = `yyyy-MM-dd`
          )->a( n = `editable`
                b = lv_editable
          )->a( n = `required`
                b = is_field-is_mandatory ).
      add_value_state( io_container     = io_container
                       value_state      = value_state
                       value_state_text = value_state_text ).
      RETURN.
    ENDIF.

    IF is_field-type_kind = `TIMS`.
      io_container->tag( `TimePicker`
          )->a( n = `value`
                v = client->_bind( value )
          )->a( n = `valueFormat`
                v = `HH:mm:ss`
          )->a( n = `editable`
                b = lv_editable
          )->a( n = `required`
                b = is_field-is_mandatory ).
      add_value_state( io_container     = io_container
                       value_state      = value_state
                       value_state_text = value_state_text ).
      RETURN.
    ENDIF.

    IF is_field-is_multiline = abap_true OR is_field-type_kind = `STRING`.
      io_container->tag( `TextArea`
          )->a( n = `value`
                v = client->_bind( value )
          )->a( n = `rows`
                v = `3`
          )->a( n = `width`
                v = `100%`
          )->a( n = `editable`
                b = lv_editable
          )->a( n = `required`
                b = is_field-is_mandatory ).
      add_value_state( io_container     = io_container
                       value_state      = value_state
                       value_state_text = value_state_text ).
      RETURN.
    ENDIF.

    IF is_field-value_help-is_dropdown = abap_true AND mr_value_lists IS BOUND.
      ASSIGN mr_value_lists->* TO <ls_lists>.
      ASSIGN COMPONENT is_field-name OF STRUCTURE <ls_lists> TO <lt_list>.
      IF sy-subrc = 0.
        DATA(lv_key_path) = |\{{ is_field-value_help-element }\}|.
        "the entry's text - the value help's text element, the fixed
        "value's text - and its key beside it (added 2026-10, third round)
        DATA(lv_list_text_path) = lv_key_path.
        READ TABLE mt_dropdown_text INTO DATA(ls_dropdown_text) WITH KEY name = is_field-name.
        IF sy-subrc = 0.
          lv_list_text_path = |\{{ ls_dropdown_text-value }\}|.
        ELSEIF is_field-value_help-text_element IS NOT INITIAL.
          lv_list_text_path = |\{{ is_field-value_help-text_element }\}|.
        ENDIF.
        "the core prefix is declared here, so no view has to carry it for
        "a ComboBox it may never render
        io_container->ele( `ComboBox`
            )->a( n = `xmlns:core`
                  v = `sap.ui.core`
            )->a( n = `selectedKey`
                  v = client->_bind( value )
            )->a( n = `items`
                  v = client->_bind( <lt_list> )
            )->a( n = `editable`
                  b = lv_editable
            )->a( n = `required`
                  b = is_field-is_mandatory
            )->a( n = `showSecondaryValues`
                  b = xsdbool( lv_list_text_path <> lv_key_path )
            )->tag( n  = `ListItem`
                    ns = `core`
                )->a( n = `key`
                      v = lv_key_path
                )->a( n = `text`
                      v = lv_list_text_path
                )->a( n = `additionalText`
                      v = lv_key_path ).
        add_value_state( io_container     = io_container
                         value_state      = value_state
                         value_state_text = value_state_text ).
        RETURN.
      ENDIF.
    ENDIF.

    IF is_field-value_help-entity_name IS NOT INITIAL AND vh_event IS NOT INITIAL.
      DATA(lo_input) = io_container->ele( `Input`
          )->a( n = `value`
                v = client->_bind( value )
          )->a( n = `showValueHelp`
                v = `true`
          )->a( n = `valueHelpRequest`
                v = client->_event( val = vh_event
                                    arg = is_field-name )
          )->a( n = `editable`
                b = lv_editable
          )->a( n = `required`
                b = is_field-is_mandatory ).
      IF <lv_input_text> IS ASSIGNED.
        lo_input->a( n = `description`
                     v = client->_bind( <lv_input_text> ) ).
      ENDIF.
      "suggestions while the user types - a per-keystroke wire: the last
      "keystroke is never lost and the busy indicator stays down
      IF mr_suggestions IS BOUND AND lv_editable = abap_true.
        ASSIGN mr_suggestions->* TO <ls_lists>.
        ASSIGN COMPONENT is_field-name OF STRUCTURE <ls_lists> TO <lt_list>.
        IF sy-subrc = 0.
          lo_input->a( n = `xmlns:core`
                       v = `sap.ui.core`
              )->a( n = `showSuggestion`
                    v = `true`
              )->a( n = `suggest`
                    v = client->_event( val    = cv_event_suggest
                                        t_arg  = VALUE #( ( is_field-name ) ( `${$parameters>/suggestValue}` ) )
                                        s_ctrl = VALUE #( check_queue_last = abap_true
                                                          check_no_busy    = abap_true ) )
              )->a( n = `suggestionItems`
                    v = client->_bind( <lt_list> ) ).
          DATA(lo_item) = lo_input->ele( `suggestionItems`
              )->tag( n  = `ListItem`
                      ns = `core`
                  )->a( n = `text`
                        v = |\{{ is_field-value_help-element }\}| ).
          READ TABLE mt_suggest_text INTO DATA(ls_text) WITH KEY name = is_field-name.
          IF sy-subrc = 0.
            lo_item->a( n = `additionalText`
                        v = |\{{ ls_text-value }\}| ).
          ENDIF.
        ENDIF.
      ENDIF.
      add_value_state( io_container     = io_container
                       value_state      = value_state
                       value_state_text = value_state_text ).
      RETURN.
    ENDIF.

    IF is_field-type_kind = `CHAR` AND is_field-length > 0.
      DATA(lo_char_input) = io_container->tag( `Input`
          )->a( n = `value`
                v = client->_bind( value )
          )->a( n = `maxLength`
                v = |{ is_field-length }|
          )->a( n = `editable`
                b = lv_editable
          )->a( n = `required`
                b = is_field-is_mandatory ).
      IF <lv_input_text> IS ASSIGNED.
        lo_char_input->a( n = `description`
                          v = client->_bind( <lv_input_text> ) ).
      ENDIF.
      add_value_state( io_container     = io_container
                       value_state      = value_state
                       value_state_text = value_state_text ).
      RETURN.
    ENDIF.

    io_container->tag( `Input`
        )->a( n = `value`
              v = client->_bind( value )
        )->a( n = `editable`
              b = lv_editable
        )->a( n = `required`
              b = is_field-is_mandatory ).
    add_value_state( io_container     = io_container
                     value_state      = value_state
                     value_state_text = value_state_text ).

  ENDMETHOD.


  METHOD open_value_help.

    DATA lt_filter TYPE ty_t_name_value.

    "additional bindings with usage FILTER (or no usage, which is both)
    "restrict the value help by what is already entered - and, since
    "2026-11, by a localConstant
    IF source IS SUPPLIED.
      lt_filter = /z2ui5/cl_rap_util=>get_value_help_filters( it_bindings = is_field-value_help-additional_binding
                                                            source      = source ).
    ELSE.
      lt_filter = /z2ui5/cl_rap_util=>get_value_help_filters( is_field-value_help-additional_binding ).
    ENDIF.

    mv_vh_target = is_field-name.

    "a collective value help: its first value help, the others to choose
    "(since 2026-12)
    DATA(lt_alternatives) = COND #( WHEN source IS SUPPLIED
                                    THEN get_value_help_alternatives( is_field = is_field
                                                                      source   = source )
                                    ELSE get_value_help_alternatives( is_field ) ).
    IF lt_alternatives IS NOT INITIAL.
      DATA(ls_first) = lt_alternatives[ 1 ].
      DATA(lo_collective) = NEW /z2ui5/cl_rap_value_help(
        cds_view_name = ls_first-entity_name
        element       = ls_first-element
        title         = is_field-label
        multi_select  = multi_select
        filters       = ls_first-filters
        alternatives  = lt_alternatives ).
      lo_collective->set_extension( mo_ext ).
      client->nav_app_call( lo_collective ).
      RETURN.
    ENDIF.

    DATA(lo_vh) = NEW /z2ui5/cl_rap_value_help(
      cds_view_name = is_field-value_help-entity_name
      element       = is_field-value_help-element
      title         = is_field-label
      multi_select  = multi_select
      filters       = lt_filter ).
    lo_vh->set_extension( mo_ext ).
    client->nav_app_call( lo_vh ).

  ENDMETHOD.


  METHOD get_invalid_fields.

    FIELD-SYMBOLS <lv_checked> TYPE any.
    DATA lt_check_and TYPE string_table.

    LOOP AT it_fields INTO DATA(ls_checked_field) WHERE value_helps IS NOT INITIAL.
      READ TABLE ls_checked_field-value_helps INTO DATA(ls_check_vh) WITH KEY use_for_validation = abap_true.
      IF sy-subrc <> 0 OR ls_check_vh-entity_name IS INITIAL.
        CONTINUE.
      ENDIF.
      ASSIGN COMPONENT ls_checked_field-name OF STRUCTURE record TO <lv_checked>.
      IF sy-subrc <> 0 OR <lv_checked> IS INITIAL.
        CONTINUE.
      ENDIF.
      DATA(ls_check_entity) = /z2ui5/cl_rap_util=>read_entity( ls_check_vh-entity_name ).
      DATA(lv_check_element) = COND string( WHEN ls_check_vh-element IS NOT INITIAL
                                            THEN ls_check_vh-element
                                            ELSE ls_checked_field-name ).
      READ TABLE ls_check_entity-fields INTO DATA(ls_check_target) WITH KEY name = lv_check_element.
      IF sy-subrc <> 0.
        CONTINUE.
      ENDIF.
      "the value, and what the FILTER bindings restrict it to
      CLEAR lt_check_and.
      APPEND build_filter_condition( is_field = ls_check_target
                                     value    = |{ <lv_checked> }|
                                     exact    = abap_true ) TO lt_check_and.
      LOOP AT /z2ui5/cl_rap_util=>get_value_help_filters( it_bindings = ls_check_vh-additional_binding
                                                         source      = record ) INTO DATA(ls_check_filter)
        WHERE value IS NOT INITIAL.
        READ TABLE ls_check_entity-fields INTO DATA(ls_check_filter_field) WITH KEY name = to_upper( ls_check_filter-name ).
        IF sy-subrc = 0.
          APPEND build_filter_condition( is_field = ls_check_filter_field
                                         value    = ls_check_filter-value
                                         exact    = abap_true ) TO lt_check_and.
        ENDIF.
      ENDLOOP.
      DELETE lt_check_and WHERE table_line IS INITIAL.
      IF count_rows( entity_name = ls_check_vh-entity_name
                     where       = concat_lines_of( table = lt_check_and sep = ` AND ` ) ) = 0.
        APPEND ls_checked_field-label TO result.
      ENDIF.
    ENDLOOP.

  ENDMETHOD.


  METHOD get_value_help_alternatives.

    DATA lt_alt_bindings TYPE /z2ui5/cl_rap_util=>ty_t_additional_binding.
    DATA lv_alt_count TYPE i.

    IF is_field-value_help-entity_name IS INITIAL.
      RETURN.
    ENDIF.
    DATA(ls_collective) = /z2ui5/cl_rap_util=>read_entity( is_field-value_help-entity_name ).
    IF ls_collective-collective_for IS INITIAL.
      RETURN.
    ENDIF.
    "the element of the collective value help the field is bound to
    DATA(lv_cvh_element) = COND string( WHEN is_field-value_help-element IS NOT INITIAL
                                        THEN is_field-value_help-element
                                        WHEN ls_collective-collective_for <> `*`
                                        THEN ls_collective-collective_for
                                        ELSE is_field-name ).
    READ TABLE ls_collective-fields INTO DATA(ls_cvh_field) WITH KEY name = lv_cvh_element.
    IF sy-subrc <> 0.
      RETURN.
    ENDIF.

    LOOP AT ls_cvh_field-value_helps INTO DATA(ls_alt_vh) WHERE entity_name IS NOT INITIAL.
      lv_alt_count = lv_alt_count + 1.
      "an additional binding names an element of the collective value help:
      "the field's binding of that element says which field of the record
      CLEAR lt_alt_bindings.
      LOOP AT ls_alt_vh-additional_binding INTO DATA(ls_alt_binding).
        IF ls_alt_binding-local_element IS NOT INITIAL.
          READ TABLE is_field-value_help-additional_binding INTO DATA(ls_field_binding)
            WITH KEY element = to_upper( ls_alt_binding-local_element ).
          IF sy-subrc <> 0 OR ls_field_binding-local_element IS INITIAL.
            CONTINUE.
          ENDIF.
          ls_alt_binding-local_element = ls_field_binding-local_element.
        ENDIF.
        APPEND ls_alt_binding TO lt_alt_bindings.
      ENDLOOP.
      APPEND VALUE #(
        name        = |{ lv_alt_count }|
        label       = COND #( WHEN ls_alt_vh-label IS NOT INITIAL THEN ls_alt_vh-label ELSE ls_alt_vh-entity_name )
        entity_name = ls_alt_vh-entity_name
        element     = COND #( WHEN ls_alt_vh-element IS NOT INITIAL THEN ls_alt_vh-element ELSE lv_cvh_element )
        filters     = COND #( WHEN source IS SUPPLIED
                              THEN /z2ui5/cl_rap_util=>get_value_help_filters( it_bindings = lt_alt_bindings
                                                                             source      = source )
                              ELSE /z2ui5/cl_rap_util=>get_value_help_filters( lt_alt_bindings ) ) )
        TO result.
    ENDLOOP.

  ENDMETHOD.


  METHOD get_value_help_result.

    "mv_vh_target says a value help was called - not check_app_prev_stack( ),
    "which answers whether THIS app has a caller: a floorplan that is the
    "root app (started directly, restored from a bookmark) has none, and its
    "value help results were dropped
    IF mv_vh_target IS INITIAL.
      RETURN.
    ENDIF.
    TRY.
        DATA(lo_vh) = CAST /z2ui5/cl_rap_value_help( client->get_app_prev( ) ).
        IF lo_vh->was_confirmed( ) = abap_true.
          result = lo_vh.
        ELSEIF lo_vh->load_error( ) IS NOT INITIAL.
          "the value help could not say it itself - a message queued before
          "nav_app_leave( ) does not reach the browser
          client->message_box_display( text = lo_vh->load_error( )
                                       type = `error` ).
        ENDIF.
      "a cast error, or a previous app the draft no longer has
      CATCH cx_root ##NO_HANDLER.
    ENDTRY.

  ENDMETHOD.


  METHOD apply_value_help.

    FIELD-SYMBOLS <lv_target> TYPE any.
    FIELD-SYMBOLS <lv_source> TYPE any.
    FIELD-SYMBOLS <ls_row> TYPE any.

    CLEAR value_help.
    DATA(lo_vh) = get_value_help_result( client ).
    DATA(lv_field) = mv_vh_target.
    CLEAR mv_vh_target.
    IF lo_vh IS NOT BOUND.
      RETURN.
    ENDIF.
    value_help = lo_vh.

    ASSIGN COMPONENT lv_field OF STRUCTURE target TO <lv_target>.
    IF sy-subrc = 0.
      <lv_target> = lo_vh->result_value( ).
    ENDIF.

    "additional bindings with usage RESULT (or no usage, which is both)
    READ TABLE it_fields INTO DATA(ls_field) WITH KEY name = lv_field.
    DATA(lv_found) = xsdbool( sy-subrc = 0 ).
    DATA(lr_row) = lo_vh->result( ).
    IF lv_found = abap_true AND lr_row IS BOUND.
      ASSIGN lr_row->* TO <ls_row>.
      LOOP AT ls_field-value_help-additional_binding INTO DATA(ls_bind)
        WHERE local_element IS NOT INITIAL AND element IS NOT INITIAL.
        IF ls_bind-usage IS NOT INITIAL AND ls_bind-usage NS `RESULT`.
          CONTINUE.
        ENDIF.
        ASSIGN COMPONENT ls_bind-element OF STRUCTURE <ls_row> TO <lv_source>.
        IF sy-subrc <> 0.
          CONTINUE.
        ENDIF.
        ASSIGN COMPONENT ls_bind-local_element OF STRUCTURE target TO <lv_target>.
        IF sy-subrc <> 0.
          CONTINUE.
        ENDIF.
        <lv_target> = <lv_source>.
      ENDLOOP.
    ENDIF.

    result = abap_true.

  ENDMETHOD.


  METHOD find_row_by_event_keys.

    DATA lt_values TYPE string_table.
    DO lines( key_fields ) TIMES.
      APPEND client->get_event_arg( arg_offset + sy-index ) TO lt_values.
    ENDDO.
    result = find_row_by_keys( data       = data
                               key_fields = key_fields
                               key_values = lt_values
                               index      = index ).

  ENDMETHOD.


  METHOD find_row_by_keys.

    FIELD-SYMBOLS <lt_data> TYPE STANDARD TABLE.
    FIELD-SYMBOLS <lv_val> TYPE any.
    DATA lv_row_index TYPE i.

    IF data IS NOT BOUND OR key_fields IS INITIAL OR lines( key_values ) < lines( key_fields ).
      RETURN.
    ENDIF.
    ASSIGN data->* TO <lt_data>.

    LOOP AT <lt_data> ASSIGNING FIELD-SYMBOL(<ls_row>).
      lv_row_index = sy-tabix.
      DATA(lv_match) = abap_true.
      LOOP AT key_fields INTO DATA(lv_key).
        DATA(lv_idx) = sy-tabix.
        ASSIGN COMPONENT lv_key OF STRUCTURE <ls_row> TO <lv_val>.
        IF sy-subrc <> 0
          OR normalize_key_value( |{ <lv_val> }| ) <> normalize_key_value( key_values[ lv_idx ] ).
          lv_match = abap_false.
          EXIT.
        ENDIF.
      ENDLOOP.
      IF lv_match = abap_true.
        IF index <= 0 OR lv_row_index = index.
          result = REF #( <ls_row> ).
          RETURN.
        ENDIF.
        IF result IS NOT BOUND.
          result = REF #( <ls_row> ).
        ENDIF.
      ENDIF.
    ENDLOOP.

  ENDMETHOD.


  METHOD add_table_columns.

    DATA lt_comp TYPE cl_abap_structdescr=>component_table.
    FIELD-SYMBOLS <lt_old> TYPE STANDARD TABLE.
    FIELD-SYMBOLS <lt_new> TYPE STANDARD TABLE.
    FIELD-SYMBOLS <ls_old> TYPE any.
    FIELD-SYMBOLS <ls_new> TYPE any.

    result = data.
    IF data IS NOT BOUND.
      RETURN.
    ENDIF.
    TRY.
        DATA(lo_table) = CAST cl_abap_tabledescr( cl_abap_typedescr=>describe_by_data_ref( data ) ).
        DATA(lo_line) = CAST cl_abap_structdescr( lo_table->get_table_line_type( ) ).
        lt_comp = lo_line->get_components( ).
        DATA(lv_before) = lines( lt_comp ).
        LOOP AT it_columns INTO DATA(ls_column).
          IF NOT line_exists( lt_comp[ name = ls_column-name ] ).
            APPEND ls_column TO lt_comp.
          ENDIF.
        ENDLOOP.
        IF lines( lt_comp ) = lv_before.
          RETURN.
        ENDIF.
        DATA(lo_new_table) = cl_abap_tabledescr=>create( cl_abap_structdescr=>create( lt_comp ) ).
        CREATE DATA result TYPE HANDLE lo_new_table.
        ASSIGN data->* TO <lt_old>.
        ASSIGN result->* TO <lt_new>.
        LOOP AT <lt_old> ASSIGNING <ls_old>.
          APPEND INITIAL LINE TO <lt_new> ASSIGNING <ls_new>.
          MOVE-CORRESPONDING <ls_old> TO <ls_new>.
        ENDLOOP.
      CATCH cx_root.
        result = data.
    ENDTRY.

  ENDMETHOD.


  METHOD create_entity_table.
    TRY.
        DATA(lo_struct) = CAST cl_abap_structdescr( cl_abap_typedescr=>describe_by_name( entity_name ) ).
        IF with_selection = abap_true.
          DATA(lt_comp) = lo_struct->get_components( ).
          IF NOT line_exists( lt_comp[ name = cv_select_column ] ).
            APPEND VALUE #( name = cv_select_column
                            type = CAST #( cl_abap_typedescr=>describe_by_name( `ABAP_BOOL` ) ) ) TO lt_comp.
          ENDIF.
          lo_struct = cl_abap_structdescr=>create( lt_comp ).
        ENDIF.
        DATA(lo_table) = cl_abap_tabledescr=>create( lo_struct ).
        CREATE DATA result TYPE HANDLE lo_table.
      CATCH cx_root.
        CLEAR result.
    ENDTRY.
  ENDMETHOD.


  METHOD navigate_to_intent.

    IF client->get( )-check_launchpad_active = abap_false.
      client->message_box_display( text = get_text( cs_text-no_launchpad ) ).
      RETURN.
    ENDIF.

    "two JSON objects - the frontend receives them as objects, not strings
    "a name given several times - the values of several selected rows - is
    "an array (added 2026-10, third round)
    DATA lt_params TYPE string_table.
    DATA lt_done TYPE string_table.
    DATA lt_values TYPE string_table.
    LOOP AT params INTO DATA(ls_param).
      IF line_exists( lt_done[ table_line = ls_param-name ] ).
        CONTINUE.
      ENDIF.
      APPEND ls_param-name TO lt_done.
      CLEAR lt_values.
      LOOP AT params INTO DATA(ls_same) WHERE name = ls_param-name.
        IF NOT line_exists( lt_values[ table_line = |"{ /z2ui5/cl_rap_util=>json_escape( ls_same-value ) }"| ] ).
          APPEND |"{ /z2ui5/cl_rap_util=>json_escape( ls_same-value ) }"| TO lt_values.
        ENDIF.
      ENDLOOP.
      DATA(lv_value) = COND string( WHEN lines( lt_values ) = 1 THEN lt_values[ 1 ]
                                    ELSE |[{ concat_lines_of( table = lt_values sep = `,` ) }]| ).
      APPEND |"{ /z2ui5/cl_rap_util=>json_escape( ls_param-name ) }":{ lv_value }| TO lt_params.
    ENDLOOP.
    DATA(lv_target) = |\{"semanticObject":"{ /z2ui5/cl_rap_util=>json_escape( semantic_object ) }",| &&
                      |"action":"{ /z2ui5/cl_rap_util=>json_escape( action ) }"\}|.
    DATA(lv_params) = |\{{ concat_lines_of( table = lt_params sep = `,` ) }\}|.
    client->follow_up_action( val   = client->cs_event-cross_app_nav_to_ext
                              t_arg = VALUE #( ( lv_target ) ( lv_params ) ) ).

  ENDMETHOD.


  METHOD get_association_text_key.

    DATA lt_values TYPE string_table.
    FIELD-SYMBOLS <lv_value> TYPE any.

    READ TABLE is_entity-associations INTO DATA(ls_assoc) WITH KEY name = is_field-text_association.
    IF sy-subrc <> 0.
      RETURN.
    ENDIF.
    LOOP AT ls_assoc-conditions INTO DATA(ls_condition).
      UNASSIGN <lv_value>.
      ASSIGN COMPONENT ls_condition-local OF STRUCTURE row TO <lv_value>.
      IF <lv_value> IS NOT ASSIGNED.
        CLEAR result.
        RETURN.
      ENDIF.
      APPEND condense( |{ <lv_value> }| ) TO lt_values.
    ENDLOOP.
    result = concat_lines_of( table = lt_values sep = `|` ).

  ENDMETHOD.


  METHOD read_association_texts.

    DATA lt_keys TYPE string_table.
    DATA lt_groups TYPE string_table.
    DATA lt_and TYPE string_table.
    DATA lt_target_values TYPE string_table.
    DATA lv_chunk TYPE i.
    FIELD-SYMBOLS <lt_rows> TYPE STANDARD TABLE.
    FIELD-SYMBOLS <lt_texts> TYPE STANDARD TABLE.
    FIELD-SYMBOLS <lv_value> TYPE any.
    FIELD-SYMBOLS <lv_text> TYPE any.

    IF data IS NOT BOUND OR is_field-text_association IS INITIAL.
      RETURN.
    ENDIF.
    READ TABLE is_entity-associations INTO DATA(ls_assoc) WITH KEY name = is_field-text_association.
    IF sy-subrc <> 0 OR ls_assoc-conditions IS INITIAL OR ls_assoc-target IS INITIAL.
      RETURN.
    ENDIF.
    DATA(ls_target) = /z2ui5/cl_rap_util=>read_entity( ls_assoc-target ).
    READ TABLE ls_target-fields INTO DATA(ls_text_field) WITH KEY is_semantic_text = abap_true.
    IF sy-subrc <> 0.
      RETURN.
    ENDIF.
    READ TABLE ls_target-fields INTO DATA(ls_language) WITH KEY is_language = abap_true.
    DATA(lv_language) = COND string( WHEN sy-subrc = 0
                                     THEN /z2ui5/cl_rap_util=>build_filter_condition( is_field = ls_language
                                                                                     value    = |{ sy-langu }|
                                                                                     exact    = abap_true ) ).

    "one condition per distinct value of the rows - at most 200
    ASSIGN data->* TO <lt_rows>.
    LOOP AT <lt_rows> ASSIGNING FIELD-SYMBOL(<ls_row>).
      DATA(lv_key) = get_association_text_key( is_entity = is_entity
                                               is_field  = is_field
                                               row       = <ls_row> ).
      IF lv_key IS INITIAL OR line_exists( lt_keys[ table_line = lv_key ] ).
        CONTINUE.
      ENDIF.
      CLEAR lt_and.
      LOOP AT ls_assoc-conditions INTO DATA(ls_condition).
        READ TABLE ls_target-fields INTO DATA(ls_target_field) WITH KEY name = ls_condition-target.
        ASSIGN COMPONENT ls_condition-local OF STRUCTURE <ls_row> TO <lv_value>.
        IF sy-subrc <> 0 OR ls_target_field-name <> ls_condition-target.
          RETURN.
        ENDIF.
        APPEND /z2ui5/cl_rap_util=>build_filter_condition( is_field = ls_target_field
                                                          value    = condense( |{ <lv_value> }| )
                                                          exact    = abap_true ) TO lt_and.
      ENDLOOP.
      APPEND lv_key TO lt_keys.
      APPEND |( { concat_lines_of( table = lt_and sep = ` AND ` ) } )| TO lt_groups.
      IF lines( lt_keys ) >= 200.
        EXIT.
      ENDIF.
    ENDLOOP.

    "50 values per read
    WHILE lt_groups IS NOT INITIAL.
      DATA(lt_chunk) = VALUE string_table( ).
      lv_chunk = 0.
      LOOP AT lt_groups INTO DATA(lv_group).
        lv_chunk = lv_chunk + 1.
        IF lv_chunk > 50.
          EXIT.
        ENDIF.
        APPEND lv_group TO lt_chunk.
      ENDLOOP.
      DELETE lt_groups TO lines( lt_chunk ).
      DATA(lv_where) = |( { concat_lines_of( table = lt_chunk sep = ` OR ` ) } )|.
      IF lv_language IS NOT INITIAL.
        lv_where = |{ lv_where } AND { lv_language }|.
      ENDIF.
      DATA(lr_texts) = select_rows( entity_name = ls_assoc-target
                                    where       = lv_where
                                    max_rows    = 1000 ).
      IF lr_texts IS NOT BOUND.
        RETURN.
      ENDIF.
      ASSIGN lr_texts->* TO <lt_texts>.
      LOOP AT <lt_texts> ASSIGNING FIELD-SYMBOL(<ls_text>).
        CLEAR lt_target_values.
        LOOP AT ls_assoc-conditions INTO ls_condition.
          ASSIGN COMPONENT ls_condition-target OF STRUCTURE <ls_text> TO <lv_value>.
          IF sy-subrc = 0.
            APPEND condense( |{ <lv_value> }| ) TO lt_target_values.
          ENDIF.
        ENDLOOP.
        DATA(lv_text_key) = concat_lines_of( table = lt_target_values sep = `|` ).
        ASSIGN COMPONENT ls_text_field-name OF STRUCTURE <ls_text> TO <lv_text>.
        IF sy-subrc = 0 AND NOT line_exists( result[ name = lv_text_key ] ).
          APPEND VALUE #( name = lv_text_key value = |{ <lv_text> }| ) TO result.
        ENDIF.
      ENDLOOP.
    ENDWHILE.

  ENDMETHOD.


  METHOD read_association_target.

    DATA lt_values TYPE ty_t_name_value.
    FIELD-SYMBOLS <lv_value> TYPE any.
    FIELD-SYMBOLS <lt_rows> TYPE STANDARD TABLE.

    READ TABLE is_entity-associations INTO DATA(ls_assoc) WITH KEY name = to_upper( association ).
    IF sy-subrc <> 0 OR ls_assoc-conditions IS INITIAL OR ls_assoc-target IS INITIAL.
      RETURN.
    ENDIF.
    LOOP AT ls_assoc-conditions INTO DATA(ls_condition).
      UNASSIGN <lv_value>.
      ASSIGN COMPONENT ls_condition-local OF STRUCTURE row TO <lv_value>.
      IF <lv_value> IS NOT ASSIGNED.
        RETURN.
      ENDIF.
      APPEND VALUE #( name = ls_condition-target value = |{ <lv_value> }| ) TO lt_values.
    ENDLOOP.

    DATA(lr_rows) = select_by_keys( entity_name = ls_assoc-target
                                    keys        = lt_values ).
    IF lr_rows IS NOT BOUND.
      RETURN.
    ENDIF.
    ASSIGN lr_rows->* TO <lt_rows>.
    READ TABLE <lt_rows> INDEX 1 ASSIGNING FIELD-SYMBOL(<ls_row>).
    IF sy-subrc = 0.
      result = to_entity_row( entity_name = ls_assoc-target
                              row         = <ls_row> ).
    ENDIF.

  ENDMETHOD.


  METHOD to_entity_row.

    FIELD-SYMBOLS <ls_row> TYPE any.
    TRY.
        CREATE DATA result TYPE (entity_name).
        ASSIGN result->* TO <ls_row>.
        MOVE-CORRESPONDING row TO <ls_row>.
      CATCH cx_root.
        CREATE DATA result LIKE row.
        ASSIGN result->* TO <ls_row>.
        <ls_row> = row.
    ENDTRY.

  ENDMETHOD.


  METHOD get_selected_rows.

    FIELD-SYMBOLS <lt_data> TYPE STANDARD TABLE.
    FIELD-SYMBOLS <lt_result> TYPE STANDARD TABLE.
    FIELD-SYMBOLS <lv_selected> TYPE any.

    IF data IS NOT BOUND.
      RETURN.
    ENDIF.
    result = create_entity_table( entity_name ).
    IF result IS NOT BOUND.
      RETURN.
    ENDIF.
    ASSIGN result->* TO <lt_result>.
    ASSIGN data->* TO <lt_data>.

    LOOP AT <lt_data> ASSIGNING FIELD-SYMBOL(<ls_row>).
      ASSIGN COMPONENT cv_select_column OF STRUCTURE <ls_row> TO <lv_selected>.
      IF sy-subrc <> 0 OR <lv_selected> = abap_false.
        CONTINUE.
      ENDIF.
      APPEND INITIAL LINE TO <lt_result> ASSIGNING FIELD-SYMBOL(<ls_result>).
      MOVE-CORRESPONDING <ls_row> TO <ls_result>.
    ENDLOOP.

  ENDMETHOD.


  METHOD write_row.

    DATA lv_cancel TYPE abap_bool.
    DATA lr_row TYPE REF TO data.
    FIELD-SYMBOLS <ls_row> TYPE any.

    "decided here, not by the buttons - an event can arrive without one
    DATA(ls_caps) = get_entity_capabilities( entity_name = entity_name
                                             context     = context ).
    DATA(lv_allowed) = SWITCH abap_bool( operation
      WHEN `CREATE` THEN ls_caps-can_create
      WHEN `UPDATE` THEN ls_caps-can_update
      WHEN `DELETE` THEN ls_caps-can_delete
      ELSE abap_false ).
    IF lv_allowed = abap_false.
      APPEND get_text( cs_text-read_only ) TO result-messages.
      RETURN.
    ENDIF.

    "the record's own permissions, its read-only fields and - without a
    "draft - that nobody changed it meanwhile (since 2026-10, third round)
    IF check = abap_true AND ls_caps-is_rap_bo = abap_true AND ( operation = `UPDATE` OR operation = `DELETE` ).
      IF original IS SUPPLIED.
        result-messages = check_rap_write( entity_name = entity_name
                                           operation   = operation
                                           row         = row
                                           original    = original
                                           context     = context ).
      ELSE.
        result-messages = check_rap_write( entity_name = entity_name
                                           operation   = operation
                                           row         = row
                                           original    = row
                                           context     = context ).
      ENDIF.
      IF result-messages IS NOT INITIAL.
        RETURN.
      ENDIF.
    ENDIF.

    CREATE DATA lr_row LIKE row.
    ASSIGN lr_row->* TO <ls_row>.
    <ls_row> = row.

    IF mo_ext IS BOUND.
      mo_ext->before_save( EXPORTING entity_name = entity_name
                                     operation   = operation
                                     data        = lr_row
                           CHANGING  messages    = result-messages
                                     cancel      = lv_cancel ).
      IF lv_cancel = abap_true.
        RETURN.
      ENDIF.
    ENDIF.

    IF ls_caps-is_rap_bo = abap_true.
      CASE operation.
        WHEN `CREATE`.
          result = /z2ui5/cl_rap_eml=>create( entity_name = entity_name
                                             row         = <ls_row>
                                             context     = context
                                             in_draft    = in_draft ).
        WHEN `UPDATE`.
          IF in_draft = abap_true.
            result = /z2ui5/cl_rap_eml=>update_draft( entity_name = entity_name
                                                     row         = <ls_row>
                                                     original    = original
                                                     context     = context ).
          ELSE.
            result = /z2ui5/cl_rap_eml=>update( entity_name = entity_name
                                               row         = <ls_row>
                                               original    = original
                                               context     = context ).
          ENDIF.
        WHEN `DELETE`.
          result = /z2ui5/cl_rap_eml=>delete( entity_name = entity_name
                                             row         = <ls_row>
                                             context     = context
                                             in_draft    = in_draft ).
      ENDCASE.
    ELSEIF original IS SUPPLIED.
      result = write_table_row( entity_name = entity_name
                                operation   = operation
                                row         = <ls_row>
                                original    = original ).
    ELSE.
      result = write_table_row( entity_name = entity_name
                                operation   = operation
                                row         = <ls_row> ).
    ENDIF.

    IF result-success = abap_true AND mo_ext IS BOUND
      AND NOT ( operation = `UPDATE` AND in_draft = abap_true ).
      mo_ext->after_save( entity_name = entity_name
                          operation   = operation
                          data        = lr_row ).
    ENDIF.

  ENDMETHOD.


  METHOD write_table_row.

    DATA lv_tabname TYPE c LENGTH 30.
    DATA lv_varkey TYPE c LENGTH 120.
    DATA lt_ddic TYPE /z2ui5/cl_rap_util=>ty_t_ddic_field.
    DATA lt_keys TYPE string_table.
    DATA lr_current TYPE REF TO data.
    DATA lr_seen TYPE REF TO data.
    "the host structure of the key condition (build_key_condition)
    FIELD-SYMBOLS <ls_host> TYPE any.
    FIELD-SYMBOLS <ls_current> TYPE any.
    FIELD-SYMBOLS <ls_seen> TYPE any.
    FIELD-SYMBOLS <lv_from> TYPE any.
    FIELD-SYMBOLS <lv_to> TYPE any.

    lv_tabname = to_upper( entity_name ).

    IF /z2ui5/cl_rap_util=>get_environment( ) = /z2ui5/cl_rap_util=>cs_environment-cloud.
      APPEND |{ get_text( cs_text-read_only ) }: { lv_tabname }| TO result-messages.
      RETURN.
    ENDIF.

    "the authorization of table maintenance by table name - what SM30 and
    "SE16 ask before a change (S_TABU_NAM, in z2ui5_cl_rap_platform: none
    "of the authorization object and the lock function modules is released
    "for ABAP Cloud, where this path is off)
    IF /z2ui5/cl_rap_platform=>check_table_authority( lv_tabname ) = abap_false.
      APPEND |{ get_text( cs_text-no_authority ) }: { lv_tabname }| TO result-messages.
      RETURN.
    ENDIF.

    TRY.
        DATA(lo_struct) = CAST cl_abap_structdescr( cl_abap_typedescr=>describe_by_name( lv_tabname ) ).
        lt_ddic = /z2ui5/cl_rap_util=>get_ddic_fields( lo_struct ).
      CATCH cx_root.
        CLEAR lt_ddic.
    ENDTRY.
    "the key without the client - ABAP SQL adds the client by itself
    LOOP AT lt_ddic INTO DATA(ls_ddic) WHERE keyflag = abap_true AND datatype <> `CLNT`.
      APPEND ls_ddic-fieldname TO lt_keys.
    ENDLOOP.
    IF lt_keys IS INITIAL.
      APPEND |{ get_text( cs_text-read_only ) }: { lv_tabname }| TO result-messages.
      RETURN.
    ENDIF.

    lv_varkey = get_table_varkey( row        = row
                                  key_fields = lt_ddic ).
    DATA(ls_lock) = /z2ui5/cl_rap_platform=>enqueue_table( tabname = lv_tabname
                                                          varkey  = lv_varkey ).
    IF ls_lock-subrc = 1.
      APPEND |{ get_text( cs_text-locked ) } ({ ls_lock-user })| TO result-messages.
      RETURN.
    ELSEIF ls_lock-subrc <> 0.
      APPEND get_text( cs_text-locked ) TO result-messages.
      RETURN.
    ENDIF.

    TRY.
        "still what the user saw? A change made meanwhile is reported, not
        "overwritten - and a row deleted meanwhile is not created again. An
        "update without the original can only check that the row is there
        IF operation <> `CREATE`.
          CREATE DATA lr_current TYPE (lv_tabname).
          ASSIGN lr_current->* TO <ls_current>.
          CREATE DATA lr_seen TYPE (lv_tabname).
          ASSIGN lr_seen->* TO <ls_seen>.
          IF operation = `UPDATE` AND original IS SUPPLIED.
            MOVE-CORRESPONDING original TO <ls_seen>.
          ELSE.
            MOVE-CORRESPONDING row TO <ls_seen>.
          ENDIF.
          ASSIGN row TO <ls_host>.
          DATA(lv_where) = build_key_condition( lt_keys ).
          SELECT SINGLE * FROM (lv_tabname)
            WHERE (lv_where)
            INTO @<ls_current>.
          IF sy-subrc <> 0.
            APPEND get_text( cs_text-changed ) TO result-messages.
          ELSE.
            "the client is the database's - not part of what was seen
            LOOP AT lt_ddic INTO ls_ddic WHERE datatype = `CLNT`.
              UNASSIGN <lv_from>.
              ASSIGN COMPONENT ls_ddic-fieldname OF STRUCTURE <ls_current> TO <lv_from>.
              UNASSIGN <lv_to>.
              ASSIGN COMPONENT ls_ddic-fieldname OF STRUCTURE <ls_seen> TO <lv_to>.
              IF <lv_from> IS ASSIGNED AND <lv_to> IS ASSIGNED.
                <lv_to> = <lv_from>.
              ENDIF.
              UNASSIGN: <lv_from>, <lv_to>.
            ENDLOOP.
            IF ( operation = `DELETE` OR original IS SUPPLIED ) AND <ls_seen> <> <ls_current>.
              APPEND get_text( cs_text-changed ) TO result-messages.
            ENDIF.
          ENDIF.
        ENDIF.

        IF result-messages IS INITIAL.
          CASE operation.
            WHEN `CREATE`.
              INSERT (lv_tabname) FROM @row.
            WHEN `UPDATE`.
              UPDATE (lv_tabname) FROM @row.
            WHEN `DELETE`.
              DELETE (lv_tabname) FROM @row.
          ENDCASE.
          "committed here: after main( ) the core rolls back the LUW of every
          "non-sticky app, so an uncommitted write showed "saved" and was gone
          IF sy-subrc = 0.
            COMMIT WORK.
            result-success = abap_true.
          ELSE.
            APPEND |{ operation } failed (sy-subrc { sy-subrc })| TO result-messages.
            ROLLBACK WORK.                               "#EC CI_ROLLBACK
          ENDIF.
        ENDIF.
      CATCH cx_root INTO DATA(lx).
        ROLLBACK WORK.                                   "#EC CI_ROLLBACK
        APPEND lx->get_text( ) TO result-messages.
    ENDTRY.

    /z2ui5/cl_rap_platform=>dequeue_table( tabname = lv_tabname
                                          varkey  = lv_varkey ).

  ENDMETHOD.


  METHOD get_table_varkey.

    DATA lv_buffer TYPE c LENGTH 120.
    DATA lv_offset TYPE i.
    FIELD-SYMBOLS <lv_value> TYPE any.

    LOOP AT key_fields INTO DATA(ls_field) WHERE keyflag = abap_true.
      DATA(lv_length) = ls_field-leng.
      "only character-like keys have an internal form that is their text
      IF ls_field-inttype NA `CNDT` OR lv_offset + lv_length > 120.
        RETURN.
      ENDIF.
      IF ls_field-datatype = `CLNT`.
        lv_buffer+lv_offset(lv_length) = sy-mandt.
      ELSE.
        ASSIGN COMPONENT ls_field-fieldname OF STRUCTURE row TO <lv_value>.
        IF sy-subrc <> 0.
          RETURN.
        ENDIF.
        lv_buffer+lv_offset(lv_length) = <lv_value>.
      ENDIF.
      lv_offset = lv_offset + lv_length.
    ENDLOOP.
    result = lv_buffer.

  ENDMETHOD.


  METHOD get_entity_capabilities.

    DATA(ls_entity) = get_capabilities( entity_name = entity_name
                                        context     = context ).
    result = ls_entity.
    IF mo_ext IS BOUND.
      mo_ext->adjust_capabilities( EXPORTING floorplan   = mv_floorplan
                                             entity_name = to_upper( entity_name )
                                   CHANGING  caps        = result ).
    ENDIF.

    "the extension decides what is offered, not what the entity is: it may
    "withhold an operation of a business object and allow the writes of a
    "table, but it cannot give a business object an operation its BDEF
    "does not have, nor make a CDS view writable
    result-is_rap_bo = ls_entity-is_rap_bo.
    result-is_table = ls_entity-is_table.
    IF ls_entity-is_rap_bo = abap_true.
      result-can_create = xsdbool( result-can_create = abap_true AND ls_entity-can_create = abap_true ).
      result-can_update = xsdbool( result-can_update = abap_true AND ls_entity-can_update = abap_true ).
      result-can_delete = xsdbool( result-can_delete = abap_true AND ls_entity-can_delete = abap_true ).
    ELSEIF ls_entity-is_table = abap_false.
      CLEAR: result-can_create, result-can_update, result-can_delete.
    ENDIF.
    IF ls_entity-is_rap_bo = abap_false.
      RETURN.
    ENDIF.

    "nor what GET PERMISSIONS forbids (since 2026-10, third round): global
    "feature control and authorization, an internal operation - and a
    "create by association as the parent's association allows it
    DATA(ls_perm) = get_permissions( entity_name = entity_name
                                     context     = context ).
    IF context-association IS NOT INITIAL AND context-parent IS NOT INITIAL.
      DATA(lv_parent) = to_upper( context-parent ).
      DATA(lr_parent) = create_host( entity_name = lv_parent
                                     values      = context-parent_keys ).
      IF lr_parent IS BOUND.
        ASSIGN lr_parent->* TO FIELD-SYMBOL(<ls_parent>).
        DATA(ls_parent_perm) = get_row_permissions( entity_name = lv_parent
                                                    context     = VALUE #( bdef      = context-bdef
                                                                           root_keys = context-root_keys )
                                                    row         = <ls_parent> ).
        result-can_create = xsdbool( result-can_create = abap_true
          AND /z2ui5/cl_rap_util=>is_permitted( ops  = ls_parent_perm-associations
                                               name = context-association ) = abap_true ).
      ENDIF.
    ELSEIF ls_perm-answered = abap_true.
      result-can_create = xsdbool( result-can_create = abap_true AND ls_perm-global-can_create = abap_true ).
    ENDIF.
    IF ls_perm-answered = abap_true.
      result-can_update = xsdbool( result-can_update = abap_true AND ls_perm-global-can_update = abap_true ).
      result-can_delete = xsdbool( result-can_delete = abap_true AND ls_perm-global-can_delete = abap_true ).
    ENDIF.

  ENDMETHOD.


  METHOD build_key_condition.

    DATA lt_and TYPE string_table.
    LOOP AT names INTO DATA(lv_name).
      DATA(lv_field) = to_upper( lv_name ).
      APPEND |{ lv_field } = @{ cv_host }-{ lv_field }| TO lt_and.
    ENDLOOP.
    result = concat_lines_of( table = lt_and sep = ` AND ` ).

  ENDMETHOD.


  METHOD select_by_keys.

    DATA lt_names TYPE string_table.
    LOOP AT keys INTO DATA(ls_key).
      APPEND ls_key-name TO lt_names.
    ENDLOOP.
    result = select_rows( entity_name = entity_name
                          where       = build_key_condition( lt_names )
                          max_rows    = 1
                          host        = create_host( entity_name = entity_name
                                                     values      = keys ) ).

  ENDMETHOD.


  METHOD create_host.

    TRY.
        CREATE DATA result TYPE (entity_name).
      CATCH cx_root.
        CLEAR result.
        RETURN.
    ENDTRY.
    ASSIGN result->* TO FIELD-SYMBOL(<ls_host>).
    /z2ui5/cl_rap_util=>set_fields_from_text( EXPORTING values    = values
                                             CHANGING  structure = <ls_host> ).

  ENDMETHOD.


  METHOD is_draft_enabled.
    IF eml_available( ) = abap_true AND bdef IS NOT INITIAL.
      result = /z2ui5/cl_rap_eml=>is_draft_enabled( bdef ).
    ENDIF.
  ENDMETHOD.


  METHOD run_draft_action.
    IF is_draft_enabled( bdef ) = abap_false.
      APPEND get_text( cs_text-read_only ) TO result-messages.
      RETURN.
    ENDIF.
    result = /z2ui5/cl_rap_eml=>run_root_action( bdef     = bdef
                                                action   = action
                                                keys     = root_keys
                                                is_draft = is_draft ).
  ENDMETHOD.


  METHOD write_draft.
    "write_row's UPDATE of a draft - the record of the object page is
    "checked by its own steps, a child row (check) like every write
    result = write_row( entity_name = entity_name
                        operation   = `UPDATE`
                        row         = row
                        original    = original
                        context     = context
                        in_draft    = abap_true
                        check       = check ).
  ENDMETHOD.


  METHOD run_action.

    DATA lv_cancel TYPE abap_bool.
    DATA lv_static TYPE abap_bool.
    DATA lr_rows TYPE REF TO data.
    FIELD-SYMBOLS <lt_rows> TYPE ANY TABLE.

    IF eml_available( ) = abap_false
      OR get_entity_capabilities( entity_name = entity_name
                                  context     = context )-is_rap_bo = abap_false.
      APPEND get_text( cs_text-read_only ) TO result-messages.
      RETURN.
    ENDIF.

    "a static action runs without rows, an instance action needs them
    lv_static = is_static_action( entity_name = entity_name
                                  action      = action
                                  context     = context ).
    lr_rows = rows.
    IF lv_static = abap_true AND lr_rows IS NOT BOUND.
      lr_rows = create_entity_table( entity_name ).
    ENDIF.
    IF lr_rows IS NOT BOUND.
      APPEND get_text( cs_text-no_selection ) TO result-messages.
      RETURN.
    ENDIF.
    ASSIGN lr_rows->* TO <lt_rows>.
    IF <lt_rows> IS INITIAL AND lv_static = abap_false.
      APPEND get_text( cs_text-no_selection ) TO result-messages.
      RETURN.
    ENDIF.

    "an action the record's feature control or authorization disables
    "is refused, whoever asks (since 2026-10, third round)
    DATA(ls_perm) = get_permissions( entity_name = entity_name
                                     context     = context
                                     rows        = COND #( WHEN lv_static = abap_false THEN lr_rows )
                                     is_draft    = is_draft ).
    IF ls_perm-answered = abap_true.
      IF /z2ui5/cl_rap_util=>is_permitted( ops  = ls_perm-global-actions
                                          name = action ) = abap_false.
        APPEND |{ get_text( cs_text-not_allowed ) }: { action }| TO result-messages.
        RETURN.
      ENDIF.
      DATA(lv_refused) = 0.
      IF lv_static = abap_false.
        LOOP AT <lt_rows> ASSIGNING FIELD-SYMBOL(<ls_action_row>).
          DATA(ls_row_perm) = /z2ui5/cl_rap_util=>get_instance_permissions(
            is_permissions = ls_perm
            keys           = get_keys_of_row( entity_name = entity_name
                                              row         = <ls_action_row> ) ).
          IF /z2ui5/cl_rap_util=>is_permitted( ops  = ls_row_perm-actions
                                              name = action ) = abap_false.
            lv_refused = lv_refused + 1.
          ENDIF.
        ENDLOOP.
      ENDIF.
      IF lv_refused > 0.
        APPEND |{ get_text( cs_text-not_allowed ) }: { action } ({ lv_refused })| TO result-messages.
        RETURN.
      ENDIF.
    ENDIF.

    IF mo_ext IS BOUND.
      mo_ext->before_save( EXPORTING entity_name = entity_name
                                     operation   = |ACTION:{ action }|
                                     data        = lr_rows
                           CHANGING  messages    = result-messages
                                     cancel      = lv_cancel ).
      IF lv_cancel = abap_true.
        RETURN.
      ENDIF.
    ENDIF.

    result = /z2ui5/cl_rap_eml=>execute_action( entity_name = entity_name
                                               action      = action
                                               rows        = <lt_rows>
                                               param       = param
                                               context     = context
                                               is_static   = lv_static
                                               isolated    = xsdbool( to_upper( invocation_grouping ) CS `ISOLATED` )
                                               is_draft    = is_draft ).

    IF result-success = abap_true AND mo_ext IS BOUND.
      mo_ext->after_save( entity_name = entity_name
                          operation   = |ACTION:{ action }|
                          data        = lr_rows ).
    ENDIF.

  ENDMETHOD.


  METHOD is_static_action.

    DATA lr_table TYPE REF TO data.
    DATA lt_names TYPE string_table.
    FIELD-SYMBOLS <lt_table> TYPE STANDARD TABLE.

    IF eml_available( ) = abap_false.
      RETURN.
    ENDIF.
    DATA(lv_entity) = to_upper( entity_name ).
    DATA(lv_bdef) = COND string( WHEN context-bdef IS NOT INITIAL THEN to_upper( context-bdef ) ELSE lv_entity ).
    DATA(lv_type) = |\\BDEF={ lv_bdef }\\ENTITY={ lv_entity }\\ACTION={ to_upper( action ) }\\TYPE=IMPORTING|.
    TRY.
        CREATE DATA lr_table TYPE (lv_type).
        ASSIGN lr_table->* TO <lt_table>.
        APPEND INITIAL LINE TO <lt_table> ASSIGNING FIELD-SYMBOL(<ls_line>).
        DATA(lo_line) = CAST cl_abap_structdescr( cl_abap_typedescr=>describe_by_data( <ls_line> ) ).
        LOOP AT lo_line->components INTO DATA(ls_comp).
          APPEND CONV string( ls_comp-name ) TO lt_names.
        ENDLOOP.
        "the groups %KEY, %TKY, %PKY are named includes: ->components lists
        "only their fields, get_components( ) the include by its name
        LOOP AT lo_line->get_components( ) INTO DATA(ls_group) WHERE as_include = abap_true AND name IS NOT INITIAL.
          APPEND ls_group-name TO lt_names.
        ENDLOOP.
        result = /z2ui5/cl_rap_util=>is_static_action_line( lt_names ).
      CATCH cx_root.
        result = abap_false.
    ENDTRY.

  ENDMETHOD.


  METHOD lacks_action_rows.

    FIELD-SYMBOLS <lt_rows> TYPE ANY TABLE.

    "without RAP run_action( ) says why itself
    IF eml_available( ) = abap_false
      OR is_static_action( entity_name = entity_name
                           action      = action
                           context     = context ) = abap_true.
      RETURN.
    ENDIF.
    IF rows IS NOT BOUND.
      result = abap_true.
      RETURN.
    ENDIF.
    ASSIGN rows->* TO <lt_rows>.
    result = xsdbool( <lt_rows> IS INITIAL ).

  ENDMETHOD.


  METHOD is_hidden_by_annotation.

    FIELD-SYMBOLS <lv_value> TYPE any.

    IF value IS INITIAL.
      RETURN.
    ENDIF.
    IF to_upper( value ) = `TRUE`.
      result = abap_true.
      RETURN.
    ENDIF.
    IF row IS NOT SUPPLIED.
      RETURN.
    ENDIF.
    "a path: the field of the record decides
    ASSIGN COMPONENT value OF STRUCTURE row TO <lv_value>.
    IF sy-subrc <> 0.
      RETURN.
    ENDIF.
    DATA(lv_text) = to_upper( condense( |{ <lv_value> }| ) ).
    result = xsdbool( lv_text = `X` OR lv_text = `TRUE` OR lv_text = `1` ).

  ENDMETHOD.


  METHOD get_action_button_type.

    FIELD-SYMBOLS <lv_value> TYPE any.

    DATA(lv_crit) = is_action-criticality.
    IF lv_crit IS INITIAL.
      result = `Default`.
      RETURN.
    ENDIF.
    "a field holds the criticality - only a record can tell
    IF lv_crit CN `0123456789` AND lv_crit <> `POSITIVE` AND lv_crit <> `NEGATIVE`
      AND lv_crit <> `CRITICAL` AND lv_crit <> `NEUTRAL`.
      CLEAR lv_crit.
      IF row IS SUPPLIED.
        ASSIGN COMPONENT is_action-criticality OF STRUCTURE row TO <lv_value>.
        IF sy-subrc = 0.
          lv_crit = |{ <lv_value> }|.
        ENDIF.
      ENDIF.
    ENDIF.
    result = /z2ui5/cl_rap_util=>criticality_button_type( lv_crit ).

  ENDMETHOD.


  METHOD get_action_entries.

    "an action of a group sits in the group's menu, the others alone
    LOOP AT it_actions INTO DATA(ls_action).
      IF ls_action-group_id IS NOT INITIAL
        AND line_exists( it_groups[ id = ls_action-group_id source = ls_action-source ] ).
        CONTINUE.
      ENDIF.
      APPEND VALUE #( position = ls_action-position action = ls_action ) TO result.
    ENDLOOP.
    LOOP AT it_groups INTO DATA(ls_group).
      DATA(ls_entry) = VALUE ty_s_action_entry( position = ls_group-position group = ls_group ).
      LOOP AT it_actions INTO ls_action WHERE group_id = ls_group-id AND source = ls_group-source.
        APPEND ls_action TO ls_entry-items.
      ENDLOOP.
      IF ls_entry-items IS NOT INITIAL.
        APPEND ls_entry TO result.
      ENDIF.
    ENDLOOP.
    SORT result STABLE BY position.

  ENDMETHOD.


  METHOD create_action_parameter.

    DATA lr_table TYPE REF TO data.
    FIELD-SYMBOLS <lt_table> TYPE STANDARD TABLE.

    IF eml_available( ) = abap_false.
      RETURN.
    ENDIF.
    DATA(lv_entity) = to_upper( entity_name ).
    DATA(lv_bdef) = COND string( WHEN context-bdef IS NOT INITIAL THEN to_upper( context-bdef ) ELSE lv_entity ).
    DATA(lv_type) = |\\BDEF={ lv_bdef }\\ENTITY={ lv_entity }\\ACTION={ to_upper( action ) }\\TYPE=IMPORTING|.
    TRY.
        CREATE DATA lr_table TYPE (lv_type).
        ASSIGN lr_table->* TO <lt_table>.
        APPEND INITIAL LINE TO <lt_table> ASSIGNING FIELD-SYMBOL(<ls_line>).
        ASSIGN COMPONENT `%PARAM` OF STRUCTURE <ls_line> TO FIELD-SYMBOL(<ls_param>).
        IF sy-subrc = 0.
          CREATE DATA result LIKE <ls_param>.
        ENDIF.
      CATCH cx_root.
        CLEAR result.
    ENDTRY.

  ENDMETHOD.


  METHOD show_action_result.

    IF is_result-success = abap_true AND is_result-messages IS INITIAL.
      client->message_toast_display( get_text( cs_text-action_done ) ).
    ELSEIF is_result-success = abap_true.
      show_messages( client   = client
                     messages = is_result-messages
                     details  = is_result-details
                     fields   = fields
                     type     = `success` ).
    ELSE.
      show_messages( client   = client
                     messages = is_result-messages
                     details  = is_result-details
                     fields   = fields ).
    ENDIF.

  ENDMETHOD.


  METHOD call_action_dialog.

    DATA(lo_dialog) = NEW /z2ui5/cl_rap_action_dialog( val   = param
                                                      title = title ).
    lo_dialog->set_extension( mo_ext ).
    client->nav_app_call( lo_dialog ).

  ENDMETHOD.


  METHOD call_object_page.

    DATA(lo_op) = NEW /z2ui5/cl_rap_object_page( cds_view_name = entity_name
                                                keys          = keys
                                                context       = context ).
    lo_op->set_extension( mo_ext ).
    client->nav_app_call( lo_op ).

  ENDMETHOD.


  METHOD call_record_page.

    DATA(lo_op) = NEW /z2ui5/cl_rap_object_page( val     = row
                                                context = context ).
    lo_op->set_extension( mo_ext ).
    client->nav_app_call( lo_op ).

  ENDMETHOD.


  METHOD call_row_page.

    DATA(lr_row) = find_row_by_event_keys( data       = data
                                           key_fields = key_fields
                                           client     = client
                                           arg_offset = arg_offset ).
    IF lr_row IS NOT BOUND.
      RETURN.
    ENDIF.
    ASSIGN lr_row->* TO FIELD-SYMBOL(<ls_row>).
    "typed as the entity again - the object page reads its annotations
    "from the type name, which a row with added columns has not
    DATA(lr_entity_row) = to_entity_row( entity_name = entity_name
                                         row         = <ls_row> ).
    ASSIGN lr_entity_row->* TO <ls_row>.
    call_record_page( client  = client
                      row     = <ls_row>
                      context = context ).

  ENDMETHOD.


  METHOD show_messages.

    DATA lt_all TYPE ty_t_message.
    DATA lt_texts TYPE string_table.
    DATA lt_groups TYPE string_table.

    "the messages with their severity, and the texts that are none of them
    "(the floorplan's own, a refusal of the framework) with type
    lt_all = details.
    LOOP AT messages INTO DATA(lv_text).
      IF NOT line_exists( lt_all[ text = lv_text ] ).
        APPEND VALUE #( text = lv_text type = type ) TO lt_all.
      ENDIF.
    ENDLOOP.
    lt_all = /z2ui5/cl_rap_util=>prepare_messages( lt_all ).

    CASE /z2ui5/cl_rap_util=>get_message_display( lt_all ).
      WHEN /z2ui5/cl_rap_util=>cs_message_display-none.
        RETURN.
      WHEN /z2ui5/cl_rap_util=>cs_message_display-toast.
        LOOP AT lt_all INTO DATA(ls_toast).
          APPEND ls_toast-text TO lt_texts.
        ENDLOOP.
        client->message_toast_display( concat_lines_of( table = lt_texts sep = cl_abap_char_utilities=>newline ) ).
      WHEN /z2ui5/cl_rap_util=>cs_message_display-box.
        DATA(ls_single) = lt_all[ 1 ].
        client->message_box_display( text = ls_single-text
                                     type = ls_single-type ).
      WHEN OTHERS.
        mt_message_items = /z2ui5/cl_rap_util=>get_message_items( messages  = lt_all
                                                                  it_fields = fields ).
        LOOP AT mt_message_items INTO DATA(ls_item) WHERE group_name IS NOT INITIAL.
          IF NOT line_exists( lt_groups[ table_line = ls_item-group_name ] ).
            APPEND ls_item-group_name TO lt_groups.
          ENDIF.
        ENDLOOP.
        render_message_view( client  = client
                             grouped = xsdbool( lines( lt_groups ) > 1 ) ).
    ENDCASE.

  ENDMETHOD.


  METHOD render_message_view.

    "the dialog's state: its most severe message
    DATA(lv_dialog_state) = `None`.
    IF line_exists( mt_message_items[ type = `Error` ] ).
      lv_dialog_state = `Error`.
    ELSEIF line_exists( mt_message_items[ type = `Warning` ] ).
      lv_dialog_state = `Warning`.
    ENDIF.

    DATA(lo_popup) = /z2ui5/cl_ui5_view_builder=>factory( ).
    DATA(lo_msg_dialog) = lo_popup->ele( n  = `FragmentDefinition`
                                          ns = `core`
        )->a( n = `xmlns`
              v = `sap.m`
        )->a( n = `xmlns:core`
              v = `sap.ui.core`
        )->ele( `Dialog`
            )->a( n = `title`
                  t = get_text( cs_text-messages )
            )->a( n = `state`
                  v = lv_dialog_state
            )->a( n = `contentWidth`
                  v = `640px`
            )->a( n = `contentHeight`
                  v = `440px`
            )->a( n = `verticalScrolling`
                  b = abap_false
            )->a( n = `resizable`
                  b = abap_true
            )->a( n = `draggable`
                  b = abap_true ).

    lo_msg_dialog->ele( `content`
        )->ele( `MessageView`
            )->a( n = `items`
                  v = client->_bind( mt_message_items )
            )->a( n = `groupItems`
                  b = grouped
            )->ele( `items`
                )->tag( `MessageItem`
                    )->a( n = `type`
                          v = `{TYPE}`
                    )->a( n = `title`
                          v = `{TITLE}`
                    )->a( n = `subtitle`
                          v = `{SUBTITLE}`
                    )->a( n = `description`
                          v = `{DESCRIPTION}`
                    )->a( n = `groupName`
                          v = `{GROUP_NAME}` ).

    "closed in the browser - nothing waits for it on the server
    lo_msg_dialog->ele( `endButton`
        )->tag( `Button`
            )->a( n = `text`
                  t = get_text( cs_text-close )
            )->a( n = `press`
                  v = client->follow_up_action( client->cs_event-popup_close ) ).

    client->popup_display( lo_popup->stringify( ) ).

  ENDMETHOD.


  METHOD get_max_file_size.
    result = cv_file_max_size.
  ENDMETHOD.


  METHOD render_file_field.

    FIELD-SYMBOLS <lv_file_name> TYPE any.

    "the file's name, if the record has a field for it
    DATA(lv_link_text) = get_text( cs_text-download ).
    IF is_field-lob_file_name_field IS NOT INITIAL AND record IS SUPPLIED.
      ASSIGN COMPONENT is_field-lob_file_name_field OF STRUCTURE record TO <lv_file_name>.
      IF sy-subrc = 0 AND <lv_file_name> IS NOT INITIAL.
        lv_link_text = <lv_file_name>.
      ENDIF.
    ENDIF.

    "controls a form takes as they are - a ColumnLayout refuses a box
    "around them, and the upload control, so that opens in a dialog
    IF value IS NOT INITIAL.
      io_container->tag( `Link`
          )->a( n = `text`
                t = lv_link_text
          )->a( n = `press`
                v = client->_event( val = cv_event_download
                                    arg = is_field-name ) ).
    ELSE.
      io_container->tag( `Text`
          )->a( n = `text`
                t = get_text( cs_text-no_file ) ).
    ENDIF.

    IF editable = abap_true AND is_field-is_readonly = abap_false.
      io_container->tag( `Button`
          )->a( n = `icon`
                v = `sap-icon://upload`
          )->a( n = `text`
                t = get_text( cs_text-upload )
          )->a( n = `tooltip`
                t = is_field-tooltip
          )->a( n = `press`
                v = client->_event( val = cv_event_upload_open
                                    arg = is_field-name ) ).
    ENDIF.

  ENDMETHOD.


  METHOD render_upload_popup.

    CLEAR: mv_file_value, mv_file_name.
    DATA(lo_upload_popup) = /z2ui5/cl_ui5_view_builder=>factory( ).
    DATA(lo_upload_dialog) = lo_upload_popup->ele( n  = `FragmentDefinition`
                                                    ns = `core`
        )->a( n = `xmlns`
              v = `sap.m`
        )->a( n = `xmlns:core`
              v = `sap.ui.core`
        )->a( n = `xmlns:z2ui5`
              v = `z2ui5.cc`
        )->ele( `Dialog`
            )->a( n = `title`
                  t = is_field-label
            )->a( n = `contentWidth`
                  v = `450px` ).

    lo_upload_dialog->ele( `content`
        )->ele( `VBox`
            )->a( n = `class`
                  v = `sapUiSmallMargin`
            )->tag( n  = `FileUploader`
                    ns = `z2ui5`
                )->a( n = `value`
                      v = client->_bind( mv_file_value )
                )->a( n = `path`
                      v = client->_bind( mv_file_name )
                )->a( n = `fileType`
                      t = /z2ui5/cl_rap_util=>get_file_extensions( is_field-lob_mime_types )
                )->a( n = `uploadButtonText`
                      t = get_text( cs_text-upload )
                )->a( n = `upload`
                      v = client->_event( val = cv_event_upload
                                          arg = is_field-name ) ).

    lo_upload_dialog->ele( `endButton`
        )->tag( `Button`
            )->a( n = `text`
                  t = get_text( cs_text-cancel )
            )->a( n = `press`
                  v = client->_event( cv_event_upload_cancel ) ).

    client->popup_display( lo_upload_popup->stringify( ) ).

  ENDMETHOD.


  METHOD apply_upload.

    FIELD-SYMBOLS <lv_content> TYPE any.
    FIELD-SYMBOLS <lv_mime> TYPE any.
    FIELD-SYMBOLS <lv_name> TYPE any.

    DATA(lv_field) = to_upper( client->get_event_arg( ) ).
    DATA(lv_uri) = mv_file_value.
    DATA(lv_file_name) = mv_file_name.
    "the browser's copy of the file is not needed any more
    CLEAR: mv_file_value, mv_file_name.

    "only a file field the floorplan shows, and one that is not read-only
    READ TABLE it_fields INTO DATA(ls_field) WITH KEY name = lv_field.
    IF sy-subrc <> 0 OR ls_field-is_large_object = abap_false OR ls_field-is_readonly = abap_true.
      RETURN.
    ENDIF.
    ASSIGN COMPONENT ls_field-name OF STRUCTURE target TO <lv_content>.
    IF sy-subrc <> 0.
      RETURN.
    ENDIF.

    "the browser hands over a path - the name is its last part
    lv_file_name = /z2ui5/cl_rap_util=>file_name_of_path( lv_file_name ).

    DATA(ls_file) = /z2ui5/cl_rap_util=>parse_data_uri( uri       = lv_uri
                                                        file_name = lv_file_name ).
    DATA(lv_max) = get_max_file_size( ).
    CASE /z2ui5/cl_rap_util=>check_file( file     = ls_file
                                        accepted = ls_field-lob_mime_types
                                        max_size = lv_max ).
      WHEN /z2ui5/cl_rap_util=>cs_file_check-empty.
        client->message_box_display( text = get_text( cs_text-file_empty )
                                     type = `error` ).
        RETURN.
      WHEN /z2ui5/cl_rap_util=>cs_file_check-too_large.
        client->message_box_display( text = replace( val  = get_text( cs_text-file_too_large )
                                                     sub  = `&1`
                                                     with = |{ lv_max DIV 1024 }| )
                                     type = `error` ).
        RETURN.
      WHEN /z2ui5/cl_rap_util=>cs_file_check-type.
        client->message_box_display( text = |{ get_text( cs_text-file_type ) }: { ls_file-mime_type }|
                                     type = `error` ).
        RETURN.
    ENDCASE.

    TRY.
        <lv_content> = ls_file-content.
        IF ls_field-lob_mime_field IS NOT INITIAL.
          ASSIGN COMPONENT ls_field-lob_mime_field OF STRUCTURE target TO <lv_mime>.
          IF sy-subrc = 0.
            <lv_mime> = ls_file-mime_type.
          ENDIF.
        ENDIF.
        IF ls_field-lob_file_name_field IS NOT INITIAL.
          ASSIGN COMPONENT ls_field-lob_file_name_field OF STRUCTURE target TO <lv_name>.
          IF sy-subrc = 0.
            <lv_name> = ls_file-file_name.
          ENDIF.
        ENDIF.
        result = abap_true.
      CATCH cx_root INTO DATA(lx_upload).
        client->message_box_display( text = lx_upload->get_text( )
                                     type = `error` ).
    ENDTRY.

  ENDMETHOD.


  METHOD download_file.

    FIELD-SYMBOLS <lv_content> TYPE any.
    FIELD-SYMBOLS <lv_value> TYPE any.
    DATA lv_content TYPE xstring.
    DATA lv_mime TYPE string.
    DATA lv_name TYPE string.

    DATA(lv_field) = to_upper( client->get_event_arg( ) ).
    READ TABLE it_fields INTO DATA(ls_field) WITH KEY name = lv_field.
    IF sy-subrc <> 0 OR ls_field-is_large_object = abap_false.
      RETURN.
    ENDIF.
    ASSIGN COMPONENT ls_field-name OF STRUCTURE source TO <lv_content>.
    IF sy-subrc <> 0 OR <lv_content> IS INITIAL.
      RETURN.
    ENDIF.
    TRY.
        lv_content = <lv_content>.
      CATCH cx_root.
        RETURN.
    ENDTRY.
    IF ls_field-lob_mime_field IS NOT INITIAL.
      ASSIGN COMPONENT ls_field-lob_mime_field OF STRUCTURE source TO <lv_value>.
      IF sy-subrc = 0.
        lv_mime = <lv_value>.
      ENDIF.
    ENDIF.
    IF ls_field-lob_file_name_field IS NOT INITIAL.
      UNASSIGN <lv_value>.
      ASSIGN COMPONENT ls_field-lob_file_name_field OF STRUCTURE source TO <lv_value>.
      IF sy-subrc = 0.
        lv_name = <lv_value>.
      ENDIF.
    ENDIF.
    IF lv_name IS INITIAL.
      lv_name = to_lower( ls_field-name ).
    ENDIF.
    "contentDispositionPreference is read (lob_disposition), the browser
    "downloads the file either way - a data URI opened in a new tab is
    "refused by the browsers
    client->follow_up_action( val   = client->cs_event-download_b64_file
                              t_arg = VALUE #( ( /z2ui5/cl_rap_util=>to_data_uri( content   = lv_content
                                                                                 mime_type = lv_mime ) )
                                               ( lv_name ) ) ).

  ENDMETHOD.


  METHOD is_visual_data_point.
    result = xsdbool( is_field-datapoint_visualization = `RATING` OR is_field-datapoint_visualization = `PROGRESS` ).
  ENDMETHOD.


  METHOD render_data_point_cell.

    DATA(lv_target) = COND string( WHEN is_field-datapoint_target_field IS NOT INITIAL
                                   THEN `${` && is_field-datapoint_target_field && `}`
                                   WHEN is_field-datapoint_target_value IS NOT INITIAL
                                   THEN is_field-datapoint_target_value ).
    CASE is_field-datapoint_visualization.
      WHEN `RATING`.
        io_cells->tag( `RatingIndicator`
            )->a( n = `value`
                  v = |\{{ is_field-name }\}|
            )->a( n = `maxValue`
                  v = COND string( WHEN is_field-datapoint_target_field IS NOT INITIAL
                                   THEN |\{{ is_field-datapoint_target_field }\}|
                                   WHEN is_field-datapoint_target_value IS NOT INITIAL
                                   THEN is_field-datapoint_target_value
                                   ELSE `5` )
            )->a( n = `displayOnly`
                  v = `true`
            )->a( n = `iconSize`
                  v = `1rem` ).
      WHEN `PROGRESS`.
        IF lv_target IS INITIAL.
          lv_target = `100`.
        ENDIF.
        DATA(lo_progress) = io_cells->tag( `ProgressIndicator`
            )->a( n = `percentValue`
                  v = |\{= { lv_target } > 0 ? Math.min( 100, Math.max( 0, $\{{ is_field-name }\} * 100 / { lv_target } ) ) : 0 \}|
            )->a( n = `displayValue`
                  v = |\{{ is_field-name }\}|
            )->a( n = `showValue`
                  v = `true` ).
        IF is_field-datapoint_crit_field IS NOT INITIAL.
          lo_progress->a( n = `state`
                          v = criticality_expression( is_field-datapoint_crit_field ) ).
        ENDIF.
    ENDCASE.

  ENDMETHOD.


  METHOD get_semantic_href.

    DATA(lv_value) = condense( |{ value }| ).
    IF lv_value IS INITIAL.
      RETURN.
    ENDIF.
    CASE is_field-semantics_kind.
      WHEN `EMAIL`.
        result = |mailto:{ lv_value }|.
      WHEN `PHONE`.
        result = |tel:{ replace( val = lv_value sub = ` ` with = `` occ = 0 ) }|.
    ENDCASE.

  ENDMETHOD.


  METHOD has_quick_view.

    READ TABLE is_entity-associations INTO DATA(ls_assoc) WITH KEY name = to_upper( association ).
    IF sy-subrc <> 0 OR ls_assoc-conditions IS INITIAL OR ls_assoc-target IS INITIAL.
      RETURN.
    ENDIF.
    DATA(lv_target) = to_upper( ls_assoc-target ).
    READ TABLE mt_quick_view INTO DATA(ls_known) WITH KEY name = lv_target.
    IF sy-subrc = 0.
      result = xsdbool( ls_known-value = abap_true ).
      RETURN.
    ENDIF.
    DATA(ls_target) = /z2ui5/cl_rap_util=>read_entity( lv_target ).
    LOOP AT ls_target-facets TRANSPORTING NO FIELDS WHERE purpose CS `QUICK_VIEW`.
      result = abap_true.
      EXIT.
    ENDLOOP.
    APPEND VALUE #( name = lv_target value = result ) TO mt_quick_view.

  ENDMETHOD.


  METHOD render_quick_view_link.

    DATA(lt_arg) = VALUE string_table( ( `${$source>/id}` ) ( entity_name ) ( to_upper( association ) ) ).
    APPEND LINES OF key_args TO lt_arg.
    IF is_binding = abap_true.
      io_parent->tag( `Link`
          )->a( n = `text`
                v = text
          )->a( n = `press`
                v = client->_event( val   = cv_event_quick_view
                                    t_arg = lt_arg ) ).
    ELSE.
      io_parent->tag( `Link`
          )->a( n = `text`
                t = text
          )->a( n = `press`
                v = client->_event( val   = cv_event_quick_view
                                    t_arg = lt_arg ) ).
    ENDIF.

  ENDMETHOD.


  METHOD render_quick_view_fields.

    FIELD-SYMBOLS <lv_shown> TYPE any.

    DATA(lv_count) = 0.
    LOOP AT it_fields INTO DATA(ls_field).
      UNASSIGN <lv_shown>.
      ASSIGN COMPONENT ls_field-name OF STRUCTURE row TO <lv_shown>.
      IF <lv_shown> IS NOT ASSIGNED OR ls_field-name = skip_field.
        CONTINUE.
      ENDIF.
      lv_count = lv_count + 1.
      IF lv_count > 12.
        EXIT.
      ENDIF.
      DATA(lo_line) = io_parent->ele( `VBox`
          )->a( n = `class`
                v = `sapUiTinyMarginBottom` ).
      lo_line->tag( `Label`
          )->a( n = `text`
                t = ls_field-label ).
      DATA(lv_href) = get_semantic_href( is_field = ls_field
                                         value    = <lv_shown> ).
      IF lv_href IS NOT INITIAL.
        lo_line->tag( `Link`
            )->a( n = `text`
                  t = get_quick_view_text( is_field = ls_field
                                           row      = row )
            )->a( n = `href`
                  t = lv_href ).
      ELSE.
        lo_line->tag( `Text`
            )->a( n = `text`
                  t = get_quick_view_text( is_field = ls_field
                                           row      = row ) ).
      ENDIF.
    ENDLOOP.

  ENDMETHOD.


  METHOD get_event_keys.

    LOOP AT key_fields INTO DATA(lv_key_field).
      APPEND VALUE #( name  = lv_key_field
                      value = client->get_event_arg( index + sy-tabix - 1 ) ) TO result.
    ENDLOOP.

  ENDMETHOD.


  METHOD get_quick_view_text.

    FIELD-SYMBOLS <lv_value> TYPE any.
    FIELD-SYMBOLS <lv_text> TYPE any.
    DATA lv_date TYPE d.
    DATA lv_time TYPE t.

    ASSIGN COMPONENT is_field-name OF STRUCTURE row TO <lv_value>.
    IF sy-subrc <> 0.
      RETURN.
    ENDIF.
    TRY.
        IF is_field-is_boolean = abap_true.
          result = COND #( WHEN <lv_value> = abap_true THEN get_text( cs_text-yes ) ELSE get_text( cs_text-no ) ).
        ELSEIF is_field-type_kind = `DATS`.
          lv_date = <lv_value>.
          result = COND #( WHEN lv_date IS NOT INITIAL THEN |{ lv_date DATE = USER }| ).
        ELSEIF is_field-type_kind = `TIMS`.
          lv_time = <lv_value>.
          result = |{ lv_time TIME = USER }|.
        ELSE.
          result = condense( |{ <lv_value> }| ).
        ENDIF.
      CATCH cx_root.
        result = |{ <lv_value> }|.
    ENDTRY.

    "its text by @ObjectModel.text.element
    IF is_field-text_element IS INITIAL.
      RETURN.
    ENDIF.
    ASSIGN COMPONENT is_field-text_element OF STRUCTURE row TO <lv_text>.
    IF sy-subrc <> 0 OR <lv_text> IS INITIAL.
      RETURN.
    ENDIF.
    result = SWITCH #( is_field-text_arrangement
      WHEN `TEXT_ONLY`     THEN |{ <lv_text> }|
      WHEN `TEXT_LAST`     THEN |{ result } ({ <lv_text> })|
      WHEN `TEXT_SEPARATE` THEN result
      ELSE |{ <lv_text> } ({ result })| ).

  ENDMETHOD.


  METHOD show_quick_view.

    FIELD-SYMBOLS <lt_targets> TYPE STANDARD TABLE.
    FIELD-SYMBOLS <lv_local> TYPE any.
    DATA lt_values TYPE ty_t_name_value.
    DATA lt_names TYPE string_table.
    DATA lt_fields TYPE /z2ui5/cl_rap_util=>ty_t_field_info.
    DATA lv_shown TYPE abap_bool.

    DATA(lv_by_id) = client->get_event_arg( ).
    DATA(lv_association) = to_upper( client->get_event_arg( 3 ) ).
    READ TABLE is_entity-associations INTO DATA(ls_assoc) WITH KEY name = lv_association.
    IF sy-subrc <> 0 OR ls_assoc-conditions IS INITIAL OR lv_by_id IS INITIAL.
      RETURN.
    ENDIF.

    "the target by the association's ON condition
    DATA(lv_target) = to_upper( ls_assoc-target ).
    DATA(ls_target) = /z2ui5/cl_rap_util=>read_entity( lv_target ).
    LOOP AT ls_assoc-conditions INTO DATA(ls_condition).
      UNASSIGN <lv_local>.
      ASSIGN COMPONENT ls_condition-local OF STRUCTURE row TO <lv_local>.
      IF <lv_local> IS NOT ASSIGNED OR NOT line_exists( ls_target-fields[ name = ls_condition-target ] ).
        RETURN.
      ENDIF.
      APPEND VALUE #( name = ls_condition-target value = |{ <lv_local> }| ) TO lt_values.
      APPEND ls_condition-target TO lt_names.
    ENDLOOP.
    DATA(lr_target_host) = create_host( entity_name = lv_target
                                        values      = lt_values ).
    DATA(lr_targets) = select_rows( entity_name = lv_target
                                    where       = build_key_condition( lt_names )
                                    host        = lr_target_host
                                    max_rows    = 1 ).
    IF lr_targets IS BOUND.
      ASSIGN lr_targets->* TO <lt_targets>.
    ENDIF.
    "no active record: a draft never activated, read by its keys (since
    "2026-12)
    IF ( <lt_targets> IS NOT ASSIGNED OR <lt_targets> IS INITIAL ) AND lr_target_host IS BOUND.
      DATA(lr_target_keys) = create_entity_table( lv_target ).
      IF lr_target_keys IS BOUND.
        FIELD-SYMBOLS <lt_target_keys> TYPE STANDARD TABLE.
        ASSIGN lr_target_keys->* TO <lt_target_keys>.
        APPEND INITIAL LINE TO <lt_target_keys> ASSIGNING FIELD-SYMBOL(<ls_target_key>).
        ASSIGN lr_target_host->* TO FIELD-SYMBOL(<ls_target_host>).
        MOVE-CORRESPONDING <ls_target_host> TO <ls_target_key>.
        lr_targets = read_drafts( entity_name = lv_target
                                  rows        = lr_target_keys ).
        IF lr_targets IS BOUND.
          ASSIGN lr_targets->* TO <lt_targets>.
        ENDIF.
      ENDIF.
    ENDIF.
    IF <lt_targets> IS NOT ASSIGNED.
      RETURN.
    ENDIF.
    READ TABLE <lt_targets> INDEX 1 ASSIGNING FIELD-SYMBOL(<ls_target>).
    IF sy-subrc <> 0.
      RETURN.
    ENDIF.

    DATA(lo_view) = /z2ui5/cl_ui5_view_builder=>factory( ).
    DATA(lo_popover) = lo_view->ele( n  = `FragmentDefinition`
                                      ns = `core`
        )->a( n = `xmlns`
              v = `sap.m`
        )->a( n = `xmlns:core`
              v = `sap.ui.core`
        )->ele( `Popover`
            )->a( n = `title`
                  t = COND #( WHEN ls_target-header_info-type_name IS NOT INITIAL
                              THEN ls_target-header_info-type_name
                              ELSE replace( val = ls_assoc-name sub = `_` with = `` ) )
            )->a( n = `placement`
                  v = `Auto`
            )->a( n = `contentWidth`
                  v = `22rem` ).
    DATA(lo_box) = lo_popover->ele( `VBox`
        )->a( n = `class`
              v = `sapUiSmallMargin` ).

    "the record's title by its header info
    IF ls_target-header_info-title_field IS NOT INITIAL.
      READ TABLE ls_target-fields INTO DATA(ls_title_field) WITH KEY name = to_upper( ls_target-header_info-title_field ).
      IF sy-subrc = 0.
        lo_box->tag( `Title`
            )->a( n = `text`
                  t = get_quick_view_text( is_field = ls_title_field
                                           row      = <ls_target> )
            )->a( n = `class`
                  v = `sapUiSmallMarginBottom` ).
      ENDIF.
    ENDIF.

    "its #QUICK_VIEW facets - else what @Semantics calls contact data, else
    "its line item
    DATA(lv_skip) = to_upper( ls_target-header_info-title_field ).
    LOOP AT ls_target-facets INTO DATA(ls_facet) WHERE purpose CS `QUICK_VIEW`.
      CLEAR lt_fields.
      IF ls_facet-type CS `IDENTIFICATION`.
        LOOP AT ls_target-fields INTO DATA(ls_ident) WHERE is_identification = abap_true AND is_hidden = abap_false.
          APPEND ls_ident TO lt_fields.
        ENDLOOP.
        SORT lt_fields BY identification_pos.
      ELSE.
        lt_fields = /z2ui5/cl_rap_util=>get_field_group_fields( it_fields  = ls_target-fields
                                                               qualifier = ls_facet-target_qualifier ).
      ENDIF.
      IF ls_facet-label IS NOT INITIAL AND lt_fields IS NOT INITIAL.
        lo_box->tag( `Title`
            )->a( n = `text`
                  t = ls_facet-label
            )->a( n = `level`
                  v = `H6` ).
      ENDIF.
      render_quick_view_fields( io_parent   = lo_box
                                it_fields   = lt_fields
                                row         = <ls_target>
                                skip_field  = lv_skip ).
      lv_shown = abap_true.
    ENDLOOP.
    IF lv_shown = abap_false.
      CLEAR lt_fields.
      LOOP AT ls_target-fields INTO DATA(ls_contact) WHERE semantics_kind IS NOT INITIAL AND is_hidden = abap_false.
        APPEND ls_contact TO lt_fields.
      ENDLOOP.
      IF lt_fields IS INITIAL.
        LOOP AT ls_target-fields INTO DATA(ls_line) WHERE line_item_pos > 0 AND is_hidden = abap_false.
          APPEND ls_line TO lt_fields.
        ENDLOOP.
        SORT lt_fields BY line_item_pos.
      ENDIF.
      render_quick_view_fields( io_parent   = lo_box
                                it_fields   = lt_fields
                                row         = <ls_target>
                                skip_field  = lv_skip ).
    ENDIF.

    client->popover_display( xml   = lo_view->stringify( )
                             by_id = lv_by_id ).

  ENDMETHOD.


  METHOD render_chart_cell.

    DATA ls_measure TYPE /z2ui5/cl_rap_util=>ty_s_field_info.
    READ TABLE is_entity-charts INTO DATA(ls_chart) WITH KEY qualifier = is_field-line_item_value_qualifier.
    IF sy-subrc = 0 AND is_sapui5( client ) = abap_true
      AND render_micro_chart( io_parent  = io_cells
                              is_chart   = ls_chart
                              is_entity  = is_entity
                              is_binding = abap_true
                              size       = `S` ) = abap_true.
      RETURN.
    ENDIF.
    IF ls_chart-measures IS NOT INITIAL.
      READ TABLE is_entity-fields INTO ls_measure WITH KEY name = ls_chart-measures[ 1 ].
      IF sy-subrc = 0 AND ( ls_measure-datapoint_target_value IS NOT INITIAL
                            OR ls_measure-datapoint_target_field IS NOT INITIAL
                            OR ls_measure-datapoint_max_value IS NOT INITIAL ).
        ls_measure-datapoint_visualization = `PROGRESS`.
        IF ls_measure-datapoint_target_value IS INITIAL AND ls_measure-datapoint_target_field IS INITIAL.
          ls_measure-datapoint_target_value = ls_measure-datapoint_max_value.
        ENDIF.
        render_data_point_cell( io_cells = io_cells
                                is_field = ls_measure ).
        RETURN.
      ENDIF.
    ENDIF.
    "a chart without a target to measure against: the value
    io_cells->tag( `Text`
        )->a( n = `text`
              v = |\{{ COND #( WHEN ls_measure-name IS NOT INITIAL THEN ls_measure-name ELSE is_field-name ) }\}| ).

  ENDMETHOD.


  METHOD get_connected_binding.

    DATA lt_bindings TYPE string_table.

    LOOP AT it_fields INTO DATA(ls_field).
      READ TABLE ls_field-connected_fields INTO DATA(ls_connected) WITH KEY qualifier = qualifier.
      IF sy-subrc <> 0.
        CONTINUE.
      ENDIF.
      IF ls_connected-template IS NOT INITIAL AND result IS INITIAL.
        result = ls_connected-template.
      ENDIF.
      APPEND |\{{ ls_field-name }\}| TO lt_bindings.
    ENDLOOP.
    IF result IS INITIAL.
      result = concat_lines_of( table = lt_bindings
                                sep   = ` / ` ).
      RETURN.
    ENDIF.
    "each {name} of the template: the field that has it
    LOOP AT it_fields INTO ls_field.
      READ TABLE ls_field-connected_fields INTO ls_connected WITH KEY qualifier = qualifier.
      IF sy-subrc = 0.
        result = replace( val  = result
                          sub  = |\{{ ls_connected-name }\}|
                          with = |\{{ ls_field-name }\}|
                          occ  = 0 ).
      ENDIF.
    ENDLOOP.

  ENDMETHOD.


  METHOD format_timestamp.

    get_stamp_date_time( EXPORTING val       = val
                                   time_zone = time_zone
                         IMPORTING date      = DATA(lv_date)
                                   time      = DATA(lv_time) ).
    IF lv_date IS NOT INITIAL.
      result = |{ lv_date DATE = USER }, { lv_time TIME = USER }|.
    ENDIF.

  ENDMETHOD.


  METHOD get_stamp_date_time.

    DATA lv_stamp TYPE timestampl.
    DATA lv_utc TYPE utclong.
    DATA lv_zone TYPE timezone.

    CLEAR: date, time.
    lv_zone = COND #( WHEN time_zone IS NOT INITIAL THEN time_zone ELSE sy-zonlo ).
    TRY.
        CASE cl_abap_typedescr=>describe_by_data( val )->type_kind.
          WHEN cl_abap_typedescr=>typekind_utclong.
            lv_utc = val.
            IF lv_utc IS INITIAL.
              RETURN.
            ENDIF.
            CONVERT UTCLONG lv_utc TIME ZONE lv_zone INTO DATE date TIME time.
          WHEN cl_abap_typedescr=>typekind_packed.
            lv_stamp = val.
            IF lv_stamp IS INITIAL.
              RETURN.
            ENDIF.
            CONVERT TIME STAMP lv_stamp TIME ZONE lv_zone INTO DATE date TIME time.
        ENDCASE.
      CATCH cx_root.
        CLEAR: date, time.
    ENDTRY.

  ENDMETHOD.


  METHOD get_stamp_zone.

    FIELD-SYMBOLS <lv_zone> TYPE any.

    IF is_field-time_zone_ref IS NOT INITIAL AND record IS SUPPLIED.
      UNASSIGN <lv_zone>.
      ASSIGN COMPONENT is_field-time_zone_ref OF STRUCTURE record TO <lv_zone>.
      IF <lv_zone> IS ASSIGNED AND <lv_zone> IS NOT INITIAL.
        result = condense( |{ <lv_zone> }| ).
        RETURN.
      ENDIF.
    ENDIF.
    result = condense( CONV string( sy-zonlo ) ).

  ENDMETHOD.


  METHOD apply_stamp_input.

    FIELD-SYMBOLS <lv_target> TYPE any.

    DATA lv_date TYPE d.
    DATA lv_time TYPE t.
    DATA lv_zone TYPE timezone.
    DATA lv_stamp TYPE timestampl.
    DATA lv_utc TYPE utclong.

    LOOP AT mt_stamp_input ASSIGNING FIELD-SYMBOL(<ls_stamp_input>).
      IF <ls_stamp_input>-value = <ls_stamp_input>-shown.
        CONTINUE.
      ENDIF.
      UNASSIGN <lv_target>.
      ASSIGN COMPONENT <ls_stamp_input>-name OF STRUCTURE target TO <lv_target>.
      IF <lv_target> IS NOT ASSIGNED.
        CONTINUE.
      ENDIF.
      <ls_stamp_input>-shown = <ls_stamp_input>-value.
      IF <ls_stamp_input>-value IS INITIAL.
        CLEAR <lv_target>.
        CONTINUE.
      ENDIF.
      IF strlen( <ls_stamp_input>-value ) < 14 OR <ls_stamp_input>-value(14) CN `0123456789`.
        CONTINUE.
      ENDIF.
      lv_date = <ls_stamp_input>-value(8).
      lv_time = <ls_stamp_input>-value+8(6).
      lv_zone = <ls_stamp_input>-zone.
      TRY.
          IF cl_abap_typedescr=>describe_by_data( <lv_target> )->type_kind = cl_abap_typedescr=>typekind_utclong.
            CONVERT DATE lv_date TIME lv_time TIME ZONE lv_zone INTO UTCLONG lv_utc.
            <lv_target> = lv_utc.
          ELSE.
            CONVERT DATE lv_date TIME lv_time INTO TIME STAMP lv_stamp TIME ZONE lv_zone.
            <lv_target> = lv_stamp.
          ENDIF.
        CATCH cx_root ##NO_HANDLER.
      ENDTRY.
    ENDLOOP.

  ENDMETHOD.


  METHOD is_sapui5.

    IF client IS BOUND.
      result = xsdbool( client->get( )-s_ui5-gav CS `com.sap.ui5` ).
    ENDIF.

  ENDMETHOD.


  METHOD render_micro_chart.

    FIELD-SYMBOLS <ls_record> TYPE any.
    FIELD-SYMBOLS <lt_rows> TYPE STANDARD TABLE.
    FIELD-SYMBOLS <ls_row> TYPE any.

    DATA ls_measure TYPE /z2ui5/cl_rap_util=>ty_s_field_info.
    DATA ls_line_measure TYPE /z2ui5/cl_rap_util=>ty_s_field_info.
    DATA lv_dummy TYPE string.
    DATA lv_target TYPE string.
    DATA lv_threshold TYPE string.
    DATA lv_first_dim TYPE string.
    DATA lv_last_dim TYPE string.
    DATA lv_first_value TYPE string.
    DATA lv_last_value TYPE string.
    DATA lv_index TYPE i.
    DATA lo_chart TYPE REF TO /z2ui5/cl_ui5_view_builder.
    DATA lo_list TYPE REF TO /z2ui5/cl_ui5_view_builder.

    IF is_chart-measures IS INITIAL.
      RETURN.
    ENDIF.
    READ TABLE is_entity-fields INTO ls_measure WITH KEY name = is_chart-measures[ 1 ].
    IF sy-subrc <> 0.
      RETURN.
    ENDIF.
    DATA(lv_dimension) = COND string( WHEN is_chart-dimensions IS NOT INITIAL THEN is_chart-dimensions[ 1 ] ).
    DATA(lv_type) = to_upper( replace( val = is_chart-chart_type sub = `#` with = `` ) ).

    CASE lv_type.
      WHEN `BULLET` OR `DONUT` OR `PIE`.
        "one record: the record, or the row a table cell binds to
        IF is_binding = abap_true.
          ASSIGN lv_dummy TO <ls_record>.
        ELSEIF record IS BOUND.
          ASSIGN record->* TO <ls_record>.
        ELSE.
          RETURN.
        ENDIF.
        DATA(lv_value) = get_chart_number( field      = ls_measure-name
                                           row        = <ls_record>
                                           is_binding = is_binding ).
        IF lv_value IS INITIAL.
          RETURN.
        ENDIF.
        lv_target = COND #( WHEN ls_measure-datapoint_target_field IS NOT INITIAL
                            THEN get_chart_number( field      = ls_measure-datapoint_target_field
                                                   row        = <ls_record>
                                                   is_binding = is_binding )
                            ELSE ls_measure-datapoint_target_value ).
        DATA(lv_color) = get_chart_color( is_field   = ls_measure
                                          row        = <ls_record>
                                          is_binding = is_binding ).
      WHEN `AREA` OR `LINE` OR `COLUMN` OR `BAR` OR `BAR_STACKED`.
        "rows - of an association, never of a table cell
        IF is_binding = abap_true OR rows IS NOT BOUND.
          RETURN.
        ENDIF.
        ASSIGN rows->* TO <lt_rows>.
        IF <lt_rows> IS INITIAL.
          RETURN.
        ENDIF.
        LOOP AT <lt_rows> ASSIGNING <ls_row>.
          lv_index = sy-tabix.
          DATA(lv_row_dim) = get_chart_dimension( dimension = lv_dimension
                                                  row       = <ls_row>
                                                  index     = lv_index ).
          DATA(lv_row_value) = get_chart_number( field = ls_measure-name
                                                 row   = <ls_row> ).
          IF lv_index = 1.
            lv_first_dim = lv_row_dim.
            lv_first_value = lv_row_value.
          ENDIF.
          lv_last_dim = lv_row_dim.
          lv_last_value = lv_row_value.
        ENDLOOP.
      WHEN OTHERS.
        RETURN.
    ENDCASE.

    CASE lv_type.
      WHEN `BULLET`.
        lo_chart = io_parent->ele( n  = `BulletMicroChart`
                                   ns = `mc`
            )->a( n = `xmlns:mc`
                  v = `sap.suite.ui.microchart`
            )->a( n = `size`
                  v = SWITCH string( size WHEN `XS` THEN `XS` WHEN `S` THEN `S` WHEN `L` THEN `L` ELSE `M` ) ).
        IF lv_target IS NOT INITIAL.
          lo_chart->a( n = `targetValue`
                       v = lv_target ).
        ENDIF.
        IF ls_measure-datapoint_forecast_field IS NOT INITIAL.
          lo_chart->a( n = `forecastValue`
                       v = get_chart_number( field      = ls_measure-datapoint_forecast_field
                                             row        = <ls_record>
                                             is_binding = is_binding ) ).
        ENDIF.
        IF ls_measure-datapoint_min_value IS NOT INITIAL.
          lo_chart->a( n = `minValue`
                       t = ls_measure-datapoint_min_value ).
        ENDIF.
        IF ls_measure-datapoint_max_value IS NOT INITIAL.
          lo_chart->a( n = `maxValue`
                       t = ls_measure-datapoint_max_value ).
        ENDIF.
        lo_chart->ele( n  = `actual`
                       ns = `mc`
            )->tag( n  = `BulletMicroChartData`
                    ns = `mc`
                )->a( n = `value`
                      v = lv_value
                )->a( n = `color`
                      v = lv_color ).
        "the thresholds of the criticality calculation: deviation Error,
        "tolerance Critical
        IF ls_measure-crit_calc-improvement_direction IS NOT INITIAL.
          lo_list = lo_chart->ele( n  = `thresholds`
                                   ns = `mc` ).
          DO 4 TIMES.
            DATA(lv_threshold_field) = SWITCH string( sy-index
                                                      WHEN 1 THEN ls_measure-crit_calc-deviation_low_field
                                                      WHEN 2 THEN ls_measure-crit_calc-tolerance_low_field
                                                      WHEN 3 THEN ls_measure-crit_calc-tolerance_high_field
                                                      ELSE ls_measure-crit_calc-deviation_high_field ).
            lv_threshold = SWITCH #( sy-index
                                     WHEN 1 THEN ls_measure-crit_calc-deviation_low
                                     WHEN 2 THEN ls_measure-crit_calc-tolerance_low
                                     WHEN 3 THEN ls_measure-crit_calc-tolerance_high
                                     ELSE ls_measure-crit_calc-deviation_high ).
            IF lv_threshold_field IS NOT INITIAL.
              lv_threshold = get_chart_number( field      = lv_threshold_field
                                               row        = <ls_record>
                                               is_binding = is_binding ).
            ENDIF.
            IF lv_threshold IS INITIAL.
              CONTINUE.
            ENDIF.
            lo_list->tag( n  = `BulletMicroChartData`
                          ns = `mc`
                )->a( n = `value`
                      v = lv_threshold
                )->a( n = `color`
                      v = COND string( WHEN sy-index = 1 OR sy-index = 4 THEN `Error` ELSE `Critical` ) ).
          ENDDO.
        ENDIF.

      WHEN `DONUT`.
        lo_chart = io_parent->ele( n  = `RadialMicroChart`
                                   ns = `mc`
            )->a( n = `xmlns:mc`
                  v = `sap.suite.ui.microchart`
            )->a( n = `size`
                  v = SWITCH string( size WHEN `XS` THEN `XS` WHEN `S` THEN `S` WHEN `L` THEN `L` ELSE `M` )
            )->a( n = `valueColor`
                  v = lv_color ).
        IF lv_target IS NOT INITIAL.
          lo_chart->a( n = `fraction`
                       v = lv_value
              )->a( n = `total`
                    v = lv_target ).
        ELSE.
          lo_chart->a( n = `percentage`
                       v = lv_value ).
        ENDIF.

      WHEN `PIE`.
        lo_chart = io_parent->ele( n  = `HarveyBallMicroChart`
                                   ns = `mc`
            )->a( n = `xmlns:mc`
                  v = `sap.suite.ui.microchart`
            )->a( n = `size`
                  v = SWITCH string( size WHEN `XS` THEN `XS` WHEN `S` THEN `S` WHEN `L` THEN `L` ELSE `M` )
            )->a( n = `total`
                  v = COND string( WHEN ls_measure-datapoint_max_value IS NOT INITIAL
                                   THEN ls_measure-datapoint_max_value
                                   WHEN lv_target IS NOT INITIAL THEN lv_target
                                   ELSE `100` ) ).
        lo_chart->ele( n  = `items`
                       ns = `mc`
            )->tag( n  = `HarveyBallMicroChartItem`
                    ns = `mc`
                )->a( n = `fraction`
                      v = lv_value
                )->a( n = `color`
                      v = lv_color ).

      WHEN `AREA`.
        "the measure, its target and the thresholds of its criticality
        "calculation, each a series of points
        lo_chart = io_parent->ele( n  = `AreaMicroChart`
                                   ns = `mc`
            )->a( n = `xmlns:mc`
                  v = `sap.suite.ui.microchart`
            )->a( n = `size`
                  v = SWITCH string( size WHEN `XS` THEN `XS` WHEN `S` THEN `S` WHEN `L` THEN `L` ELSE `M` ) ).
        render_area_item( io_parent = lo_chart->ele( n  = `chart`
                                                     ns = `mc` )
                          field     = ls_measure-name
                          color     = `Neutral`
                          rows      = rows ).
        IF ls_measure-datapoint_target_field IS NOT INITIAL AND ls_measure-datapoint_target_field <> ls_measure-name.
          render_area_item( io_parent = lo_chart->ele( n  = `target`
                                                       ns = `mc` )
                            field     = ls_measure-datapoint_target_field
                            color     = `Neutral`
                            rows      = rows ).
        ENDIF.
        IF ls_measure-crit_calc-deviation_low_field IS NOT INITIAL.
          render_area_item( io_parent = lo_chart->ele( n  = `minThreshold`
                                                       ns = `mc` )
                            field     = ls_measure-crit_calc-deviation_low_field
                            color     = `Error`
                            rows      = rows ).
        ENDIF.
        IF ls_measure-crit_calc-deviation_high_field IS NOT INITIAL.
          render_area_item( io_parent = lo_chart->ele( n  = `maxThreshold`
                                                       ns = `mc` )
                            field     = ls_measure-crit_calc-deviation_high_field
                            color     = `Error`
                            rows      = rows ).
        ENDIF.
        IF ls_measure-crit_calc-tolerance_low_field IS NOT INITIAL.
          render_area_item( io_parent = lo_chart->ele( n  = `innerMinThreshold`
                                                       ns = `mc` )
                            field     = ls_measure-crit_calc-tolerance_low_field
                            color     = `Good`
                            rows      = rows ).
        ENDIF.
        IF ls_measure-crit_calc-tolerance_high_field IS NOT INITIAL.
          render_area_item( io_parent = lo_chart->ele( n  = `innerMaxThreshold`
                                                       ns = `mc` )
                            field     = ls_measure-crit_calc-tolerance_high_field
                            color     = `Good`
                            rows      = rows ).
        ENDIF.
        lo_chart->ele( n  = `firstXLabel`
                       ns = `mc`
            )->tag( n  = `AreaMicroChartLabel`
                    ns = `mc`
                )->a( n = `label`
                      t = lv_first_dim ).
        lo_chart->ele( n  = `lastXLabel`
                       ns = `mc`
            )->tag( n  = `AreaMicroChartLabel`
                    ns = `mc`
                )->a( n = `label`
                      t = lv_last_dim ).
        lo_chart->ele( n  = `firstYLabel`
                       ns = `mc`
            )->tag( n  = `AreaMicroChartLabel`
                    ns = `mc`
                )->a( n = `label`
                      t = lv_first_value ).
        lo_chart->ele( n  = `lastYLabel`
                       ns = `mc`
            )->tag( n  = `AreaMicroChartLabel`
                    ns = `mc`
                )->a( n = `label`
                      t = lv_last_value ).

      WHEN `LINE`.
        "a line per measure, its points colored by their criticality
        lo_chart = io_parent->ele( n  = `LineMicroChart`
                                   ns = `mc`
            )->a( n = `xmlns:mc`
                  v = `sap.suite.ui.microchart`
            )->a( n = `size`
                  v = SWITCH string( size WHEN `XS` THEN `XS` WHEN `S` THEN `S` WHEN `L` THEN `L` ELSE `M` )
            )->a( n = `leftTopLabel`
                  t = lv_first_value
            )->a( n = `rightTopLabel`
                  t = lv_last_value
            )->a( n = `leftBottomLabel`
                  t = lv_first_dim
            )->a( n = `rightBottomLabel`
                  t = lv_last_dim ).
        lo_list = lo_chart->ele( n  = `lines`
                                 ns = `mc` ).
        LOOP AT is_chart-measures INTO DATA(lv_line_name).
          READ TABLE is_entity-fields INTO ls_line_measure WITH KEY name = lv_line_name.
          IF sy-subrc <> 0.
            CONTINUE.
          ENDIF.
          DATA(lo_points) = lo_list->ele( n  = `LineMicroChartLine`
                                          ns = `mc`
              )->a( n = `type`
                    v = COND string( WHEN sy-tabix = 1 THEN `Solid` ELSE `Dashed` )
              )->ele( n  = `points`
                      ns = `mc` ).
          LOOP AT <lt_rows> ASSIGNING <ls_row>.
            lv_index = sy-tabix.
            DATA(lv_point) = get_chart_number( field = ls_line_measure-name
                                               row   = <ls_row> ).
            IF lv_point IS INITIAL.
              CONTINUE.
            ENDIF.
            lo_points->tag( n  = `LineMicroChartEmphasizedPoint`
                            ns = `mc`
                )->a( n = `x`
                      t = |{ lv_index - 1 }|
                )->a( n = `y`
                      v = lv_point
                )->a( n = `color`
                      v = get_chart_color( is_field = ls_line_measure
                                           row      = <ls_row> )
                )->a( n = `show`
                      v = `true` ).
          ENDLOOP.
        ENDLOOP.

      WHEN `COLUMN`.
        lo_chart = io_parent->ele( n  = `ColumnMicroChart`
                                   ns = `mc`
            )->a( n = `xmlns:mc`
                  v = `sap.suite.ui.microchart`
            )->a( n = `size`
                  v = SWITCH string( size WHEN `XS` THEN `XS` WHEN `S` THEN `S` WHEN `L` THEN `L` ELSE `M` ) ).
        lo_list = lo_chart->ele( n  = `columns`
                                 ns = `mc` ).
        LOOP AT <lt_rows> ASSIGNING <ls_row>.
          lv_index = sy-tabix.
          lo_list->tag( n  = `ColumnMicroChartData`
                        ns = `mc`
              )->a( n = `value`
                    v = get_chart_number( field = ls_measure-name
                                          row   = <ls_row> )
              )->a( n = `label`
                    t = get_chart_dimension( dimension = lv_dimension
                                             row       = <ls_row>
                                             index     = lv_index )
              )->a( n = `color`
                    v = get_chart_color( is_field = ls_measure
                                         row      = <ls_row> ) ).
        ENDLOOP.
        lo_chart->ele( n  = `leftBottomLabel`
                       ns = `mc`
            )->tag( n  = `ColumnMicroChartLabel`
                    ns = `mc`
                )->a( n = `label`
                      t = lv_first_dim ).
        lo_chart->ele( n  = `rightBottomLabel`
                       ns = `mc`
            )->tag( n  = `ColumnMicroChartLabel`
                    ns = `mc`
                )->a( n = `label`
                      t = lv_last_dim ).

      WHEN `BAR_STACKED`.
        lo_list = io_parent->ele( n  = `StackedBarMicroChart`
                                  ns = `mc`
            )->a( n = `xmlns:mc`
                  v = `sap.suite.ui.microchart`
            )->a( n = `size`
                  v = SWITCH string( size WHEN `XS` THEN `XS` WHEN `S` THEN `S` WHEN `L` THEN `L` ELSE `M` )
            )->ele( n  = `bars`
                    ns = `mc` ).
        LOOP AT <lt_rows> ASSIGNING <ls_row>.
          lo_list->tag( n  = `StackedBarMicroChartBar`
                        ns = `mc`
              )->a( n = `value`
                    v = get_chart_number( field = ls_measure-name
                                          row   = <ls_row> )
              )->a( n = `valueColor`
                    v = get_chart_color( is_field = ls_measure
                                         row      = <ls_row> ) ).
        ENDLOOP.

      WHEN `BAR`.
        lo_list = io_parent->ele( n  = `ComparisonMicroChart`
                                  ns = `mc`
            )->a( n = `xmlns:mc`
                  v = `sap.suite.ui.microchart`
            )->a( n = `size`
                  v = SWITCH string( size WHEN `XS` THEN `XS` WHEN `S` THEN `S` WHEN `L` THEN `L` ELSE `M` )
            )->ele( n  = `data`
                    ns = `mc` ).
        LOOP AT <lt_rows> ASSIGNING <ls_row>.
          lv_index = sy-tabix.
          lo_list->tag( n  = `ComparisonMicroChartData`
                        ns = `mc`
              )->a( n = `title`
                    t = get_chart_dimension( dimension = lv_dimension
                                             row       = <ls_row>
                                             index     = lv_index )
              )->a( n = `value`
                    v = get_chart_number( field = ls_measure-name
                                          row   = <ls_row> )
              )->a( n = `color`
                    v = get_chart_color( is_field = ls_measure
                                         row      = <ls_row> ) ).
        ENDLOOP.
    ENDCASE.
    result = abap_true.

  ENDMETHOD.


  METHOD get_chart_number.

    FIELD-SYMBOLS <lv_value> TYPE any.

    DATA lv_number TYPE decfloat34.

    IF field IS INITIAL.
      RETURN.
    ENDIF.
    IF is_binding = abap_true.
      result = `{= Number(${` && field && `}) }`.
      RETURN.
    ENDIF.
    UNASSIGN <lv_value>.
    ASSIGN COMPONENT field OF STRUCTURE row TO <lv_value>.
    IF <lv_value> IS NOT ASSIGNED.
      RETURN.
    ENDIF.
    TRY.
        lv_number = <lv_value>.
      CATCH cx_sy_conversion_error.
        RETURN.
    ENDTRY.
    result = |{ lv_number }|.

  ENDMETHOD.


  METHOD get_chart_color.

    FIELD-SYMBOLS <lv_crit> TYPE any.

    DATA lv_level TYPE i.
    DATA lv_value TYPE decfloat34.

    IF is_field-datapoint_crit_field IS NOT INITIAL.
      IF is_binding = abap_true.
        result = /z2ui5/cl_rap_util=>criticality_binding( criticality = is_field-datapoint_crit_field
                                                         kind        = `COLOR` ).
        RETURN.
      ENDIF.
      UNASSIGN <lv_crit>.
      ASSIGN COMPONENT is_field-datapoint_crit_field OF STRUCTURE row TO <lv_crit>.
      IF <lv_crit> IS ASSIGNED.
        TRY.
            lv_level = <lv_crit>.
          CATCH cx_sy_conversion_error.
            CLEAR lv_level.
        ENDTRY.
      ENDIF.
    ELSEIF is_field-crit_calc-improvement_direction IS NOT INITIAL AND is_binding = abap_false.
      DATA(lv_number) = get_chart_number( field = is_field-name
                                          row   = row ).
      IF lv_number IS NOT INITIAL.
        lv_value = lv_number.
        lv_level = /z2ui5/cl_rap_util=>criticality_by_calculation(
                       value   = lv_value
                       is_calc = /z2ui5/cl_rap_util=>resolve_crit_calc( is_calc = is_field-crit_calc
                                                                      row     = row ) ).
      ENDIF.
    ENDIF.
    result = /z2ui5/cl_rap_util=>criticality_binding( criticality = |{ lv_level }|
                                                     kind        = `COLOR` ).

  ENDMETHOD.


  METHOD render_area_item.

    FIELD-SYMBOLS <lt_rows> TYPE STANDARD TABLE.
    FIELD-SYMBOLS <ls_row> TYPE any.

    DATA(lo_points) = io_parent->ele( n  = `AreaMicroChartItem`
                                      ns = `mc`
        )->a( n = `color`
              v = SWITCH string( color WHEN `Error` THEN `Error` WHEN `Good` THEN `Good`
                                       WHEN `Critical` THEN `Critical` ELSE `Neutral` )
        )->ele( n  = `points`
                ns = `mc` ).
    ASSIGN rows->* TO <lt_rows>.
    LOOP AT <lt_rows> ASSIGNING <ls_row>.
      DATA(lv_index) = sy-tabix.
      DATA(lv_y) = get_chart_number( field = field
                                     row   = <ls_row> ).
      IF lv_y IS INITIAL.
        CONTINUE.
      ENDIF.
      lo_points->tag( n  = `AreaMicroChartPoint`
                      ns = `mc`
          )->a( n = `x`
                t = |{ lv_index - 1 }|
          )->a( n = `y`
                v = lv_y ).
    ENDLOOP.

  ENDMETHOD.


  METHOD get_chart_dimension.

    FIELD-SYMBOLS <lv_dim> TYPE any.

    result = |{ index }|.
    IF dimension IS INITIAL.
      RETURN.
    ENDIF.
    UNASSIGN <lv_dim>.
    ASSIGN COMPONENT dimension OF STRUCTURE row TO <lv_dim>.
    IF <lv_dim> IS ASSIGNED.
      result = condense( |{ <lv_dim> }| ).
    ENDIF.

  ENDMETHOD.


  METHOD render_data_point_value.

    FIELD-SYMBOLS <lv_target> TYPE any.

    DATA lv_value TYPE decfloat34.
    DATA lv_max TYPE decfloat34.
    TRY.
        lv_value = value.
        lv_max = COND #( WHEN is_field-datapoint_target_value IS NOT INITIAL
                         THEN is_field-datapoint_target_value
                         WHEN is_field-datapoint_max_value IS NOT INITIAL
                         THEN is_field-datapoint_max_value
                         WHEN is_field-datapoint_visualization = `RATING` THEN 5
                         ELSE 100 ).
        IF is_field-datapoint_target_field IS NOT INITIAL AND row IS SUPPLIED.
          ASSIGN COMPONENT is_field-datapoint_target_field OF STRUCTURE row TO <lv_target>.
          IF sy-subrc = 0.
            lv_max = <lv_target>.
          ENDIF.
        ENDIF.
      CATCH cx_sy_conversion_error.
        RETURN.
    ENDTRY.

    CASE is_field-datapoint_visualization.
      WHEN `RATING`.
        io_parent->tag( `RatingIndicator`
            )->a( n = `value`
                  v = |{ lv_value }|
            )->a( n = `maxValue`
                  v = |{ round( val = lv_max dec = 0 ) }|
            )->a( n = `displayOnly`
                  v = `true` ).
      WHEN `PROGRESS`.
        DATA(lv_percent) = COND decfloat34( WHEN lv_max > 0 THEN lv_value * 100 / lv_max ).
        IF lv_percent > 100.
          lv_percent = 100.
        ELSEIF lv_percent < 0.
          lv_percent = 0.
        ENDIF.
        io_parent->tag( `ProgressIndicator`
            )->a( n = `percentValue`
                  v = |{ round( val = lv_percent dec = 0 ) }|
            )->a( n = `displayValue`
                  v = |{ lv_value } / { lv_max }|
            )->a( n = `showValue`
                  v = `true`
            )->a( n = `state`
                  v = SWITCH string( state
                                     WHEN `Success` THEN `Success`
                                     WHEN `Warning` THEN `Warning`
                                     WHEN `Error` THEN `Error`
                                     WHEN `Information` THEN `Information`
                                     ELSE `None` ) ).
    ENDCASE.

  ENDMETHOD.


  METHOD render_file_cell.

    DATA(lt_file_arg) = VALUE string_table( ( is_field-name ) ( entity_name ) ).
    LOOP AT key_fields INTO DATA(lv_file_key).
      APPEND `${` && lv_file_key && `}` TO lt_file_arg.
    ENDLOOP.
    "the file's name where the row has it - else the text Download
    DATA(lv_file_text) = COND string( WHEN is_field-lob_file_name_field IS NOT INITIAL
                                      THEN |\{{ is_field-lob_file_name_field }\}|
                                      ELSE get_text( cs_text-download ) ).
    io_cells->tag( `Link`
        )->a( n = `text`
              v = lv_file_text
        )->a( n = `press`
              v = client->_event( val   = cv_event_row_download
                                  t_arg = lt_file_arg ) ).

  ENDMETHOD.


  METHOD download_row_file.

    FIELD-SYMBOLS <lt_file_rows> TYPE STANDARD TABLE.
    DATA lt_file_keys TYPE ty_t_name_value.

    LOOP AT key_fields INTO DATA(lv_key_field).
      APPEND VALUE #( name  = lv_key_field
                      value = client->get_event_arg( sy-tabix + 2 ) ) TO lt_file_keys.
    ENDLOOP.
    IF lt_file_keys IS INITIAL.
      RETURN.
    ENDIF.
    DATA(lr_file_rows) = select_by_keys( entity_name = entity_name
                                         keys        = lt_file_keys ).
    IF lr_file_rows IS BOUND.
      ASSIGN lr_file_rows->* TO <lt_file_rows>.
    ENDIF.
    "a row only the draft has: its draft
    IF lr_file_rows IS NOT BOUND OR <lt_file_rows> IS INITIAL.
      DATA(lr_file_host) = create_host( entity_name = entity_name
                                        values      = lt_file_keys ).
      DATA(lr_file_hosts) = create_entity_table( entity_name ).
      IF lr_file_host IS NOT BOUND OR lr_file_hosts IS NOT BOUND.
        RETURN.
      ENDIF.
      ASSIGN lr_file_hosts->* TO <lt_file_rows>.
      APPEND INITIAL LINE TO <lt_file_rows> ASSIGNING FIELD-SYMBOL(<ls_file_host>).
      ASSIGN lr_file_host->* TO FIELD-SYMBOL(<ls_file_key_row>).
      MOVE-CORRESPONDING <ls_file_key_row> TO <ls_file_host>.
      lr_file_rows = read_drafts( entity_name = entity_name
                                  rows        = lr_file_hosts ).
      IF lr_file_rows IS NOT BOUND.
        RETURN.
      ENDIF.
      ASSIGN lr_file_rows->* TO <lt_file_rows>.
    ENDIF.
    READ TABLE <lt_file_rows> INDEX 1 ASSIGNING FIELD-SYMBOL(<ls_file_row>).
    IF sy-subrc = 0.
      download_file( client    = client
                     it_fields = it_fields
                     source    = <ls_file_row> ).
    ENDIF.

  ENDMETHOD.


  METHOD get_default_function_name.
    result = |GetDefaultsFor{ action }|.
  ENDMETHOD.


  METHOD apply_action_defaults.

    FIELD-SYMBOLS <lv_default> TYPE any.
    FIELD-SYMBOLS <lv_target> TYPE any.

    IF eml_available( ) = abap_false
      OR get_capabilities( entity_name = entity_name
                           context     = context )-is_rap_bo = abap_false.
      RETURN.
    ENDIF.
    DATA(lr_defaults) = /z2ui5/cl_rap_eml=>read_action_defaults(
                          entity_name = entity_name
                          function    = get_default_function_name( action )
                          rows        = rows
                          context     = context
                          is_static   = is_static_action( entity_name = entity_name
                                                          action      = action
                                                          context     = context )
                          is_draft    = is_draft ).
    IF lr_defaults IS NOT BOUND.
      RETURN.
    ENDIF.
    ASSIGN lr_defaults->* TO FIELD-SYMBOL(<ls_defaults>).
    DATA(lo_struct) = CAST cl_abap_structdescr( cl_abap_typedescr=>describe_by_data( <ls_defaults> ) ).
    LOOP AT lo_struct->components INTO DATA(ls_comp).
      ASSIGN COMPONENT ls_comp-name OF STRUCTURE <ls_defaults> TO <lv_default>.
      IF sy-subrc <> 0 OR <lv_default> IS INITIAL.
        CONTINUE.
      ENDIF.
      ASSIGN COMPONENT ls_comp-name OF STRUCTURE param TO <lv_target>.
      IF sy-subrc = 0 AND <lv_target> IS INITIAL.
        TRY.
            <lv_target> = <lv_default>.
          CATCH cx_root ##NO_HANDLER.
        ENDTRY.
      ENDIF.
    ENDLOOP.

  ENDMETHOD.


  METHOD get_iana_time_zone.

    DATA lv_iana TYPE string.

    IF sap_time_zone IS INITIAL.
      RETURN.
    ENDIF.
    "named in the dynamic WHERE only
    DATA(lv_sap_zone) = CONV string( sap_time_zone ) ##NEEDED.
    DATA(lv_zone_field) = `TIMEZONEIANACODE`.
    DATA(lv_zone_view) = `I_TIMEZONEIANACODEMAP`.
    DATA(lv_zone_where) = `TIMEZONEID = @LV_SAP_ZONE`.
    TRY.
        SELECT SINGLE (lv_zone_field) FROM (lv_zone_view)
          WHERE (lv_zone_where)
          INTO @lv_iana.
        IF sy-subrc = 0.
          result = condense( lv_iana ).
        ENDIF.
      CATCH cx_root.
        CLEAR result.
    ENDTRY.

  ENDMETHOD.


  METHOD format_in_time_zone.

    DATA lv_zone TYPE timezone.

    IF time_zone IS INITIAL OR val IS INITIAL.
      RETURN.
    ENDIF.
    lv_zone = time_zone.
    "a packed time stamp or a UTCLONG (since 2026-12)
    get_stamp_date_time( EXPORTING val       = val
                                   time_zone = lv_zone
                         IMPORTING date      = DATA(lv_date)
                                   time      = DATA(lv_time) ).
    IF lv_date IS INITIAL.
      RETURN.
    ENDIF.
    DATA(lv_zone_name) = get_iana_time_zone( lv_zone ).
    IF lv_zone_name IS INITIAL.
      lv_zone_name = condense( CONV string( lv_zone ) ).
    ENDIF.
    result = |{ lv_date DATE = USER }, { lv_time TIME = USER } ({ lv_zone_name })|.

  ENDMETHOD.


  METHOD apply_create_defaults.

    FIELD-SYMBOLS <lt_parents> TYPE STANDARD TABLE.
    FIELD-SYMBOLS <lv_create_default> TYPE any.
    FIELD-SYMBOLS <lv_create_target> TYPE any.
    DATA lr_create_defaults TYPE REF TO data.

    IF eml_available( ) = abap_false.
      RETURN.
    ENDIF.

    IF context-parent IS NOT INITIAL AND context-association IS NOT INITIAL.
      "a create by association: the function of the parent, on its instance
      DATA(lr_parent) = create_host( entity_name = context-parent
                                     values      = context-parent_keys ).
      DATA(lr_parents) = create_entity_table( context-parent ).
      IF lr_parent IS NOT BOUND OR lr_parents IS NOT BOUND.
        RETURN.
      ENDIF.
      ASSIGN lr_parents->* TO <lt_parents>.
      ASSIGN lr_parent->* TO FIELD-SYMBOL(<ls_parent>).
      APPEND INITIAL LINE TO <lt_parents> ASSIGNING FIELD-SYMBOL(<ls_parent_line>).
      MOVE-CORRESPONDING <ls_parent> TO <ls_parent_line>.
      DATA(lv_cba) = replace( val  = context-association
                              sub  = `_`
                              with = `` ).
      lr_create_defaults = /z2ui5/cl_rap_eml=>read_action_defaults(
                             entity_name = context-parent
                             function    = get_default_function_name( lv_cba )
                             rows        = lr_parents
                             context     = VALUE #( bdef      = context-bdef
                                                    root_keys = context-root_keys )
                             is_draft    = is_draft ).
    ELSEIF get_capabilities( entity_name = entity_name
                             context     = context )-is_rap_bo = abap_true.
      lr_create_defaults = /z2ui5/cl_rap_eml=>read_action_defaults(
                             entity_name = entity_name
                             function    = get_default_function_name( `Create` )
                             context     = context
                             is_static   = abap_true ).
    ENDIF.
    IF lr_create_defaults IS NOT BOUND.
      RETURN.
    ENDIF.

    ASSIGN lr_create_defaults->* TO FIELD-SYMBOL(<ls_create_defaults>).
    DATA(lo_defaults) = CAST cl_abap_structdescr( cl_abap_typedescr=>describe_by_data( <ls_create_defaults> ) ).
    LOOP AT lo_defaults->components INTO DATA(ls_default_comp).
      ASSIGN COMPONENT ls_default_comp-name OF STRUCTURE <ls_create_defaults> TO <lv_create_default>.
      IF sy-subrc <> 0 OR <lv_create_default> IS INITIAL.
        CONTINUE.
      ENDIF.
      ASSIGN COMPONENT ls_default_comp-name OF STRUCTURE row TO <lv_create_target>.
      IF sy-subrc = 0 AND <lv_create_target> IS INITIAL.
        TRY.
            <lv_create_target> = <lv_create_default>.
          CATCH cx_root ##NO_HANDLER.
        ENDTRY.
      ENDIF.
    ENDLOOP.

  ENDMETHOD.


  METHOD normalize_key_value.
    result = /z2ui5/cl_rap_util=>normalize_value( val ).
  ENDMETHOD.


  METHOD get_permissions.
    IF eml_available( ) = abap_false
      OR get_capabilities( entity_name = entity_name
                           context     = context )-is_rap_bo = abap_false.
      RETURN.
    ENDIF.
    result = /z2ui5/cl_rap_eml=>get_permissions( entity_name = entity_name
                                                context     = context
                                                rows        = rows
                                                is_draft    = is_draft ).
  ENDMETHOD.


  METHOD get_row_permissions.

    FIELD-SYMBOLS <lt_rows> TYPE STANDARD TABLE.

    DATA(lr_rows) = create_entity_table( entity_name ).
    IF lr_rows IS BOUND.
      ASSIGN lr_rows->* TO <lt_rows>.
      APPEND INITIAL LINE TO <lt_rows> ASSIGNING FIELD-SYMBOL(<ls_row>).
      MOVE-CORRESPONDING row TO <ls_row>.
    ENDIF.
    result = /z2ui5/cl_rap_util=>get_instance_permissions(
      is_permissions = get_permissions( entity_name = entity_name
                                        context     = context
                                        rows        = lr_rows
                                        is_draft    = is_draft )
      keys           = get_keys_of_row( entity_name = entity_name
                                        row         = row ) ).

  ENDMETHOD.


  METHOD get_keys_of_row.
    result = get_key_values( key_fields = /z2ui5/cl_rap_util=>get_key_fields( entity_name )
                             row        = row ).
  ENDMETHOD.


  METHOD get_key_values.

    FIELD-SYMBOLS <lv_key> TYPE any.
    LOOP AT key_fields INTO DATA(lv_key).
      UNASSIGN <lv_key>.
      ASSIGN COMPONENT lv_key OF STRUCTURE row TO <lv_key>.
      IF <lv_key> IS ASSIGNED.
        APPEND VALUE #( name = to_upper( lv_key ) value = |{ <lv_key> }| ) TO result.
      ENDIF.
    ENDLOOP.

  ENDMETHOD.


  METHOD read_drafts.
    IF eml_available( ) = abap_false OR rows IS NOT BOUND.
      RETURN.
    ENDIF.
    result = /z2ui5/cl_rap_eml=>read_instances( entity_name = entity_name
                                               context     = context
                                               rows        = rows
                                               is_draft    = abap_true ).
  ENDMETHOD.


  METHOD read_draft_children.
    IF eml_available( ) = abap_false OR rows IS NOT BOUND.
      RETURN.
    ENDIF.
    result = /z2ui5/cl_rap_eml=>read_by_association( entity_name = entity_name
                                                    association = association
                                                    context     = context
                                                    rows        = rows
                                                    is_draft    = abap_true ).
  ENDMETHOD.


  METHOD get_etag_field.
    result = /z2ui5/cl_rap_util=>get_etag_field( /z2ui5/cl_rap_util=>read_entity( entity_name )-fields ).
  ENDMETHOD.


  METHOD check_etag.

    FIELD-SYMBOLS <lv_seen> TYPE any.
    FIELD-SYMBOLS <lv_now> TYPE any.
    FIELD-SYMBOLS <lt_rows> TYPE STANDARD TABLE.

    result = abap_true.
    DATA(lv_field) = get_etag_field( entity_name ).
    IF lv_field IS INITIAL.
      RETURN.
    ENDIF.
    ASSIGN COMPONENT lv_field OF STRUCTURE row TO <lv_seen>.
    IF sy-subrc <> 0 OR <lv_seen> IS INITIAL.
      RETURN.
    ENDIF.
    DATA(lt_keys) = get_keys_of_row( entity_name = entity_name
                                     row         = row ).
    IF lt_keys IS INITIAL.
      RETURN.
    ENDIF.
    DATA(lr_rows) = select_by_keys( entity_name = entity_name
                                    keys        = lt_keys ).
    IF lr_rows IS NOT BOUND.
      RETURN.
    ENDIF.
    ASSIGN lr_rows->* TO <lt_rows>.
    READ TABLE <lt_rows> INDEX 1 ASSIGNING FIELD-SYMBOL(<ls_now>).
    IF sy-subrc <> 0.
      RETURN.
    ENDIF.
    ASSIGN COMPONENT lv_field OF STRUCTURE <ls_now> TO <lv_now>.
    IF sy-subrc = 0 AND <lv_now> <> <lv_seen>.
      result = abap_false.
    ENDIF.

  ENDMETHOD.


  METHOD check_rap_write.

    DATA lt_fields TYPE string_table.
    FIELD-SYMBOLS <lv_new> TYPE any.
    FIELD-SYMBOLS <lv_old> TYPE any.

    DATA(ls_perm) = get_row_permissions( entity_name = entity_name
                                         context     = context
                                         row         = original ).
    IF ( operation = `UPDATE` AND ls_perm-can_update = abap_false )
      OR ( operation = `DELETE` AND ls_perm-can_delete = abap_false ).
      APPEND get_text( cs_text-not_allowed ) TO result.
      RETURN.
    ENDIF.

    IF operation = `UPDATE`.
      "a field its field control makes read-only is not changed
      LOOP AT ls_perm-fields INTO DATA(ls_field)
        WHERE read_only = abap_true OR read_only_update = abap_true.
        UNASSIGN: <lv_new>, <lv_old>.
        ASSIGN COMPONENT ls_field-name OF STRUCTURE row TO <lv_new>.
        ASSIGN COMPONENT ls_field-name OF STRUCTURE original TO <lv_old>.
        IF <lv_new> IS ASSIGNED AND <lv_old> IS ASSIGNED AND <lv_new> <> <lv_old>.
          APPEND ls_field-name TO lt_fields.
        ENDIF.
      ENDLOOP.
      IF lt_fields IS NOT INITIAL.
        APPEND |{ get_text( cs_text-field_read_only ) }: { concat_lines_of( table = lt_fields sep = `, ` ) }| TO result.
        RETURN.
      ENDIF.
    ENDIF.

    "a draft keeps the record locked while it is edited - without one, the
    "record as the user saw it is compared with the stored one
    DATA(lv_bdef) = COND string( WHEN context-bdef IS NOT INITIAL THEN context-bdef ELSE entity_name ).
    IF is_draft_enabled( lv_bdef ) = abap_false
      AND check_etag( entity_name = entity_name
                      row         = original ) = abap_false.
      APPEND get_text( cs_text-changed ) TO result.
    ENDIF.

  ENDMETHOD.

ENDCLASS.
