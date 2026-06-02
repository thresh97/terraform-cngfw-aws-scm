# terraform-cngfw-scm

> **Lab / Dev / Test use only.** This deployment is provided as-is for exploration and non-production environments. It is not officially supported by Palo Alto Networks. Do not use in production without independent review, hardening, and validation against your organization's requirements. No warranty or support is implied.

Deploys a Palo Alto Networks Cloud NGFW for AWS firewall bound to a **Strata Cloud Manager (SCM)** tenant for policy management. No local rulestack is created — all security policy is authored and pushed from SCM.

## How it works

Cloud NGFW supports three policy management modes: Local RuleStack, Panorama, and SCM. This deployment uses SCM by setting `link_id` on the firewall resource instead of `rulestack`. The `link_id` is obtained from the Cloud NGFW console after linking an SCM tenant as a Policy Manager.

> **SCM folder placement:** Firewalls deployed via this method are placed in the **All Firewalls** folder in SCM. As of June 1, 2026 there is no programmatic mechanism to place an AWS Cloud NGFW resource into a specific SCM folder — this must be done manually in the SCM console after deployment.

## Tenant setup for IaC access

> **Do not use SCM simplified onboarding.** Starting from SCM creates a tenant without going through the Cloud NGFW Tenant console, which means programmatic access can never be enabled — blocking all IaC tooling including this Terraform provider.

The correct path for IaC-capable tenants is:

**Step 1 — Subscribe via AWS Marketplace**

Subscribe to Cloud NGFW for AWS through the AWS Marketplace. This creates a Cloud NGFW tenant and makes the subscribing IAM user the Tenant Admin. Do not initiate this from the SCM console.

**Step 2 — Enable Programmatic Access**

Programmatic access is **off by default**. Enable it in the Cloud NGFW Tenant console:

1. Log in to the [Cloud NGFW Tenant console](https://console.cloudngfw.paloaltonetworks.com)
2. Go to **Tenant → General**
3. Click the **Programmatic Access** slider → **Enable**

Reference: [Enable Programmatic Access](https://docs.paloaltonetworks.com/cloud-ngfw-aws/administration/firewall-as-code/enable-programmatic-access)

**Step 3 — Create the Firewall Admin IAM role**

Create an IAM role in your AWS account that the Terraform runner can assume. The role needs:

- **Permission policy:** `AmazonAPIGatewayInvokeFullAccess`
- **Trust policy** (replace the principal with your Terraform runner's account/role):

```json
{
  "Version": "2012-10-17",
  "Statement": [
    {
      "Effect": "Allow",
      "Principal": {
        "AWS": "arn:aws:iam::111122223333:root"
      },
      "Action": "sts:AssumeRole"
    }
  ]
}
```

- **Tags** — these tell Cloud NGFW what permissions to grant when a JWT is issued for this role:

| Tag Key | Tag Value | Grants |
|---|---|---|
| `CloudNGFWFirewallAdmin` | `Yes` | Create/manage firewalls (`lfa_arn`) |
| `CloudNGFWRulestackAdmin` | `Yes` | Manage local rulestacks (`lra_arn`) |
| `CloudNGFWAccountAdmin` | `Yes` | Onboard AWS accounts |

For this deployment (SCM-managed policy, no local rulestacks) you only need `CloudNGFWFirewallAdmin=Yes`. This module can create this role automatically (`create_lfa_role = true`) or reference an existing one by name (`create_lfa_role = false`).

**Step 4 — Onboard the AWS account via CFT**

Cloud NGFW deploys a CloudFormation stack into the account that creates service roles for the NGFW data plane (endpoint management, logging, monitoring). Run the account onboarding before creating firewall resources — see the [account onboarding guide](https://docs.paloaltonetworks.com/cloud-ngfw-aws/administration/manage-your-cloud-ngfw-tenant/account-onboarding).

## Prerequisites

### 1. Link SCM as a Policy Manager (one-time, in the Cloud NGFW console)

1. Log in to the [Cloud NGFW console](https://console.cloudngfw.paloaltonetworks.com)
2. Go to **Integrations → Policy Manager → Add Policy Manager**
3. Select **Strata Cloud Manager**, name the link, choose your SCM tenant
4. Copy the **Link ID** — this goes into `var.scm_link_id`

> The CSP account must be the same for both SCM and Cloud NGFW.

### 2. Validate programmatic access before running Terraform

The `lfa_arn` is the IAM role you created in **Tenant setup Step 3**. Its ARN follows whatever name you gave the role:

```
arn:aws:iam::<account-id>:role/<role-name>
```

Before running `terraform apply`, verify the role is correctly configured using the included token script. If this succeeds, the Terraform provider will work.

```bash
pip install -r requirements.txt

python3 get_pa_token.py \
  --profile <aws-profile> \
  --region us-west-2 \
  --role-arn arn:aws:iam::<account-id>:role/<role-name> \
  --get-token-url https://api.us-west-2.aws.cloudngfw.paloaltonetworks.com/v1/mgmt/tokens/cloudfirewalladmin
```

A successful response returns a `TokenId` and `SubscriptionKey`. The Terraform provider performs this same STS assume role → SigV4 → token exchange internally on every run.

## Usage

```bash
cp example.tfvars terraform.tfvars
# edit terraform.tfvars with your values

terraform init
terraform plan -var-file=terraform.tfvars
```

**If `create_lfa_role = true`**, the IAM role must exist before the `cloudngfwaws` provider can authenticate. Apply in two steps:

```bash
# Step 1 — create the IAM role
terraform apply -var-file=terraform.tfvars \
  -target=aws_iam_role.lfa \
  -target=aws_iam_role_policy_attachment.lfa

# Step 2 — create the firewall
terraform apply -var-file=terraform.tfvars
```

If `create_lfa_role = false` (using an existing role), a single `terraform apply` is sufficient.

## Deployment

```bash
terraform init
terraform apply -var-file=terraform.tfvars
```

Wait for the firewall to reach `RUNNING` state:

```bash
terraform output firewall_status
```

Once running, the `endpoint_service_name` output is the single reference point that connects this firewall to the rest of your infrastructure. Pass it to whatever manages your VPC endpoints and route tables — whether that is a separate Terraform deployment, another team's automation, or account-level tooling. Any account in `allowlist_accounts` can attach to the service.


## Inputs

| Name | Description | Type | Required |
|---|---|---|---|
| `cngfw_mp_region` | Cloud NGFW tenant management plane region (e.g. `us-west-2`). Tenant-level constant used for JWT auth — does not change per deployment. | `string` | yes |
| `cngfw_region` | Firewall deployment region. Set when deploying into a different region than `cngfw_mp_region`. Omit for same-region deployments. AZ IDs in `az_list` must be in this region. | `string` | no |
| `aws_account_id` | AWS account ID that owns the LFA role and Cloud NGFW tenant | `string` | yes |
| `lfa_role_name` | Name of the Firewall Admin IAM role | `string` | yes |
| `create_lfa_role` | Create the role (`true`) or look up existing (`false`) | `bool` | no (default `false`) |
| `firewall_name` | Firewall name | `string` | yes |
| `az_list` | Availability Zone IDs for firewall deployment. Must be in `cngfw_region` (or `cngfw_mp_region` if `cngfw_region` is not set). Must support AWS GWLB. | `set(string)` | yes |
| `allowlist_accounts` | AWS account IDs permitted to attach VPC endpoints | `set(string)` | no |
| `scm_link_id` | SCM Policy Manager Link ID from Cloud NGFW console. SCM links are global — the same link ID works across all deployment regions. | `string` | yes |
| `description` | Firewall description | `string` | no |
| `tags` | Tags applied to all resources | `map(string)` | no |

## Outputs

| Name | Description |
|---|---|
| `lfa_role_arn` | Firewall Admin IAM role ARN used by the provider |
| `firewall_id` | Cloud NGFW firewall ID |
| `firewall_status` | Current firewall status |
| `endpoint_service_name` | VPC endpoint service name for customer VPC wiring |
| `link_status` | SCM link status |
