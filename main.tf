terraform {
  required_providers {
    aws = {
      source  = "hashicorp/aws"
      version = "~> 5.0"
    }
    cloudngfwaws = {
      source  = "paloaltonetworks/cloudngfwaws"
      version = "~> 4.0"
    }
  }
}

provider "aws" {
  region = var.cngfw_mp_region
}

# The provider authenticates to AWS via STS assume role and retrieves a JWT
# for firewall administration.
provider "cloudngfwaws" {
  region         = local.cngfw_region
  lfa_arn        = local.lfa_arn
  mp_region      = var.cngfw_mp_region
  host           = local.cngfw_host
  v2_host        = local.cngfw_host
  mp_region_host = local.mp_host
}

# ------------------------------------------------------------------
# Firewall Admin IAM role — use existing or create new.
#
# Set create_lfa_role = false to reference an existing role by name.
# Set create_lfa_role = true to create the role. The trust policy
# will trust the identity running Terraform (aws_caller_identity).
#
# When create_lfa_role = true, apply IAM resources first before the
# cloudngfwaws provider can authenticate:
#   terraform apply -target=aws_iam_role.lfa \
#                   -target=aws_iam_role_policy_attachment.lfa
#   terraform apply
# ------------------------------------------------------------------

data "aws_caller_identity" "current" {}

resource "aws_iam_role" "lfa" {
  count = var.create_lfa_role ? 1 : 0
  name  = var.lfa_role_name

  assume_role_policy = jsonencode({
    Version = "2012-10-17"
    Statement = [{
      Effect    = "Allow"
      Principal = { AWS = data.aws_caller_identity.current.arn }
      Action    = "sts:AssumeRole"
    }]
  })

  tags = merge(var.tags, {
    CloudNGFWFirewallAdmin = "Yes"
  })
}

resource "aws_iam_role_policy_attachment" "lfa" {
  count      = var.create_lfa_role ? 1 : 0
  role       = aws_iam_role.lfa[0].name
  policy_arn = "arn:aws:iam::aws:policy/AmazonAPIGatewayInvokeFullAccess"
}

locals {
  lfa_arn     = "arn:aws:iam::${var.aws_account_id}:role/${var.lfa_role_name}"
  cngfw_region = coalesce(var.cngfw_region, var.cngfw_mp_region)
  cngfw_host  = "api.${local.cngfw_region}.aws.cloudngfw.paloaltonetworks.com"
  mp_host     = "api.${var.cngfw_mp_region}.aws.cloudngfw.paloaltonetworks.com"
}

# ------------------------------------------------------------------
# Cloud NGFW resource bound to an SCM tenant via link_id.
#
# Prerequisites (done outside Terraform, in the Cloud NGFW console):
#   1. Integrations → Add Policy Manager → Strata Cloud Manager
#   2. Copy the resulting Link ID into var.scm_link_id
# ------------------------------------------------------------------
resource "cloudngfwaws_ngfw" "this" {
  name        = var.firewall_name
  description = var.description

  az_list = var.az_list

  endpoint_mode                    = "CustomerManaged"
  multi_vpc                        = true
  automatic_upgrade_app_id_version = true
  allowlist_accounts               = var.allowlist_accounts

  # Bind to the SCM tenant instead of a local rulestack.
  # Policy is authored and pushed from Strata Cloud Manager.
  link_id = var.scm_link_id

  tags = var.tags
}

# ------------------------------------------------------------------
# Outputs
# ------------------------------------------------------------------
output "lfa_role_arn" {
  description = "Firewall Admin IAM role ARN used by the provider"
  value       = local.lfa_arn
}

output "firewall_id" {
  description = "Cloud NGFW firewall ID"
  value       = cloudngfwaws_ngfw.this.firewall_id
}

output "firewall_status" {
  description = "Current firewall status"
  value       = cloudngfwaws_ngfw.this.status
}

output "endpoint_service_name" {
  description = "VPC endpoint service name — pass to VPC endpoint deployments in allowlisted accounts"
  value       = cloudngfwaws_ngfw.this.endpoint_service_name
}

output "link_status" {
  description = "SCM link status"
  value       = cloudngfwaws_ngfw.this.link_status
}
