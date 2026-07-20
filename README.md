# 🟩 ServiceNow **User (Identity & Access)** Terraform Module

**Manages a ServiceNow user (`sys_user`) together with its direct role grants (`sys_user_has_role`) — the identity record of the suite, with the documented-exception path for direct role assignment. Built for the `tylerhatton/servicenow` provider v0.11.x.**

![Terraform](https://img.shields.io/badge/Terraform-%3E%3D1.5-7B42BC)
![servicenow](https://img.shields.io/badge/servicenow-0.11.x-81B5A1)
![module](https://img.shields.io/badge/module-v1.0.0-1F6FEB)
![type](https://img.shields.io/badge/type-composite-8957E5)
![resources](https://img.shields.io/badge/resources-2-2E7D32)

---

## 🧩 Overview

- 👤 Creates one **user** record (`servicenow_user.this` → `sys_user`) — the keystone, named `this`.
- 🛡️ Manages **direct role grants** (`servicenow_user_role` → `sys_user_has_role`) as a `for_each` map keyed by a stable caller string — add/remove a grant without re-indexing the rest.
- 🧱 Optional user metadata baked in: `active`, `first_name`, `last_name`, `email`, `title`, `phone`, `mobile_phone`, `company`, `department`, `location`, `manager`, `time_zone`, `locked_out`, `vip`, `password_needs_reset`.
- 🔒 **No password material.** The provider's write-only `user_password` field is deliberately **not** exposed — this module manages the identity record and metadata only; secrets stay out of band per policy.
- 🔑 Emits the keystone **`sys_id`** plus `user_name`, `active`, and the child role-grant `sys_id` map for downstream wiring and audit.

> 💡 **Why it matters:** The user is the identity that every assignment, approval, and audit trail in a regulated FI hangs off. Keeping the record and its rare direct grants together — and keeping passwords out of Terraform entirely — makes who-can-do-what reviewable without ever putting a secret in state.

---

## ❤️ Support this project

If these Terraform modules have been helpful to you or your organization, I'd appreciate your support in any of the following ways:

- ⭐ **Star this repository** to help others discover this Terraform module.
- 🤝 **Connect with me on LinkedIn:** [linkedin.com/in/microsoftexpert](https://www.linkedin.com/in/microsoftexpert)
- ☕ **Buy me a coffee:** [buymeacoffee.com/microsoftexpert](https://buymeacoffee.com/microsoftexpert)

Whether it's a star, a professional connection, or a coffee, every gesture helps keep these modules actively maintained and continually improving. Thank you for being part of the community!

---

## 🗺️ Where this fits in the family

```mermaid
flowchart LR
 role["terraform-servicenow-role<br/>roles + ACLs"]
 user["terraform-servicenow-user<br/>users + direct role grants"]
 group["terraform-servicenow-group<br/>groups + members + role grants"]

 role -- "role_sys_id" --> user
 user -- "user_sys_id (member)" --> group
 user -- "sys_id (manager/officer)" --> group

 user -- "sys_id (assignee / requested_for)" --> catalog["terraform-servicenow-service-catalog"]
 user -- "sys_id (assigned_to)" --> business["terraform-servicenow-business-rule<br/>(assignment rules)"]
 user -- "sys_id (recipient)" --> notification["terraform-servicenow-notification"]

 style user fill:#81B5A1,color:#fff
```

`terraform-servicenow-user` **consumes** `role_sys_id` from `terraform-servicenow-role` (for direct grants) and a `manager` `sys_id` from another `terraform-servicenow-user`, and **emits** its `sys_id` for any module that references a person — group memberships (`terraform-servicenow-group`, the preferred RBAC path), assignment references, and audit.

---

## 🧬 What this module builds

```mermaid
flowchart TD
 subgraph inputs[Inputs]
 user_name[user_name]
 meta[optional metadata:<br/>active, name, contact,<br/>org, flags]
 grants[role_grants map]
 end

 this["servicenow_user.this<br/>(sys_user) — keystone"]

 r1["servicenow_user_role.this[k1]<br/>(sys_user_has_role)"]
 r2["servicenow_user_role.this[k2]<br/>(sys_user_has_role)"]
 rn["servicenow_user_role.this[..n]<br/>(sys_user_has_role)"]

 user_name --> this
 meta --> this
 this -->|user.id| r1
 this -->|user.id| r2
 this -->|user.id| rn
 grants -.for_each.-> r1
 grants -.for_each.-> r2
 grants -.for_each.-> rn

 role["terraform-servicenow-role.sys_id"] -.role_sys_id.-> r1
 role -.role_sys_id.-> r2
 role -.role_sys_id.-> rn

 mgr["terraform-servicenow-user.sys_id"] -.manager.-> this

 this --> out1([sys_id / user_name / active output])
 r1 --> out2([role_grant_sys_ids map])
 r2 --> out2
 rn --> out2

 style this fill:#81B5A1,color:#fff
```

| Resource | Backing table | Cardinality | Notes |
|---|---|---|---|
| `servicenow_user.this` | `sys_user` | 1 (keystone) | Named `this`; the role grants reference `this.id`. |
| `servicenow_user_role.this` | `sys_user_has_role` | `for_each var.role_grants` (0..N) | One direct grant per map key; the documented-exception RBAC path. |

---

## ✅ Provider / Versions

| Requirement | Version |
|---|---|
| Terraform | `>= 1.5.0` |
| `tylerhatton/servicenow` | `= 0.11.0` (pinned exactly — pre-1.0) |

> ⚠️ The provider is **pre-1.0**; `providers.tf` pins `= 0.11.0` exactly and the module declares **no `provider {}` block** — the caller configures the instance and basic-auth credentials. A module that configures its own provider cannot be composed.

---

## 🔑 Required ServiceNow Roles

| Role | Required for | Notes |
|---|---|---|
| `user_admin` | Create/manage users (`sys_user`) and direct role grants (`sys_user_has_role`) | Standard for user lifecycle; the narrowest role that works. Least-privilege. |

> ℹ️ Use a **dedicated, least-privilege integration user** — not a personal or all-powerful `admin` login. Scope its roles to exactly what these records require.

---

## 📋 ServiceNow Prerequisites

- **Roles** granted directly must already exist — manage them with `terraform-servicenow-role` and wire `role_sys_id` from its `sys_id`.
- **No application scope:** `sys_user` is **global** — there is no `scope`/application field, so this module exposes no scope variable.
- **SSO / LDAP:** if the instance integrates a directory, confirm whether the user should be sourced from the directory rather than created in Terraform.
- Provider configured by the caller via `SERVICENOW_*` env vars / secret store pointing at a (sub-production) instance.

---

## 📁 Module Structure

```text
terraform-servicenow-user/
├── providers.tf # required_providers (servicenow = 0.11.0); no provider {} block
├── variables.tf # user_name → optional user config → role_grants (child map last)
├── main.tf # servicenow_user.this + servicenow_user_role.this (for_each)
├── outputs.tf # sys_id (primary), user_name, active, role_grant_sys_ids
├── README.md # this file
└── SCOPE.md # in/out-of-scope, consumes/emits, roles, prerequisites, gotchas
```

---

## ⚙️ Quick Start

```hcl
# Caller configures the provider from env / secret store (never inside the module):
# SERVICENOW_INSTANCE_URL, SERVICENOW_USERNAME, SERVICENOW_PASSWORD
provider "servicenow" {}

module "user_casey" {
  source = "git::https://github.com/microsoftexpert/terraform-servicenow-user?ref=v1.0.0"

  user_name  = "casey.wood"
  first_name = "Casey"
  last_name  = "Wood"
  email      = "casey.wood@financialpartners.com"
  title      = "Cloud Infrastructure Engineer"

  # Prefer group membership for routine roles; direct grants are the exception path.
  role_grants = {
    itil = { role_sys_id = module.role_itil.sys_id }
  }
}
```

---

## 🔌 Cross-Module Contract

### Consumes

| Input | Type | Source module |
|---|---|---|
| `role_grants[*].role_sys_id` | `string` | `terraform-servicenow-role.sys_id` — a role granted directly to the user |
| `manager` | `string` | another `terraform-servicenow-user.sys_id` — this user's manager |
| `company` / `department` / `location` | `string` | instance reference records (`core_company` / `cmn_department` / `cmn_location`) by `sys_id` |

### Emits

| Output | Description | Consumed by |
|---|---|---|
| `sys_id` | `sys_id` of the user (instance-specific) | `terraform-servicenow-group` memberships, assignment references, audit |
| `user_name` | The user's login name (natural key) | Lookups, human-readable references |
| `active` | Whether the user is active and able to log in | Conditional wiring, audit |
| `role_grant_sys_ids` | Map of grant key → `sys_id` (`sys_user_has_role`) | Audit, imports |

---

## 📚 Example Library

<details>
<summary><strong>1 · Minimal — user_name only</strong></summary>

```hcl
module "user" {
  source = "git::https://github.com/microsoftexpert/terraform-servicenow-user?ref=v1.0.0"

  user_name = "jordan.rivera"
}
```
</details>

<details>
<summary><strong>2 · Named user with contact details</strong></summary>

```hcl
module "user" {
  source = "git::https://github.com/microsoftexpert/terraform-servicenow-user?ref=v1.0.0"

  user_name  = "jordan.rivera"
  first_name = "Jordan"
  last_name  = "Rivera"
  email      = "jordan.rivera@financialpartners.com"
  title      = "Loan Servicing Analyst"
  phone      = "+1-413-555-0142"
}
```
</details>

<details>
<summary><strong>3 · Staged (inactive) user</strong></summary>

```hcl
module "user" {
  source = "git::https://github.com/microsoftexpert/terraform-servicenow-user?ref=v1.0.0"

  user_name = "fy27.intern"
  active    = false # created but cannot log in until activated
}
```
</details>

<details>
<summary><strong>4 · Org placement — company, department, location</strong></summary>

```hcl
module "user" {
  source = "git::https://github.com/microsoftexpert/terraform-servicenow-user?ref=v1.0.0"

  user_name  = "morgan.diaz"
  first_name = "Morgan"
  last_name  = "Diaz"

  # All three are instance-specific 32-char sys_ids of existing reference records.
  company    = "a1b2c3d4e5f6a7b8c9d0e1f2a3b4c5d6" # core_company
  department = "b2c3d4e5f6a7b8c9d0e1f2a3b4c5d6e7" # cmn_department
  location   = "c3d4e5f6a7b8c9d0e1f2a3b4c5d6e7f8" # cmn_location
}
```
</details>

<details>
<summary><strong>5 · Manager wired from another terraform-servicenow-user</strong></summary>

```hcl
module "user_manager" {
  source    = "git::https://github.com/microsoftexpert/terraform-servicenow-user?ref=v1.0.0"
  user_name = "alex.chen"
}

module "user_report" {
  source = "git::https://github.com/microsoftexpert/terraform-servicenow-user?ref=v1.0.0"

  user_name = "sam.taylor"
  manager   = module.user_manager.sys_id # sys_id of the manager's sys_user record
}
```
</details>

<details>
<summary><strong>6 · Time zone preference</strong></summary>

```hcl
module "user" {
  source = "git::https://github.com/microsoftexpert/terraform-servicenow-user?ref=v1.0.0"

  user_name = "riley.nguyen"
  time_zone = "US/Eastern" # null (default) inherits the instance default
}
```
</details>

<details>
<summary><strong>7 · Locking an account</strong></summary>

```hcl
module "user" {
  source = "git::https://github.com/microsoftexpert/terraform-servicenow-user?ref=v1.0.0"

  user_name  = "former.employee"
  active     = false
  locked_out = true # null (default) inherits the platform default (not locked)
}
```
</details>

<details>
<summary><strong>8 · VIP flag (set deliberately — affects SLA/routing)</strong></summary>

```hcl
module "user" {
  source = "git::https://github.com/microsoftexpert/terraform-servicenow-user?ref=v1.0.0"

  user_name = "exec.sponsor"
  vip       = true # null (default) inherits the platform default (not VIP)
}
```
</details>

<details>
<summary><strong>9 · Force a password reset at next login</strong></summary>

```hcl
module "user" {
  source = "git::https://github.com/microsoftexpert/terraform-servicenow-user?ref=v1.0.0"

  user_name            = "new.hire"
  password_needs_reset = true # governs reset-on-next-login only; no password material is managed here
}
```
</details>

<details>
<summary><strong>10 · A single direct role grant (the documented exception)</strong></summary>

```hcl
module "user" {
  source = "git::https://github.com/microsoftexpert/terraform-servicenow-user?ref=v1.0.0"

  user_name = "break.glass"

  # Direct grants bypass the group RBAC model — use sparingly and document why.
  role_grants = {
    emergency_admin = { role_sys_id = module.role_emergency_admin.sys_id }
  }
}
```
</details>

<details>
<summary><strong>11 · Role grant with optional grant metadata</strong></summary>

```hcl
module "user" {
  source = "git::https://github.com/microsoftexpert/terraform-servicenow-user?ref=v1.0.0"

  user_name = "contractor.svc"

  role_grants = {
    report_user = {
      role_sys_id = module.role_report_user.sys_id
      granted_by  = module.user_manager.sys_id # sys_id of the granting record — null = omit
      inherited   = false                      # a direct grant is NOT inherited — null = provider default
      state       = "active"                   # lifecycle state — null = provider default
    }
  }
}
```
</details>

<details>
<summary><strong>12 · Security / least-privilege variant</strong></summary>

```hcl
# Grant ONLY the narrow role needed, keep the account active deliberately, and
# prefer a group grant where possible. A direct user-role grant is invisible to
# the group review process — keep it minimal and documented.
module "user" {
  source = "git::https://github.com/microsoftexpert/terraform-servicenow-user?ref=v1.0.0"

  user_name  = "pii.reviewer"
  first_name = "PII"
  last_name  = "Reviewer"
  email      = "pii-reviewer@financialpartners.com"

  role_grants = {
    pii_read = { role_sys_id = module.role_pii_read.sys_id } # one narrow role only
  }
}
```
</details>

<details>
<summary><strong>13 · for_each at scale — multiple direct grants from a map</strong></summary>

```hcl
locals {
  emergency_roles = {
    incident_manager = module.role_incident_manager.sys_id
    change_manager   = module.role_change_manager.sys_id
    problem_manager  = module.role_problem_manager.sys_id
  }
}

module "user" {
  source = "git::https://github.com/microsoftexpert/terraform-servicenow-user?ref=v1.0.0"

  user_name   = "oncall.lead"
  role_grants = { for k, id in local.emergency_roles : k => { role_sys_id = id } }
}
```
</details>

<details>
<summary><strong>14 · Integration with <code>terraform-servicenow-role</code></strong></summary>

```hcl
module "role_itil" {
  source = "git::https://github.com/microsoftexpert/terraform-servicenow-role?ref=v1.0.0"
  name   = "itil"
  #...
}

module "user" {
  source = "git::https://github.com/microsoftexpert/terraform-servicenow-user?ref=v1.0.0"

  user_name = "casey.wood"
  role_grants = {
    itil = { role_sys_id = module.role_itil.sys_id }
  }
}
```
</details>

<details>
<summary><strong>15 · End-to-end composition (role → user, group-preferred RBAC) finale</strong></summary>

```hcl
provider "servicenow" {} # configured by the caller from SERVICENOW_* env / secret store

# 1 · Role (terraform-servicenow-role) — the access primitive.
module "role_itil" {
  source = "git::https://github.com/microsoftexpert/terraform-servicenow-role?ref=v1.0.0"
  name   = "itil"
}

# 2 · Manager user (terraform-servicenow-user) — referenced by the report below.
module "user_manager" {
  source     = "git::https://github.com/microsoftexpert/terraform-servicenow-user?ref=v1.0.0"
  user_name  = "alex.chen"
  first_name = "Alex"
  last_name  = "Chen"
  email      = "alex.chen@financialpartners.com"
  title      = "Service Delivery Manager"
}

# 3 · This module — a user with org placement and a single documented direct grant.
module "user_casey" {
  source = "git::https://github.com/microsoftexpert/terraform-servicenow-user?ref=v1.0.0"

  user_name  = "casey.wood"
  first_name = "Casey"
  last_name  = "Wood"
  email      = "casey.wood@financialpartners.com"
  title      = "Cloud Infrastructure Engineer"
  manager    = module.user_manager.sys_id

  role_grants = {
    # Documented exception; the routine path is membership in a terraform-servicenow-group that
    # carries the itil role.
    itil = { role_sys_id = module.role_itil.sys_id }
  }
}

# 4 · Wire the user sys_id onward — e.g. into a group membership (preferred RBAC).
output "casey_sys_id" {
  value = module.user_casey.sys_id
}
```
</details>

---

## 📥 Inputs

**Primary identity**

| Name | Type | Default | Description |
|---|---|---|---|
| `user_name` | `string` | — (required) | Login user name (`sys_user.user_name`); the natural key. There is **no** separate `name` argument. Must be non-empty. |

**Optional user settings**

| Name | Type | Default | Description |
|---|---|---|---|
| `active` | `bool` | `true` | Whether the user is active and able to log in. `false` stages a user without granting login. |
| `first_name` | `string` | `null` | First name. `null` = omit. |
| `last_name` | `string` | `null` | Last name. `null` = omit. |
| `email` | `string` | `null` | Email address. `null` = omit. |
| `title` | `string` | `null` | Business title. `null` = omit. |
| `phone` | `string` | `null` | Business phone number. `null` = omit. |
| `mobile_phone` | `string` | `null` | Mobile phone number. `null` = omit. |
| `company` | `string` | `null` | `sys_id` of the company record (`core_company`). Instance-specific. `null` = omit. |
| `department` | `string` | `null` | `sys_id` of the department record (`cmn_department`). Instance-specific. `null` = omit. |
| `location` | `string` | `null` | `sys_id` of the location record (`cmn_location`). Instance-specific. `null` = omit. |
| `manager` | `string` | `null` | `sys_id` of this user's manager (`sys_user`). Wire from another `terraform-servicenow-user.sys_id`. `null` = omit. |
| `time_zone` | `string` | `null` | Time-zone preference (e.g. `US/Eastern`). `null` = inherit the instance default. Free-form; not constrained. |
| `locked_out` | `bool` | `null` | Whether the account is locked out. `null` = inherit platform default (not locked). |
| `vip` | `bool` | `null` | VIP flag. `null` = inherit platform default (not VIP). Can change SLA/routing — set deliberately. |
| `password_needs_reset` | `bool` | `null` | Force a reset at next login. `null` = inherit platform default. Governs the reset behavior only — **no password material is managed**. |

**Child collection** (keyed `map(object)`, `for_each`)

```hcl
# role_grants — servicenow_user_role (sys_user_has_role)
role_grants = map(object({
  role_sys_id = string           # sys_id of the role — from terraform-servicenow-role.sys_id; 32-char lowercase hex
  granted_by  = optional(string) # sys_id of the granting record — null = omit
  inherited   = optional(bool)   # null = provider default (a direct grant is NOT inherited)
  state       = optional(string) # lifecycle state (typically 'active') — null = provider default
}))
# default {} — no direct role grants managed by this module
```

> ℹ️ `role_grants[*].role_sys_id` is validated against `^[0-9a-f]{32}$` — wire it from `terraform-servicenow-role.sys_id`, not a hand-typed string. Direct grants bypass the `roles → groups → users` model; prefer `terraform-servicenow-group` memberships and reserve direct grants for documented exceptions.

---

## 🧾 Outputs

| Output | Type | Description |
|---|---|---|
| `sys_id` | `string` | **Primary.** `sys_id` of the user (`sys_user`); instance-specific; the cross-module reference and the value `terraform import` needs. |
| `user_name` | `string` | Login user name (natural key). |
| `active` | `bool` | Whether the user is active and able to log in. |
| `role_grant_sys_ids` | `map(string)` | Grant key → `sys_id` (`sys_user_has_role`). Empty `{}` when no direct role grants are managed. |

> ℹ️ No outputs are `sensitive` — this module never handles password material, so there is no secret to emit. `role_grant_sys_ids` is an empty map (not `null`) when the collection is unmanaged.

---

## 🧠 Architecture Notes

- **`sys_id` is instance-specific.** The 32-char `sys_id` differs per instance (dev/test/prod). It is the cross-resource reference type throughout ServiceNow — every consuming module takes a `*_sys_id` input. Never hard-code a `sys_id` from one instance into config targeting another.
- **`user_name` is the natural key — there is no `name`.** `sys_user` keys on `user_name`; the module surfaces it directly and validates it non-empty. Changing it updates the login identity, not a separate display field.
- **No password material, by design.** The provider's write-only `user_password` argument is intentionally **not** exposed. This module manages the identity record and metadata only; passwords are handled out of band per policy. `password_needs_reset` governs only the reset-on-next-login flag, not any secret.
- **Direct grants bypass group RBAC.** `role_grants` create `sys_user_has_role` records directly on the user — invisible to the group-review choke point. They are the documented-exception path; the routine path is membership in a `terraform-servicenow-group` that carries the role.
- **Record ordering is implicit.** Each grant references `servicenow_user.this.id`, so Terraform always creates/updates the user before its role grants — and tears them down in reverse order.
- **`for_each`, never `count`.** `role_grants` is a keyed map so adding/removing one grant does not re-index (and therefore destroy/recreate) the others.
- **Recreate-on-change: `role_grants` map keys, not values.** Renaming a `role_grants` map key destroys and recreates that grant (`sys_user_has_role`) — the key is the stable identity Terraform tracks; keep the key stable and change only the value fields in place.
- **No application scope.** `sys_user` is **global** — the provider exposes no `scope`/application field, so this module has no scope variable.
- **Basic-auth constraint.** The provider authenticates via HTTP basic auth as the integration user; every create/update here is performed as that account and must be within its `user_admin` grant.

---

## 🧱 Design Principles

- **Secrets out of band (secure default).** The write-only `user_password` field is not exposed and no secret-bearing variable or output exists. **Opt-out:** none — passwords are managed outside Terraform by policy.
- **Group-based RBAC preferred (secure default).** Routine role assignment flows through `roles → groups → users` (`terraform-servicenow-group`); `role_grants` here default to `{}` (no direct grants). **Opt-out:** populate `role_grants` for documented exceptions, keeping each least-privilege.
- **Live by default, lock deliberately.** `active` defaults to `true`; `locked_out` defaults to `null` (platform default, not locked). **Opt-out:** `active = false` to stage a user; `locked_out = true` to lock an account.
- **High-impact flags inherit unless set.** `vip` and `password_needs_reset` default to `null` (platform default) so SLA/routing and reset behavior change only when you say so. **Opt-out:** set them explicitly.
- **No credentials, no `instance_url`.** The module declares only `required_providers`; the caller supplies the instance and basic-auth credentials. No connection or secret variables exist here.

---

## 🚀 Runbook

```bash
terraform init -backend=false
terraform validate
terraform fmt -check

# plan/apply require SERVICENOW_* credentials for a (sub-production) instance:
export SERVICENOW_INSTANCE_URL="https://<dev-instance>.service-now.com"
export SERVICENOW_USERNAME="svc_terraform"
export SERVICENOW_PASSWORD="********" # from the secret store; never committed
terraform plan
terraform apply
terraform output sys_id
```

```powershell
# PowerShell equivalent for the credential exports
$env:SERVICENOW_INSTANCE_URL = "https://<dev-instance>.service-now.com"
$env:SERVICENOW_USERNAME = "svc_terraform"
$env:SERVICENOW_PASSWORD = "********"
```

**Importing an existing user:**

```bash
terraform import servicenow_user.this <sys_id>
```

> ⚠️ Always pin the module source with `?ref=v1.0.0` — never a branch. `sys_id` is instance-specific, so import against the instance the `sys_id` came from.

---

## 🧪 Testing

- `terraform init -backend=false && terraform validate` — schema and type checks (no credentials needed).
- `terraform fmt -check` — formatting gate.
- `terraform plan` against a **sub-production** instance with `SERVICENOW_*` set — confirms the user and any direct role grants resolve and that no unexpected destroy/recreate appears.
- CI runs **plan-only**; a human reviews and applies. Identity changes (direct role grants) always get human review.

---

## 💬 Example Output

```text
Apply complete! Resources: 2 added, 0 changed, 0 destroyed.

Outputs:

sys_id = "6816f79cc0a8016401c5a33be04be441"
user_name = "casey.wood"
active = true
role_grant_sys_ids = {
 "itil" = "a8f98bb0eb32010045e1a5115206fe3a"
}
```

---

## 🔍 Troubleshooting

| Symptom | Likely cause | Resolution |
|---|---|---|
| **401 Unauthorized** on plan/apply | `SERVICENOW_*` env vars unset, wrong, or pointing at the wrong instance | Export `SERVICENOW_INSTANCE_URL` / `USERNAME` / `PASSWORD` from the secret store; confirm the integration user's password hasn't rotated. |
| **403 Forbidden** creating the user or a role grant | Integration user lacks `user_admin` | Grant `user_admin` (or the narrowest equivalent) to the integration user. |
| **`user_name must be a non-empty login name`** | `user_name` empty or whitespace | Supply a real login name — `sys_user` has no `name` field; `user_name` is the natural key. |
| **`Each role_grants[*].role_sys_id must be a 32-character lowercase hex sys_id`** | A `role_sys_id` was hand-typed, uppercased, or is a role name | Wire it from `module.<role>.sys_id` — not a literal string. |
| Plan shows a role grant being **destroyed and recreated** when you only renamed it | You changed a `role_grants` **map key** | Keys are stable identities — keep the key, change the value. Renaming a key replaces the record. |
| Looking for a `password` / `user_password` input and not finding one | Passwords are **out of scope by design** | This module manages no secret material; set credentials out of band. `password_needs_reset` only controls the reset-on-next-login flag. |
| A user has a role you didn't expect | The role came from a **group** grant, not this module | Direct grants are only what's in `role_grants`; check `terraform-servicenow-group` membership for transitively-inherited roles. |
| **Import** says no such record / wrong attributes | `sys_id` came from a different instance | `sys_id` is instance-specific — import against the instance that owns the `sys_id`. |
| User created but **can't log in** | `active = false` or `locked_out = true` | Set `active = true`; clear `locked_out`. Also confirm authentication (SSO/LDAP/local) is configured for the account. |

---

## 🔗 Related Docs

- Terraform Registry — `tylerhatton/servicenow` provider (`servicenow_user`, `servicenow_user_role`)
- ServiceNow product docs — User Administration: Users (`sys_user`), User Roles (`sys_user_has_role`)
- ServiceNow product docs — Role-based access control (`roles → groups → users`)
- suite — `terraform-servicenow-role` (roles + ACLs), `terraform-servicenow-group` (groups + members + role grants — the preferred RBAC path)

---

> 💙 *"Infrastructure as Code should be standardized, consistent, and secure."*
