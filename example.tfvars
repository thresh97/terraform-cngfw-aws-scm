aws_region     = "us-west-2"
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

# Availability Zone IDs — find these in the AWS console (EC2 → Availability Zones)
az_list = ["usw2-az1", "usw2-az2"]

# AWS accounts permitted to attach VPC endpoints to this firewall
allowlist_accounts = ["111111111111", "222222222222"]

# Link ID from Cloud NGFW console: Integrations → Policy Manager → SCM link
scm_link_id = "xxxxxxxx-xxxx-xxxx-xxxx-xxxxxxxxxxxx"

tags = {
  Environment = "prod"
  ManagedBy   = "terraform"
}
