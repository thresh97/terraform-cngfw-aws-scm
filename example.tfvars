# Cloud NGFW tenant management plane region. Tenant-level constant — used for
# JWT auth. Set once; does not change per-firewall deployment.
cngfw_mp_region = "us-west-2"

# Firewall deployment region. Set this when deploying into a different region
# than the management plane. Omit (or comment out) for same-region deployments.
# cngfw_region = "eu-west-1"

# AWS account that owns the LFA role and the Cloud NGFW tenant.
aws_account_id = "111111111111"

# --- Firewall Admin IAM role ---
# To use an existing role:
create_lfa_role = false
lfa_role_name   = "CloudNGFW-FirewallAdmin"

# To create a new role (trusts whoever is running Terraform):
# create_lfa_role = true
# lfa_role_name   = "CloudNGFW-FirewallAdmin"

firewall_name = "my-scm-firewall"
description   = "SCM-managed Cloud NGFW"

# Availability Zone IDs where the firewall is deployed. Determines the deployment
# region independently of cngfw_mp_region — the tenant management plane can
# deploy into any supported AWS region. AZ IDs must support AWS GWLB.
# Find AZ IDs in the AWS console: EC2 → Availability Zones (use the ID column,
# not the AZ name — IDs are account-agnostic, e.g. usw2-az1 not us-west-2a).
#   us-west-2:  ["usw2-az1", "usw2-az2"]
#   us-east-1:  ["use1-az1", "use1-az2"]
#   eu-west-1:  ["euw1-az1", "euw1-az3"]
az_list = ["usw2-az1", "usw2-az2"]

# AWS accounts permitted to attach VPC endpoints to this firewall.
allowlist_accounts = ["111111111111", "222222222222"]

# Link ID from Cloud NGFW console: Integrations → Policy Manager → SCM link
scm_link_id = "xxxxxxxx-xxxx-xxxx-xxxx-xxxxxxxxxxxx"

tags = {
  Environment = "prod"
  ManagedBy   = "terraform"
}
