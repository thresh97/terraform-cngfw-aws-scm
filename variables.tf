variable "aws_region" {
  description = "AWS region where the Cloud NGFW tenant is deployed."
  type        = string
}

variable "aws_account_id" {
  description = "AWS account ID that owns this firewall."
  type        = string
}

variable "create_lfa_role" {
  description = "Set to true to create the Firewall Admin IAM role. Set to false to look up an existing role by lfa_role_name."
  type        = bool
  default     = false
}

variable "lfa_role_name" {
  description = "Name of the Firewall Admin IAM role. Used to look up an existing role (create_lfa_role=false) or to name the newly created role (create_lfa_role=true)."
  type        = string
}


variable "firewall_name" {
  description = "Name of the Cloud NGFW firewall resource."
  type        = string
}

variable "description" {
  description = "Human-readable description for the firewall."
  type        = string
  default     = ""
}

variable "az_list" {
  description = "List of Availability Zone IDs where the firewall will be deployed (e.g. [\"usw2-az1\", \"usw2-az2\"]). Endpoints are added after initial creation once the firewall reaches RUNNING state."
  type        = set(string)
}

variable "scm_link_id" {
  description = "Link ID from the Cloud NGFW console (Integrations → Policy Manager). Binds this firewall to an SCM tenant for policy management instead of a local rulestack."
  type        = string
}

variable "allowlist_accounts" {
  description = "AWS account IDs permitted to attach VPC endpoints to this firewall."
  type        = set(string)
  default     = []
}

variable "tags" {
  description = "Tags applied to all resources."
  type        = map(string)
  default     = {}
}
