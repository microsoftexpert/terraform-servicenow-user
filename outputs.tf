# -----------------------------------------------------------------------------
# tf_mod_servicenow_user — outputs
#
# Primary output is sys_id (the keystone user's 32-char sys_id) — the
# cross-resource reference type throughout ServiceNow and the value `import`
# needs. Plus user_name (the natural key) and the child role-grant sys_id map
# callers compose on.
#
# No secret is emitted — this module never handles password material.
# -----------------------------------------------------------------------------

output "sys_id" {
 description = "Sys ID of the user (sys_user). Instance-specific; the primary cross-module reference (wire into tf_mod_servicenow_group memberships, assignment references, audit)."
 value = servicenow_user.this.id
}

output "user_name" {
 description = "Login user name of the user (natural key). Used for lookups and human-readable references."
 value = servicenow_user.this.user_name
}

output "active" {
 description = "Whether the user is active and able to log in."
 value = servicenow_user.this.active
}

output "role_grant_sys_ids" {
 description = "Map of role-grant key -> sys_id (sys_user_has_role). Empty when no direct role grants are managed."
 value = { for k, r in servicenow_user_role.this: k => r.id }
}
