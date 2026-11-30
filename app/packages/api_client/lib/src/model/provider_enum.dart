//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//

// ignore_for_file: unused_element
import 'package:json_annotation/json_annotation.dart';

/// * `wave` - Wave * `orange_money` - Orange Money * `mtn_momo` - MTN MoMo
enum ProviderEnum {
  /// * `wave` - Wave * `orange_money` - Orange Money * `mtn_momo` - MTN MoMo
  @JsonValue(r'wave')
  wave(r'wave'),

  /// * `wave` - Wave * `orange_money` - Orange Money * `mtn_momo` - MTN MoMo
  @JsonValue(r'orange_money')
  orangeMoney(r'orange_money'),

  /// * `wave` - Wave * `orange_money` - Orange Money * `mtn_momo` - MTN MoMo
  @JsonValue(r'mtn_momo')
  mtnMomo(r'mtn_momo'),

  /// * `wave` - Wave * `orange_money` - Orange Money * `mtn_momo` - MTN MoMo
  @JsonValue(r'unknown_default_open_api')
  unknownDefaultOpenApi(r'unknown_default_open_api');

  const ProviderEnum(this.value);

  final String value;

  @override
  String toString() => value;
}
