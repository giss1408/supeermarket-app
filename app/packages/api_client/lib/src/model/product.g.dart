// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'product.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

Product _$ProductFromJson(Map<String, dynamic> json) => $checkedCreate(
      'Product',
      json,
      ($checkedConvert) {
        $checkKeys(
          json,
          requiredKeys: const ['id', 'name', 'size_unit', 'category'],
        );
        final val = Product(
          id: $checkedConvert('id', (v) => (v as num).toInt()),
          name: $checkedConvert('name', (v) => v as String),
          description: $checkedConvert('description', (v) => v as String?),
          image: $checkedConvert('image', (v) => v as String?),
          unit: $checkedConvert('unit', (v) => v as String?),
          sizeQuantity: $checkedConvert('size_quantity', (v) => v as String?),
          sizeUnit: $checkedConvert('size_unit', (v) => v as String),
          category: $checkedConvert(
              'category', (v) => Category.fromJson(v as Map<String, dynamic>)),
        );
        return val;
      },
      fieldKeyMap: const {
        'sizeQuantity': 'size_quantity',
        'sizeUnit': 'size_unit'
      },
    );

Map<String, dynamic> _$ProductToJson(Product instance) => <String, dynamic>{
      'id': instance.id,
      'name': instance.name,
      if (instance.description case final value?) 'description': value,
      if (instance.image case final value?) 'image': value,
      if (instance.unit case final value?) 'unit': value,
      if (instance.sizeQuantity case final value?) 'size_quantity': value,
      'size_unit': instance.sizeUnit,
      'category': instance.category.toJson(),
    };
