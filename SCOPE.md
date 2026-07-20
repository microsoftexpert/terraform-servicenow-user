# SCOPE — terraform-servicenow-user

## Design intent
Manages a ServiceNow user (sys_user) and its direct role grants. Direct user-role assignment is supported for documented exceptions; the preferred RBAC path is to add users to groups (terraform-servicenow-group) that carry the roles. The module manages the user identity record and metadata only — it never handles passwords or other credential material.

## In scope
- **`servicenow_user.this`** — the user record (sys_user); the keystone, named `this`.
- `servicenow_user_role` — direct role grants (sys_user_has_role) — `for_each` map keyed by a stable name, each referencing a role sys_id.

## Out of scope / consumed by sys_id
- Roles (managed by terraform-servicenow-role; consumed here by sys_id).
- Group memberships (managed by terraform-servicenow-group — the preferred way to grant roles).
- Passwords / authentication secrets — never managed by this module.

## Consumes
| Input | Type | Source module |
|---|---|---|
| `role_grants[*].role_sys_id` | string | terraform-servicenow-role.sys_id — a role to grant directly to the user |
| `manager` | string | another terraform-servicenow-user.sys_id — this user's manager |
| `company` / `department` / `location` | string | instance reference records (core_company / cmn_department / cmn_location) by sys_id |

## Required ServiceNow roles
| Role | Required for | Notes |
|---|---|---|
| `user_admin` | Create/manage users (sys_user) and direct role grants (sys_user_has_role) | Prefer the narrowest role that works; user_admin is standard for user lifecycle. |

## ServiceNow Prerequisites
- Any role granted directly must already exist (create it via `terraform-servicenow-role`).
- User records are global (sys_user is not application-scoped) — no scope variable applies.
- If the instance integrates SSO/LDAP, confirm whether the user should be sourced from the directory rather than created in Terraform.

## Emits
| Output | Description | Consumed by |
|---|---|---|
| `sys_id` | sys_id of the user (instance-specific) — **primary output** | terraform-servicenow-group memberships, assignment references, audit |
| `user_name` | The user's login name (natural key) | Lookups, human-readable references |
| `active` | Whether the user is active and able to log in | Conditional wiring, audit |
| `role_grant_sys_ids` | Map of grant key -> sys_id | Audit, imports |

## Provider gotchas
- `servicenow_user` requires `user_name` (the natural key); there is no `name` argument.
- sys_user is NOT application-scoped — no `scope` field; do not expect a scope variable.
- Direct role grants bypass the group RBAC model — use sparingly and document why.
- `sys_id` is instance-specific.
- Renaming a `role_grants` map key destroys and recreates that grant (`sys_user_has_role`) — the key, not the value, is the stable identity; keep keys stable across changes.

## Secure-by-default decisions
- **Secrets out of band.** The provider's write-only `user_password` field is intentionally not exposed as a variable or output — this module manages the identity record and metadata only. No opt-out: passwords are managed outside Terraform by Casey's policy.
- **Group-based RBAC preferred.** `role_grants` defaults to `{}` (no direct grants); the routine path is membership in a `terraform-servicenow-group` that carries the role. Opt-out: populate `role_grants` for documented exceptions only, kept least-privilege.
- **No application scope to misconfigure.** `sys_user` is global with no `scope` field, so there is no Global-by-omission risk for this resource type.
- **High-impact flags inherit unless set.** `vip` and `password_needs_reset` default to `null` (platform default) so SLA/routing and reset behavior change only when explicitly set.

## Design decisions
- User + direct role grants are one module so an exception grant is versioned with the user it applies to.
- Group-based RBAC is preferred; direct grants are the documented-exception path.

---
> Module type: **composite** (2 resources). Provider: `tylerhatton/servicenow` = 0.11.0. Keystone backing table: `sys_user`. Authored against the live v0.11.0 schema; `sys_id` is instance-specific.
