###############################################################################
# Locals
###############################################################################

locals {
 # Maps a data_sources[*].type enum value to the corresponding `parameters`
 # sub-object key. Used by a plan-time lifecycle precondition below so a
 # mismatched type/parameters pair (e.g. type = "S3" with parameters.athena
 # set) fails fast instead of surfacing only at apply, per the provider
 # gotcha documented in SCOPE.md.
 qs_data_source_type_param_key = {
 AMAZON_ELASTICSEARCH = "amazon_elasticsearch"
 ATHENA = "athena"
 AURORA = "aurora"
 AURORA_POSTGRESQL = "aurora_postgresql"
 AWS_IOT_ANALYTICS = "aws_iot_analytics"
 DATABRICKS = "databricks"
 JIRA = "jira"
 MARIADB = "maria_db"
 MYSQL = "mysql"
 ORACLE = "oracle"
 POSTGRESQL = "postgresql"
 PRESTO = "presto"
 RDS = "rds"
 REDSHIFT = "redshift"
 S3 = "s3"
 SERVICENOW = "service_now"
 SNOWFLAKE = "snowflake"
 SPARK = "spark"
 SQLSERVER = "sql_server"
 TERADATA = "teradata"
 TWITTER = "twitter"
 }
}

###############################################################################
# Namespaces
###############################################################################

resource "aws_quicksight_namespace" "this" {
 for_each = var.namespaces

 namespace = coalesce(each.value.namespace, each.key)
 identity_store = each.value.identity_store

 tags = merge(var.tags, each.value.tags)
}

###############################################################################
# Groups + Group Memberships
###############################################################################

resource "aws_quicksight_group" "this" {
 for_each = var.groups

 group_name = coalesce(each.value.group_name, each.key)
 description = each.value.description
 namespace = each.value.namespace
}

resource "aws_quicksight_group_membership" "this" {
 for_each = var.group_memberships

 group_name = each.value.group_name
 member_name = each.value.member_name
 namespace = each.value.namespace
}

###############################################################################
# Users
###############################################################################

resource "aws_quicksight_user" "this" {
 for_each = var.users

 email = each.value.email
 identity_type = each.value.identity_type
 user_role = each.value.user_role
 iam_arn = each.value.iam_arn
 namespace = each.value.namespace
 session_name = each.value.session_name
 user_name = each.value.user_name
}

###############################################################################
# IAM Policy Assignments
###############################################################################

resource "aws_quicksight_iam_policy_assignment" "this" {
 for_each = var.iam_policy_assignments

 assignment_name = coalesce(each.value.assignment_name, each.key)
 assignment_status = each.value.assignment_status
 policy_arn = each.value.policy_arn
 namespace = each.value.namespace

 dynamic "identities" {
 for_each = each.value.identities != null ? [each.value.identities]: []
 content {
 group = try(identities.value.group, null)
 user = try(identities.value.user, null)
 }
 }
}

###############################################################################
# Role Memberships / Custom Permissions (lighter treatment)
###############################################################################

resource "aws_quicksight_role_membership" "this" {
 for_each = var.role_memberships

 member_name = each.value.member_name
 role = each.value.role
 namespace = each.value.namespace
}

resource "aws_quicksight_custom_permissions" "this" {
 for_each = var.custom_permissions

 custom_permissions_name = coalesce(each.value.custom_permissions_name, each.key)

 capabilities {
 add_or_run_anomaly_detection_for_analyses = try(each.value.capabilities["add_or_run_anomaly_detection_for_analyses"], null)
 create_and_update_dashboard_email_reports = try(each.value.capabilities["create_and_update_dashboard_email_reports"], null)
 create_and_update_datasets = try(each.value.capabilities["create_and_update_datasets"], null)
 create_and_update_data_sources = try(each.value.capabilities["create_and_update_data_sources"], null)
 create_and_update_themes = try(each.value.capabilities["create_and_update_themes"], null)
 create_and_update_threshold_alerts = try(each.value.capabilities["create_and_update_threshold_alerts"], null)
 create_shared_folders = try(each.value.capabilities["create_shared_folders"], null)
 create_spice_dataset = try(each.value.capabilities["create_spice_dataset"], null)
 export_to_csv = try(each.value.capabilities["export_to_csv"], null)
 export_to_csv_in_scheduled_reports = try(each.value.capabilities["export_to_csv_in_scheduled_reports"], null)
 export_to_excel = try(each.value.capabilities["export_to_excel"], null)
 export_to_excel_in_scheduled_reports = try(each.value.capabilities["export_to_excel_in_scheduled_reports"], null)
 export_to_pdf = try(each.value.capabilities["export_to_pdf"], null)
 export_to_pdf_in_scheduled_reports = try(each.value.capabilities["export_to_pdf_in_scheduled_reports"], null)
 include_content_in_scheduled_reports_email = try(each.value.capabilities["include_content_in_scheduled_reports_email"], null)
 print_reports = try(each.value.capabilities["print_reports"], null)
 rename_shared_folders = try(each.value.capabilities["rename_shared_folders"], null)
 share_analyses = try(each.value.capabilities["share_analyses"], null)
 share_dashboards = try(each.value.capabilities["share_dashboards"], null)
 share_datasets = try(each.value.capabilities["share_datasets"], null)
 share_data_sources = try(each.value.capabilities["share_data_sources"], null)
 subscribe_dashboard_email_reports = try(each.value.capabilities["subscribe_dashboard_email_reports"], null)
 view_account_spice_capacity = try(each.value.capabilities["view_account_spice_capacity"], null)
 }

 tags = merge(var.tags, each.value.tags)
}

resource "aws_quicksight_role_custom_permission" "this" {
 for_each = var.role_custom_permissions

 custom_permissions_name = each.value.custom_permissions_name
 role = each.value.role
 namespace = each.value.namespace
}

resource "aws_quicksight_user_custom_permission" "this" {
 for_each = var.user_custom_permissions

 custom_permissions_name = each.value.custom_permissions_name
 user_name = each.value.user_name
 namespace = each.value.namespace
}

###############################################################################
# VPC Connections
###############################################################################

resource "aws_quicksight_vpc_connection" "this" {
 for_each = var.vpc_connections

 vpc_connection_id = each.key
 name = coalesce(each.value.name, each.key)
 role_arn = each.value.role_arn
 security_group_ids = each.value.security_group_ids
 subnet_ids = each.value.subnet_ids
 dns_resolvers = length(each.value.dns_resolvers) > 0 ? each.value.dns_resolvers: null

 dynamic "timeouts" {
 for_each = length(var.timeouts) > 0 ? [var.timeouts]: []
 content {
 create = try(timeouts.value.create, null)
 update = try(timeouts.value.update, null)
 delete = try(timeouts.value.delete, null)
 }
 }

 tags = merge(var.tags, each.value.tags)
}

###############################################################################
# Data Sources
###############################################################################

resource "aws_quicksight_data_source" "this" {
 for_each = var.data_sources

 data_source_id = each.key
 name = each.value.name
 type = each.value.type

 parameters {
 dynamic "amazon_elasticsearch" {
 for_each = each.value.parameters.amazon_elasticsearch != null ? [each.value.parameters.amazon_elasticsearch]: []
 content {
 domain = amazon_elasticsearch.value.domain
 }
 }
 dynamic "athena" {
 for_each = each.value.parameters.athena != null ? [each.value.parameters.athena]: []
 content {
 work_group = try(athena.value.work_group, null)
 role_arn = try(athena.value.role_arn, null)
 }
 }
 dynamic "aurora" {
 for_each = each.value.parameters.aurora != null ? [each.value.parameters.aurora]: []
 content {
 database = aurora.value.database
 host = aurora.value.host
 port = aurora.value.port
 }
 }
 dynamic "aurora_postgresql" {
 for_each = each.value.parameters.aurora_postgresql != null ? [each.value.parameters.aurora_postgresql]: []
 content {
 database = aurora_postgresql.value.database
 host = aurora_postgresql.value.host
 port = aurora_postgresql.value.port
 }
 }
 dynamic "aws_iot_analytics" {
 for_each = each.value.parameters.aws_iot_analytics != null ? [each.value.parameters.aws_iot_analytics]: []
 content {
 data_set_name = aws_iot_analytics.value.data_set_name
 }
 }
 dynamic "databricks" {
 for_each = each.value.parameters.databricks != null ? [each.value.parameters.databricks]: []
 content {
 host = databricks.value.host
 port = databricks.value.port
 sql_endpoint_path = databricks.value.sql_endpoint_path
 }
 }
 dynamic "jira" {
 for_each = each.value.parameters.jira != null ? [each.value.parameters.jira]: []
 content {
 site_base_url = jira.value.site_base_url
 }
 }
 dynamic "maria_db" {
 for_each = each.value.parameters.maria_db != null ? [each.value.parameters.maria_db]: []
 content {
 database = maria_db.value.database
 host = maria_db.value.host
 port = maria_db.value.port
 }
 }
 dynamic "mysql" {
 for_each = each.value.parameters.mysql != null ? [each.value.parameters.mysql]: []
 content {
 database = mysql.value.database
 host = mysql.value.host
 port = mysql.value.port
 }
 }
 dynamic "oracle" {
 for_each = each.value.parameters.oracle != null ? [each.value.parameters.oracle]: []
 content {
 database = oracle.value.database
 host = oracle.value.host
 port = oracle.value.port
 }
 }
 dynamic "postgresql" {
 for_each = each.value.parameters.postgresql != null ? [each.value.parameters.postgresql]: []
 content {
 database = postgresql.value.database
 host = postgresql.value.host
 port = postgresql.value.port
 }
 }
 dynamic "presto" {
 for_each = each.value.parameters.presto != null ? [each.value.parameters.presto]: []
 content {
 catalog = presto.value.catalog
 host = presto.value.host
 port = presto.value.port
 }
 }
 dynamic "rds" {
 for_each = each.value.parameters.rds != null ? [each.value.parameters.rds]: []
 content {
 database = rds.value.database
 instance_id = try(rds.value.instance_id, null)
 }
 }
 dynamic "redshift" {
 for_each = each.value.parameters.redshift != null ? [each.value.parameters.redshift]: []
 content {
 cluster_id = try(redshift.value.cluster_id, null)
 database = redshift.value.database
 host = try(redshift.value.host, null)
 port = try(redshift.value.port, null)
 }
 }
 dynamic "s3" {
 for_each = each.value.parameters.s3 != null ? [each.value.parameters.s3]: []
 content {
 role_arn = try(s3.value.role_arn, null)
 manifest_file_location {
 bucket = s3.value.manifest_file_location.bucket
 key = s3.value.manifest_file_location.key
 }
 }
 }
 dynamic "service_now" {
 for_each = each.value.parameters.service_now != null ? [each.value.parameters.service_now]: []
 content {
 site_base_url = service_now.value.site_base_url
 }
 }
 dynamic "snowflake" {
 for_each = each.value.parameters.snowflake != null ? [each.value.parameters.snowflake]: []
 content {
 database = snowflake.value.database
 host = snowflake.value.host
 warehouse = snowflake.value.warehouse
 }
 }
 dynamic "spark" {
 for_each = each.value.parameters.spark != null ? [each.value.parameters.spark]: []
 content {
 host = spark.value.host
 port = spark.value.port
 }
 }
 dynamic "sql_server" {
 for_each = each.value.parameters.sql_server != null ? [each.value.parameters.sql_server]: []
 content {
 database = sql_server.value.database
 host = sql_server.value.host
 port = sql_server.value.port
 }
 }
 dynamic "teradata" {
 for_each = each.value.parameters.teradata != null ? [each.value.parameters.teradata]: []
 content {
 database = teradata.value.database
 host = teradata.value.host
 port = teradata.value.port
 }
 }
 dynamic "twitter" {
 for_each = each.value.parameters.twitter != null ? [each.value.parameters.twitter]: []
 content {
 max_rows = twitter.value.max_rows
 query = twitter.value.query
 }
 }
 }

 dynamic "credentials" {
 for_each = each.value.credentials != null ? [each.value.credentials]: []
 content {
 copy_source_arn = try(credentials.value.copy_source_arn, null)
 secret_arn = try(credentials.value.secret_arn, null)

 dynamic "credential_pair" {
 for_each = try(credentials.value.credential_pair, null) != null ? [credentials.value.credential_pair]: []
 content {
 username = credential_pair.value.username
 password = credential_pair.value.password
 }
 }
 }
 }

 dynamic "permission" {
 for_each = each.value.permissions
 content {
 actions = permission.value.actions
 principal = permission.value.principal
 }
 }

 dynamic "ssl_properties" {
 for_each = each.value.ssl_properties != null ? [each.value.ssl_properties]: []
 content {
 disable_ssl = ssl_properties.value.disable_ssl
 }
 }

 dynamic "vpc_connection_properties" {
 for_each = each.value.vpc_connection_key != null ? [each.value.vpc_connection_key]: []
 content {
 vpc_connection_arn = aws_quicksight_vpc_connection.this[vpc_connection_properties.value].arn
 }
 }

 tags = merge(var.tags, each.value.tags)

 lifecycle {
 precondition {
 condition = lookup(local.qs_data_source_type_param_key, each.value.type, null) != null
 error_message = "data_sources[\"${each.key}\"].type is not a recognized/supported connector type."
 }
 }
}

###############################################################################
# Data Sets
###############################################################################

resource "aws_quicksight_data_set" "this" {
 for_each = var.data_sets

 data_set_id = each.key
 name = each.value.name
 import_mode = each.value.import_mode
 use_as = each.value.use_as

 dynamic "physical_table_map" {
 for_each = each.value.physical_table_map
 content {
 physical_table_map_id = physical_table_map.key

 dynamic "custom_sql" {
 for_each = physical_table_map.value.custom_sql != null ? [physical_table_map.value.custom_sql]: []
 content {
 data_source_arn = custom_sql.value.data_source_arn
 name = custom_sql.value.name
 sql_query = custom_sql.value.sql_query

 dynamic "columns" {
 for_each = try(custom_sql.value.columns, [])
 content {
 name = columns.value.name
 type = columns.value.type
 }
 }
 }
 }

 dynamic "relational_table" {
 for_each = physical_table_map.value.relational_table != null ? [physical_table_map.value.relational_table]: []
 content {
 data_source_arn = relational_table.value.data_source_arn
 name = relational_table.value.name
 catalog = try(relational_table.value.catalog, null)
 schema = try(relational_table.value.schema, null)

 dynamic "input_columns" {
 for_each = relational_table.value.input_columns
 content {
 name = input_columns.value.name
 type = input_columns.value.type
 }
 }
 }
 }

 dynamic "s3_source" {
 for_each = physical_table_map.value.s3_source != null ? [physical_table_map.value.s3_source]: []
 content {
 data_source_arn = s3_source.value.data_source_arn

 dynamic "input_columns" {
 for_each = s3_source.value.input_columns
 content {
 name = input_columns.value.name
 type = input_columns.value.type
 }
 }

 dynamic "upload_settings" {
 for_each = try(s3_source.value.upload_settings, null) != null ? [s3_source.value.upload_settings]: []
 content {
 contains_header = try(upload_settings.value.contains_header, null)
 delimiter = try(upload_settings.value.delimiter, null)
 format = try(upload_settings.value.format, null)
 start_from_row = try(upload_settings.value.start_from_row, null)
 text_qualifier = try(upload_settings.value.text_qualifier, null)
 }
 }
 }
 }
 }
 }

 dynamic "logical_table_map" {
 for_each = each.value.logical_table_map
 content {
 logical_table_map_id = logical_table_map.key
 alias = logical_table_map.value.alias

 dynamic "data_transforms" {
 for_each = try(logical_table_map.value.data_transforms, [])
 content {
 dynamic "cast_column_type_operation" {
 for_each = data_transforms.value.cast_column_type_operation != null ? [data_transforms.value.cast_column_type_operation]: []
 content {
 column_name = cast_column_type_operation.value.column_name
 new_column_type = cast_column_type_operation.value.new_column_type
 format = try(cast_column_type_operation.value.format, null)
 }
 }

 dynamic "create_columns_operation" {
 for_each = data_transforms.value.create_columns_operation != null ? [data_transforms.value.create_columns_operation]: []
 content {
 dynamic "columns" {
 for_each = create_columns_operation.value.columns
 content {
 column_id = columns.value.column_id
 column_name = columns.value.column_name
 expression = columns.value.expression
 }
 }
 }
 }

 dynamic "filter_operation" {
 for_each = data_transforms.value.filter_operation != null ? [data_transforms.value.filter_operation]: []
 content {
 condition_expression = filter_operation.value.condition_expression
 }
 }

 dynamic "project_operation" {
 for_each = data_transforms.value.project_operation != null ? [data_transforms.value.project_operation]: []
 content {
 projected_columns = project_operation.value.projected_columns
 }
 }

 dynamic "rename_column_operation" {
 for_each = data_transforms.value.rename_column_operation != null ? [data_transforms.value.rename_column_operation]: []
 content {
 column_name = rename_column_operation.value.column_name
 new_column_name = rename_column_operation.value.new_column_name
 }
 }

 dynamic "tag_column_operation" {
 for_each = data_transforms.value.tag_column_operation != null ? [data_transforms.value.tag_column_operation]: []
 content {
 column_name = tag_column_operation.value.column_name

 dynamic "tags" {
 for_each = tag_column_operation.value.tags
 content {
 column_geographic_role = try(tags.value.column_geographic_role, null)

 dynamic "column_description" {
 for_each = try(tags.value.column_description, null) != null ? [tags.value.column_description]: []
 content {
 text = try(column_description.value.text, null)
 }
 }
 }
 }
 }
 }

 dynamic "untag_column_operation" {
 for_each = data_transforms.value.untag_column_operation != null ? [data_transforms.value.untag_column_operation]: []
 content {
 column_name = untag_column_operation.value.column_name
 tag_names = untag_column_operation.value.tag_names
 }
 }
 }
 }

 dynamic "source" {
 for_each = logical_table_map.value.source != null ? [logical_table_map.value.source]: []
 content {
 data_set_arn = try(source.value.data_set_arn, null)
 physical_table_id = try(source.value.physical_table_id, null)

 dynamic "join_instruction" {
 for_each = try(source.value.join_instruction, null) != null ? [source.value.join_instruction]: []
 content {
 left_operand = join_instruction.value.left_operand
 right_operand = join_instruction.value.right_operand
 type = join_instruction.value.type
 on_clause = join_instruction.value.on_clause

 dynamic "left_join_key_properties" {
 for_each = try(join_instruction.value.left_join_key_properties, null) != null ? [join_instruction.value.left_join_key_properties]: []
 content {
 unique_key = try(left_join_key_properties.value.unique_key, null)
 }
 }

 dynamic "right_join_key_properties" {
 for_each = try(join_instruction.value.right_join_key_properties, null) != null ? [join_instruction.value.right_join_key_properties]: []
 content {
 unique_key = try(right_join_key_properties.value.unique_key, null)
 }
 }
 }
 }
 }
 }
 }
 }

 dynamic "column_groups" {
 for_each = each.value.column_groups
 content {
 dynamic "geo_spatial_column_group" {
 for_each = column_groups.value.geo_spatial_column_group != null ? [column_groups.value.geo_spatial_column_group]: []
 content {
 columns = geo_spatial_column_group.value.columns
 country_code = geo_spatial_column_group.value.country_code
 name = geo_spatial_column_group.value.name
 }
 }
 }
 }

 dynamic "column_level_permission_rules" {
 for_each = each.value.column_level_permission_rules
 content {
 column_names = try(column_level_permission_rules.value.column_names, null)
 principals = try(column_level_permission_rules.value.principals, null)
 }
 }

 dynamic "field_folders" {
 for_each = each.value.field_folders
 content {
 field_folders_id = field_folders.key
 columns = try(field_folders.value.columns, null)
 description = try(field_folders.value.description, null)
 }
 }

 dynamic "permissions" {
 for_each = each.value.permissions
 content {
 actions = permissions.value.actions
 principal = permissions.value.principal
 }
 }

 dynamic "row_level_permission_data_set" {
 for_each = each.value.row_level_permission_data_set != null ? [each.value.row_level_permission_data_set]: []
 content {
 arn = row_level_permission_data_set.value.arn
 permission_policy = row_level_permission_data_set.value.permission_policy
 format_version = try(row_level_permission_data_set.value.format_version, null)
 namespace = try(row_level_permission_data_set.value.namespace, null)
 status = try(row_level_permission_data_set.value.status, null)
 }
 }

 dynamic "row_level_permission_tag_configuration" {
 for_each = each.value.row_level_permission_tag_configuration != null ? [each.value.row_level_permission_tag_configuration]: []
 content {
 status = try(row_level_permission_tag_configuration.value.status, null)

 dynamic "tag_rules" {
 for_each = row_level_permission_tag_configuration.value.tag_rules
 content {
 column_name = tag_rules.value.column_name
 tag_key = tag_rules.value.tag_key
 match_all_value = try(tag_rules.value.match_all_value, null)
 tag_multi_value_delimiter = try(tag_rules.value.tag_multi_value_delimiter, null)
 }
 }
 }
 }

 dynamic "data_set_usage_configuration" {
 for_each = each.value.data_set_usage_configuration != null ? [each.value.data_set_usage_configuration]: []
 content {
 disable_use_as_direct_query_source = try(data_set_usage_configuration.value.disable_use_as_direct_query_source, null)
 disable_use_as_imported_source = try(data_set_usage_configuration.value.disable_use_as_imported_source, null)
 }
 }

 dynamic "refresh_properties" {
 for_each = each.value.refresh_properties != null ? [each.value.refresh_properties]: []
 content {
 refresh_configuration {
 incremental_refresh {
 lookback_window {
 column_name = refresh_properties.value.refresh_configuration.incremental_refresh.lookback_window.column_name
 size = refresh_properties.value.refresh_configuration.incremental_refresh.lookback_window.size
 size_unit = refresh_properties.value.refresh_configuration.incremental_refresh.lookback_window.size_unit
 }
 }
 }
 }
 }

 tags = merge(var.tags, each.value.tags)
}

###############################################################################
# Ingestions
###############################################################################

resource "aws_quicksight_ingestion" "this" {
 for_each = var.ingestions

 data_set_id = aws_quicksight_data_set.this[each.value.data_set_key].data_set_id
 ingestion_id = coalesce(each.value.ingestion_id, each.key)
 ingestion_type = each.value.ingestion_type
}

###############################################################################
# Refresh Schedules
###############################################################################

resource "aws_quicksight_refresh_schedule" "this" {
 for_each = var.refresh_schedules

 data_set_id = aws_quicksight_data_set.this[each.value.data_set_key].data_set_id
 schedule_id = coalesce(each.value.schedule_id, each.key)

 schedule {
 refresh_type = each.value.refresh_type
 start_after_date_time = each.value.start_after_date_time

 schedule_frequency {
 interval = each.value.schedule_frequency.interval
 time_of_the_day = try(each.value.schedule_frequency.time_of_the_day, null)
 timezone = try(each.value.schedule_frequency.timezone, null)

 dynamic "refresh_on_day" {
 for_each = try(each.value.schedule_frequency.refresh_on_day, null) != null ? [each.value.schedule_frequency.refresh_on_day]: []
 content {
 day_of_month = try(refresh_on_day.value.day_of_month, null)
 day_of_week = try(refresh_on_day.value.day_of_week, null)
 }
 }
 }
 }
}

###############################################################################
# Themes
###############################################################################

resource "aws_quicksight_theme" "this" {
 for_each = var.themes

 theme_id = each.key
 name = each.value.name
 base_theme_id = each.value.base_theme_id
 version_description = each.value.version_description

 configuration {
 dynamic "data_color_palette" {
 for_each = each.value.configuration.data_color_palette != null ? [each.value.configuration.data_color_palette]: []
 content {
 colors = try(data_color_palette.value.colors, null)
 empty_fill_color = try(data_color_palette.value.empty_fill_color, null)
 min_max_gradient = try(data_color_palette.value.min_max_gradient, null)
 }
 }

 dynamic "sheet" {
 for_each = each.value.configuration.sheet != null ? [each.value.configuration.sheet]: []
 content {
 dynamic "tile" {
 for_each = try(sheet.value.tile, null) != null ? [sheet.value.tile]: []
 content {
 dynamic "border" {
 for_each = try(tile.value.border, null) != null ? [tile.value.border]: []
 content {
 show = try(border.value.show, null)
 }
 }
 }
 }

 dynamic "tile_layout" {
 for_each = try(sheet.value.tile_layout, null) != null ? [sheet.value.tile_layout]: []
 content {
 dynamic "gutter" {
 for_each = try(tile_layout.value.gutter, null) != null ? [tile_layout.value.gutter]: []
 content {
 show = try(gutter.value.show, null)
 }
 }
 dynamic "margin" {
 for_each = try(tile_layout.value.margin, null) != null ? [tile_layout.value.margin]: []
 content {
 show = try(margin.value.show, null)
 }
 }
 }
 }
 }
 }

 dynamic "typography" {
 for_each = each.value.configuration.typography != null ? [each.value.configuration.typography]: []
 content {
 dynamic "font_families" {
 for_each = try(typography.value.font_families, [])
 content {
 font_family = try(font_families.value.font_family, null)
 }
 }
 }
 }

 dynamic "ui_color_palette" {
 for_each = each.value.configuration.ui_color_palette != null ? [each.value.configuration.ui_color_palette]: []
 content {
 accent = try(ui_color_palette.value.accent, null)
 accent_foreground = try(ui_color_palette.value.accent_foreground, null)
 danger = try(ui_color_palette.value.danger, null)
 danger_foreground = try(ui_color_palette.value.danger_foreground, null)
 dimension = try(ui_color_palette.value.dimension, null)
 dimension_foreground = try(ui_color_palette.value.dimension_foreground, null)
 measure = try(ui_color_palette.value.measure, null)
 measure_foreground = try(ui_color_palette.value.measure_foreground, null)
 primary_background = try(ui_color_palette.value.primary_background, null)
 primary_foreground = try(ui_color_palette.value.primary_foreground, null)
 secondary_background = try(ui_color_palette.value.secondary_background, null)
 secondary_foreground = try(ui_color_palette.value.secondary_foreground, null)
 success = try(ui_color_palette.value.success, null)
 success_foreground = try(ui_color_palette.value.success_foreground, null)
 warning = try(ui_color_palette.value.warning, null)
 warning_foreground = try(ui_color_palette.value.warning_foreground, null)
 }
 }
 }

 dynamic "permissions" {
 for_each = each.value.permissions
 content {
 actions = permissions.value.actions
 principal = permissions.value.principal
 }
 }

 dynamic "timeouts" {
 for_each = length(var.timeouts) > 0 ? [var.timeouts]: []
 content {
 create = try(timeouts.value.create, null)
 update = try(timeouts.value.update, null)
 delete = try(timeouts.value.delete, null)
 }
 }

 tags = merge(var.tags, each.value.tags)
}

###############################################################################
# Templates + Template Aliases
###############################################################################

resource "aws_quicksight_template" "this" {
 for_each = var.templates

 template_id = each.key
 name = each.value.name
 version_description = each.value.version_description

 source_entity {
 dynamic "source_analysis" {
 for_each = each.value.source_entity.source_analysis != null ? [each.value.source_entity.source_analysis]: []
 content {
 arn = source_analysis.value.arn

 dynamic "data_set_references" {
 for_each = source_analysis.value.data_set_references
 content {
 data_set_arn = data_set_references.value.data_set_arn
 data_set_placeholder = data_set_references.value.data_set_placeholder
 }
 }
 }
 }

 dynamic "source_template" {
 for_each = each.value.source_entity.source_template != null ? [each.value.source_entity.source_template]: []
 content {
 arn = source_template.value.arn
 }
 }
 }

 dynamic "permissions" {
 for_each = each.value.permissions
 content {
 actions = permissions.value.actions
 principal = permissions.value.principal
 }
 }

 tags = merge(var.tags, each.value.tags)
}

resource "aws_quicksight_template_alias" "this" {
 for_each = var.template_aliases

 template_id = aws_quicksight_template.this[each.value.template_key].id
 alias_name = coalesce(each.value.alias_name, each.key)
 template_version_number = each.value.template_version_number
}

###############################################################################
# Analyses
###############################################################################

resource "aws_quicksight_analysis" "this" {
 for_each = var.analyses

 analysis_id = each.key
 name = each.value.name
 recovery_window_in_days = each.value.recovery_window_in_days
 theme_arn = each.value.theme_arn

 source_entity {
 source_template {
 arn = each.value.source_entity.source_template.arn

 dynamic "data_set_references" {
 for_each = each.value.source_entity.source_template.data_set_references
 content {
 data_set_arn = data_set_references.value.data_set_arn
 data_set_placeholder = data_set_references.value.data_set_placeholder
 }
 }
 }
 }

 dynamic "permissions" {
 for_each = each.value.permissions
 content {
 actions = permissions.value.actions
 principal = permissions.value.principal
 }
 }

 tags = merge(var.tags, each.value.tags)
}

###############################################################################
# Dashboards
###############################################################################

resource "aws_quicksight_dashboard" "this" {
 for_each = var.dashboards

 dashboard_id = each.key
 name = each.value.name
 version_description = each.value.version_description
 theme_arn = each.value.theme_arn

 source_entity {
 source_template {
 arn = each.value.source_entity.source_template.arn

 dynamic "data_set_references" {
 for_each = each.value.source_entity.source_template.data_set_references
 content {
 data_set_arn = data_set_references.value.data_set_arn
 data_set_placeholder = data_set_references.value.data_set_placeholder
 }
 }
 }
 }

 dynamic "dashboard_publish_options" {
 for_each = each.value.dashboard_publish_options != null ? [each.value.dashboard_publish_options]: []
 content {
 dynamic "ad_hoc_filtering_option" {
 for_each = try(dashboard_publish_options.value.ad_hoc_filtering_option, null) != null ? [dashboard_publish_options.value.ad_hoc_filtering_option]: []
 content {
 availability_status = try(ad_hoc_filtering_option.value.availability_status, null)
 }
 }
 dynamic "data_point_drill_up_down_option" {
 for_each = try(dashboard_publish_options.value.data_point_drill_up_down_option, null) != null ? [dashboard_publish_options.value.data_point_drill_up_down_option]: []
 content {
 availability_status = try(data_point_drill_up_down_option.value.availability_status, null)
 }
 }
 dynamic "data_point_menu_label_option" {
 for_each = try(dashboard_publish_options.value.data_point_menu_label_option, null) != null ? [dashboard_publish_options.value.data_point_menu_label_option]: []
 content {
 availability_status = try(data_point_menu_label_option.value.availability_status, null)
 }
 }
 dynamic "data_point_tooltip_option" {
 for_each = try(dashboard_publish_options.value.data_point_tooltip_option, null) != null ? [dashboard_publish_options.value.data_point_tooltip_option]: []
 content {
 availability_status = try(data_point_tooltip_option.value.availability_status, null)
 }
 }
 dynamic "export_to_csv_option" {
 for_each = try(dashboard_publish_options.value.export_to_csv_option, null) != null ? [dashboard_publish_options.value.export_to_csv_option]: []
 content {
 availability_status = try(export_to_csv_option.value.availability_status, null)
 }
 }
 dynamic "export_with_hidden_fields_option" {
 for_each = try(dashboard_publish_options.value.export_with_hidden_fields_option, null) != null ? [dashboard_publish_options.value.export_with_hidden_fields_option]: []
 content {
 availability_status = try(export_with_hidden_fields_option.value.availability_status, null)
 }
 }
 dynamic "sheet_controls_option" {
 for_each = try(dashboard_publish_options.value.sheet_controls_option, null) != null ? [dashboard_publish_options.value.sheet_controls_option]: []
 content {
 visibility_state = try(sheet_controls_option.value.visibility_state, null)
 }
 }
 dynamic "sheet_layout_element_maximization_option" {
 for_each = try(dashboard_publish_options.value.sheet_layout_element_maximization_option, null) != null ? [dashboard_publish_options.value.sheet_layout_element_maximization_option]: []
 content {
 availability_status = try(sheet_layout_element_maximization_option.value.availability_status, null)
 }
 }
 dynamic "visual_axis_sort_option" {
 for_each = try(dashboard_publish_options.value.visual_axis_sort_option, null) != null ? [dashboard_publish_options.value.visual_axis_sort_option]: []
 content {
 availability_status = try(visual_axis_sort_option.value.availability_status, null)
 }
 }
 dynamic "visual_menu_option" {
 for_each = try(dashboard_publish_options.value.visual_menu_option, null) != null ? [dashboard_publish_options.value.visual_menu_option]: []
 content {
 availability_status = try(visual_menu_option.value.availability_status, null)
 }
 }
 }
 }

 dynamic "permissions" {
 for_each = each.value.permissions
 content {
 actions = permissions.value.actions
 principal = permissions.value.principal
 }
 }

 tags = merge(var.tags, each.value.tags)
}

###############################################################################
# Folders + Folder Memberships
###############################################################################

resource "aws_quicksight_folder" "this" {
 for_each = var.folders

 folder_id = each.key
 name = each.value.name
 folder_type = each.value.folder_type
 parent_folder_arn = each.value.parent_folder_key != null ? aws_quicksight_folder.this[each.value.parent_folder_key].arn: null

 dynamic "permissions" {
 for_each = each.value.permissions
 content {
 actions = permissions.value.actions
 principal = permissions.value.principal
 }
 }

 tags = merge(var.tags, each.value.tags)
}

resource "aws_quicksight_folder_membership" "this" {
 for_each = var.folder_memberships

 folder_id = aws_quicksight_folder.this[each.value.folder_key].folder_id
 member_type = each.value.member_type
 member_id = each.value.member_id
}

###############################################################################
# Account Subscription / Settings / IP Restriction / Key Registration
###############################################################################

resource "aws_quicksight_account_subscription" "this" {
 for_each = var.account_subscription != null ? { this = var.account_subscription }: {}

 account_name = each.value.account_name
 authentication_method = each.value.authentication_method
 edition = each.value.edition
 notification_email = each.value.notification_email

 active_directory_name = each.value.active_directory_name
 admin_group = length(each.value.admin_group) > 0 ? each.value.admin_group: null
 admin_pro_group = length(each.value.admin_pro_group) > 0 ? each.value.admin_pro_group: null
 author_group = length(each.value.author_group) > 0 ? each.value.author_group: null
 author_pro_group = length(each.value.author_pro_group) > 0 ? each.value.author_pro_group: null
 reader_group = length(each.value.reader_group) > 0 ? each.value.reader_group: null
 reader_pro_group = length(each.value.reader_pro_group) > 0 ? each.value.reader_pro_group: null
 contact_number = each.value.contact_number
 directory_id = each.value.directory_id
 email_address = each.value.email_address
 first_name = each.value.first_name
 iam_identity_center_instance_arn = each.value.iam_identity_center_instance_arn
 last_name = each.value.last_name
 realm = each.value.realm

 dynamic "timeouts" {
 for_each = length(var.timeouts) > 0 ? [var.timeouts]: []
 content {
 create = try(timeouts.value.create, null)
 delete = try(timeouts.value.delete, null)
 }
 }
}

resource "aws_quicksight_account_settings" "this" {
 for_each = var.account_settings != null ? { this = var.account_settings }: {}

 default_namespace = each.value.default_namespace
 termination_protection_enabled = each.value.termination_protection_enabled

 dynamic "timeouts" {
 for_each = length(var.timeouts) > 0 ? [var.timeouts]: []
 content {
 create = try(timeouts.value.create, null)
 update = try(timeouts.value.update, null)
 }
 }

 depends_on = [aws_quicksight_account_subscription.this]
}

resource "aws_quicksight_ip_restriction" "this" {
 for_each = var.ip_restriction != null ? { this = var.ip_restriction }: {}

 enabled = each.value.enabled
 ip_restriction_rule_map = length(each.value.ip_restriction_rule_map) > 0 ? each.value.ip_restriction_rule_map: null
 vpc_id_restriction_rule_map = length(each.value.vpc_id_restriction_rule_map) > 0 ? each.value.vpc_id_restriction_rule_map: null
 vpc_endpoint_id_restriction_rule_map = length(each.value.vpc_endpoint_id_restriction_rule_map) > 0 ? each.value.vpc_endpoint_id_restriction_rule_map: null
}

resource "aws_quicksight_key_registration" "this" {
 for_each = var.key_registration != null ? { this = var.key_registration }: {}

 dynamic "key_registration" {
 for_each = each.value.key_registration
 content {
 key_arn = key_registration.value.key_arn
 default_key = key_registration.value.default_key
 }
 }
}
