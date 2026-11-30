//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//

// ignore_for_file: unused_element
import 'package:json_annotation/json_annotation.dart';

part 'client_config.g.dart';

@JsonSerializable(
  checked: true,
  createToJson: true,
  disallowUnrecognizedKeys: false,
  explicitToJson: true,
)
class ClientConfig {
  /// Returns a new [ClientConfig] instance.
  ClientConfig({
    required this.minBuild,
    required this.updateUrl,
    required this.features,
  });

  @JsonKey(
    name: r'min_build',
    required: true,
    includeIfNull: false,
  )
  final int minBuild;

  @JsonKey(
    name: r'update_url',
    required: true,
    includeIfNull: true,
  )
  final String? updateUrl;

  @JsonKey(
    name: r'features',
    required: true,
    includeIfNull: false,
  )
  final Map<String, bool> features;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is ClientConfig &&
          other.minBuild == minBuild &&
          other.updateUrl == updateUrl &&
          other.features == features;

  @override
  int get hashCode =>
      minBuild.hashCode +
      (updateUrl == null ? 0 : updateUrl.hashCode) +
      features.hashCode;

  factory ClientConfig.fromJson(Map<String, dynamic> json) =>
      _$ClientConfigFromJson(json);

  Map<String, dynamic> toJson() => _$ClientConfigToJson(this);

  @override
  String toString() {
    return toJson().toString();
  }
}
