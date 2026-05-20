#!/usr/bin/env bash
set -euo pipefail

REPO_ROOT="$(cd "$(dirname "$0")/.." && pwd)"
PROTO_DIR="$REPO_ROOT/proto"
OUT_DIR="$REPO_ROOT/packages/shared/lib/generated"

mkdir -p "$OUT_DIR"

# Requires: protoc, protoc-gen-dart (dart pub global activate protoc_plugin)
protoc \
  --dart_out="grpc:$OUT_DIR" \
  -I "$PROTO_DIR" \
  "$PROTO_DIR/game.proto"

echo "Proto generation complete: $OUT_DIR"
