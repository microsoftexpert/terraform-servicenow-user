terraform {
 required_version = ">= 1.5.0"

 required_providers {
 servicenow = {
 source = "tylerhatton/servicenow"
 version = "0.11.0" # pin EXACTLY while the provider is pre-1.0
 }
 }
}

# No provider "servicenow" {} block here by design.
# The root/caller configures the provider (instance URL + basic-auth credentials)
# from environment variables (SERVICENOW_*) or a secret store. A module that
# configures its own provider cannot be composed.
