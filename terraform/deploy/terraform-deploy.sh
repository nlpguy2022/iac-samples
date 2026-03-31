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
terraform init -input=false

echo "📝 Terraform Plan"
terraform plan -input=true -out="$PLAN_FILE"

if [[ "${APPLY:-false}" == "true" ]]; then
  echo "✅ Terraform Apply"
  terraform apply -input=false -auto-approve "$PLAN_FILE"
else
  echo "⚠️ Skipping apply (set APPLY=true to enable)"
fi
