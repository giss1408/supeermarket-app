//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//

// ignore_for_file: unused_element
import 'package:json_annotation/json_annotation.dart';

part 'staff_product_request.g.dart';

@JsonSerializable(
  checked: true,
  createToJson: true,
  disallowUnrecognizedKeys: false,
  explicitToJson: true,
)
class StaffProductRequest {
  /// Returns a new [StaffProductRequest] instance.
  StaffProductRequest({
    required this.name,
    this.description,
    required this.category,
    this.unit,
    this.sizeQuantity,
    this.sizeUnit,
    this.ean,
    this.imageName,
  });

  @JsonKey(
    name: r'name',
    required: true,
    includeIfNull: false,
  )
  final String name;

  @JsonKey(
    name: r'description',
    required: false,
    includeIfNull: false,
  )
  final String? description;

  @JsonKey(
    name: r'category',
    required: true,
    includeIfNull: false,
  )
  final int category;

  @JsonKey(
    name: r'unit',
    required: false,
    includeIfNull: false,
  )
  final String? unit;

  @JsonKey(
    name: r'size_quantity',
    required: false,
    includeIfNull: false,
  )
  final String? sizeQuantity;

  @JsonKey(
    name: r'size_unit',
    required: false,
    includeIfNull: false,
  )
  final String? sizeUnit;

  /// 8 or 13 digits; empty string or null for none
  @JsonKey(
    name: r'ean',
    required: false,
    includeIfNull: false,
  )
  final String? ean;

  @JsonKey(
    name: r'image_name',
    required: false,
    includeIfNull: false,
  )
  final String? imageName;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is StaffProductRequest &&
          other.name == name &&
          other.description == description &&
          other.category == category &&
          other.unit == unit &&
          other.sizeQuantity == sizeQuantity &&
          other.sizeUnit == sizeUnit &&
          other.ean == ean &&
          other.imageName == imageName;

  @override
  int get hashCode =>
      name.hashCode +
      description.hashCode +
      category.hashCode +
      unit.hashCode +
      (sizeQuantity == null ? 0 : sizeQuantity.hashCode) +
      sizeUnit.hashCode +
      (ean == null ? 0 : ean.hashCode) +
      (imageName == null ? 0 : imageName.hashCode);

  factory StaffProductRequest.fromJson(Map<String, dynamic> json) =>
      _$StaffProductRequestFromJson(json);

  Map<String, dynamic> toJson() => _$StaffProductRequestToJson(this);

  @override
  String toString() {
    return toJson().toString();
  }
}
