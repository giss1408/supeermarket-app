// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'client_config.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

ClientConfig _$ClientConfigFromJson(Map<String, dynamic> json) =>
    $checkedCreate(
      'ClientConfig',
      json,
      ($checkedConvert) {
        $checkKeys(
          json,
          requiredKeys: const ['min_build', 'update_url', 'features'],
        );
        final val = ClientConfig(
          minBuild: $checkedConvert('min_build', (v) => (v as num).toInt()),
          updateUrl: $checkedConvert('update_url', (v) => v as String?),
          features: $checkedConvert(
              'features', (v) => Map<String, bool>.from(v as Map)),
        );
        return val;
      },
      fieldKeyMap: const {'minBuild': 'min_build', 'updateUrl': 'update_url'},
    );

Map<String, dynamic> _$ClientConfigToJson(ClientConfig instance) =>
    <String, dynamic>{
      'min_build': instance.minBuild,
      'update_url': instance.updateUrl,
      'features': instance.features,
    };
