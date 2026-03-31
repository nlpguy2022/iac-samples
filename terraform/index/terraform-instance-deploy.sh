#!/usr/bin/env bash
set -euo pipefail

# ===== CONFIG =====
TF_DIR="./"     # path to your Terraform code
PLAN_FILE="tfplan"

# ===== AUTH (expects env vars already set in pipeline) =====
#   ARM_CLIENT_ID
#   ARM_CLIENT_SECRET
#   ARM_TENANT_ID
#   ARM_SUBSCRIPTION_ID
# These should be injected as pipeline secrets.

echo "🔑 Using Subscription: ${ARM_SUBSCRIPTION_ID}"

# ===== TERRAFORM WORKFLOW =====
cd "$TF_DIR"

echo "🚀 Terraform Init"
terraform init -backend-config="resource_group_name=rg-tfstate" -backend-config="storage_account_name=st<project>tfstate" -backend-config="container_name=tfstate" -backend-config="key=index.tfstate" -input=false
# terraform init -reconfigure -migrate-state -backend-config="resource_group_name=rg-tfstate" -backend-config="storage_account_name=st<project>tfstate" -backend-config="container_name=tfstate" -backend-config="key=index.tfstate"
# terraform init -reconfigure -backend-config="resource_group_name=rg-tfstate" -backend-config="storage_account_name=st<project>tfstate" -backend-config="container_name=tfstate" -backend-config="key=deploy.tfstate"
# terraform init -migrate-state -backend-config="resource_group_name=rg-tfstate" -backend-config="storage_account_name=st<project>tfstate" -backend-config="container_name=tfstate" -backend-config="key=index.tfstate
echo "📝 Terraform Plan"index-f
# terraform plan -var="project_name=<project>" -var="environment=sandbox" -var="region=southeastasia" -var="latest_instance=0" -out="tfplan"
terraform plan -var="project_name=<project>" -var="environment=sandbox" -var="region=southeastasia" -var="latest_instance=0" -input=true -out="$PLAN_FILE"

if [[ "${APPLY:-false}" == "true" ]]; then
  echo "✅ Terraform Apply"
  terraform apply -var="project_name=<project>" -var="environment=sandbox" -var="region=southeastasia" -var="latest_instance=0" -input=false -auto-approve "$PLAN_FILE"
else
  echo "⚠️ Skipping apply (set APPLY=true to enable)"
fi


# az storage blob list \
#   --account-name st<project>tfstate \
#   --container-name tfstate \
#   --query "[].{name:name}" \
#   -o table
