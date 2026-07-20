# -----------------------------------------------------------------------------
# tf_mod_servicenow_user — main
#
# Keystone: servicenow_user.this (sys_user).
# Child (for_each over a keyed map, never count):
# - servicenow_user_role (sys_user_has_role) — direct role grants
#
# main.tf is a thin, total renderer: every optional attribute is assigned
# directly (null = omit), and each role grant references the keystone via
# servicenow_user.this.id (sys_id) so Terraform orders the user before its
# role grants.
#
# Secure-by-default: the provider's write-only `user_password` argument is
# intentionally omitted. This module manages the user identity/metadata only;
# passwords and other secrets are handled out of band per policy.
# -----------------------------------------------------------------------------

resource "servicenow_user" "this" {
 user_name = var.user_name

 active = var.active
 first_name = var.first_name
 last_name = var.last_name
 email = var.email
 title = var.title
 phone = var.phone
 mobile_phone = var.mobile_phone
 company = var.company
 department = var.department
 location = var.location
 manager = var.manager
 time_zone = var.time_zone
 locked_out = var.locked_out
 vip = var.vip
 password_needs_reset = var.password_needs_reset
}

# Direct role grants — one record per key; the documented-exception RBAC path.
# Prefer group membership (tf_mod_servicenow_group) for routine role assignment.
resource "servicenow_user_role" "this" {
 for_each = var.role_grants

 user = servicenow_user.this.id
 role = each.value.role_sys_id
 granted_by = try(each.value.granted_by, null)
 inherited = try(each.value.inherited, null)
 state = try(each.value.state, null)
}
