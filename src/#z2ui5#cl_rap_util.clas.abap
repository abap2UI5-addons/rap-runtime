"! Reads the metadata of a CDS entity - its fields with their ABAP types,
"! keys and the UI annotations - into one structure the floorplans render
"! from.
"!
"! Annotations are read with metadata extensions: CL_DD_DDL_ANNOTATION_SERVICE
"! =>GET_ANNOS returns them merged by layer, together with the direct and the
"! derived annotations (all methods of the service except the GET_DIRECT_ANNOS_*
"! ones do). RAP business objects keep their @UI annotations in metadata
"! extensions almost always, so reading only the direct ones - which this class
"! did up to 2026-09 - rendered every such object from the fallbacks. GET_ANNOS
"! is called dynamically and its parameter types are taken from RTTI, so a
"! release whose signature differs falls back to the direct reading instead of
"! failing to compile.
"!
"! In ABAP Cloud, where the service is not released, the annotations come
"! from z2ui5_cl_rap_anno_xco (the released XCO API) in the same key/value
"! form - get_environment and get_annotation_reader decide. Every
"! on-premise object (the service, DDFIELDS, DDFIXVALUES, DDDDLSRC) is
"! read in z2ui5_cl_rap_platform, which the branch cloud replaces by a
"! version without them: this class names none, not even by a literal -
"! the ABAP Cloud syntax check reports those too (2026-11).
"!
"! The parsing itself (apply_annotations), the flattening and the layer
"! merge of the XCO annotations work on plain key/value tables and need no
"! system - that is what the unit tests drive.
CLASS /z2ui5/cl_rap_util DEFINITION
  PUBLIC
  FINAL
  CREATE PUBLIC.

  PUBLIC SECTION.

    TYPES:
      "! a name and its value - the same as z2ui5_cl_rap_floorplan's, here so
      "! that this class needs no other class of the addon
      BEGIN OF ty_s_name_value,
        name  TYPE string,
        value TYPE string,
      END OF ty_s_name_value.

    TYPES ty_t_name_value TYPE STANDARD TABLE OF ty_s_name_value WITH DEFAULT KEY.

    "======= FIELD-LEVEL TYPES =======

    TYPES:
      BEGIN OF ty_s_additional_binding,
        element       TYPE string,
        local_element TYPE string,
        usage         TYPE string,
        "added 2026-11: localConstant - a fixed value instead of a local
        "element (a FILTER binding: the value help is restricted to it)
        local_constant TYPE string,
      END OF ty_s_additional_binding.

    TYPES ty_t_additional_binding TYPE STANDARD TABLE OF ty_s_additional_binding WITH DEFAULT KEY.

    TYPES:
      BEGIN OF ty_s_value_help,
        entity_name        TYPE string,
        element            TYPE string,
        is_dropdown        TYPE abap_bool,
        additional_binding TYPE ty_t_additional_binding,
        "added 2026-10, third round (display): the text element of the
        "value help entity's element - the text of a dropdown entry - and
        "the fixed values of the field's domain, the value help of a field
        "without an annotated one (name the value, value its text)
        text_element       TYPE string,
        fixed_values       TYPE ty_t_name_value,
        "added 2026-12: the definition's qualifier and label, and
        "useForValidation - a value the value help does not have is refused
        qualifier          TYPE string,
        label              TYPE string,
        use_for_validation TYPE abap_bool,
      END OF ty_s_value_help.

    "! every @Consumption.valueHelpDefinition of a field (since 2026-12)
    TYPES ty_t_value_help TYPE STANDARD TABLE OF ty_s_value_help WITH DEFAULT KEY.

    " one @UI.connectedFields entry of a field (since 2026-12): the group
    " (qualifier) it belongs to, the group's label, the name the template
    " calls the field by and the template - {name} for each field
    TYPES:
      BEGIN OF ty_s_connected_field,
        qualifier   TYPE string,
        group_label TYPE string,
        name        TYPE string,
        template    TYPE string,
      END OF ty_s_connected_field.

    TYPES ty_t_connected_field TYPE STANDARD TABLE OF ty_s_connected_field WITH DEFAULT KEY.

    " one @UI.lineItem entry of a field that is no action (added 2026-10,
    " third round) - the unqualified and the qualified ones; a qualified
    " @UI.lineItem is the table of a presentation variant that names it
    TYPES:
      BEGIN OF ty_s_line_item,
        qualifier           TYPE string,
        position            TYPE i,
        label               TYPE string,
        importance          TYPE string,
        criticality         TYPE string,
        crit_representation TYPE string,
        "STANDARD, AS_FIELDGROUP, WITH_URL, ...
        type                TYPE string,
        "#AS_FIELDGROUP: the field group the cell shows
        value_qualifier     TYPE string,
        "hidden: #(Field) - the field whose value hides the cell
        hidden              TYPE string,
        "cssDefault.width
        width               TYPE string,
        icon_url            TYPE string,
      END OF ty_s_line_item.

    TYPES ty_t_line_item TYPE STANDARD TABLE OF ty_s_line_item WITH EMPTY KEY.

    TYPES:
      BEGIN OF ty_s_field_group,
        qualifier TYPE string,
        position  TYPE i,
        "the field's label within the group (@UI.fieldGroup.label)
        label     TYPE string,
        "the group's title (@UI.fieldGroup.groupLabel) - added 2026-10
        group_label TYPE string,
        "added 2026-10, third round (display): the entry's criticality (a
        "field, upper case, or a number), criticalityRepresentation
        "(WITH_ICON, WITHOUT_ICON), importance (HIGH, MEDIUM, LOW) and
        "hidden (TRUE, or the field whose value hides it per record)
        criticality         TYPE string,
        crit_representation TYPE string,
        importance          TYPE string,
        hidden              TYPE string,
        "added 2026-12: the entry's type without # (WITH_URL, ...) and the
        "field that holds its URL (url, upper case)
        type                TYPE string,
        url                 TYPE string,
        "added 2026-12: the action a #WITH_ACTION entry runs (dataAction,
        "upper case)
        action              TYPE string,
        "added 2026-12: the association a #AS_CONTACT entry's value names
        "(upper case)
        contact             TYPE string,
        "added 2026-12: the @UI.connectedFields group an
        "#AS_CONNECTED_FIELDS entry shows (valueQualifier)
        value_qualifier     TYPE string,
      END OF ty_s_field_group.

    TYPES ty_t_field_group TYPE STANDARD TABLE OF ty_s_field_group WITH DEFAULT KEY.

    " @UI.dataPoint.criticalityCalculation - the thresholds that turn a
    " value into a criticality (criticality_by_calculation)
    TYPES:
      BEGIN OF ty_s_crit_calc,
        "MAXIMIZE, MINIMIZE or TARGET
        improvement_direction TYPE string,
        deviation_low         TYPE string,
        tolerance_low         TYPE string,
        tolerance_high        TYPE string,
        deviation_high        TYPE string,
        "added 2026-12: the *ValueElement forms - a field (upper case) that
        "holds the threshold per record
        deviation_low_field   TYPE string,
        tolerance_low_field   TYPE string,
        tolerance_high_field  TYPE string,
        deviation_high_field  TYPE string,
      END OF ty_s_crit_calc.

    TYPES:
      BEGIN OF ty_s_field_info,
        "identification
        name               TYPE string,
        label              TYPE string,
        tooltip            TYPE string,
        is_key             TYPE abap_bool,

        "ABAP type info
        type_kind          TYPE string,
        abap_type          TYPE string,
        data_element       TYPE string,
        length             TYPE i,
        decimals           TYPE i,
        is_boolean         TYPE abap_bool,

        "UI annotations
        is_hidden          TYPE abap_bool,
        is_mandatory       TYPE abap_bool,
        is_multiline       TYPE abap_bool,
        is_visible         TYPE abap_bool,
        is_searchable      TYPE abap_bool,
        is_high_importance TYPE abap_bool,
        default_value      TYPE string,
        text_element       TYPE string,

        "fieldGroup - field_group/field_group_pos is the first entry,
        "field_groups every entry (a field can sit in several groups)
        field_group        TYPE string,
        field_group_pos    TYPE i,

        "lineItem (the unqualified, non-action entry)
        line_item_pos        TYPE i,
        line_item_importance TYPE string,
        line_item_crit_field TYPE string,
        line_item_label      TYPE string,

        "selectionField
        selection_field_pos TYPE i,
        is_selection_field  TYPE abap_bool,

        "identification
        identification_pos TYPE i,
        is_identification  TYPE abap_bool,

        "dataPoint
        datapoint_qualifier  TYPE string,
        datapoint_crit_field TYPE string,

        "semantics
        semantics_currency_code   TYPE string,
        semantics_unit_of_measure TYPE string,
        is_currency_field         TYPE abap_bool,
        is_unit_field             TYPE abap_bool,
        is_amount_field           TYPE abap_bool,
        is_quantity_field         TYPE abap_bool,

        "value help
        value_help                TYPE ty_s_value_help,

        "added 2026-09 - appended so the existing layout stays as it was
        field_groups              TYPE ty_t_field_group,
        is_readonly               TYPE abap_bool,
        filter_default            TYPE string,
        "@UI.textArrangement: TEXT_FIRST, TEXT_LAST, TEXT_ONLY, TEXT_SEPARATE
        text_arrangement          TYPE string,
        crit_calc                 TYPE ty_s_crit_calc,
        "added 2026-10
        "the administrative field this is (@Semantics.user / .systemDateTime):
        "CREATED_BY, CREATED_AT, LAST_CHANGED_BY, LAST_CHANGED_AT,
        "LOCAL_LAST_CHANGED_AT
        admin_field               TYPE string,
        "@Consumption.filter: SINGLE, INTERVAL, RANGE (selectionType),
        "single = one value only (multipleSelections: false or #SINGLE),
        "mandatory and hidden
        filter_selection_type     TYPE string,
        filter_single             TYPE abap_bool,
        filter_mandatory          TYPE abap_bool,
        filter_hidden             TYPE abap_bool,
        "the column's @UI.lineItem type: STANDARD, WITH_URL (line_item_url
        "is the field with the URL), WITH_NAVIGATION_PATH (line_item_target
        "is the association), WITH_INTENT_BASED_NAVIGATION (the semantic
        "object and action)
        line_item_type            TYPE string,
        line_item_url             TYPE string,
        line_item_target          TYPE string,
        line_item_sem_object      TYPE string,
        line_item_sem_action      TYPE string,
        "added 2026-10, third round: every @UI.identification entry that
        "is no action, with its qualifier (empty for the unqualified one),
        "position and label - is_identification and identification_pos
        "stay the unqualified entry's
        identifications           TYPE ty_t_field_group,
        "added 2026-10, third round (reading): a virtual element
        "(@ObjectModel.virtualElementCalculatedBy, the class without its
        "ABAP: prefix) - no database column, calculated after each read -
        "and the classes that let it be sorted or filtered
        "(@ObjectModel.sort.transformedBy, .filter.transformedBy)
        is_virtual                TYPE abap_bool,
        virtual_calc_class        TYPE string,
        sort_transform_class      TYPE string,
        filter_transform_class    TYPE string,
        "@Search.fuzzinessThreshold - read, the search stays a LIKE
        search_fuzziness          TYPE string,
        "added 2026-10, third round (files): @Semantics.largeObject - the
        "field holds a file (a RAWSTRING); the fields of its MIME type and
        "file name, the MIME types it accepts (image/png, image/*) and how
        "it is opened (contentDispositionPreference: INLINE, ATTACHMENT).
        "is_mime_type: the field is the MIME type of one (@Semantics.mimeType)
        is_large_object           TYPE abap_bool,
        lob_mime_field            TYPE string,
        lob_file_name_field       TYPE string,
        lob_mime_types            TYPE string_table,
        lob_disposition           TYPE string,
        is_mime_type              TYPE abap_bool,
        "added 2026-10, third round (filter bar, table, display): of the
        "unqualified @UI.lineItem entry - cssDefault.width, the
        "criticalityRepresentation (WITH_ICON, WITHOUT_ICON), the field
        "group of an #AS_FIELDGROUP column (valueQualifier), hidden: #(Field)
        "(the field that hides the cell per row) and iconUrl
        line_item_width           TYPE string,
        line_item_crit_repr       TYPE string,
        line_item_value_qualifier TYPE string,
        line_item_hidden          TYPE string,
        line_item_icon_url        TYPE string,
        "every @UI.lineItem entry that is no action, the qualified ones
        "included (get_line_item_columns)
        line_items                TYPE ty_t_line_item,
        "@Semantics.imageUrl: the value is the URL of an image
        is_image_url              TYPE abap_bool,
        "@ObjectModel.text.association: the association whose target holds
        "the text (@Semantics.text, in the logon language by
        "@Semantics.language)
        text_association          TYPE string,
        is_semantic_text          TYPE abap_bool,
        is_language               TYPE abap_bool,
        "@Consumption.hidden: not offered anywhere - no column, no filter
        is_consumption_hidden     TYPE abap_bool,
        "@Consumption.semanticObject: the value navigates to that semantic
        "object; the bindings of @Consumption.semanticObjectMapping and of a
        "lineItem's semanticObjectBinding name the parameters (element) the
        "fields (local_element) fill
        semantic_object           TYPE string,
        sem_object_bindings       TYPE ty_t_additional_binding,
        "what the entry of a @UI.fieldGroup or @UI.identification the field
        "is shown by says (set by the object page from field_groups or
        "identifications): its criticality, its representation, its
        "importance and its hidden
        entry_criticality         TYPE string,
        entry_crit_repr           TYPE string,
        entry_importance          TYPE string,
        entry_hidden              TYPE string,
        "added 2026-10, third round (analytical list): @Aggregation.default
        "(SUM, MIN, MAX, AVG, COUNT_DISTINCT - normalize_aggregation)
        aggregation_default       TYPE string,
        "added 2026-11: a STRING column the dictionary types STRG (no
        "SSTRING) - a LOB, which ABAP SQL neither UPPERs nor LIKEs, so it
        "is not searched; set where the DDIC field list is read (on premise)
        is_lob_string             TYPE abap_bool,
        "added 2026-12: the type and the URL field of the @UI.fieldGroup /
        "@UI.identification entry the field is shown by (set by the object
        "page, like entry_criticality) - #WITH_URL a link
        entry_type                TYPE string,
        entry_url                 TYPE string,
        "added 2026-12: @Semantics.timeZone - the field holds a time zone;
        "@Semantics.timeZoneReference - the field of the time zone a time
        "stamp is shown in (upper case)
        is_time_zone              TYPE abap_bool,
        time_zone_ref             TYPE string,
        "added 2026-12: every @Consumption.valueHelpDefinition (value_help
        "is the first) - the alternatives of a collective value help - and
        "@UI.valueCriticality: name a value, value its criticality (0-3, 5)
        value_helps               TYPE ty_t_value_help,
        value_criticality         TYPE ty_t_name_value,
        "added 2026-12: the action of a #WITH_ACTION entry - of the
        "@UI.fieldGroup / @UI.identification entry shown (set by the
        "object page, like entry_type) and of the column (@UI.lineItem)
        entry_action              TYPE string,
        line_item_action          TYPE string,
        "added 2026-12: @UI.dataPoint.visualization (RATING, PROGRESS, ...),
        "its targetValue - a number - or targetValueElement - a field
        "(upper case) - and its title
        datapoint_visualization   TYPE string,
        datapoint_target_value    TYPE string,
        datapoint_target_field    TYPE string,
        datapoint_title           TYPE string,
        "added 2026-12: @UI.dataPoint.maximumValue - the whole of a share
        datapoint_max_value       TYPE string,
        "added 2026-12: what @Semantics says the field is - EMAIL, PHONE,
        "NAME, STREET, CITY, ZIP, COUNTRY or ADDRESS_LABEL
        semantics_kind            TYPE string,
        "added 2026-12: @ObjectModel.foreignKey.association (upper case) -
        "its target's #QUICK_VIEW facets open from the value
        foreign_key_assoc         TYPE string,
        "added 2026-12: @Semantics.nullValueIndicatorFor - the field this
        "one says is null (upper case)
        null_value_for            TYPE string,
        "added 2026-12: @UI.dataPoint.hidden - true or the field that hides
        "the data point per record
        datapoint_hidden          TYPE string,
        "added 2026-12: the association of a #AS_CONTACT entry - of the
        "@UI.fieldGroup / @UI.identification entry shown (set by the object
        "page, like entry_type) and of the column (@UI.lineItem)
        entry_contact             TYPE string,
        line_item_contact         TYPE string,
        "added 2026-12: @UI.connectedFields of the field, and the group an
        "#AS_CONNECTED_FIELDS entry shows (set by the object page, like
        "entry_type)
        connected_fields          TYPE ty_t_connected_field,
        entry_value_qualifier     TYPE string,
        "added 2026-12: @UI.dataPoint.forecastValue - a field (upper case)
        "- and minimumValue, both of a micro chart
        datapoint_forecast_field  TYPE string,
        datapoint_min_value       TYPE string,
        "added 2026-12: a time stamp - TIMESTAMP, TIMESTAMPL (and their
        "TZNTSTMPS, TZNTSTMPL) or UTCLONG; shown and edited in the user's
        "time zone, or in the one of time_zone_ref
        is_timestamp              TYPE abap_bool,
      END OF ty_s_field_info.

    TYPES ty_t_field_info TYPE STANDARD TABLE OF ty_s_field_info WITH DEFAULT KEY.

    "======= ENTITY-LEVEL TYPES =======

    TYPES:
      BEGIN OF ty_s_facet,
        id               TYPE string,
        parent_id        TYPE string,
        type             TYPE string,
        label            TYPE string,
        target_qualifier TYPE string,
        position         TYPE i,
        purpose          TYPE string,
        "association of a #LINEITEM_REFERENCE facet (added 2026-09)
        target_element   TYPE string,
        "added 2026-12: @UI.facet.hidden - a path, true or false - and
        "isPartOfPreview: false, the facet behind the "show more" of its
        "subsection
        hidden           TYPE string,
        not_in_preview   TYPE abap_bool,
      END OF ty_s_facet.

    TYPES ty_t_facet TYPE STANDARD TABLE OF ty_s_facet WITH DEFAULT KEY.

    TYPES:
      BEGIN OF ty_s_header_info,
        type_name        TYPE string,
        type_name_plural TYPE string,
        title_field      TYPE string,
        description_field TYPE string,
        image_field      TYPE string,
        "added 2026-10, third round: @UI.headerInfo.typeImageUrl - the
        "image (a URL or sap-icon://) when the record has none of its own
        type_image_url   TYPE string,
      END OF ty_s_header_info.

    TYPES:
      BEGIN OF ty_s_annotation,
        key   TYPE string,
        value TYPE string,
      END OF ty_s_annotation.

    TYPES ty_t_annotation TYPE STANDARD TABLE OF ty_s_annotation WITH DEFAULT KEY.

    TYPES:
      BEGIN OF ty_s_element_annotation,
        element TYPE string,
        key     TYPE string,
        value   TYPE string,
      END OF ty_s_element_annotation.

    TYPES ty_t_element_annotation TYPE STANDARD TABLE OF ty_s_element_annotation WITH DEFAULT KEY.

    TYPES:
      "! one field of a structure as the dictionary describes it - the
      "! components of DDFIELDS this addon reads, in a type of its own so
      "! that no signature names DDFIELDS, which ABAP Cloud does not release
      "! (added 2026-10, third round): get_ddic_fields fills it from
      "! GET_DDIC_FIELD_LIST, the XCO reader from the CDS field and its data
      "! element (keyflag, scrtext_m)
      BEGIN OF ty_s_ddic_field,
        fieldname TYPE string,
        keyflag   TYPE abap_bool,
        datatype  TYPE string,
        inttype   TYPE string,
        leng      TYPE i,
        scrtext_m TYPE string,
        fieldtext TYPE string,
      END OF ty_s_ddic_field.

    TYPES ty_t_ddic_field TYPE STANDARD TABLE OF ty_s_ddic_field WITH EMPTY KEY.

    TYPES:
      BEGIN OF ty_s_raw_annotations,
        entity   TYPE ty_t_annotation,
        elements TYPE ty_t_element_annotation,
        "abap_true when GET_ANNOS answered (metadata extensions included),
        "abap_false when only the direct annotations could be read
        with_metadata_extensions TYPE abap_bool,
        "who read them: cs_anno_reader-ddic or -xco (added 2026-10, third
        "round)
        reader                   TYPE string,
        "the fields as the XCO reader found them - key flags and data
        "element labels where GET_DDIC_FIELD_LIST cannot be called (ABAP
        "Cloud); empty from the DDIC reader
        ddic_fields              TYPE ty_t_ddic_field,
      END OF ty_s_raw_annotations.

    CONSTANTS:
      "! the environment the addon runs in (get_environment): on premise the
      "! annotation service and the dictionary tables can be read, in ABAP
      "! Cloud only the released APIs (added 2026-10, third round)
      BEGIN OF cs_environment,
        on_premise TYPE string VALUE `ON_PREMISE`,
        cloud      TYPE string VALUE `CLOUD`,
      END OF cs_environment.

    CONSTANTS:
      "! who reads the annotations (set_annotation_reader): AUTO - the
      "! annotation service where it can be called, else XCO; DDIC -
      "! CL_DD_DDL_ANNOTATION_SERVICE; XCO - z2ui5_cl_rap_anno_xco, the
      "! released XCO_CP_CDS API (added 2026-10, third round)
      BEGIN OF cs_anno_reader,
        auto TYPE string VALUE `AUTO`,
        ddic TYPE string VALUE `DDIC`,
        xco  TYPE string VALUE `XCO`,
      END OF cs_anno_reader.

    TYPES:
      "! one step of an annotation value as the XCO visitor
      "! (IF_XCO_CDS_ANN_VT_VISITOR) walks it - kind is one of
      "! cs_anno_event, text the member name or the primitive value
      "! (flatten_annotation turns them into the keys of GET_ANNOS)
      BEGIN OF ty_s_anno_event,
        kind TYPE string,
        text TYPE string,
      END OF ty_s_anno_event.

    TYPES ty_t_anno_event TYPE STANDARD TABLE OF ty_s_anno_event WITH EMPTY KEY.

    CONSTANTS:
      BEGIN OF cs_anno_event,
        record     TYPE string VALUE `RECORD`,
        record_end TYPE string VALUE `RECORD_END`,
        array      TYPE string VALUE `ARRAY`,
        array_end  TYPE string VALUE `ARRAY_END`,
        name       TYPE string VALUE `NAME`,
        string     TYPE string VALUE `STRING`,
        enum       TYPE string VALUE `ENUM`,
        number     TYPE string VALUE `NUMBER`,
        boolean    TYPE string VALUE `BOOLEAN`,
        null       TYPE string VALUE `NULL`,
      END OF cs_anno_event.

    TYPES:
      "! the annotations of one source of an entity - a layer of its metadata
      "! extensions, its own (DIRECT) or what it takes over from its data
      "! source (PROPAGATED); merge_annotation_layers puts them together by
      "! get_layer_priority
      BEGIN OF ty_s_anno_layer,
        layer    TYPE string,
        entity   TYPE ty_t_annotation,
        elements TYPE ty_t_element_annotation,
      END OF ty_s_anno_layer.

    TYPES ty_t_anno_layer TYPE STANDARD TABLE OF ty_s_anno_layer WITH EMPTY KEY.

    CONSTANTS:
      "! the layers of a metadata extension (@Metadata.layer) and the two
      "! sources below them; METADATA_EXTENSION is the set XCO returns, all
      "! layers already merged by the system
      BEGIN OF cs_anno_layer,
        customer           TYPE string VALUE `CUSTOMER`,
        partner            TYPE string VALUE `PARTNER`,
        industry           TYPE string VALUE `INDUSTRY`,
        localization       TYPE string VALUE `LOCALIZATION`,
        core               TYPE string VALUE `CORE`,
        metadata_extension TYPE string VALUE `METADATA_EXTENSION`,
        direct             TYPE string VALUE `DIRECT`,
        propagated         TYPE string VALUE `PROPAGATED`,
      END OF cs_anno_layer.

    " An action a @UI.lineItem or @UI.identification entry of type
    " #FOR_ACTION offers - name is the action of the behavior definition
    TYPES:
      BEGIN OF ty_s_action,
        name     TYPE string,
        label    TYPE string,
        position TYPE i,
        "LINEITEM (list: toolbar or inline) or IDENTIFICATION (object page)
        source   TYPE string,
        inline   TYPE abap_bool,
        "added 2026-10: an entry of type #FOR_INTENT_BASED_NAVIGATION - a
        "button that navigates in the launchpad instead of an action
        semantic_object TYPE string,
        semantic_action TYPE string,
        "added 2026-10, third round:
        "the qualifier of the entry - a qualified @UI.identification or a
        "@UI.fieldGroup (source FIELDGROUP) puts the action at the section
        "of that qualifier instead of the header
        qualifier           TYPE string,
        "the criticality of the button: 0-3, #POSITIVE/#NEGATIVE/#CRITICAL,
        "or the field that holds it (upper case)
        criticality         TYPE string,
        "the action group (#FOR_ACTION_GROUP) the action belongs to - a menu
        group_id            TYPE string,
        "ISOLATED (one request per row) or CHANGE_SET (one for all, the
        "default)
        invocation_grouping TYPE string,
        "added 2026-10, third round (navigation): semanticObjectBinding of
        "a #FOR_INTENT_BASED_NAVIGATION entry - the parameters (element)
        "the selected rows' fields (local_element) fill
        sem_object_bindings TYPE ty_t_additional_binding,
        "added 2026-12: determining: true - the object page puts the button
        "into its footer
        determining         TYPE abap_bool,
      END OF ty_s_action.

    TYPES ty_t_action TYPE STANDARD TABLE OF ty_s_action WITH DEFAULT KEY.

    " an entry of type #FOR_ACTION_GROUP: the menu button its actions
    " (ty_s_action-group_id) are put into - added 2026-10, third round
    TYPES:
      BEGIN OF ty_s_action_group,
        id        TYPE string,
        label     TYPE string,
        position  TYPE i,
        source    TYPE string,
        qualifier TYPE string,
      END OF ty_s_action_group.

    TYPES ty_t_action_group TYPE STANDARD TABLE OF ty_s_action_group WITH EMPTY KEY.

    " One @UI.chart entry
    TYPES:
      BEGIN OF ty_s_chart,
        qualifier  TYPE string,
        title      TYPE string,
        chart_type TYPE string,
        dimensions TYPE string_table,
        measures   TYPE string_table,
        "added 2026-12: its description - a micro chart's subtitle
        description TYPE string,
        "added 2026-12: its #FOR_ACTION actions - buttons at the chart
        actions     TYPE ty_t_action,
      END OF ty_s_chart.

    TYPES ty_t_chart TYPE STANDARD TABLE OF ty_s_chart WITH DEFAULT KEY.

    " one sort criterion of @UI.presentationVariant
    TYPES:
      BEGIN OF ty_s_sort,
        field      TYPE string,
        descending TYPE abap_bool,
      END OF ty_s_sort.

    TYPES ty_t_sort TYPE STANDARD TABLE OF ty_s_sort WITH DEFAULT KEY.

    " one @UI.presentationVariant: how many rows, in which order, shown as
    " the line item or a chart (its first visualization)
    TYPES:
      BEGIN OF ty_s_presentation_variant,
        qualifier               TYPE string,
        max_items               TYPE i,
        sort_order              TYPE ty_t_sort,
        "LINEITEM or CHART
        visualization_type      TYPE string,
        visualization_qualifier TYPE string,
        "added 2026-10, third round: groupBy - the fields the table groups
        "its rows by
        group_by                TYPE string_table,
      END OF ty_s_presentation_variant.

    TYPES ty_t_presentation_variant TYPE STANDARD TABLE OF ty_s_presentation_variant WITH EMPTY KEY.

    " one @UI.selectionVariant - filter is its filter string
    " ('Status EQ O AND Priority GT 2'), see selection_filter_to_where
    TYPES:
      BEGIN OF ty_s_selection_variant,
        qualifier TYPE string,
        text      TYPE string,
        filter    TYPE string,
        "added 2026-10, third round: the selectOptions - per field (name)
        "its ranges in the filter syntax (value, conditions_to_filter)
        select_options TYPE ty_t_name_value,
      END OF ty_s_selection_variant.

    TYPES ty_t_selection_variant TYPE STANDARD TABLE OF ty_s_selection_variant WITH DEFAULT KEY.

    " one @UI.selectionPresentationVariant (added 2026-10, third round):
    " which presentation and which selection variant a list starts with
    TYPES:
      BEGIN OF ty_s_sel_pres_variant,
        qualifier              TYPE string,
        text                   TYPE string,
        presentation_qualifier TYPE string,
        selection_qualifier    TYPE string,
      END OF ty_s_sel_pres_variant.

    TYPES ty_t_sel_pres_variant TYPE STANDARD TABLE OF ty_s_sel_pres_variant WITH EMPTY KEY.

    " one condition of the "define conditions" dialog (added 2026-10, third
    " round): an operator of cs_condition_op, its values and whether it
    " excludes - conditions_to_filter writes it in the filter syntax,
    " filter_to_conditions reads it back
    TYPES:
      BEGIN OF ty_s_condition,
        operator TYPE string,
        low      TYPE string,
        high     TYPE string,
        exclude  TYPE abap_bool,
      END OF ty_s_condition.

    TYPES ty_t_condition TYPE STANDARD TABLE OF ty_s_condition WITH EMPTY KEY.

    CONSTANTS:
      BEGIN OF cs_condition_op,
        eq          TYPE string VALUE `EQ`,
        ne          TYPE string VALUE `NE`,
        bt          TYPE string VALUE `BT`,
        gt          TYPE string VALUE `GT`,
        ge          TYPE string VALUE `GE`,
        lt          TYPE string VALUE `LT`,
        le          TYPE string VALUE `LE`,
        contains    TYPE string VALUE `CONTAINS`,
        starts_with TYPE string VALUE `STARTS_WITH`,
        ends_with   TYPE string VALUE `ENDS_WITH`,
        empty       TYPE string VALUE `EMPTY`,
      END OF cs_condition_op.

    " the control of a field in the filter bar (get_filter_control)
    CONSTANTS:
      BEGIN OF cs_filter_control,
        input      TYPE string VALUE `INPUT`,
        "a Select of fixed entries - a boolean, fixed values, a dropdown
        list       TYPE string VALUE `LIST`,
        date       TYPE string VALUE `DATE`,
        date_range TYPE string VALUE `DATE_RANGE`,
        "a MultiInput with a token per value - a field with a value help
        multi      TYPE string VALUE `MULTI`,
      END OF cs_filter_control.

    " one comparison of an association's ON condition: a field of the
    " entity that has the association equals a field of its target
    TYPES:
      BEGIN OF ty_s_assoc_condition,
        local  TYPE string,
        target TYPE string,
      END OF ty_s_assoc_condition.

    TYPES ty_t_assoc_condition TYPE STANDARD TABLE OF ty_s_assoc_condition WITH EMPTY KEY.

    " an association or composition of a CDS entity, read from its DDL
    " source (read_associations) - name is the alias (_BOOKING), target the
    " entity it leads to, both upper case
    TYPES:
      BEGIN OF ty_s_association,
        name           TYPE string,
        target         TYPE string,
        is_composition TYPE abap_bool,
        is_to_parent   TYPE abap_bool,
        "the field pairs of the ON condition that compare two fields; a
        "composition has none in its own source - they come from the
        "child's association to parent
        conditions     TYPE ty_t_assoc_condition,
      END OF ty_s_association.

    TYPES ty_t_association TYPE STANDARD TABLE OF ty_s_association WITH EMPTY KEY.

    " what parse_ddl_associations finds in one DDL source
    TYPES:
      BEGIN OF ty_s_ddl_associations,
        "the entity a projection is defined on (as projection on X)
        base         TYPE string,
        associations TYPE ty_t_association,
        "the names of the source's select list that start with _ - what a
        "projection exposes of its base
        exposed      TYPE string_table,
      END OF ty_s_ddl_associations.

    " one statement of the side effects { } block of a behavior (added
    " 2026-12): its trigger - kind FIELD, ENTITY (a composition), ACTION
    " or SELF, and the name (upper case); a determine action ... executed
    " on ... is one entry per trigger, the action in determine_action.
    " What it affects: fields, entities (associations), $self, the
    " permissions, the messages
    TYPES:
      BEGIN OF ty_s_side_effect,
        trigger_kind        TYPE string,
        trigger             TYPE string,
        determine_action    TYPE string,
        affects_fields      TYPE string_table,
        affects_entities    TYPE string_table,
        affects_self        TYPE abap_bool,
        affects_permissions TYPE abap_bool,
        affects_messages    TYPE abap_bool,
      END OF ty_s_side_effect.

    TYPES ty_t_side_effect TYPE STANDARD TABLE OF ty_s_side_effect WITH EMPTY KEY.

    " what parse_side_effects finds for one behavior of a BDEF source: its
    " side effects, and use_base - a projection that takes the side
    " effects of its base (use side effects)
    TYPES:
      BEGIN OF ty_s_bdef_side_effects,
        effects  TYPE ty_t_side_effect,
        use_base TYPE abap_bool,
      END OF ty_s_bdef_side_effects.

    " an entry of @UI.lineItem, @UI.identification or @UI.fieldGroup whose
    " value is an association path ('_Tags.TagId') - the values of a 1:n
    " child shown as the tokens of a MultiInput (added 2026-10, third
    " round): the path, its association and the child's element (upper
    " case), the annotation it came from (source LINEITEM, IDENTIFICATION,
    " FIELDGROUP), its qualifier, position, label and importance
    TYPES:
      BEGIN OF ty_s_path_field,
        path        TYPE string,
        association TYPE string,
        element     TYPE string,
        source      TYPE string,
        qualifier   TYPE string,
        position    TYPE i,
        label       TYPE string,
        importance  TYPE string,
      END OF ty_s_path_field.

    TYPES ty_t_path_field TYPE STANDARD TABLE OF ty_s_path_field WITH EMPTY KEY.

    " a section of the object page an extension adds
    " (z2ui5_if_rap_ext~get_custom_sections; added 2026-10, third round):
    " its id (the section_id extend_view gets), its title, and where it
    " goes - placement BEFORE or AFTER (the default) the facet anchor (the
    " id of a @UI.facet); no anchor, or one that is not there, is the end
    TYPES:
      BEGIN OF ty_s_custom_section,
        id        TYPE string,
        title     TYPE string,
        anchor    TYPE string,
        placement TYPE string,
      END OF ty_s_custom_section.

    TYPES ty_t_custom_section TYPE STANDARD TABLE OF ty_s_custom_section WITH EMPTY KEY.

    " one place in the order of the sections (order_sections): a section
    " of the facets, or - custom set - one of the extension
    TYPES:
      BEGIN OF ty_s_section_slot,
        id     TYPE string,
        custom TYPE abap_bool,
      END OF ty_s_section_slot.

    TYPES ty_t_section_slot TYPE STANDARD TABLE OF ty_s_section_slot WITH EMPTY KEY.

    TYPES:
      BEGIN OF ty_s_entity_info,
        "identification
        name            TYPE string,
        description     TYPE string,
        entity_type     TYPE string,

        "key metadata
        is_dropdown     TYPE abap_bool,
        is_searchable   TYPE abap_bool,
        semantic_key    TYPE string_table,

        "structure
        fields          TYPE ty_t_field_info,
        facets          TYPE ty_t_facet,
        header_info     TYPE ty_s_header_info,

        "raw annotations (entity-level)
        entity_annotations TYPE ty_t_annotation,

        "added 2026-09 - appended so the existing layout stays as it was
        "the key fields of the entity: DDIC keys, else @ObjectModel.semanticKey
        keys            TYPE string_table,
        actions         TYPE ty_t_action,
        charts          TYPE ty_t_chart,
        "added 2026-10
        "the sort order of the default @UI.presentationVariant
        sort_order         TYPE ty_t_sort,
        selection_variants TYPE ty_t_selection_variant,
        "the associations and compositions, from the DDL source
        associations       TYPE ty_t_association,
        "every @UI.presentationVariant
        presentation_variants TYPE ty_t_presentation_variant,
        "added 2026-10, third round
        "the #FOR_ACTION_GROUP entries - the menus of the actions
        action_groups         TYPE ty_t_action_group,
        "@UI.createHidden, .updateHidden, .deleteHidden: TRUE, empty (not
        "hidden), or the field whose value decides (upper case)
        create_hidden         TYPE string,
        update_hidden         TYPE string,
        delete_hidden         TYPE string,
        "added 2026-10, third round (reading): the query provider of a
        "custom entity (@ObjectModel.query.implementedBy, without ABAP:)
        query_class           TYPE string,
        "added 2026-10, third round (table): the criticality of a row - the
        "field of the entity-level @UI.lineItem's criticality - and the
        "groupBy of the default @UI.presentationVariant
        row_criticality       TYPE string,
        group_by              TYPE string_table,
        "every @UI.selectionPresentationVariant
        sel_pres_variants TYPE ty_t_sel_pres_variant,
        "added 2026-10, third round (object page): the entries whose value
        "is an association path - a MultiInput of the child's values
        path_fields       TYPE ty_t_path_field,
        "added 2026-12: a collective value help (@ObjectModel.
        "collectiveValueHelp.for.element, upper case; * by its
        "modelingPattern alone) - the value help definitions of that element
        "are the value helps to choose from
        collective_for    TYPE string,
      END OF ty_s_entity_info.

    "======= READING TYPES (added 2026-10, third round) =======

    " one line of a range - the shape of IF_RAP_QUERY_FILTER's ranges
    TYPES:
      BEGIN OF ty_s_range_option,
        sign   TYPE c LENGTH 1,
        option TYPE c LENGTH 2,
        low    TYPE string,
        high   TYPE string,
      END OF ty_s_range_option.

    TYPES ty_t_range_option TYPE STANDARD TABLE OF ty_s_range_option WITH EMPTY KEY.

    TYPES:
      BEGIN OF ty_s_name_range,
        name  TYPE string,
        range TYPE ty_t_range_option,
      END OF ty_s_name_range.

    TYPES ty_t_name_range TYPE STANDARD TABLE OF ty_s_name_range WITH EMPTY KEY.

    " what a query provider is asked for (build_query_filter): the filter
    " as ABAP SQL and as ranges, and the free-text search apart from it
    TYPES:
      BEGIN OF ty_s_query_filter,
        "the WHERE without the search, host variables as literals
        sql       TYPE string,
        ranges    TYPE ty_t_name_range,
        "the filter is no AND of one range per field - get_as_ranges raises
        no_ranges TYPE abap_bool,
        "the search term (* as wildcard), from build_search_condition's part
        search    TYPE string,
      END OF ty_s_query_filter.

    " a virtual element and the classes of its SADL exits
    TYPES:
      BEGIN OF ty_s_virtual_element,
        name         TYPE string,
        calc_class   TYPE string,
        sort_class   TYPE string,
        filter_class TYPE string,
      END OF ty_s_virtual_element.

    TYPES ty_t_virtual_element TYPE STANDARD TABLE OF ty_s_virtual_element WITH EMPTY KEY.

    " how the rows of an entity are read (get_read_info): through a query
    " provider (a custom entity), or by ABAP SQL with the virtual elements
    " calculated afterwards
    TYPES:
      BEGIN OF ty_s_read_info,
        query_class      TYPE string,
        virtual_elements TYPE ty_t_virtual_element,
      END OF ty_s_read_info.

    " one group of aggregate_rows
    TYPES:
      BEGIN OF ty_s_aggregate,
        group_key TYPE string,
        value     TYPE decfloat34,
        row_count TYPE int8,
      END OF ty_s_aggregate.

    TYPES ty_t_aggregate TYPE STANDARD TABLE OF ty_s_aggregate WITH EMPTY KEY.

    "======= RAP BEHAVIOUR TYPES (added 2026-10, third round) =======

    " the control of one field as GET PERMISSIONS answers it - static
    " (field ( readonly ), readonly : update, mandatory : create) and
    " instance feature control alike
    TYPES:
      BEGIN OF ty_s_perm_field,
        name             TYPE string,
        read_only        TYPE abap_bool,
        read_only_update TYPE abap_bool,
        mandatory        TYPE abap_bool,
        mandatory_create TYPE abap_bool,
      END OF ty_s_perm_field.

    TYPES ty_t_perm_field TYPE STANDARD TABLE OF ty_s_perm_field WITH EMPTY KEY.

    " one action or association (create by association) - enabled is
    " abap_false when it is disabled or unauthorized
    TYPES:
      BEGIN OF ty_s_perm_op,
        name    TYPE string,
        enabled TYPE abap_bool,
      END OF ty_s_perm_op.

    TYPES ty_t_perm_op TYPE STANDARD TABLE OF ty_s_perm_op WITH EMPTY KEY.

    " the permissions of the entity (global) or of one instance (its keys)
    TYPES:
      BEGIN OF ty_s_perm_set,
        keys         TYPE ty_t_name_value,
        can_create   TYPE abap_bool,
        can_update   TYPE abap_bool,
        can_delete   TYPE abap_bool,
        actions      TYPE ty_t_perm_op,
        associations TYPE ty_t_perm_op,
        fields       TYPE ty_t_perm_field,
      END OF ty_s_perm_set.

    TYPES ty_t_perm_set TYPE STANDARD TABLE OF ty_s_perm_set WITH EMPTY KEY.

    " what GET PERMISSIONS answered - answered is abap_false when it could
    " not be asked (no RAP, the statement's class did not activate), and
    " then everything the derived types offer is allowed
    TYPES:
      BEGIN OF ty_s_permissions,
        answered  TYPE abap_bool,
        global    TYPE ty_s_perm_set,
        instances TYPE ty_t_perm_set,
      END OF ty_s_permissions.

    " how a field is shown in edit mode (get_field_control)
    TYPES:
      BEGIN OF ty_s_field_control,
        read_only TYPE abap_bool,
        mandatory TYPE abap_bool,
      END OF ty_s_field_control.

    " the draft of a record: state OWN (the user's), LOCKED (another
    " user's, user names who) or empty (none)
    TYPES:
      BEGIN OF ty_s_draft_status,
        state TYPE string,
        user  TYPE string,
      END OF ty_s_draft_status.

    " the values of the editing status filter of a draft business object
    CONSTANTS:
      BEGIN OF cs_editing_status,
        all       TYPE string VALUE `ALL`,
        own_draft TYPE string VALUE `OWN`,
        locked    TYPE string VALUE `LOCKED`,
        unchanged TYPE string VALUE `UNCHANGED`,
      END OF cs_editing_status.

    "======= MESSAGES, FILES, NAVIGATION (added 2026-10, third round) =======

    " one message of a write, as RAP reported it - what
    " z2ui5_cl_rap_floorplan=>ty_s_message is
    TYPES:
      BEGIN OF ty_s_message,
        text   TYPE string,
        "error, warning, success or information
        type   TYPE string,
        "the fields the message is about (%element)
        fields TYPE string_table,
        "the entity the message is about - empty for a message of %other
        target TYPE string,
      END OF ty_s_message.

    TYPES ty_t_message TYPE STANDARD TABLE OF ty_s_message WITH EMPTY KEY.

    " one entry of a sap.m.MessageView (get_message_items)
    TYPES:
      BEGIN OF ty_s_message_item,
        "a sap.ui.core.MessageType: Error, Warning, Success, Information
        type        TYPE string,
        title       TYPE string,
        "the labels of the fields the message is about
        subtitle    TYPE string,
        description TYPE string,
        "the entity - the view groups by it when there are several
        group_name  TYPE string,
      END OF ty_s_message_item.

    TYPES ty_t_message_item TYPE STANDARD TABLE OF ty_s_message_item WITH EMPTY KEY.

    " how messages are shown (get_message_display): nothing, a toast (only
    " success and information), a message box (one message about no field
    " and no entity) or a message view in a dialog (every other case)
    CONSTANTS:
      BEGIN OF cs_message_display,
        none  TYPE string VALUE ``,
        toast TYPE string VALUE `TOAST`,
        box   TYPE string VALUE `BOX`,
        view  TYPE string VALUE `VIEW`,
      END OF cs_message_display.

    " a file the user uploaded, or one to download (parse_data_uri)
    TYPES:
      BEGIN OF ty_s_file,
        mime_type TYPE string,
        file_name TYPE string,
        content   TYPE xstring,
      END OF ty_s_file.

    " why an uploaded file is refused (check_file) - ok is empty
    CONSTANTS:
      BEGIN OF cs_file_check,
        ok        TYPE string VALUE ``,
        empty     TYPE string VALUE `EMPTY`,
        too_large TYPE string VALUE `TOO_LARGE`,
        type      TYPE string VALUE `TYPE`,
      END OF cs_file_check.

    "======= PUBLIC METHODS =======

    "! Read full metadata for a CDS entity (abstract entity, view entity, etc.)
    CLASS-METHODS read_entity
      IMPORTING
        entity_name   TYPE clike
      RETURNING
        VALUE(result) TYPE ty_s_entity_info.

    "! Read entity-level annotations only (no field details).
    "! Deprecated (2026-11): no caller - use read_entity( ); removed in a
    "! later release
    CLASS-METHODS read_entity_annotations
      IMPORTING
        entity_name   TYPE clike
      RETURNING
        VALUE(result) TYPE ty_s_entity_info.

    "! Read annotations for a single field.
    "! Deprecated (2026-11): no caller - use read_raw_annotations( ) or
    "! read_entity( ); removed in a later release
    CLASS-METHODS read_field_annotations
      IMPORTING
        entity_name   TYPE clike
        field_name    TYPE clike
      RETURNING
        VALUE(result) TYPE ty_t_annotation.

    "! Check if a CDS entity has sizeCategory #XS
    CLASS-METHODS is_size_category_xs
      IMPORTING
        entity_name   TYPE clike
      RETURNING
        VALUE(result) TYPE abap_bool.

    "! every field of key_fields is named in params (case does not matter)
    "! - parameters that identify one record, not a filter; false without
    "! key fields (added 2026-11)
    CLASS-METHODS names_every_key
      IMPORTING
        key_fields    TYPE string_table
        params        TYPE ty_t_name_value
      RETURNING
        VALUE(result) TYPE abap_bool.

    "! Get list of key fields for an entity - the DDIC keys, else the
    "! elements of @ObjectModel.semanticKey
    CLASS-METHODS get_key_fields
      IMPORTING
        entity_name   TYPE clike
      RETURNING
        VALUE(result) TYPE string_table.

    "! Get all annotations for an entity (raw key-value pairs).
    "! Deprecated (2026-11): no caller - use read_raw_annotations( );
    "! removed in a later release
    CLASS-METHODS get_all_annotations
      IMPORTING
        entity_name   TYPE clike
      RETURNING
        VALUE(result) TYPE ty_t_annotation.

    "! Every annotation of an entity and its elements, metadata extensions
    "! included where the release supports it
    CLASS-METHODS read_raw_annotations
      IMPORTING
        entity_name   TYPE clike
      RETURNING
        VALUE(result) TYPE ty_s_raw_annotations.

    "! Interpret raw annotations into cs_entity. cs_entity-fields must already
    "! hold one row per element (read_entity fills them from RTTI); elements
    "! without a row are ignored, except for @UI.facet, which is collected
    "! from every element. Needs no system - the unit tests drive it.
    CLASS-METHODS apply_annotations
      IMPORTING
        it_entity   TYPE ty_t_annotation
        it_elements TYPE ty_t_element_annotation
      CHANGING
        cs_entity   TYPE ty_s_entity_info.

    "! The WHERE condition (ABAP SQL) for the user's filter text on one field:
    "!   abc     contains (text fields) / equals (other types)
    "!   a*c     pattern             =abc   equals
    "!   !abc    not                 a..z   between
    "!   &gt;x &gt;=x &lt;x &lt;=x       compare
    "!   several of them separated by ; are ORed
    "! Values become literals of the field's type with their quotes doubled,
    "! and a LIKE escapes the user's own % and _ - the field name comes from
    "! the metadata, never from the user.
    "! exact = abap_true: value is one literal - no ;, no operator, no
    "! pattern (added 2026-11: a value that contains ; or .. compared
    "! exactly); an initial one is the empty field
    CLASS-METHODS build_filter_condition
      IMPORTING
        is_field      TYPE ty_s_field_info
        value         TYPE string
        exact         TYPE abap_bool DEFAULT abap_false
      RETURNING
        VALUE(result) TYPE string.

    "! The WHERE condition of a free-text search over the text fields of
    "! it_fields - the @Search.defaultSearchElement ones when there are any,
    "! else every visible one - case-insensitive, * as wildcard
    CLASS-METHODS build_search_condition
      IMPORTING
        it_fields     TYPE ty_t_field_info
        search        TYPE string
      RETURNING
        VALUE(result) TYPE string.

    "! The WHERE condition (ABAP SQL) of a @UI.selectionVariant filter
    "! string: conditions "Field OP Value" joined with AND and OR, grouped
    "! with parentheses (AND binds stronger than OR), OP one of EQ NE GT GE
    "! LT LE (or = &lt;&gt; &gt; &gt;= &lt; &lt;=), the value optionally in
    "! quotes. Empty when the string names a field that it_fields does not
    "! have, an operator it does not know or its parentheses do not match -
    "! a variant that cannot be read restricts nothing wrongly
    CLASS-METHODS selection_filter_to_where
      IMPORTING
        filter        TYPE string
        it_fields     TYPE ty_t_field_info
      RETURNING
        VALUE(result) TYPE string.

    "! The sap.m.ButtonType of an action button by its criticality: 3 or
    "! #POSITIVE Accept, 1 or #NEGATIVE Reject, 2 or #CRITICAL Emphasized,
    "! anything else Default
    CLASS-METHODS criticality_button_type
      IMPORTING
        criticality   TYPE clike
      RETURNING
        VALUE(result) TYPE string.

    "! Whether an action is static, by the components of a line of its
    "! derived type \ACTION=...\TYPE=IMPORTING: an instance action carries
    "! %CID_REF and the instance's key (%KEY, %TKY, %PKY), a static one does
    "! not - it runs without rows, with only %CID and %PARAM
    CLASS-METHODS is_static_action_line
      IMPORTING
        components    TYPE string_table
      RETURNING
        VALUE(result) TYPE abap_bool.

    "! The criticality (1 negative, 2 critical, 3 positive, 0 neutral) of a
    "! value by @UI.dataPoint.criticalityCalculation
    CLASS-METHODS criticality_by_calculation
      IMPORTING
        value         TYPE decfloat34
        is_calc       TYPE ty_s_crit_calc
      RETURNING
        VALUE(result) TYPE i.

    "! A criticality calculation with the thresholds its *ValueElement
    "! fields hold in row (a record of the field's entity) - the form
    "! criticality_by_calculation reads (added 2026-12)
    CLASS-METHODS resolve_crit_calc
      IMPORTING
        is_calc       TYPE ty_s_crit_calc
        row           TYPE any
      RETURNING
        VALUE(result) TYPE ty_s_crit_calc.

    "! The CDS entity a type was derived from: the entity of a derived
    "! type (\BDEF=...\ENTITY=...), e.g. the STRUCTURE FOR HIERARCHY of a
    "! deep action parameter, else relative_name. A type of an action
    "! (\ACTION=) is the acting entity's, never the parameter's - then
    "! relative_name as well (added 2026-12)
    CLASS-METHODS entity_of_type
      IMPORTING
        absolute_name TYPE string
        relative_name TYPE string
      RETURNING
        VALUE(result) TYPE string.

    "! The side effects { } of the behavior for entity_name in a BDEF
    "! source (added 2026-12) - with use_base when the source (a
    "! projection) says use side effects
    CLASS-METHODS parse_side_effects
      IMPORTING
        source        TYPE string
        entity_name   TYPE string
      RETURNING
        VALUE(result) TYPE ty_s_bdef_side_effects.

    "! The side effects of entity_name, whose behavior is in the BDEF bdef:
    "! its own, and for a projection that uses them those of its base
    "! (the BDEF of the projection's base, the behavior of the entity's
    "! base). Empty where the BDEF source cannot be read (ABAP Cloud, no
    "! ADT) - then the extension names them (added 2026-12)
    CLASS-METHODS read_side_effects
      IMPORTING
        bdef          TYPE string
        entity_name   TYPE string
      RETURNING
        VALUE(result) TYPE ty_t_side_effect.

    "! the source of a BDEF, read once per BDEF - empty when it cannot be
    "! read (z2ui5_cl_rap_platform=>read_bdef_source; added 2026-12)
    CLASS-METHODS read_bdef_source
      IMPORTING
        bdef          TYPE string
      RETURNING
        VALUE(result) TYPE string.

    "! The associations of a CDS entity with their targets and ON
    "! conditions - read from its DDL source (DDDDLSRC), completed from the
    "! entity a projection is defined on and, for a composition, from the
    "! child's association to parent. Empty when the source cannot be read;
    "! z2ui5_if_rap_ext~resolve_association still decides first
    CLASS-METHODS read_associations
      IMPORTING
        entity_name   TYPE clike
      RETURNING
        VALUE(result) TYPE ty_t_association.

    "! The associations a DDL source declares: association [..] to X as _A
    "! on ..., association to parent X as _A on ..., composition [..] of X
    "! as _A, the 7.58 forms with of many to one, and in a projection
    "! _A : redirected to [composition child | parent] X. Comments are
    "! skipped. Needs no system - the unit tests drive it
    CLASS-METHODS parse_ddl_associations
      IMPORTING
        source        TYPE string
      RETURNING
        VALUE(result) TYPE ty_s_ddl_associations.

    "! A projection inherits the associations of its base that it exposes:
    "! one it does not redirect keeps the base's target, one it redirects
    "! keeps its own target and takes what it lacks (the ON condition, the
    "! kind) from the base. it_exposed empty: every association of the base
    CLASS-METHODS merge_base_associations
      IMPORTING
        it_base    TYPE ty_t_association
        it_exposed TYPE string_table OPTIONAL
      CHANGING
        ct_assoc   TYPE ty_t_association.

    "! The ON condition of a composition, seen from the parent: the child's
    "! association to parent (target = parent) turned around
    CLASS-METHODS get_parent_conditions
      IMPORTING
        it_child_assoc TYPE ty_t_association
        parent         TYPE clike
      RETURNING
        VALUE(result)  TYPE ty_t_assoc_condition.

    "! align ABAP and JSON model representations of a key value: dates
    "! (2024-01-15), times (12:30:00), padding
    CLASS-METHODS normalize_value
      IMPORTING
        val           TYPE string
      RETURNING
        VALUE(result) TYPE string.

    "! the components of structure that values names (any case) set from
    "! the text form a row, an event or a URL carries: a date or time as
    "! the JSON model writes it (2024-01-15), a RAW as hex digits, a UUID
    "! with its dashes (normalize_value); a value that does not fit leaves
    "! the component initial (added 2026-11 - the host of a key condition
    "! and the keys of an EML instance)
    CLASS-METHODS set_fields_from_text
      IMPORTING
        values    TYPE ty_t_name_value
      CHANGING
        structure TYPE data.

    "! The rows of data (a table) as CSV: a header line with the labels of
    "! it_fields, then one line per row with the values of those fields -
    "! separated by ;, every value in double quotes (doubled inside), dates
    "! as 2024-01-15, lines ended by CR LF. What spreadsheets open as a table
    CLASS-METHODS to_csv
      IMPORTING
        data          TYPE REF TO data
        it_fields     TYPE ty_t_field_info
      RETURNING
        VALUE(result) TYPE string.

    "! The rows of data (a table) as a PDF document (added 2026-12): A4
    "! landscape, title on top, a header line with the labels of it_fields
    "! on every page, one line per row with the values of those fields (as
    "! to_csv writes them; numbers right-aligned, a value too long for its
    "! column cut with an ellipsis), the page number at the bottom.
    "! Helvetica in WinAnsiEncoding - a character it does not have is a ?.
    "! The document is ASCII text: to_utf8 gives its bytes
    CLASS-METHODS to_pdf
      IMPORTING
        data          TYPE REF TO data
        it_fields     TYPE ty_t_field_info
        title         TYPE string OPTIONAL
      RETURNING
        VALUE(result) TYPE string.

    "! val as UTF-8 bytes, with the byte order mark when bom is set - so a
    "! spreadsheet reads umlauts right
    CLASS-METHODS to_utf8
      IMPORTING
        val           TYPE string
        bom           TYPE abap_bool DEFAULT abap_false
      RETURNING
        VALUE(result) TYPE xstring.

    "! val in Base64 (RFC 4648, with padding)
    CLASS-METHODS base64_encode
      IMPORTING
        val           TYPE xstring
      RETURNING
        VALUE(result) TYPE string.

    "! val percent-encoded for a URL query (UTF-8; letters, digits and
    "! - _ . ~ stay as they are)
    CLASS-METHODS url_encode
      IMPORTING
        val           TYPE clike
      RETURNING
        VALUE(result) TYPE string.

    "! a percent-encoded URL component as text (UTF-8; + is a blank)
    CLASS-METHODS url_decode
      IMPORTING
        val           TYPE clike
      RETURNING
        VALUE(result) TYPE string.

    "! the parameters of a URL query (?a=1&b=2), names and values decoded
    CLASS-METHODS parse_url_query
      IMPORTING
        query         TYPE clike
      RETURNING
        VALUE(result) TYPE ty_t_name_value.

    "! val as the content of a JSON string - quotes, backslashes and control
    "! characters escaped
    CLASS-METHODS json_escape
      IMPORTING
        val           TYPE clike
      RETURNING
        VALUE(result) TYPE string.

    "! How the rows of an entity are read: the query provider of a custom
    "! entity and the virtual elements with their SADL exit classes - from
    "! the annotations, which are cached for the session
    CLASS-METHODS get_read_info
      IMPORTING
        entity_name   TYPE clike
      RETURNING
        VALUE(result) TYPE ty_s_read_info.

    "! get_read_info on raw annotations - needs no system
    CLASS-METHODS parse_read_info
      IMPORTING
        it_entity     TYPE ty_t_annotation
        it_elements   TYPE ty_t_element_annotation
      RETURNING
        VALUE(result) TYPE ty_s_read_info.

    "! A WHERE condition (ABAP SQL, as the floorplans build it) as a query
    "! provider is asked for it: the free-text search part
    "! (build_search_condition) apart, the rest as one ABAP SQL string with
    "! the host variables (@&lt;LS_HOST&gt;-name, see host_values) as
    "! literals, and - where the rest is an AND of conditions on one field
    "! each - as ranges (EQ NE LT LE GT GE BT, CP for a LIKE, E for a NOT).
    "! A condition no range can hold (an OR over two fields, a function, a
    "! field twice) sets no_ranges
    CLASS-METHODS build_query_filter
      IMPORTING
        where         TYPE string
        host_values   TYPE ty_t_name_value OPTIONAL
      RETURNING
        VALUE(result) TYPE ty_s_query_filter.

    "! an ABAP SQL ORDER BY list (`A DESCENDING, B`) as sort criteria
    CLASS-METHODS parse_order_by
      IMPORTING
        order_by      TYPE string
      RETURNING
        VALUE(result) TYPE ty_t_sort.

    "! sort criteria as an ABAP SQL ORDER BY list
    CLASS-METHODS order_by_to_string
      IMPORTING
        it_sort       TYPE ty_t_sort
      RETURNING
        VALUE(result) TYPE string.

    "! where without its AND-ed conditions that name one of fields - what
    "! ABAP SQL cannot evaluate for a virtual element
    CLASS-METHODS remove_where_fields
      IMPORTING
        where         TYPE string
        fields        TYPE string_table
      RETURNING
        VALUE(result) TYPE string.

    "! The ORDER BY of a read the user does not sort (added 2026-11): first
    "! (a value help's element), the sort of the entity's presentation
    "! variant, then every key - a stable order, so UP TO n ROWS reads the
    "! same n rows each time. Only fields the entity has; no STRING, no
    "! virtual element
    CLASS-METHODS get_default_order_by
      IMPORTING
        is_entity     TYPE ty_s_entity_info
        first         TYPE string OPTIONAL
      RETURNING
        VALUE(result) TYPE string.

    "! a field the user may sort by: no STRING or RAW, and a virtual
    "! element only with @ObjectModel.sort.transformedBy
    CLASS-METHODS is_sortable
      IMPORTING
        is_field      TYPE ty_s_field_info
      RETURNING
        VALUE(result) TYPE abap_bool.

    "! a field the user may filter by: no virtual element - a filter
    "! transformation (@ObjectModel.filter.transformedBy) is not called
    CLASS-METHODS is_filterable
      IMPORTING
        is_field      TYPE ty_s_field_info
      RETURNING
        VALUE(result) TYPE abap_bool.

    "! The rows of data (a table) grouped by the component group_by (none:
    "! one group), with method (SUM AVG MIN MAX COUNT, and COUNT_DISTINCT
    "! - the different values) over the component measure - sorted by the
    "! group's key. What a custom entity's
    "! aggregates are computed with, as ABAP SQL cannot read it
    CLASS-METHODS aggregate_rows
      IMPORTING
        data          TYPE REF TO data
        group_by      TYPE string OPTIONAL
        measure       TYPE string OPTIONAL
        method        TYPE string DEFAULT `SUM`
      RETURNING
        VALUE(result) TYPE ty_t_aggregate.

    "! One field permission of GET PERMISSIONS (IF_ABAP_BEHV=>PERM-F,
    "! as an integer): mandatory 1, read-only 2, mandatory on create 16,
    "! read-only on update 32 - the flags combine (added 2026-10, third
    "! round)
    CLASS-METHODS decode_field_permission
      IMPORTING
        name          TYPE string
        value         TYPE i
      RETURNING
        VALUE(result) TYPE ty_s_perm_field.

    "! an operation permission (IF_ABAP_BEHV=>PERM-O, as an integer):
    "! enabled is 0, disabled 1, unauthorized 2
    CLASS-METHODS is_operation_enabled
      IMPORTING
        value         TYPE i
      RETURNING
        VALUE(result) TYPE abap_bool.

    "! the absolute names a BDEF derived type of GET PERMISSIONS may have
    "! - kind KEY (TABLE FOR PERMISSIONS KEY), REQUEST or RESULT (the
    "! STRUCTURE FOR PERMISSIONS ones), in the order they are tried. The
    "! names are not documented for these types; the forms follow those
    "! of READ (READ_I, READ_R) - see docs/system-test.md
    CLASS-METHODS get_permission_type_names
      IMPORTING
        bdef          TYPE string
        entity_name   TYPE string
        kind          TYPE string
      RETURNING
        VALUE(result) TYPE string_table.

    "! the permissions of the instance of keys: the global ones combined
    "! with the instance's - an operation is allowed when both allow it,
    "! a field read-only or mandatory when either says so. Not answered:
    "! everything is allowed
    CLASS-METHODS get_instance_permissions
      IMPORTING
        is_permissions TYPE ty_s_permissions
        keys           TYPE ty_t_name_value OPTIONAL
      RETURNING
        VALUE(result)  TYPE ty_s_perm_set.

    "! the operation name of ops is enabled - one that is not listed is
    CLASS-METHODS is_permitted
      IMPORTING
        ops           TYPE ty_t_perm_op
        name          TYPE string
      RETURNING
        VALUE(result) TYPE abap_bool.

    "! how is_field is edited: read-only by @ObjectModel.readOnly, by the
    "! field control of it_perm_fields (static and instance) and as a key
    "! outside a create - on create a key that the business object numbers
    "! (read-only by its field control, or a UUID) is read-only too;
    "! mandatory by the annotation and the field control, never when
    "! read-only
    CLASS-METHODS get_field_control
      IMPORTING
        is_field       TYPE ty_s_field_info
        it_perm_fields TYPE ty_t_perm_field OPTIONAL
        is_create      TYPE abap_bool DEFAULT abap_false
      RETURNING
        VALUE(result)  TYPE ty_s_field_control.

    "! the draft status of a record: none without a draft, the user's own
    "! when owner (who changed the draft last) is user or unknown, else
    "! locked by owner
    CLASS-METHODS get_draft_status
      IMPORTING
        has_draft     TYPE abap_bool
        owner         TYPE string OPTIONAL
        user          TYPE string
      RETURNING
        VALUE(result) TYPE ty_s_draft_status.

    "! a record of draft status state is shown by the editing status filter
    "! value filter (cs_editing_status; empty is ALL)
    CLASS-METHODS matches_editing_status
      IMPORTING
        filter        TYPE string
        state         TYPE string
      RETURNING
        VALUE(result) TYPE abap_bool.

    "! the field an optimistic check compares before an update: the local
    "! instance last changed time (@Semantics.systemDateTime
    "! .localInstanceLastChangedAt), else the last changed time - what a
    "! BDEF names as etag master in practice. Empty when there is neither
    CLASS-METHODS get_etag_field
      IMPORTING
        it_fields     TYPE ty_t_field_info
      RETURNING
        VALUE(result) TYPE string.

    "! Remove one pair of enclosing single quotes and surrounding blanks
    CLASS-METHODS strip_quotes
      IMPORTING
        val           TYPE string
      RETURNING
        VALUE(result) TYPE string.

    "! The messages as they are shown: the type in lower case (error,
    "! warning, success, information - anything else is an error), no
    "! empty text, each text and type once, and no success message when
    "! there is an error - the success of a step does not count when the
    "! request failed (added 2026-10, third round)
    CLASS-METHODS prepare_messages
      IMPORTING
        messages      TYPE ty_t_message
      RETURNING
        VALUE(result) TYPE ty_t_message.

    "! how prepared messages are shown (cs_message_display): a toast when
    "! all of them are success or information, a message box for a single
    "! message about no field and no entity (a refusal of the floorplan
    "! itself), else a message view that lists each message with its type,
    "! fields and entity
    CLASS-METHODS get_message_display
      IMPORTING
        messages      TYPE ty_t_message
      RETURNING
        VALUE(result) TYPE string.

    "! the entries of a sap.m.MessageView: the text as title, the labels of
    "! its fields (it_fields, else the field names) as subtitle, the entity
    "! as group, the type as sap.ui.core.MessageType
    CLASS-METHODS get_message_items
      IMPORTING
        messages      TYPE ty_t_message
        it_fields     TYPE ty_t_field_info OPTIONAL
      RETURNING
        VALUE(result) TYPE ty_t_message_item.

    "! A data URI (data:image/png;base64,....) as a file: its MIME type -
    "! taken from file_name when the URI names none or only
    "! application/octet-stream - and its content. Empty when the URI is
    "! none
    CLASS-METHODS parse_data_uri
      IMPORTING
        uri           TYPE string
        file_name     TYPE string OPTIONAL
      RETURNING
        VALUE(result) TYPE ty_s_file.

    "! content as a data URI of mime_type (application/octet-stream when
    "! empty) - what the browser downloads
    CLASS-METHODS to_data_uri
      IMPORTING
        content       TYPE xstring
        mime_type     TYPE string OPTIONAL
      RETURNING
        VALUE(result) TYPE string.

    "! val decoded from Base64 (RFC 4648; blanks and line breaks skipped)
    CLASS-METHODS base64_decode
      IMPORTING
        val           TYPE string
      RETURNING
        VALUE(result) TYPE xstring.

    "! the MIME type of a file name by its extension - empty when unknown
    CLASS-METHODS mime_from_file_name
      IMPORTING
        file_name     TYPE string
      RETURNING
        VALUE(result) TYPE string.

    "! the file name of a path as a browser hands it over (C:\fakepath\a.png,
    "! /home/me/a.png): its last part after a slash or a backslash
    CLASS-METHODS file_name_of_path
      IMPORTING
        path          TYPE string
      RETURNING
        VALUE(result) TYPE string.

    "! mime_type is one of accepted (@Semantics.largeObject
    "! .acceptableMimeTypes): equal, or of the group of an entry with *
    "! (image/*, */*), case-insensitive. Nothing accepted: every type
    CLASS-METHODS is_mime_type_accepted
      IMPORTING
        mime_type     TYPE string
        accepted      TYPE string_table
      RETURNING
        VALUE(result) TYPE abap_bool.

    "! why a file is refused (cs_file_check): it is empty, larger than
    "! max_size bytes (0: no limit), or not of an accepted type - ok when
    "! it is none of these
    CLASS-METHODS check_file
      IMPORTING
        file          TYPE ty_s_file
        accepted      TYPE string_table OPTIONAL
        max_size      TYPE i DEFAULT 0
      RETURNING
        VALUE(result) TYPE string.

    "! the file extensions of accepted (png,jpg,jpeg) - what the browser's
    "! file dialog offers. Empty, so every file is offered, when a type has
    "! a * or no known extension; the server checks the type anyway
    CLASS-METHODS get_file_extensions
      IMPORTING
        accepted      TYPE string_table
      RETURNING
        VALUE(result) TYPE string.

    "! The inbound parameters of a navigation that name a field of
    "! it_fields - case-insensitive, by the field's name; the name becomes
    "! the field's, a parameter that names none, a virtual element or a
    "! file is left out, and of a field named twice the first value counts.
    "! What z2ui5_cl_rap_start hands a list report as filter values
    CLASS-METHODS match_inbound_parameters
      IMPORTING
        params        TYPE ty_t_name_value
        it_fields     TYPE ty_t_field_info
      RETURNING
        VALUE(result) TYPE ty_t_name_value.

    "! the files (@Semantics.largeObject fields of it_fields) of every row
    "! of data (a table) cleared - a list does not send them to the browser;
    "! the object page reads its record again with them
    CLASS-METHODS clear_large_objects
      IMPORTING
        data      TYPE REF TO data
        it_fields TYPE ty_t_field_info.

    "======= FILTER BAR, TABLE, DISPLAY (added 2026-10, third round) =======

    "! the conditions of the "define conditions" dialog in the filter
    "! syntax (build_filter_condition): EQ =a, NE !=a, BT a..b, GT >a, GE
    "! >=a, LT &lt;a, LE &lt;=a, contains *a*, starts with a*, ends with *a,
    "! empty =; an excluding condition is prefixed with ! - several are
    "! separated by ;. A condition without a value is left out
    CLASS-METHODS conditions_to_filter
      IMPORTING
        conditions    TYPE ty_t_condition
      RETURNING
        VALUE(result) TYPE string.

    "! a filter value read back into conditions - the dialog shows what the
    "! filter has; a value without an operator is "contains" for a text
    "! field (is_field), "equals" for every other
    CLASS-METHODS filter_to_conditions
      IMPORTING
        value         TYPE string
        is_field      TYPE ty_s_field_info OPTIONAL
      RETURNING
        VALUE(result) TYPE ty_t_condition.

    "! the parts of a filter value (separated by ;), without blanks around
    "! and without empty ones - the tokens of a MultiInput
    CLASS-METHODS split_filter_value
      IMPORTING
        value         TYPE string
      RETURNING
        VALUE(result) TYPE string_table.

    "! the control of is_field in the filter bar (cs_filter_control): a
    "! list for a boolean, a field with fixed values or a dropdown value
    "! help; a date picker for a date of a single value, else a date range;
    "! a MultiInput with tokens for a field with a value help that takes
    "! several values; an input with the filter syntax for every other
    CLASS-METHODS get_filter_control
      IMPORTING
        is_field      TYPE ty_s_field_info
      RETURNING
        VALUE(result) TYPE string.

    "! the entries of a list filter (get_filter_control LIST): the empty
    "! one (every row), then Yes (=X) and No (=) for a boolean or a filter
    "! value per fixed value - name the filter value, value its text
    CLASS-METHODS get_filter_list
      IMPORTING
        is_field      TYPE ty_s_field_info
        yes           TYPE string
        no            TYPE string
      RETURNING
        VALUE(result) TYPE ty_t_name_value.

    "! a selection variant as filter values: its selectOptions, and of its
    "! filter string every comparison of an AND of single comparisons - what
    "! cannot be written as a filter value (an OR, parentheses) is where,
    "! for the list to apply as it is
    CLASS-METHODS selection_variant_filters
      IMPORTING
        is_variant TYPE ty_s_selection_variant
        it_fields  TYPE ty_t_field_info
      EXPORTING
        filters    TYPE ty_t_name_value
        where      TYPE string.

    "! the WHERE of a selection variant: its filter string and its
    "! selectOptions - a worklist tab
    CLASS-METHODS selection_variant_where
      IMPORTING
        is_variant    TYPE ty_s_selection_variant
        it_fields     TYPE ty_t_field_info
      RETURNING
        VALUE(result) TYPE string.

    "! the visible fields of the @UI.fieldGroup qualifier by their position
    "! in it - field_group_pos is that position (added 2026-11)
    CLASS-METHODS get_field_group_fields
      IMPORTING
        it_fields     TYPE ty_t_field_info
        qualifier     TYPE string
      RETURNING
        VALUE(result) TYPE ty_t_field_info.

    "! the columns of the @UI.lineItem of qualifier, by position: every
    "! field with an entry of it, line_item_pos, label, importance,
    "! criticality and the rest taken from that entry. No qualifier: the
    "! unqualified columns as they are
    CLASS-METHODS get_line_item_columns
      IMPORTING
        it_fields     TYPE ty_t_field_info
        qualifier     TYPE string OPTIONAL
      RETURNING
        VALUE(result) TYPE ty_t_field_info.

    "! a URL a record holds may be a link's target: not empty and not a
    "! script (javascript:, vbscript:, data:) - a link is a click away from
    "! running it (since 2026-12)
    CLASS-METHODS is_safe_url
      IMPORTING
        url           TYPE string
      RETURNING
        VALUE(result) TYPE abap_bool.

    "! a criticality as its number: #NEGATIVE 1, #CRITICAL 2, #POSITIVE 3,
    "! #INFORMATION 5, #NEUTRAL 0 - a number stays; empty for anything else
    "! (since 2026-12)
    CLASS-METHODS criticality_level
      IMPORTING
        val           TYPE string
      RETURNING
        VALUE(result) TYPE string.

    "! the criticality @UI.valueCriticality gives value: its number, empty
    "! when none names it (since 2026-12)
    CLASS-METHODS get_value_criticality
      IMPORTING
        it_values     TYPE ty_t_name_value
        value         TYPE string
      RETURNING
        VALUE(result) TYPE string.

    "! the binding that maps a criticality field (0-3, 5) to what kind
    "! needs: STATE a sap.ui.core.ValueState (5 Information), ICON the icon
    "! of the criticality, HIGHLIGHT a row's highlight (a MessageType),
    "! COLOR a sap.m.ValueColor of a micro chart (added 2026-12) - a
    "! criticality given as a number is the literal itself
    CLASS-METHODS criticality_binding
      IMPORTING
        criticality   TYPE string
        kind          TYPE string DEFAULT `STATE`
      RETURNING
        VALUE(result) TYPE string.

    "! an association path as an entry's value names it ('_Tags.TagId'):
    "! path, association and element, upper case - initial when val is no
    "! path of one association and one element (added 2026-10, third
    "! round, like the methods below up to order_sections)
    CLASS-METHODS parse_association_path
      IMPORTING
        val           TYPE string
      RETURNING
        VALUE(result) TYPE ty_s_path_field.

    "! the entries of @UI.lineItem, @UI.identification and @UI.fieldGroup in
    "! it_annos (the annotations of one element) whose value is an
    "! association path - a MultiInput of the child's values on the object
    "! page. An entry of an action or a navigation is none
    CLASS-METHODS parse_path_fields
      IMPORTING
        it_annos      TYPE ty_t_annotation
      RETURNING
        VALUE(result) TYPE ty_t_path_field.

    "! a change of field updates the draft at once: fields names it (case
    "! does not matter) or holds * (every field)
    CLASS-METHODS is_side_effect_field
      IMPORTING
        fields        TYPE string_table
        field         TYPE string
      RETURNING
        VALUE(result) TYPE abap_bool.

    "! the components of row whose value differs from the component of the
    "! same name of original (upper case) - a component original lacks is
    "! left out
    CLASS-METHODS get_changed_fields
      IMPORTING
        row           TYPE data
        original      TYPE data
      RETURNING
        VALUE(result) TYPE string_table.

    "! the administrative fields of it_fields (@Semantics.user.createdBy,
    "! .systemDateTime.createdAt, .user.lastChangedBy,
    "! .systemDateTime.lastChangedAt) in this order - what the object
    "! page's change information shows. The local last changed at is the
    "! business object's etag, no information for the user, and is left out
    CLASS-METHODS get_admin_fields
      IMPORTING
        it_fields     TYPE ty_t_field_info
      RETURNING
        VALUE(result) TYPE ty_t_field_info.

    "! the order of the sections: ids (the facet sections, in their order)
    "! with the custom sections placed before or after their anchor - one
    "! with no anchor, or an anchor not among ids, at the end, in the order
    "! given
    CLASS-METHODS order_sections
      IMPORTING
        ids           TYPE string_table
        custom        TYPE ty_t_custom_section
      RETURNING
        VALUE(result) TYPE ty_t_section_slot.

    "! the parameters of a navigation to a semantic object from row: the
    "! value of field under its own name, else of every binding
    "! (local_element) under the binding's element - empty when row lacks
    "! the field
    CLASS-METHODS get_navigation_params
      IMPORTING
        row           TYPE data
        bindings      TYPE ty_t_additional_binding
        field         TYPE string OPTIONAL
      RETURNING
        VALUE(result) TYPE ty_t_name_value.

    "! a column width as UI5 takes it (sap.ui.core.CSSSize): a number with
    "! px, rem, em or %, auto - a plain number is rem; anything else is
    "! empty, which UI5 would refuse and lose the whole view over
    CLASS-METHODS normalize_css_width
      IMPORTING
        val           TYPE string
      RETURNING
        VALUE(result) TYPE string.

    "======= TREE, ANALYTICS, COLUMN LAYOUT, FUZZY SEARCH =======
    "(added 2026-10, third round)

    " what happens to the children when a node of a tree is deleted
    " (ty_s_hierarchy-delete_mode): SUBTREE - they are deleted with it;
    " MOVE_UP - they get the node's parent; LEAF - only a node without
    " children can be deleted
    CONSTANTS:
      BEGIN OF cs_tree_delete,
        subtree TYPE string VALUE `SUBTREE`,
        move_up TYPE string VALUE `MOVE_UP`,
        leaf    TYPE string VALUE `LEAF`,
      END OF cs_tree_delete.

    " the hierarchy of an entity (get_hierarchy): the field that holds a
    " node's key and the one that holds its parent's, the association to
    " the parent, the CDS hierarchy (@OData.hierarchy.recursiveHierarchy)
    " with its source and start condition, the order of the siblings and
    " what a delete does to the children (cs_tree_delete)
    TYPES:
      BEGIN OF ty_s_hierarchy,
        node_field   TYPE string,
        parent_field TYPE string,
        parent_assoc TYPE string,
        name         TYPE string,
        source       TYPE string,
        start_where  TYPE string,
        order_by     TYPE ty_t_sort,
        delete_mode  TYPE string,
      END OF ty_s_hierarchy.

    " a node of a tree (build_tree): its key and its parent's, the index of
    " its row, its level (0 for a root), whether it has children, is shown
    " (every ancestor expanded) and is expanded
    TYPES:
      BEGIN OF ty_s_tree_node,
        key          TYPE string,
        parent       TYPE string,
        index        TYPE i,
        level        TYPE i,
        has_children TYPE abap_bool,
        visible      TYPE abap_bool,
        expanded     TYPE abap_bool,
      END OF ty_s_tree_node.

    TYPES ty_t_tree_node TYPE STANDARD TABLE OF ty_s_tree_node WITH EMPTY KEY.

    " the kind of a row of an analytical list (ZZROW_KIND): a row of the
    " entity, the header of a group with its subtotals, the grand total
    CONSTANTS:
      BEGIN OF cs_row_kind,
        detail TYPE string VALUE ``,
        group  TYPE string VALUE `GROUP`,
        total  TYPE string VALUE `TOTAL`,
      END OF cs_row_kind.

    " a field with @Aggregation.default and its method (SUM MIN MAX AVG
    " COUNT_DISTINCT)
    TYPES:
      BEGIN OF ty_s_aggregation,
        field  TYPE string,
        method TYPE string,
      END OF ty_s_aggregation.

    TYPES ty_t_aggregation TYPE STANDARD TABLE OF ty_s_aggregation WITH EMPTY KEY.

    "! The hierarchy of an entity, from its annotations: the parent and
    "! child fields of the parent child hierarchy annotation (recurse
    "! parent and child, or recurseBy an association, and its
    "! siblingsOrder), the association of the object model's hierarchy
    "! annotation, the name of the recursive hierarchy of the OData
    "! annotation, else the association of the entity to itself whose
    "! target fields are keys (a parent association). The fields of an
    "! association come from is_entity-associations. Empty node_field: no
    "! hierarchy is known - read_hierarchy also reads the CDS hierarchy
    CLASS-METHODS get_hierarchy
      IMPORTING
        is_entity     TYPE ty_s_entity_info
      RETURNING
        VALUE(result) TYPE ty_s_hierarchy.

    "! The node and parent field of an association to the parent (its ON
    "! condition: the local field holds the parent, the target field is
    "! the node) - the first comparison of two different fields
    CLASS-METHODS get_hierarchy_fields
      IMPORTING
        it_associations TYPE ty_t_association
        association     TYPE string
      CHANGING
        cs_hierarchy    TYPE ty_s_hierarchy.

    "! A CDS hierarchy (define hierarchy X as parent child hierarchy(
    "! source S child to parent association _A start where ... siblings
    "! order by ... )): its name, source, association, start condition
    "! and order. Comments are skipped; needs no system
    CLASS-METHODS parse_ddl_hierarchy
      IMPORTING
        source        TYPE string
      RETURNING
        VALUE(result) TYPE ty_s_hierarchy.

    "! get_hierarchy, completed by the CDS hierarchy its annotation names:
    "! the DDL source of the hierarchy, the association of its source -
    "! needs a system
    CLASS-METHODS read_hierarchy
      IMPORTING
        is_entity     TYPE ty_s_entity_info
      RETURNING
        VALUE(result) TYPE ty_s_hierarchy.

    "! The nodes (key, parent and index of each row, in the order of the
    "! siblings) as a tree, depth first: each root (no parent, or a
    "! parent that is not among the nodes) followed by its descendants,
    "! with level and has_children. A node is expanded when its key is
    "! in expanded (or expand_all), shown when every ancestor is
    "! expanded. A cycle does not loop: a node is placed once
    CLASS-METHODS build_tree
      IMPORTING
        it_nodes      TYPE ty_t_tree_node
        expanded      TYPE string_table OPTIONAL
        expand_all    TYPE abap_bool DEFAULT abap_false
      RETURNING
        VALUE(result) TYPE ty_t_tree_node.

    "! The keys of the descendants of key in a tree (build_tree), the
    "! deepest first - the order to delete them in
    CLASS-METHODS get_tree_descendants
      IMPORTING
        it_tree       TYPE ty_t_tree_node
        key           TYPE string
      RETURNING
        VALUE(result) TYPE string_table.

    "! The keys of the children of key in a tree
    CLASS-METHODS get_tree_children
      IMPORTING
        it_tree       TYPE ty_t_tree_node
        key           TYPE string
      RETURNING
        VALUE(result) TYPE string_table.

    "! The CSS indent of a level of a tree (1.5rem per level)
    CLASS-METHODS get_tree_indent
      IMPORTING
        level         TYPE i
      RETURNING
        VALUE(result) TYPE string.

    "! The method of an aggregation annotation value (SUM, MIN, MAX, AVG,
    "! COUNT_DISTINCT; #SUM and the lower case alike) - empty for NONE and
    "! anything else
    CLASS-METHODS normalize_aggregation
      IMPORTING
        val           TYPE string
      RETURNING
        VALUE(result) TYPE string.

    "! The fields with an @Aggregation.default an analytical list sums up
    "! - in the order of it_fields
    CLASS-METHODS get_aggregations
      IMPORTING
        it_fields     TYPE ty_t_field_info
      RETURNING
        VALUE(result) TYPE ty_t_aggregation.

    "! The select list of a GROUP BY that aggregates it_aggregations, each
    "! under its own name (SUM( X ) AS X, COUNT( DISTINCT Y ) AS Y), and
    "! groups by group_by (first in the list; several fields separated by
    "! commas) - empty without aggregations
    CLASS-METHODS build_aggregate_select
      IMPORTING
        it_aggregations TYPE ty_t_aggregation
        group_by        TYPE string OPTIONAL
      RETURNING
        VALUE(result)   TYPE string.

    "! The restriction of a value help by its additional bindings with usage
    "! FILTER (or none, which is both), added 2026-11: the value of the
    "! local element in source - left out when empty - or the local
    "! constant. name the value help's element
    CLASS-METHODS get_value_help_filters
      IMPORTING
        it_bindings   TYPE ty_t_additional_binding
        source        TYPE data OPTIONAL
      RETURNING
        VALUE(result) TYPE ty_t_name_value.

    "! The order of the rows of a chart card (added 2026-11): the first
    "! sort of the presentation variant on the dimension or the measure,
    "! else the largest measures first - a trend (chart_type TREND) along
    "! its dimension. field is DIMENSION or MEASURE, the columns the card
    "! reads
    CLASS-METHODS get_chart_order
      IMPORTING
        chart_type    TYPE string
        dimension     TYPE string
        measure       TYPE string
        sort_order    TYPE ty_t_sort OPTIONAL
      RETURNING
        VALUE(result) TYPE ty_s_sort.

    "! The layout of a flexible column layout (sap.f.LayoutType) for the
    "! number of columns shown (1-3), full_screen the last one alone
    CLASS-METHODS get_fcl_layout
      IMPORTING
        columns       TYPE i
        full_screen   TYPE abap_bool DEFAULT abap_false
      RETURNING
        VALUE(result) TYPE string.

    "! The namespace declarations of the root element of an XML view
    "! (xmlns, xmlns:prefix - name the attribute, value the namespace)
    CLASS-METHODS get_view_namespaces
      IMPORTING
        xml           TYPE string
      RETURNING
        VALUE(result) TYPE ty_t_name_value.

    "! The content of the root element of an XML view - without the Shell
    "! the floorplans wrap their page in, which would letterbox a column
    CLASS-METHODS get_view_body
      IMPORTING
        xml           TYPE string
      RETURNING
        VALUE(result) TYPE string.

    "! The view skeleton with each placeholder (name: its element as the
    "! builder writes it, value: the content) replaced, and the namespace
    "! declarations the skeleton's root lacks added to it
    CLASS-METHODS compose_view
      IMPORTING
        skeleton      TYPE string
        it_parts      TYPE ty_t_name_value
        it_namespaces TYPE ty_t_name_value OPTIONAL
      RETURNING
        VALUE(result) TYPE string.

    "! The event name of a column of a host app: column~event
    CLASS-METHODS to_column_event
      IMPORTING
        column        TYPE string
        event         TYPE string
      RETURNING
        VALUE(result) TYPE string.

    "! The column and the event of an event name to_column_event built -
    "! no column for any other name
    CLASS-METHODS split_column_event
      IMPORTING
        val    TYPE string
      EXPORTING
        column TYPE string
        event  TYPE string.

    "! The highest @Search.fuzzinessThreshold of the searched fields - the
    "! threshold of a fuzzy search, empty when no field has one
    CLASS-METHODS get_search_fuzziness
      IMPORTING
        it_fields     TYPE ty_t_field_info
      RETURNING
        VALUE(result) TYPE string.

    "! A fuzzy search in HANA SQL (native, for ADBC or an AMDP - ABAP SQL
    "! has no CONTAINS): CONTAINS( ( "F1", "F2" ), 'text', FUZZY( 0.8 ) )
    "! over the searched fields - empty without a search or a field
    CLASS-METHODS build_fuzzy_search
      IMPORTING
        it_fields     TYPE ty_t_field_info
        search        TYPE string
        threshold     TYPE string
      RETURNING
        VALUE(result) TYPE string.

    "! The fields a free-text search reads: the searchable text fields
    "! (@Search.defaultSearchElement), else every visible text field - no
    "! virtual element
    CLASS-METHODS get_search_fields
      IMPORTING
        it_fields     TYPE ty_t_field_info
      RETURNING
        VALUE(result) TYPE string_table.

    "! ON_PREMISE or CLOUD (cs_environment) - fixed per branch by
    "! z2ui5_cl_rap_platform: ON_PREMISE on main, CLOUD on the branch cloud
    "! (added 2026-10, third round; per branch since 2026-11)
    CLASS-METHODS get_environment
      RETURNING
        VALUE(result) TYPE string.

    "! choose who reads the annotations for the rest of the session -
    "! cs_anno_reader-auto (the default), -ddic or -xco; forgets what was
    "! read so far. abap2UI5 is stateless: the session is one roundtrip,
    "! so call it at the start of every roundtrip (README, "How the reader
    "! is chosen")
    CLASS-METHODS set_annotation_reader
      IMPORTING
        reader TYPE string.

    "! the reader read_raw_annotations uses: DDIC or XCO - AUTO is DDIC on
    "! premise and XCO in ABAP Cloud
    CLASS-METHODS get_annotation_reader
      RETURNING
        VALUE(result) TYPE string.

    "! The flat keys of one annotation, the form GET_ANNOS returns:
    "! property and member names upper case and joined by dots, the n-th
    "! entry of an array as $n$ (UI.LINEITEM$2$.POSITION), a string in
    "! quotes, an enum with #, a boolean true or false, a number as
    "! written. it_events is the walk of its value (cs_anno_event). Needs
    "! no system - the unit tests drive it
    CLASS-METHODS flatten_annotation
      IMPORTING
        property      TYPE clike
        it_events     TYPE ty_t_anno_event
      RETURNING
        VALUE(result) TYPE ty_t_annotation.

    "! the rank of an annotation source: CUSTOMER 50, PARTNER 40, INDUSTRY
    "! 30, LOCALIZATION 20, CORE 10, METADATA_EXTENSION 5, DIRECT 2,
    "! PROPAGATED 1 - the higher one wins
    CLASS-METHODS get_layer_priority
      IMPORTING
        layer         TYPE clike
      RETURNING
        VALUE(result) TYPE i.

    "! Annotation sources merged as the system merges metadata extensions:
    "! an annotation of a higher layer replaces the same annotation of a
    "! lower one - a whole array (UI.LINEITEM with all its entries) or a
    "! single value (UI.HEADERINFO.TYPENAME) -, per entity and per
    "! element; an element of a lower layer the higher ones do not
    "! annotate keeps its annotations. Needs no system
    CLASS-METHODS merge_annotation_layers
      IMPORTING
        it_layers     TYPE ty_t_anno_layer
      RETURNING
        VALUE(result) TYPE ty_s_raw_annotations.

    "! the dictionary fields of a structure (key flags, types, data
    "! element texts) - GET_DDIC_FIELD_LIST in z2ui5_cl_rap_platform; ABAP
    "! Cloud does not release it, and there the result is empty
    CLASS-METHODS get_ddic_fields
      IMPORTING
        io_struct     TYPE REF TO cl_abap_structdescr
      RETURNING
        VALUE(result) TYPE ty_t_ddic_field.

  PRIVATE SECTION.

    "! the class of the XCO reader - named by a literal and called
    "! dynamically: a system without the XCO API only loses that reader
    CONSTANTS gc_xco_class TYPE string VALUE `/Z2UI5/CL_RAP_ANNO_XCO`.

    "! the reader set_annotation_reader chose, empty is AUTO
    CLASS-DATA gv_anno_reader TYPE string.

    "! the annotations through the XCO reader - empty when it cannot be
    "! called
    CLASS-METHODS read_annos_xco
      IMPORTING
        entity_name   TYPE string
      RETURNING
        VALUE(result) TYPE ty_s_raw_annotations.

    "! the part of a flat key that is one annotation for the merge: up to
    "! the first array index (UI.LINEITEM of UI.LINEITEM$1$.POSITION),
    "! else the whole key
    CLASS-METHODS merge_key
      IMPORTING
        key           TYPE string
      RETURNING
        VALUE(result) TYPE string.

    "! whether a key is taken by a higher layer: its merge key is, or a
    "! taken array is a prefix of it (UI.LINEITEM.POSITION, the entry
    "! written without brackets, under a taken UI.LINEITEM)
    CLASS-METHODS is_merge_key_taken
      IMPORTING
        key           TYPE string
        it_taken      TYPE string_table
      RETURNING
        VALUE(result) TYPE abap_bool.

    "! the MIME types of the file extensions get_file_extensions and
    "! mime_from_file_name know - name the extension, value the type
    CLASS-METHODS get_mime_map
      RETURNING
        VALUE(result) TYPE ty_t_name_value.

    "! the kernel's Base64 class, called dynamically: released for ABAP
    "! Cloud and there on 7.58, so base64_encode and base64_decode fall back
    "! to their own loop only where it cannot be called
    CONSTANTS gc_base64_class TYPE string VALUE `CL_WEB_HTTP_UTILITY`.

    "! the bytes of a percent-encoded text (UTF-8; + is a blank, a % without
    "! two hex digits is text) - url_decode and parse_data_uri both read
    "! through it
    CLASS-METHODS percent_decode
      IMPORTING
        val           TYPE clike
      RETURNING
        VALUE(result) TYPE xstring.

    TYPES:
      BEGIN OF ty_s_cache,
        name TYPE string,
        raw  TYPE ty_s_raw_annotations,
      END OF ty_s_cache.

    "! Raw annotations per entity for the rest of the ABAP session - a list
    "! report reads the annotations of every value help entity it meets, and
    "! the same few entities come up again and again
    CLASS-DATA gt_cache TYPE STANDARD TABLE OF ty_s_cache WITH DEFAULT KEY.

    TYPES:
      BEGIN OF ty_s_key_cache,
        name TYPE string,
        keys TYPE string_table,
      END OF ty_s_key_cache.

    "! The keys per entity (get_key_fields) for the rest of the ABAP
    "! session - asked per row, and read_entity reads the whole entity
    "! (added 2026-11)
    CLASS-DATA gt_key_cache TYPE STANDARD TABLE OF ty_s_key_cache WITH DEFAULT KEY.

    TYPES:
      BEGIN OF ty_s_assoc_cache,
        name         TYPE string,
        associations TYPE ty_t_association,
      END OF ty_s_assoc_cache.

    "! the associations per entity for the rest of the ABAP session
    CLASS-DATA gt_assoc_cache TYPE STANDARD TABLE OF ty_s_assoc_cache WITH EMPTY KEY.

    "! the BDEF sources read (name, source) for the rest of the ABAP
    "! session - an empty one too (added 2026-12)
    CLASS-DATA gt_bdef_source TYPE ty_t_name_value.

    "! the text of a value in an export (to_csv, to_pdf): a date as
    "! 2024-01-15, a time as 10:30:00, else the value condensed
    CLASS-METHODS get_export_text
      IMPORTING
        is_field      TYPE ty_s_field_info
        value         TYPE any
      RETURNING
        VALUE(result) TYPE string.

    "! val as a PDF string literal in WinAnsiEncoding, without the
    "! parentheses: \ ( ) escaped, other than ASCII as octal escapes
    CLASS-METHODS pdf_escape
      IMPORTING
        val           TYPE string
      RETURNING
        VALUE(result) TYPE string.

    "! one statement of a side effects { } block, its tokens without the
    "! semicolon: an entry per trigger (added 2026-12)
    CLASS-METHODS parse_side_effect
      IMPORTING
        statement     TYPE string_table
      RETURNING
        VALUE(result) TYPE ty_t_side_effect.

    CLASS-METHODS read_associations_level
      IMPORTING
        entity_name   TYPE string
        level         TYPE i
      RETURNING
        VALUE(result) TYPE ty_t_association.

    "! the DDL source of an entity - empty when there is none to read
    CLASS-METHODS read_ddl_source
      IMPORTING
        entity_name   TYPE string
      RETURNING
        VALUE(result) TYPE string.

    "! the words and signs of a DDL source, comments left out - a quoted
    "! literal stays one token, a bracket, brace, parenthesis, comma, colon,
    "! semicolon and equals sign are tokens of their own
    CLASS-METHODS tokenize_ddl
      IMPORTING
        source        TYPE string
      RETURNING
        VALUE(result) TYPE string_table.

    "! the field pairs of an ON condition (its tokens) - alias is the
    "! association's own name, which marks the target's side
    CLASS-METHODS parse_on_condition
      IMPORTING
        it_tokens     TYPE string_table
        alias         TYPE string
      RETURNING
        VALUE(result) TYPE ty_t_assoc_condition.

    TYPES:
      BEGIN OF ty_s_entry,
        idx   TYPE i,
        prop  TYPE string,
        value TYPE string,
      END OF ty_s_entry.

    TYPES ty_t_entry TYPE STANDARD TABLE OF ty_s_entry WITH DEFAULT KEY.

    CLASS-METHODS detect_boolean
      IMPORTING
        io_elem       TYPE REF TO cl_abap_elemdescr
      RETURNING
        VALUE(result) TYPE abap_bool.

    CLASS-METHODS parse_field_annotations
      IMPORTING
        it_annos TYPE ty_t_annotation
      CHANGING
        cs_field TYPE ty_s_field_info.

    "! The entries of an annotation that may be an array: for the prefix
    "! UI.LINEITEM, UI.LINEITEM$2$.LABEL gives idx 2 / prop LABEL and the
    "! non-array form UI.LINEITEM.LABEL gives idx 1 / prop LABEL
    CLASS-METHODS get_entries
      IMPORTING
        it_annos      TYPE ty_t_annotation
        prefix        TYPE string
      RETURNING
        VALUE(result) TYPE ty_t_entry.

    CLASS-METHODS get_entry_value
      IMPORTING
        it_entries    TYPE ty_t_entry
        idx           TYPE i
        prop          TYPE string
      RETURNING
        VALUE(result) TYPE string.

    CLASS-METHODS split_index
      IMPORTING
        val  TYPE string
      EXPORTING
        idx  TYPE i
        rest TYPE string.

    CLASS-METHODS to_int
      IMPORTING
        val           TYPE string
      RETURNING
        VALUE(result) TYPE i.

    CLASS-METHODS is_true
      IMPORTING
        val           TYPE string
      RETURNING
        VALUE(result) TYPE abap_bool.

    CLASS-METHODS parse_facets
      IMPORTING
        it_annos TYPE ty_t_annotation
      CHANGING
        ct_facet TYPE ty_t_facet.

    CLASS-METHODS parse_actions
      IMPORTING
        it_annos  TYPE ty_t_annotation
        prefix    TYPE string
        source    TYPE string
      CHANGING
        ct_action TYPE ty_t_action
        ct_group  TYPE ty_t_action_group.

    "! the value of @UI.createHidden and its siblings: TRUE, empty (false),
    "! or the field that decides - #(Field), 'Field' or Field, upper case
    CLASS-METHODS hidden_value
      IMPORTING
        val           TYPE string
      RETURNING
        VALUE(result) TYPE string.

    "! entries as annotations again - prop the key - for a get_entries of
    "! an array inside an entry (added 2026-10, third round)
    CLASS-METHODS entries_to_annos
      IMPORTING
        it_entries    TYPE ty_t_entry
      RETURNING
        VALUE(result) TYPE ty_t_annotation.

    "! the bindings (LOCALELEMENT, ELEMENT, USAGE, LOCALCONSTANT) of the
    "! entries of an array of bindings - additionalBinding,
    "! semanticObjectBinding
    CLASS-METHODS get_entry_bindings
      IMPORTING
        it_entries    TYPE ty_t_entry
      RETURNING
        VALUE(result) TYPE ty_t_additional_binding.

    "! the bindings of the array prop (ADDITIONALBINDING,
    "! SEMANTICOBJECTBINDING) inside the entry idx of it_entries
    CLASS-METHODS get_nested_bindings
      IMPORTING
        it_entries    TYPE ty_t_entry
        idx           TYPE i
        prop          TYPE string
      RETURNING
        VALUE(result) TYPE ty_t_additional_binding.

    "! the criticality, its representation, the importance and hidden of
    "! the entry idx of a @UI.fieldGroup or @UI.identification
    CLASS-METHODS set_entry_display
      IMPORTING
        it_entries TYPE ty_t_entry
        idx        TYPE i
      CHANGING
        cs_entry   TYPE ty_s_field_group.

    "! one range of a selectOptions entry as a condition
    CLASS-METHODS range_to_condition
      IMPORTING
        sign          TYPE string
        option        TYPE string
        low           TYPE string
        high          TYPE string
      RETURNING
        VALUE(result) TYPE ty_s_condition.

    "! the fixed values of the domain of a data element - empty where the
    "! element has none or the system cannot say (RTTI, called dynamically)
    CLASS-METHODS read_fixed_values
      IMPORTING
        io_elem       TYPE REF TO cl_abap_elemdescr
      RETURNING
        VALUE(result) TYPE ty_t_name_value.

    " a token of a selection variant's filter: ( ) AND OR, or a condition
    " already turned into ABAP SQL
    TYPES:
      BEGIN OF ty_s_filter_token,
        kind TYPE string,
        sql  TYPE string,
      END OF ty_s_filter_token.

    TYPES ty_t_filter_token TYPE STANDARD TABLE OF ty_s_filter_token WITH EMPTY KEY.

    "! the tokens of a selection variant's filter - failed when a condition
    "! cannot be read
    CLASS-METHODS selection_filter_tokens
      IMPORTING
        filter    TYPE string
        it_fields TYPE ty_t_field_info
      EXPORTING
        et_tokens TYPE ty_t_filter_token
        failed    TYPE abap_bool.

    "! one condition "Field OP Value" as ABAP SQL - empty when it cannot be
    "! read
    CLASS-METHODS selection_condition_sql
      IMPORTING
        condition     TYPE string
        it_fields     TYPE ty_t_field_info
      RETURNING
        VALUE(result) TYPE string.

    "! an OR of ANDs from the token at index on (recursive descent) - index
    "! is left behind what was read, failed set on a syntax error
    CLASS-METHODS selection_filter_or
      IMPORTING
        it_tokens     TYPE ty_t_filter_token
      CHANGING
        index         TYPE i
        failed        TYPE abap_bool
      RETURNING
        VALUE(result) TYPE string.

    CLASS-METHODS selection_filter_and
      IMPORTING
        it_tokens     TYPE ty_t_filter_token
      CHANGING
        index         TYPE i
        failed        TYPE abap_bool
      RETURNING
        VALUE(result) TYPE string.

    CLASS-METHODS parse_variants
      IMPORTING
        it_annos  TYPE ty_t_annotation
      CHANGING
        cs_entity TYPE ty_s_entity_info.

    CLASS-METHODS parse_charts
      IMPORTING
        it_annos TYPE ty_t_annotation
      CHANGING
        ct_chart TYPE ty_t_chart.

    CLASS-METHODS literal
      IMPORTING
        is_field      TYPE ty_s_field_info
        value         TYPE string
      RETURNING
        VALUE(result) TYPE string.

    "! text for a LIKE pattern with ESCAPE '#': its #, % and _ escaped,
    "! its quotes doubled - * is left for the caller
    CLASS-METHODS escape_like
      IMPORTING
        val           TYPE string
      RETURNING
        VALUE(result) TYPE string.

    "! an entity annotation that says @ObjectModel.resultSet.sizeCategory: #XS
    CLASS-METHODS is_size_xs_annotation
      IMPORTING
        key           TYPE string
        value         TYPE string
      RETURNING
        VALUE(result) TYPE abap_bool.

    "! a CHAR or STRING field: no operator means "contains" in a filter
    CLASS-METHODS is_text_field
      IMPORTING
        is_field      TYPE ty_s_field_info
      RETURNING
        VALUE(result) TYPE abap_bool.

    TYPES ty_t_token_groups TYPE STANDARD TABLE OF string_table WITH EMPTY KEY.

    "! a class named by an annotation: 'ABAP:ZCL_X' as ZCL_X
    CLASS-METHODS annotation_class
      IMPORTING
        val           TYPE string
      RETURNING
        VALUE(result) TYPE string.

    "! the tokens of an ABAP SQL condition: a quoted literal (its quotes
    "! kept), a host variable (@...), a parenthesis, a comma, an operator
    "! (= &lt;&gt; ...), a word
    CLASS-METHODS tokenize_where
      IMPORTING
        where         TYPE string
      RETURNING
        VALUE(result) TYPE string_table.

    "! the tokens split at the keyword separator (AND, OR) outside of
    "! parentheses - the AND of a BETWEEN stays where it is
    CLASS-METHODS split_tokens
      IMPORTING
        it_tokens     TYPE string_table
        separator     TYPE string
      RETURNING
        VALUE(result) TYPE ty_t_token_groups.

    "! the tokens without the parentheses that enclose all of them
    CLASS-METHODS strip_parentheses
      CHANGING
        ct_tokens TYPE string_table.

    "! the tokens as ABAP SQL again - host variables as literals of their
    "! value where host_values has it
    CLASS-METHODS tokens_to_sql
      IMPORTING
        it_tokens     TYPE string_table
        host_values   TYPE ty_t_name_value OPTIONAL
      RETURNING
        VALUE(result) TYPE string.

    "! the search term of a condition build_search_condition built - empty
    "! when the tokens are no such condition
    CLASS-METHODS search_term
      IMPORTING
        it_tokens     TYPE string_table
      RETURNING
        VALUE(result) TYPE string.

    "! one condition on one field as a range line - failed when it is none
    CLASS-METHODS condition_to_range
      IMPORTING
        it_tokens   TYPE string_table
        host_values TYPE ty_t_name_value OPTIONAL
      EXPORTING
        name        TYPE string
        range       TYPE ty_s_range_option
        failed      TYPE abap_bool.

    "! the value of a literal token ('a''b' as a'b) or a host variable
    CLASS-METHODS token_value
      IMPORTING
        token       TYPE string
        host_values TYPE ty_t_name_value OPTIONAL
      EXPORTING
        value       TYPE string
        failed      TYPE abap_bool.

    "! a LIKE pattern (% _, escaped by escape) as a CP pattern (* +, #)
    CLASS-METHODS like_to_pattern
      IMPORTING
        pattern       TYPE string
        escape        TYPE string OPTIONAL
      RETURNING
        VALUE(result) TYPE string.

ENDCLASS.



CLASS /z2ui5/cl_rap_util IMPLEMENTATION.

  METHOD read_entity.

    DATA(lv_name) = to_upper( entity_name ).
    result-name = lv_name.

    DATA(ls_raw) = read_raw_annotations( lv_name ).

    "======= FIELDS FROM RTTI =======
    DATA lo_descr TYPE REF TO cl_abap_structdescr.
    TRY.
        lo_descr = CAST cl_abap_structdescr( cl_abap_typedescr=>describe_by_name( lv_name ) ).
      CATCH cx_root.
        "no structured type of that name - annotations only
        apply_annotations( EXPORTING it_entity   = ls_raw-entity
                                     it_elements = ls_raw-elements
                           CHANGING  cs_entity   = result ).
        RETURN.
    ENDTRY.

    IF lo_descr->absolute_name CS `\TYPE=`.
      result-entity_type = `STRUCTURE`.
    ELSE.
      result-entity_type = `VIEW`.
    ENDIF.

    "DDIC view of the components: key flags and the data element texts -
    "in ABAP Cloud what the XCO reader found for them
    DATA(lt_ddic) = get_ddic_fields( lo_descr ).
    IF lt_ddic IS INITIAL.
      lt_ddic = ls_raw-ddic_fields.
    ENDIF.

    LOOP AT lo_descr->get_components( ) INTO DATA(ls_comp).
      DATA(ls_field) = VALUE ty_s_field_info(
        name       = ls_comp-name
        is_visible = abap_true ).

      IF ls_comp-type->kind = cl_abap_typedescr=>kind_elem.
        DATA(lo_elem) = CAST cl_abap_elemdescr( ls_comp-type ).
        CASE lo_elem->type_kind.
          WHEN cl_abap_typedescr=>typekind_date.
            ls_field-type_kind = `DATS`.
          WHEN cl_abap_typedescr=>typekind_time.
            ls_field-type_kind = `TIMS`.
          WHEN cl_abap_typedescr=>typekind_int
            OR cl_abap_typedescr=>typekind_int1
            OR cl_abap_typedescr=>typekind_int2
            OR cl_abap_typedescr=>typekind_int8.
            ls_field-type_kind = `INT`.
          WHEN cl_abap_typedescr=>typekind_packed
            OR cl_abap_typedescr=>typekind_decfloat16
            OR cl_abap_typedescr=>typekind_decfloat34.
            ls_field-type_kind = `DEC`.
          WHEN cl_abap_typedescr=>typekind_string.
            ls_field-type_kind = `STRING`.
          "no LIKE and no UPPER on these - they are not text
          WHEN cl_abap_typedescr=>typekind_hex
            OR cl_abap_typedescr=>typekind_xstring.
            ls_field-type_kind = `RAW`.
          WHEN cl_abap_typedescr=>typekind_float.
            ls_field-type_kind = `FLTP`.
          WHEN OTHERS.
            ls_field-type_kind = `CHAR`.
        ENDCASE.
        ls_field-length = lo_elem->output_length.
        ls_field-decimals = lo_elem->decimals.
        "a time stamp (since 2026-12): UTCLONG, or a packed number of a
        "time stamp type - TIMESTAMPL also by its shape (21 digits, 7 of
        "them decimals)
        DATA(lv_stamp_type) = to_upper( lo_elem->get_relative_name( ) ).
        ls_field-is_timestamp = xsdbool(
          lo_elem->type_kind = cl_abap_typedescr=>typekind_utclong
          OR ( lo_elem->type_kind = cl_abap_typedescr=>typekind_packed
               AND ( lv_stamp_type = `TIMESTAMP` OR lv_stamp_type = `TIMESTAMPL`
                     OR lv_stamp_type = `TZNTSTMPS` OR lv_stamp_type = `TZNTSTMPL`
                     OR ( lo_elem->length = 11 AND lo_elem->decimals = 7 ) ) ) ).
        ls_field-is_boolean = detect_boolean( lo_elem ).

        DATA(lv_abs) = lo_elem->absolute_name.
        IF lv_abs CS `\TYPE=`.
          ls_field-data_element = lv_abs+6.
        ENDIF.
        ls_field-abap_type = lo_elem->get_relative_name( ).
        "the domain's fixed values - the value help of a field without an
        "annotated one (added 2026-10, third round)
        IF ls_field-data_element IS NOT INITIAL AND ls_field-is_boolean = abap_false.
          ls_field-value_help-fixed_values = read_fixed_values( lo_elem ).
        ENDIF.
      ENDIF.

      READ TABLE lt_ddic INTO DATA(ls_dfies) WITH KEY fieldname = ls_comp-name.
      IF sy-subrc = 0.
        IF ls_dfies-keyflag = abap_true.
          ls_field-is_key = abap_true.
          APPEND ls_comp-name TO result-keys.
        ENDIF.
        "the data element text - @EndUserText.label overrides it below
        ls_field-label = COND #( WHEN ls_dfies-scrtext_m IS NOT INITIAL THEN ls_dfies-scrtext_m
                                 ELSE ls_dfies-fieldtext ).
        ls_field-is_lob_string = xsdbool( ls_field-type_kind = `STRING` AND ls_dfies-datatype = `STRG` ).
      ENDIF.

      APPEND ls_field TO result-fields.
    ENDLOOP.

    apply_annotations( EXPORTING it_entity   = ls_raw-entity
                                 it_elements = ls_raw-elements
                       CHANGING  cs_entity   = result ).

    "no DDIC keys (abstract entities, custom entities): the semantic key
    IF result-keys IS INITIAL.
      LOOP AT result-semantic_key INTO DATA(lv_key).
        IF line_exists( result-fields[ name = lv_key ] ).
          APPEND lv_key TO result-keys.
        ENDIF.
      ENDLOOP.
    ENDIF.
    LOOP AT result-fields ASSIGNING FIELD-SYMBOL(<ls_field>).
      IF line_exists( result-keys[ table_line = <ls_field>-name ] ).
        <ls_field>-is_key = abap_true.
      ENDIF.
      "the value help entity's own annotation decides the dropdown
      IF <ls_field>-value_help-entity_name IS NOT INITIAL.
        <ls_field>-value_help-is_dropdown = is_size_category_xs( <ls_field>-value_help-entity_name ).
      ENDIF.
      "the domain's fixed values only where nothing else helps - then a
      "dropdown of them, its key NAME and its text VALUE
      IF <ls_field>-value_help-entity_name IS NOT INITIAL OR <ls_field>-is_boolean = abap_true
        OR <ls_field>-is_hidden = abap_true.
        CLEAR <ls_field>-value_help-fixed_values.
      ELSEIF <ls_field>-value_help-fixed_values IS NOT INITIAL.
        <ls_field>-value_help-is_dropdown = abap_true.
        <ls_field>-value_help-element = `NAME`.
        <ls_field>-value_help-text_element = `VALUE`.
      ENDIF.
    ENDLOOP.

    result-associations = read_associations( lv_name ).

  ENDMETHOD.


  METHOD apply_annotations.

    DATA lt_field_annos TYPE ty_t_annotation.

    "======= ENTITY LEVEL =======
    LOOP AT it_entity INTO DATA(ls_ea).
      DATA(lv_key) = to_upper( ls_ea-key ).
      DATA(lv_val) = ls_ea-value.

      APPEND VALUE ty_s_annotation( key = lv_key value = lv_val ) TO cs_entity-entity_annotations.

      IF is_size_xs_annotation( key = lv_key value = lv_val ) = abap_true.
        cs_entity-is_dropdown = abap_true.
      ENDIF.
      IF lv_key = `SEARCH.SEARCHABLE` AND is_true( lv_val ).
        cs_entity-is_searchable = abap_true.
      ENDIF.
      IF lv_key = `ENDUSERTEXT.LABEL`.
        cs_entity-description = strip_quotes( lv_val ).
      ENDIF.
      CASE lv_key.
        WHEN `UI.HEADERINFO.TYPENAME`.
          cs_entity-header_info-type_name = strip_quotes( lv_val ).
        WHEN `UI.HEADERINFO.TYPENAMEPLURAL`.
          cs_entity-header_info-type_name_plural = strip_quotes( lv_val ).
        WHEN `UI.HEADERINFO.TITLE.VALUE`.
          cs_entity-header_info-title_field = to_upper( strip_quotes( lv_val ) ).
        WHEN `UI.HEADERINFO.DESCRIPTION.VALUE`.
          cs_entity-header_info-description_field = to_upper( strip_quotes( lv_val ) ).
        WHEN `UI.HEADERINFO.IMAGEURL`.
          cs_entity-header_info-image_field = to_upper( strip_quotes( lv_val ) ).
        WHEN `UI.HEADERINFO.IMAGEURL.VALUE`.
          cs_entity-header_info-image_field = to_upper( strip_quotes( lv_val ) ).
        WHEN `UI.HEADERINFO.TYPEIMAGEURL`.
          cs_entity-header_info-type_image_url = strip_quotes( lv_val ).
        WHEN `UI.CREATEHIDDEN`.
          cs_entity-create_hidden = hidden_value( lv_val ).
        WHEN `UI.UPDATEHIDDEN`.
          cs_entity-update_hidden = hidden_value( lv_val ).
        WHEN `UI.DELETEHIDDEN`.
          cs_entity-delete_hidden = hidden_value( lv_val ).
        WHEN `OBJECTMODEL.QUERY.IMPLEMENTEDBY`.
          cs_entity-query_class = annotation_class( lv_val ).
        WHEN `OBJECTMODEL.COLLECTIVEVALUEHELP.FOR.ELEMENT`.
          cs_entity-collective_for = to_upper( strip_quotes( lv_val ) ).
      ENDCASE.
      IF lv_key CP `OBJECTMODEL.MODELINGPATTERN*` AND to_upper( lv_val ) CS `COLLECTIVE_VALUE_HELP`
        AND cs_entity-collective_for IS INITIAL.
        cs_entity-collective_for = `*`.
      ENDIF.
      IF lv_key CP `OBJECTMODEL.SEMANTICKEY*`.
        APPEND to_upper( strip_quotes( lv_val ) ) TO cs_entity-semantic_key.
      ENDIF.
    ENDLOOP.

    "facets and charts are allowed on the entity as well as on an element -
    "RAP metadata extensions put @UI.facet on the first element
    parse_facets( EXPORTING it_annos = cs_entity-entity_annotations
                  CHANGING  ct_facet = cs_entity-facets ).
    parse_charts( EXPORTING it_annos = cs_entity-entity_annotations
                  CHANGING  ct_chart = cs_entity-charts ).
    parse_variants( EXPORTING it_annos  = cs_entity-entity_annotations
                    CHANGING  cs_entity = cs_entity ).

    "the entity's own @UI.lineItem: the criticality of its rows (the
    "unqualified entry that names one)
    DATA(lt_row_entries) = get_entries( it_annos = cs_entity-entity_annotations
                                        prefix   = `UI.LINEITEM` ).
    LOOP AT lt_row_entries INTO DATA(ls_row_entry) WHERE prop = `CRITICALITY`.
      IF get_entry_value( it_entries = lt_row_entries idx = ls_row_entry-idx prop = `QUALIFIER` ) IS INITIAL.
        cs_entity-row_criticality = to_upper( strip_quotes( ls_row_entry-value ) ).
        EXIT.
      ENDIF.
    ENDLOOP.

    "======= ELEMENT LEVEL =======
    DATA(lt_elements) = it_elements.
    LOOP AT lt_elements ASSIGNING FIELD-SYMBOL(<ls_el>).
      <ls_el>-element = to_upper( <ls_el>-element ).
      <ls_el>-key = to_upper( <ls_el>-key ).
    ENDLOOP.
    SORT lt_elements STABLE BY element.

    DATA lv_element TYPE string.
    LOOP AT lt_elements INTO DATA(ls_el).
      IF ls_el-element <> lv_element.
        lv_element = ls_el-element.
        CLEAR lt_field_annos.
        LOOP AT lt_elements INTO DATA(ls_same) WHERE element = lv_element.
          APPEND VALUE #( key = ls_same-key value = ls_same-value ) TO lt_field_annos.
        ENDLOOP.

        parse_facets( EXPORTING it_annos = lt_field_annos
                      CHANGING  ct_facet = cs_entity-facets ).
        parse_charts( EXPORTING it_annos = lt_field_annos
                      CHANGING  ct_chart = cs_entity-charts ).
        parse_actions( EXPORTING it_annos  = lt_field_annos
                                 prefix    = `UI.LINEITEM`
                                 source    = `LINEITEM`
                       CHANGING  ct_action = cs_entity-actions
                                 ct_group  = cs_entity-action_groups ).
        parse_actions( EXPORTING it_annos  = lt_field_annos
                                 prefix    = `UI.IDENTIFICATION`
                                 source    = `IDENTIFICATION`
                       CHANGING  ct_action = cs_entity-actions
                                 ct_group  = cs_entity-action_groups ).
        "a #FOR_ACTION entry of a field group - an action at its section
        parse_actions( EXPORTING it_annos  = lt_field_annos
                                 prefix    = `UI.FIELDGROUP`
                                 source    = `FIELDGROUP`
                       CHANGING  ct_action = cs_entity-actions
                                 ct_group  = cs_entity-action_groups ).

        "entries whose value is an association path - on any element,
        "the association itself included (since 2026-10, third round)
        LOOP AT parse_path_fields( lt_field_annos ) INTO DATA(ls_path).
          IF NOT line_exists( cs_entity-path_fields[ path      = ls_path-path
                                                     source    = ls_path-source
                                                     qualifier = ls_path-qualifier ] ).
            APPEND ls_path TO cs_entity-path_fields.
          ENDIF.
        ENDLOOP.

        READ TABLE cs_entity-fields ASSIGNING FIELD-SYMBOL(<ls_field>)
          WITH KEY name = lv_element.
        IF sy-subrc = 0.
          parse_field_annotations( EXPORTING it_annos = lt_field_annos
                                   CHANGING  cs_field = <ls_field> ).
        ENDIF.
      ENDIF.
    ENDLOOP.

    SORT cs_entity-facets STABLE BY position.
    "by position - an action without one behind the others, in the order
    "of the annotations
    SORT cs_entity-actions STABLE BY source position.
    SORT cs_entity-action_groups STABLE BY source position.
    SORT cs_entity-path_fields STABLE BY source qualifier position.

    LOOP AT cs_entity-fields ASSIGNING <ls_field>.
      IF <ls_field>-label IS INITIAL.
        <ls_field>-label = <ls_field>-name.
      ENDIF.
    ENDLOOP.

  ENDMETHOD.


  METHOD parse_field_annotations.

    LOOP AT it_annos INTO DATA(ls_anno).
      DATA(lv_key) = to_upper( ls_anno-key ).
      DATA(lv_val) = ls_anno-value.

      CASE lv_key.
        WHEN `ENDUSERTEXT.LABEL`.
          cs_field-label = strip_quotes( lv_val ).
        WHEN `ENDUSERTEXT.QUICKINFO`.
          cs_field-tooltip = strip_quotes( lv_val ).
        WHEN `UI.HIDDEN`.
          cs_field-is_hidden = is_true( lv_val ).
        WHEN `UI.MULTILINETEXT`.
          cs_field-is_multiline = is_true( lv_val ).
        WHEN `UI.DEFAULTVALUE`.
          cs_field-default_value = strip_quotes( lv_val ).
        WHEN `OBJECTMODEL.MANDATORY`.
          cs_field-is_mandatory = is_true( lv_val ).
        WHEN `OBJECTMODEL.READONLY`.
          cs_field-is_readonly = is_true( lv_val ).
        WHEN `CONSUMPTION.VALUEHELPDEFAULT.DISPLAY`.
          cs_field-is_visible = is_true( lv_val ).
        WHEN `SEARCH.DEFAULTSEARCHELEMENT`.
          cs_field-is_searchable = is_true( lv_val ).
        WHEN `SEMANTICS.AMOUNT.CURRENCYCODE`.
          cs_field-semantics_currency_code = to_upper( strip_quotes( lv_val ) ).
          cs_field-is_amount_field = abap_true.
        WHEN `SEMANTICS.QUANTITY.UNITOFMEASURE`.
          cs_field-semantics_unit_of_measure = to_upper( strip_quotes( lv_val ) ).
          cs_field-is_quantity_field = abap_true.
        WHEN `SEMANTICS.CURRENCYCODE`.
          cs_field-is_currency_field = is_true( lv_val ).
        WHEN `SEMANTICS.UNITOFMEASURE`.
          cs_field-is_unit_field = is_true( lv_val ).
        WHEN `SEMANTICS.BOOLEANINDICATOR`.
          IF is_true( lv_val ).
            cs_field-is_boolean = abap_true.
          ENDIF.
        WHEN `UI.TEXTARRANGEMENT`.
          cs_field-text_arrangement = replace( val = strip_quotes( lv_val ) sub = `#` with = `` ).
        WHEN `UI.DATAPOINT.CRITICALITYCALCULATION.IMPROVEMENTDIRECTION`.
          cs_field-crit_calc-improvement_direction = replace( val = strip_quotes( lv_val ) sub = `#` with = `` ).
        WHEN `UI.DATAPOINT.CRITICALITYCALCULATION.DEVIATIONRANGELOWVALUE`.
          cs_field-crit_calc-deviation_low = strip_quotes( lv_val ).
        WHEN `UI.DATAPOINT.CRITICALITYCALCULATION.TOLERANCERANGELOWVALUE`.
          cs_field-crit_calc-tolerance_low = strip_quotes( lv_val ).
        WHEN `UI.DATAPOINT.CRITICALITYCALCULATION.TOLERANCERANGEHIGHVALUE`.
          cs_field-crit_calc-tolerance_high = strip_quotes( lv_val ).
        WHEN `UI.DATAPOINT.CRITICALITYCALCULATION.DEVIATIONRANGEHIGHVALUE`.
          cs_field-crit_calc-deviation_high = strip_quotes( lv_val ).
        WHEN `UI.DATAPOINT.CRITICALITYCALCULATION.DEVIATIONRANGELOWVALUEELEMENT`.
          cs_field-crit_calc-deviation_low_field = to_upper( strip_quotes( lv_val ) ).
        WHEN `UI.DATAPOINT.CRITICALITYCALCULATION.TOLERANCERANGELOWVALUEELEMENT`.
          cs_field-crit_calc-tolerance_low_field = to_upper( strip_quotes( lv_val ) ).
        WHEN `UI.DATAPOINT.CRITICALITYCALCULATION.TOLERANCERANGEHIGHVALUEELEMENT`.
          cs_field-crit_calc-tolerance_high_field = to_upper( strip_quotes( lv_val ) ).
        WHEN `UI.DATAPOINT.CRITICALITYCALCULATION.DEVIATIONRANGEHIGHVALUEELEMENT`.
          cs_field-crit_calc-deviation_high_field = to_upper( strip_quotes( lv_val ) ).
        WHEN `UI.DATAPOINT.FORECASTVALUE`.
          cs_field-datapoint_forecast_field = to_upper( strip_quotes( lv_val ) ).
        WHEN `UI.DATAPOINT.MINIMUMVALUE`.
          cs_field-datapoint_min_value = condense( strip_quotes( lv_val ) ).
        WHEN `CONSUMPTION.FILTER.DEFAULTVALUE`.
          cs_field-filter_default = strip_quotes( lv_val ).
        WHEN `UI.DATAPOINT.QUALIFIER`.
          cs_field-datapoint_qualifier = strip_quotes( lv_val ).
        WHEN `UI.DATAPOINT.CRITICALITY`.
          cs_field-datapoint_crit_field = to_upper( strip_quotes( lv_val ) ).
        WHEN `UI.DATAPOINT.VISUALIZATION`.
          cs_field-datapoint_visualization = to_upper( replace( val = strip_quotes( lv_val ) sub = `#` with = `` ) ).
        WHEN `UI.DATAPOINT.TARGETVALUE`.
          cs_field-datapoint_target_value = condense( strip_quotes( lv_val ) ).
        WHEN `UI.DATAPOINT.TARGETVALUEELEMENT`.
          cs_field-datapoint_target_field = to_upper( strip_quotes( lv_val ) ).
        WHEN `UI.DATAPOINT.TITLE`.
          cs_field-datapoint_title = strip_quotes( lv_val ).
        WHEN `UI.DATAPOINT.MAXIMUMVALUE`.
          cs_field-datapoint_max_value = condense( strip_quotes( lv_val ) ).
        WHEN `UI.DATAPOINT.HIDDEN`.
          cs_field-datapoint_hidden = hidden_value( lv_val ).
        WHEN `OBJECTMODEL.FOREIGNKEY.ASSOCIATION`.
          cs_field-foreign_key_assoc = to_upper( strip_quotes( lv_val ) ).
        WHEN `SEMANTICS.NULLVALUEINDICATORFOR`.
          cs_field-null_value_for = to_upper( strip_quotes( lv_val ) ).
        WHEN `SEMANTICS.EMAIL.ADDRESS`.
          IF is_true( lv_val ).
            cs_field-semantics_kind = `EMAIL`.
          ENDIF.
        WHEN `SEMANTICS.NAME.FULLNAME`.
          IF is_true( lv_val ).
            cs_field-semantics_kind = `NAME`.
          ENDIF.
        WHEN `SEMANTICS.ADDRESS.STREET`.
          IF is_true( lv_val ).
            cs_field-semantics_kind = `STREET`.
          ENDIF.
        WHEN `SEMANTICS.ADDRESS.CITY`.
          IF is_true( lv_val ).
            cs_field-semantics_kind = `CITY`.
          ENDIF.
        WHEN `SEMANTICS.ADDRESS.ZIPCODE`.
          IF is_true( lv_val ).
            cs_field-semantics_kind = `ZIP`.
          ENDIF.
        WHEN `SEMANTICS.ADDRESS.COUNTRY`.
          IF is_true( lv_val ).
            cs_field-semantics_kind = `COUNTRY`.
          ENDIF.
        WHEN `SEMANTICS.ADDRESS.LABEL`.
          IF is_true( lv_val ).
            cs_field-semantics_kind = `ADDRESS_LABEL`.
          ENDIF.
        WHEN `SEMANTICS.USER.CREATEDBY`.
          IF is_true( lv_val ).
            cs_field-admin_field = `CREATED_BY`.
          ENDIF.
        WHEN `SEMANTICS.SYSTEMDATETIME.CREATEDAT` OR `SEMANTICS.SYSTEMDATE.CREATEDAT`.
          IF is_true( lv_val ).
            cs_field-admin_field = `CREATED_AT`.
          ENDIF.
        WHEN `SEMANTICS.USER.LASTCHANGEDBY`.
          IF is_true( lv_val ).
            cs_field-admin_field = `LAST_CHANGED_BY`.
          ENDIF.
        WHEN `SEMANTICS.SYSTEMDATETIME.LASTCHANGEDAT` OR `SEMANTICS.SYSTEMDATE.LASTCHANGEDAT`.
          IF is_true( lv_val ).
            cs_field-admin_field = `LAST_CHANGED_AT`.
          ENDIF.
        WHEN `SEMANTICS.SYSTEMDATETIME.LOCALINSTANCELASTCHANGEDAT`.
          IF is_true( lv_val ).
            cs_field-admin_field = `LOCAL_LAST_CHANGED_AT`.
          ENDIF.
        WHEN `CONSUMPTION.FILTER.SELECTIONTYPE`.
          cs_field-filter_selection_type = replace( val = strip_quotes( lv_val ) sub = `#` with = `` ).
          IF cs_field-filter_selection_type = `SINGLE`.
            cs_field-filter_single = abap_true.
          ENDIF.
        WHEN `CONSUMPTION.FILTER.MULTIPLESELECTIONS`.
          IF to_lower( strip_quotes( lv_val ) ) = `false`.
            cs_field-filter_single = abap_true.
          ENDIF.
        WHEN `CONSUMPTION.FILTER.MANDATORY`.
          cs_field-filter_mandatory = is_true( lv_val ).
        WHEN `CONSUMPTION.FILTER.HIDDEN`.
          cs_field-filter_hidden = is_true( lv_val ).
        WHEN `OBJECTMODEL.VIRTUALELEMENTCALCULATEDBY`.
          cs_field-virtual_calc_class = annotation_class( lv_val ).
          cs_field-is_virtual = xsdbool( cs_field-virtual_calc_class IS NOT INITIAL ).
        WHEN `OBJECTMODEL.VIRTUALELEMENT`.
          IF is_true( lv_val ).
            cs_field-is_virtual = abap_true.
          ENDIF.
        WHEN `OBJECTMODEL.SORT.TRANSFORMEDBY`.
          cs_field-sort_transform_class = annotation_class( lv_val ).
        WHEN `OBJECTMODEL.FILTER.TRANSFORMEDBY`.
          cs_field-filter_transform_class = annotation_class( lv_val ).
        WHEN `AGGREGATION.DEFAULT`.
          cs_field-aggregation_default = normalize_aggregation( lv_val ).
        WHEN `SEARCH.FUZZINESSTHRESHOLD`.
          cs_field-search_fuzziness = strip_quotes( lv_val ).
        WHEN `SEMANTICS.LARGEOBJECT.MIMETYPE`.
          cs_field-is_large_object = abap_true.
          cs_field-lob_mime_field = to_upper( strip_quotes( lv_val ) ).
        WHEN `SEMANTICS.LARGEOBJECT.FILENAME`.
          cs_field-is_large_object = abap_true.
          cs_field-lob_file_name_field = to_upper( strip_quotes( lv_val ) ).
        WHEN `SEMANTICS.LARGEOBJECT.CONTENTDISPOSITIONPREFERENCE`.
          cs_field-is_large_object = abap_true.
          cs_field-lob_disposition = replace( val = strip_quotes( lv_val ) sub = `#` with = `` ).
        WHEN `SEMANTICS.MIMETYPE`.
          cs_field-is_mime_type = is_true( lv_val ).
        WHEN `SEMANTICS.IMAGEURL`.
          cs_field-is_image_url = is_true( lv_val ).
        WHEN `OBJECTMODEL.TEXT.ASSOCIATION`.
          cs_field-text_association = to_upper( strip_quotes( lv_val ) ).
        WHEN `SEMANTICS.TEXT`.
          cs_field-is_semantic_text = is_true( lv_val ).
        WHEN `SEMANTICS.LANGUAGE`.
          cs_field-is_language = is_true( lv_val ).
        WHEN `SEMANTICS.TIMEZONE`.
          cs_field-is_time_zone = is_true( lv_val ).
        WHEN `SEMANTICS.DATETIME`.
          "@Semantics.dateTime: true on a packed number - a time stamp
          "(since 2026-12)
          IF is_true( lv_val ).
            cs_field-is_timestamp = abap_true.
          ENDIF.
        WHEN `SEMANTICS.TIMEZONEREFERENCE`.
          cs_field-time_zone_ref = to_upper( strip_quotes( lv_val ) ).
        WHEN `CONSUMPTION.HIDDEN`.
          IF is_true( lv_val ).
            cs_field-is_consumption_hidden = abap_true.
            cs_field-is_hidden = abap_true.
          ENDIF.
        WHEN `CONSUMPTION.SEMANTICOBJECT`.
          cs_field-semantic_object = strip_quotes( lv_val ).
      ENDCASE.

      "@Semantics.largeObject.acceptableMimeTypes: ['image/png', ...] - an
      "array, or a single value
      IF lv_key CP `SEMANTICS.LARGEOBJECT.ACCEPTABLEMIMETYPES*`.
        cs_field-is_large_object = abap_true.
        DATA(lv_mime) = to_lower( strip_quotes( lv_val ) ).
        IF lv_mime IS NOT INITIAL AND NOT line_exists( cs_field-lob_mime_types[ table_line = lv_mime ] ).
          APPEND lv_mime TO cs_field-lob_mime_types.
        ENDIF.
      ENDIF.

      "@Semantics.eMail.type: [#PREF] and @Semantics.telephone.type:
      "[#CELL] - arrays (since 2026-12)
      IF lv_key CP `SEMANTICS.EMAIL.TYPE*`.
        cs_field-semantics_kind = `EMAIL`.
      ELSEIF lv_key CP `SEMANTICS.TELEPHONE.TYPE*`.
        cs_field-semantics_kind = `PHONE`.
      ENDIF.

      "@ObjectModel.text.element: ['Name'] - an array of one
      IF lv_key CP `OBJECTMODEL.TEXT.ELEMENT*`.
        cs_field-text_element = to_upper( strip_quotes( lv_val ) ).
      ENDIF.

      "a @UI.dataPoint without its own qualifier is still a data point
      IF lv_key CP `UI.DATAPOINT.*` AND cs_field-datapoint_qualifier IS INITIAL.
        cs_field-datapoint_qualifier = cs_field-name.
      ENDIF.
    ENDLOOP.

    "@Consumption.hidden wins over a later @UI.hidden: false
    IF cs_field-is_consumption_hidden = abap_true.
      cs_field-is_hidden = abap_true.
    ENDIF.

    "@Consumption.semanticObjectMapping.additionalBinding - the parameters
    "of a navigation to the semantic object
    DATA(lt_mapping) = get_entries( it_annos = it_annos
                                    prefix   = `CONSUMPTION.SEMANTICOBJECTMAPPING.ADDITIONALBINDING` ).
    APPEND LINES OF get_entry_bindings( lt_mapping ) TO cs_field-sem_object_bindings.

    "======= @UI.lineItem - every entry that is no action; the columns are =======
    "the unqualified one's (a qualified one is the table of a presentation
    "variant, get_line_item_columns), an entry hidden: true is none
    DATA(lt_entries) = get_entries( it_annos = it_annos prefix = `UI.LINEITEM` ).
    DATA lv_idx TYPE i.
    DATA ls_line_display TYPE ty_s_field_group.
    LOOP AT lt_entries INTO DATA(ls_entry).
      IF ls_entry-idx = lv_idx.
        CONTINUE.
      ENDIF.
      lv_idx = ls_entry-idx.
      DATA(lv_type) = get_entry_value( it_entries = lt_entries idx = lv_idx prop = `TYPE` ).
      IF lv_type CS `FOR_ACTION` OR lv_type CS `FOR_INTENT`.
        CONTINUE.
      ENDIF.
      "a value that is an association path is a child's value, not this
      "field's entry (parse_path_fields; since 2026-10, third round)
      IF get_entry_value( it_entries = lt_entries idx = lv_idx prop = `VALUE` ) CS `.`.
        CONTINUE.
      ENDIF.
      DATA(ls_line_item) = VALUE ty_s_line_item(
        qualifier           = strip_quotes( get_entry_value( it_entries = lt_entries idx = lv_idx prop = `QUALIFIER` ) )
        position            = to_int( get_entry_value( it_entries = lt_entries idx = lv_idx prop = `POSITION` ) )
        label               = strip_quotes( get_entry_value( it_entries = lt_entries idx = lv_idx prop = `LABEL` ) )
        type                = to_upper( replace( val = strip_quotes( lv_type ) sub = `#` with = `` ) )
        value_qualifier     = strip_quotes( get_entry_value( it_entries = lt_entries idx = lv_idx prop = `VALUEQUALIFIER` ) )
        width               = strip_quotes( get_entry_value( it_entries = lt_entries idx = lv_idx prop = `CSSDEFAULT.WIDTH` ) )
        icon_url            = strip_quotes( get_entry_value( it_entries = lt_entries idx = lv_idx prop = `ICONURL` ) ) ).
      "criticality, its representation, importance and hidden as every
      "entry has them (set_entry_display)
      CLEAR ls_line_display.
      set_entry_display( EXPORTING it_entries = lt_entries
                                   idx        = lv_idx
                         CHANGING  cs_entry   = ls_line_display ).
      ls_line_item-criticality = ls_line_display-criticality.
      ls_line_item-crit_representation = ls_line_display-crit_representation.
      ls_line_item-importance = ls_line_display-importance.
      ls_line_item-hidden = ls_line_display-hidden.
      IF ls_line_item-hidden = `TRUE` OR line_exists( cs_field-line_items[ qualifier = ls_line_item-qualifier ] ).
        CONTINUE.
      ENDIF.
      IF ls_line_item-position = 0.
        "an entry without a position still makes a column - behind the others
        ls_line_item-position = 9999.
      ENDIF.
      APPEND ls_line_item TO cs_field-line_items.
      IF ls_line_item-qualifier IS NOT INITIAL OR cs_field-line_item_pos > 0.
        CONTINUE.
      ENDIF.
      cs_field-line_item_width = ls_line_item-width.
      cs_field-line_item_crit_repr = ls_line_item-crit_representation.
      cs_field-line_item_value_qualifier = ls_line_item-value_qualifier.
      cs_field-line_item_hidden = ls_line_item-hidden.
      cs_field-line_item_icon_url = ls_line_item-icon_url.
      "semanticObjectBinding of a #WITH_INTENT_BASED_NAVIGATION column
      APPEND LINES OF get_nested_bindings( it_entries = lt_entries
                                           idx        = lv_idx
                                           prop       = `SEMANTICOBJECTBINDING` ) TO cs_field-sem_object_bindings.
      "the entry read above - only the importance keeps its # here
      cs_field-line_item_pos = ls_line_item-position.
      cs_field-line_item_importance = strip_quotes( get_entry_value( it_entries = lt_entries idx = lv_idx prop = `IMPORTANCE` ) ).
      cs_field-is_high_importance = xsdbool( cs_field-line_item_importance CS `HIGH` ).
      cs_field-line_item_label = ls_line_item-label.
      cs_field-line_item_crit_field = ls_line_item-criticality.
      cs_field-line_item_type = ls_line_item-type.
      cs_field-line_item_action = ls_line_display-action.
      cs_field-line_item_contact = ls_line_display-contact.
      cs_field-line_item_url = to_upper( strip_quotes(
          get_entry_value( it_entries = lt_entries idx = lv_idx prop = `URL` ) ) ).
      cs_field-line_item_target = to_upper( strip_quotes(
          get_entry_value( it_entries = lt_entries idx = lv_idx prop = `TARGETELEMENT` ) ) ).
      cs_field-line_item_sem_object = strip_quotes(
          get_entry_value( it_entries = lt_entries idx = lv_idx prop = `SEMANTICOBJECT` ) ).
      cs_field-line_item_sem_action = strip_quotes(
          get_entry_value( it_entries = lt_entries idx = lv_idx prop = `SEMANTICOBJECTACTION` ) ).
    ENDLOOP.

    "======= @UI.selectionField =======
    lt_entries = get_entries( it_annos = it_annos prefix = `UI.SELECTIONFIELD` ).
    IF lt_entries IS NOT INITIAL.
      cs_field-is_selection_field = abap_true.
      cs_field-selection_field_pos = to_int( get_entry_value( it_entries = lt_entries idx = lt_entries[ 1 ]-idx prop = `POSITION` ) ).
      IF cs_field-selection_field_pos = 0.
        cs_field-selection_field_pos = 9999.
      ENDIF.
    ENDIF.

    "======= @UI.identification - every entry that is not an action =======
    "is_identification is the unqualified entry - a qualified one belongs
    "to the #IDENTIFICATION_REFERENCE facet of its qualifier only
    lt_entries = get_entries( it_annos = it_annos prefix = `UI.IDENTIFICATION` ).
    CLEAR lv_idx.
    LOOP AT lt_entries INTO ls_entry.
      IF ls_entry-idx = lv_idx.
        CONTINUE.
      ENDIF.
      lv_idx = ls_entry-idx.
      lv_type = get_entry_value( it_entries = lt_entries idx = lv_idx prop = `TYPE` ).
      IF lv_type CS `FOR_ACTION` OR lv_type CS `FOR_INTENT`
        OR get_entry_value( it_entries = lt_entries idx = lv_idx prop = `VALUE` ) CS `.`.
        CONTINUE.
      ENDIF.
      DATA(ls_ident) = VALUE ty_s_field_group(
        qualifier = strip_quotes( get_entry_value( it_entries = lt_entries idx = lv_idx prop = `QUALIFIER` ) )
        position  = to_int( get_entry_value( it_entries = lt_entries idx = lv_idx prop = `POSITION` ) )
        label     = strip_quotes( get_entry_value( it_entries = lt_entries idx = lv_idx prop = `LABEL` ) ) ).
      set_entry_display( EXPORTING it_entries = lt_entries
                                   idx        = lv_idx
                         CHANGING  cs_entry   = ls_ident ).
      IF ls_ident-hidden = `TRUE` OR line_exists( cs_field-identifications[ qualifier = ls_ident-qualifier ] ).
        CONTINUE.
      ENDIF.
      APPEND ls_ident TO cs_field-identifications.
      IF ls_ident-qualifier IS INITIAL.
        cs_field-is_identification = abap_true.
        cs_field-identification_pos = ls_ident-position.
      ENDIF.
    ENDLOOP.

    "======= @UI.fieldGroup - every entry, one per qualifier =======
    lt_entries = get_entries( it_annos = it_annos prefix = `UI.FIELDGROUP` ).
    CLEAR lv_idx.
    LOOP AT lt_entries INTO ls_entry.
      IF ls_entry-idx = lv_idx.
        CONTINUE.
      ENDIF.
      lv_idx = ls_entry-idx.
      "an action of the group is no field of it (parse_actions)
      lv_type = get_entry_value( it_entries = lt_entries idx = lv_idx prop = `TYPE` ).
      IF lv_type CS `FOR_ACTION` OR lv_type CS `FOR_INTENT`
        OR get_entry_value( it_entries = lt_entries idx = lv_idx prop = `VALUE` ) CS `.`.
        CONTINUE.
      ENDIF.
      DATA(ls_group) = VALUE ty_s_field_group(
        qualifier = strip_quotes( get_entry_value( it_entries = lt_entries idx = lv_idx prop = `QUALIFIER` ) )
        position  = to_int( get_entry_value( it_entries = lt_entries idx = lv_idx prop = `POSITION` ) )
        label     = strip_quotes( get_entry_value( it_entries = lt_entries idx = lv_idx prop = `LABEL` ) )
        group_label = strip_quotes( get_entry_value( it_entries = lt_entries idx = lv_idx prop = `GROUPLABEL` ) ) ).
      set_entry_display( EXPORTING it_entries = lt_entries
                                   idx        = lv_idx
                         CHANGING  cs_entry   = ls_group ).
      IF ls_group-qualifier IS INITIAL OR ls_group-hidden = `TRUE`
        OR line_exists( cs_field-field_groups[ qualifier = ls_group-qualifier ] ).
        CONTINUE.
      ENDIF.
      APPEND ls_group TO cs_field-field_groups.
    ENDLOOP.
    IF cs_field-field_groups IS NOT INITIAL.
      cs_field-field_group = cs_field-field_groups[ 1 ]-qualifier.
      cs_field-field_group_pos = cs_field-field_groups[ 1 ]-position.
    ENDIF.

    "======= @UI.connectedFields (since 2026-12) =======
    lt_entries = get_entries( it_annos = it_annos prefix = `UI.CONNECTEDFIELDS` ).
    DATA lv_connected_idx TYPE i.
    LOOP AT lt_entries INTO DATA(ls_connected_entry).
      IF ls_connected_entry-idx = lv_connected_idx.
        CONTINUE.
      ENDIF.
      lv_connected_idx = ls_connected_entry-idx.
      DATA(ls_connected) = VALUE ty_s_connected_field(
        qualifier   = strip_quotes( get_entry_value( it_entries = lt_entries idx = lv_connected_idx prop = `QUALIFIER` ) )
        group_label = strip_quotes( get_entry_value( it_entries = lt_entries idx = lv_connected_idx prop = `GROUPLABEL` ) )
        name        = strip_quotes( get_entry_value( it_entries = lt_entries idx = lv_connected_idx prop = `NAME` ) )
        template    = strip_quotes( get_entry_value( it_entries = lt_entries idx = lv_connected_idx prop = `TEMPLATE` ) ) ).
      IF ls_connected-qualifier IS NOT INITIAL AND ls_connected-name IS NOT INITIAL.
        APPEND ls_connected TO cs_field-connected_fields.
      ENDIF.
    ENDLOOP.

    "======= @UI.dataPoint (array form) =======
    lt_entries = get_entries( it_annos = it_annos prefix = `UI.DATAPOINT` ).
    IF lt_entries IS NOT INITIAL AND lt_entries[ 1 ]-idx > 0.
      DATA(lv_dp_qual) = strip_quotes( get_entry_value( it_entries = lt_entries idx = lt_entries[ 1 ]-idx prop = `QUALIFIER` ) ).
      IF lv_dp_qual IS NOT INITIAL.
        cs_field-datapoint_qualifier = lv_dp_qual.
      ENDIF.
      DATA(lv_dp_crit) = strip_quotes( get_entry_value( it_entries = lt_entries idx = lt_entries[ 1 ]-idx prop = `CRITICALITY` ) ).
      IF lv_dp_crit IS NOT INITIAL.
        cs_field-datapoint_crit_field = to_upper( lv_dp_crit ).
      ENDIF.
      DATA(lv_dp_visual) = get_entry_value( it_entries = lt_entries idx = lt_entries[ 1 ]-idx prop = `VISUALIZATION` ).
      IF lv_dp_visual IS NOT INITIAL.
        cs_field-datapoint_visualization = to_upper( replace( val = strip_quotes( lv_dp_visual ) sub = `#` with = `` ) ).
      ENDIF.
      DATA(lv_dp_target) = get_entry_value( it_entries = lt_entries idx = lt_entries[ 1 ]-idx prop = `TARGETVALUE` ).
      IF lv_dp_target IS NOT INITIAL.
        cs_field-datapoint_target_value = condense( strip_quotes( lv_dp_target ) ).
      ENDIF.
      DATA(lv_dp_target_field) = get_entry_value( it_entries = lt_entries idx = lt_entries[ 1 ]-idx prop = `TARGETVALUEELEMENT` ).
      IF lv_dp_target_field IS NOT INITIAL.
        cs_field-datapoint_target_field = to_upper( strip_quotes( lv_dp_target_field ) ).
      ENDIF.
      DATA(lv_dp_title) = get_entry_value( it_entries = lt_entries idx = lt_entries[ 1 ]-idx prop = `TITLE` ).
      IF lv_dp_title IS NOT INITIAL.
        cs_field-datapoint_title = strip_quotes( lv_dp_title ).
      ENDIF.
      DATA(lv_dp_max) = get_entry_value( it_entries = lt_entries idx = lt_entries[ 1 ]-idx prop = `MAXIMUMVALUE` ).
      IF lv_dp_max IS NOT INITIAL.
        cs_field-datapoint_max_value = condense( strip_quotes( lv_dp_max ) ).
      ENDIF.
      DATA(lv_dp_min) = get_entry_value( it_entries = lt_entries idx = lt_entries[ 1 ]-idx prop = `MINIMUMVALUE` ).
      IF lv_dp_min IS NOT INITIAL.
        cs_field-datapoint_min_value = condense( strip_quotes( lv_dp_min ) ).
      ENDIF.
      DATA(lv_dp_forecast) = get_entry_value( it_entries = lt_entries idx = lt_entries[ 1 ]-idx prop = `FORECASTVALUE` ).
      IF lv_dp_forecast IS NOT INITIAL.
        cs_field-datapoint_forecast_field = to_upper( strip_quotes( lv_dp_forecast ) ).
      ENDIF.
    ENDIF.

    "======= @Consumption.valueHelpDefinition - the first definition =======
    lt_entries = get_entries( it_annos = it_annos prefix = `CONSUMPTION.VALUEHELPDEFINITION` ).
    IF lt_entries IS NOT INITIAL.
      lv_idx = lt_entries[ 1 ]-idx.
      cs_field-value_help-entity_name = to_upper( strip_quotes(
          get_entry_value( it_entries = lt_entries idx = lv_idx prop = `ENTITY.NAME` ) ) ).
      cs_field-value_help-element = to_upper( strip_quotes(
          get_entry_value( it_entries = lt_entries idx = lv_idx prop = `ENTITY.ELEMENT` ) ) ).

      "ADDITIONALBINDING$n$.ELEMENT / .LOCALELEMENT / .USAGE - one without
      "either element binds nothing
      cs_field-value_help-additional_binding = get_nested_bindings( it_entries = lt_entries
                                                                    idx        = lv_idx
                                                                    prop       = `ADDITIONALBINDING` ).
    ENDIF.

    "every definition - the first is value_help (since 2026-12)
    DATA lv_vh_idx TYPE i.
    LOOP AT lt_entries INTO DATA(ls_vh_entry).
      IF ls_vh_entry-idx = lv_vh_idx.
        CONTINUE.
      ENDIF.
      lv_vh_idx = ls_vh_entry-idx.
      APPEND VALUE #(
        entity_name        = to_upper( strip_quotes( get_entry_value( it_entries = lt_entries idx = lv_vh_idx prop = `ENTITY.NAME` ) ) )
        element            = to_upper( strip_quotes( get_entry_value( it_entries = lt_entries idx = lv_vh_idx prop = `ENTITY.ELEMENT` ) ) )
        additional_binding = get_nested_bindings( it_entries = lt_entries
                                                  idx        = lv_vh_idx
                                                  prop       = `ADDITIONALBINDING` )
        qualifier          = strip_quotes( get_entry_value( it_entries = lt_entries idx = lv_vh_idx prop = `QUALIFIER` ) )
        label              = strip_quotes( get_entry_value( it_entries = lt_entries idx = lv_vh_idx prop = `LABEL` ) )
        use_for_validation = is_true( get_entry_value( it_entries = lt_entries idx = lv_vh_idx prop = `USEFORVALIDATION` ) ) )
        TO cs_field-value_helps.
    ENDLOOP.
    IF cs_field-value_helps IS NOT INITIAL.
      cs_field-value_help-qualifier = cs_field-value_helps[ 1 ]-qualifier.
      cs_field-value_help-label = cs_field-value_helps[ 1 ]-label.
      cs_field-value_help-use_for_validation = cs_field-value_helps[ 1 ]-use_for_validation.
    ENDIF.

    "======= @UI.valueCriticality (since 2026-12) =======
    lt_entries = get_entries( it_annos = it_annos prefix = `UI.VALUECRITICALITY` ).
    DATA lv_vc_idx TYPE i.
    LOOP AT lt_entries INTO DATA(ls_vc_entry).
      IF ls_vc_entry-idx = lv_vc_idx.
        CONTINUE.
      ENDIF.
      lv_vc_idx = ls_vc_entry-idx.
      DATA(lv_vc_level) = criticality_level( get_entry_value( it_entries = lt_entries idx = lv_vc_idx prop = `CRITICALITY` ) ).
      IF lv_vc_level IS NOT INITIAL.
        APPEND VALUE #( name  = strip_quotes( get_entry_value( it_entries = lt_entries idx = lv_vc_idx prop = `VALUE` ) )
                        value = lv_vc_level ) TO cs_field-value_criticality.
      ENDIF.
    ENDLOOP.

  ENDMETHOD.


  METHOD parse_facets.

    DATA(lt_entries) = get_entries( it_annos = it_annos prefix = `UI.FACET` ).
    DATA lv_idx TYPE i.
    LOOP AT lt_entries INTO DATA(ls_entry).
      IF ls_entry-idx = lv_idx.
        CONTINUE.
      ENDIF.
      lv_idx = ls_entry-idx.
      DATA(ls_facet) = VALUE ty_s_facet(
        id               = strip_quotes( get_entry_value( it_entries = lt_entries idx = lv_idx prop = `ID` ) )
        parent_id        = strip_quotes( get_entry_value( it_entries = lt_entries idx = lv_idx prop = `PARENTID` ) )
        type             = strip_quotes( get_entry_value( it_entries = lt_entries idx = lv_idx prop = `TYPE` ) )
        label            = strip_quotes( get_entry_value( it_entries = lt_entries idx = lv_idx prop = `LABEL` ) )
        target_qualifier = strip_quotes( get_entry_value( it_entries = lt_entries idx = lv_idx prop = `TARGETQUALIFIER` ) )
        position         = to_int( get_entry_value( it_entries = lt_entries idx = lv_idx prop = `POSITION` ) )
        purpose          = strip_quotes( get_entry_value( it_entries = lt_entries idx = lv_idx prop = `PURPOSE` ) )
        target_element   = to_upper( strip_quotes( get_entry_value( it_entries = lt_entries idx = lv_idx prop = `TARGETELEMENT` ) ) )
        hidden           = hidden_value( get_entry_value( it_entries = lt_entries idx = lv_idx prop = `HIDDEN` ) )
        not_in_preview   = xsdbool( to_upper( get_entry_value( it_entries = lt_entries idx = lv_idx prop = `ISPARTOFPREVIEW` ) ) CS `FALSE` ) ).
      IF ls_facet-id IS INITIAL.
        ls_facet-id = |FACET_{ lines( ct_facet ) + 1 }|.
      ENDIF.
      IF line_exists( ct_facet[ id = ls_facet-id ] ).
        CONTINUE.
      ENDIF.
      APPEND ls_facet TO ct_facet.
    ENDLOOP.

    "a facet of a header collection is header content, whatever its own
    "purpose says - collections nest, so a few rounds (since 2026-12)
    DATA ls_parent TYPE ty_s_facet.
    DO 4 TIMES.
      LOOP AT ct_facet ASSIGNING FIELD-SYMBOL(<ls_child>) WHERE parent_id IS NOT INITIAL.
        READ TABLE ct_facet INTO ls_parent WITH KEY id = <ls_child>-parent_id.
        IF sy-subrc = 0 AND ls_parent-purpose CS `HEADER` AND <ls_child>-purpose NS `HEADER`.
          <ls_child>-purpose = ls_parent-purpose.
        ENDIF.
      ENDLOOP.
    ENDDO.

  ENDMETHOD.


  METHOD parse_actions.

    DATA(lt_entries) = get_entries( it_annos = it_annos prefix = prefix ).
    DATA lv_idx TYPE i.
    LOOP AT lt_entries INTO DATA(ls_entry).
      IF ls_entry-idx = lv_idx.
        CONTINUE.
      ENDIF.
      lv_idx = ls_entry-idx.
      DATA(lv_type) = get_entry_value( it_entries = lt_entries idx = lv_idx prop = `TYPE` ).
      DATA(lv_qualifier) = strip_quotes( get_entry_value( it_entries = lt_entries idx = lv_idx prop = `QUALIFIER` ) ).
      DATA(lv_position) = to_int( get_entry_value( it_entries = lt_entries idx = lv_idx prop = `POSITION` ) ).
      IF lv_position = 0.
        "an entry without a position behind the others - as a column
        lv_position = 9999.
      ENDIF.

      "a menu of actions: its id (id or actionGroupId) and label
      IF lv_type CS `FOR_ACTION_GROUP`.
        DATA(ls_group) = VALUE ty_s_action_group(
          id        = to_upper( strip_quotes( get_entry_value( it_entries = lt_entries idx = lv_idx prop = `ID` ) ) )
          label     = strip_quotes( get_entry_value( it_entries = lt_entries idx = lv_idx prop = `LABEL` ) )
          position  = lv_position
          source    = source
          qualifier = lv_qualifier ).
        IF ls_group-id IS INITIAL.
          ls_group-id = to_upper( strip_quotes( get_entry_value( it_entries = lt_entries idx = lv_idx prop = `ACTIONGROUPID` ) ) ).
        ENDIF.
        IF ls_group-id IS INITIAL OR line_exists( ct_group[ id = ls_group-id source = source ] ).
          CONTINUE.
        ENDIF.
        IF ls_group-label IS INITIAL.
          ls_group-label = ls_group-id.
        ENDIF.
        APPEND ls_group TO ct_group.
        CONTINUE.
      ENDIF.

      IF lv_type NS `FOR_ACTION` AND lv_type NS `FOR_INTENT_BASED_NAVIGATION`.
        CONTINUE.
      ENDIF.
      DATA(ls_action) = VALUE ty_s_action(
        name      = to_upper( strip_quotes( get_entry_value( it_entries = lt_entries idx = lv_idx prop = `DATAACTION` ) ) )
        label     = strip_quotes( get_entry_value( it_entries = lt_entries idx = lv_idx prop = `LABEL` ) )
        position  = lv_position
        source    = source
        inline    = is_true( get_entry_value( it_entries = lt_entries idx = lv_idx prop = `INLINE` ) )
        qualifier = lv_qualifier
        group_id  = to_upper( strip_quotes( get_entry_value( it_entries = lt_entries idx = lv_idx prop = `ACTIONGROUPID` ) ) ) ).
      "#ISOLATED, #CHANGE_SET - and the criticality: a number, #POSITIVE ...
      "or a field, all upper case without the #
      DATA(lv_grouping) = strip_quotes( get_entry_value( it_entries = lt_entries idx = lv_idx prop = `INVOCATIONGROUPING` ) ).
      ls_action-invocation_grouping = to_upper( replace( val = lv_grouping sub = `#` with = `` ) ).
      DATA(lv_crit) = strip_quotes( get_entry_value( it_entries = lt_entries idx = lv_idx prop = `CRITICALITY` ) ).
      ls_action-criticality = to_upper( replace( val = lv_crit sub = `#` with = `` ) ).
      ls_action-determining = is_true( get_entry_value( it_entries = lt_entries idx = lv_idx prop = `DETERMINING` ) ).
      "a navigation: named after its target, never the name of an action
      IF lv_type CS `FOR_INTENT_BASED_NAVIGATION`.
        ls_action-semantic_object = strip_quotes( get_entry_value( it_entries = lt_entries idx = lv_idx prop = `SEMANTICOBJECT` ) ).
        ls_action-semantic_action = strip_quotes( get_entry_value( it_entries = lt_entries idx = lv_idx prop = `SEMANTICOBJECTACTION` ) ).
        IF ls_action-semantic_object IS INITIAL OR ls_action-semantic_action IS INITIAL.
          CONTINUE.
        ENDIF.
        ls_action-name = to_upper( |INTENT~{ ls_action-semantic_object }~{ ls_action-semantic_action }| ).
        "semanticObjectBinding: the parameters the selected rows fill
        ls_action-sem_object_bindings = get_nested_bindings( it_entries = lt_entries
                                                             idx        = lv_idx
                                                             prop       = `SEMANTICOBJECTBINDING` ).
      ENDIF.
      IF ls_action-name IS INITIAL
        OR line_exists( ct_action[ name = ls_action-name source = source qualifier = lv_qualifier ] ).
        CONTINUE.
      ENDIF.
      IF ls_action-label IS INITIAL.
        ls_action-label = ls_action-name.
      ENDIF.
      APPEND ls_action TO ct_action.
    ENDLOOP.

  ENDMETHOD.


  METHOD hidden_value.

    "#(Field) - a path - or 'Field', true or false
    DATA(lv_val) = strip_quotes( val ).
    IF strlen( lv_val ) > 2 AND lv_val(2) = `#(`.
      lv_val = substring( val = lv_val off = 2 ).
      lv_val = replace( val = lv_val sub = `)` with = `` occ = 0 ).
      lv_val = strip_quotes( lv_val ).
    ENDIF.
    lv_val = to_upper( condense( lv_val ) ).
    IF lv_val = `FALSE` OR lv_val = ``.
      RETURN.
    ENDIF.
    result = lv_val.

  ENDMETHOD.


  METHOD criticality_button_type.

    DATA(lv_value) = to_upper( replace( val = strip_quotes( condense( criticality ) ) sub = `#` with = `` ) ).
    result = SWITCH #( lv_value
      WHEN `3` OR `POSITIVE` THEN `Accept`
      WHEN `1` OR `NEGATIVE` THEN `Reject`
      WHEN `2` OR `CRITICAL` THEN `Emphasized`
      ELSE `Default` ).

  ENDMETHOD.


  METHOD is_static_action_line.

    "no line read: nothing says the action is static
    result = xsdbool( components IS NOT INITIAL ).
    LOOP AT components INTO DATA(lv_component).
      DATA(lv_name) = to_upper( lv_component ).
      "%CID_REF: only an instance-bound operation refers to an instance by
      "its content ID - the key groups are named includes, which the flat
      "component list of the RTTI does not name (issue #64)
      IF lv_name = `%CID_REF` OR lv_name = `%KEY` OR lv_name = `%TKY` OR lv_name = `%PKY`.
        result = abap_false.
        RETURN.
      ENDIF.
    ENDLOOP.

  ENDMETHOD.


  METHOD parse_variants.

    "declared here, not in the branches - the transpiled run scopes a
    "declaration to its block
    DATA lt_sort_annos TYPE ty_t_annotation.
    DATA lt_sort TYPE ty_t_entry.
    DATA lv_sidx TYPE i.
    DATA lv_by TYPE string.
    DATA ls_sort TYPE ty_s_entry.
    DATA lt_option_parts TYPE ty_t_entry.
    DATA lt_options TYPE ty_t_entry.
    DATA lt_range_parts TYPE ty_t_entry.
    DATA lt_ranges TYPE ty_t_entry.
    DATA lt_conditions TYPE ty_t_condition.
    DATA lv_oidx TYPE i.
    DATA lv_ridx TYPE i.

    "@UI.presentationVariant - the unqualified one, else the first
    DATA(lt_entries) = get_entries( it_annos = it_annos prefix = `UI.PRESENTATIONVARIANT` ).
    DATA lv_idx TYPE i.
    LOOP AT lt_entries INTO DATA(ls_entry).
      IF get_entry_value( it_entries = lt_entries idx = ls_entry-idx prop = `QUALIFIER` ) IS INITIAL.
        lv_idx = ls_entry-idx.
        EXIT.
      ENDIF.
    ENDLOOP.
    IF lv_idx = 0 AND lt_entries IS NOT INITIAL.
      lv_idx = lt_entries[ 1 ]-idx.
    ENDIF.
    IF lv_idx > 0 AND cs_entity-sort_order IS INITIAL.
      "SORTORDER$n$.BY / .DIRECTION
      LOOP AT lt_entries INTO ls_entry WHERE idx = lv_idx AND prop CP `SORTORDER*`.
        APPEND VALUE #( key = ls_entry-prop value = ls_entry-value ) TO lt_sort_annos.
      ENDLOOP.
      lt_sort = get_entries( it_annos = lt_sort_annos prefix = `SORTORDER` ).
      LOOP AT lt_sort INTO ls_sort.
        IF ls_sort-idx = lv_sidx.
          CONTINUE.
        ENDIF.
        lv_sidx = ls_sort-idx.
        lv_by = to_upper( strip_quotes( get_entry_value( it_entries = lt_sort idx = lv_sidx prop = `BY` ) ) ).
        IF lv_by IS INITIAL.
          CONTINUE.
        ENDIF.
        APPEND VALUE ty_s_sort(
          field      = lv_by
          descending = xsdbool( get_entry_value( it_entries = lt_sort idx = lv_sidx prop = `DIRECTION` ) CS `DESC` ) )
          TO cs_entity-sort_order.
      ENDLOOP.
    ENDIF.
    "its groupBy - the fields the list groups its rows by
    IF lv_idx > 0 AND cs_entity-group_by IS INITIAL.
      LOOP AT lt_entries INTO ls_entry WHERE idx = lv_idx AND prop CP `GROUPBY*`.
        APPEND to_upper( strip_quotes( ls_entry-value ) ) TO cs_entity-group_by.
      ENDLOOP.
    ENDIF.

    "every @UI.presentationVariant - what a card of the overview page shows
    CLEAR lv_idx.
    LOOP AT lt_entries INTO ls_entry.
      IF ls_entry-idx = lv_idx.
        CONTINUE.
      ENDIF.
      lv_idx = ls_entry-idx.
      DATA(ls_variant_pv) = VALUE ty_s_presentation_variant(
        qualifier = strip_quotes( get_entry_value( it_entries = lt_entries idx = lv_idx prop = `QUALIFIER` ) )
        max_items = to_int( get_entry_value( it_entries = lt_entries idx = lv_idx prop = `MAXITEMS` ) ) ).
      IF line_exists( cs_entity-presentation_variants[ qualifier = ls_variant_pv-qualifier ] ).
        CONTINUE.
      ENDIF.
      CLEAR lt_sort_annos.
      DATA lt_viz_annos TYPE ty_t_annotation.
      CLEAR lt_viz_annos.
      LOOP AT lt_entries INTO DATA(ls_part) WHERE idx = lv_idx.
        IF ls_part-prop CP `SORTORDER*`.
          APPEND VALUE #( key = ls_part-prop value = ls_part-value ) TO lt_sort_annos.
        ELSEIF ls_part-prop CP `VISUALIZATIONS*`.
          APPEND VALUE #( key = ls_part-prop value = ls_part-value ) TO lt_viz_annos.
        ELSEIF ls_part-prop CP `GROUPBY*`.
          APPEND to_upper( strip_quotes( ls_part-value ) ) TO ls_variant_pv-group_by.
        ENDIF.
      ENDLOOP.
      lt_sort = get_entries( it_annos = lt_sort_annos prefix = `SORTORDER` ).
      CLEAR lv_sidx.
      LOOP AT lt_sort INTO ls_sort.
        IF ls_sort-idx = lv_sidx.
          CONTINUE.
        ENDIF.
        lv_sidx = ls_sort-idx.
        lv_by = to_upper( strip_quotes( get_entry_value( it_entries = lt_sort idx = lv_sidx prop = `BY` ) ) ).
        IF lv_by IS NOT INITIAL.
          APPEND VALUE ty_s_sort(
            field      = lv_by
            descending = xsdbool( get_entry_value( it_entries = lt_sort idx = lv_sidx prop = `DIRECTION` ) CS `DESC` ) )
            TO ls_variant_pv-sort_order.
        ENDIF.
      ENDLOOP.
      DATA(lt_viz) = get_entries( it_annos = lt_viz_annos prefix = `VISUALIZATIONS` ).
      IF lt_viz IS NOT INITIAL.
        DATA(lv_viz_type) = get_entry_value( it_entries = lt_viz idx = lt_viz[ 1 ]-idx prop = `TYPE` ).
        ls_variant_pv-visualization_type = COND #( WHEN lv_viz_type CS `CHART` THEN `CHART` ELSE `LINEITEM` ).
        ls_variant_pv-visualization_qualifier = strip_quotes(
          get_entry_value( it_entries = lt_viz idx = lt_viz[ 1 ]-idx prop = `QUALIFIER` ) ).
      ELSE.
        ls_variant_pv-visualization_type = `LINEITEM`.
      ENDIF.
      APPEND ls_variant_pv TO cs_entity-presentation_variants.
    ENDLOOP.

    "@UI.selectionVariant - every entry with a filter
    lt_entries = get_entries( it_annos = it_annos prefix = `UI.SELECTIONVARIANT` ).
    CLEAR lv_idx.
    LOOP AT lt_entries INTO ls_entry.
      IF ls_entry-idx = lv_idx.
        CONTINUE.
      ENDIF.
      lv_idx = ls_entry-idx.
      DATA(ls_variant) = VALUE ty_s_selection_variant(
        qualifier = strip_quotes( get_entry_value( it_entries = lt_entries idx = lv_idx prop = `QUALIFIER` ) )
        text      = strip_quotes( get_entry_value( it_entries = lt_entries idx = lv_idx prop = `TEXT` ) )
        filter    = strip_quotes( get_entry_value( it_entries = lt_entries idx = lv_idx prop = `FILTER` ) ) ).
      "selectOptions: SELECTOPTIONS$n$.PROPERTYNAME and its RANGES$m$
      CLEAR lt_option_parts.
      LOOP AT lt_entries INTO DATA(ls_option_part) WHERE idx = lv_idx AND prop CP `SELECTOPTIONS*`.
        APPEND ls_option_part TO lt_option_parts.
      ENDLOOP.
      lt_options = get_entries( it_annos = entries_to_annos( lt_option_parts )
                                prefix   = `SELECTOPTIONS` ).
      CLEAR lv_oidx.
      LOOP AT lt_options INTO DATA(ls_option).
        IF ls_option-idx = lv_oidx.
          CONTINUE.
        ENDIF.
        lv_oidx = ls_option-idx.
        DATA(lv_property) = to_upper( strip_quotes( get_entry_value( it_entries = lt_options
                                                                      idx        = lv_oidx
                                                                      prop       = `PROPERTYNAME` ) ) ).
        CLEAR: lt_range_parts, lt_conditions, lv_ridx.
        LOOP AT lt_options INTO DATA(ls_range_part) WHERE idx = lv_oidx AND prop CP `RANGES*`.
          APPEND ls_range_part TO lt_range_parts.
        ENDLOOP.
        lt_ranges = get_entries( it_annos = entries_to_annos( lt_range_parts )
                                 prefix   = `RANGES` ).
        LOOP AT lt_ranges INTO DATA(ls_range).
          IF ls_range-idx = lv_ridx.
            CONTINUE.
          ENDIF.
          lv_ridx = ls_range-idx.
          APPEND range_to_condition(
            sign   = get_entry_value( it_entries = lt_ranges idx = lv_ridx prop = `SIGN` )
            option = get_entry_value( it_entries = lt_ranges idx = lv_ridx prop = `OPTION` )
            low    = strip_quotes( get_entry_value( it_entries = lt_ranges idx = lv_ridx prop = `LOW` ) )
            high   = strip_quotes( get_entry_value( it_entries = lt_ranges idx = lv_ridx prop = `HIGH` ) ) )
            TO lt_conditions.
        ENDLOOP.
        DATA(lv_option_value) = conditions_to_filter( lt_conditions ).
        IF lv_property IS NOT INITIAL AND lv_option_value IS NOT INITIAL.
          APPEND VALUE #( name = lv_property value = lv_option_value ) TO ls_variant-select_options.
        ENDIF.
      ENDLOOP.
      IF ( ls_variant-filter IS INITIAL AND ls_variant-select_options IS INITIAL )
        OR line_exists( cs_entity-selection_variants[ qualifier = ls_variant-qualifier ] ).
        CONTINUE.
      ENDIF.
      IF ls_variant-text IS INITIAL.
        ls_variant-text = COND #( WHEN ls_variant-qualifier IS NOT INITIAL THEN ls_variant-qualifier
                                  ELSE ls_variant-filter ).
      ENDIF.
      APPEND ls_variant TO cs_entity-selection_variants.
    ENDLOOP.

    "@UI.selectionPresentationVariant - which presentation and selection
    "variant belong together
    lt_entries = get_entries( it_annos = it_annos prefix = `UI.SELECTIONPRESENTATIONVARIANT` ).
    CLEAR lv_idx.
    LOOP AT lt_entries INTO ls_entry.
      IF ls_entry-idx = lv_idx.
        CONTINUE.
      ENDIF.
      lv_idx = ls_entry-idx.
      DATA(ls_spv) = VALUE ty_s_sel_pres_variant(
        qualifier              = strip_quotes( get_entry_value( it_entries = lt_entries idx = lv_idx prop = `QUALIFIER` ) )
        text                   = strip_quotes( get_entry_value( it_entries = lt_entries idx = lv_idx prop = `TEXT` ) )
        presentation_qualifier = strip_quotes( get_entry_value( it_entries = lt_entries
                                                                idx        = lv_idx
                                                                prop       = `PRESENTATIONVARIANTQUALIFIER` ) )
        selection_qualifier    = strip_quotes( get_entry_value( it_entries = lt_entries
                                                                idx        = lv_idx
                                                                prop       = `SELECTIONVARIANTQUALIFIER` ) ) ).
      IF line_exists( cs_entity-sel_pres_variants[ qualifier = ls_spv-qualifier ] ).
        CONTINUE.
      ENDIF.
      APPEND ls_spv TO cs_entity-sel_pres_variants.
    ENDLOOP.

  ENDMETHOD.


  METHOD parse_charts.

    DATA(lt_entries) = get_entries( it_annos = it_annos prefix = `UI.CHART` ).
    DATA lv_idx TYPE i.
    LOOP AT lt_entries INTO DATA(ls_entry).
      IF ls_entry-idx = lv_idx.
        CONTINUE.
      ENDIF.
      lv_idx = ls_entry-idx.
      DATA(ls_chart) = VALUE ty_s_chart(
        qualifier  = strip_quotes( get_entry_value( it_entries = lt_entries idx = lv_idx prop = `QUALIFIER` ) )
        title      = strip_quotes( get_entry_value( it_entries = lt_entries idx = lv_idx prop = `TITLE` ) )
        chart_type = strip_quotes( get_entry_value( it_entries = lt_entries idx = lv_idx prop = `CHARTTYPE` ) )
        description = strip_quotes( get_entry_value( it_entries = lt_entries idx = lv_idx prop = `DESCRIPTION` ) ) ).
      "DIMENSIONS$1$ / MEASURES$1$ - or the non-array DIMENSIONS / MEASURES
      "ACTIONS$n$ - or the non-array ACTIONS (since 2026-12)
      DO 20 TIMES.
        DATA(lv_action_prop) = COND string( WHEN sy-index = 1
                                              AND get_entry_value( it_entries = lt_entries
                                                                   idx        = lv_idx
                                                                   prop       = `ACTIONS.DATAACTION` ) IS NOT INITIAL
                                            THEN `ACTIONS.`
                                            ELSE |ACTIONS${ sy-index }$.| ).
        DATA(lv_data_action) = to_upper( strip_quotes( get_entry_value( it_entries = lt_entries
                                                                         idx        = lv_idx
                                                                         prop       = lv_action_prop && `DATAACTION` ) ) ).
        IF lv_data_action IS INITIAL.
          EXIT.
        ENDIF.
        IF get_entry_value( it_entries = lt_entries idx = lv_idx prop = lv_action_prop && `TYPE` ) NS `FOR_ACTION`
          AND get_entry_value( it_entries = lt_entries idx = lv_idx prop = lv_action_prop && `TYPE` ) IS NOT INITIAL.
          CONTINUE.
        ENDIF.
        APPEND VALUE #( name     = lv_data_action
                        label    = strip_quotes( get_entry_value( it_entries = lt_entries
                                                                  idx        = lv_idx
                                                                  prop       = lv_action_prop && `LABEL` ) )
                        position = sy-index
                        source   = `CHART` ) TO ls_chart-actions.
        IF lv_action_prop = `ACTIONS.`.
          EXIT.
        ENDIF.
      ENDDO.
      LOOP AT ls_chart-actions ASSIGNING FIELD-SYMBOL(<ls_chart_action>) WHERE label IS INITIAL.
        <ls_chart_action>-label = <ls_chart_action>-name.
      ENDLOOP.
      LOOP AT lt_entries INTO DATA(ls_part) WHERE idx = lv_idx.
        IF ls_part-prop CP `DIMENSIONS*`.
          APPEND to_upper( strip_quotes( ls_part-value ) ) TO ls_chart-dimensions.
        ELSEIF ls_part-prop CP `MEASURES*`.
          APPEND to_upper( strip_quotes( ls_part-value ) ) TO ls_chart-measures.
        ENDIF.
      ENDLOOP.
      IF ls_chart-measures IS INITIAL
        OR line_exists( ct_chart[ qualifier = ls_chart-qualifier ] ).
        CONTINUE.
      ENDIF.
      APPEND ls_chart TO ct_chart.
    ENDLOOP.

  ENDMETHOD.


  METHOD get_entries.

    DATA(lv_len) = strlen( prefix ).
    LOOP AT it_annos INTO DATA(ls_anno).
      DATA(lv_key) = to_upper( ls_anno-key ).
      IF strlen( lv_key ) <= lv_len OR lv_key(lv_len) <> prefix.
        CONTINUE.
      ENDIF.
      DATA(lv_rest) = substring( val = lv_key off = lv_len ).
      DATA(ls_entry) = VALUE ty_s_entry( value = ls_anno-value ).
      CASE lv_rest(1).
        WHEN `$`.
          "a copy - val is passed by reference and rest is cleared first
          DATA(lv_indexed) = lv_rest.
          split_index( EXPORTING val  = lv_indexed
                       IMPORTING idx  = ls_entry-idx
                                 rest = lv_rest ).
          IF ls_entry-idx = 0.
            CONTINUE.
          ENDIF.
        WHEN `.`.
          ls_entry-idx = 1.
        WHEN OTHERS.
          "UI.LINEITEMS... - another annotation that only shares the prefix
          CONTINUE.
      ENDCASE.
      IF lv_rest IS NOT INITIAL AND lv_rest(1) = `.`.
        lv_rest = substring( val = lv_rest off = 1 ).
      ENDIF.
      ls_entry-prop = lv_rest.
      APPEND ls_entry TO result.
    ENDLOOP.
    SORT result STABLE BY idx.

  ENDMETHOD.


  METHOD split_index.

    "$12$.LABEL -> 12 / .LABEL
    CLEAR: idx, rest.
    DATA(lv_end) = find( val = val sub = `$` off = 1 ).
    IF lv_end < 2.
      RETURN.
    ENDIF.
    idx = to_int( substring( val = val off = 1 len = lv_end - 1 ) ).
    rest = substring( val = val off = lv_end + 1 ).

  ENDMETHOD.


  METHOD get_entry_value.

    READ TABLE it_entries INTO DATA(ls_entry) WITH KEY idx = idx prop = prop.
    IF sy-subrc = 0.
      result = ls_entry-value.
    ENDIF.

  ENDMETHOD.


  METHOD to_int.

    DATA(lv_val) = strip_quotes( val ).
    IF lv_val IS INITIAL OR lv_val CN `0123456789-`.
      RETURN.
    ENDIF.
    TRY.
        result = lv_val.
      CATCH cx_root.
        result = 0.
    ENDTRY.

  ENDMETHOD.


  METHOD is_true.
    result = xsdbool( to_lower( strip_quotes( val ) ) = `true` ).
  ENDMETHOD.


  METHOD read_raw_annotations.

    DATA(lv_name) = to_upper( entity_name ).
    READ TABLE gt_cache INTO DATA(ls_cache) WITH KEY name = lv_name.
    IF sy-subrc = 0.
      result = ls_cache-raw.
      RETURN.
    ENDIF.

    "XCO where it is chosen or where the annotation service cannot be
    "called (ABAP Cloud); on premise a failed XCO read still has the
    "service to fall back to
    IF get_annotation_reader( ) = cs_anno_reader-xco.
      result = read_annos_xco( lv_name ).
      IF result-entity IS NOT INITIAL OR result-elements IS NOT INITIAL
        OR get_environment( ) = cs_environment-cloud.
        APPEND VALUE #( name = lv_name raw = result ) TO gt_cache.
        RETURN.
      ENDIF.
    ENDIF.

    TRY.
        result = /z2ui5/cl_rap_platform=>read_annos_effective( lv_name ).
        result-with_metadata_extensions = abap_true.
      CATCH cx_root.
        result = /z2ui5/cl_rap_platform=>read_annos_direct( lv_name ).
    ENDTRY.
    result-reader = cs_anno_reader-ddic.
    APPEND VALUE #( name = lv_name raw = result ) TO gt_cache.

  ENDMETHOD.


  METHOD get_ddic_fields.
    "on premise GET_DDIC_FIELD_LIST, in ABAP Cloud nothing - the XCO reader
    "delivers key flags and labels there (z2ui5_cl_rap_platform)
    result = /z2ui5/cl_rap_platform=>get_ddic_fields( io_struct ).
  ENDMETHOD.


  METHOD get_environment.
    "fixed per branch: main is on premise, the branch cloud carries the
    "cloud version of z2ui5_cl_rap_platform (README "ABAP Cloud")
    result = /z2ui5/cl_rap_platform=>get_environment( ).
  ENDMETHOD.


  METHOD set_annotation_reader.

    gv_anno_reader = to_upper( reader ).
    "what was read with the other reader is read again
    CLEAR: gt_cache, gt_assoc_cache, gt_key_cache.

  ENDMETHOD.


  METHOD get_annotation_reader.

    CASE gv_anno_reader.
      WHEN cs_anno_reader-ddic OR cs_anno_reader-xco.
        result = gv_anno_reader.
      WHEN OTHERS.
        result = COND #( WHEN get_environment( ) = cs_environment-on_premise THEN cs_anno_reader-ddic
                         ELSE cs_anno_reader-xco ).
    ENDCASE.

  ENDMETHOD.


  METHOD read_annos_xco.

    TRY.
        CALL METHOD (gc_xco_class)=>(`READ_ANNOTATIONS`)
          EXPORTING
            entity_name = entity_name
          RECEIVING
            result      = result.
        result-reader = cs_anno_reader-xco.
      CATCH cx_root.
        CLEAR result.
    ENDTRY.

  ENDMETHOD.


  METHOD flatten_annotation.

    TYPES:
      BEGIN OF ty_s_frame,
        kind   TYPE string,
        prefix TYPE string,
        count  TYPE i,
        name   TYPE string,
      END OF ty_s_frame.
    DATA lt_stack TYPE STANDARD TABLE OF ty_s_frame WITH EMPTY KEY.
    DATA lv_key TYPE string.
    DATA lv_value TYPE string.
    DATA lv_depth TYPE i.
    FIELD-SYMBOLS <ls_top> TYPE ty_s_frame.

    "ROOT: the property itself; RECORD: its members by name; ARRAY: its
    "entries by position, from 1
    APPEND VALUE #( kind   = `ROOT`
                    prefix = to_upper( condense( property ) ) ) TO lt_stack.

    LOOP AT it_events INTO DATA(ls_event).
      lv_depth = lines( lt_stack ).
      ASSIGN lt_stack[ lv_depth ] TO <ls_top>.

      IF ls_event-kind = cs_anno_event-name.
        <ls_top>-name = to_upper( ls_event-text ).
        CONTINUE.
      ENDIF.
      IF ls_event-kind = cs_anno_event-record_end OR ls_event-kind = cs_anno_event-array_end.
        IF lv_depth > 1.
          DELETE lt_stack INDEX lv_depth.
        ENDIF.
        CONTINUE.
      ENDIF.

      "a value, a record or an array - its key in the frame it stands in
      CASE <ls_top>-kind.
        WHEN `RECORD`.
          lv_key = |{ <ls_top>-prefix }.{ <ls_top>-name }|.
        WHEN `ARRAY`.
          <ls_top>-count = <ls_top>-count + 1.
          lv_key = |{ <ls_top>-prefix }${ <ls_top>-count }$|.
        WHEN OTHERS.
          lv_key = <ls_top>-prefix.
      ENDCASE.

      CASE ls_event-kind.
        WHEN cs_anno_event-record.
          APPEND VALUE #( kind = `RECORD` prefix = lv_key ) TO lt_stack.
          CONTINUE.
        WHEN cs_anno_event-array.
          APPEND VALUE #( kind = `ARRAY` prefix = lv_key ) TO lt_stack.
          CONTINUE.
        WHEN cs_anno_event-string.
          lv_value = |'{ ls_event-text }'|.
        WHEN cs_anno_event-enum.
          lv_value = condense( ls_event-text ).
          IF lv_value IS INITIAL OR lv_value(1) <> `#`.
            lv_value = |#{ lv_value }|.
          ENDIF.
        WHEN cs_anno_event-boolean.
          lv_value = COND #( WHEN ls_event-text = abap_true OR to_lower( condense( ls_event-text ) ) = `true`
                             THEN `true`
                             ELSE `false` ).
        WHEN cs_anno_event-null.
          lv_value = `null`.
        WHEN OTHERS.
          lv_value = condense( ls_event-text ).
      ENDCASE.
      APPEND VALUE #( key = lv_key value = lv_value ) TO result.
    ENDLOOP.

  ENDMETHOD.


  METHOD get_layer_priority.

    CASE to_upper( layer ).
      WHEN cs_anno_layer-customer.
        result = 50.
      WHEN cs_anno_layer-partner.
        result = 40.
      WHEN cs_anno_layer-industry.
        result = 30.
      WHEN cs_anno_layer-localization.
        result = 20.
      WHEN cs_anno_layer-core.
        result = 10.
      WHEN cs_anno_layer-metadata_extension.
        result = 5.
      WHEN cs_anno_layer-direct.
        result = 2.
      WHEN OTHERS.
        result = 1.
    ENDCASE.

  ENDMETHOD.


  METHOD merge_annotation_layers.

    TYPES:
      BEGIN OF ty_s_order,
        priority TYPE i,
        index    TYPE i,
      END OF ty_s_order.
    DATA lt_order TYPE STANDARD TABLE OF ty_s_order WITH EMPTY KEY.
    DATA lt_taken TYPE string_table.
    DATA lt_el_taken TYPE string_table.
    DATA lt_layer_keys TYPE string_table.
    DATA lt_layer_el_keys TYPE string_table.
    DATA lv_key TYPE string.
    DATA lv_element TYPE string.
    DATA lv_composite TYPE string.
    DATA lv_merge TYPE string.

    LOOP AT it_layers INTO DATA(ls_layer).
      APPEND VALUE #( priority = get_layer_priority( ls_layer-layer )
                      index    = sy-tabix ) TO lt_order.
    ENDLOOP.
    SORT lt_order BY priority DESCENDING index ASCENDING.

    LOOP AT lt_order INTO DATA(ls_order).
      ls_layer = it_layers[ ls_order-index ].
      CLEAR: lt_layer_keys, lt_layer_el_keys.

      LOOP AT ls_layer-entity INTO DATA(ls_anno).
        lv_key = to_upper( condense( ls_anno-key ) ).
        IF is_merge_key_taken( key      = lv_key
                               it_taken = lt_taken ) = abap_true.
          CONTINUE.
        ENDIF.
        APPEND VALUE #( key = lv_key value = ls_anno-value ) TO result-entity.
        lv_merge = merge_key( lv_key ).
        IF NOT line_exists( lt_layer_keys[ table_line = lv_merge ] ).
          APPEND lv_merge TO lt_layer_keys.
        ENDIF.
      ENDLOOP.

      "an element's annotations under ELEMENT~KEY, so that the same
      "annotation of two elements stays two
      LOOP AT ls_layer-elements INTO DATA(ls_el).
        lv_element = to_upper( condense( ls_el-element ) ).
        lv_key = to_upper( condense( ls_el-key ) ).
        lv_composite = |{ lv_element }~{ lv_key }|.
        IF is_merge_key_taken( key      = lv_composite
                               it_taken = lt_el_taken ) = abap_true.
          CONTINUE.
        ENDIF.
        APPEND VALUE #( element = lv_element key = lv_key value = ls_el-value ) TO result-elements.
        lv_merge = merge_key( lv_composite ).
        IF NOT line_exists( lt_layer_el_keys[ table_line = lv_merge ] ).
          APPEND lv_merge TO lt_layer_el_keys.
        ENDIF.
      ENDLOOP.

      "taken only after the layer: its own entries do not replace each other
      APPEND LINES OF lt_layer_keys TO lt_taken.
      APPEND LINES OF lt_layer_el_keys TO lt_el_taken.
      IF ls_layer-layer <> cs_anno_layer-direct AND ls_layer-layer <> cs_anno_layer-propagated
        AND ( ls_layer-entity IS NOT INITIAL OR ls_layer-elements IS NOT INITIAL ).
        result-with_metadata_extensions = abap_true.
      ENDIF.
    ENDLOOP.

  ENDMETHOD.


  METHOD merge_key.

    DATA(lv_pos) = find( val = key sub = `$` ).
    result = COND #( WHEN lv_pos > 0 THEN substring( val = key len = lv_pos )
                     ELSE key ).

  ENDMETHOD.


  METHOD is_merge_key_taken.

    DATA(lv_merge) = merge_key( key ).
    IF line_exists( it_taken[ table_line = lv_merge ] ).
      result = abap_true.
      RETURN.
    ENDIF.
    "an array and the same annotation written as one record without
    "brackets (UI.LINEITEM$1$.POSITION and UI.LINEITEM.POSITION) are one
    "annotation, whichever of the two the higher layer has
    DATA(lv_is_array) = xsdbool( lv_merge <> key ).
    LOOP AT it_taken INTO DATA(lv_taken).
      DATA(lv_taken_dot) = |{ lv_taken }.|.
      IF strlen( key ) > strlen( lv_taken_dot )
        AND substring( val = key len = strlen( lv_taken_dot ) ) = lv_taken_dot.
        result = abap_true.
        RETURN.
      ENDIF.
      DATA(lv_merge_dot) = |{ lv_merge }.|.
      IF lv_is_array = abap_true AND strlen( lv_taken ) > strlen( lv_merge_dot )
        AND substring( val = lv_taken len = strlen( lv_merge_dot ) ) = lv_merge_dot.
        result = abap_true.
        RETURN.
      ENDIF.
    ENDLOOP.

  ENDMETHOD.


  METHOD read_entity_annotations.

    DATA(ls_raw) = read_raw_annotations( entity_name ).
    result-name = to_upper( entity_name ).
    apply_annotations( EXPORTING it_entity   = ls_raw-entity
                                 it_elements = VALUE #( )
                       CHANGING  cs_entity   = result ).

  ENDMETHOD.


  METHOD read_field_annotations.

    DATA(lv_field) = to_upper( field_name ).
    DATA(ls_raw) = read_raw_annotations( entity_name ).
    LOOP AT ls_raw-elements INTO DATA(ls_el).
      IF to_upper( ls_el-element ) = lv_field.
        APPEND VALUE ty_s_annotation( key = ls_el-key value = ls_el-value ) TO result.
      ENDIF.
    ENDLOOP.

  ENDMETHOD.


  METHOD names_every_key.

    DATA lt_named TYPE string_table.

    IF key_fields IS INITIAL.
      RETURN.
    ENDIF.
    LOOP AT params INTO DATA(ls_param).
      APPEND to_upper( ls_param-name ) TO lt_named.
    ENDLOOP.
    LOOP AT key_fields INTO DATA(lv_key).
      IF NOT line_exists( lt_named[ table_line = to_upper( lv_key ) ] ).
        RETURN.
      ENDIF.
    ENDLOOP.
    result = abap_true.

  ENDMETHOD.


  METHOD get_key_fields.
    DATA(lv_name) = to_upper( entity_name ).
    READ TABLE gt_key_cache INTO DATA(ls_cached) WITH KEY name = lv_name.
    IF sy-subrc = 0.
      result = ls_cached-keys.
      RETURN.
    ENDIF.
    result = read_entity( lv_name )-keys.
    APPEND VALUE #( name = lv_name keys = result ) TO gt_key_cache.
  ENDMETHOD.


  METHOD get_all_annotations.

    DATA(ls_raw) = read_raw_annotations( entity_name ).
    LOOP AT ls_raw-entity INTO DATA(ls_ea).
      APPEND VALUE ty_s_annotation( key   = |ENTITY.{ ls_ea-key }|
                                    value = ls_ea-value ) TO result.
    ENDLOOP.
    LOOP AT ls_raw-elements INTO DATA(ls_el).
      APPEND VALUE ty_s_annotation( key   = |{ to_upper( ls_el-element ) }.{ ls_el-key }|
                                    value = ls_el-value ) TO result.
    ENDLOOP.

  ENDMETHOD.


  METHOD is_size_category_xs.

    DATA(ls_raw) = read_raw_annotations( entity_name ).
    LOOP AT ls_raw-entity INTO DATA(ls_anno).
      IF is_size_xs_annotation( key = ls_anno-key value = ls_anno-value ) = abap_true.
        result = abap_true.
        RETURN.
      ENDIF.
    ENDLOOP.

  ENDMETHOD.


  METHOD literal.

    "the value as an ABAP SQL literal of the field's type: quotes doubled,
    "dates and times in their internal form, a decimal comma as a point
    result = value.
    CASE is_field-type_kind.
      WHEN `DATS` OR `TIMS`.
        result = normalize_value( result ).
      WHEN `DEC` OR `INT` OR `FLTP`.
        REPLACE ALL OCCURRENCES OF `,` IN result WITH `.`.
        CONDENSE result NO-GAPS.
    ENDCASE.
    result = replace( val = result sub = `'` with = `''` occ = 0 ).
    result = |'{ result }'|.

  ENDMETHOD.


  METHOD set_fields_from_text.

    FIELD-SYMBOLS <lv_field> TYPE any.
    LOOP AT values INTO DATA(ls_value).
      DATA(lv_name) = to_upper( ls_value-name ).
      UNASSIGN <lv_field>.
      ASSIGN COMPONENT lv_name OF STRUCTURE structure TO <lv_field>.
      IF <lv_field> IS NOT ASSIGNED.
        CONTINUE.
      ENDIF.
      DATA(lv_kind) = cl_abap_typedescr=>describe_by_data( <lv_field> )->type_kind.
      TRY.
          IF lv_kind = cl_abap_typedescr=>typekind_date
            OR lv_kind = cl_abap_typedescr=>typekind_time
            OR lv_kind = cl_abap_typedescr=>typekind_hex.
            <lv_field> = normalize_value( ls_value-value ).
          ELSE.
            <lv_field> = ls_value-value.
          ENDIF.
        CATCH cx_root.
          CLEAR <lv_field>.
      ENDTRY.
    ENDLOOP.

  ENDMETHOD.


  METHOD escape_like.
    result = replace( val = val sub = `#` with = `##` occ = 0 ).
    result = replace( val = result sub = `%` with = `#%` occ = 0 ).
    result = replace( val = result sub = `_` with = `#_` occ = 0 ).
    result = replace( val = result sub = `'` with = `''` occ = 0 ).
  ENDMETHOD.


  METHOD is_size_xs_annotation.
    result = xsdbool( to_upper( key ) CS `OBJECTMODEL.RESULTSET.SIZECATEGORY` AND value CS `XS` ).
  ENDMETHOD.


  METHOD is_text_field.
    result = xsdbool( is_field-type_kind = `CHAR` OR is_field-type_kind = `STRING` ).
  ENDMETHOD.


  METHOD build_filter_condition.

    DATA lt_or TYPE string_table.
    DATA lt_not TYPE string_table.
    DATA(lv_name) = is_field-name.
    DATA(lv_text_field) = is_text_field( is_field ).

    IF exact = abap_true.
      result = COND #( WHEN value IS INITIAL THEN |{ lv_name } IS INITIAL|
                       ELSE |{ lv_name } = { literal( is_field = is_field value = value ) }| ).
      RETURN.
    ENDIF.

    SPLIT value AT `;` INTO TABLE DATA(lt_parts).
    LOOP AT lt_parts INTO DATA(lv_part).
      CONDENSE lv_part.
      IF lv_part IS INITIAL.
        CONTINUE.
      ENDIF.

      DATA(lv_cond) = ``.
      DATA(lv_not) = abap_false.
      IF lv_part(1) = `!`.
        lv_not = abap_true.
        lv_part = substring( val = lv_part off = 1 ).
        IF lv_part IS INITIAL.
          CONTINUE.
        ENDIF.
      ENDIF.

      IF lv_part = `=`.
        "= alone: the field is empty (a No of a boolean, the "empty"
        "condition) - added 2026-10, third round
        lv_cond = |{ lv_name } IS INITIAL|.
      ELSEIF lv_part(1) = `=`.
        "=value is the value itself, a .. in it included
        lv_cond = |{ lv_name } = { literal( is_field = is_field value = substring( val = lv_part off = 1 ) ) }|.
      ELSEIF lv_part CS `..`.
        SPLIT lv_part AT `..` INTO DATA(lv_low) DATA(lv_high).
        CONDENSE lv_low.
        CONDENSE lv_high.
        lv_cond = |{ lv_name } BETWEEN { literal( is_field = is_field value = lv_low ) }| &&
                  | AND { literal( is_field = is_field value = lv_high ) }|.
      ELSEIF strlen( lv_part ) > 2 AND ( lv_part(2) = `>=` OR lv_part(2) = `<=` ).
        lv_cond = |{ lv_name } { lv_part(2) } { literal( is_field = is_field value = substring( val = lv_part off = 2 ) ) }|.
      ELSEIF strlen( lv_part ) > 1 AND ( lv_part(1) = `>` OR lv_part(1) = `<` ).
        lv_cond = |{ lv_name } { lv_part(1) } { literal( is_field = is_field value = substring( val = lv_part off = 1 ) ) }|.
      ELSEIF lv_text_field = abap_true.
        "LIKE: the user's * is the wildcard, their own % and _ are escaped
        DATA(lv_like) = escape_like( lv_part ).
        IF lv_like CS `*`.
          lv_like = replace( val = lv_like sub = `*` with = `%` occ = 0 ).
        ELSE.
          lv_like = |%{ lv_like }%|.
        ENDIF.
        lv_cond = |{ lv_name } LIKE '{ lv_like }' ESCAPE '#'|.
      ELSE.
        lv_cond = |{ lv_name } = { literal( is_field = is_field value = lv_part ) }|.
      ENDIF.

      "an excluding part restricts what the others include - since
      "2026-10, third round it is ANDed, as a condition that excludes is
      "in a filter bar
      IF lv_not = abap_true.
        APPEND |NOT ( { lv_cond } )| TO lt_not.
      ELSE.
        APPEND lv_cond TO lt_or.
      ENDIF.
    ENDLOOP.

    IF lines( lt_or ) > 1.
      INSERT |( { concat_lines_of( table = lt_or sep = ` OR ` ) } )| INTO lt_not INDEX 1.
    ELSEIF lines( lt_or ) = 1.
      INSERT lt_or[ 1 ] INTO lt_not INDEX 1.
    ENDIF.
    IF lt_not IS INITIAL.
      RETURN.
    ENDIF.
    IF lines( lt_not ) = 1.
      result = lt_not[ 1 ].
      RETURN.
    ENDIF.
    result = |( { concat_lines_of( table = lt_not sep = ` AND ` ) } )|.

  ENDMETHOD.


  METHOD build_search_condition.

    DATA lt_or TYPE string_table.
    DATA(lv_search) = to_upper( condense( search ) ).
    IF lv_search IS INITIAL.
      RETURN.
    ENDIF.
    lv_search = replace( val = escape_like( lv_search ) sub = `*` with = `%` occ = 0 ).

    "a text or string field - a virtual element is no column. A
    "@Search.defaultSearchElement is searched also when it is @UI.hidden
    "(added 2026-10, third round: STRING fields and hidden search
    "elements; @Search.fuzzinessThreshold is read, the search stays a LIKE)
    LOOP AT get_search_fields( it_fields ) INTO DATA(lv_name).
      APPEND |UPPER( { lv_name } ) LIKE '%{ lv_search }%' ESCAPE '#'| TO lt_or.
    ENDLOOP.

    IF lt_or IS NOT INITIAL.
      result = |( { concat_lines_of( table = lt_or sep = ` OR ` ) } )|.
    ENDIF.

  ENDMETHOD.


  METHOD selection_filter_to_where.

    DATA lt_tokens TYPE ty_t_filter_token.
    DATA lv_failed TYPE abap_bool.
    DATA lv_index TYPE i VALUE 1.

    selection_filter_tokens( EXPORTING filter    = filter
                                       it_fields = it_fields
                             IMPORTING et_tokens = lt_tokens
                                       failed    = lv_failed ).
    IF lv_failed = abap_true OR lt_tokens IS INITIAL.
      RETURN.
    ENDIF.

    result = selection_filter_or( EXPORTING it_tokens = lt_tokens
                                  CHANGING  index     = lv_index
                                            failed    = lv_failed ).
    "a closing parenthesis too many, or anything left over
    IF lv_failed = abap_true OR lv_index <= lines( lt_tokens ).
      CLEAR result.
    ENDIF.

  ENDMETHOD.


  METHOD selection_filter_tokens.

    DATA lv_condition TYPE string.
    DATA lv_word TYPE string.
    DATA lv_open TYPE abap_bool.
    DATA lv_sql TYPE string.
    DATA lv_closing TYPE i.
    DATA lv_head TYPE string.
    DATA lv_field TYPE string.
    DATA lv_op TYPE string.
    DATA lv_value TYPE string.
    DATA lt_words TYPE string_table.

    CLEAR: et_tokens, failed.

    "words separated by blanks; AND, OR and parentheses outside of a quoted
    "value separate the conditions, a condition is Field OP Value
    DATA(lv_filter) = condense( filter ).
    SPLIT lv_filter AT ` ` INTO TABLE lt_words.
    APPEND `` TO lt_words.
    LOOP AT lt_words INTO lv_word.
      "the end, AND or OR: the condition so far is complete
      DATA(lv_upper) = to_upper( lv_word ).
      IF lv_open = abap_false AND ( lv_word IS INITIAL OR lv_upper = `AND` OR lv_upper = `OR` ).
        IF lv_condition IS NOT INITIAL.
          lv_sql = selection_condition_sql( condition = lv_condition
                                            it_fields = it_fields ).
          IF lv_sql IS INITIAL.
            failed = abap_true.
            RETURN.
          ENDIF.
          APPEND VALUE #( kind = `COND` sql = lv_sql ) TO et_tokens.
          CLEAR lv_condition.
        ENDIF.
        IF lv_word IS NOT INITIAL.
          APPEND VALUE #( kind = lv_upper ) TO et_tokens.
        ENDIF.
        CONTINUE.
      ENDIF.

      "opening parentheses in front of a condition
      WHILE lv_open = abap_false AND lv_condition IS INITIAL
        AND strlen( lv_word ) > 0 AND lv_word(1) = `(`.
        APPEND VALUE #( kind = `(` ) TO et_tokens.
        lv_word = substring( val = lv_word off = 1 ).
      ENDWHILE.
      IF lv_word IS INITIAL.
        CONTINUE.
      ENDIF.

      "closing ones behind it - unless they are inside a quoted value
      CLEAR lv_closing.
      DATA(lv_value_open) = xsdbool( lv_open = abap_true OR ( strlen( lv_word ) > 0 AND lv_word(1) = `'` ) ).
      WHILE strlen( lv_word ) > 0 AND substring( val = lv_word off = strlen( lv_word ) - 1 ) = `)`.
        lv_head = substring( val = lv_word len = strlen( lv_word ) - 1 ).
        "a quoted value ends with its quote, not with the parenthesis
        IF lv_value_open = abap_true
          AND NOT ( strlen( lv_head ) > 0 AND substring( val = lv_head off = strlen( lv_head ) - 1 ) = `'` ).
          EXIT.
        ENDIF.
        lv_word = lv_head.
        lv_closing = lv_closing + 1.
      ENDWHILE.

      IF lv_word IS NOT INITIAL.
        lv_condition = COND #( WHEN lv_condition IS INITIAL THEN lv_word ELSE |{ lv_condition } { lv_word }| ).
      ENDIF.

      "a quoted value is open while it has not ended with its quote
      SPLIT lv_condition AT ` ` INTO lv_field lv_op lv_value.
      lv_open = xsdbool( strlen( lv_value ) > 0 AND lv_value(1) = `'`
                         AND ( strlen( lv_value ) = 1
                               OR substring( val = lv_value off = strlen( lv_value ) - 1 ) <> `'` ) ).

      IF lv_closing > 0.
        IF lv_condition IS NOT INITIAL.
          lv_sql = selection_condition_sql( condition = lv_condition
                                            it_fields = it_fields ).
          IF lv_sql IS INITIAL.
            failed = abap_true.
            RETURN.
          ENDIF.
          APPEND VALUE #( kind = `COND` sql = lv_sql ) TO et_tokens.
        ENDIF.
        CLEAR: lv_condition, lv_open.
        DO lv_closing TIMES.
          APPEND VALUE #( kind = `)` ) TO et_tokens.
        ENDDO.
      ENDIF.
    ENDLOOP.

    IF lv_condition IS NOT INITIAL.
      failed = abap_true.
    ENDIF.

  ENDMETHOD.


  METHOD selection_condition_sql.

    DATA lv_field TYPE string.
    DATA lv_op TYPE string.
    DATA lv_value TYPE string.
    DATA(lv_condition) = condense( condition ).
    SPLIT lv_condition AT ` ` INTO lv_field lv_op lv_value.
    lv_field = to_upper( lv_field ).
    lv_op = to_upper( lv_op ).
    READ TABLE it_fields INTO DATA(ls_field) WITH KEY name = lv_field.
    IF sy-subrc <> 0 OR lv_value IS INITIAL.
      RETURN.
    ENDIF.
    DATA(lv_sql_op) = SWITCH string( lv_op
      WHEN `EQ` OR `=`  THEN `=`
      WHEN `NE` OR `<>` THEN `<>`
      WHEN `GT` OR `>`  THEN `>`
      WHEN `GE` OR `>=` THEN `>=`
      WHEN `LT` OR `<`  THEN `<`
      WHEN `LE` OR `<=` THEN `<=` ).
    IF lv_sql_op IS INITIAL.
      RETURN.
    ENDIF.
    result = |{ ls_field-name } { lv_sql_op } { literal( is_field = ls_field value = strip_quotes( condense( lv_value ) ) ) }|.

  ENDMETHOD.


  METHOD selection_filter_or.

    DATA lt_or TYPE string_table.
    DATA lv_and TYPE string.
    DATA ls_next TYPE ty_s_filter_token.

    DO.
      lv_and = selection_filter_and( EXPORTING it_tokens = it_tokens
                                     CHANGING  index     = index
                                               failed    = failed ).
      IF failed = abap_true.
        RETURN.
      ENDIF.
      APPEND lv_and TO lt_or.
      ls_next = VALUE #( it_tokens[ index ] OPTIONAL ).
      IF ls_next-kind <> `OR`.
        EXIT.
      ENDIF.
      index = index + 1.
    ENDDO.

    result = COND #( WHEN lines( lt_or ) = 1 THEN lt_or[ 1 ]
                     ELSE |( { concat_lines_of( table = lt_or sep = ` OR ` ) } )| ).

  ENDMETHOD.


  METHOD selection_filter_and.

    DATA lt_and TYPE string_table.
    DATA lv_part TYPE string.
    DATA ls_token TYPE ty_s_filter_token.
    DATA ls_next TYPE ty_s_filter_token.

    DO.
      ls_token = VALUE #( it_tokens[ index ] OPTIONAL ).
      index = index + 1.
      CASE ls_token-kind.
        WHEN `COND`.
          lv_part = ls_token-sql.
        WHEN `(`.
          lv_part = selection_filter_or( EXPORTING it_tokens = it_tokens
                                         CHANGING  index     = index
                                                   failed    = failed ).
          IF failed = abap_true.
            RETURN.
          ENDIF.
          ls_next = VALUE #( it_tokens[ index ] OPTIONAL ).
          IF ls_next-kind <> `)`.
            failed = abap_true.
            RETURN.
          ENDIF.
          index = index + 1.
        WHEN OTHERS.
          failed = abap_true.
          RETURN.
      ENDCASE.
      APPEND lv_part TO lt_and.
      ls_next = VALUE #( it_tokens[ index ] OPTIONAL ).
      IF ls_next-kind <> `AND`.
        EXIT.
      ENDIF.
      index = index + 1.
    ENDDO.

    result = concat_lines_of( table = lt_and sep = ` AND ` ).

  ENDMETHOD.


  METHOD parse_side_effects.

    DATA(lt_tokens) = tokenize_ddl( source ).
    LOOP AT lt_tokens ASSIGNING FIELD-SYMBOL(<lv_token>).
      <lv_token> = to_upper( <lv_token> ).
    ENDLOOP.
    DATA(lv_count) = lines( lt_tokens ).
    DATA(lv_entity) = to_upper( entity_name ).

    "use side effects; - in the header of a projection or in its behavior
    DATA(lv_idx) = 1.
    WHILE lv_idx + 2 <= lv_count.
      IF lt_tokens[ lv_idx ] = `USE` AND lt_tokens[ lv_idx + 1 ] = `SIDE` AND lt_tokens[ lv_idx + 2 ] = `EFFECTS`
        AND ( lv_idx + 3 > lv_count OR lt_tokens[ lv_idx + 3 ] = `;` ).
        result-use_base = abap_true.
      ENDIF.
      lv_idx = lv_idx + 1.
    ENDWHILE.

    "define behavior for ENTITY ... { - the body of the entity's behavior
    DATA(lv_start) = 0.
    lv_idx = 1.
    WHILE lv_idx + 3 <= lv_count.
      IF lt_tokens[ lv_idx ] = `DEFINE` AND lt_tokens[ lv_idx + 1 ] = `BEHAVIOR`
        AND lt_tokens[ lv_idx + 2 ] = `FOR` AND lt_tokens[ lv_idx + 3 ] = lv_entity.
        lv_start = lv_idx + 4.
        EXIT.
      ENDIF.
      lv_idx = lv_idx + 1.
    ENDWHILE.
    IF lv_start = 0.
      RETURN.
    ENDIF.
    WHILE lv_start <= lv_count AND lt_tokens[ lv_start ] <> `{`.
      lv_start = lv_start + 1.
    ENDWHILE.

    "side effects { ... } at the first level of the body
    DATA(lv_depth) = 0.
    DATA(lv_block) = 0.
    lv_idx = lv_start.
    WHILE lv_idx <= lv_count.
      CASE lt_tokens[ lv_idx ].
        WHEN `{`.
          lv_depth = lv_depth + 1.
        WHEN `}`.
          lv_depth = lv_depth - 1.
          IF lv_depth = 0.
            EXIT.
          ENDIF.
        WHEN `SIDE`.
          IF lv_depth = 1 AND lv_idx + 2 <= lv_count
            AND lt_tokens[ lv_idx + 1 ] = `EFFECTS` AND lt_tokens[ lv_idx + 2 ] = `{`.
            lv_block = lv_idx + 3.
            EXIT.
          ENDIF.
      ENDCASE.
      lv_idx = lv_idx + 1.
    ENDWHILE.
    IF lv_block = 0.
      RETURN.
    ENDIF.

    "its statements, up to the closing brace
    DATA lt_statement TYPE string_table.
    lv_depth = 0.
    lv_idx = lv_block.
    WHILE lv_idx <= lv_count.
      DATA(lv_word) = lt_tokens[ lv_idx ].
      IF lv_word = `}` AND lv_depth = 0.
        EXIT.
      ENDIF.
      CASE lv_word.
        WHEN `(`.
          lv_depth = lv_depth + 1.
        WHEN `)`.
          lv_depth = lv_depth - 1.
      ENDCASE.
      IF lv_word = `;` AND lv_depth = 0.
        APPEND LINES OF parse_side_effect( lt_statement ) TO result-effects.
        CLEAR lt_statement.
      ELSE.
        APPEND lv_word TO lt_statement.
      ENDIF.
      lv_idx = lv_idx + 1.
    ENDWHILE.

  ENDMETHOD.


  METHOD parse_side_effect.

    DATA lt_triggers TYPE ty_t_side_effect.
    DATA(lv_count) = lines( statement ).
    DATA(lv_idx) = 1.
    DATA(lv_action) = ``.

    "determine action NAME executed on TRIGGERS affects TARGETS
    IF lv_count >= 3 AND statement[ 1 ] = `DETERMINE` AND statement[ 2 ] = `ACTION`.
      lv_action = statement[ 3 ].
      lv_idx = 4.
      IF lv_idx + 1 <= lv_count AND statement[ lv_idx ] = `EXECUTED` AND statement[ lv_idx + 1 ] = `ON`.
        lv_idx = lv_idx + 2.
      ENDIF.
    ENDIF.

    "the triggers, up to affects
    WHILE lv_idx <= lv_count AND statement[ lv_idx ] <> `AFFECTS`.
      DATA(lv_word) = statement[ lv_idx ].
      CASE lv_word.
        WHEN `FIELD` OR `ENTITY` OR `ACTION`.
          IF lv_idx + 1 <= lv_count.
            APPEND VALUE #( trigger_kind     = lv_word
                            trigger          = statement[ lv_idx + 1 ]
                            determine_action = lv_action ) TO lt_triggers.
            lv_idx = lv_idx + 1.
          ENDIF.
        WHEN `$SELF`.
          APPEND VALUE #( trigger_kind     = `SELF`
                          determine_action = lv_action ) TO lt_triggers.
      ENDCASE.
      lv_idx = lv_idx + 1.
    ENDWHILE.
    IF lt_triggers IS INITIAL.
      RETURN.
    ENDIF.

    "the targets
    DATA ls_target TYPE ty_s_side_effect.
    lv_idx = lv_idx + 1.
    WHILE lv_idx <= lv_count.
      lv_word = statement[ lv_idx ].
      CASE lv_word.
        WHEN `FIELD`.
          IF lv_idx + 1 <= lv_count.
            APPEND statement[ lv_idx + 1 ] TO ls_target-affects_fields.
            lv_idx = lv_idx + 1.
          ENDIF.
        WHEN `ENTITY`.
          IF lv_idx + 1 <= lv_count.
            APPEND statement[ lv_idx + 1 ] TO ls_target-affects_entities.
            lv_idx = lv_idx + 1.
          ENDIF.
        WHEN `$SELF`.
          ls_target-affects_self = abap_true.
        WHEN `MESSAGES`.
          ls_target-affects_messages = abap_true.
        WHEN `PERMISSIONS`.
          ls_target-affects_permissions = abap_true.
          "( action x ) - what is inside does not matter: they are read
          "again as a whole
          IF lv_idx + 1 <= lv_count AND statement[ lv_idx + 1 ] = `(`.
            WHILE lv_idx <= lv_count AND statement[ lv_idx ] <> `)`.
              lv_idx = lv_idx + 1.
            ENDWHILE.
          ENDIF.
      ENDCASE.
      lv_idx = lv_idx + 1.
    ENDWHILE.

    LOOP AT lt_triggers INTO DATA(ls_trigger).
      ls_target-trigger_kind = ls_trigger-trigger_kind.
      ls_target-trigger = ls_trigger-trigger.
      ls_target-determine_action = ls_trigger-determine_action.
      APPEND ls_target TO result.
    ENDLOOP.

  ENDMETHOD.


  METHOD read_side_effects.

    IF bdef IS INITIAL OR entity_name IS INITIAL.
      RETURN.
    ENDIF.
    DATA(ls_own) = parse_side_effects( source      = read_bdef_source( bdef )
                                       entity_name = entity_name ).
    result = ls_own-effects.
    IF ls_own-use_base = abap_false.
      RETURN.
    ENDIF.

    "a projection: the side effects of the base behavior - the BDEF of the
    "base of the projection's root, the behavior of the entity's base
    DATA(lv_base_bdef) = parse_ddl_associations( read_ddl_source( to_upper( bdef ) ) )-base.
    DATA(lv_base_entity) = parse_ddl_associations( read_ddl_source( to_upper( entity_name ) ) )-base.
    IF lv_base_bdef IS INITIAL OR lv_base_entity IS INITIAL.
      RETURN.
    ENDIF.
    APPEND LINES OF parse_side_effects( source      = read_bdef_source( lv_base_bdef )
                                        entity_name = lv_base_entity )-effects TO result.

  ENDMETHOD.


  METHOD read_bdef_source.

    DATA(lv_bdef) = to_upper( bdef ).
    READ TABLE gt_bdef_source INTO DATA(ls_cached) WITH KEY name = lv_bdef.
    IF sy-subrc = 0.
      result = ls_cached-value.
      RETURN.
    ENDIF.
    IF get_environment( ) = cs_environment-on_premise.
      TRY.
          result = /z2ui5/cl_rap_platform=>read_bdef_source( lv_bdef ).
        CATCH cx_root.
          CLEAR result.
      ENDTRY.
    ENDIF.
    "an empty source as well - one request per BDEF, not per page
    APPEND VALUE #( name = lv_bdef value = result ) TO gt_bdef_source.

  ENDMETHOD.


  METHOD entity_of_type.

    DATA lv_rest TYPE string.
    DATA lv_dummy TYPE string.

    result = to_upper( relative_name ).
    DATA(lv_abs) = to_upper( absolute_name ).
    IF lv_abs NS `\ENTITY=` OR lv_abs CS `\ACTION=`.
      RETURN.
    ENDIF.
    FIND `\ENTITY=` IN lv_abs MATCH OFFSET DATA(lv_off).
    lv_rest = substring( val = lv_abs
                         off = lv_off + 8 ).
    SPLIT lv_rest AT `\` INTO lv_rest lv_dummy.
    IF lv_rest IS NOT INITIAL.
      result = lv_rest.
    ENDIF.

  ENDMETHOD.


  METHOD resolve_crit_calc.

    FIELD-SYMBOLS <lv_threshold> TYPE any.

    result = is_calc.
    DO 4 TIMES.
      DATA(lv_field) = SWITCH string( sy-index
                                      WHEN 1 THEN is_calc-deviation_low_field
                                      WHEN 2 THEN is_calc-tolerance_low_field
                                      WHEN 3 THEN is_calc-tolerance_high_field
                                      ELSE is_calc-deviation_high_field ).
      IF lv_field IS INITIAL.
        CONTINUE.
      ENDIF.
      UNASSIGN <lv_threshold>.
      ASSIGN COMPONENT lv_field OF STRUCTURE row TO <lv_threshold>.
      IF <lv_threshold> IS NOT ASSIGNED.
        CONTINUE.
      ENDIF.
      DATA(lv_value) = condense( |{ <lv_threshold> }| ).
      CASE sy-index.
        WHEN 1.
          result-deviation_low = lv_value.
        WHEN 2.
          result-tolerance_low = lv_value.
        WHEN 3.
          result-tolerance_high = lv_value.
        WHEN OTHERS.
          result-deviation_high = lv_value.
      ENDCASE.
    ENDDO.

  ENDMETHOD.


  METHOD criticality_by_calculation.

    DATA lv_dev_low TYPE decfloat34.
    DATA lv_tol_low TYPE decfloat34.
    DATA lv_tol_high TYPE decfloat34.
    DATA lv_dev_high TYPE decfloat34.

    "a threshold given as a path to another field is not supported - and a
    "failed conversion is not something to rely on (the JS runtime answers
    "one without raising), so the text is checked first
    LOOP AT VALUE string_table( ( is_calc-deviation_low ) ( is_calc-tolerance_low )
                                ( is_calc-tolerance_high ) ( is_calc-deviation_high ) ) INTO DATA(lv_threshold).
      IF condense( lv_threshold ) CN `0123456789.-+eE`.
        RETURN.
      ENDIF.
    ENDLOOP.

    TRY.
        IF is_calc-deviation_low IS NOT INITIAL.
          lv_dev_low = is_calc-deviation_low.
        ENDIF.
        IF is_calc-tolerance_low IS NOT INITIAL.
          lv_tol_low = is_calc-tolerance_low.
        ENDIF.
        IF is_calc-tolerance_high IS NOT INITIAL.
          lv_tol_high = is_calc-tolerance_high.
        ENDIF.
        IF is_calc-deviation_high IS NOT INITIAL.
          lv_dev_high = is_calc-deviation_high.
        ENDIF.
      CATCH cx_root.
        RETURN.
    ENDTRY.

    CASE to_upper( is_calc-improvement_direction ).
      WHEN `MAXIMIZE`.
        IF is_calc-tolerance_low IS INITIAL.
          RETURN.
        ENDIF.
        result = COND #( WHEN value >= lv_tol_low THEN 3
                         WHEN is_calc-deviation_low IS NOT INITIAL AND value >= lv_dev_low THEN 2
                         WHEN is_calc-deviation_low IS INITIAL THEN 2
                         ELSE 1 ).
      WHEN `MINIMIZE`.
        IF is_calc-tolerance_high IS INITIAL.
          RETURN.
        ENDIF.
        result = COND #( WHEN value <= lv_tol_high THEN 3
                         WHEN is_calc-deviation_high IS NOT INITIAL AND value <= lv_dev_high THEN 2
                         WHEN is_calc-deviation_high IS INITIAL THEN 2
                         ELSE 1 ).
      WHEN `TARGET`.
        IF is_calc-tolerance_low IS INITIAL OR is_calc-tolerance_high IS INITIAL.
          RETURN.
        ENDIF.
        IF value >= lv_tol_low AND value <= lv_tol_high.
          result = 3.
        ELSEIF is_calc-deviation_low IS NOT INITIAL AND is_calc-deviation_high IS NOT INITIAL
          AND ( value < lv_dev_low OR value > lv_dev_high ).
          result = 1.
        ELSE.
          result = 2.
        ENDIF.
    ENDCASE.

  ENDMETHOD.


  METHOD normalize_value.
    result = val.
    REPLACE ALL OCCURRENCES OF `-` IN result WITH ``.
    REPLACE ALL OCCURRENCES OF `:` IN result WITH ``.
    CONDENSE result.
  ENDMETHOD.


  METHOD strip_quotes.
    result = val.
    CONDENSE result.
    IF result IS NOT INITIAL.
      IF result(1) = `'`.
        result = result+1.
      ENDIF.
      DATA(lv_len) = strlen( result ) - 1.
      IF lv_len >= 0 AND result+lv_len(1) = `'`.
        result = result(lv_len).
      ENDIF.
    ENDIF.
  ENDMETHOD.


  METHOD detect_boolean.
    DATA(lv_rel_name) = io_elem->get_relative_name( ).
    result = xsdbool( lv_rel_name = `ABAP_BOOLEAN` OR lv_rel_name = `XSDBOOLEAN`
                   OR lv_rel_name = `BOOLE_D`      OR lv_rel_name = `XFELD`
                   OR lv_rel_name = `ABAP_BOOL`    OR lv_rel_name = `FLAG`
                   OR lv_rel_name = `BOOLEAN`      OR lv_rel_name = `XFLAG` ).
  ENDMETHOD.


  METHOD read_associations.
    result = read_associations_level( entity_name = to_upper( entity_name )
                                      level       = 1 ).
  ENDMETHOD.


  METHOD read_associations_level.

    READ TABLE gt_assoc_cache INTO DATA(ls_cache) WITH KEY name = entity_name.
    IF sy-subrc = 0.
      result = ls_cache-associations.
      RETURN.
    ENDIF.

    DATA(lv_source) = read_ddl_source( entity_name ).
    "no DDL source to read (ABAP Cloud, or the XCO reader chosen): the
    "declarations XCO describes, written as DDL for the same parser
    IF lv_source IS INITIAL
      AND ( get_environment( ) = cs_environment-cloud OR get_annotation_reader( ) = cs_anno_reader-xco ).
      TRY.
          CALL METHOD (gc_xco_class)=>(`READ_DDL_SOURCE`)
            EXPORTING
              entity_name = entity_name
            RECEIVING
              result      = lv_source.
        CATCH cx_root.
          CLEAR lv_source.
      ENDTRY.
    ENDIF.
    DATA(ls_parsed) = parse_ddl_associations( lv_source ).
    result = ls_parsed-associations.

    "a projection: what it does not redirect it exposes as the base has it
    IF ls_parsed-base IS NOT INITIAL AND level < 4.
      merge_base_associations( EXPORTING it_base    = read_associations_level( entity_name = ls_parsed-base
                                                                               level       = level + 1 )
                                         it_exposed = ls_parsed-exposed
                               CHANGING  ct_assoc   = result ).
    ENDIF.

    "a composition names no ON condition - the child's association to
    "parent does. Only one level down, so two entities that point at each
    "other end here
    IF level < 3.
      LOOP AT result ASSIGNING FIELD-SYMBOL(<ls_assoc>)
        WHERE is_composition = abap_true AND conditions IS INITIAL.
        <ls_assoc>-conditions = get_parent_conditions(
          it_child_assoc = read_associations_level( entity_name = <ls_assoc>-target
                                                    level       = level + 1 )
          parent         = entity_name ).
      ENDLOOP.
    ENDIF.

    IF level = 1.
      APPEND VALUE #( name = entity_name associations = result ) TO gt_assoc_cache.
    ENDIF.

  ENDMETHOD.


  METHOD read_ddl_source.
    "DDDDLSRC - on premise only; in ABAP Cloud the XCO reader writes the
    "declarations as DDL (read_associations_level)
    IF get_environment( ) = cs_environment-cloud.
      RETURN.
    ENDIF.
    result = /z2ui5/cl_rap_platform=>read_ddl_source( entity_name ).
  ENDMETHOD.


  METHOD tokenize_ddl.

    DATA lv_token TYPE string.
    DATA(lv_length) = strlen( source ).
    DATA(lv_pos) = 0.

    WHILE lv_pos < lv_length.
      DATA(lv_char) = substring( val = source off = lv_pos len = 1 ).
      DATA(lv_next) = ``.
      IF lv_pos + 1 < lv_length.
        lv_next = substring( val = source off = lv_pos + 1 len = 1 ).
      ENDIF.

      "a comment: // or -- to the end of the line, /* to */
      IF ( lv_char = `/` AND ( lv_next = `/` OR lv_next = `*` ) )
        OR ( lv_char = `-` AND lv_next = `-` ).
        IF lv_token IS NOT INITIAL.
          APPEND lv_token TO result.
          CLEAR lv_token.
        ENDIF.
        IF lv_next <> `*`.
          DATA(lv_end) = find( val = source sub = cl_abap_char_utilities=>newline off = lv_pos ).
          lv_pos = COND #( WHEN lv_end < 0 THEN lv_length ELSE lv_end + 1 ).
        ELSE.
          lv_end = find( val = source sub = `*/` off = lv_pos + 2 ).
          lv_pos = COND #( WHEN lv_end < 0 THEN lv_length ELSE lv_end + 2 ).
        ENDIF.
        CONTINUE.
      ENDIF.

      "a literal is one token, whatever it contains
      IF lv_char = `'`.
        IF lv_token IS NOT INITIAL.
          APPEND lv_token TO result.
          CLEAR lv_token.
        ENDIF.
        lv_end = find( val = source sub = `'` off = lv_pos + 1 ).
        IF lv_end < 0.
          lv_end = lv_length - 1.
        ENDIF.
        APPEND substring( val = source off = lv_pos len = lv_end - lv_pos + 1 ) TO result.
        lv_pos = lv_end + 1.
        CONTINUE.
      ENDIF.

      IF lv_char = ` ` OR lv_char = cl_abap_char_utilities=>newline
        OR lv_char = cl_abap_char_utilities=>cr_lf(1)
        OR lv_char = cl_abap_char_utilities=>horizontal_tab.
        IF lv_token IS NOT INITIAL.
          APPEND lv_token TO result.
          CLEAR lv_token.
        ENDIF.
      ELSEIF lv_char CA `[]{}(),;:=`.
        IF lv_token IS NOT INITIAL.
          APPEND lv_token TO result.
          CLEAR lv_token.
        ENDIF.
        APPEND lv_char TO result.
      ELSE.
        lv_token = lv_token && lv_char.
      ENDIF.
      lv_pos = lv_pos + 1.
    ENDWHILE.

    IF lv_token IS NOT INITIAL.
      APPEND lv_token TO result.
    ENDIF.

  ENDMETHOD.


  METHOD parse_ddl_associations.

    DATA(lt_tokens) = tokenize_ddl( source ).
    DATA(lv_count) = lines( lt_tokens ).
    "upper case once - the names are compared and returned upper case
    LOOP AT lt_tokens ASSIGNING FIELD-SYMBOL(<lv_token>).
      <lv_token> = to_upper( <lv_token> ).
    ENDLOOP.

    "every _Name that stands alone - an association the select list exposes
    "or declares (a path _A.Field is one token and does not count)
    LOOP AT lt_tokens INTO DATA(lv_word) WHERE table_line CP `_*`.
      IF lv_word NA `.` AND NOT line_exists( result-exposed[ table_line = lv_word ] ).
        APPEND lv_word TO result-exposed.
      ENDIF.
    ENDLOOP.

    DATA(lv_idx) = 1.
    WHILE lv_idx <= lv_count.
      DATA(lv_token) = lt_tokens[ lv_idx ].

      "as projection on BASE
      IF lv_token = `PROJECTION` AND lv_idx + 2 <= lv_count AND lt_tokens[ lv_idx + 1 ] = `ON`.
        result-base = lt_tokens[ lv_idx + 2 ].
        lv_idx = lv_idx + 3.
        CONTINUE.
      ENDIF.

      "_Alias : redirected to [composition child | parent] TARGET
      IF lv_idx + 3 <= lv_count AND lt_tokens[ lv_idx + 1 ] = `:`
        AND lt_tokens[ lv_idx + 2 ] = `REDIRECTED` AND lt_tokens[ lv_idx + 3 ] = `TO`.
        DATA(ls_redirect) = VALUE ty_s_association( name = lv_token ).
        lv_idx = lv_idx + 4.
        IF lv_idx + 1 <= lv_count AND lt_tokens[ lv_idx ] = `COMPOSITION` AND lt_tokens[ lv_idx + 1 ] = `CHILD`.
          ls_redirect-is_composition = abap_true.
          lv_idx = lv_idx + 2.
        ELSEIF lv_idx <= lv_count AND lt_tokens[ lv_idx ] = `PARENT`.
          ls_redirect-is_to_parent = abap_true.
          lv_idx = lv_idx + 1.
        ENDIF.
        IF lv_idx <= lv_count.
          ls_redirect-target = lt_tokens[ lv_idx ].
          DELETE result-associations WHERE name = ls_redirect-name.
          APPEND ls_redirect TO result-associations.
        ENDIF.
        lv_idx = lv_idx + 1.
        CONTINUE.
      ENDIF.

      IF lv_token <> `ASSOCIATION` AND lv_token <> `COMPOSITION`.
        lv_idx = lv_idx + 1.
        CONTINUE.
      ENDIF.

      DATA(ls_assoc) = VALUE ty_s_association( is_composition = xsdbool( lv_token = `COMPOSITION` ) ).
      lv_idx = lv_idx + 1.

      "[0..*] - the cardinality in brackets
      IF lv_idx <= lv_count AND lt_tokens[ lv_idx ] = `[`.
        WHILE lv_idx <= lv_count AND lt_tokens[ lv_idx ] <> `]`.
          lv_idx = lv_idx + 1.
        ENDWHILE.
        lv_idx = lv_idx + 1.
      ENDIF.
      "of many to one, of exact one to many - the cardinality in words
      IF lv_idx <= lv_count AND lt_tokens[ lv_idx ] = `OF`.
        lv_idx = lv_idx + 1.
        WHILE lv_idx <= lv_count
          AND ( lt_tokens[ lv_idx ] = `EXACT` OR lt_tokens[ lv_idx ] = `ONE`
             OR lt_tokens[ lv_idx ] = `MANY` OR lt_tokens[ lv_idx ] = `TO` ).
          lv_idx = lv_idx + 1.
        ENDWHILE.
      ENDIF.
      IF lv_idx <= lv_count AND lt_tokens[ lv_idx ] = `TO`.
        lv_idx = lv_idx + 1.
      ENDIF.
      IF lv_idx <= lv_count AND lt_tokens[ lv_idx ] = `PARENT`.
        ls_assoc-is_to_parent = abap_true.
        lv_idx = lv_idx + 1.
      ENDIF.
      IF lv_idx + 2 > lv_count OR lt_tokens[ lv_idx + 1 ] <> `AS`.
        "not a declaration this parser knows - e.g. the word in a comment
        "that survived, or an annotation value
        CONTINUE.
      ENDIF.
      ls_assoc-target = lt_tokens[ lv_idx ].
      ls_assoc-name = lt_tokens[ lv_idx + 2 ].
      lv_idx = lv_idx + 3.

      IF lv_idx <= lv_count AND lt_tokens[ lv_idx ] = `ON`.
        lv_idx = lv_idx + 1.
        DATA lt_condition TYPE string_table.
        CLEAR lt_condition.
        WHILE lv_idx <= lv_count.
          lv_token = lt_tokens[ lv_idx ].
          IF lv_token = `ASSOCIATION` OR lv_token = `COMPOSITION` OR lv_token = `{`
            OR lv_token = `}` OR lv_token = `WHERE` OR lv_token = `GROUP` OR lv_token = `UNION`
            OR lv_token = `WITH` OR lv_token = `,` OR lv_token = `;`.
            EXIT.
          ENDIF.
          APPEND lv_token TO lt_condition.
          lv_idx = lv_idx + 1.
        ENDWHILE.
        ls_assoc-conditions = parse_on_condition( it_tokens = lt_condition
                                                  alias     = ls_assoc-name ).
      ENDIF.

      DELETE result-associations WHERE name = ls_assoc-name.
      APPEND ls_assoc TO result-associations.
    ENDWHILE.

  ENDMETHOD.


  METHOD parse_on_condition.

    "a = b AND c = d - every comparison of two fields; one with a literal,
    "a session variable or another operator is no field pair and left out
    DATA(lv_prefix) = |{ alias }.|.
    DATA(lv_prefix_length) = strlen( lv_prefix ).
    DATA(lv_count) = lines( it_tokens ).
    DATA(lv_idx) = 1.

    WHILE lv_idx + 2 <= lv_count.
      IF it_tokens[ lv_idx + 1 ] <> `=`.
        lv_idx = lv_idx + 1.
        CONTINUE.
      ENDIF.
      DATA(lv_left) = it_tokens[ lv_idx ].
      DATA(lv_right) = it_tokens[ lv_idx + 2 ].
      lv_idx = lv_idx + 3.

      "the target's side is the one that starts with the alias
      DATA(lv_target) = ``.
      DATA(lv_local) = ``.
      IF strlen( lv_left ) > lv_prefix_length AND substring( val = lv_left len = lv_prefix_length ) = lv_prefix.
        lv_target = substring( val = lv_left off = lv_prefix_length ).
        lv_local = lv_right.
      ELSEIF strlen( lv_right ) > lv_prefix_length AND substring( val = lv_right len = lv_prefix_length ) = lv_prefix.
        lv_target = substring( val = lv_right off = lv_prefix_length ).
        lv_local = lv_left.
      ELSE.
        CONTINUE.
      ENDIF.

      "$projection.Field, Source.Field or Field - the field is the last part
      IF lv_local(1) = `'` OR lv_local(1) = `#` OR lv_local CS `$SESSION` OR lv_local CS `$PARAMETERS`
        OR lv_local CO `0123456789.-`.
        CONTINUE.
      ENDIF.
      DATA(lv_dot) = find( val = lv_local sub = `.` occ = -1 ).
      IF lv_dot >= 0.
        lv_local = substring( val = lv_local off = lv_dot + 1 ).
      ENDIF.
      IF lv_local IS INITIAL OR lv_target IS INITIAL OR lv_target CS `.`.
        CONTINUE.
      ENDIF.
      APPEND VALUE #( local = lv_local target = lv_target ) TO result.
    ENDWHILE.

  ENDMETHOD.


  METHOD merge_base_associations.

    LOOP AT it_base INTO DATA(ls_base).
      READ TABLE ct_assoc ASSIGNING FIELD-SYMBOL(<ls_own>) WITH KEY name = ls_base-name.
      IF sy-subrc <> 0.
        "only what the projection exposes
        IF it_exposed IS INITIAL OR line_exists( it_exposed[ table_line = ls_base-name ] ).
          APPEND ls_base TO ct_assoc.
        ENDIF.
        CONTINUE.
      ENDIF.
      IF <ls_own>-conditions IS INITIAL.
        <ls_own>-conditions = ls_base-conditions.
      ENDIF.
      IF <ls_own>-is_composition = abap_false AND <ls_own>-is_to_parent = abap_false.
        <ls_own>-is_composition = ls_base-is_composition.
        <ls_own>-is_to_parent = ls_base-is_to_parent.
      ENDIF.
      IF <ls_own>-target IS INITIAL.
        <ls_own>-target = ls_base-target.
      ENDIF.
    ENDLOOP.

  ENDMETHOD.


  METHOD get_parent_conditions.

    DATA(lv_parent) = to_upper( parent ).
    LOOP AT it_child_assoc INTO DATA(ls_assoc) WHERE is_to_parent = abap_true AND target = lv_parent.
      LOOP AT ls_assoc-conditions INTO DATA(ls_condition).
        APPEND VALUE #( local = ls_condition-target target = ls_condition-local ) TO result.
      ENDLOOP.
      RETURN.
    ENDLOOP.

  ENDMETHOD.

  METHOD json_escape.
    result = val.
    result = replace( val = result sub = `\` with = `\\` occ = 0 ).
    result = replace( val = result sub = `"` with = `\"` occ = 0 ).
    result = replace( val = result sub = cl_abap_char_utilities=>cr_lf(1) with = `\r` occ = 0 ).
    result = replace( val = result sub = cl_abap_char_utilities=>newline with = `\n` occ = 0 ).
    result = replace( val = result sub = cl_abap_char_utilities=>horizontal_tab with = `\t` occ = 0 ).
  ENDMETHOD.

  METHOD to_csv.

    FIELD-SYMBOLS <lt_rows> TYPE ANY TABLE.
    FIELD-SYMBOLS <lv_value> TYPE any.
    DATA lt_lines TYPE string_table.
    DATA lt_cells TYPE string_table.

    DATA(lv_crlf) = cl_abap_char_utilities=>cr_lf.
    LOOP AT it_fields INTO DATA(ls_field).
      APPEND |"{ replace( val = ls_field-label sub = `"` with = `""` occ = 0 ) }"| TO lt_cells.
    ENDLOOP.
    APPEND concat_lines_of( table = lt_cells sep = `;` ) TO lt_lines.

    IF data IS BOUND.
      ASSIGN data->* TO <lt_rows>.
      LOOP AT <lt_rows> ASSIGNING FIELD-SYMBOL(<ls_row>).
        CLEAR lt_cells.
        LOOP AT it_fields INTO ls_field.
          DATA(lv_text) = ``.
          UNASSIGN <lv_value>.
          ASSIGN COMPONENT ls_field-name OF STRUCTURE <ls_row> TO <lv_value>.
          IF <lv_value> IS ASSIGNED.
            lv_text = get_export_text( is_field = ls_field
                                       value    = <lv_value> ).
          ENDIF.
          APPEND |"{ replace( val = lv_text sub = `"` with = `""` occ = 0 ) }"| TO lt_cells.
        ENDLOOP.
        APPEND concat_lines_of( table = lt_cells sep = `;` ) TO lt_lines.
      ENDLOOP.
    ENDIF.

    result = concat_lines_of( table = lt_lines sep = lv_crlf ) && lv_crlf.

  ENDMETHOD.


  METHOD get_export_text.

    CASE is_field-type_kind.
      WHEN `DATS`.
        IF value IS NOT INITIAL.
          DATA(lv_date) = CONV string( value ).
          result = |{ lv_date(4) }-{ lv_date+4(2) }-{ lv_date+6(2) }|.
        ENDIF.
      WHEN `TIMS`.
        DATA(lv_time) = CONV string( value ).
        result = |{ lv_time(2) }:{ lv_time+2(2) }:{ lv_time+4(2) }|.
      WHEN OTHERS.
        "a template - CONV string( ) puts the sign of -12.50 behind it
        result = condense( |{ value }| ).
    ENDCASE.

  ENDMETHOD.


  METHOD to_pdf.

    "A4 landscape in points, the font sizes, the height of a line and
    "the average width of a character (Helvetica, 8 pt) in tenths
    CONSTANTS lc_page_width TYPE i VALUE 842.
    CONSTANTS lc_page_height TYPE i VALUE 595.
    CONSTANTS lc_margin TYPE i VALUE 30.
    CONSTANTS lc_size TYPE i VALUE 8.
    CONSTANTS lc_title_size TYPE i VALUE 12.
    CONSTANTS lc_line TYPE i VALUE 12.
    CONSTANTS lc_char_tenths TYPE i VALUE 45.
    CONSTANTS lc_pages TYPE string VALUE `%PAGES%`.

    TYPES:
      BEGIN OF ty_s_column,
        x       TYPE i,
        width   TYPE i,
        chars   TYPE i,
        numeric TYPE abap_bool,
      END OF ty_s_column.
    DATA lt_columns TYPE STANDARD TABLE OF ty_s_column WITH EMPTY KEY.
    DATA lt_rows TYPE STANDARD TABLE OF string_table WITH EMPTY KEY.
    DATA lt_header TYPE string_table.
    DATA lt_streams TYPE string_table.
    DATA lt_offsets TYPE STANDARD TABLE OF i WITH EMPTY KEY.
    DATA lv_stream TYPE string.
    DATA lt_cells TYPE string_table.
    DATA lv_column TYPE i.
    FIELD-SYMBOLS <lt_rows> TYPE ANY TABLE.
    FIELD-SYMBOLS <lv_value> TYPE any.

    DATA(lv_nl) = cl_abap_char_utilities=>newline.

    "the texts: header and rows
    LOOP AT it_fields INTO DATA(ls_field).
      APPEND ls_field-label TO lt_header.
      APPEND VALUE #( chars   = strlen( ls_field-label )
                      numeric = xsdbool( ls_field-type_kind = `INT` OR ls_field-type_kind = `DEC`
                                         OR ls_field-type_kind = `FLTP` ) ) TO lt_columns.
    ENDLOOP.
    IF lt_columns IS INITIAL.
      RETURN.
    ENDIF.
    IF data IS BOUND.
      ASSIGN data->* TO <lt_rows>.
      LOOP AT <lt_rows> ASSIGNING FIELD-SYMBOL(<ls_row>).
        CLEAR: lt_cells, lv_column.
        LOOP AT it_fields INTO ls_field.
          lv_column = lv_column + 1.
          DATA(lv_text) = ``.
          UNASSIGN <lv_value>.
          ASSIGN COMPONENT ls_field-name OF STRUCTURE <ls_row> TO <lv_value>.
          IF <lv_value> IS ASSIGNED.
            lv_text = get_export_text( is_field = ls_field
                                       value    = <lv_value> ).
          ENDIF.
          APPEND lv_text TO lt_cells.
          ASSIGN lt_columns[ lv_column ] TO FIELD-SYMBOL(<ls_col>).
          <ls_col>-chars = nmax( val1 = <ls_col>-chars
                                 val2 = strlen( lv_text ) ).
        ENDLOOP.
        APPEND lt_cells TO lt_rows.
      ENDLOOP.
    ENDIF.

    "the widths: as many characters as the longest text, 4 to 40 - shrunk
    "together where they do not fit the page
    DATA(lv_available) = lc_page_width - 2 * lc_margin.
    DATA(lv_total) = 0.
    LOOP AT lt_columns ASSIGNING <ls_col>.
      <ls_col>-chars = nmin( val1 = 40
                             val2 = nmax( val1 = 4
                                          val2 = <ls_col>-chars ) ) + 1.
      lv_total = lv_total + <ls_col>-chars.
    ENDLOOP.
    DATA(lv_x) = lc_margin.
    LOOP AT lt_columns ASSIGNING <ls_col>.
      IF lv_total * lc_char_tenths / 10 > lv_available.
        <ls_col>-width = <ls_col>-chars * lv_available / lv_total.
      ELSE.
        <ls_col>-width = <ls_col>-chars * lc_char_tenths / 10.
      ENDIF.
      <ls_col>-x = lv_x.
      lv_x = lv_x + <ls_col>-width.
      "what fits, the gap to the next column left
      <ls_col>-chars = nmax( val1 = 1
                             val2 = ( <ls_col>-width - 4 ) * 10 / lc_char_tenths ).
    ENDLOOP.
    DATA(lv_right) = lv_x.

    "the pages: title (first page), header, rows, page number
    DATA(lv_y) = 0.
    DATA(lv_page) = 0.
    DATA(lv_row) = 0.
    DATA(lv_row_count) = lines( lt_rows ).
    WHILE lv_page = 0 OR lv_row < lv_row_count.
      lv_page = lv_page + 1.
      CLEAR lv_stream.
      lv_y = lc_page_height - lc_margin - lc_title_size.
      IF lv_page = 1 AND title IS NOT INITIAL.
        lv_stream = |BT /F2 { lc_title_size } Tf { lc_margin } { lv_y } Td ({ pdf_escape( title ) }) Tj ET{ lv_nl }|.
        lv_y = lv_y - lc_line * 2.
      ENDIF.

      "the header, a line below it
      LOOP AT lt_header INTO lv_text.
        DATA(ls_col) = lt_columns[ sy-tabix ].
        IF strlen( lv_text ) > ls_col-chars.
          lv_text = substring( val = lv_text len = ls_col-chars ).
        ENDIF.
        DATA(lv_head_x) = ls_col-x.
        IF ls_col-numeric = abap_true.
          lv_head_x = nmax( val1 = ls_col-x
                            val2 = ls_col-x + ls_col-width - 4 - strlen( lv_text ) * lc_char_tenths / 10 ).
        ENDIF.
        lv_stream = lv_stream && |BT /F2 { lc_size } Tf { lv_head_x } { lv_y } Td ({ pdf_escape( lv_text ) }) Tj ET{ lv_nl }|.
      ENDLOOP.
      lv_stream = lv_stream && |0.5 w { lc_margin } { lv_y - 3 } m { lv_right } { lv_y - 3 } l S{ lv_nl }|.
      lv_y = lv_y - lc_line - 2.

      "the rows, as many as fit
      WHILE lv_row < lv_row_count AND lv_y > lc_margin + lc_line.
        lv_row = lv_row + 1.
        lt_cells = lt_rows[ lv_row ].
        LOOP AT lt_cells INTO lv_text.
          ls_col = lt_columns[ sy-tabix ].
          DATA(lv_cut) = abap_false.
          IF strlen( lv_text ) > ls_col-chars.
            lv_text = substring( val = lv_text len = nmax( val1 = 1 val2 = ls_col-chars - 1 ) ).
            lv_cut = abap_true.
          ENDIF.
          DATA(lv_cell_x) = ls_col-x.
          IF ls_col-numeric = abap_true AND lv_cut = abap_false.
            lv_cell_x = nmax( val1 = ls_col-x
                              val2 = ls_col-x + ls_col-width - 4 - strlen( lv_text ) * lc_char_tenths / 10 ).
          ENDIF.
          DATA(lv_cell) = pdf_escape( lv_text ).
          IF lv_cut = abap_true.
            "the ellipsis of WinAnsiEncoding
            lv_cell = lv_cell && `\205`.
          ENDIF.
          lv_stream = lv_stream && |BT /F1 { lc_size } Tf { lv_cell_x } { lv_y } Td ({ lv_cell }) Tj ET{ lv_nl }|.
        ENDLOOP.
        lv_y = lv_y - lc_line.
      ENDWHILE.

      lv_stream = lv_stream && |BT /F1 { lc_size } Tf { lc_page_width - lc_margin - 30 } { lc_margin - 10 } Td ({ lv_page } / { lc_pages }) Tj ET|.
      APPEND lv_stream TO lt_streams.
    ENDWHILE.

    "the objects: 1 catalog, 2 pages, 3 and 4 the fonts, then per page the
    "page and its content
    DATA(lv_count) = lines( lt_streams ).
    DATA(lv_kids) = ``.
    DO lv_count TIMES.
      lv_kids = |{ lv_kids }{ 3 + 2 * sy-index } 0 R |.
    ENDDO.
    DATA(lt_objects) = VALUE string_table(
      ( `<< /Type /Catalog /Pages 2 0 R >>` )
      ( |<< /Type /Pages /Kids [{ lv_kids }] /Count { lv_count } >>| )
      ( `<< /Type /Font /Subtype /Type1 /BaseFont /Helvetica /Encoding /WinAnsiEncoding >>` )
      ( `<< /Type /Font /Subtype /Type1 /BaseFont /Helvetica-Bold /Encoding /WinAnsiEncoding >>` ) ).
    LOOP AT lt_streams INTO lv_stream.
      DATA(lv_content) = 4 + 2 * sy-tabix.
      APPEND |<< /Type /Page /Parent 2 0 R /MediaBox [0 0 { lc_page_width } { lc_page_height }] |
          && |/Resources << /Font << /F1 3 0 R /F2 4 0 R >> >> /Contents { lv_content } 0 R >>| TO lt_objects.
      lv_stream = replace( val  = lv_stream
                           sub  = lc_pages
                           with = |{ lv_count }|
                           occ  = 0 ).
      APPEND |<< /Length { strlen( lv_stream ) } >>{ lv_nl }stream{ lv_nl }{ lv_stream }{ lv_nl }endstream| TO lt_objects.
    ENDLOOP.

    "ASCII only - the offsets of the cross-reference table are lengths
    result = |%PDF-1.4{ lv_nl }|.
    LOOP AT lt_objects INTO DATA(lv_object).
      APPEND strlen( result ) TO lt_offsets.
      result = result && |{ sy-tabix } 0 obj{ lv_nl }{ lv_object }{ lv_nl }endobj{ lv_nl }|.
    ENDLOOP.
    DATA(lv_xref) = strlen( result ).
    result = result && |xref{ lv_nl }0 { lines( lt_objects ) + 1 }{ lv_nl }0000000000 65535 f { lv_nl }|.
    LOOP AT lt_offsets INTO DATA(lv_offset).
      result = result && |{ lv_offset WIDTH = 10 ALIGN = RIGHT PAD = '0' } 00000 n { lv_nl }|.
    ENDLOOP.
    result = result && |trailer{ lv_nl }<< /Size { lines( lt_objects ) + 1 } /Root 1 0 R >>{ lv_nl }|
                    && |startxref{ lv_nl }{ lv_xref }{ lv_nl }%%EOF{ lv_nl }|.

  ENDMETHOD.


  METHOD pdf_escape.

    CONSTANTS lc_euro TYPE x LENGTH 3 VALUE 'E282AC'.
    DATA lv_byte1 TYPE i.
    DATA lv_byte2 TYPE i.
    DATA lv_code TYPE i.

    result = replace( val = val sub = `\` with = `\\` occ = 0 ).
    result = replace( val = result sub = `(` with = `\(` occ = 0 ).
    result = replace( val = result sub = `)` with = `\)` occ = 0 ).
    "ASCII only - as it is
    IF xstrlen( to_utf8( result ) ) = strlen( result ).
      RETURN.
    ENDIF.

    DATA(lv_in) = result.
    CLEAR result.
    DO strlen( lv_in ) TIMES.
      DATA(lv_char) = substring( val = lv_in off = sy-index - 1 len = 1 ).
      DATA(lv_bytes) = to_utf8( lv_char ).
      CASE xstrlen( lv_bytes ).
        WHEN 1.
          result = result && lv_char.
          CONTINUE.
        WHEN 2.
          "U+0080 to U+07FF - WinAnsiEncoding is Latin-1 from U+00A0 on
          lv_byte1 = lv_bytes+0(1).
          lv_byte2 = lv_bytes+1(1).
          lv_code = ( lv_byte1 MOD 32 ) * 64 + lv_byte2 MOD 64.
          IF lv_code < 160 OR lv_code > 255.
            lv_code = 63.
          ENDIF.
        WHEN OTHERS.
          "the euro sign, else ?
          lv_code = COND #( WHEN lv_bytes = lc_euro THEN 128 ELSE 63 ).
      ENDCASE.
      IF lv_code = 63.
        result = result && `?`.
      ELSE.
        result = |{ result }\\{ lv_code DIV 64 }{ lv_code MOD 64 DIV 8 }{ lv_code MOD 8 }|.
      ENDIF.
    ENDDO.

  ENDMETHOD.


  METHOD to_utf8.
    result = cl_abap_conv_codepage=>create_out( )->convert( val ).
    IF bom = abap_true.
      result = `EFBBBF` && result.
    ENDIF.
  ENDMETHOD.


  METHOD base64_encode.

    CONSTANTS lc_alphabet TYPE string VALUE `ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789+/`.
    DATA lv_byte TYPE x LENGTH 1.
    DATA lv_b1 TYPE i.
    DATA lv_b2 TYPE i.
    DATA lv_b3 TYPE i.

    IF val IS INITIAL.
      RETURN.
    ENDIF.

    "the kernel first - one call instead of a loop over every byte (a file
    "of some MB is millions of steps in ABAP); the loop below only where
    "the class cannot be called
    TRY.
        CALL METHOD (gc_base64_class)=>(`ENCODE_X_BASE64`)
          EXPORTING
            unencoded = val
          RECEIVING
            encoded   = result.
        IF result IS NOT INITIAL.
          RETURN.
        ENDIF.
      CATCH cx_root ##NO_HANDLER.
        "the loop below
    ENDTRY.
    CLEAR result.

    DATA(lv_length) = xstrlen( val ).
    DATA(lv_offset) = 0.
    WHILE lv_offset < lv_length.
      DATA(lv_rest) = lv_length - lv_offset.
      lv_byte = val+lv_offset(1).
      lv_b1 = lv_byte.
      CLEAR: lv_b2, lv_b3.
      IF lv_rest > 1.
        DATA(lv_next) = lv_offset + 1.
        lv_byte = val+lv_next(1).
        lv_b2 = lv_byte.
      ENDIF.
      IF lv_rest > 2.
        lv_next = lv_offset + 2.
        lv_byte = val+lv_next(1).
        lv_b3 = lv_byte.
      ENDIF.
      DATA(lv_triple) = lv_b1 * 65536 + lv_b2 * 256 + lv_b3.
      DATA(lv_c1) = lv_triple DIV 262144.
      DATA(lv_c2) = ( lv_triple DIV 4096 ) MOD 64.
      DATA(lv_c3) = ( lv_triple DIV 64 ) MOD 64.
      DATA(lv_c4) = lv_triple MOD 64.
      result = result && lc_alphabet+lv_c1(1) && lc_alphabet+lv_c2(1).
      result = result && COND string( WHEN lv_rest > 1 THEN lc_alphabet+lv_c3(1) ELSE `=` ).
      result = result && COND string( WHEN lv_rest > 2 THEN lc_alphabet+lv_c4(1) ELSE `=` ).
      lv_offset = lv_offset + 3.
    ENDWHILE.

  ENDMETHOD.

  METHOD url_encode.

    CONSTANTS lc_unreserved TYPE string VALUE `ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789-_.~`.
    DATA lv_char TYPE string.
    DATA lv_run TYPE string.
    DATA lv_bytes TYPE xstring.
    DATA lv_byte TYPE x LENGTH 1.
    DATA lv_offset TYPE i.

    "the characters to encode are collected and converted to UTF-8 as one
    "run (abap-util's url_encode): one conversion per run instead of one per
    "byte, and a character outside the BMP keeps its two UTF-16 halves
    "together
    DATA(lv_text) = CONV string( val ).
    DATA(lv_length) = strlen( lv_text ).
    DATA(lv_pos) = 0.
    WHILE lv_pos <= lv_length.
      IF lv_pos < lv_length.
        lv_char = substring( val = lv_text off = lv_pos len = 1 ).
        "a blank is checked by itself: as a pattern it is empty
        IF lv_char = ` ` OR lv_char CN lc_unreserved.
          lv_run = lv_run && lv_char.
          lv_pos = lv_pos + 1.
          CONTINUE.
        ENDIF.
      ENDIF.
      IF lv_run IS NOT INITIAL.
        lv_bytes = to_utf8( lv_run ).
        lv_offset = 0.
        WHILE lv_offset < xstrlen( lv_bytes ).
          lv_byte = lv_bytes+lv_offset(1).
          result = |{ result }%{ lv_byte }|.
          lv_offset = lv_offset + 1.
        ENDWHILE.
        CLEAR lv_run.
      ENDIF.
      IF lv_pos < lv_length.
        result = result && lv_char.
      ENDIF.
      lv_pos = lv_pos + 1.
    ENDWHILE.

  ENDMETHOD.


  METHOD url_decode.
    result = cl_abap_conv_codepage=>create_in( )->convert( percent_decode( val ) ).
  ENDMETHOD.


  METHOD percent_decode.

    DATA lv_char TYPE string.
    DATA lv_hex TYPE string.
    DATA lv_run TYPE string.
    DATA lv_run_bytes TYPE xstring.
    DATA lv_byte TYPE x LENGTH 1.

    "the text between two escapes is converted as one run - one conversion
    "per run instead of one per character
    DATA(lv_text) = CONV string( val ).
    DATA(lv_length) = strlen( lv_text ).
    DATA(lv_pos) = 0.
    WHILE lv_pos < lv_length.
      lv_char = substring( val = lv_text off = lv_pos len = 1 ).
      CLEAR lv_hex.
      IF lv_char = `%` AND lv_pos + 2 < lv_length.
        lv_hex = to_upper( substring( val = lv_text off = lv_pos + 1 len = 2 ) ).
      ENDIF.
      IF lv_hex IS NOT INITIAL AND lv_hex CO `0123456789ABCDEF`.
        IF lv_run IS NOT INITIAL.
          lv_run_bytes = to_utf8( lv_run ).
          CONCATENATE result lv_run_bytes INTO result IN BYTE MODE.
          CLEAR lv_run.
        ENDIF.
        lv_byte = lv_hex.
        CONCATENATE result lv_byte INTO result IN BYTE MODE.
        lv_pos = lv_pos + 3.
        CONTINUE.
      ENDIF.
      IF lv_char = `+`.
        lv_char = ` `.
      ENDIF.
      lv_run = lv_run && lv_char.
      lv_pos = lv_pos + 1.
    ENDWHILE.
    IF lv_run IS NOT INITIAL.
      lv_run_bytes = to_utf8( lv_run ).
      CONCATENATE result lv_run_bytes INTO result IN BYTE MODE.
    ENDIF.

  ENDMETHOD.


  METHOD parse_url_query.

    DATA(lv_query) = CONV string( query ).
    IF lv_query IS NOT INITIAL AND lv_query(1) = `?`.
      lv_query = substring( val = lv_query off = 1 ).
    ENDIF.
    SPLIT lv_query AT `&` INTO TABLE DATA(lt_pairs).
    LOOP AT lt_pairs INTO DATA(lv_pair) WHERE table_line IS NOT INITIAL.
      SPLIT lv_pair AT `=` INTO DATA(lv_name) DATA(lv_value).
      APPEND VALUE #( name  = url_decode( lv_name )
                      value = url_decode( lv_value ) ) TO result.
    ENDLOOP.

  ENDMETHOD.


  METHOD get_read_info.
    DATA(ls_raw) = read_raw_annotations( entity_name ).
    result = parse_read_info( it_entity   = ls_raw-entity
                              it_elements = ls_raw-elements ).
  ENDMETHOD.


  METHOD parse_read_info.

    DATA lt_names TYPE string_table.
    DATA lt_annos TYPE ty_t_annotation.
    DATA lv_name TYPE string.
    DATA ls_field TYPE ty_s_field_info.

    LOOP AT it_entity INTO DATA(ls_anno).
      IF to_upper( ls_anno-key ) = `OBJECTMODEL.QUERY.IMPLEMENTEDBY`.
        result-query_class = annotation_class( ls_anno-value ).
      ENDIF.
    ENDLOOP.

    "the elements in the order of their annotations, each read like a field
    LOOP AT it_elements INTO DATA(ls_element).
      lv_name = to_upper( ls_element-element ).
      IF NOT line_exists( lt_names[ table_line = lv_name ] ).
        APPEND lv_name TO lt_names.
      ENDIF.
    ENDLOOP.
    LOOP AT lt_names INTO lv_name.
      CLEAR lt_annos.
      LOOP AT it_elements INTO ls_element.
        IF to_upper( ls_element-element ) = lv_name.
          APPEND VALUE #( key = ls_element-key value = ls_element-value ) TO lt_annos.
        ENDIF.
      ENDLOOP.
      ls_field = VALUE #( name = lv_name ).
      parse_field_annotations( EXPORTING it_annos = lt_annos
                               CHANGING  cs_field = ls_field ).
      IF ls_field-is_virtual = abap_true.
        APPEND VALUE #( name         = lv_name
                        calc_class   = ls_field-virtual_calc_class
                        sort_class   = ls_field-sort_transform_class
                        filter_class = ls_field-filter_transform_class ) TO result-virtual_elements.
      ENDIF.
    ENDLOOP.

  ENDMETHOD.


  METHOD annotation_class.
    result = to_upper( condense( strip_quotes( val ) ) ).
    IF strlen( result ) > 5 AND substring( val = result len = 5 ) = `ABAP:`.
      result = condense( substring( val = result off = 5 ) ).
    ENDIF.
  ENDMETHOD.


  METHOD tokenize_where.

    DATA lv_token TYPE string.
    DATA lv_char TYPE string.
    DATA lv_pos TYPE i.
    DATA lv_end TYPE i.
    DATA(lv_len) = strlen( where ).

    WHILE lv_pos < lv_len.
      lv_char = substring( val = where off = lv_pos len = 1 ).

      "a blank ends a word
      IF lv_char = ` ` OR lv_char = cl_abap_char_utilities=>horizontal_tab
        OR lv_char = cl_abap_char_utilities=>newline OR lv_char = cl_abap_char_utilities=>cr_lf(1).
        IF lv_token IS NOT INITIAL.
          APPEND lv_token TO result.
          CLEAR lv_token.
        ENDIF.
        lv_pos = lv_pos + 1.
        CONTINUE.
      ENDIF.

      "a host variable is one word, its < > and - included
      IF lv_token IS NOT INITIAL AND lv_token(1) = `@` AND lv_char <> `(` AND lv_char <> `)` AND lv_char <> `,`.
        lv_token = lv_token && lv_char.
        lv_pos = lv_pos + 1.
        CONTINUE.
      ENDIF.

      CASE lv_char.
        WHEN `'`.
          IF lv_token IS NOT INITIAL.
            APPEND lv_token TO result.
            CLEAR lv_token.
          ENDIF.
          "up to the closing quote - a doubled quote is part of the literal
          lv_end = lv_pos + 1.
          WHILE lv_end < lv_len.
            IF substring( val = where off = lv_end len = 1 ) = `'`.
              IF lv_end + 1 < lv_len AND substring( val = where off = lv_end + 1 len = 1 ) = `'`.
                lv_end = lv_end + 2.
                CONTINUE.
              ENDIF.
              EXIT.
            ENDIF.
            lv_end = lv_end + 1.
          ENDWHILE.
          IF lv_end >= lv_len.
            lv_end = lv_len - 1.
          ENDIF.
          APPEND substring( val = where off = lv_pos len = lv_end - lv_pos + 1 ) TO result.
          lv_pos = lv_end + 1.
        WHEN `(` OR `)` OR `,`.
          IF lv_token IS NOT INITIAL.
            APPEND lv_token TO result.
            CLEAR lv_token.
          ENDIF.
          APPEND lv_char TO result.
          lv_pos = lv_pos + 1.
        WHEN `<` OR `>` OR `=` OR `!`.
          IF lv_token IS NOT INITIAL.
            APPEND lv_token TO result.
            CLEAR lv_token.
          ENDIF.
          lv_end = lv_pos + 1.
          WHILE lv_end < lv_len AND substring( val = where off = lv_end len = 1 ) CA `<>=`.
            lv_end = lv_end + 1.
          ENDWHILE.
          APPEND substring( val = where off = lv_pos len = lv_end - lv_pos ) TO result.
          lv_pos = lv_end.
        WHEN OTHERS.
          lv_token = lv_token && lv_char.
          lv_pos = lv_pos + 1.
      ENDCASE.
    ENDWHILE.

    IF lv_token IS NOT INITIAL.
      APPEND lv_token TO result.
    ENDIF.

  ENDMETHOD.


  METHOD split_tokens.

    DATA lt_group TYPE string_table.
    DATA lv_depth TYPE i.
    DATA lv_between TYPE i.
    DATA lv_upper TYPE string.

    LOOP AT it_tokens INTO DATA(lv_token).
      lv_upper = to_upper( lv_token ).
      CASE lv_upper.
        WHEN `(`.
          lv_depth = lv_depth + 1.
        WHEN `)`.
          lv_depth = lv_depth - 1.
        WHEN `BETWEEN`.
          IF lv_depth = 0.
            lv_between = lv_between + 1.
          ENDIF.
      ENDCASE.
      IF lv_depth = 0 AND lv_upper = separator.
        "the AND of a BETWEEN belongs to it
        IF separator = `AND` AND lv_between > 0.
          lv_between = lv_between - 1.
        ELSE.
          APPEND lt_group TO result.
          CLEAR lt_group.
          CONTINUE.
        ENDIF.
      ENDIF.
      APPEND lv_token TO lt_group.
    ENDLOOP.

    IF lt_group IS NOT INITIAL.
      APPEND lt_group TO result.
    ENDIF.

  ENDMETHOD.


  METHOD strip_parentheses.

    DATA lv_depth TYPE i.
    DATA lv_index TYPE i.
    DATA lv_lines TYPE i.

    DO.
      lv_lines = lines( ct_tokens ).
      IF lv_lines < 2.
        RETURN.
      ENDIF.
      IF ct_tokens[ 1 ] <> `(` OR ct_tokens[ lv_lines ] <> `)`.
        RETURN.
      ENDIF.
      "the first parenthesis has to close at the last token: ( a ) OR ( b )
      "is enclosed by none
      lv_depth = 0.
      LOOP AT ct_tokens INTO DATA(lv_token).
        lv_index = sy-tabix.
        CASE lv_token.
          WHEN `(`.
            lv_depth = lv_depth + 1.
          WHEN `)`.
            lv_depth = lv_depth - 1.
        ENDCASE.
        IF lv_depth = 0 AND lv_index < lv_lines.
          RETURN.
        ENDIF.
      ENDLOOP.
      DELETE ct_tokens INDEX lv_lines.
      DELETE ct_tokens INDEX 1.
    ENDDO.

  ENDMETHOD.


  METHOD token_value.

    DATA lv_offset TYPE i.
    DATA lv_host TYPE string.

    CLEAR: value, failed.
    DATA(lv_len) = strlen( token ).
    IF lv_len >= 2 AND token(1) = `'` AND substring( val = token off = lv_len - 1 ) = `'`.
      value = replace( val  = substring( val = token off = 1 len = lv_len - 2 )
                       sub  = `''`
                       with = `'`
                       occ  = 0 ).
    ELSEIF lv_len > 1 AND token(1) = `@`.
      "@<LS_HOST>-NAME: the component after the last dash
      lv_offset = find( val = token sub = `-` occ = -1 ).
      IF lv_offset < 0.
        failed = abap_true.
        RETURN.
      ENDIF.
      lv_host = to_upper( substring( val = token off = lv_offset + 1 ) ).
      READ TABLE host_values INTO DATA(ls_value) WITH KEY name = lv_host.
      IF sy-subrc <> 0.
        failed = abap_true.
        RETURN.
      ENDIF.
      value = ls_value-value.
    ELSEIF lv_len > 0 AND token CO `0123456789.-+`.
      value = token.
    ELSE.
      failed = abap_true.
    ENDIF.

  ENDMETHOD.


  METHOD tokens_to_sql.

    DATA lv_prev TYPE string.
    DATA lv_out TYPE string.
    DATA lv_value TYPE string.
    DATA lv_failed TYPE abap_bool.

    LOOP AT it_tokens INTO DATA(lv_token).
      lv_out = lv_token.
      IF host_values IS NOT INITIAL AND strlen( lv_token ) > 1 AND lv_token(1) = `@`.
        token_value( EXPORTING token       = lv_token
                               host_values = host_values
                     IMPORTING value       = lv_value
                               failed      = lv_failed ).
        IF lv_failed = abap_false.
          lv_out = |'{ replace( val = lv_value sub = `'` with = `''` occ = 0 ) }'|.
        ENDIF.
      ENDIF.
      "a function's parenthesis stays at its name: UPPER( X )
      IF result IS INITIAL.
        result = lv_out.
      ELSEIF lv_token = `(` AND lv_prev CO `ABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789_`
        AND lv_prev <> `AND` AND lv_prev <> `OR` AND lv_prev <> `NOT` AND lv_prev <> `IN`
        AND lv_prev <> `EXISTS`.
        result = result && lv_out.
      ELSE.
        result = |{ result } { lv_out }|.
      ENDIF.
      lv_prev = to_upper( lv_token ).
    ENDLOOP.

  ENDMETHOD.


  METHOD search_term.

    DATA lt_tokens TYPE string_table.
    DATA lv_literal TYPE string.
    DATA lv_char TYPE string.
    DATA lv_pos TYPE i.

    lt_tokens = it_tokens.
    strip_parentheses( CHANGING ct_tokens = lt_tokens ).
    DATA(lt_or) = split_tokens( it_tokens = lt_tokens
                                separator = `OR` ).
    "UPPER( F ) LIKE '%TERM%' ESCAPE '#', ORed - the same term each time
    LOOP AT lt_or INTO DATA(lt_part).
      IF lines( lt_part ) <> 8.
        RETURN.
      ENDIF.
      IF to_upper( lt_part[ 1 ] ) <> `UPPER` OR lt_part[ 2 ] <> `(` OR lt_part[ 4 ] <> `)`
        OR to_upper( lt_part[ 5 ] ) <> `LIKE` OR to_upper( lt_part[ 7 ] ) <> `ESCAPE` OR lt_part[ 8 ] <> `'#'`.
        RETURN.
      ENDIF.
      IF lv_literal IS INITIAL.
        lv_literal = lt_part[ 6 ].
      ELSEIF lv_literal <> lt_part[ 6 ].
        RETURN.
      ENDIF.
    ENDLOOP.

    "'%TERM%': the quotes and the % around it off, its escapes undone
    DATA(lv_len) = strlen( lv_literal ).
    IF lv_len < 4 OR substring( val = lv_literal len = 2 ) <> `'%`
      OR substring( val = lv_literal off = lv_len - 2 ) <> `%'`.
      RETURN.
    ENDIF.
    DATA(lv_pattern) = replace( val  = substring( val = lv_literal off = 2 len = lv_len - 4 )
                                sub  = `''`
                                with = `'`
                                occ  = 0 ).
    lv_len = strlen( lv_pattern ).
    WHILE lv_pos < lv_len.
      lv_char = substring( val = lv_pattern off = lv_pos len = 1 ).
      IF lv_char = `#` AND lv_pos + 1 < lv_len.
        result = result && substring( val = lv_pattern off = lv_pos + 1 len = 1 ).
        lv_pos = lv_pos + 2.
        CONTINUE.
      ENDIF.
      result = result && COND string( WHEN lv_char = `%` THEN `*` ELSE lv_char ).
      lv_pos = lv_pos + 1.
    ENDWHILE.

  ENDMETHOD.


  METHOD like_to_pattern.

    DATA lv_char TYPE string.
    DATA lv_next TYPE string.
    DATA lv_pos TYPE i.
    DATA(lv_len) = strlen( pattern ).

    WHILE lv_pos < lv_len.
      lv_char = substring( val = pattern off = lv_pos len = 1 ).
      IF escape IS NOT INITIAL AND lv_char = escape AND lv_pos + 1 < lv_len.
        lv_next = substring( val = pattern off = lv_pos + 1 len = 1 ).
        result = result && COND string( WHEN lv_next CA `*+#` THEN `#` && lv_next ELSE lv_next ).
        lv_pos = lv_pos + 2.
        CONTINUE.
      ENDIF.
      result = result && SWITCH string( lv_char
                                        WHEN `%` THEN `*`
                                        WHEN `_` THEN `+`
                                        WHEN `*` OR `+` OR `#` THEN `#` && lv_char
                                        ELSE lv_char ).
      lv_pos = lv_pos + 1.
    ENDWHILE.

  ENDMETHOD.


  METHOD condition_to_range.

    DATA lt_tokens TYPE string_table.
    DATA lv_value TYPE string.
    DATA lv_high TYPE string.
    DATA lv_escape TYPE string.
    DATA lv_failed TYPE abap_bool.
    DATA lv_sign TYPE c LENGTH 1.
    DATA lv_option TYPE c LENGTH 2.

    CLEAR: name, range.
    failed = abap_true.
    lv_sign = 'I'.
    lt_tokens = it_tokens.
    strip_parentheses( CHANGING ct_tokens = lt_tokens ).
    IF lines( lt_tokens ) > 1 AND to_upper( lt_tokens[ 1 ] ) = `NOT`.
      lv_sign = 'E'.
      DELETE lt_tokens INDEX 1.
      strip_parentheses( CHANGING ct_tokens = lt_tokens ).
    ENDIF.

    DATA(lv_count) = lines( lt_tokens ).
    IF lv_count < 3.
      RETURN.
    ENDIF.
    name = to_upper( lt_tokens[ 1 ] ).
    IF name CN `ABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789_/`.
      CLEAR name.
      RETURN.
    ENDIF.
    DATA(lv_op) = to_upper( lt_tokens[ 2 ] ).

    IF lv_count = 3 AND lv_op = `IS` AND to_upper( lt_tokens[ 3 ] ) = `INITIAL`.
      lv_option = 'EQ'.
    ELSEIF lv_count = 4 AND lv_op = `IS` AND to_upper( lt_tokens[ 3 ] ) = `NOT`
      AND to_upper( lt_tokens[ 4 ] ) = `INITIAL`.
      lv_option = 'NE'.
    ELSEIF lv_count = 5 AND lv_op = `BETWEEN` AND to_upper( lt_tokens[ 4 ] ) = `AND`.
      token_value( EXPORTING token       = lt_tokens[ 3 ]
                             host_values = host_values
                   IMPORTING value       = lv_value
                             failed      = lv_failed ).
      IF lv_failed = abap_true.
        RETURN.
      ENDIF.
      token_value( EXPORTING token       = lt_tokens[ 5 ]
                             host_values = host_values
                   IMPORTING value       = lv_high
                             failed      = lv_failed ).
      IF lv_failed = abap_true.
        RETURN.
      ENDIF.
      lv_option = 'BT'.
    ELSEIF lv_op = `LIKE` AND ( lv_count = 3 OR ( lv_count = 5 AND to_upper( lt_tokens[ 4 ] ) = `ESCAPE` ) ).
      IF lv_count = 5.
        token_value( EXPORTING token = lt_tokens[ 5 ]
                     IMPORTING value = lv_escape
                               failed = lv_failed ).
        IF lv_failed = abap_true.
          RETURN.
        ENDIF.
      ENDIF.
      token_value( EXPORTING token       = lt_tokens[ 3 ]
                             host_values = host_values
                   IMPORTING value       = lv_value
                             failed      = lv_failed ).
      IF lv_failed = abap_true.
        RETURN.
      ENDIF.
      lv_value = like_to_pattern( pattern = lv_value
                                  escape  = lv_escape ).
      lv_option = 'CP'.
    ELSEIF lv_count = 3.
      lv_option = SWITCH #( lv_op
        WHEN `=` OR `EQ` THEN 'EQ'
        WHEN `<>` OR `!=` OR `NE` THEN 'NE'
        WHEN `<` OR `LT` THEN 'LT'
        WHEN `<=` OR `LE` THEN 'LE'
        WHEN `>` OR `GT` THEN 'GT'
        WHEN `>=` OR `GE` THEN 'GE' ).
      IF lv_option IS INITIAL.
        RETURN.
      ENDIF.
      token_value( EXPORTING token       = lt_tokens[ 3 ]
                             host_values = host_values
                   IMPORTING value       = lv_value
                             failed      = lv_failed ).
      IF lv_failed = abap_true.
        RETURN.
      ENDIF.
    ELSE.
      RETURN.
    ENDIF.

    range-sign = lv_sign.
    range-option = lv_option.
    range-low = lv_value.
    range-high = lv_high.
    failed = abap_false.

  ENDMETHOD.


  METHOD build_query_filter.

    DATA lt_sql TYPE string_table.
    DATA lt_tokens TYPE string_table.
    DATA lt_lines TYPE ty_t_range_option.
    DATA ls_range TYPE ty_s_range_option.
    DATA lv_name TYPE string.
    DATA lv_cond_name TYPE string.
    DATA lv_failed TYPE abap_bool.
    DATA lv_search TYPE string.

    DATA(lt_and) = split_tokens( it_tokens = tokenize_where( where )
                                 separator = `AND` ).
    LOOP AT lt_and INTO DATA(lt_conjunct).
      "the free-text search - a provider is given it on its own
      IF result-search IS INITIAL.
        lv_search = search_term( lt_conjunct ).
        IF lv_search IS NOT INITIAL.
          result-search = lv_search.
          CONTINUE.
        ENDIF.
      ENDIF.
      APPEND tokens_to_sql( it_tokens    = lt_conjunct
                            host_values = host_values ) TO lt_sql.
      IF result-no_ranges = abap_true.
        CONTINUE.
      ENDIF.

      "an OR of conditions on one field - the lines of its range
      CLEAR: lt_lines, lv_name.
      lt_tokens = lt_conjunct.
      strip_parentheses( CHANGING ct_tokens = lt_tokens ).
      DATA(lt_or) = split_tokens( it_tokens = lt_tokens
                                  separator = `OR` ).
      LOOP AT lt_or INTO DATA(lt_disjunct).
        condition_to_range( EXPORTING it_tokens   = lt_disjunct
                                      host_values = host_values
                            IMPORTING name        = lv_cond_name
                                      range       = ls_range
                                      failed      = lv_failed ).
        IF lv_failed = abap_true OR ( lv_name IS NOT INITIAL AND lv_cond_name <> lv_name ).
          result-no_ranges = abap_true.
          EXIT.
        ENDIF.
        lv_name = lv_cond_name.
        APPEND ls_range TO lt_lines.
      ENDLOOP.
      IF result-no_ranges = abap_true.
        CONTINUE.
      ENDIF.
      "a range includes its I lines and excludes its E lines - NOT a OR b,
      "or a field in two conditions, is no range
      IF ( line_exists( lt_lines[ sign = 'E' ] ) AND lines( lt_lines ) > 1 )
        OR line_exists( result-ranges[ name = lv_name ] ).
        result-no_ranges = abap_true.
        CONTINUE.
      ENDIF.
      APPEND VALUE #( name  = lv_name
                      range = lt_lines ) TO result-ranges.
    ENDLOOP.

    result-sql = concat_lines_of( table = lt_sql sep = ` AND ` ).
    IF result-no_ranges = abap_true.
      CLEAR result-ranges.
    ENDIF.

  ENDMETHOD.


  METHOD parse_order_by.

    DATA lv_part TYPE string.
    DATA lv_field TYPE string.
    DATA lv_direction TYPE string.

    SPLIT order_by AT `,` INTO TABLE DATA(lt_parts).
    LOOP AT lt_parts INTO lv_part.
      lv_part = condense( lv_part ).
      SPLIT lv_part AT ` ` INTO lv_field lv_direction.
      IF lv_field IS INITIAL.
        CONTINUE.
      ENDIF.
      APPEND VALUE #( field      = to_upper( lv_field )
                      descending = xsdbool( to_upper( condense( lv_direction ) ) = `DESCENDING` ) ) TO result.
    ENDLOOP.

  ENDMETHOD.


  METHOD order_by_to_string.

    DATA lt_parts TYPE string_table.

    LOOP AT it_sort INTO DATA(ls_sort).
      APPEND |{ ls_sort-field }{ COND #( WHEN ls_sort-descending = abap_true THEN ` DESCENDING` ELSE `` ) }|
        TO lt_parts.
    ENDLOOP.
    result = concat_lines_of( table = lt_parts sep = `, ` ).

  ENDMETHOD.


  METHOD remove_where_fields.

    DATA lt_keep TYPE string_table.
    DATA lv_dropped TYPE abap_bool.
    DATA lv_hit TYPE abap_bool.
    DATA lv_upper TYPE string.

    result = where.
    IF fields IS INITIAL OR where IS INITIAL.
      RETURN.
    ENDIF.

    DATA(lt_and) = split_tokens( it_tokens = tokenize_where( where )
                                 separator = `AND` ).
    LOOP AT lt_and INTO DATA(lt_conjunct).
      lv_hit = abap_false.
      LOOP AT lt_conjunct INTO DATA(lv_token).
        lv_upper = to_upper( lv_token ).
        IF line_exists( fields[ table_line = lv_upper ] ).
          lv_hit = abap_true.
          EXIT.
        ENDIF.
      ENDLOOP.
      IF lv_hit = abap_true.
        lv_dropped = abap_true.
      ELSE.
        APPEND tokens_to_sql( lt_conjunct ) TO lt_keep.
      ENDIF.
    ENDLOOP.

    IF lv_dropped = abap_true.
      result = concat_lines_of( table = lt_keep sep = ` AND ` ).
    ENDIF.

  ENDMETHOD.


  METHOD get_default_order_by.

    DATA lt_sort TYPE ty_t_sort.
    DATA lt_used TYPE string_table.

    IF first IS NOT INITIAL.
      APPEND VALUE #( field = to_upper( first ) ) TO lt_sort.
    ENDIF.
    APPEND LINES OF is_entity-sort_order TO lt_sort.
    LOOP AT is_entity-keys INTO DATA(lv_key).
      APPEND VALUE #( field = to_upper( lv_key ) ) TO lt_sort.
    ENDLOOP.

    LOOP AT lt_sort ASSIGNING FIELD-SYMBOL(<ls_sort>).
      <ls_sort>-field = to_upper( <ls_sort>-field ).
      READ TABLE is_entity-fields INTO DATA(ls_field) WITH KEY name = <ls_sort>-field.
      "no string - a LOB in an ORDER BY is invalid SQL; a RAW of a fixed
      "length (a UUID) sorts, a RAWSTRING (length 0) does not
      IF sy-subrc <> 0 OR ls_field-type_kind = `STRING`
        OR ( ls_field-type_kind = `RAW` AND ls_field-length = 0 )
        OR ls_field-is_virtual = abap_true OR line_exists( lt_used[ table_line = <ls_sort>-field ] ).
        CONTINUE.
      ENDIF.
      APPEND <ls_sort>-field TO lt_used.
      IF result IS NOT INITIAL.
        result = result && `, `.
      ENDIF.
      result = result && <ls_sort>-field && COND #( WHEN <ls_sort>-descending = abap_true THEN ` DESCENDING` ELSE `` ).
    ENDLOOP.

  ENDMETHOD.


  METHOD is_sortable.
    result = xsdbool( is_field-type_kind <> `STRING` AND is_field-type_kind <> `RAW`
                      AND ( is_field-is_virtual = abap_false OR is_field-sort_transform_class IS NOT INITIAL ) ).
  ENDMETHOD.


  METHOD is_filterable.
    result = xsdbool( is_field-is_virtual = abap_false ).
  ENDMETHOD.


  METHOD aggregate_rows.

    FIELD-SYMBOLS <lt_rows> TYPE ANY TABLE.
    FIELD-SYMBOLS <ls_row> TYPE any.
    FIELD-SYMBOLS <lv_group> TYPE any.
    FIELD-SYMBOLS <lv_measure> TYPE any.
    FIELD-SYMBOLS <ls_agg> TYPE ty_s_aggregate.
    DATA lv_key TYPE string.
    DATA lv_value TYPE decfloat34.
    DATA lv_rows TYPE i.

    IF data IS NOT BOUND.
      RETURN.
    ENDIF.
    DATA(lv_method) = to_upper( method ).
    ASSIGN data->* TO <lt_rows>.
    IF <lt_rows> IS NOT ASSIGNED.
      RETURN.
    ENDIF.

    "COUNT_DISTINCT (added 2026-10, third round): the different values of
    "measure per group
    IF lv_method = `COUNT_DISTINCT`.
      DATA lt_seen TYPE SORTED TABLE OF string WITH UNIQUE KEY table_line.
      DATA lv_text TYPE string.
      LOOP AT <lt_rows> ASSIGNING <ls_row>.
        CLEAR: lv_key, lv_text.
        IF group_by IS NOT INITIAL.
          UNASSIGN <lv_group>.
          ASSIGN COMPONENT group_by OF STRUCTURE <ls_row> TO <lv_group>.
          IF <lv_group> IS ASSIGNED.
            lv_key = |{ <lv_group> }|.
          ENDIF.
        ENDIF.
        UNASSIGN <lv_measure>.
        ASSIGN COMPONENT measure OF STRUCTURE <ls_row> TO <lv_measure>.
        IF <lv_measure> IS ASSIGNED.
          lv_text = |{ <lv_measure> }|.
        ENDIF.
        UNASSIGN <ls_agg>.
        READ TABLE result ASSIGNING <ls_agg> WITH KEY group_key = lv_key.
        IF <ls_agg> IS NOT ASSIGNED.
          APPEND VALUE #( group_key = lv_key ) TO result ASSIGNING <ls_agg>.
        ENDIF.
        INSERT |{ strlen( lv_key ) }:{ lv_key }{ lv_text }| INTO TABLE lt_seen.
        IF sy-subrc = 0.
          <ls_agg>-row_count = <ls_agg>-row_count + 1.
          lv_rows = <ls_agg>-row_count.
          <ls_agg>-value = lv_rows.
        ENDIF.
      ENDLOOP.
      SORT result BY group_key.
      RETURN.
    ENDIF.

    LOOP AT <lt_rows> ASSIGNING <ls_row>.
      CLEAR: lv_key, lv_value.
      IF group_by IS NOT INITIAL.
        UNASSIGN <lv_group>.
        ASSIGN COMPONENT group_by OF STRUCTURE <ls_row> TO <lv_group>.
        IF <lv_group> IS ASSIGNED.
          lv_key = |{ <lv_group> }|.
        ENDIF.
      ENDIF.
      IF measure IS NOT INITIAL.
        UNASSIGN <lv_measure>.
        ASSIGN COMPONENT measure OF STRUCTURE <ls_row> TO <lv_measure>.
        IF <lv_measure> IS ASSIGNED.
          TRY.
              lv_value = <lv_measure>.
            CATCH cx_sy_conversion_error.
              CLEAR lv_value.
          ENDTRY.
        ENDIF.
      ENDIF.

      UNASSIGN <ls_agg>.
      READ TABLE result ASSIGNING <ls_agg> WITH KEY group_key = lv_key.
      IF <ls_agg> IS NOT ASSIGNED.
        APPEND VALUE #( group_key = lv_key
                        value     = lv_value
                        row_count = 1 ) TO result.
        CONTINUE.
      ENDIF.
      <ls_agg>-row_count = <ls_agg>-row_count + 1.
      CASE lv_method.
        WHEN `MIN`.
          IF lv_value < <ls_agg>-value.
            <ls_agg>-value = lv_value.
          ENDIF.
        WHEN `MAX`.
          IF lv_value > <ls_agg>-value.
            <ls_agg>-value = lv_value.
          ENDIF.
        WHEN OTHERS.
          <ls_agg>-value = <ls_agg>-value + lv_value.
      ENDCASE.
    ENDLOOP.

    "the count through an i - the transpiled runtime sets no decfloat34
    "from an int8
    LOOP AT result ASSIGNING <ls_agg>.
      lv_rows = <ls_agg>-row_count.
      CASE lv_method.
        WHEN `AVG`.
          <ls_agg>-value = <ls_agg>-value / lv_rows.
        WHEN `COUNT`.
          <ls_agg>-value = lv_rows.
      ENDCASE.
    ENDLOOP.
    SORT result BY group_key.

  ENDMETHOD.


  METHOD decode_field_permission.
    result-name = name.
    result-mandatory = xsdbool( value MOD 2 = 1 ).
    result-read_only = xsdbool( ( value DIV 2 ) MOD 2 = 1 ).
    result-mandatory_create = xsdbool( ( value DIV 16 ) MOD 2 = 1 ).
    result-read_only_update = xsdbool( ( value DIV 32 ) MOD 2 = 1 ).
  ENDMETHOD.


  METHOD is_operation_enabled.
    result = xsdbool( value = 0 ).
  ENDMETHOD.


  METHOD get_permission_type_names.
    DATA(lv_base) = |\\BDEF={ to_upper( bdef ) }\\ENTITY={ to_upper( entity_name ) }\\TYPE=|.
    CASE to_upper( kind ).
      WHEN `KEY`.
        result = VALUE #( ( lv_base && `PERMISSIONS_K` ) ( lv_base && `PERMISSIONS_I` ) ( lv_base && `PERMISSIONS_KEY` ) ).
      WHEN `REQUEST`.
        result = VALUE #( ( lv_base && `PERMISSIONS_Q` ) ( lv_base && `PERMISSIONS_REQUEST` ) ).
      WHEN `RESULT`.
        result = VALUE #( ( lv_base && `PERMISSIONS_R` ) ( lv_base && `PERMISSIONS_RESULT` ) ).
    ENDCASE.
  ENDMETHOD.


  METHOD is_permitted.
    READ TABLE ops INTO DATA(ls_op) WITH KEY name = to_upper( name ).
    result = xsdbool( sy-subrc <> 0 OR ls_op-enabled = abap_true ).
  ENDMETHOD.


  METHOD get_instance_permissions.

    DATA lv_match TYPE abap_bool.

    IF is_permissions-answered = abap_false.
      result = VALUE #( keys       = keys
                        can_create = abap_true
                        can_update = abap_true
                        can_delete = abap_true ).
      RETURN.
    ENDIF.
    result = is_permissions-global.
    result-keys = keys.
    IF keys IS INITIAL.
      RETURN.
    ENDIF.

    LOOP AT is_permissions-instances INTO DATA(ls_instance).
      lv_match = abap_true.
      LOOP AT keys INTO DATA(ls_key).
        READ TABLE ls_instance-keys INTO DATA(ls_inst_key) WITH KEY name = to_upper( ls_key-name ).
        IF sy-subrc <> 0 OR condense( ls_inst_key-value ) <> condense( ls_key-value ).
          lv_match = abap_false.
          EXIT.
        ENDIF.
      ENDLOOP.
      IF lv_match = abap_false.
        CONTINUE.
      ENDIF.
      result-can_update = xsdbool( result-can_update = abap_true AND ls_instance-can_update = abap_true ).
      result-can_delete = xsdbool( result-can_delete = abap_true AND ls_instance-can_delete = abap_true ).
      LOOP AT ls_instance-actions INTO DATA(ls_op) WHERE enabled = abap_false.
        DELETE result-actions WHERE name = ls_op-name.
        APPEND ls_op TO result-actions.
      ENDLOOP.
      LOOP AT ls_instance-associations INTO ls_op WHERE enabled = abap_false.
        DELETE result-associations WHERE name = ls_op-name.
        APPEND ls_op TO result-associations.
      ENDLOOP.
      LOOP AT ls_instance-fields INTO DATA(ls_field).
        READ TABLE result-fields ASSIGNING FIELD-SYMBOL(<ls_field>) WITH KEY name = ls_field-name.
        IF sy-subrc <> 0.
          APPEND ls_field TO result-fields.
          CONTINUE.
        ENDIF.
        <ls_field>-read_only = xsdbool( <ls_field>-read_only = abap_true OR ls_field-read_only = abap_true ).
        <ls_field>-read_only_update = xsdbool( <ls_field>-read_only_update = abap_true
                                            OR ls_field-read_only_update = abap_true ).
        <ls_field>-mandatory = xsdbool( <ls_field>-mandatory = abap_true OR ls_field-mandatory = abap_true ).
        <ls_field>-mandatory_create = xsdbool( <ls_field>-mandatory_create = abap_true
                                            OR ls_field-mandatory_create = abap_true ).
      ENDLOOP.
      RETURN.
    ENDLOOP.

  ENDMETHOD.


  METHOD get_field_control.

    DATA ls_perm TYPE ty_s_perm_field.

    READ TABLE it_perm_fields INTO ls_perm WITH KEY name = to_upper( is_field-name ).
    IF sy-subrc <> 0.
      CLEAR ls_perm.
    ENDIF.

    result-read_only = xsdbool( is_field-is_readonly = abap_true OR ls_perm-read_only = abap_true ).
    IF is_create = abap_false AND ( is_field-is_key = abap_true OR ls_perm-read_only_update = abap_true ).
      result-read_only = abap_true.
    ENDIF.
    "a key the business object numbers itself is never typed in - early
    "numbering (read-only by its field control) or a UUID (managed)
    IF is_create = abap_true AND is_field-is_key = abap_true
      AND is_field-type_kind = `RAW` AND is_field-length = 16.
      result-read_only = abap_true.
    ENDIF.

    result-mandatory = xsdbool( is_field-is_mandatory = abap_true OR ls_perm-mandatory = abap_true
                             OR ( is_create = abap_true AND ls_perm-mandatory_create = abap_true ) ).
    IF result-read_only = abap_true.
      result-mandatory = abap_false.
    ENDIF.

  ENDMETHOD.


  METHOD get_draft_status.
    IF has_draft = abap_false.
      RETURN.
    ENDIF.
    DATA(lv_owner) = condense( to_upper( owner ) ).
    IF lv_owner IS INITIAL OR lv_owner = condense( to_upper( user ) ).
      result-state = cs_editing_status-own_draft.
      result-user = condense( user ).
      RETURN.
    ENDIF.
    result-state = cs_editing_status-locked.
    result-user = condense( owner ).
  ENDMETHOD.


  METHOD matches_editing_status.
    CASE to_upper( filter ).
      WHEN `` OR cs_editing_status-all.
        result = abap_true.
      WHEN cs_editing_status-unchanged.
        result = xsdbool( state IS INITIAL ).
      WHEN OTHERS.
        result = xsdbool( to_upper( filter ) = to_upper( state ) ).
    ENDCASE.
  ENDMETHOD.


  METHOD get_etag_field.
    READ TABLE it_fields INTO DATA(ls_field) WITH KEY admin_field = `LOCAL_LAST_CHANGED_AT`.
    IF sy-subrc = 0.
      result = ls_field-name.
      RETURN.
    ENDIF.
    READ TABLE it_fields INTO ls_field WITH KEY admin_field = `LAST_CHANGED_AT`.
    IF sy-subrc = 0.
      result = ls_field-name.
    ENDIF.
  ENDMETHOD.


  METHOD prepare_messages.

    DATA lv_has_error TYPE abap_bool.

    LOOP AT messages INTO DATA(ls_message).
      IF ls_message-text IS INITIAL.
        CONTINUE.
      ENDIF.
      ls_message-type = to_lower( ls_message-type ).
      IF ls_message-type <> `warning` AND ls_message-type <> `success` AND ls_message-type <> `information`.
        ls_message-type = `error`.
      ENDIF.
      IF line_exists( result[ text = ls_message-text type = ls_message-type ] ).
        CONTINUE.
      ENDIF.
      IF ls_message-type = `error`.
        lv_has_error = abap_true.
      ENDIF.
      APPEND ls_message TO result.
    ENDLOOP.

    IF lv_has_error = abap_true.
      DELETE result WHERE type = `success`.
    ENDIF.

  ENDMETHOD.


  METHOD get_message_display.

    IF messages IS INITIAL.
      result = cs_message_display-none.
      RETURN.
    ENDIF.
    result = cs_message_display-toast.
    LOOP AT messages INTO DATA(ls_message) WHERE type <> `success` AND type <> `information`.
      result = cs_message_display-view.
      EXIT.
    ENDLOOP.
    IF result = cs_message_display-view AND lines( messages ) = 1.
      ls_message = messages[ 1 ].
      IF ls_message-fields IS INITIAL AND ls_message-target IS INITIAL.
        result = cs_message_display-box.
      ENDIF.
    ENDIF.

  ENDMETHOD.


  METHOD get_message_items.

    DATA lt_labels TYPE string_table.

    LOOP AT messages INTO DATA(ls_message).
      CLEAR lt_labels.
      LOOP AT ls_message-fields INTO DATA(lv_field).
        READ TABLE it_fields INTO DATA(ls_field) WITH KEY name = to_upper( lv_field ).
        APPEND COND string( WHEN sy-subrc = 0 AND ls_field-label IS NOT INITIAL THEN ls_field-label
                            ELSE lv_field ) TO lt_labels.
      ENDLOOP.
      APPEND VALUE #( type       = SWITCH #( to_lower( ls_message-type )
                                     WHEN `warning`     THEN `Warning`
                                     WHEN `success`     THEN `Success`
                                     WHEN `information` THEN `Information`
                                     ELSE `Error` )
                      title      = ls_message-text
                      subtitle   = concat_lines_of( table = lt_labels sep = `, ` )
                      group_name = ls_message-target ) TO result.
    ENDLOOP.

  ENDMETHOD.


  METHOD parse_data_uri.

    "data:[<mime type>][;charset=...][;base64],<data>
    IF strlen( uri ) < 5 OR to_lower( uri(5) ) <> `data:`.
      RETURN.
    ENDIF.
    DATA(lv_comma) = find( val = uri sub = `,` ).
    IF lv_comma < 0.
      RETURN.
    ENDIF.
    DATA(lv_header) = substring( val = uri off = 5 len = lv_comma - 5 ).
    DATA(lv_data) = substring( val = uri off = lv_comma + 1 ).
    DATA(lv_is_base64) = abap_false.
    SPLIT lv_header AT `;` INTO TABLE DATA(lt_parts).
    LOOP AT lt_parts INTO DATA(lv_part).
      IF sy-tabix = 1.
        result-mime_type = to_lower( condense( lv_part ) ).
      ELSEIF to_lower( condense( lv_part ) ) = `base64`.
        lv_is_base64 = abap_true.
      ENDIF.
    ENDLOOP.
    IF lv_is_base64 = abap_true.
      result-content = base64_decode( lv_data ).
    ELSE.
      "the bytes as they are - through a string, bytes that are no UTF-8
      "would not survive
      result-content = percent_decode( lv_data ).
    ENDIF.
    result-file_name = file_name.
    IF result-mime_type IS INITIAL OR result-mime_type = `application/octet-stream`.
      DATA(lv_by_name) = mime_from_file_name( file_name ).
      IF lv_by_name IS NOT INITIAL.
        result-mime_type = lv_by_name.
      ENDIF.
    ENDIF.

  ENDMETHOD.


  METHOD to_data_uri.

    DATA(lv_mime) = to_lower( condense( mime_type ) ).
    IF lv_mime IS INITIAL.
      lv_mime = `application/octet-stream`.
    ENDIF.
    result = |data:{ lv_mime };base64,{ base64_encode( content ) }|.

  ENDMETHOD.


  METHOD base64_decode.

    CONSTANTS lc_alphabet TYPE string VALUE `ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789+/`.
    DATA lv_byte TYPE x LENGTH 1.
    DATA lv_char TYPE c LENGTH 1.
    DATA lv_bits TYPE i.
    DATA lv_count TYPE i.
    DATA lv_value TYPE i.
    DATA lv_encoded TYPE string.

    "the kernel first (see base64_encode), on the text without blanks and
    "line breaks, which the loop below skips too; the loop only where the
    "class cannot be called or answers nothing
    lv_encoded = val.
    REPLACE ALL OCCURRENCES OF cl_abap_char_utilities=>cr_lf(1) IN lv_encoded WITH ``.
    REPLACE ALL OCCURRENCES OF cl_abap_char_utilities=>newline IN lv_encoded WITH ``.
    REPLACE ALL OCCURRENCES OF cl_abap_char_utilities=>horizontal_tab IN lv_encoded WITH ``.
    REPLACE ALL OCCURRENCES OF ` ` IN lv_encoded WITH ``.
    IF lv_encoded IS INITIAL.
      RETURN.
    ENDIF.
    TRY.
        CALL METHOD (gc_base64_class)=>(`DECODE_X_BASE64`)
          EXPORTING
            encoded = lv_encoded
          RECEIVING
            decoded = result.
        IF result IS NOT INITIAL.
          RETURN.
        ENDIF.
      CATCH cx_root ##NO_HANDLER.
        "the loop below
    ENDTRY.
    CLEAR result.

    "6 bits per character, a byte as soon as 8 are there; = and anything
    "outside the alphabet (blanks, line breaks) carries no bits
    DATA(lv_length) = strlen( val ).
    DATA(lv_offset) = 0.
    WHILE lv_offset < lv_length.
      lv_char = val+lv_offset(1).
      lv_offset = lv_offset + 1.
      IF lv_char = ` `.
        CONTINUE.
      ENDIF.
      DATA(lv_index) = find( val = lc_alphabet sub = lv_char case = abap_true ).
      IF lv_index < 0.
        CONTINUE.
      ENDIF.
      lv_bits = lv_bits * 64 + lv_index.
      lv_count = lv_count + 6.
      IF lv_count >= 8.
        lv_count = lv_count - 8.
        lv_value = lv_bits DIV ipow( base = 2 exp = lv_count ).
        lv_bits = lv_bits - lv_value * ipow( base = 2 exp = lv_count ).
        lv_byte = lv_value.
        CONCATENATE result lv_byte INTO result IN BYTE MODE.
      ENDIF.
    ENDWHILE.

  ENDMETHOD.


  METHOD get_mime_map.

    result = VALUE #(
      ( name = `pdf`  value = `application/pdf` )
      ( name = `png`  value = `image/png` )
      ( name = `jpg`  value = `image/jpeg` )
      ( name = `jpeg` value = `image/jpeg` )
      ( name = `gif`  value = `image/gif` )
      ( name = `bmp`  value = `image/bmp` )
      ( name = `webp` value = `image/webp` )
      ( name = `txt`  value = `text/plain` )
      ( name = `csv`  value = `text/csv` )
      ( name = `json` value = `application/json` )
      ( name = `xml`  value = `application/xml` )
      ( name = `zip`  value = `application/zip` )
      ( name = `doc`  value = `application/msword` )
      ( name = `docx` value = `application/vnd.openxmlformats-officedocument.wordprocessingml.document` )
      ( name = `xls`  value = `application/vnd.ms-excel` )
      ( name = `xlsx` value = `application/vnd.openxmlformats-officedocument.spreadsheetml.sheet` )
      ( name = `pptx` value = `application/vnd.openxmlformats-officedocument.presentationml.presentation` ) ).

  ENDMETHOD.


  METHOD mime_from_file_name.

    DATA(lv_dot) = find( val = file_name sub = `.` occ = -1 ).
    IF lv_dot < 0.
      RETURN.
    ENDIF.
    DATA(lv_extension) = to_lower( substring( val = file_name off = lv_dot + 1 ) ).
    DATA(lt_map) = get_mime_map( ).
    READ TABLE lt_map INTO DATA(ls_map) WITH KEY name = lv_extension.
    IF sy-subrc = 0.
      result = ls_map-value.
    ENDIF.

  ENDMETHOD.


  METHOD file_name_of_path.

    DATA(lv_slash) = find( val = path sub = `/` occ = -1 ).
    DATA(lv_backslash) = find( val = path sub = `\` occ = -1 ).
    IF lv_backslash > lv_slash.
      lv_slash = lv_backslash.
    ENDIF.
    IF lv_slash >= 0.
      result = substring( val = path off = lv_slash + 1 ).
    ELSE.
      result = path.
    ENDIF.

  ENDMETHOD.


  METHOD is_mime_type_accepted.

    IF accepted IS INITIAL.
      result = abap_true.
      RETURN.
    ENDIF.
    DATA(lv_mime) = to_lower( condense( mime_type ) ).
    LOOP AT accepted INTO DATA(lv_accepted).
      lv_accepted = to_lower( condense( lv_accepted ) ).
      IF lv_accepted = `*/*` OR lv_accepted = `*` OR lv_accepted = lv_mime.
        result = abap_true.
        RETURN.
      ENDIF.
      "image/* - every type of the group
      DATA(lv_len) = strlen( lv_accepted ).
      IF lv_len > 2 AND substring( val = lv_accepted off = lv_len - 2 ) = `/*`.
        DATA(lv_group) = substring( val = lv_accepted len = lv_len - 1 ).
        IF strlen( lv_mime ) > strlen( lv_group ) AND lv_mime CP |{ lv_group }*|.
          result = abap_true.
          RETURN.
        ENDIF.
      ENDIF.
    ENDLOOP.

  ENDMETHOD.


  METHOD check_file.

    IF xstrlen( file-content ) = 0.
      result = cs_file_check-empty.
    ELSEIF max_size > 0 AND xstrlen( file-content ) > max_size.
      result = cs_file_check-too_large.
    ELSEIF is_mime_type_accepted( mime_type = file-mime_type
                                  accepted  = accepted ) = abap_false.
      result = cs_file_check-type.
    ELSE.
      result = cs_file_check-ok.
    ENDIF.

  ENDMETHOD.


  METHOD get_file_extensions.

    DATA lt_extensions TYPE string_table.

    DATA(lt_map) = get_mime_map( ).
    LOOP AT accepted INTO DATA(lv_accepted).
      DATA(lv_mime) = to_lower( condense( lv_accepted ) ).
      DATA(lv_found) = abap_false.
      LOOP AT lt_map INTO DATA(ls_map) WHERE value = lv_mime.
        lv_found = abap_true.
        APPEND ls_map-name TO lt_extensions.
      ENDLOOP.
      IF lv_found = abap_false.
        "a group (image/*) or a type without a known extension: no filter
        RETURN.
      ENDIF.
    ENDLOOP.
    result = concat_lines_of( table = lt_extensions sep = `,` ).

  ENDMETHOD.


  METHOD match_inbound_parameters.

    LOOP AT params INTO DATA(ls_param).
      READ TABLE it_fields INTO DATA(ls_field) WITH KEY name = to_upper( condense( ls_param-name ) ).
      IF sy-subrc <> 0
        OR ls_field-is_virtual = abap_true
        OR ls_field-is_large_object = abap_true
        OR line_exists( result[ name = ls_field-name ] ).
        CONTINUE.
      ENDIF.
      APPEND VALUE #( name = ls_field-name value = ls_param-value ) TO result.
    ENDLOOP.

  ENDMETHOD.

  METHOD clear_large_objects.

    FIELD-SYMBOLS <lt_rows> TYPE ANY TABLE.
    FIELD-SYMBOLS <lv_file> TYPE any.

    IF data IS NOT BOUND OR NOT line_exists( it_fields[ is_large_object = abap_true ] ).
      RETURN.
    ENDIF.
    ASSIGN data->* TO <lt_rows>.
    IF <lt_rows> IS NOT ASSIGNED.
      RETURN.
    ENDIF.
    LOOP AT <lt_rows> ASSIGNING FIELD-SYMBOL(<ls_row>).
      LOOP AT it_fields INTO DATA(ls_field) WHERE is_large_object = abap_true.
        ASSIGN COMPONENT ls_field-name OF STRUCTURE <ls_row> TO <lv_file>.
        IF sy-subrc = 0.
          CLEAR <lv_file>.
        ENDIF.
      ENDLOOP.
    ENDLOOP.

  ENDMETHOD.


  METHOD entries_to_annos.

    LOOP AT it_entries INTO DATA(ls_entry).
      APPEND VALUE #( key = ls_entry-prop value = ls_entry-value ) TO result.
    ENDLOOP.

  ENDMETHOD.


  METHOD get_entry_bindings.

    DATA lv_idx TYPE i.
    LOOP AT it_entries INTO DATA(ls_entry).
      IF ls_entry-idx = lv_idx.
        CONTINUE.
      ENDIF.
      lv_idx = ls_entry-idx.
      DATA(ls_binding) = VALUE ty_s_additional_binding(
        element        = to_upper( strip_quotes( get_entry_value( it_entries = it_entries idx = lv_idx prop = `ELEMENT` ) ) )
        local_element  = to_upper( strip_quotes( get_entry_value( it_entries = it_entries idx = lv_idx prop = `LOCALELEMENT` ) ) )
        usage          = strip_quotes( get_entry_value( it_entries = it_entries idx = lv_idx prop = `USAGE` ) )
        local_constant = strip_quotes( get_entry_value( it_entries = it_entries idx = lv_idx prop = `LOCALCONSTANT` ) ) ).
      IF ls_binding-local_element IS NOT INITIAL OR ls_binding-element IS NOT INITIAL.
        APPEND ls_binding TO result.
      ENDIF.
    ENDLOOP.

  ENDMETHOD.


  METHOD get_nested_bindings.

    DATA lt_parts TYPE ty_t_entry.
    DATA(lv_idx) = idx.
    DATA(lv_pattern) = |{ prop }*|.
    LOOP AT it_entries INTO DATA(ls_entry) WHERE idx = lv_idx AND prop CP lv_pattern.
      APPEND ls_entry TO lt_parts.
    ENDLOOP.
    result = get_entry_bindings( get_entries( it_annos = entries_to_annos( lt_parts )
                                              prefix   = prop ) ).

  ENDMETHOD.


  METHOD set_entry_display.

    cs_entry-criticality = to_upper( strip_quotes( get_entry_value( it_entries = it_entries
                                                                     idx        = idx
                                                                     prop       = `CRITICALITY` ) ) ).
    cs_entry-crit_representation = to_upper( replace( val  = strip_quotes( get_entry_value( it_entries = it_entries
                                                                                           idx        = idx
                                                                                           prop       = `CRITICALITYREPRESENTATION` ) )
                                                      sub  = `#`
                                                      with = `` ) ).
    cs_entry-importance = to_upper( replace( val  = strip_quotes( get_entry_value( it_entries = it_entries
                                                                                  idx        = idx
                                                                                  prop       = `IMPORTANCE` ) )
                                             sub  = `#`
                                             with = `` ) ).
    cs_entry-hidden = hidden_value( get_entry_value( it_entries = it_entries
                                                     idx        = idx
                                                     prop       = `HIDDEN` ) ).
    cs_entry-type = to_upper( replace( val  = strip_quotes( get_entry_value( it_entries = it_entries
                                                                            idx        = idx
                                                                            prop       = `TYPE` ) )
                                       sub  = `#`
                                       with = `` ) ).
    cs_entry-url = to_upper( strip_quotes( get_entry_value( it_entries = it_entries
                                                            idx        = idx
                                                            prop       = `URL` ) ) ).
    cs_entry-action = to_upper( strip_quotes( get_entry_value( it_entries = it_entries
                                                               idx        = idx
                                                               prop       = `DATAACTION` ) ) ).
    IF cs_entry-type = `AS_CONNECTED_FIELDS`.
      cs_entry-value_qualifier = strip_quotes( get_entry_value( it_entries = it_entries
                                                                idx        = idx
                                                                prop       = `VALUEQUALIFIER` ) ).
    ENDIF.
    IF cs_entry-type = `AS_CONTACT`.
      cs_entry-contact = to_upper( strip_quotes( get_entry_value( it_entries = it_entries
                                                                  idx        = idx
                                                                  prop       = `VALUE` ) ) ).
    ENDIF.

  ENDMETHOD.


  METHOD range_to_condition.

    DATA(lv_option) = to_upper( replace( val = strip_quotes( condense( option ) ) sub = `#` with = `` ) ).
    DATA(lv_sign) = to_upper( replace( val = strip_quotes( condense( sign ) ) sub = `#` with = `` ) ).
    DATA(lv_low) = strip_quotes( low ).
    DATA(lv_len) = strlen( lv_low ).
    result-exclude = xsdbool( lv_sign = `E` ).
    result-low = lv_low.
    result-high = strip_quotes( high ).
    CASE lv_option.
      WHEN `EQ` OR `NE` OR `GT` OR `GE` OR `LT` OR `LE` OR `BT`.
        result-operator = lv_option.
      WHEN `NB`.
        result-operator = cs_condition_op-bt.
        result-exclude = xsdbool( result-exclude = abap_false ).
      WHEN `CP` OR `NP`.
        IF lv_option = `NP`.
          result-exclude = xsdbool( result-exclude = abap_false ).
        ENDIF.
        result-operator = cs_condition_op-contains.
        IF lv_len > 2 AND lv_low(1) = `*` AND substring( val = lv_low off = lv_len - 1 ) = `*`.
          result-low = substring( val = lv_low off = 1 len = lv_len - 2 ).
        ELSEIF lv_len > 1 AND substring( val = lv_low off = lv_len - 1 ) = `*`.
          result-operator = cs_condition_op-starts_with.
          result-low = substring( val = lv_low len = lv_len - 1 ).
        ELSEIF lv_len > 1 AND lv_low(1) = `*`.
          result-operator = cs_condition_op-ends_with.
          result-low = substring( val = lv_low off = 1 ).
        ENDIF.
      WHEN OTHERS.
        result-operator = cs_condition_op-eq.
    ENDCASE.

  ENDMETHOD.


  METHOD read_fixed_values.

    "ABAP Cloud: the domain's fixed values through XCO_CP_ABAP_DICTIONARY
    "(z2ui5_cl_rap_anno_xco) - DDFIXVALUES is not released there
    IF get_environment( ) = cs_environment-cloud.
      DATA(lv_absolute) = io_elem->absolute_name.
      IF lv_absolute CS `\TYPE=`.
        DATA(lv_data_element) = substring( val = lv_absolute off = 6 ).
        TRY.
            CALL METHOD (gc_xco_class)=>(`READ_FIXED_VALUES`)
              EXPORTING
                data_element = lv_data_element
              RECEIVING
                result       = result.
          CATCH cx_root.
            CLEAR result.
        ENDTRY.
      ENDIF.
      RETURN.
    ENDIF.

    "on premise: the domain's fixed values from the dictionary
    "(GET_DDIC_FIXED_VALUES, in z2ui5_cl_rap_platform)
    result = /z2ui5/cl_rap_platform=>read_fixed_values( io_elem ).

  ENDMETHOD.


  METHOD conditions_to_filter.

    DATA lt_parts TYPE string_table.
    DATA lv_part TYPE string.
    DATA lv_op TYPE string.
    DATA lv_exclude TYPE abap_bool.
    DATA lv_low TYPE string.
    DATA lv_high TYPE string.

    LOOP AT conditions INTO DATA(ls_condition).
      lv_op = to_upper( condense( ls_condition-operator ) ).
      lv_exclude = ls_condition-exclude.
      "the separator of the filter syntax cannot be part of a value
      lv_low = condense( replace( val = ls_condition-low sub = `;` with = `` occ = 0 ) ).
      lv_high = condense( replace( val = ls_condition-high sub = `;` with = `` occ = 0 ) ).
      IF lv_op = cs_condition_op-ne.
        lv_op = cs_condition_op-eq.
        lv_exclude = xsdbool( lv_exclude = abap_false ).
      ENDIF.
      IF lv_low IS INITIAL AND lv_op <> cs_condition_op-empty.
        CONTINUE.
      ENDIF.
      CLEAR lv_part.
      CASE lv_op.
        WHEN cs_condition_op-eq.
          lv_part = |={ lv_low }|.
        WHEN cs_condition_op-bt.
          IF lv_high IS INITIAL.
            CONTINUE.
          ENDIF.
          lv_part = |{ lv_low }..{ lv_high }|.
        WHEN cs_condition_op-gt.
          lv_part = |>{ lv_low }|.
        WHEN cs_condition_op-ge.
          lv_part = |>={ lv_low }|.
        WHEN cs_condition_op-lt.
          lv_part = |<{ lv_low }|.
        WHEN cs_condition_op-le.
          lv_part = |<={ lv_low }|.
        WHEN cs_condition_op-contains.
          lv_part = |*{ lv_low }*|.
        WHEN cs_condition_op-starts_with.
          lv_part = |{ lv_low }*|.
        WHEN cs_condition_op-ends_with.
          lv_part = |*{ lv_low }|.
        WHEN cs_condition_op-empty.
          lv_part = `=`.
        WHEN OTHERS.
          CONTINUE.
      ENDCASE.
      IF lv_exclude = abap_true.
        lv_part = |!{ lv_part }|.
      ENDIF.
      APPEND lv_part TO lt_parts.
    ENDLOOP.

    result = concat_lines_of( table = lt_parts sep = `;` ).

  ENDMETHOD.


  METHOD filter_to_conditions.

    DATA ls_condition TYPE ty_s_condition.
    DATA lv_part TYPE string.
    DATA lv_len TYPE i.

    LOOP AT split_filter_value( value ) INTO lv_part.
      CLEAR ls_condition.
      IF lv_part(1) = `!`.
        ls_condition-exclude = abap_true.
        lv_part = substring( val = lv_part off = 1 ).
        IF lv_part IS INITIAL.
          CONTINUE.
        ENDIF.
      ENDIF.
      lv_len = strlen( lv_part ).
      IF lv_part = `=`.
        ls_condition-operator = cs_condition_op-empty.
      ELSEIF lv_part(1) = `=`.
        "=value is the value itself, a .. in it included
        ls_condition-operator = cs_condition_op-eq.
        ls_condition-low = substring( val = lv_part off = 1 ).
      ELSEIF lv_part CS `..`.
        ls_condition-operator = cs_condition_op-bt.
        SPLIT lv_part AT `..` INTO ls_condition-low ls_condition-high.
        CONDENSE ls_condition-low.
        CONDENSE ls_condition-high.
      ELSEIF lv_len > 2 AND lv_part(2) = `>=`.
        ls_condition-operator = cs_condition_op-ge.
        ls_condition-low = substring( val = lv_part off = 2 ).
      ELSEIF lv_len > 2 AND lv_part(2) = `<=`.
        ls_condition-operator = cs_condition_op-le.
        ls_condition-low = substring( val = lv_part off = 2 ).
      ELSEIF lv_len > 1 AND lv_part(1) = `>`.
        ls_condition-operator = cs_condition_op-gt.
        ls_condition-low = substring( val = lv_part off = 1 ).
      ELSEIF lv_len > 1 AND lv_part(1) = `<`.
        ls_condition-operator = cs_condition_op-lt.
        ls_condition-low = substring( val = lv_part off = 1 ).
      ELSEIF lv_len > 2 AND lv_part(1) = `*` AND substring( val = lv_part off = lv_len - 1 ) = `*`.
        ls_condition-operator = cs_condition_op-contains.
        ls_condition-low = substring( val = lv_part off = 1 len = lv_len - 2 ).
      ELSEIF lv_len > 1 AND substring( val = lv_part off = lv_len - 1 ) = `*`.
        ls_condition-operator = cs_condition_op-starts_with.
        ls_condition-low = substring( val = lv_part len = lv_len - 1 ).
      ELSEIF lv_len > 1 AND lv_part(1) = `*`.
        ls_condition-operator = cs_condition_op-ends_with.
        ls_condition-low = substring( val = lv_part off = 1 ).
      ELSE.
        "no operator: contains for text, equals for the rest
        ls_condition-operator = COND #( WHEN is_text_field( is_field ) = abap_true
                                        THEN cs_condition_op-contains
                                        ELSE cs_condition_op-eq ).
        ls_condition-low = lv_part.
      ENDIF.
      APPEND ls_condition TO result.
    ENDLOOP.

  ENDMETHOD.


  METHOD split_filter_value.

    DATA lv_part TYPE string.
    SPLIT value AT `;` INTO TABLE DATA(lt_parts).
    LOOP AT lt_parts INTO lv_part.
      CONDENSE lv_part.
      IF lv_part IS NOT INITIAL.
        APPEND lv_part TO result.
      ENDIF.
    ENDLOOP.

  ENDMETHOD.


  METHOD get_filter_control.

    IF is_field-is_boolean = abap_true OR is_field-value_help-fixed_values IS NOT INITIAL
      OR ( is_field-value_help-is_dropdown = abap_true AND is_field-value_help-entity_name IS NOT INITIAL ).
      result = cs_filter_control-list.
    ELSEIF is_field-type_kind = `DATS`.
      result = COND #( WHEN is_field-filter_single = abap_true THEN cs_filter_control-date
                       ELSE cs_filter_control-date_range ).
    ELSEIF is_field-value_help-entity_name IS NOT INITIAL AND is_field-filter_single = abap_false.
      result = cs_filter_control-multi.
    ELSE.
      result = cs_filter_control-input.
    ENDIF.

  ENDMETHOD.


  METHOD get_filter_list.

    "the empty entry first - every row
    APPEND VALUE #( ) TO result.
    IF is_field-is_boolean = abap_true.
      APPEND VALUE #( name = `=X` value = yes ) TO result.
      APPEND VALUE #( name = `=`  value = no ) TO result.
      RETURN.
    ENDIF.
    LOOP AT is_field-value_help-fixed_values INTO DATA(ls_value).
      APPEND VALUE #( name  = |={ ls_value-name }|
                      value = COND #( WHEN ls_value-value IS INITIAL THEN ls_value-name
                                      ELSE |{ ls_value-value } ({ ls_value-name })| ) ) TO result.
    ENDLOOP.

  ENDMETHOD.


  METHOD selection_variant_filters.

    DATA lt_words TYPE string_table.
    DATA lt_found TYPE ty_t_name_value.
    DATA lv_failed TYPE abap_bool.
    DATA lv_value TYPE string.
    DATA lv_index TYPE i.
    DATA lv_field TYPE string.
    DATA lv_op TYPE string.

    CLEAR: filters, where.
    LOOP AT is_variant-select_options INTO DATA(ls_option).
      IF line_exists( it_fields[ name = ls_option-name ] ).
        APPEND ls_option TO filters.
      ENDIF.
    ENDLOOP.
    IF is_variant-filter IS INITIAL.
      RETURN.
    ENDIF.

    "an AND of single comparisons (Field OP Value) becomes filter values,
    "anything else is applied as it is
    DATA(lv_filter) = condense( is_variant-filter ).
    IF lv_filter CA `()` OR to_upper( lv_filter ) CS ` OR `.
      lv_failed = abap_true.
    ELSE.
      SPLIT lv_filter AT ` ` INTO TABLE lt_words.
      DELETE lt_words WHERE table_line IS INITIAL.
      lv_index = 1.
      WHILE lv_index <= lines( lt_words ) AND lv_failed = abap_false.
        IF lv_index + 2 > lines( lt_words ).
          lv_failed = abap_true.
          EXIT.
        ENDIF.
        lv_field = to_upper( lt_words[ lv_index ] ).
        lv_op = to_upper( lt_words[ lv_index + 1 ] ).
        lv_value = strip_quotes( lt_words[ lv_index + 2 ] ).
        lv_value = SWITCH #( lv_op
          WHEN `EQ` OR `=`         THEN |={ lv_value }|
          WHEN `NE` OR `<>` OR `!=` THEN |!={ lv_value }|
          WHEN `GT` OR `>`         THEN |>{ lv_value }|
          WHEN `GE` OR `>=`        THEN |>={ lv_value }|
          WHEN `LT` OR `<`         THEN |<{ lv_value }|
          WHEN `LE` OR `<=`        THEN |<={ lv_value }|
          ELSE `` ).
        IF lv_value IS INITIAL OR NOT line_exists( it_fields[ name = lv_field ] )
          OR line_exists( filters[ name = lv_field ] ) OR line_exists( lt_found[ name = lv_field ] ).
          lv_failed = abap_true.
          EXIT.
        ENDIF.
        APPEND VALUE #( name = lv_field value = lv_value ) TO lt_found.
        lv_index = lv_index + 3.
        IF lv_index <= lines( lt_words ).
          IF to_upper( lt_words[ lv_index ] ) <> `AND`.
            lv_failed = abap_true.
            EXIT.
          ENDIF.
          lv_index = lv_index + 1.
          IF lv_index > lines( lt_words ).
            lv_failed = abap_true.
          ENDIF.
        ENDIF.
      ENDWHILE.
    ENDIF.

    IF lv_failed = abap_true.
      where = selection_filter_to_where( filter    = is_variant-filter
                                         it_fields = it_fields ).
      RETURN.
    ENDIF.
    APPEND LINES OF lt_found TO filters.

  ENDMETHOD.


  METHOD selection_variant_where.

    DATA lt_and TYPE string_table.

    IF is_variant-filter IS NOT INITIAL.
      DATA(lv_filter_where) = selection_filter_to_where( filter    = is_variant-filter
                                                         it_fields = it_fields ).
      IF lv_filter_where IS NOT INITIAL.
        APPEND lv_filter_where TO lt_and.
      ENDIF.
    ENDIF.
    LOOP AT is_variant-select_options INTO DATA(ls_option).
      READ TABLE it_fields INTO DATA(ls_field) WITH KEY name = ls_option-name.
      IF sy-subrc <> 0 OR ls_field-is_virtual = abap_true.
        CONTINUE.
      ENDIF.
      DATA(lv_cond) = build_filter_condition( is_field = ls_field
                                              value    = ls_option-value ).
      IF lv_cond IS NOT INITIAL.
        APPEND lv_cond TO lt_and.
      ENDIF.
    ENDLOOP.
    result = concat_lines_of( table = lt_and sep = ` AND ` ).

  ENDMETHOD.


  METHOD get_field_group_fields.

    LOOP AT it_fields INTO DATA(ls_field) WHERE is_hidden = abap_false.
      READ TABLE ls_field-field_groups INTO DATA(ls_group) WITH KEY qualifier = qualifier.
      IF sy-subrc = 0.
        ls_field-field_group_pos = ls_group-position.
        APPEND ls_field TO result.
      ENDIF.
    ENDLOOP.
    SORT result STABLE BY field_group_pos.

  ENDMETHOD.


  METHOD get_line_item_columns.

    DATA ls_column TYPE ty_s_field_info.

    IF qualifier IS INITIAL.
      LOOP AT it_fields INTO ls_column WHERE line_item_pos > 0 AND is_hidden = abap_false.
        APPEND ls_column TO result.
      ENDLOOP.
      SORT result STABLE BY line_item_pos.
      RETURN.
    ENDIF.

    LOOP AT it_fields INTO ls_column WHERE is_hidden = abap_false.
      READ TABLE ls_column-line_items INTO DATA(ls_entry) WITH KEY qualifier = qualifier.
      IF sy-subrc <> 0.
        CONTINUE.
      ENDIF.
      ls_column-line_item_pos = ls_entry-position.
      ls_column-line_item_label = ls_entry-label.
      ls_column-line_item_importance = ls_entry-importance.
      ls_column-is_high_importance = xsdbool( ls_entry-importance CS `HIGH` ).
      ls_column-line_item_crit_field = ls_entry-criticality.
      ls_column-line_item_crit_repr = ls_entry-crit_representation.
      ls_column-line_item_value_qualifier = ls_entry-value_qualifier.
      ls_column-line_item_hidden = ls_entry-hidden.
      ls_column-line_item_width = ls_entry-width.
      ls_column-line_item_icon_url = ls_entry-icon_url.
      "a link type keeps the unqualified entry's target - the qualified one
      "is a plain column unless it says otherwise
      IF ls_entry-type <> ls_column-line_item_type.
        ls_column-line_item_type = ls_entry-type.
      ENDIF.
      APPEND ls_column TO result.
    ENDLOOP.
    SORT result STABLE BY line_item_pos.

  ENDMETHOD.


  METHOD is_safe_url.
    "the scheme as a browser reads it: blanks and control characters
    "inside it do not count
    DATA(lv_url) = to_lower( url ).
    REPLACE ALL OCCURRENCES OF ` ` IN lv_url WITH ``.
    REPLACE ALL OCCURRENCES OF cl_abap_char_utilities=>horizontal_tab IN lv_url WITH ``.
    REPLACE ALL OCCURRENCES OF cl_abap_char_utilities=>newline IN lv_url WITH ``.
    REPLACE ALL OCCURRENCES OF cl_abap_char_utilities=>cr_lf(1) IN lv_url WITH ``.
    IF lv_url IS INITIAL.
      RETURN.
    ENDIF.
    result = xsdbool( NOT ( lv_url CP `javascript:*` OR lv_url CP `vbscript:*` OR lv_url CP `data:*` ) ).
  ENDMETHOD.


  METHOD criticality_level.
    DATA(lv_level) = to_upper( replace( val  = strip_quotes( condense( val ) )
                                        sub  = `#`
                                        with = `` ) ).
    result = SWITCH #( lv_level
      WHEN `NEGATIVE` OR `1` THEN `1`
      WHEN `CRITICAL` OR `2` THEN `2`
      WHEN `POSITIVE` OR `3` THEN `3`
      WHEN `INFORMATION` OR `5` THEN `5`
      WHEN `NEUTRAL` OR `0` THEN `0` ).
  ENDMETHOD.


  METHOD get_value_criticality.
    DATA(lv_value) = condense( value ).
    LOOP AT it_values INTO DATA(ls_value).
      IF condense( ls_value-name ) = lv_value.
        result = ls_value-value.
        RETURN.
      ENDIF.
    ENDLOOP.
  ENDMETHOD.


  METHOD criticality_binding.

    DATA(lv_crit) = to_upper( condense( criticality ) ).
    lv_crit = replace( val = lv_crit sub = `#` with = `` ).
    IF lv_crit IS INITIAL.
      RETURN.
    ENDIF.

    "a literal: the state (or icon) itself
    IF lv_crit CO `0123456789` OR lv_crit = `POSITIVE` OR lv_crit = `NEGATIVE` OR lv_crit = `CRITICAL`
      OR lv_crit = `NEUTRAL` OR lv_crit = `INFORMATION`.
      DATA(lv_level) = SWITCH string( lv_crit
        WHEN `1` OR `NEGATIVE`    THEN `1`
        WHEN `2` OR `CRITICAL`    THEN `2`
        WHEN `3` OR `POSITIVE`    THEN `3`
        WHEN `5` OR `INFORMATION` THEN `5`
        ELSE `0` ).
      IF kind = `COLOR`.
        result = SWITCH #( lv_level
          WHEN `1` THEN `Error`
          WHEN `2` THEN `Critical`
          WHEN `3` THEN `Good`
          ELSE `Neutral` ).
        RETURN.
      ENDIF.
      IF kind = `ICON`.
        result = SWITCH #( lv_level
          WHEN `1` THEN `sap-icon://error`
          WHEN `2` THEN `sap-icon://alert`
          WHEN `3` THEN `sap-icon://sys-enter-2`
          WHEN `5` THEN `sap-icon://message-information`
          ELSE `` ).
      ELSE.
        result = SWITCH #( lv_level
          WHEN `1` THEN `Error`
          WHEN `2` THEN `Warning`
          WHEN `3` THEN `Success`
          WHEN `5` THEN `Information`
          ELSE `None` ).
      ENDIF.
      RETURN.
    ENDIF.

    "a field: 1 negative, 2 critical, 3 positive, 5 information, 0 and
    "every other value neutral
    DATA(lv_path) = `${` && lv_crit && `}`.
    IF kind = `ICON`.
      result = `{= ` && lv_path && ` === 3 ? 'sap-icon://sys-enter-2' : (` &&
               lv_path && ` === 1 ? 'sap-icon://error' : (` &&
               lv_path && ` === 2 ? 'sap-icon://alert' : (` &&
               lv_path && ` === 5 ? 'sap-icon://message-information' : ''))) }`.
      RETURN.
    ENDIF.
    IF kind = `COLOR`.
      result = `{= ` && lv_path && ` === 3 ? 'Good' : (` &&
               lv_path && ` === 1 ? 'Error' : (` &&
               lv_path && ` === 2 ? 'Critical' : 'Neutral')) }`.
      RETURN.
    ENDIF.
    result = `{= ` && lv_path && ` === 3 ? 'Success' : (` &&
             lv_path && ` === 1 ? 'Error' : (` &&
             lv_path && ` === 2 ? 'Warning' : (` &&
             lv_path && ` === 5 ? 'Information' : 'None'))) }`.

  ENDMETHOD.


  METHOD get_navigation_params.

    FIELD-SYMBOLS <lv_value> TYPE any.

    IF field IS NOT INITIAL.
      UNASSIGN <lv_value>.
      ASSIGN COMPONENT field OF STRUCTURE row TO <lv_value>.
      IF <lv_value> IS NOT ASSIGNED.
        RETURN.
      ENDIF.
      READ TABLE bindings INTO DATA(ls_own) WITH KEY local_element = to_upper( field ).
      APPEND VALUE #( name  = COND #( WHEN sy-subrc = 0 AND ls_own-element IS NOT INITIAL THEN ls_own-element
                                      ELSE to_upper( field ) )
                      value = condense( |{ <lv_value> }| ) ) TO result.
    ENDIF.
    LOOP AT bindings INTO DATA(ls_binding) WHERE local_element IS NOT INITIAL.
      IF field IS NOT INITIAL AND ls_binding-local_element = to_upper( field ).
        CONTINUE.
      ENDIF.
      UNASSIGN <lv_value>.
      ASSIGN COMPONENT ls_binding-local_element OF STRUCTURE row TO <lv_value>.
      IF <lv_value> IS NOT ASSIGNED.
        CONTINUE.
      ENDIF.
      DATA(lv_name) = COND string( WHEN ls_binding-element IS NOT INITIAL THEN ls_binding-element
                                   ELSE ls_binding-local_element ).
      IF line_exists( result[ name = lv_name ] ).
        CONTINUE.
      ENDIF.
      APPEND VALUE #( name = lv_name value = condense( |{ <lv_value> }| ) ) TO result.
    ENDLOOP.

  ENDMETHOD.


  METHOD normalize_css_width.

    DATA lv_number TYPE string.
    DATA(lv_width) = to_lower( val ).
    CONDENSE lv_width NO-GAPS.
    IF lv_width IS INITIAL.
      RETURN.
    ENDIF.
    IF lv_width = `auto`.
      result = lv_width.
      RETURN.
    ENDIF.
    DATA(lv_unit) = ``.
    DATA(lv_len) = strlen( lv_width ).
    IF lv_len > 3 AND substring( val = lv_width off = lv_len - 3 ) = `rem`.
      lv_unit = `rem`.
    ELSEIF lv_len > 2 AND ( substring( val = lv_width off = lv_len - 2 ) = `px`
                         OR substring( val = lv_width off = lv_len - 2 ) = `em` ).
      lv_unit = substring( val = lv_width off = lv_len - 2 ).
    ELSEIF lv_len > 1 AND substring( val = lv_width off = lv_len - 1 ) = `%`.
      lv_unit = `%`.
    ENDIF.
    lv_number = substring( val = lv_width len = lv_len - strlen( lv_unit ) ).
    IF lv_number IS INITIAL OR lv_number CN `0123456789.` OR lv_number CS `..` OR lv_number(1) = `.`.
      RETURN.
    ENDIF.
    result = |{ lv_number }{ COND string( WHEN lv_unit IS INITIAL THEN `rem` ELSE lv_unit ) }|.

  ENDMETHOD.


  METHOD parse_association_path.

    DATA(lv_path) = to_upper( condense( strip_quotes( val ) ) ).
    SPLIT lv_path AT `.` INTO TABLE DATA(lt_parts).
    IF lines( lt_parts ) <> 2.
      RETURN.
    ENDIF.
    DATA(lv_assoc) = lt_parts[ 1 ].
    DATA(lv_element) = lt_parts[ 2 ].
    IF lv_assoc IS INITIAL OR lv_element IS INITIAL.
      RETURN.
    ENDIF.
    result-path = lv_path.
    result-association = lv_assoc.
    result-element = lv_element.

  ENDMETHOD.


  METHOD parse_path_fields.

    DATA lv_idx TYPE i.
    DATA lt_sources TYPE string_table.

    lt_sources = VALUE #( ( `LINEITEM` ) ( `IDENTIFICATION` ) ( `FIELDGROUP` ) ).
    LOOP AT lt_sources INTO DATA(lv_source).
      DATA(lt_entries) = get_entries( it_annos = it_annos prefix = |UI.{ lv_source }| ).
      CLEAR lv_idx.
      LOOP AT lt_entries INTO DATA(ls_entry).
        IF ls_entry-idx = lv_idx.
          CONTINUE.
        ENDIF.
        lv_idx = ls_entry-idx.
        DATA(lv_type) = get_entry_value( it_entries = lt_entries idx = lv_idx prop = `TYPE` ).
        IF lv_type CS `FOR_ACTION` OR lv_type CS `FOR_INTENT`.
          CONTINUE.
        ENDIF.
        DATA(ls_path) = parse_association_path( get_entry_value( it_entries = lt_entries idx = lv_idx prop = `VALUE` ) ).
        IF ls_path IS INITIAL.
          CONTINUE.
        ENDIF.
        IF hidden_value( get_entry_value( it_entries = lt_entries idx = lv_idx prop = `HIDDEN` ) ) = `TRUE`.
          CONTINUE.
        ENDIF.
        ls_path-source = lv_source.
        ls_path-qualifier = strip_quotes( get_entry_value( it_entries = lt_entries idx = lv_idx prop = `QUALIFIER` ) ).
        ls_path-position = to_int( get_entry_value( it_entries = lt_entries idx = lv_idx prop = `POSITION` ) ).
        ls_path-label = strip_quotes( get_entry_value( it_entries = lt_entries idx = lv_idx prop = `LABEL` ) ).
        ls_path-importance = to_upper( replace( val  = strip_quotes( get_entry_value( it_entries = lt_entries
                                                                                      idx        = lv_idx
                                                                                      prop       = `IMPORTANCE` ) )
                                                sub  = `#`
                                                with = `` ) ).
        APPEND ls_path TO result.
      ENDLOOP.
    ENDLOOP.

  ENDMETHOD.


  METHOD is_side_effect_field.

    DATA(lv_field) = to_upper( field ).
    LOOP AT fields INTO DATA(lv_name).
      DATA(lv_upper) = to_upper( condense( lv_name ) ).
      IF lv_upper = `*` OR lv_upper = lv_field.
        result = abap_true.
        RETURN.
      ENDIF.
    ENDLOOP.

  ENDMETHOD.


  METHOD get_changed_fields.

    DATA lo_struct TYPE REF TO cl_abap_structdescr.
    DATA lv_name TYPE string.
    FIELD-SYMBOLS <lv_new> TYPE any.
    FIELD-SYMBOLS <lv_old> TYPE any.

    TRY.
        lo_struct ?= cl_abap_typedescr=>describe_by_data( row ).
      CATCH cx_root.
        RETURN.
    ENDTRY.
    LOOP AT lo_struct->components INTO DATA(ls_comp).
      lv_name = ls_comp-name.
      UNASSIGN: <lv_new>, <lv_old>.
      ASSIGN COMPONENT lv_name OF STRUCTURE row TO <lv_new>.
      ASSIGN COMPONENT lv_name OF STRUCTURE original TO <lv_old>.
      IF <lv_new> IS NOT ASSIGNED OR <lv_old> IS NOT ASSIGNED.
        CONTINUE.
      ENDIF.
      IF <lv_new> <> <lv_old>.
        APPEND lv_name TO result.
      ENDIF.
    ENDLOOP.

  ENDMETHOD.


  METHOD get_admin_fields.

    DATA lt_kinds TYPE string_table.
    lt_kinds = VALUE #( ( `CREATED_BY` ) ( `CREATED_AT` ) ( `LAST_CHANGED_BY` ) ( `LAST_CHANGED_AT` ) ).
    LOOP AT lt_kinds INTO DATA(lv_kind).
      READ TABLE it_fields INTO DATA(ls_field) WITH KEY admin_field = lv_kind.
      IF sy-subrc = 0.
        APPEND ls_field TO result.
      ENDIF.
    ENDLOOP.

  ENDMETHOD.


  METHOD order_sections.

    DATA lt_placed TYPE string_table.

    LOOP AT ids INTO DATA(lv_id).
      LOOP AT custom INTO DATA(ls_before) WHERE anchor = lv_id.
        IF to_upper( ls_before-placement ) = `BEFORE`.
          APPEND VALUE #( id = ls_before-id custom = abap_true ) TO result.
          APPEND ls_before-id TO lt_placed.
        ENDIF.
      ENDLOOP.
      APPEND VALUE #( id = lv_id ) TO result.
      LOOP AT custom INTO DATA(ls_after) WHERE anchor = lv_id.
        IF to_upper( ls_after-placement ) <> `BEFORE`.
          APPEND VALUE #( id = ls_after-id custom = abap_true ) TO result.
          APPEND ls_after-id TO lt_placed.
        ENDIF.
      ENDLOOP.
    ENDLOOP.

    "no anchor, or one that is not there - at the end
    LOOP AT custom INTO DATA(ls_rest).
      IF line_exists( lt_placed[ table_line = ls_rest-id ] ).
        CONTINUE.
      ENDIF.
      APPEND VALUE #( id = ls_rest-id custom = abap_true ) TO result.
    ENDLOOP.

  ENDMETHOD.


  METHOD get_hierarchy.

    DATA lv_assoc TYPE string.
    DATA lv_sort_idx TYPE string.

    result-delete_mode = cs_tree_delete-subtree.
    LOOP AT is_entity-entity_annotations INTO DATA(ls_anno).
      DATA(lv_key) = to_upper( ls_anno-key ).
      DATA(lv_value) = strip_quotes( ls_anno-value ).
      IF lv_key CP `ODATA.HIERARCHY.RECURSIVEHIERARCHY*ENTITY.NAME`.
        result-name = to_upper( lv_value ).
      ELSEIF lv_key CP `HIERARCHY.PARENTCHILD*RECURSE.PARENT*`.
        result-parent_field = to_upper( lv_value ).
      ELSEIF lv_key CP `HIERARCHY.PARENTCHILD*RECURSE.CHILD*`.
        result-node_field = to_upper( lv_value ).
      ELSEIF lv_key CP `HIERARCHY.PARENTCHILD*RECURSEBY`
        OR lv_key = `OBJECTMODEL.HIERARCHY.ASSOCIATION`.
        lv_assoc = to_upper( lv_value ).
      ELSEIF lv_key CP `HIERARCHY.PARENTCHILD*SIBLINGSORDER*.BY`.
        "SIBLINGSORDER$n$.BY - its DIRECTION follows under the same index
        lv_sort_idx = substring_before( val = lv_key sub = `.BY` ).
        APPEND VALUE ty_s_sort( field = to_upper( lv_value ) ) TO result-order_by.
      ELSEIF lv_key CP `HIERARCHY.PARENTCHILD*SIBLINGSORDER*.DIRECTION`
        AND result-order_by IS NOT INITIAL
        AND substring_before( val = lv_key sub = `.DIRECTION` ) = lv_sort_idx.
        result-order_by[ lines( result-order_by ) ]-descending = xsdbool( to_upper( lv_value ) CS `DESC` ).
      ENDIF.
    ENDLOOP.

    IF result-node_field IS NOT INITIAL AND result-parent_field IS NOT INITIAL.
      RETURN.
    ENDIF.
    CLEAR: result-node_field, result-parent_field.

    IF lv_assoc IS NOT INITIAL.
      result-parent_assoc = lv_assoc.
      get_hierarchy_fields( EXPORTING it_associations = is_entity-associations
                                      association     = lv_assoc
                            CHANGING  cs_hierarchy    = result ).
      RETURN.
    ENDIF.

    "the entity's association to itself whose target fields are keys - its
    "parent (an association to the children compares a key with a parent)
    DATA(lv_entity) = to_upper( is_entity-name ).
    LOOP AT is_entity-associations INTO DATA(ls_assoc)
      WHERE target = lv_entity AND is_composition = abap_false AND conditions IS NOT INITIAL.
      DATA(lv_parent_assoc) = abap_true.
      DATA(lv_differs) = abap_false.
      LOOP AT ls_assoc-conditions INTO DATA(ls_cond).
        IF NOT line_exists( is_entity-keys[ table_line = ls_cond-target ] ).
          lv_parent_assoc = abap_false.
        ENDIF.
        IF ls_cond-local <> ls_cond-target.
          lv_differs = abap_true.
        ENDIF.
      ENDLOOP.
      IF lv_parent_assoc = abap_true AND lv_differs = abap_true.
        result-parent_assoc = ls_assoc-name.
        get_hierarchy_fields( EXPORTING it_associations = is_entity-associations
                                        association     = ls_assoc-name
                              CHANGING  cs_hierarchy    = result ).
        RETURN.
      ENDIF.
    ENDLOOP.

  ENDMETHOD.


  METHOD get_hierarchy_fields.
    READ TABLE it_associations INTO DATA(ls_assoc) WITH KEY name = to_upper( association ).
    IF sy-subrc <> 0.
      RETURN.
    ENDIF.
    LOOP AT ls_assoc-conditions INTO DATA(ls_cond).
      IF ls_cond-local = ls_cond-target.
        CONTINUE.
      ENDIF.
      cs_hierarchy-parent_field = ls_cond-local.
      cs_hierarchy-node_field = ls_cond-target.
      RETURN.
    ENDLOOP.
  ENDMETHOD.


  METHOD parse_ddl_hierarchy.

    DATA lt_where TYPE string_table.
    DATA(lt_tokens) = tokenize_ddl( source ).
    DATA(lv_count) = lines( lt_tokens ).
    DATA(lt_upper) = lt_tokens.
    LOOP AT lt_upper ASSIGNING FIELD-SYMBOL(<lv_token>).
      <lv_token> = to_upper( <lv_token> ).
    ENDLOOP.
    "the words that end the start condition or the order
    DATA(lt_stop) = VALUE string_table( ( `SIBLINGS` ) ( `DEPTH` ) ( `NODETYPE` ) ( `LOAD` ) ( `PERIOD` )
                                        ( `MULTIPLE` ) ( `ORPHANS` ) ( `CYCLES` ) ( `GENERATE` ) ( `CACHE` )
                                        ( `DIRECTORY` ) ).
    result-delete_mode = cs_tree_delete-subtree.

    DATA(lv_idx) = 1.
    WHILE lv_idx <= lv_count.
      DATA(lv_word) = lt_upper[ lv_idx ].
      IF lv_word = `DEFINE` AND lv_idx + 2 <= lv_count AND lt_upper[ lv_idx + 1 ] = `HIERARCHY`.
        result-name = lt_upper[ lv_idx + 2 ].
        lv_idx = lv_idx + 3.
      ELSEIF lv_word = `SOURCE` AND lv_idx + 1 <= lv_count AND result-source IS INITIAL.
        result-source = lt_upper[ lv_idx + 1 ].
        lv_idx = lv_idx + 2.
      ELSEIF lv_word = `PARENT` AND lv_idx + 2 <= lv_count AND lt_upper[ lv_idx + 1 ] = `ASSOCIATION`.
        result-parent_assoc = lt_upper[ lv_idx + 2 ].
        lv_idx = lv_idx + 3.
      ELSEIF lv_word = `START` AND lv_idx + 1 <= lv_count AND lt_upper[ lv_idx + 1 ] = `WHERE`.
        "the condition as written - up to the next clause or the closing
        "parenthesis of the hierarchy
        lv_idx = lv_idx + 2.
        DATA(lv_depth) = 0.
        CLEAR lt_where.
        WHILE lv_idx <= lv_count.
          lv_word = lt_upper[ lv_idx ].
          IF line_exists( lt_stop[ table_line = lv_word ] ) AND lv_depth = 0.
            EXIT.
          ENDIF.
          CASE lv_word.
            WHEN `(`.
              lv_depth = lv_depth + 1.
            WHEN `)`.
              IF lv_depth = 0.
                EXIT.
              ENDIF.
              lv_depth = lv_depth - 1.
          ENDCASE.
          APPEND lt_tokens[ lv_idx ] TO lt_where.
          lv_idx = lv_idx + 1.
        ENDWHILE.
        result-start_where = concat_lines_of( table = lt_where sep = ` ` ).
      ELSEIF lv_word = `SIBLINGS` AND lv_idx + 2 <= lv_count
        AND lt_upper[ lv_idx + 1 ] = `ORDER` AND lt_upper[ lv_idx + 2 ] = `BY`.
        lv_idx = lv_idx + 3.
        WHILE lv_idx <= lv_count.
          lv_word = lt_upper[ lv_idx ].
          IF lv_word = `)` OR line_exists( lt_stop[ table_line = lv_word ] ).
            EXIT.
          ELSEIF lv_word = `ASCENDING`.
            lv_idx = lv_idx + 1.
          ELSEIF lv_word = `DESCENDING`.
            IF result-order_by IS NOT INITIAL.
              result-order_by[ lines( result-order_by ) ]-descending = abap_true.
            ENDIF.
            lv_idx = lv_idx + 1.
          ELSEIF lv_word = `,`.
            lv_idx = lv_idx + 1.
          ELSE.
            APPEND VALUE ty_s_sort( field = lv_word ) TO result-order_by.
            lv_idx = lv_idx + 1.
          ENDIF.
        ENDWHILE.
      ELSE.
        lv_idx = lv_idx + 1.
      ENDIF.
    ENDWHILE.

  ENDMETHOD.


  METHOD read_hierarchy.

    result = get_hierarchy( is_entity ).
    IF result-node_field IS NOT INITIAL OR result-name IS INITIAL.
      RETURN.
    ENDIF.
    "the CDS hierarchy the OData annotation names: its source's association
    "to the parent says which field is the parent
    DATA(ls_parsed) = parse_ddl_hierarchy( read_ddl_source( result-name ) ).
    IF ls_parsed-parent_assoc IS INITIAL.
      RETURN.
    ENDIF.
    result-source = ls_parsed-source.
    result-parent_assoc = ls_parsed-parent_assoc.
    result-start_where = ls_parsed-start_where.
    IF result-order_by IS INITIAL.
      result-order_by = ls_parsed-order_by.
    ENDIF.
    DATA(lt_assoc) = is_entity-associations.
    IF NOT line_exists( lt_assoc[ name = ls_parsed-parent_assoc ] ) AND ls_parsed-source IS NOT INITIAL.
      lt_assoc = read_associations( ls_parsed-source ).
    ENDIF.
    get_hierarchy_fields( EXPORTING it_associations = lt_assoc
                                    association     = ls_parsed-parent_assoc
                          CHANGING  cs_hierarchy    = result ).

  ENDMETHOD.


  METHOD build_tree.

    TYPES:
      BEGIN OF ty_s_child,
        parent TYPE string,
        pos    TYPE i,
      END OF ty_s_child.
    TYPES:
      BEGIN OF ty_s_stack,
        pos   TYPE i,
        level TYPE i,
        "the position of the parent in result, 0 for a root
        out   TYPE i,
      END OF ty_s_stack.
    "by parent - a node finds its children without a scan of every row;
    "pos keeps the siblings' order (since 2026-11)
    DATA lt_children TYPE SORTED TABLE OF ty_s_child WITH UNIQUE KEY parent pos.
    DATA lt_keys TYPE SORTED TABLE OF string WITH UNIQUE KEY table_line.
    "the positions placed: every row is placed once - a node whose key
    "repeats (a composite node key, an empty one) is a row of its own, not
    "dropped (since 2026-11)
    DATA lt_placed TYPE SORTED TABLE OF i WITH UNIQUE KEY table_line.
    DATA lv_scan TYPE i.
    DATA lt_roots TYPE STANDARD TABLE OF i WITH EMPTY KEY.
    DATA lt_stack TYPE STANDARD TABLE OF ty_s_stack WITH EMPTY KEY.
    DATA lt_push TYPE STANDARD TABLE OF i WITH EMPTY KEY.
    DATA ls_top TYPE ty_s_stack.
    DATA lv_pos TYPE i.
    DATA lv_child TYPE i.
    DATA lv_out TYPE i.

    LOOP AT it_nodes INTO DATA(ls_node).
      INSERT ls_node-key INTO TABLE lt_keys.
    ENDLOOP.
    LOOP AT it_nodes INTO ls_node.
      lv_pos = sy-tabix.
      IF ls_node-parent IS INITIAL OR ls_node-parent = ls_node-key
        OR NOT line_exists( lt_keys[ table_line = ls_node-parent ] ).
        APPEND lv_pos TO lt_roots.
      ELSE.
        INSERT VALUE #( parent = ls_node-parent pos = lv_pos ) INTO TABLE lt_children.
      ENDIF.
    ENDLOOP.

    "a cycle has no root: its first node is one - the loop below adds it
    DATA(lv_next_root) = 1.
    DO.
      IF lv_next_root <= lines( lt_roots ).
        lv_pos = lt_roots[ lv_next_root ].
        lv_next_root = lv_next_root + 1.
      ELSE.
        CLEAR lv_pos.
        "the rows of a cycle, and those under a key placed already
        WHILE lv_scan < lines( it_nodes ).
          lv_scan = lv_scan + 1.
          IF NOT line_exists( lt_placed[ table_line = lv_scan ] ).
            lv_pos = lv_scan.
            EXIT.
          ENDIF.
        ENDWHILE.
        IF lv_pos = 0.
          EXIT.
        ENDIF.
      ENDIF.
      IF line_exists( lt_placed[ table_line = lv_pos ] ).
        CONTINUE.
      ENDIF.

      lt_stack = VALUE #( ( pos = lv_pos level = 0 out = 0 ) ).
      WHILE lt_stack IS NOT INITIAL.
        ls_top = lt_stack[ lines( lt_stack ) ].
        DELETE lt_stack INDEX lines( lt_stack ).
        ls_node = it_nodes[ ls_top-pos ].
        IF line_exists( lt_placed[ table_line = ls_top-pos ] ).
          CONTINUE.
        ENDIF.
        INSERT ls_top-pos INTO TABLE lt_placed.
        ls_node-index = COND #( WHEN ls_node-index IS INITIAL THEN ls_top-pos ELSE ls_node-index ).
        ls_node-level = ls_top-level.
        ls_node-expanded = xsdbool( expand_all = abap_true OR line_exists( expanded[ table_line = ls_node-key ] ) ).
        IF ls_top-out = 0.
          ls_node-visible = abap_true.
        ELSE.
          ls_node-visible = xsdbool( result[ ls_top-out ]-visible = abap_true
                                     AND result[ ls_top-out ]-expanded = abap_true ).
        ENDIF.
        CLEAR lt_push.
        LOOP AT lt_children INTO DATA(ls_child) WHERE parent = ls_node-key.
          IF NOT line_exists( lt_placed[ table_line = ls_child-pos ] )
            AND NOT line_exists( lt_push[ table_line = ls_child-pos ] ).
            APPEND ls_child-pos TO lt_push.
          ENDIF.
        ENDLOOP.
        ls_node-has_children = xsdbool( lt_push IS NOT INITIAL ).
        APPEND ls_node TO result.
        lv_out = lines( result ).
        "the children in reverse, so that the first is taken next
        lv_child = lines( lt_push ).
        WHILE lv_child > 0.
          APPEND VALUE #( pos = lt_push[ lv_child ] level = ls_top-level + 1 out = lv_out ) TO lt_stack.
          lv_child = lv_child - 1.
        ENDWHILE.
      ENDWHILE.
    ENDDO.

  ENDMETHOD.


  METHOD get_tree_descendants.

    DATA lt_level TYPE STANDARD TABLE OF i WITH EMPTY KEY.
    DATA lt_found TYPE string_table.
    DATA lv_level TYPE i.

    DATA(lv_node) = key.
    READ TABLE it_tree INTO DATA(ls_node) WITH KEY key = lv_node.
    IF sy-subrc <> 0.
      RETURN.
    ENDIF.
    "depth first: the descendants follow the node until a level as high
    DATA(lv_from) = sy-tabix + 1.
    lv_level = ls_node-level.
    LOOP AT it_tree INTO DATA(ls_desc) FROM lv_from.
      IF ls_desc-level <= lv_level.
        EXIT.
      ENDIF.
      APPEND ls_desc-key TO lt_found.
      APPEND ls_desc-level TO lt_level.
    ENDLOOP.
    "the deepest first
    DATA(lv_max) = 0.
    LOOP AT lt_level INTO DATA(lv_l).
      IF lv_l > lv_max.
        lv_max = lv_l.
      ENDIF.
    ENDLOOP.
    WHILE lv_max > lv_level.
      LOOP AT lt_found INTO DATA(lv_key).
        IF lt_level[ sy-tabix ] = lv_max.
          APPEND lv_key TO result.
        ENDIF.
      ENDLOOP.
      lv_max = lv_max - 1.
    ENDWHILE.

  ENDMETHOD.


  METHOD get_tree_children.
    DATA(lv_parent) = key.
    LOOP AT it_tree INTO DATA(ls_node) WHERE parent = lv_parent.
      IF ls_node-key <> lv_parent.
        APPEND ls_node-key TO result.
      ENDIF.
    ENDLOOP.
  ENDMETHOD.


  METHOD get_tree_indent.
    DATA lv_rem TYPE decfloat34.
    lv_rem = level * 3 / 2.
    result = |{ lv_rem }rem|.
  ENDMETHOD.


  METHOD normalize_aggregation.
    DATA(lv_val) = to_upper( condense( replace( val = strip_quotes( val ) sub = `#` with = `` occ = 0 ) ) ).
    CASE lv_val.
      WHEN `SUM` OR `MIN` OR `MAX` OR `AVG` OR `COUNT_DISTINCT`.
        result = lv_val.
    ENDCASE.
  ENDMETHOD.


  METHOD get_aggregations.
    LOOP AT it_fields INTO DATA(ls_field) WHERE aggregation_default IS NOT INITIAL.
      APPEND VALUE #( field  = ls_field-name
                      method = ls_field-aggregation_default ) TO result.
    ENDLOOP.
  ENDMETHOD.


  METHOD build_aggregate_select.

    DATA lt_parts TYPE string_table.
    DATA lt_group TYPE string_table.

    IF it_aggregations IS INITIAL.
      RETURN.
    ENDIF.
    DATA(lv_group_by) = to_upper( group_by ).
    SPLIT lv_group_by AT `,` INTO TABLE lt_group.
    LOOP AT lt_group ASSIGNING FIELD-SYMBOL(<lv_group>).
      <lv_group> = condense( <lv_group> ).
    ENDLOOP.
    DELETE lt_group WHERE table_line IS INITIAL.
    APPEND LINES OF lt_group TO lt_parts.
    LOOP AT it_aggregations INTO DATA(ls_agg).
      DATA(lv_field) = to_upper( ls_agg-field ).
      IF line_exists( lt_group[ table_line = lv_field ] ).
        CONTINUE.
      ENDIF.
      CASE ls_agg-method.
        WHEN `COUNT_DISTINCT`.
          APPEND |COUNT( DISTINCT { lv_field } ) AS { lv_field }| TO lt_parts.
        WHEN `SUM` OR `MIN` OR `MAX` OR `AVG`.
          APPEND |{ ls_agg-method }( { lv_field } ) AS { lv_field }| TO lt_parts.
      ENDCASE.
    ENDLOOP.
    result = concat_lines_of( table = lt_parts sep = `, ` ).

  ENDMETHOD.


  METHOD get_value_help_filters.

    FIELD-SYMBOLS <lv_value> TYPE any.

    LOOP AT it_bindings INTO DATA(ls_bind) WHERE element IS NOT INITIAL.
      IF ls_bind-usage IS NOT INITIAL AND to_upper( ls_bind-usage ) NS `FILTER`.
        CONTINUE.
      ENDIF.
      IF ls_bind-local_element IS INITIAL.
        IF ls_bind-local_constant IS NOT INITIAL.
          APPEND VALUE #( name = ls_bind-element value = ls_bind-local_constant ) TO result.
        ENDIF.
        CONTINUE.
      ENDIF.
      IF source IS NOT SUPPLIED.
        CONTINUE.
      ENDIF.
      ASSIGN COMPONENT ls_bind-local_element OF STRUCTURE source TO <lv_value>.
      IF sy-subrc = 0 AND <lv_value> IS NOT INITIAL.
        APPEND VALUE #( name = ls_bind-element value = |{ <lv_value> }| ) TO result.
      ENDIF.
    ENDLOOP.

  ENDMETHOD.


  METHOD get_chart_order.

    DATA(lv_dimension) = to_upper( dimension ).
    DATA(lv_measure) = to_upper( measure ).
    LOOP AT sort_order INTO DATA(ls_sort).
      DATA(lv_sort_field) = to_upper( ls_sort-field ).
      CASE lv_sort_field.
        WHEN lv_dimension.
          result = VALUE #( field = `DIMENSION` descending = ls_sort-descending ).
          RETURN.
        WHEN lv_measure.
          result = VALUE #( field = `MEASURE` descending = ls_sort-descending ).
          RETURN.
      ENDCASE.
    ENDLOOP.
    IF chart_type = `TREND`.
      result = VALUE #( field = `DIMENSION` ).
    ELSE.
      result = VALUE #( field = `MEASURE` descending = abap_true ).
    ENDIF.

  ENDMETHOD.


  METHOD get_fcl_layout.
    IF columns >= 3.
      result = COND #( WHEN full_screen = abap_true THEN `EndColumnFullScreen` ELSE `ThreeColumnsMidExpanded` ).
    ELSEIF columns = 2.
      result = COND #( WHEN full_screen = abap_true THEN `MidColumnFullScreen` ELSE `TwoColumnsMidExpanded` ).
    ELSE.
      result = `OneColumn`.
    ENDIF.
  ENDMETHOD.


  METHOD get_view_namespaces.

    DATA lv_rest TYPE string.

    DATA(lv_start) = find( val = xml sub = `<` ).
    IF lv_start < 0.
      RETURN.
    ENDIF.
    DATA(lv_end) = find( val = xml sub = `>` off = lv_start ).
    IF lv_end < 0.
      RETURN.
    ENDIF.
    "the builder escapes every > in a value, so the first one ends the tag
    lv_rest = substring( val = xml off = lv_start len = lv_end - lv_start ).
    DO.
      DATA(lv_pos) = find( val = lv_rest sub = ` xmlns` ).
      IF lv_pos < 0.
        EXIT.
      ENDIF.
      lv_rest = substring( val = lv_rest off = lv_pos + 1 ).
      DATA(lv_eq) = find( val = lv_rest sub = `="` ).
      IF lv_eq < 0.
        EXIT.
      ENDIF.
      DATA(lv_name) = substring( val = lv_rest len = lv_eq ).
      lv_rest = substring( val = lv_rest off = lv_eq + 2 ).
      DATA(lv_quote) = find( val = lv_rest sub = `"` ).
      IF lv_quote < 0.
        EXIT.
      ENDIF.
      APPEND VALUE #( name = lv_name value = substring( val = lv_rest len = lv_quote ) ) TO result.
      lv_rest = substring( val = lv_rest off = lv_quote + 1 ).
    ENDDO.

  ENDMETHOD.


  METHOD get_view_body.

    DATA(lv_start) = find( val = xml sub = `<` ).
    IF lv_start < 0.
      RETURN.
    ENDIF.
    DATA(lv_end) = find( val = xml sub = `>` off = lv_start ).
    DATA(lv_close) = find( val = xml sub = `</` occ = -1 ).
    IF lv_end < 0 OR lv_close <= lv_end OR substring( val = xml off = lv_end - 1 len = 1 ) = `/`.
      RETURN.
    ENDIF.
    result = substring( val = xml off = lv_end + 1 len = lv_close - lv_end - 1 ).
    "the Shell the floorplans put their page in
    DATA(lv_shell) = `<Shell>`.
    DATA(lv_shell_end) = `</Shell>`.
    DATA(lv_length) = strlen( result ).
    IF lv_length > strlen( lv_shell ) + strlen( lv_shell_end )
      AND substring( val = result len = strlen( lv_shell ) ) = lv_shell
      AND substring( val = result off = lv_length - strlen( lv_shell_end ) ) = lv_shell_end.
      result = substring( val = result
                          off = strlen( lv_shell )
                          len = lv_length - strlen( lv_shell ) - strlen( lv_shell_end ) ).
    ENDIF.

  ENDMETHOD.


  METHOD compose_view.

    DATA lv_added TYPE string.

    result = skeleton.
    LOOP AT it_parts INTO DATA(ls_part) WHERE name IS NOT INITIAL.
      DATA(lv_pos) = find( val = result sub = ls_part-name ).
      IF lv_pos < 0.
        CONTINUE.
      ENDIF.
      result = substring( val = result len = lv_pos ) && ls_part-value
            && substring( val = result off = lv_pos + strlen( ls_part-name ) ).
    ENDLOOP.

    "the namespaces of the parts that the root does not declare yet
    DATA(lt_have) = get_view_namespaces( result ).
    LOOP AT it_namespaces INTO DATA(ls_ns).
      IF line_exists( lt_have[ name = ls_ns-name ] ).
        CONTINUE.
      ENDIF.
      APPEND ls_ns TO lt_have.
      lv_added = |{ lv_added } { ls_ns-name }="{ ls_ns-value }"|.
    ENDLOOP.
    IF lv_added IS INITIAL.
      RETURN.
    ENDIF.
    DATA(lv_start) = find( val = result sub = `<` ).
    DATA(lv_end) = find( val = result sub = `>` off = COND i( WHEN lv_start < 0 THEN 0 ELSE lv_start ) ).
    IF lv_end < 0.
      RETURN.
    ENDIF.
    IF lv_end > 0 AND substring( val = result off = lv_end - 1 len = 1 ) = `/`.
      lv_end = lv_end - 1.
    ENDIF.
    result = substring( val = result len = lv_end ) && lv_added && substring( val = result off = lv_end ).

  ENDMETHOD.


  METHOD to_column_event.
    result = |{ column }~{ event }|.
  ENDMETHOD.


  METHOD split_column_event.
    CLEAR: column, event.
    DATA(lv_pos) = find( val = val sub = `~` ).
    IF lv_pos <= 0.
      event = val.
      RETURN.
    ENDIF.
    column = substring( val = val len = lv_pos ).
    event = substring( val = val off = lv_pos + 1 ).
  ENDMETHOD.


  METHOD get_search_fuzziness.

    DATA lv_best TYPE decfloat34.
    DATA lv_value TYPE decfloat34.

    DATA(lt_names) = get_search_fields( it_fields ).
    LOOP AT it_fields INTO DATA(ls_field) WHERE search_fuzziness IS NOT INITIAL.
      IF NOT line_exists( lt_names[ table_line = ls_field-name ] ).
        CONTINUE.
      ENDIF.
      TRY.
          lv_value = ls_field-search_fuzziness.
        CATCH cx_root.
          CONTINUE.
      ENDTRY.
      IF lv_value > lv_best.
        lv_best = lv_value.
        result = condense( ls_field-search_fuzziness ).
      ENDIF.
    ENDLOOP.

  ENDMETHOD.


  METHOD build_fuzzy_search.

    DATA lt_columns TYPE string_table.
    DATA lv_threshold TYPE decfloat34.

    DATA(lv_search) = condense( search ).
    IF lv_search IS INITIAL.
      RETURN.
    ENDIF.
    TRY.
        lv_threshold = threshold.
      CATCH cx_root.
        RETURN.
    ENDTRY.
    IF lv_threshold <= 0 OR lv_threshold > 1.
      RETURN.
    ENDIF.
    LOOP AT get_search_fields( it_fields ) INTO DATA(lv_name).
      APPEND |"{ lv_name }"| TO lt_columns.
    ENDLOOP.
    IF lt_columns IS INITIAL.
      RETURN.
    ENDIF.
    lv_search = replace( val = lv_search sub = `'` with = `''` occ = 0 ).
    result = |CONTAINS( ( { concat_lines_of( table = lt_columns sep = `, ` ) } ), '{ lv_search }', FUZZY( { lv_threshold } ) )|.

  ENDMETHOD.


  METHOD get_search_fields.
    DATA(lv_only_searchable) = xsdbool( line_exists( it_fields[ is_searchable = abap_true is_virtual = abap_false ] ) ).
    "a LOB string (STRG) has no UPPER and no LIKE in ABAP SQL
    LOOP AT it_fields INTO DATA(ls_field)
      WHERE ( type_kind = `CHAR` OR type_kind = `STRING` ) AND is_virtual = abap_false AND is_lob_string = abap_false.
      IF lv_only_searchable = abap_true AND ls_field-is_searchable = abap_false.
        CONTINUE.
      ENDIF.
      IF lv_only_searchable = abap_false AND ls_field-is_hidden = abap_true.
        CONTINUE.
      ENDIF.
      APPEND ls_field-name TO result.
    ENDLOOP.
  ENDMETHOD.

ENDCLASS.
