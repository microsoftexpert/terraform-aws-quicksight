###############################################################################
# Namespaces
###############################################################################

output "namespace_arns" {
 description = "Map of namespace key => namespace ARN."
 value = { for k, n in aws_quicksight_namespace.this: k => n.arn }
}

output "namespace_ids" {
 description = "Map of namespace key => id (format: <account_id>,<namespace>)."
 value = { for k, n in aws_quicksight_namespace.this: k => n.id }
}

###############################################################################
# Groups + Group Memberships
###############################################################################

output "group_arns" {
 description = "Map of group key => group ARN. Consumed by RLS principals and permission grants across data sets, dashboards, folders."
 value = { for k, g in aws_quicksight_group.this: k => g.arn }
}

output "group_membership_ids" {
 description = "Map of group_membership key => id (format: <account_id>/<namespace>/<group_name>/<member_name>)."
 value = { for k, m in aws_quicksight_group_membership.this: k => m.id }
}

###############################################################################
# Users
###############################################################################

output "user_arns" {
 description = "Map of user key => user ARN. Consumed by RLS principals, permission grants, and folder/dashboard/data-set permissions."
 value = { for k, u in aws_quicksight_user.this: k => u.arn }
}

output "user_ids" {
 description = "Map of user key => id (format: <account_id>/<namespace>/<user_name>)."
 value = { for k, u in aws_quicksight_user.this: k => u.id }
}

output "user_invitation_urls" {
 description = "Map of user key => invitation URL, present only for identity_type = QUICKSIGHT users. Not a secret, but treat as sensitive-adjacent (single-use registration link)."
 value = { for k, u in aws_quicksight_user.this: k => try(u.user_invitation_url, null) }
 sensitive = true
}

###############################################################################
# IAM Policy Assignments
###############################################################################

output "iam_policy_assignment_ids" {
 description = "Map of iam_policy_assignment key => assignment_id."
 value = { for k, a in aws_quicksight_iam_policy_assignment.this: k => a.assignment_id }
}

###############################################################################
# Role Memberships / Custom Permissions
###############################################################################

output "custom_permissions_arns" {
 description = "Map of custom_permissions key => custom permissions profile ARN. Consumed by role_custom_permissions / user_custom_permissions custom_permissions_name."
 value = { for k, c in aws_quicksight_custom_permissions.this: k => c.arn }
}

###############################################################################
# VPC Connections
###############################################################################

output "vpc_connection_arns" {
 description = "Map of vpc_connection key => VPC connection ARN."
 value = { for k, v in aws_quicksight_vpc_connection.this: k => v.arn }
}

output "vpc_connection_ids" {
 description = "Map of vpc_connection key => id (format: <account_id>,<vpc_connection_id>). The vpc_connection_id itself equals the map key."
 value = { for k, v in aws_quicksight_vpc_connection.this: k => v.vpc_connection_id }
}

output "vpc_connection_availability_statuses" {
 description = "Map of vpc_connection key => availability_status (AVAILABLE | UNAVAILABLE | PARTIALLY_AVAILABLE)."
 value = { for k, v in aws_quicksight_vpc_connection.this: k => v.availability_status }
}

###############################################################################
# Data Sources — near-keystone; consumed pervasively by data_sets
###############################################################################

output "data_source_arns" {
 description = "Map of data_source key => data source ARN. Consumed by data_sets[*].physical_table_map[*].*.data_source_arn."
 value = { for k, d in aws_quicksight_data_source.this: k => d.arn }
}

output "data_source_ids" {
 description = "Map of data_source key => data_source_id (equals the map key)."
 value = { for k, d in aws_quicksight_data_source.this: k => d.data_source_id }
}

###############################################################################
# Data Sets
###############################################################################

output "data_set_arns" {
 description = "Map of data_set key => data set ARN. Consumed by templates/analyses/dashboards[*].source_entity.*.data_set_references[*].data_set_arn, and by row_level_permission_data_set.arn on OTHER data sets referencing this one as an RLS rules table."
 value = { for k, d in aws_quicksight_data_set.this: k => d.arn }
}

output "data_set_ids" {
 description = "Map of data_set key => data_set_id (equals the map key)."
 value = { for k, d in aws_quicksight_data_set.this: k => d.data_set_id }
}

###############################################################################
# Ingestions
###############################################################################

output "ingestion_arns" {
 description = "Map of ingestion key => ingestion ARN."
 value = { for k, i in aws_quicksight_ingestion.this: k => i.arn }
}

output "ingestion_statuses" {
 description = "Map of ingestion key => ingestion_status (as of the last apply; not polled continuously)."
 value = { for k, i in aws_quicksight_ingestion.this: k => i.ingestion_status }
}

###############################################################################
# Refresh Schedules
###############################################################################

output "refresh_schedule_arns" {
 description = "Map of refresh_schedule key => refresh schedule ARN."
 value = { for k, r in aws_quicksight_refresh_schedule.this: k => r.arn }
}

###############################################################################
# Themes
###############################################################################

output "theme_arns" {
 description = "Map of theme key => theme ARN. Consumed by analyses[*].theme_arn and dashboards[*].theme_arn."
 value = { for k, t in aws_quicksight_theme.this: k => t.arn }
}

output "theme_version_numbers" {
 description = "Map of theme key => current version_number."
 value = { for k, t in aws_quicksight_theme.this: k => t.version_number }
}

###############################################################################
# Templates + Template Aliases
###############################################################################

output "template_arns" {
 description = "Map of template key => template ARN. Consumed by analyses/dashboards[*].source_entity.source_template.arn."
 value = { for k, t in aws_quicksight_template.this: k => t.arn }
}

output "template_version_numbers" {
 description = "Map of template key => current version_number. Consumed by template_aliases[*].template_version_number."
 value = { for k, t in aws_quicksight_template.this: k => t.version_number }
}

output "template_alias_arns" {
 description = "Map of template_alias key => template alias ARN."
 value = { for k, a in aws_quicksight_template_alias.this: k => a.arn }
}

###############################################################################
# Analyses
###############################################################################

output "analysis_arns" {
 description = "Map of analysis key => analysis ARN. Consumed by templates[*].source_entity.source_analysis.arn."
 value = { for k, a in aws_quicksight_analysis.this: k => a.arn }
}

output "analysis_ids" {
 description = "Map of analysis key => analysis_id (equals the map key)."
 value = { for k, a in aws_quicksight_analysis.this: k => a.analysis_id }
}

###############################################################################
# Dashboards
###############################################################################

output "dashboard_arns" {
 description = "Map of dashboard key => dashboard ARN. This is typically the outermost, member/executive-facing asset in a QuickSight deployment."
 value = { for k, d in aws_quicksight_dashboard.this: k => d.arn }
}

output "dashboard_ids" {
 description = "Map of dashboard key => dashboard_id (equals the map key). Consumed by folder_memberships[*].member_id when member_type = DASHBOARD."
 value = { for k, d in aws_quicksight_dashboard.this: k => d.dashboard_id }
}

###############################################################################
# Folders + Folder Memberships
###############################################################################

output "folder_arns" {
 description = "Map of folder key => folder ARN. Consumed by folders[*].parent_folder_key wiring (nested folders) and permission principals."
 value = { for k, f in aws_quicksight_folder.this: k => f.arn }
}

output "folder_ids" {
 description = "Map of folder key => folder_id (equals the map key). Consumed by folder_memberships[*].folder_key."
 value = { for k, f in aws_quicksight_folder.this: k => f.folder_id }
}

output "folder_membership_ids" {
 description = "Map of folder_membership key => id (format: <account_id>,<folder_id>,<member_type>,<member_id>)."
 value = { for k, m in aws_quicksight_folder_membership.this: k => m.id }
}

###############################################################################
# Account Subscription / Settings / IP Restriction / Key Registration
###############################################################################

output "account_subscription_status" {
 description = "Status of the account subscription managed by this module, or null when var.account_subscription is not set."
 value = try(aws_quicksight_account_subscription.this["this"].account_subscription_status, null)
}

output "account_settings_managed" {
 description = "Whether this module call manages aws_quicksight_account_settings (true/false) — a convenience boolean since the resource exposes no additional attributes."
 value = length(aws_quicksight_account_settings.this) > 0
}

output "ip_restriction_enabled" {
 description = "The enabled value applied to the account IP restriction, or null when var.ip_restriction is not set."
 value = try(aws_quicksight_ip_restriction.this["this"].enabled, null)
}

output "key_registration_managed" {
 description = "Whether this module call manages aws_quicksight_key_registration (true/false) — a convenience boolean since the resource exposes no additional attributes."
 value = length(aws_quicksight_key_registration.this) > 0
}

###############################################################################
# Tags
#
# NOTE: this module is aggregation-flavored with no single keystone resource,
# so there is no single tags_all output. Per-collection tags_all maps are
# provided for every taggable resource family instead.
###############################################################################

output "namespace_tags_all" {
 description = "Map of namespace key => tags_all (includes provider default_tags; resource tags win on key conflict)."
 value = { for k, n in aws_quicksight_namespace.this: k => n.tags_all }
}

output "vpc_connection_tags_all" {
 description = "Map of vpc_connection key => tags_all."
 value = { for k, v in aws_quicksight_vpc_connection.this: k => v.tags_all }
}

output "data_source_tags_all" {
 description = "Map of data_source key => tags_all."
 value = { for k, d in aws_quicksight_data_source.this: k => d.tags_all }
}

output "data_set_tags_all" {
 description = "Map of data_set key => tags_all."
 value = { for k, d in aws_quicksight_data_set.this: k => d.tags_all }
}

output "theme_tags_all" {
 description = "Map of theme key => tags_all."
 value = { for k, t in aws_quicksight_theme.this: k => t.tags_all }
}

output "template_tags_all" {
 description = "Map of template key => tags_all."
 value = { for k, t in aws_quicksight_template.this: k => t.tags_all }
}

output "analysis_tags_all" {
 description = "Map of analysis key => tags_all."
 value = { for k, a in aws_quicksight_analysis.this: k => a.tags_all }
}

output "dashboard_tags_all" {
 description = "Map of dashboard key => tags_all."
 value = { for k, d in aws_quicksight_dashboard.this: k => d.tags_all }
}

output "folder_tags_all" {
 description = "Map of folder key => tags_all."
 value = { for k, f in aws_quicksight_folder.this: k => f.tags_all }
}

output "custom_permissions_tags_all" {
 description = "Map of custom_permissions key => tags_all."
 value = { for k, c in aws_quicksight_custom_permissions.this: k => c.tags_all }
}
