// This is a generated file - do not edit.
//
// Generated from switch.proto.

// @dart = 3.3

// ignore_for_file: annotate_overrides, camel_case_types, comment_references
// ignore_for_file: constant_identifier_names
// ignore_for_file: curly_braces_in_flow_control_structures
// ignore_for_file: deprecated_member_use_from_same_package, library_prefixes
// ignore_for_file: non_constant_identifier_names, prefer_relative_imports

import 'dart:core' as $core;

import 'package:protobuf/protobuf.dart' as $pb;

export 'package:protobuf/protobuf.dart' show GeneratedMessageGenericExtensions;

class SetStateRequest extends $pb.GeneratedMessage {
  factory SetStateRequest({
    $core.bool? on,
  }) {
    final result = create();
    if (on != null) result.on = on;
    return result;
  }

  SetStateRequest._();

  factory SetStateRequest.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      create()..mergeFromBuffer(data, registry);
  factory SetStateRequest.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      create()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'SetStateRequest',
      package: const $pb.PackageName(_omitMessageNames ? '' : 'switch_service'),
      createEmptyInstance: create)
    ..aOB(1, _omitFieldNames ? '' : 'on')
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  SetStateRequest clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  SetStateRequest copyWith(void Function(SetStateRequest) updates) =>
      super.copyWith((message) => updates(message as SetStateRequest))
          as SetStateRequest;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  static SetStateRequest create() => SetStateRequest._();
  @$core.override
  SetStateRequest createEmptyInstance() => create();
  @$core.pragma('dart2js:noInline')
  static SetStateRequest getDefault() => _defaultInstance ??=
      $pb.GeneratedMessage.$_defaultFor<SetStateRequest>(create);
  static SetStateRequest? _defaultInstance;

  @$pb.TagNumber(1)
  $core.bool get on => $_getBF(0);
  @$pb.TagNumber(1)
  set on($core.bool value) => $_setBool(0, value);
  @$pb.TagNumber(1)
  $core.bool hasOn() => $_has(0);
  @$pb.TagNumber(1)
  void clearOn() => $_clearField(1);
}

class SetStateResponse extends $pb.GeneratedMessage {
  factory SetStateResponse({
    $core.bool? currentState,
  }) {
    final result = create();
    if (currentState != null) result.currentState = currentState;
    return result;
  }

  SetStateResponse._();

  factory SetStateResponse.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      create()..mergeFromBuffer(data, registry);
  factory SetStateResponse.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      create()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'SetStateResponse',
      package: const $pb.PackageName(_omitMessageNames ? '' : 'switch_service'),
      createEmptyInstance: create)
    ..aOB(1, _omitFieldNames ? '' : 'currentState')
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  SetStateResponse clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  SetStateResponse copyWith(void Function(SetStateResponse) updates) =>
      super.copyWith((message) => updates(message as SetStateResponse))
          as SetStateResponse;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  static SetStateResponse create() => SetStateResponse._();
  @$core.override
  SetStateResponse createEmptyInstance() => create();
  @$core.pragma('dart2js:noInline')
  static SetStateResponse getDefault() => _defaultInstance ??=
      $pb.GeneratedMessage.$_defaultFor<SetStateResponse>(create);
  static SetStateResponse? _defaultInstance;

  @$pb.TagNumber(1)
  $core.bool get currentState => $_getBF(0);
  @$pb.TagNumber(1)
  set currentState($core.bool value) => $_setBool(0, value);
  @$pb.TagNumber(1)
  $core.bool hasCurrentState() => $_has(0);
  @$pb.TagNumber(1)
  void clearCurrentState() => $_clearField(1);
}

const $core.bool _omitFieldNames =
    $core.bool.fromEnvironment('protobuf.omit_field_names');
const $core.bool _omitMessageNames =
    $core.bool.fromEnvironment('protobuf.omit_message_names');
