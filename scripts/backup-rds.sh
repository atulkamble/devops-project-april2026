#!/usr/bin/env bash
# ============================================================
# backup-rds.sh — Create RDS manual snapshot with retention
# ============================================================
set -euo pipefail

DB_INSTANCE="${1:-devops-project-dev-db}"
REGION="${AWS_REGION:-us-east-1}"
RETENTION_DAYS="${2:-30}"
TIMESTAMP=$(date +%Y%m%d-%H%M%S)
SNAPSHOT_ID="${DB_INSTANCE}-backup-${TIMESTAMP}"

echo "==> Creating RDS snapshot: ${SNAPSHOT_ID}"
aws rds create-db-snapshot \
  --db-instance-identifier "${DB_INSTANCE}" \
  --db-snapshot-identifier "${SNAPSHOT_ID}" \
  --region "${REGION}"

echo "==> Waiting for snapshot to complete..."
aws rds wait db-snapshot-completed \
  --db-snapshot-identifier "${SNAPSHOT_ID}" \
  --region "${REGION}"
echo "    Snapshot ${SNAPSHOT_ID}: COMPLETED"

# ---- Cleanup old snapshots ----
echo "==> Cleaning up snapshots older than ${RETENTION_DAYS} days..."
CUTOFF=$(date -d "-${RETENTION_DAYS} days" +%Y-%m-%dT%H:%M:%S 2>/dev/null ||
         date -v-"${RETENTION_DAYS}"d +%Y-%m-%dT%H:%M:%S)

OLD_SNAPSHOTS=$(aws rds describe-db-snapshots \
  --db-instance-identifier "${DB_INSTANCE}" \
  --snapshot-type manual \
  --region "${REGION}" \
  --query "DBSnapshots[?SnapshotCreateTime<='${CUTOFF}'].DBSnapshotIdentifier" \
  --output text)

if [ -n "${OLD_SNAPSHOTS}" ] && [ "${OLD_SNAPSHOTS}" != "None" ]; then
  for snap in ${OLD_SNAPSHOTS}; do
    echo "    Deleting old snapshot: ${snap}"
    aws rds delete-db-snapshot \
      --db-snapshot-identifier "${snap}" \
      --region "${REGION}"
  done
else
  echo "    No old snapshots to clean up"
fi

echo ""
echo "==> Backup complete: ${SNAPSHOT_ID}"
