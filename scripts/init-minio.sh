#!/bin/sh
set -eu

: "${MINIO_ENDPOINT:?MINIO_ENDPOINT is required}"
: "${MINIO_ROOT_USER:?MINIO_ROOT_USER is required}"
: "${MINIO_ROOT_PASSWORD:?MINIO_ROOT_PASSWORD is required}"
: "${LANGFUSE_BUCKET:?LANGFUSE_BUCKET is required}"

mc alias set local "$MINIO_ENDPOINT" "$MINIO_ROOT_USER" "$MINIO_ROOT_PASSWORD"
mc mb --ignore-existing "local/$LANGFUSE_BUCKET"
mc anonymous set none "local/$LANGFUSE_BUCKET" || true

echo "MinIO bucket ready: $LANGFUSE_BUCKET"
