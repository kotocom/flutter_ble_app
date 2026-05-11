// This is a generated file - do not edit.
//
// Generated from switch.proto.

// @dart = 3.3

// ignore_for_file: annotate_overrides, camel_case_types, comment_references
// ignore_for_file: constant_identifier_names
// ignore_for_file: curly_braces_in_flow_control_structures
// ignore_for_file: deprecated_member_use_from_same_package, library_prefixes
// ignore_for_file: non_constant_identifier_names, prefer_relative_imports

import 'dart:async' as $async;
import 'dart:core' as $core;

import 'package:grpc/service_api.dart' as $grpc;
import 'package:protobuf/protobuf.dart' as $pb;

import 'switch.pb.dart' as $0;

export 'switch.pb.dart';

@$pb.GrpcServiceName('switch_service.Switch')
class SwitchClient extends $grpc.Client {
  /// The hostname for this service.
  static const $core.String defaultHost = '';

  /// OAuth scopes needed for the client.
  static const $core.List<$core.String> oauthScopes = [
    '',
  ];

  SwitchClient(super.channel, {super.options, super.interceptors});

  $grpc.ResponseFuture<$0.SetStateResponse> setState(
    $0.SetStateRequest request, {
    $grpc.CallOptions? options,
  }) {
    return $createUnaryCall(_$setState, request, options: options);
  }

  // method descriptors

  static final _$setState =
      $grpc.ClientMethod<$0.SetStateRequest, $0.SetStateResponse>(
          '/switch_service.Switch/SetState',
          ($0.SetStateRequest value) => value.writeToBuffer(),
          $0.SetStateResponse.fromBuffer);
}

@$pb.GrpcServiceName('switch_service.Switch')
abstract class SwitchServiceBase extends $grpc.Service {
  $core.String get $name => 'switch_service.Switch';

  SwitchServiceBase() {
    $addMethod($grpc.ServiceMethod<$0.SetStateRequest, $0.SetStateResponse>(
        'SetState',
        setState_Pre,
        false,
        false,
        ($core.List<$core.int> value) => $0.SetStateRequest.fromBuffer(value),
        ($0.SetStateResponse value) => value.writeToBuffer()));
  }

  $async.Future<$0.SetStateResponse> setState_Pre($grpc.ServiceCall $call,
      $async.Future<$0.SetStateRequest> $request) async {
    return setState($call, await $request);
  }

  $async.Future<$0.SetStateResponse> setState(
      $grpc.ServiceCall call, $0.SetStateRequest request);
}
