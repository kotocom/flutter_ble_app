#!/usr/bin/env bash
# Run once from flutter_app/ before flutter run.
# Requires: protoc (apt install protobuf-compiler), dart
set -e
cd "$(dirname "$0")"

dart pub global activate protoc_plugin
mkdir -p lib/src/generated /tmp/pan_grpc_proto

cat > /tmp/pan_grpc_proto/switch.proto << 'PROTO'
syntax = "proto3";
package switch_service;
service Switch { rpc SetState (SetStateRequest) returns (SetStateResponse); }
message SetStateRequest  { bool on            = 1; }
message SetStateResponse { bool current_state = 1; }
PROTO

protoc \
  --dart_out=grpc:lib/src/generated \
  --plugin=protoc-gen-dart="$HOME/.pub-cache/bin/protoc-gen-dart" \
  -I/tmp/pan_grpc_proto \
  /tmp/pan_grpc_proto/switch.proto

rm -rf /tmp/pan_grpc_proto
flutter pub get
echo "Done. Run: flutter run"
