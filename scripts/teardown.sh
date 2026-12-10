#!/usr/bin/env bash
# ---------------------------------------------------------------------------
# EEI6369 - AWS Lab Assessment : FinOps cleanup script
# ---------------------------------------------------------------------------
# Deletes every *chargeable* resource created by this lab:
#   - EC2 instance (vehicle-app)  -> also removes its root EBS volume
#   - RDS PostgreSQL instance (vehicle-db, no final snapshot, no backups)
#   - orphaned EBS volumes (safety net)
#   - ECR images (registry storage)
#
# The network layer (VPC, subnets, IGW, route tables, security groups and the
# DB subnet group) costs $0.00 and is intentionally kept so the environment can
# be rebuilt for the live demo. Set DELETE_NETWORK=true to remove it as well.
#
# Usage:
#   ./scripts/teardown.sh                 # chargeable resources only
#   DELETE_NETWORK=true ./scripts/teardown.sh
#
# Requires AWS CLI v2 with credentials that can terminate EC2 / delete RDS.
# ---------------------------------------------------------------------------
set -euo pipefail

REGION="${AWS_REGION:-ap-southeast-2}"
INSTANCE_NAME="${INSTANCE_NAME:-vehicle-app}"
DB_IDENTIFIER="${DB_IDENTIFIER:-vehicle-db}"
ECR_REPO="${ECR_REPO:-vehicle-service-api}"
VPC_NAME="${VPC_NAME:-vehicle-vpc}"
DELETE_NETWORK="${DELETE_NETWORK:-false}"

echo "== FinOps teardown =="
echo "region=$REGION instance=$INSTANCE_NAME rds=$DB_IDENTIFIER ecr=$ECR_REPO"
echo

# 1. EC2 instances (any non-terminated state) -------------------------------
INSTANCE_IDS=$(aws ec2 describe-instances \
  --region "$REGION" \
  --filters "Name=tag:Name,Values=$INSTANCE_NAME" \
            "Name=instance-state-name,Values=pending,running,stopping,stopped" \
  --query "Reservations[].Instances[].InstanceId" \
  --output text)

if [ -n "$INSTANCE_IDS" ] && [ "$INSTANCE_IDS" != "None" ]; then
  # shellcheck disable=SC2086
  echo "[1/4] Terminating EC2 instance(s): $INSTANCE_IDS"
  # shellcheck disable=SC2086
  aws ec2 terminate-instances --region "$REGION" --instance-ids $INSTANCE_IDS >/dev/null
  # shellcheck disable=SC2086
  aws ec2 wait instance-terminated --region "$REGION" --instance-ids $INSTANCE_IDS
  echo "      EC2 terminated (root EBS volume deleted with it)."
else
  echo "[1/4] No running EC2 instance named $INSTANCE_NAME."
fi

# 2. RDS instance -----------------------------------------------------------
if aws rds describe-db-instances --region "$REGION" \
     --db-instance-identifier "$DB_IDENTIFIER" >/dev/null 2>&1; then
  echo "[2/4] Deleting RDS instance: $DB_IDENTIFIER (no final snapshot)"
  aws rds delete-db-instance \
    --region "$REGION" \
    --db-instance-identifier "$DB_IDENTIFIER" \
    --skip-final-snapshot \
    --delete-automated-backups >/dev/null
  aws rds wait db-instance-deleted \
    --region "$REGION" \
    --db-instance-identifier "$DB_IDENTIFIER"
  echo "      RDS deleted."
else
  echo "[2/4] No RDS instance named $DB_IDENTIFIER."
fi

# 3. Orphaned EBS volumes (safety net) --------------------------------------
VOLUME_IDS=$(aws ec2 describe-volumes \
  --region "$REGION" \
  --filters "Name=status,Values=available" \
  --query "Volumes[].VolumeId" \
  --output text)

if [ -n "$VOLUME_IDS" ] && [ "$VOLUME_IDS" != "None" ]; then
  for vol in $VOLUME_IDS; do
    echo "[3/4] Deleting unattached EBS volume: $vol"
    aws ec2 delete-volume --region "$REGION" --volume-id "$vol"
  done
else
  echo "[3/4] No unattached EBS volumes."
fi

# 4. ECR images -------------------------------------------------------------
IMAGE_IDS=$(aws ecr list-images \
  --region "$REGION" \
  --repository-name "$ECR_REPO" \
  --query "imageIds" \
  --output json 2>/dev/null || echo "[]")

if [ "$IMAGE_IDS" != "[]" ] && [ -n "$IMAGE_IDS" ]; then
  echo "[4/4] Deleting images from ECR repository: $ECR_REPO"
  aws ecr batch-delete-image \
    --region "$REGION" \
    --repository-name "$ECR_REPO" \
    --image-ids "$IMAGE_IDS" >/dev/null
  echo "      ECR images deleted (repository kept - free when empty)."
else
  echo "[4/4] ECR repository $ECR_REPO already empty."
fi

# 5. Optional: zero-cost network layer --------------------------------------
if [ "$DELETE_NETWORK" = "true" ]; then
  echo
  echo "[extra] DELETE_NETWORK=true -> removing VPC and its dependencies"

  VPC_ID=$(aws ec2 describe-vpcs \
    --region "$REGION" \
    --filters "Name=tag:Name,Values=$VPC_NAME" \
    --query "Vpcs[0].VpcId" --output text)

  if [ -n "$VPC_ID" ] && [ "$VPC_ID" != "None" ]; then
    for sg in $(aws ec2 describe-security-groups --region "$REGION" \
      --filters "Name=vpc-id,Values=$VPC_ID" \
      --query "SecurityGroups[?GroupName!='default'].GroupId" --output text); do
      aws ec2 delete-security-group --region "$REGION" --group-id "$sg" || true
    done

    for rt in $(aws ec2 describe-route-tables --region "$REGION" \
      --filters "Name=vpc-id,Values=$VPC_ID" \
      --query "RouteTables[?length(Associations[?Main==\`true\`])==\`0\`].RouteTableId" \
      --output text); do
      aws ec2 delete-route-table --region "$REGION" --route-table-id "$rt" || true
    done

    for subnet in $(aws ec2 describe-subnets --region "$REGION" \
      --filters "Name=vpc-id,Values=$VPC_ID" \
      --query "Subnets[].SubnetId" --output text); do
      aws ec2 delete-subnet --region "$REGION" --subnet-id "$subnet" || true
    done

    for igw in $(aws ec2 describe-internet-gateways --region "$REGION" \
      --filters "Name=attachment.vpc-id,Values=$VPC_ID" \
      --query "InternetGateways[].InternetGatewayId" --output text); do
      aws ec2 detach-internet-gateway --region "$REGION" \
        --internet-gateway-id "$igw" --vpc-id "$VPC_ID" || true
      aws ec2 delete-internet-gateway --region "$REGION" \
        --internet-gateway-id "$igw" || true
    done

    aws ec2 delete-vpc --region "$REGION" --vpc-id "$VPC_ID" || true
    echo "      Network layer removed."
  fi

  aws rds delete-db-subnet-group \
    --region "$REGION" \
    --db-subnet-group-name "vehicle-db-subnets" 2>/dev/null || true
fi

echo
echo "Teardown complete. Verify \$0.00 in Billing > Cost Explorer."
