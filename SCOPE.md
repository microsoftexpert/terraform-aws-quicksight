# terraform-aws-quicksight — SCOPE

Composite (aggregation-flavored) module for Amazon QuickSight — the **largest
resource count in the Casey's AWS gap-closure catalog at 25 resource types**
(the module brief's headline figure of "24" undercounted by one against the
terraform-registry-confirmed resource list — see the transparency note below).
QuickSight has no single dominant keystone the way `aws_vpc.this` or
`aws_db_instance.this` anchor other composites; `aws_quicksight_data_source` is
the closest thing to a keystone for typical usage (nearly everything else
traces back to a data source), but every resource in this module is rendered
as a role-named `for_each` collection, consistent with this module suite's
aggregation pattern.

- **Module type:** Composite (aggregation-flavored)
- **Near-keystone resource:** `aws_quicksight_data_source` (not a true `this`)
- **Resource-type count:** 25 — comfortably under the 35-resource-type ceiling

## Transparency note on treatment depth

Given the scope of this module (25 resource types, several with genuinely
polymorphic or very deep schemas), treatment depth was deliberately
tiered, per the authoring brief for this module:

- **PRIORITY — deeply-typed, schema-complete:** `data_source` (keystone-ish),
  `data_set` (including full `physical_table_map`/`logical_table_map`
  transform pipeline and row/column-level permissions), `analysis`,
  `dashboard`, `folder` + `folder_membership`, `group` + `group_membership`,
  `user`, `vpc_connection`, `refresh_schedule`.
- **LIGHTER-BUT-HONEST — every required/important field modeled, deepest
  optional edges trimmed:** `account_subscription`, `account_settings`,
  `ip_restriction`, `key_registration`, `custom_permissions`,
  `role_custom_permission`, `role_membership`, `user_custom_permission`. These
  are account-singleton or permission-profile resources with small, flat
  schemas — "lighter" here mainly means fewer worked examples in the README,
  not missing required arguments.
- **Deliberately out of scope within priority resources:** the raw inline
  `definition` block on `aws_quicksight_analysis` / `aws_quicksight_dashboard`
  / `aws_quicksight_template` (sheets, visuals, calculated fields, filters —
  an order of magnitude more schema surface than everything else in this
  module combined). This module supports only the `source_entity`
  (`source_analysis` / `source_template`) template-promotion authoring path,
  which is also AWS's own recommended production pattern: author visually in
  the QuickSight console (or via `aws_quicksight_analysis` without a Terraform
  `definition`), save as a template, then promote the template to a
  dashboard. Terraform is the deployment/promotion mechanism, not the visual
  authoring surface.

## In-scope resources

`aws_quicksight_account_subscription`, `aws_quicksight_account_settings`,
`aws_quicksight_data_source`, `aws_quicksight_data_set`,
`aws_quicksight_analysis`, `aws_quicksight_dashboard`,
`aws_quicksight_template`, `aws_quicksight_template_alias`,
`aws_quicksight_theme`, `aws_quicksight_folder`,
`aws_quicksight_folder_membership`, `aws_quicksight_group`,
`aws_quicksight_group_membership`, `aws_quicksight_user`,
`aws_quicksight_namespace`, `aws_quicksight_iam_policy_assignment`,
`aws_quicksight_ingestion`, `aws_quicksight_ip_restriction`,
`aws_quicksight_key_registration`, `aws_quicksight_refresh_schedule`,
`aws_quicksight_role_custom_permission`, `aws_quicksight_role_membership`,
`aws_quicksight_custom_permissions`, `aws_quicksight_user_custom_permission`,
`aws_quicksight_vpc_connection`.

## Out-of-scope resources (consumed by reference)

- RDS/Aurora/Redshift/S3/Athena/Snowflake/etc. data stores referenced by
  `data_sources[*].parameters.<connector>` connection details — by host/ARN,
  never created by this module.
- VPC/subnet/security-group IDs consumed by `vpc_connections[*]` — from
  `terraform-aws-vpc` / `terraform-aws-security-group`.
- IAM role ARNs consumed by `vpc_connections[*].role_arn`,
  `data_sources[*].parameters.{athena,s3}.role_arn`, and
  `iam_policy_assignments[*].policy_arn` — from `terraform-aws-iam-role` /
  `terraform-aws-iam-policy`.
- KMS key ARNs consumed by `key_registration` — from `terraform-aws-kms`.
- Secrets Manager secret ARNs consumed by `data_sources[*].credentials.secret_arn`
  — from `terraform-aws-secrets-manager`.
- IAM Identity Center / Active Directory instances referenced by
  `account_subscription.iam_identity_center_instance_arn` /
  `active_directory_name` / `directory_id` — provisioned outside this module.
- The raw QuickSight `definition` schema for analyses/dashboards/templates —
  see the transparency note above.

## Consumes

| Input | Type | Source module |
|---|---|---|
| `vpc_connections[*].subnet_ids` | `list(string)` | `terraform-aws-vpc` |
| `vpc_connections[*].security_group_ids` | `list(string)` | `terraform-aws-security-group` |
| `vpc_connections[*].role_arn` | `string` (IAM ARN) | `terraform-aws-iam-role` |
| `data_sources[*].parameters.s3.role_arn` / `.athena.role_arn` | `string` (IAM ARN) | `terraform-aws-iam-role` |
| `data_sources[*].credentials.secret_arn` | `string` (Secrets Manager ARN) | `terraform-aws-secrets-manager` |
| `iam_policy_assignments[*].policy_arn` | `string` (IAM ARN) | `terraform-aws-iam-policy` |
| `key_registration.key_registration[*].key_arn` | `string` (KMS ARN) | `terraform-aws-kms` |
| `data_sets[*].physical_table_map[*].*.data_source_arn` | `string` | this module's own `data_source_arns` output, or an external data source |
| `data_sets[*].row_level_permission_data_set.arn` | `string` | this module's own `data_set_arns` output (an RLS-rules data set, `use_as = "RLS_RULES"`) |
| `analyses`/`dashboards`/`templates`[*].source_entity.*.arn | `string` | this module's own `analysis_arns` / `template_arns` outputs, or an external asset |

> **Foundation-adjacent module** — QuickSight consumes networking, IAM, KMS,
> and Secrets Manager foundations but is itself typically near the top of a
> deployment's dependency graph (dashboards are usually one of the last things
> wired up).

## Required IAM permissions

| Action | Required for |
|---|---|
| `quicksight:CreateAccountSubscription`, `quicksight:DescribeAccountSubscription`, `quicksight:DeleteAccountSubscription` | `account_subscription` lifecycle |
| `quicksight:UpdateAccountSettings`, `quicksight:DescribeAccountSettings` | `account_settings` |
| `quicksight:CreateDataSource`, `quicksight:DescribeDataSource`, `quicksight:UpdateDataSource`, `quicksight:DeleteDataSource`, `quicksight:DescribeDataSourcePermissions`, `quicksight:UpdateDataSourcePermissions` | `data_sources` |
| `quicksight:CreateDataSet`, `quicksight:DescribeDataSet`, `quicksight:UpdateDataSet`, `quicksight:DeleteDataSet`, `quicksight:DescribeDataSetPermissions`, `quicksight:UpdateDataSetPermissions` | `data_sets` |
| `quicksight:CreateIngestion`, `quicksight:DescribeIngestion`, `quicksight:CancelIngestion` | `ingestions` |
| `quicksight:CreateRefreshSchedule`, `quicksight:DescribeRefreshSchedule`, `quicksight:UpdateRefreshSchedule`, `quicksight:DeleteRefreshSchedule` | `refresh_schedules` |
| `quicksight:CreateAnalysis`, `quicksight:DescribeAnalysis`, `quicksight:UpdateAnalysis`, `quicksight:DeleteAnalysis`, `quicksight:DescribeAnalysisPermissions`, `quicksight:UpdateAnalysisPermissions` | `analyses` |
| `quicksight:CreateDashboard`, `quicksight:DescribeDashboard`, `quicksight:UpdateDashboard`, `quicksight:DeleteDashboard`, `quicksight:DescribeDashboardPermissions`, `quicksight:UpdateDashboardPermissions`, `quicksight:UpdateDashboardPublishedVersion` | `dashboards` |
| `quicksight:CreateTemplate`, `quicksight:DescribeTemplate`, `quicksight:UpdateTemplate`, `quicksight:DeleteTemplate`, `quicksight:DescribeTemplatePermissions`, `quicksight:UpdateTemplatePermissions` | `templates` |
| `quicksight:CreateTemplateAlias`, `quicksight:DescribeTemplateAlias`, `quicksight:UpdateTemplateAlias`, `quicksight:DeleteTemplateAlias` | `template_aliases` |
| `quicksight:CreateTheme`, `quicksight:DescribeTheme`, `quicksight:UpdateTheme`, `quicksight:DeleteTheme`, `quicksight:DescribeThemePermissions`, `quicksight:UpdateThemePermissions` | `themes` |
| `quicksight:CreateFolder`, `quicksight:DescribeFolder`, `quicksight:UpdateFolder`, `quicksight:DeleteFolder`, `quicksight:DescribeFolderPermissions`, `quicksight:UpdateFolderPermissions` | `folders` |
| `quicksight:CreateFolderMembership`, `quicksight:DeleteFolderMembership` | `folder_memberships` |
| `quicksight:CreateGroup`, `quicksight:DescribeGroup`, `quicksight:DeleteGroup` | `groups` |
| `quicksight:CreateGroupMembership`, `quicksight:DeleteGroupMembership` | `group_memberships` |
| `quicksight:RegisterUser`, `quicksight:DescribeUser`, `quicksight:DeleteUser` | `users` |
| `quicksight:CreateNamespace`, `quicksight:DescribeNamespace`, `quicksight:DeleteNamespace` | `namespaces` |
| `quicksight:CreateIAMPolicyAssignment`, `quicksight:DescribeIAMPolicyAssignment`, `quicksight:UpdateIAMPolicyAssignment`, `quicksight:DeleteIAMPolicyAssignment` | `iam_policy_assignments` |
| `iam:PassRole` | Scoped to each `vpc_connections[*].role_arn` and `data_sources[*].parameters.{s3,athena}.role_arn` ARN — **never** `iam:PassRole` on `*` |
| `quicksight:CreateVPCConnection`, `quicksight:DescribeVPCConnection`, `quicksight:UpdateVPCConnection`, `quicksight:DeleteVPCConnection` | `vpc_connections` |
| `quicksight:UpdateIpRestriction`, `quicksight:DescribeIpRestriction` | `ip_restriction` |
| `quicksight:UpdateKeyRegistration`, `quicksight:DescribeKeyRegistration` | `key_registration` |
| `quicksight:CreateCustomPermissions`, `quicksight:DescribeCustomPermissions`, `quicksight:UpdateCustomPermissions`, `quicksight:DeleteCustomPermissions` | `custom_permissions` |
| `quicksight:UpdateRoleCustomPermission`, `quicksight:DescribeRoleCustomPermission`, `quicksight:DeleteRoleCustomPermission` | `role_custom_permissions` |
| `quicksight:CreateRoleMembership`, `quicksight:DeleteRoleMembership` | `role_memberships` |
| `quicksight:UpdateUserCustomPermission`, `quicksight:DescribeUserCustomPermission`, `quicksight:DeleteUserCustomPermission` | `user_custom_permissions` |

No `iam:CreateServiceLinkedRole` is required — QuickSight does not use a
service-linked role model for these resources; VPC-connection ENI management
runs under the caller-supplied `role_arn`, not an AWS-managed role.

## AWS Prerequisites

- **Account subscription is a one-time, account-wide gate.** No other
  QuickSight resource in this module (or anywhere) can be created until
  `aws_quicksight_account_subscription` exists in the account/Region. Most Casey's
  accounts will already be subscribed by the time this module runs — leave
  `var.account_subscription = null` in that case (re-running
  `CreateAccountSubscription` against an already-subscribed account fails, and
  the provider's own import path for this resource forces a replacement on the
  next apply, per a documented provider limitation).
- **Row-level and column-level security are the primary mechanisms for
  restricting who sees which rows/columns of financial/member data.** Every
  `data_sets[*]` entry carrying NPI or member-identifiable rows should set
  `row_level_permission_data_set` (pointing at a dedicated RLS-rules data set,
  `use_as = "RLS_RULES"`); columns containing account numbers, SSNs/TINs, or
  balances should be restricted via `column_level_permission_rules`. This
  module does not enforce either — it is a design decision every data set
  owner must make explicitly, and Compliance/Risk should review the RLS/CLS
  design for any dashboard exposing member financial data.
- **QuickSight is Region-specific per account** — a QuickSight account
  subscription is tied to one "home" Region; multi-Region QuickSight requires
  a separate subscription per Region (not a replica model like KMS).
- **SPICE capacity is a purchased, account-level quota** — `import_mode =
  "SPICE"` data sets consume this capacity; exceeding it fails ingestion, not
  `apply`. Track SPICE usage via `view_account_spice_capacity`-gated tooling
  outside Terraform.
- **VPC connections require ENI quota headroom** in the target subnets —
  QuickSight provisions elastic network interfaces per connection.
- **Group/role membership record deletion has no "remove one" API distinct
  from delete-and-recreate** — `group_memberships` / `role_memberships` are
  FORCE-NEW on every field; a membership change replaces the resource.

## Emits

| Output | Description | Consumed by |
|---|---|---|
| `data_source_arns` / `data_source_ids` | Data source ARN/id maps | `data_sets[*].physical_table_map[*].*.data_source_arn` |
| `data_set_arns` / `data_set_ids` | Data set ARN/id maps | `templates`/`analyses`/`dashboards`[*] `data_set_references`; `row_level_permission_data_set.arn` on other data sets |
| `analysis_arns` / `analysis_ids` | Analysis ARN/id maps | `templates[*].source_entity.source_analysis.arn` |
| `dashboard_arns` / `dashboard_ids` | Dashboard ARN/id maps | `folder_memberships[*].member_id` (member_type = DASHBOARD) |
| `template_arns` / `template_version_numbers` | Template ARN/version maps | `template_aliases[*]`; `analyses`/`dashboards`[*] `source_entity.source_template.arn` |
| `template_alias_arns` | Template alias ARN map | Downstream dashboard-promotion pipelines |
| `theme_arns` | Theme ARN map | `analyses[*].theme_arn`, `dashboards[*].theme_arn` |
| `folder_arns` / `folder_ids` | Folder ARN/id maps | `folders[*].parent_folder_key` (nesting); `folder_memberships[*].folder_key` |
| `group_arns` | Group ARN map | RLS/CLS `principals`, `permissions[*].principal` |
| `user_arns` | User ARN map | RLS/CLS `principals`, `permissions[*].principal` |
| `vpc_connection_arns` / `vpc_connection_ids` | VPC connection ARN/id maps | `data_sources[*].vpc_connection_key` |
| `custom_permissions_arns` | Custom-permissions profile ARN map | `role_custom_permissions[*].custom_permissions_name`, `user_custom_permissions[*].custom_permissions_name` |
| `*_tags_all` (per collection) | Merged tags including provider `default_tags` | Governance/audit |

## Provider gotchas

- **`data_source.type` / `parameters` polymorphic pair fails at apply, not
  plan, if mismatched on the raw resource.** This module adds a `lifecycle
  precondition` on `aws_quicksight_data_source.this` (see `main.tf`) plus a
  `variables.tf` validation ensuring exactly one `parameters` sub-object is
  set, to catch a mismatch as early as possible — but the caller must still
  ensure the sub-object matches the declared `type` (e.g. `type = "S3"` with
  `parameters.s3` set, not `parameters.athena`).
- **`import_mode` SPICE vs DIRECT_QUERY is a cost/freshness tradeoff, not just
  a performance knob.** SPICE consumes purchased capacity and requires an
  explicit refresh (via `ingestions` or `refresh_schedules`) to pick up new
  source data; DIRECT_QUERY is always fresh but pushes query load onto the
  source at dashboard-render time. `refresh_properties` (incremental refresh)
  is valid only when `import_mode = "SPICE"` — enforced by this module's
  validation.
- **Dashboard/analysis/template `source_entity` is the template-promotion
  pattern** — this module does not support the raw `definition` block (see
  the transparency note above). `source_analysis`/`source_template` each
  require `data_set_references` mapping every placeholder name baked into the
  upstream analysis/template to a concrete `data_set_arn` in this account.
- **`aws_quicksight_refresh_schedule.schedule.schedule_frequency` is modeled
  as required by this module**, not optional as the raw provider schema
  nominally allows — every AWS-documented example sets it, and omitting it
  was observed to trip a plugin-framework null-handling bug in the installed
  `hashicorp/aws` v6.54.0 provider at `terraform validate` time (a "Received
  null value, however the target type cannot handle null values" internal
  provider error). Always set `schedule_frequency` explicitly.
- **`aws_quicksight_user` cannot be imported** (a documented provider
  limitation) and has no update semantics for most identity fields in
  practice — treat user records as effectively FORCE-NEW.
- **`aws_quicksight_account_settings` deletion does not revert any setting** —
  it only removes the resource from Terraform state (a documented provider
  behavior).
- **`aws_quicksight_ip_restriction` / `aws_quicksight_key_registration`
  destroy clears ALL restrictions/registrations from the account**, not just
  the ones this module happened to manage — these are true account-wide
  singletons; treat their destruction as a security-relevant event requiring
  Compliance sign-off.
- **`tags` vs `default_tags`**: only a subset of the 25 resources accept a
  `tags` argument at all (see the `tags` variable description in
  `variables.tf` for the exact list of resources that do NOT — an AWS API
  limitation on those resource types, not an omission).
- **Destroy ordering**: folders must have their `folder_memberships` destroyed
  (or the member deleted) before the member asset can itself be destroyed
  cleanly in some AWS account states; `vpc_connections` destroy can be blocked
  by in-use ENIs if a data source referencing the connection is destroyed out
  of order — destroy data sources before their VPC connection.

## Secure-by-default decisions

| Posture | Default | Opt-out |
|---|---|---|
| SSL on data source connections | `ssl_properties.disable_ssl = false` when `ssl_properties` is set at all; omitting `ssl_properties` leaves the AWS default (enabled) | Set `disable_ssl = true` only for sources that cannot terminate TLS, with a documented exception |
| Private connectivity for data sources | `vpc_connection_key` recommended for any source carrying NPI, routing through `terraform-aws-vpc` private subnets instead of the public internet | Omit `vpc_connection_key` to use the public internet path |
| Row-level security | `row_level_permission_data_set` recommended on every data set with member-identifiable rows | Omit — no RLS enforced (document the exception) |
| Column-level security | `column_level_permission_rules` recommended on every data set with financial/NPI columns | Omit — no CLS enforced |
| Account IP allow-listing | `ip_restriction.enabled = true` recommended for any account serving NPI dashboards | Omit `var.ip_restriction` (module does not manage it) or set `enabled = false` |
| Customer-managed KMS keys | `key_registration` recommended so SPICE/account data is encrypted under an auditable, revocable CMK | Omit `var.key_registration` — QuickSight uses AWS-owned keys |
| Account termination protection | `account_settings.termination_protection_enabled` defaults to `true` in this module | Set `false` only with an approved decommission plan |
| Analysis recoverable deletion | `analyses[*].recovery_window_in_days` defaults to `30` (AWS max) | Lower to as low as `0` (immediate, unrecoverable) only with a documented exception |
| Credentials | `secret_arn` (Secrets Manager) recommended over `credential_pair` for data-source credentials — a `credential_pair.password` is plaintext in this module's variables and in Terraform state | `credential_pair` remains available but is explicitly flagged in the variable description |

## Design decisions

- **Aggregation over composite-with-keystone**: unlike `terraform-aws-vpc` or
  `terraform-aws-rds`, QuickSight has no resource that structurally "owns" the
  others (a data set doesn't own its data source; a dashboard doesn't own its
  template). Every collection is therefore a peer, role-named `for_each` map,
  consistent with the aggregation pattern this module suite establishes for
  `terraform-aws-security-group`-style children but applied at the whole-module
  level here because there is no true parent at all.
- **`source_entity`-only authoring, not raw `definition`**: see the
  transparency note at the top of this file. This is a deliberate, bounded
  scope decision, not an oversight — the `definition` schema for a single
  visual type alone rivals the size of this entire module.
- **Deeply-typed `parameters` object on `data_source`, not `any`**: all ~20
  connector parameter shapes turned out to be small, flat structs (2-4 string/
  number fields each), so full `object()` typing was achievable without an
  `any` escape hatch — unlike some other Phase 8/9 modules (e.g. `appflow`)
  where genuinely irregular polymorphic payloads justified `any`. This keeps
  `data_sources` fully aligned with this module suite's "no `any`" non-negotiable.
- **`row_level_permission_data_set` and `column_level_permission_rules` are
  first-class, fully-typed fields** (not an afterthought) given this module's
  primary use case at Casey's is almost certainly dashboards over member
  financial data — RLS/CLS are the mechanisms that make that safe.
