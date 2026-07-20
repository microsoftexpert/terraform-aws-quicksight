###############################################################################
# Module shape
#
# terraform-aws-quicksight is an AGGREGATION-flavored composite: QuickSight has no
# single dominant keystone resource the way aws_vpc.this or aws_db_instance.this
# anchor other composites. aws_quicksight_data_source is the closest thing to a
# keystone for typical usage (nearly every other resource ultimately traces back
# to a data source), but it is rendered as a role-named for_each collection like
# everything else in this module, per this module suite's aggregation pattern.
#
# 25 resource types are in scope (comfortably under the 35-resource-type
# ceiling). Nine are treated as PRIORITY (deeply-typed, schema-complete):
# data_sources, data_sets, analyses, dashboards, folders, folder_memberships,
# groups, group_memberships, users, vpc_connections, refresh_schedules.
# Eight account-singleton / permission-profile resources get LIGHTER-BUT-HONEST
# treatment (every required/important-optional field is still modeled and
# schema-accurate; only the deepest/most-esoteric optional edges are trimmed):
# account_subscription, account_settings, ip_restriction, key_registration,
# custom_permissions, role_custom_permissions, role_memberships,
# user_custom_permissions. This is documented transparently here and in
# SCOPE.md, per the authoring brief for this module.
#
# aws_quicksight_dashboard / aws_quicksight_analysis / aws_quicksight_template
# each support a raw inline `definition` block (sheets, visuals, calculated
# fields, filters — hundreds of further nested fields, effectively a second
# provider's worth of schema). This module deliberately supports ONLY the
# `source_entity` (template-promotion) authoring path — author visually in the
# QuickSight console or via `aws_quicksight_analysis`, save as a template, then
# promote the template to a dashboard. This is also AWS's own recommended
# production pattern and keeps the module tractable. Raw `definition` authoring
# is out of scope; see SCOPE.md.
###############################################################################

###############################################################################
# Namespaces (map(object) — aws_quicksight_namespace)
###############################################################################

variable "namespaces" {
 description = <<EOT
Map of QuickSight namespaces keyed by a stable name. Namespaces partition users/
groups (e.g. per business unit) within a single QuickSight account. The default
namespace ("default") always exists and does not need to be declared here.

 - namespace: (Optional) Name of the namespace. Defaults to the map key. FORCE-NEW.
 - identity_store: (Optional) User identity directory type. Only "QUICKSIGHT" is
 currently valid; defaults to "QUICKSIGHT".
 - tags: (Optional) Extra tags merged over module tags.
EOT
 type = map(object({
 namespace = optional(string)
 identity_store = optional(string, "QUICKSIGHT")
 tags = optional(map(string), {})
 }))
 default = {}

 validation {
 condition = alltrue([for k, n in var.namespaces: contains(["QUICKSIGHT"], n.identity_store)])
 error_message = "namespaces[*].identity_store must be QUICKSIGHT (the only currently valid value)."
 }
}

###############################################################################
# Groups + Group Memberships (map(object) — aws_quicksight_group / _group_membership)
###############################################################################

variable "groups" {
 description = <<EOT
Map of QuickSight groups keyed by a stable name. Groups are the primary unit for
granting dashboard/data-set permissions and row-level-security principals at
scale instead of per-user grants.

 - group_name: (Optional) Name of the group. Defaults to the map key. FORCE-NEW.
 - description: (Optional) Free-form description.
 - namespace: (Optional) QuickSight namespace. Defaults to "default".
EOT
 type = map(object({
 group_name = optional(string)
 description = optional(string)
 namespace = optional(string, "default")
 }))
 default = {}
}

variable "group_memberships" {
 description = <<EOT
Map of group memberships keyed by a stable name (e.g. "finance-analysts-jsmith").
Adds one QuickSight user to one QuickSight group. FORCE-NEW on every field —
membership changes replace the resource (AWS has no update API for this record).

 - group_name: (Required) Name of the group (from var.groups or pre-existing).
 - member_name: (Required) QuickSight user name to add to the group.
 - namespace: (Optional) Namespace both the group and user belong to. Defaults to "default".
EOT
 type = map(object({
 group_name = string
 member_name = string
 namespace = optional(string, "default")
 }))
 default = {}
}

###############################################################################
# Users (map(object) — aws_quicksight_user)
###############################################################################

variable "users" {
 description = <<EOT
Map of QuickSight users keyed by a stable name. Registers an IAM principal or a
QuickSight-native identity as a QuickSight user. This resource CANNOT be
imported (AWS API limitation) and has no update-in-place semantics for identity
fields — most fields are effectively FORCE-NEW in practice.

 - email: (Required) Email address of the user being registered.
 - identity_type: (Required) "IAM" | "QUICKSIGHT" | "IAM_IDENTITY_CENTER".
 - user_role: (Required) "READER" | "AUTHOR" | "ADMIN" | "READER_PRO" |
 "AUTHOR_PRO" | "ADMIN_PRO" | "RESTRICTED_AUTHOR" | "RESTRICTED_READER".
 - iam_arn: (Optional) IAM user/role ARN. Required when identity_type = "IAM".
 - namespace: (Optional) QuickSight namespace. Defaults to "default".
 - session_name: (Optional) IAM session name; only for users registered via an
 assumed IAM role used for embedding. Must be unique per role.
 - user_name: (Optional) QuickSight user name. Required when identity_type = "QUICKSIGHT".

regulated-industry note: prefer group-based row-level-security principals over
per-user RLS grants where the population of viewers is more than a handful of
named individuals — it is far easier to audit group membership changes than to
audit dozens of per-user grants scattered across data sets.
EOT
 type = map(object({
 email = string
 identity_type = string
 user_role = string
 iam_arn = optional(string)
 namespace = optional(string, "default")
 session_name = optional(string)
 user_name = optional(string)
 }))
 default = {}

 validation {
 condition = alltrue([
 for k, u in var.users:
 contains(["IAM", "QUICKSIGHT", "IAM_IDENTITY_CENTER"], u.identity_type)
 ])
 error_message = "users[*].identity_type must be one of: IAM, QUICKSIGHT, IAM_IDENTITY_CENTER."
 }

 validation {
 condition = alltrue([
 for k, u in var.users:
 contains(["READER", "AUTHOR", "ADMIN", "READER_PRO", "AUTHOR_PRO", "ADMIN_PRO", "RESTRICTED_AUTHOR", "RESTRICTED_READER"], u.user_role)
 ])
 error_message = "users[*].user_role must be one of: READER, AUTHOR, ADMIN, READER_PRO, AUTHOR_PRO, ADMIN_PRO, RESTRICTED_AUTHOR, RESTRICTED_READER."
 }

 validation {
 condition = alltrue([for k, u in var.users: u.identity_type != "IAM" || u.iam_arn != null])
 error_message = "users[*].iam_arn is required when identity_type = IAM."
 }

 validation {
 condition = alltrue([for k, u in var.users: u.identity_type != "QUICKSIGHT" || u.user_name != null])
 error_message = "users[*].user_name is required when identity_type = QUICKSIGHT."
 }
}

###############################################################################
# IAM Policy Assignments (map(object) — aws_quicksight_iam_policy_assignment)
###############################################################################

variable "iam_policy_assignments" {
 description = <<EOT
Map of IAM policy assignments keyed by a stable name — attaches an IAM policy
(from terraform-aws-iam-policy) to a set of QuickSight users/groups, gating which
QuickSight-native IAM actions those identities may perform.

 - assignment_name: (Optional) Name of the assignment. Defaults to the map key.
 - assignment_status: (Required) "ENABLED" | "DISABLED" | "DRAFT".
 - policy_arn: (Optional) ARN of the IAM policy to apply.
 - namespace: (Optional) Namespace containing the assignment. Defaults to "default".
 - identities: (Optional) { group = list(string), user = list(string) } —
 QuickSight group/user names to assign the policy to.
EOT
 type = map(object({
 assignment_name = optional(string)
 assignment_status = string
 policy_arn = optional(string)
 namespace = optional(string, "default")
 identities = optional(object({
 group = optional(list(string))
 user = optional(list(string))
 }))
 }))
 default = {}

 validation {
 condition = alltrue([
 for k, a in var.iam_policy_assignments:
 contains(["ENABLED", "DISABLED", "DRAFT"], a.assignment_status)
 ])
 error_message = "iam_policy_assignments[*].assignment_status must be one of: ENABLED, DISABLED, DRAFT."
 }
}

###############################################################################
# Role Memberships / Custom Permissions — LIGHTER TREATMENT
#
# These four resources gate identity-center-federated role membership and
# named "custom permissions" profiles that restrict specific UI capabilities
# (e.g. disable CSV export) below a user/role's base QuickSight role. Every
# required and materially important optional field is modeled; the module does
# not attempt to build a richer abstraction on top (e.g. no capability presets).
###############################################################################

variable "role_memberships" {
 description = <<EOT
Map of QuickSight role memberships keyed by a stable name. Adds a QuickSight
GROUP to an account role (ADMIN/AUTHOR/READER + _PRO variants). Only usable
when the account subscription's authentication_method is ACTIVE_DIRECTORY or
IAM_IDENTITY_CENTER — the role-membership API is disabled for QUICKSIGHT-native
identities (an AWS-side restriction, not a module limitation).

 - member_name: (Required) Name of the group to add to the role.
 - role: (Required) "ADMIN" | "AUTHOR" | "READER" | "ADMIN_PRO" | "AUTHOR_PRO" | "READER_PRO".
 - namespace: (Optional) Namespace. Defaults to "default".
EOT
 type = map(object({
 member_name = string
 role = string
 namespace = optional(string, "default")
 }))
 default = {}

 validation {
 condition = alltrue([
 for k, r in var.role_memberships:
 contains(["ADMIN", "AUTHOR", "READER", "ADMIN_PRO", "AUTHOR_PRO", "READER_PRO"], r.role)
 ])
 error_message = "role_memberships[*].role must be one of: ADMIN, AUTHOR, READER, ADMIN_PRO, AUTHOR_PRO, READER_PRO."
 }
}

variable "custom_permissions" {
 description = <<EOT
Map of QuickSight custom-permissions profiles keyed by a stable name. Each
capability accepts "DENY" (explicitly revoke that ability below the user's base
QuickSight role) or is omitted to leave the base-role default in place.

 - custom_permissions_name: (Optional) Profile name. Defaults to the map key. FORCE-NEW.
 - capabilities: (Required) Map of capability => "DENY". Recognized keys:
 add_or_run_anomaly_detection_for_analyses, create_and_update_dashboard_email_reports,
 create_and_update_datasets, create_and_update_data_sources,
 create_and_update_themes, create_and_update_threshold_alerts,
 create_shared_folders, create_spice_dataset, export_to_csv,
 export_to_csv_in_scheduled_reports, export_to_excel,
 export_to_excel_in_scheduled_reports, export_to_pdf,
 export_to_pdf_in_scheduled_reports, include_content_in_scheduled_reports_email,
 print_reports, rename_shared_folders, share_analyses, share_dashboards,
 share_datasets, share_data_sources, subscribe_dashboard_email_reports,
 view_account_spice_capacity.
 - tags: (Optional) Extra tags merged over module tags.
EOT
 type = map(object({
 custom_permissions_name = optional(string)
 capabilities = map(string)
 tags = optional(map(string), {})
 }))
 default = {}

 validation {
 condition = alltrue(flatten([
 for k, c in var.custom_permissions: [
 for cap_key, cap_val in c.capabilities: cap_val == "DENY"
 ]
 ]))
 error_message = "custom_permissions[*].capabilities values must be \"DENY\" (the only value QuickSight's CustomPermissions API accepts; omit a capability entirely to leave the base role's default in place)."
 }
}

variable "role_custom_permissions" {
 description = <<EOT
Map keyed by a stable name — attaches a custom-permissions profile (var.custom_permissions
key or a pre-existing profile name) to an entire account ROLE (all users/groups
holding that role in the namespace), rather than to one user.

 - custom_permissions_name: (Required) Name of the custom-permissions profile.
 - role: (Required) "ADMIN" | "AUTHOR" | "READER" | "ADMIN_PRO" | "AUTHOR_PRO" | "READER_PRO".
 - namespace: (Optional) Namespace containing the role. Defaults to "default".
EOT
 type = map(object({
 custom_permissions_name = string
 role = string
 namespace = optional(string, "default")
 }))
 default = {}

 validation {
 condition = alltrue([
 for k, r in var.role_custom_permissions:
 contains(["ADMIN", "AUTHOR", "READER", "ADMIN_PRO", "AUTHOR_PRO", "READER_PRO"], r.role)
 ])
 error_message = "role_custom_permissions[*].role must be one of: ADMIN, AUTHOR, READER, ADMIN_PRO, AUTHOR_PRO, READER_PRO."
 }
}

variable "user_custom_permissions" {
 description = <<EOT
Map keyed by a stable name — attaches a custom-permissions profile to a single
named user (overrides the role-level profile, if any, for that one user).

 - custom_permissions_name: (Required) Name of the custom-permissions profile.
 - user_name: (Required) QuickSight user name.
 - namespace: (Optional) Namespace the user belongs to. Defaults to "default".
EOT
 type = map(object({
 custom_permissions_name = string
 user_name = string
 namespace = optional(string, "default")
 }))
 default = {}
}

###############################################################################
# VPC Connections (map(object) — aws_quicksight_vpc_connection)
###############################################################################

variable "vpc_connections" {
 description = <<EOT
Map of QuickSight VPC connections keyed by a stable name. A VPC connection lets
QuickSight reach data sources on a private VPC (RDS/Redshift/on-prem via DX/VPN)
without traversing the public internet — the SECURE-BY-DEFAULT recommended path
for any data source carrying PII/member-financial data. Referenced by
var.data_sources[*].vpc_connection_key.

 - name: (Optional) Display name. Defaults to the map key.
 - vpc_id: (Required, informational) VPC ID this connection reaches into
 (consumed by the caller for planning; not a direct resource argument —
 subnet_ids/security_group_ids below carry the actual API arguments).
 - subnet_ids: (Required) Subnet IDs (>= 2 recommended for AZ redundancy) from terraform-aws-vpc.
 - security_group_ids: (Required) Security group IDs from terraform-aws-security-group. Must allow
 outbound to the target data source's port.
 - role_arn: (Required) IAM role ARN (from terraform-aws-iam-role) that QuickSight assumes to
 create/manage the ENIs for this connection. Trust policy must allow
 quicksight.amazonaws.com; permissions policy needs ec2:CreateNetworkInterface,
 ec2:ModifyNetworkInterfaceAttribute, ec2:DeleteNetworkInterface,
 ec2:DescribeSubnets, ec2:DescribeSecurityGroups.
 - dns_resolvers: (Optional) IP addresses of DNS resolver endpoints for private-hosted-zone
 resolution inside the VPC. Empty (default) uses the VPC's default resolver.
 - tags: (Optional) Extra tags merged over module tags.
EOT
 type = map(object({
 name = optional(string)
 vpc_id = string
 subnet_ids = list(string)
 security_group_ids = list(string)
 role_arn = string
 dns_resolvers = optional(list(string), [])
 tags = optional(map(string), {})
 }))
 default = {}

 validation {
 condition = alltrue([
 for k, v in var.vpc_connections:
 can(regex("^arn:aws[a-zA-Z-]*:iam::[0-9]{12}:role/.+", v.role_arn))
 ])
 error_message = "vpc_connections[*].role_arn must be a valid IAM role ARN."
 }
}

###############################################################################
# Data Sources (map(object) — aws_quicksight_data_source) — PRIORITY / near-keystone
###############################################################################

variable "data_sources" {
 description = <<EOT
Map of QuickSight data sources keyed by a stable name (the key IS data_source_id
and is FORCE-NEW). This is the resource everything else in this module ultimately
traces back to. Exactly one field under `parameters` must be set, and it MUST
match `type` (e.g. type = "S3" requires parameters.s3) — the raw AWS API accepts
a mismatched pair at plan time and fails only at apply; this module adds a
plan-time lifecycle precondition (see main.tf) to catch that earlier.

 - name: (Required) Display name, max 128 characters.
 - type: (Required) One of: AMAZON_ELASTICSEARCH, ATHENA, AURORA,
 AURORA_POSTGRESQL, AWS_IOT_ANALYTICS, DATABRICKS, JIRA, MARIADB,
 MYSQL, ORACLE, POSTGRESQL, PRESTO, RDS, REDSHIFT, S3, SERVICENOW,
 SNOWFLAKE, SPARK, SQLSERVER, TERADATA, TWITTER.
 - parameters: (Required) Exactly one connection-parameter sub-object set (see below).
 - credentials: (Optional) { copy_source_arn | credential_pair { username, password } |
 secret_arn } — exactly one, if set. SECURE POSTURE: prefer secret_arn
 (Secrets Manager, wire from terraform-aws-secrets-manager) over
 credential_pair — a credential_pair password is plaintext in this
 module's variables and in Terraform state.
 - permissions: (Optional) List of { actions, principal } resource-permission grants
 (max 64). Principal is a QuickSight user/group ARN.
 - ssl_properties: (Optional) { disable_ssl = false (default) }. Leave SSL enabled
 unless the source genuinely cannot terminate TLS.
 - vpc_connection_key: (Optional) Key into var.vpc_connections — routes this data source
 through a private VPC connection instead of the public internet.
 SECURE-BY-DEFAULT recommendation for any source carrying PII.
 - tags: (Optional) Extra tags merged over module tags.

parameters sub-objects (exactly one must be non-null):
 amazon_elasticsearch { domain }
 athena { work_group?, role_arn? }
 aurora { database, host, port }
 aurora_postgresql { database, host, port }
 aws_iot_analytics { data_set_name }
 databricks { host, port, sql_endpoint_path }
 jira { site_base_url }
 maria_db { database, host, port }
 mysql { database, host, port }
 oracle { database, host, port }
 postgresql { database, host, port }
 presto { catalog, host, port }
 rds { database, instance_id? }
 redshift { cluster_id?, database, host?, port? } # cluster_id OR host+port
 s3 { manifest_file_location { bucket, key }, role_arn? }
 service_now { site_base_url }
 snowflake { database, host, warehouse }
 spark { host, port }
 sql_server { database, host, port }
 teradata { database, host, port }
 twitter { max_rows, query }
EOT
 type = map(object({
 name = string
 type = string

 parameters = object({
 amazon_elasticsearch = optional(object({
 domain = string
 }))
 athena = optional(object({
 work_group = optional(string)
 role_arn = optional(string)
 }))
 aurora = optional(object({
 database = string
 host = string
 port = number
 }))
 aurora_postgresql = optional(object({
 database = string
 host = string
 port = number
 }))
 aws_iot_analytics = optional(object({
 data_set_name = string
 }))
 databricks = optional(object({
 host = string
 port = number
 sql_endpoint_path = string
 }))
 jira = optional(object({
 site_base_url = string
 }))
 maria_db = optional(object({
 database = string
 host = string
 port = number
 }))
 mysql = optional(object({
 database = string
 host = string
 port = number
 }))
 oracle = optional(object({
 database = string
 host = string
 port = number
 }))
 postgresql = optional(object({
 database = string
 host = string
 port = number
 }))
 presto = optional(object({
 catalog = string
 host = string
 port = number
 }))
 rds = optional(object({
 database = string
 instance_id = optional(string)
 }))
 redshift = optional(object({
 cluster_id = optional(string)
 database = string
 host = optional(string)
 port = optional(number)
 }))
 s3 = optional(object({
 manifest_file_location = object({
 bucket = string
 key = string
 })
 role_arn = optional(string)
 }))
 service_now = optional(object({
 site_base_url = string
 }))
 snowflake = optional(object({
 database = string
 host = string
 warehouse = string
 }))
 spark = optional(object({
 host = string
 port = number
 }))
 sql_server = optional(object({
 database = string
 host = string
 port = number
 }))
 teradata = optional(object({
 database = string
 host = string
 port = number
 }))
 twitter = optional(object({
 max_rows = number
 query = string
 }))
 })

 credentials = optional(object({
 copy_source_arn = optional(string)
 credential_pair = optional(object({
 username = string
 password = string # PLAINTEXT — prefer secret_arn instead; see description.
 }))
 secret_arn = optional(string)
 }), null)

 permissions = optional(list(object({
 actions = list(string)
 principal = string
 })), [])

 ssl_properties = optional(object({
 disable_ssl = optional(bool, false)
 }), null)

 vpc_connection_key = optional(string)

 tags = optional(map(string), {})
 }))
 default = {}

 validation {
 condition = alltrue([
 for k, ds in var.data_sources:
 contains([
 "AMAZON_ELASTICSEARCH", "ATHENA", "AURORA", "AURORA_POSTGRESQL", "AWS_IOT_ANALYTICS",
 "DATABRICKS", "JIRA", "MARIADB", "MYSQL", "ORACLE", "POSTGRESQL", "PRESTO", "RDS",
 "REDSHIFT", "S3", "SERVICENOW", "SNOWFLAKE", "SPARK", "SQLSERVER", "TERADATA", "TWITTER"
 ], ds.type)
 ])
 error_message = "data_sources[*].type must be one of the 21 supported connectors (see description)."
 }

 validation {
 condition = alltrue([
 for k, ds in var.data_sources:
 length(compact([
 ds.parameters.amazon_elasticsearch != null ? "x": "",
 ds.parameters.athena != null ? "x": "",
 ds.parameters.aurora != null ? "x": "",
 ds.parameters.aurora_postgresql != null ? "x": "",
 ds.parameters.aws_iot_analytics != null ? "x": "",
 ds.parameters.databricks != null ? "x": "",
 ds.parameters.jira != null ? "x": "",
 ds.parameters.maria_db != null ? "x": "",
 ds.parameters.mysql != null ? "x": "",
 ds.parameters.oracle != null ? "x": "",
 ds.parameters.postgresql != null ? "x": "",
 ds.parameters.presto != null ? "x": "",
 ds.parameters.rds != null ? "x": "",
 ds.parameters.redshift != null ? "x": "",
 ds.parameters.s3 != null ? "x": "",
 ds.parameters.service_now != null ? "x": "",
 ds.parameters.snowflake != null ? "x": "",
 ds.parameters.spark != null ? "x": "",
 ds.parameters.sql_server != null ? "x": "",
 ds.parameters.teradata != null ? "x": "",
 ds.parameters.twitter != null ? "x": "",
 ])) == 1
 ])
 error_message = "Each data_sources[*].parameters must set exactly one connector sub-object (e.g. s3, athena, redshift)."
 }

 validation {
 condition = alltrue([
 for k, ds in var.data_sources:
 ds.credentials == null || length(compact([
 try(ds.credentials.copy_source_arn, null) != null ? "x": "",
 try(ds.credentials.credential_pair, null) != null ? "x": "",
 try(ds.credentials.secret_arn, null) != null ? "x": "",
 ])) == 1
 ])
 error_message = "Each data_sources[*].credentials, if set, must define exactly one of copy_source_arn, credential_pair, or secret_arn (mutually exclusive per the AWS API)."
 }
}

###############################################################################
# Data Sets (map(object) — aws_quicksight_data_set) — PRIORITY
###############################################################################

variable "data_sets" {
 description = <<EOT
Map of QuickSight data sets keyed by a stable name (the key IS data_set_id and is
FORCE-NEW). A data set declares physical tables (from a data source), optional
logical-table transforms, and — the primary security mechanism for restricting
who sees which rows/columns of financial/member data — row-level and
column-level permissions.

 - name: (Required) Display name.
 - import_mode: (Required) "SPICE" (in-memory cache — faster dashboards,
 extra storage cost/staleness) or "DIRECT_QUERY" (default;
 always-fresh, source bears query load).
 - use_as: (Optional, FORCE-NEW) Only valid value "RLS_RULES" — marks
 this data set as a row-level-security rules table for another
 data set's row_level_permission_data_set.
 - physical_table_map: (Required, >=1) Map of physical tables. Exactly one of
 custom_sql / relational_table / s3_source per entry.
 - logical_table_map: (Optional, max 1) Combination/transform layer over the
 physical tables.
 - column_groups: (Optional) Geospatial column-hierarchy groupings.
 - column_level_permission_rules: (Optional) [{ column_names, principals }] — restrict which
 QuickSight users/groups can see which columns. RECOMMENDED
 for any data set with member-identifiable financial columns.
 - field_folders: (Optional) Map of UI field-organization folders.
 - permissions: (Optional) List of { actions, principal } grants (max 64).
 - row_level_permission_data_set: (Optional) { arn, permission_policy = "GRANT_ACCESS" |
 "DENY_ACCESS", format_version?, namespace?, status? } — the
 PRIMARY mechanism for restricting which rows of financial/
 member data a given user or group may see. RECOMMENDED for
 every data set carrying PII/member-identifiable rows.
 - row_level_permission_tag_configuration: (Optional) Tag-based RLS (anonymous embedding only).
 - data_set_usage_configuration: (Optional) { disable_use_as_direct_query_source?,
 disable_use_as_imported_source? } — controls whether child
 data sets may build on this one.
 - refresh_properties: (Optional) SPICE-only incremental-refresh lookback window.
 - tags: (Optional) Extra tags merged over module tags.
EOT
 type = map(object({
 name = string
 import_mode = optional(string, "DIRECT_QUERY")
 use_as = optional(string)

 physical_table_map = map(object({
 custom_sql = optional(object({
 data_source_arn = string
 name = string
 sql_query = string
 columns = optional(list(object({
 name = string
 type = string
 })), [])
 }))
 relational_table = optional(object({
 data_source_arn = string
 name = string
 catalog = optional(string)
 schema = optional(string)
 input_columns = list(object({
 name = string
 type = string
 }))
 }))
 s3_source = optional(object({
 data_source_arn = string
 input_columns = list(object({
 name = string
 type = string
 }))
 upload_settings = optional(object({
 contains_header = optional(bool)
 delimiter = optional(string)
 format = optional(string)
 start_from_row = optional(number)
 text_qualifier = optional(string)
 }))
 }))
 }))

 logical_table_map = optional(map(object({
 alias = string
 data_transforms = optional(list(object({
 cast_column_type_operation = optional(object({
 column_name = string
 new_column_type = string
 format = optional(string)
 }))
 create_columns_operation = optional(object({
 columns = list(object({
 column_id = string
 column_name = string
 expression = string
 }))
 }))
 filter_operation = optional(object({
 condition_expression = string
 }))
 project_operation = optional(object({
 projected_columns = list(string)
 }))
 rename_column_operation = optional(object({
 column_name = string
 new_column_name = string
 }))
 tag_column_operation = optional(object({
 column_name = string
 tags = list(object({
 column_description = optional(object({
 text = optional(string)
 }))
 column_geographic_role = optional(string)
 }))
 }))
 untag_column_operation = optional(object({
 column_name = string
 tag_names = list(string)
 }))
 })), [])
 source = optional(object({
 data_set_arn = optional(string)
 join_instruction = optional(object({
 left_operand = string
 right_operand = string
 type = string
 on_clause = string
 left_join_key_properties = optional(object({
 unique_key = optional(bool)
 }))
 right_join_key_properties = optional(object({
 unique_key = optional(bool)
 }))
 }))
 physical_table_id = optional(string)
 }))
 })), {})

 column_groups = optional(list(object({
 geo_spatial_column_group = optional(object({
 columns = list(string)
 country_code = string
 name = string
 }))
 })), [])

 column_level_permission_rules = optional(list(object({
 column_names = optional(list(string))
 principals = optional(list(string))
 })), [])

 field_folders = optional(map(object({
 columns = optional(list(string))
 description = optional(string)
 })), {})

 permissions = optional(list(object({
 actions = list(string)
 principal = string
 })), [])

 row_level_permission_data_set = optional(object({
 arn = string
 permission_policy = string
 format_version = optional(string)
 namespace = optional(string)
 status = optional(string)
 }), null)

 row_level_permission_tag_configuration = optional(object({
 status = optional(string)
 tag_rules = list(object({
 column_name = string
 tag_key = string
 match_all_value = optional(string)
 tag_multi_value_delimiter = optional(string)
 }))
 }), null)

 data_set_usage_configuration = optional(object({
 disable_use_as_direct_query_source = optional(bool, false)
 disable_use_as_imported_source = optional(bool, false)
 }), null)

 refresh_properties = optional(object({
 refresh_configuration = object({
 incremental_refresh = object({
 lookback_window = object({
 column_name = string
 size = number
 size_unit = string
 })
 })
 })
 }), null)

 tags = optional(map(string), {})
 }))
 default = {}

 validation {
 condition = alltrue([for k, d in var.data_sets: contains(["SPICE", "DIRECT_QUERY"], d.import_mode)])
 error_message = "data_sets[*].import_mode must be SPICE or DIRECT_QUERY."
 }

 validation {
 condition = alltrue([for k, d in var.data_sets: d.use_as == null || d.use_as == "RLS_RULES"])
 error_message = "data_sets[*].use_as, if set, must be RLS_RULES (the only valid value)."
 }

 validation {
 condition = alltrue([for k, d in var.data_sets: length(d.physical_table_map) > 0])
 error_message = "Each data_sets[*].physical_table_map must define at least one physical table."
 }

 validation {
 condition = alltrue(flatten([
 for k, d in var.data_sets: [
 for tk, t in d.physical_table_map:
 length(compact([
 t.custom_sql != null ? "x": "",
 t.relational_table != null ? "x": "",
 t.s3_source != null ? "x": "",
 ])) == 1
 ]
 ]))
 error_message = "Each physical_table_map entry must set exactly one of custom_sql, relational_table, or s3_source."
 }

 validation {
 condition = alltrue([
 for k, d in var.data_sets:
 d.row_level_permission_data_set == null || contains(["GRANT_ACCESS", "DENY_ACCESS"], d.row_level_permission_data_set.permission_policy)
 ])
 error_message = "data_sets[*].row_level_permission_data_set.permission_policy must be GRANT_ACCESS or DENY_ACCESS."
 }

 validation {
 condition = alltrue([
 for k, d in var.data_sets:
 d.refresh_properties == null || d.import_mode == "SPICE"
 ])
 error_message = "data_sets[*].refresh_properties is only valid when import_mode = SPICE."
 }
}

###############################################################################
# Ingestions (map(object) — aws_quicksight_ingestion)
###############################################################################

variable "ingestions" {
 description = <<EOT
Map of one-shot SPICE ingestion (refresh) triggers keyed by a stable name.
Triggers an immediate refresh of a SPICE data set; use var.refresh_schedules for
recurring refreshes instead. Deleting this resource does NOT cancel an
in-progress ingestion — it only removes the record from state.

 - data_set_key: (Required) Key into var.data_sets to ingest.
 - ingestion_id: (Optional) Ingestion identifier. Defaults to the map key. FORCE-NEW.
 - ingestion_type: (Optional) "FULL_REFRESH" (default) or "INCREMENTAL_REFRESH".
EOT
 type = map(object({
 data_set_key = string
 ingestion_id = optional(string)
 ingestion_type = optional(string, "FULL_REFRESH")
 }))
 default = {}

 validation {
 condition = alltrue([for k, i in var.ingestions: contains(["FULL_REFRESH", "INCREMENTAL_REFRESH"], i.ingestion_type)])
 error_message = "ingestions[*].ingestion_type must be FULL_REFRESH or INCREMENTAL_REFRESH."
 }
}

###############################################################################
# Refresh Schedules (map(object) — aws_quicksight_refresh_schedule) — PRIORITY
###############################################################################

variable "refresh_schedules" {
 description = <<EOT
Map of recurring SPICE refresh schedules keyed by a stable name.

 - data_set_key: (Required) Key into var.data_sets to refresh. FORCE-NEW.
 - schedule_id: (Optional) Schedule identifier. Defaults to the map key. FORCE-NEW.
 - refresh_type: (Required) "FULL_REFRESH" or "INCREMENTAL_REFRESH".
 - start_after_date_time: (Optional) "YYYY-MM-DDTHH:MM:SS" — earliest the schedule may start.
 - schedule_frequency: (Required) { interval = "MINUTE15"|"MINUTE30"|"HOURLY"|"DAILY"|
 "WEEKLY"|"MONTHLY", time_of_the_day?, timezone?,
 refresh_on_day? = { day_of_month? | day_of_week? } }. NOTE: modeled
 as required by this module (rather than the provider's nominal
 "Optional") — every AWS-documented example always sets it, and
 omitting it trips a known aws_quicksight_refresh_schedule
 plugin-framework null-handling bug at `terraform validate` time.
 See SCOPE.md provider gotchas.
EOT
 type = map(object({
 data_set_key = string
 schedule_id = optional(string)
 refresh_type = string
 start_after_date_time = optional(string)
 schedule_frequency = object({
 interval = string
 time_of_the_day = optional(string)
 timezone = optional(string)
 refresh_on_day = optional(object({
 day_of_month = optional(string)
 day_of_week = optional(string)
 }))
 })
 }))
 default = {}

 validation {
 condition = alltrue([for k, r in var.refresh_schedules: contains(["FULL_REFRESH", "INCREMENTAL_REFRESH"], r.refresh_type)])
 error_message = "refresh_schedules[*].refresh_type must be FULL_REFRESH or INCREMENTAL_REFRESH."
 }

 validation {
 condition = alltrue([
 for k, r in var.refresh_schedules:
 contains(["MINUTE15", "MINUTE30", "HOURLY", "DAILY", "WEEKLY", "MONTHLY"], r.schedule_frequency.interval)
 ])
 error_message = "refresh_schedules[*].schedule_frequency.interval must be one of: MINUTE15, MINUTE30, HOURLY, DAILY, WEEKLY, MONTHLY."
 }
}

###############################################################################
# Themes (map(object) — aws_quicksight_theme)
###############################################################################

variable "themes" {
 description = <<EOT
Map of QuickSight themes keyed by a stable name (the key IS theme_id and is
FORCE-NEW). A theme controls dashboard/analysis visual styling (colors, fonts,
tile layout) and is referenced by var.analyses[*].theme_arn / var.dashboards[*].theme_arn.

 - name: (Required) Display name.
 - base_theme_id: (Required) Starting theme this custom theme inherits from
 (e.g. "MIDNIGHT", "CLASSIC", "SEASIDE", "RAINIER").
 - configuration: (Required) { data_color_palette?, sheet?, typography?, ui_color_palette? }.
 - version_description: (Optional) Description of the current theme version.
 - permissions: (Optional) List of { actions, principal } grants (max 64).
 - tags: (Optional) Extra tags merged over module tags.
EOT
 type = map(object({
 name = string
 base_theme_id = string
 version_description = optional(string)

 configuration = object({
 data_color_palette = optional(object({
 colors = optional(list(string))
 empty_fill_color = optional(string)
 min_max_gradient = optional(list(string))
 }))
 sheet = optional(object({
 tile = optional(object({
 border = optional(object({
 show = optional(bool)
 }))
 }))
 tile_layout = optional(object({
 gutter = optional(object({
 show = optional(bool)
 }))
 margin = optional(object({
 show = optional(bool)
 }))
 }))
 }))
 typography = optional(object({
 font_families = optional(list(object({
 font_family = optional(string)
 })))
 }))
 ui_color_palette = optional(object({
 accent = optional(string)
 accent_foreground = optional(string)
 danger = optional(string)
 danger_foreground = optional(string)
 dimension = optional(string)
 dimension_foreground = optional(string)
 measure = optional(string)
 measure_foreground = optional(string)
 primary_background = optional(string)
 primary_foreground = optional(string)
 secondary_background = optional(string)
 secondary_foreground = optional(string)
 success = optional(string)
 success_foreground = optional(string)
 warning = optional(string)
 warning_foreground = optional(string)
 }))
 })

 permissions = optional(list(object({
 actions = list(string)
 principal = string
 })), [])

 tags = optional(map(string), {})
 }))
 default = {}
}

###############################################################################
# Templates + Template Aliases (map(object) — aws_quicksight_template / _template_alias)
###############################################################################

variable "templates" {
 description = <<EOT
Map of QuickSight templates keyed by a stable name (the key IS template_id and is
FORCE-NEW). A template is a portable, parameterized snapshot of an analysis used
to promote content to dashboards or to another QuickSight account. This module
supports only the source_entity (source_analysis / source_template) authoring
path — see the module-level note at the top of this file re: raw `definition`
being out of scope.

 - name: (Required) Display name.
 - version_description: (Required) Description of the current template version.
 - source_entity: (Required) Exactly one of:
 source_analysis { arn, data_set_references = [{ data_set_arn, data_set_placeholder }] }
 source_template { arn }
 - permissions: (Optional) List of { actions, principal } grants (max 64).
 - tags: (Optional) Extra tags merged over module tags.
EOT
 type = map(object({
 name = string
 version_description = string

 source_entity = object({
 source_analysis = optional(object({
 arn = string
 data_set_references = list(object({
 data_set_arn = string
 data_set_placeholder = string
 }))
 }))
 source_template = optional(object({
 arn = string
 }))
 })

 permissions = optional(list(object({
 actions = list(string)
 principal = string
 })), [])

 tags = optional(map(string), {})
 }))
 default = {}

 validation {
 condition = alltrue([
 for k, t in var.templates:
 length(compact([
 t.source_entity.source_analysis != null ? "x": "",
 t.source_entity.source_template != null ? "x": "",
 ])) == 1
 ])
 error_message = "Each templates[*].source_entity must set exactly one of source_analysis or source_template."
 }
}

variable "template_aliases" {
 description = <<EOT
Map of named, pinned pointers to a specific template version, keyed by a stable
name — lets downstream dashboards reference "PROD" while the template continues
to version forward.

 - template_key: (Required) Key into var.templates. FORCE-NEW.
 - alias_name: (Optional) Alias display name. Defaults to the map key. FORCE-NEW.
 - template_version_number: (Required) Version number of the template to pin to.
EOT
 type = map(object({
 template_key = string
 alias_name = optional(string)
 template_version_number = number
 }))
 default = {}
}

###############################################################################
# Analyses (map(object) — aws_quicksight_analysis) — PRIORITY
###############################################################################

variable "analyses" {
 description = <<EOT
Map of QuickSight analyses keyed by a stable name (the key IS analysis_id and is
FORCE-NEW). An analysis is the interactive authoring surface analysts iterate on
before promoting to a template/dashboard. Only the source_entity (source_template)
authoring path is supported — see the module-level note re: raw `definition`.

 - name: (Required) Display name.
 - source_entity: (Required) { source_template { arn, data_set_references =
 [{ data_set_arn, data_set_placeholder }] } }.
 - recovery_window_in_days: (Optional) 0-30 days QuickSight waits before permanently
 deleting the analysis. 0 forces immediate, unrecoverable
 deletion. Defaults to 30 (secure/recoverable baseline).
 - theme_arn: (Optional) ARN of a theme (var.themes key's arn output, or
 external) in the same account.
 - permissions: (Optional) List of { actions, principal } grants (max 64).
 - tags: (Optional) Extra tags merged over module tags.
EOT
 type = map(object({
 name = string

 source_entity = object({
 source_template = object({
 arn = string
 data_set_references = list(object({
 data_set_arn = string
 data_set_placeholder = string
 }))
 })
 })

 recovery_window_in_days = optional(number, 30)
 theme_arn = optional(string)

 permissions = optional(list(object({
 actions = list(string)
 principal = string
 })), [])

 tags = optional(map(string), {})
 }))
 default = {}

 validation {
 condition = alltrue([for k, a in var.analyses: a.recovery_window_in_days >= 0 && a.recovery_window_in_days <= 30])
 error_message = "analyses[*].recovery_window_in_days must be between 0 and 30."
 }
}

###############################################################################
# Dashboards (map(object) — aws_quicksight_dashboard) — PRIORITY
###############################################################################

variable "dashboards" {
 description = <<EOT
Map of QuickSight dashboards keyed by a stable name (the key IS dashboard_id and
is FORCE-NEW). The read-only, shareable publication surface for end users —
this is what most member-facing / executive viewers interact with. Only the
source_entity (source_template) authoring path is supported — see the
module-level note re: raw `definition`.

 - name: (Required) Display name.
 - version_description: (Required) Description of the current dashboard version.
 - source_entity: (Required) { source_template { arn, data_set_references =
 [{ data_set_arn, data_set_placeholder }] } }.
 - theme_arn: (Optional) ARN of a theme in the same account.
 - dashboard_publish_options: (Optional) Availability toggles for ad-hoc filtering, CSV/
 Excel/PDF export, sheet controls, etc. — see per-field
 description below. All default to AWS's own defaults (mostly
 ENABLED) unless explicitly set to "DISABLED".
 - permissions: (Optional) List of { actions, principal } grants (max 64).
 - tags: (Optional) Extra tags merged over module tags.
EOT
 type = map(object({
 name = string
 version_description = string

 source_entity = object({
 source_template = object({
 arn = string
 data_set_references = list(object({
 data_set_arn = string
 data_set_placeholder = string
 }))
 })
 })

 theme_arn = optional(string)

 dashboard_publish_options = optional(object({
 ad_hoc_filtering_option = optional(object({ availability_status = optional(string) }))
 data_point_drill_up_down_option = optional(object({ availability_status = optional(string) }))
 data_point_menu_label_option = optional(object({ availability_status = optional(string) }))
 data_point_tooltip_option = optional(object({ availability_status = optional(string) }))
 export_to_csv_option = optional(object({ availability_status = optional(string) }))
 export_with_hidden_fields_option = optional(object({ availability_status = optional(string) }))
 sheet_controls_option = optional(object({ visibility_state = optional(string) }))
 sheet_layout_element_maximization_option = optional(object({ availability_status = optional(string) }))
 visual_axis_sort_option = optional(object({ availability_status = optional(string) }))
 visual_menu_option = optional(object({ availability_status = optional(string) }))
 }), null)

 permissions = optional(list(object({
 actions = list(string)
 principal = string
 })), [])

 tags = optional(map(string), {})
 }))
 default = {}
}

###############################################################################
# Folders + Folder Memberships (map(object) — aws_quicksight_folder / _folder_membership) — PRIORITY
###############################################################################

variable "folders" {
 description = <<EOT
Map of QuickSight folders keyed by a stable name (the key IS folder_id and is
FORCE-NEW). Folders organize dashboards/analyses/data sets and are the unit most
teams grant "browse" access on rather than granting per-asset permissions.

 - name: (Required) Display name.
 - folder_type: (Optional) Only "SHARED" is currently valid; defaults to "SHARED".
 - parent_folder_key: (Optional) Key into this same var.folders map for a parent folder —
 creates a nested folder. Omit for a root-level folder.
 - permissions: (Optional) List of { actions, principal } grants (max 64).
 - tags: (Optional) Extra tags merged over module tags.
EOT
 type = map(object({
 name = string
 folder_type = optional(string, "SHARED")
 parent_folder_key = optional(string)

 permissions = optional(list(object({
 actions = list(string)
 principal = string
 })), [])

 tags = optional(map(string), {})
 }))
 default = {}

 validation {
 condition = alltrue([for k, f in var.folders: contains(["SHARED"], f.folder_type)])
 error_message = "folders[*].folder_type must be SHARED (the only currently valid value)."
 }

 validation {
 condition = alltrue([for k, f in var.folders: f.parent_folder_key == null || contains(keys(var.folders), f.parent_folder_key)])
 error_message = "folders[*].parent_folder_key must reference another key in var.folders."
 }
}

variable "folder_memberships" {
 description = <<EOT
Map of folder memberships keyed by a stable name — files one dashboard, analysis,
or data set into one folder.

 - folder_key: (Required) Key into var.folders. FORCE-NEW.
 - member_type: (Required) "ANALYSIS" | "DASHBOARD" | "DATASET". FORCE-NEW.
 - member_id: (Required) ID of the asset — typically var.analyses[*].analysis_id /
 var.dashboards[*].dashboard_id / var.data_sets[*].data_set_id (the module's
 own map keys, since those keys ARE the underlying IDs). FORCE-NEW.
EOT
 type = map(object({
 folder_key = string
 member_type = string
 member_id = string
 }))
 default = {}

 validation {
 condition = alltrue([for k, m in var.folder_memberships: contains(["ANALYSIS", "DASHBOARD", "DATASET"], m.member_type)])
 error_message = "folder_memberships[*].member_type must be one of: ANALYSIS, DASHBOARD, DATASET."
 }
}

###############################################################################
# Account Subscription / Settings / IP Restriction / Key Registration
# — LIGHTER TREATMENT (account-level singletons)
###############################################################################

variable "account_subscription" {
 description = <<EOT
Optional (0 or 1) account-level QuickSight subscription — the one-time,
account-wide opt-in that gates every other resource in this module. Null
(default) means this module does not manage the subscription (the typical case
once an account is already subscribed — re-running CreateAccountSubscription
against an already-subscribed account fails). Destroying this resource
schedules deletion of the ENTIRE QuickSight account, including all assets
managed by this module and any created outside it — treat destroy of this
specific object as the single most destructive action available in this module.

 - account_name: (Required) Globally-unique QuickSight account name.
 - authentication_method: (Required) "IAM_AND_QUICKSIGHT" | "IAM_ONLY" |
 "IAM_IDENTITY_CENTER" | "ACTIVE_DIRECTORY".
 - edition: (Required) "STANDARD" | "ENTERPRISE" | "ENTERPRISE_AND_Q".
 - notification_email: (Required) Email QuickSight sends account notifications to.
 - active_directory_name / admin_group / author_group / reader_group / admin_pro_group /
 author_pro_group / reader_pro_group / directory_id / realm: (Optional) Required
 together when authentication_method = ACTIVE_DIRECTORY.
 - iam_identity_center_instance_arn / admin_group / author_group / reader_group:
 (Optional) Required together when authentication_method = IAM_IDENTITY_CENTER.
 - contact_number / email_address / first_name / last_name: (Optional) Required
 together when edition = ENTERPRISE_AND_Q.
EOT
 type = object({
 account_name = string
 authentication_method = string
 edition = string
 notification_email = string

 active_directory_name = optional(string)
 admin_group = optional(list(string), [])
 admin_pro_group = optional(list(string), [])
 author_group = optional(list(string), [])
 author_pro_group = optional(list(string), [])
 reader_group = optional(list(string), [])
 reader_pro_group = optional(list(string), [])
 contact_number = optional(string)
 directory_id = optional(string)
 email_address = optional(string)
 first_name = optional(string)
 iam_identity_center_instance_arn = optional(string)
 last_name = optional(string)
 realm = optional(string)
 })
 default = null

 validation {
 condition = var.account_subscription == null || contains(["IAM_AND_QUICKSIGHT", "IAM_ONLY", "IAM_IDENTITY_CENTER", "ACTIVE_DIRECTORY"],
 var.account_subscription.authentication_method)
 error_message = "account_subscription.authentication_method must be one of: IAM_AND_QUICKSIGHT, IAM_ONLY, IAM_IDENTITY_CENTER, ACTIVE_DIRECTORY."
 }

 validation {
 condition = var.account_subscription == null || contains(["STANDARD", "ENTERPRISE", "ENTERPRISE_AND_Q"], var.account_subscription.edition)
 error_message = "account_subscription.edition must be one of: STANDARD, ENTERPRISE, ENTERPRISE_AND_Q."
 }
}

variable "account_settings" {
 description = <<EOT
Optional (0 or 1) account-level QuickSight settings. Null (default) means this
module does not manage account settings. Deleting this resource does NOT revert
any setting — it only removes it from Terraform state (an AWS API limitation
documented by the provider itself).

 - default_namespace: (Optional) Default namespace. Currently only "default".
 - termination_protection_enabled: (Optional) Defaults to true (secure baseline) —
 blocks DeleteAccountSubscription while true. Set false
 only with a documented, approved decommission plan.
EOT
 type = object({
 default_namespace = optional(string, "default")
 termination_protection_enabled = optional(bool, true)
 })
 default = null
}

variable "ip_restriction" {
 description = <<EOT
Optional (0 or 1) account-wide IP allow-listing for QuickSight. Null (default)
means this module does not manage IP restrictions. RECOMMENDED enabled for any
QuickSight account serving PII/member-financial dashboards — restrict access
to the corporate network/VPN CIDR ranges and approved VPC endpoints only.
Destroying this resource clears ALL IP restrictions from the account (an
AWS API behavior, not a module choice) — document any change here as a
security-relevant event.

 - enabled: (Required) Whether IP rules are enforced.
 - ip_restriction_rule_map: (Optional) Map of allowed IPv4 CIDR => description.
 - vpc_id_restriction_rule_map: (Optional) Map of allowed VPC ID => description
 (allows traffic from all VPC endpoints in that VPC).
 - vpc_endpoint_id_restriction_rule_map: (Optional) Map of allowed VPC endpoint ID => description.
EOT
 type = object({
 enabled = bool
 ip_restriction_rule_map = optional(map(string), {})
 vpc_id_restriction_rule_map = optional(map(string), {})
 vpc_endpoint_id_restriction_rule_map = optional(map(string), {})
 })
 default = null
}

variable "key_registration" {
 description = <<EOT
Optional (0 or 1) list of customer-managed KMS keys registered for QuickSight's
use encrypting SPICE data sets and other account resources. Null (default)
means QuickSight uses AWS-owned keys (no CMK auditability). regulated-industry workloads
should register a CMK (wire from terraform-aws-kms) so key access is auditable via
CloudTrail and independently revocable. Destroying this resource clears ALL CMK
registrations, reverting the account to AWS-owned keys.

 - key_registration: (Required) List of { key_arn, default_key? } — at most one entry
 should set default_key = true.
EOT
 type = object({
 key_registration = list(object({
 key_arn = string
 default_key = optional(bool, false)
 }))
 })
 default = null

 validation {
 condition = var.key_registration == null || length([
 for k in var.key_registration.key_registration: k if k.default_key
 ]) <= 1
 error_message = "key_registration.key_registration may have at most one entry with default_key = true."
 }
}

###############################################################################
# Universal tail
###############################################################################

variable "tags" {
 description = <<EOT
A map of tags to assign to every taggable resource created by this module
(namespaces, data sources, data sets, analyses, dashboards, templates, themes,
folders, vpc_connections, custom_permissions). These merge with provider-level
default_tags; resource tags win on key conflict. The per-collection `tags_all`
outputs reflect the merged set.

NOTE: several QuickSight resources accept NO tags argument at all — an AWS API
limitation, not an omission by this module: aws_quicksight_folder_membership,
aws_quicksight_group, aws_quicksight_group_membership, aws_quicksight_user,
aws_quicksight_iam_policy_assignment, aws_quicksight_ingestion,
aws_quicksight_ip_restriction, aws_quicksight_key_registration,
aws_quicksight_refresh_schedule, aws_quicksight_role_custom_permission,
aws_quicksight_role_membership, aws_quicksight_template_alias,
aws_quicksight_user_custom_permission, aws_quicksight_account_subscription, and
aws_quicksight_account_settings.
EOT
 type = map(string)
 default = {}
}

variable "timeouts" {
 description = <<EOT
Optional Terraform operation timeouts, applied to the resources whose schema
exposes configurable timeouts in this module (folder, namespace, theme,
vpc_connection, analysis, dashboard, template, account_subscription,
account_settings). Resources without configurable timeouts in the provider
schema ignore this input.
EOT
 type = object({
 create = optional(string)
 read = optional(string)
 update = optional(string)
 delete = optional(string)
 })
 default = {}
}
