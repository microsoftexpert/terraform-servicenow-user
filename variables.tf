# -----------------------------------------------------------------------------
# tf_mod_servicenow_user — variables
#
# Manages a ServiceNow user (sys_user) together with its direct role grants
# (sys_user_has_role). Direct user-role assignment is the documented-exception
# path; the preferred RBAC path is to add users to groups (tf_mod_servicenow_group) that
# carry the roles.
#
# This module manages the user IDENTITY record and metadata only. It never
# handles passwords or other credential material — the provider's write-only
# user_password field is deliberately NOT exposed here (secrets stay out of
# band per policy).
#
# Order: primary identity (user_name) → optional user configuration → child
# collection (role_grants) last.
# -----------------------------------------------------------------------------

# ----------------------------- Primary identity ------------------------------

variable "user_name" {
 description = <<-EOT
 Login user name for the user (sys_user.user_name). This is the user's
 natural key and is required. There is no separate `name` argument on
 sys_user — user_name is the natural key.
 EOT
 type = string

 validation {
 condition = length(trimspace(var.user_name)) > 0
 error_message = "user_name must be a non-empty login name."
 }
}

# --------------------------- Optional user settings --------------------------

variable "active" {
 description = <<-EOT
 Whether the user is active and able to log in. Defaults to true — a newly
 managed user is live. Set to false to stage a user without granting login.
 EOT
 type = bool
 default = true
}

variable "first_name" {
 description = "First name of the user. null = omit."
 type = string
 default = null
}

variable "last_name" {
 description = "Last name of the user. null = omit."
 type = string
 default = null
}

variable "email" {
 description = "Email address of the user. null = omit."
 type = string
 default = null
}

variable "title" {
 description = "Business title of the user. null = omit."
 type = string
 default = null
}

variable "phone" {
 description = "Business phone number of the user. null = omit."
 type = string
 default = null
}

variable "mobile_phone" {
 description = "Mobile phone number of the user. null = omit."
 type = string
 default = null
}

variable "company" {
 description = <<-EOT
 Sys ID of the company record (core_company) the user belongs to. null =
 omit. An instance-specific 32-char sys_id.
 EOT
 type = string
 default = null
}

variable "department" {
 description = <<-EOT
 Sys ID of the department record (cmn_department) the user belongs to.
 null = omit. An instance-specific 32-char sys_id.
 EOT
 type = string
 default = null
}

variable "location" {
 description = <<-EOT
 Sys ID of the location record (cmn_location) the user is associated with.
 null = omit. An instance-specific 32-char sys_id.
 EOT
 type = string
 default = null
}

variable "manager" {
 description = <<-EOT
 Sys ID of the user record (sys_user) that is this user's manager. null =
 omit. Wire from another tf_mod_servicenow_user.sys_id; an instance-specific 32-char
 sys_id.
 EOT
 type = string
 default = null
}

variable "time_zone" {
 description = <<-EOT
 Time zone preference for the user (for example 'US/Eastern'). null =
 inherit the instance default. Free-form to match the platform's accepted
 values; not constrained here.
 EOT
 type = string
 default = null
}

variable "locked_out" {
 description = <<-EOT
 Whether the user account is locked out. null = inherit the platform default
 (not locked). Set true to lock the account.
 EOT
 type = bool
 default = null
}

variable "vip" {
 description = <<-EOT
 Whether the user is flagged as a VIP. null = inherit the platform default
 (not VIP). VIP flags can change SLA/routing behavior — set deliberately.
 EOT
 type = bool
 default = null
}

variable "password_needs_reset" {
 description = <<-EOT
 Whether the user must reset their password at next login. null = inherit
 the platform default. This module manages no password material; this flag
 only governs the reset-on-next-login behavior, not the secret itself.
 EOT
 type = bool
 default = null
}

# ----------------------------- Child collection ------------------------------

variable "role_grants" {
 description = <<-EOT
 Direct user-role grants (servicenow_user_role / sys_user_has_role), keyed
 by a stable caller-supplied string so adding or removing one grant does not
 re-index the rest. Each object:
 {
 role_sys_id = string # sys_id of the role (sys_user_role) — from tf_mod_servicenow_role.sys_id
 granted_by = optional(string) # sys_id of the record that granted the role — null = omit
 inherited = optional(bool) # whether the grant is inherited from a group — null = provider default (a direct grant is NOT inherited)
 state = optional(string) # lifecycle state (typically 'active') — null = provider default
 }
 Default {} = no direct role grants managed by this module.

 NOTE: direct user-role grants bypass the group RBAC model
 (roles -> groups -> users). Use sparingly, for documented exceptions, and
 keep them least-privilege — prefer tf_mod_servicenow_group memberships instead.
 EOT
 type = map(object({
 role_sys_id = string
 granted_by = optional(string)
 inherited = optional(bool)
 state = optional(string)
 }))
 default = {}

 validation {
 condition = alltrue([for r in var.role_grants: can(regex("^[0-9a-f]{32}$", r.role_sys_id))])
 error_message = "Each role_grants[*].role_sys_id must be a 32-character lowercase hex sys_id (wire from tf_mod_servicenow_role.sys_id)."
 }
}
