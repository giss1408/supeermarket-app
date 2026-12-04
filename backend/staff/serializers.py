from typing import Any

from django.core.validators import RegexValidator
from django.db import transaction
from drf_spectacular.utils import extend_schema_field
from rest_framework import serializers

from catalog.models import Category, Product, SizeUnit
from offers.models import Flyer, Offer
from stores.models import OpeningHours, Store
from uploads.fields import UploadedImageNameField

MAX_ID = 2**31 - 1


def _unique_for_retailer(serializer: serializers.ModelSerializer, field: str, value: Any) -> Any:
    """Per-retailer uniqueness (the DB constraint is (retailer, field)) as a field error."""
    if value in (None, ""):
        return value
    instance = serializer.instance
    retailer = (
        instance.retailer  # type: ignore[attr-defined]
        if instance is not None
        else serializer.context["request"].user.retailer
    )
    model: Any = serializer.Meta.model  # type: ignore[attr-defined]
    qs = model.objects.filter(retailer=retailer, **{field: value})
    if instance is not None:
        qs = qs.exclude(pk=instance.pk)  # type: ignore[attr-defined]
    if qs.exists():
        name = model._meta.verbose_name
        raise serializers.ValidationError(f"{name} with this {field} already exists.")
    return value


def _restrict_to_caller_retailer_fields(
    serializer: serializers.Serializer, fields: dict[str, Any], lookups: dict[str, str]
) -> None:
    """Limit related fields' choices to the caller's retailer (foreign ids read as unknown)."""
    request = serializer.context.get("request")
    retailer = getattr(getattr(request, "user", None), "retailer", None)
    for name, lookup in lookups.items():
        field = fields[name]
        if retailer is None:
            field.queryset = field.queryset.none()  # fail closed
        else:
            field.queryset = field.queryset.filter(**{lookup: retailer})


class StaffCategorySerializer(serializers.ModelSerializer):
    def validate_slug(self, value: str) -> str:
        return _unique_for_retailer(self, "slug", value)

    class Meta:
        model = Category
        fields = ["id", "name", "slug", "sort_order"]


EAN_SCHEMA = {
    "type": "string",
    "nullable": True,
    "maxLength": 13,
    "description": "8 or 13 digits; empty string or null for none",
}


class _OpaqueValidator:
    """Delegates to a validator; hides its type from schema generation only."""

    def __init__(self, inner: Any) -> None:
        self.inner = inner

    def __call__(self, value: Any) -> None:
        self.inner(value)


class StaffProductSerializer(serializers.ModelSerializer):
    image_name = UploadedImageNameField(source="image")

    def build_standard_field(self, field_name, model_field):
        field_class, field_kwargs = super().build_standard_field(field_name, model_field)
        if field_name == "ean":
            # Schema-only annotation (a plain nullable string for client generators);
            # the field class and its validation are unchanged. The regex validator is
            # wrapped so drf-spectacular does not turn pattern + allow_blank into a oneOf.
            field_kwargs["validators"] = [
                _OpaqueValidator(v) if isinstance(v, RegexValidator) else v
                for v in field_kwargs.get("validators", [])
            ]
            field_class = extend_schema_field(EAN_SCHEMA)(
                type("EanField", (field_class,), {"__module__": __name__})
            )
        return field_class, field_kwargs

    def get_fields(self) -> dict[str, Any]:
        fields = super().get_fields()
        _restrict_to_caller_retailer_fields(self, fields, {"category": "retailer"})
        return fields

    # A plain string for the same reason as the public serializer.
    size_unit = serializers.CharField(required=False, allow_blank=True)

    def validate_ean(self, value: str | None) -> str | None:
        return _unique_for_retailer(self, "ean", value)

    def validate_size_unit(self, value: str) -> str:
        if value and value not in SizeUnit.values:
            allowed = ", ".join(SizeUnit.values)
            raise serializers.ValidationError(f"size_unit must be one of: {allowed}.")
        return value

    def validate(self, attrs: dict[str, Any]) -> dict[str, Any]:
        attrs = super().validate(attrs)
        stored = self.instance
        quantity = attrs.get("size_quantity", getattr(stored, "size_quantity", None))
        unit = attrs.get("size_unit", getattr(stored, "size_unit", ""))
        if quantity is not None and quantity <= 0:
            raise serializers.ValidationError(
                {"size_quantity": ["size_quantity must be greater than zero."]}
            )
        if (quantity is None) != (not unit):
            missing = "size_unit" if not unit else "size_quantity"
            raise serializers.ValidationError(
                {missing: ["Set both size_quantity and size_unit, or neither."]}
            )
        return attrs

    class Meta:
        model = Product
        fields = [
            "id",
            "name",
            "description",
            "category",
            "unit",
            "size_quantity",
            "size_unit",
            "ean",
            "image",
            "image_name",
        ]
        read_only_fields = ["image"]


class OfferFieldsSerializer(serializers.ModelSerializer):
    """Offer fields without the flyer; validates everything the DB constraints enforce."""

    class Meta:
        model = Offer
        fields = [
            "id",
            "product",
            "price",
            "old_price",
            "badge_text",
            "sort_order",
            "valid_from",
            "valid_to",
        ]

    def get_fields(self) -> dict[str, Any]:
        fields = super().get_fields()
        _restrict_to_caller_retailer_fields(self, fields, {"product": "retailer"})
        return fields

    def _current(self, attrs: dict[str, Any], name: str) -> Any:
        if name in attrs:
            return attrs[name]
        return getattr(self.instance, name, None) if self.instance else None

    def validate_price(self, value):
        if value <= 0:
            raise serializers.ValidationError("Price must be greater than 0.")
        return value

    def validate(self, attrs: dict[str, Any]) -> dict[str, Any]:
        price = self._current(attrs, "price")
        old_price = self._current(attrs, "old_price")
        if price is not None and old_price is not None and old_price <= price:
            raise serializers.ValidationError(
                {"old_price": "old_price must be greater than price."}
            )
        start = self._current(attrs, "valid_from")
        end = self._current(attrs, "valid_to")
        if (start is None) != (end is None):
            missing = "valid_to" if start is not None else "valid_from"
            raise serializers.ValidationError(
                {missing: "valid_from and valid_to must be given together."}
            )
        if start is not None and end is not None and start > end:
            raise serializers.ValidationError(
                {"valid_to": "valid_to must not be before valid_from."}
            )
        return attrs


class StaffOfferSerializer(OfferFieldsSerializer):
    def get_fields(self) -> dict[str, Any]:
        fields = super().get_fields()
        _restrict_to_caller_retailer_fields(self, fields, {"flyer": "retailer"})
        return fields

    def validate(self, attrs: dict[str, Any]) -> dict[str, Any]:
        attrs = super().validate(attrs)
        flyer = self._current(attrs, "flyer")
        product = self._current(attrs, "product")
        if flyer is not None and product is not None and product.retailer_id != flyer.retailer_id:
            raise serializers.ValidationError(
                {"product": "Product does not belong to the flyer's retailer."}
            )
        return attrs

    class Meta(OfferFieldsSerializer.Meta):
        fields = ["id", "flyer", *OfferFieldsSerializer.Meta.fields[1:]]


class StaffFlyerListSerializer(serializers.ModelSerializer):
    offer_count = serializers.IntegerField(read_only=True)

    class Meta:
        model = Flyer
        fields = [
            "id",
            "title",
            "valid_from",
            "valid_to",
            "status",
            "cover_image",
            "offer_count",
        ]
        read_only_fields = ["status", "cover_image"]


class StaffFlyerSerializer(serializers.ModelSerializer):
    """Create accepts nested ``offers``; PATCH rejects them (use /staff/offers)."""

    offers = OfferFieldsSerializer(many=True, required=False)
    cover_image_name = UploadedImageNameField(source="cover_image")

    class Meta:
        model = Flyer
        fields = [
            "id",
            "title",
            "valid_from",
            "valid_to",
            "status",
            "cover_image",
            "cover_image_name",
            "offers",
        ]
        read_only_fields = ["status", "cover_image"]

    def validate_offers(self, value):
        if self.instance is not None:
            raise serializers.ValidationError(
                "Offers cannot be changed here; use /api/v1/staff/offers."
            )
        return value

    def validate(self, attrs: dict[str, Any]) -> dict[str, Any]:
        current = self.instance
        start = attrs.get("valid_from", current.valid_from if current else None)
        end = attrs.get("valid_to", current.valid_to if current else None)
        if start and end and start > end:
            raise serializers.ValidationError(
                {"valid_to": "valid_to must not be before valid_from."}
            )
        if current is not None and current.status == Flyer.Status.PUBLISHED:
            errors: dict[str, Any] = {
                name: "Unpublish the flyer before changing its dates."
                for name in ("valid_from", "valid_to")
                if name in attrs and attrs[name] != getattr(current, name)
            }
            if errors:
                raise serializers.ValidationError(errors)
        return attrs

    @transaction.atomic
    def create(self, validated_data: dict[str, Any]) -> Flyer:
        offers = validated_data.pop("offers", [])
        flyer = Flyer.objects.create(**validated_data)
        Offer.objects.bulk_create([Offer(flyer=flyer, **o) for o in offers])
        return flyer


class OpeningHoursWriteSerializer(serializers.Serializer):
    weekday = serializers.IntegerField(min_value=0, max_value=6)
    opens = serializers.TimeField(format="%H:%M")
    closes = serializers.TimeField(format="%H:%M")

    def validate(self, attrs: dict[str, Any]) -> dict[str, Any]:
        if attrs["opens"] >= attrs["closes"]:
            raise serializers.ValidationError({"closes": "closes must be after opens."})
        return attrs


class StaffStoreSerializer(serializers.ModelSerializer):
    opening_hours = OpeningHoursWriteSerializer(many=True, required=False)

    class Meta:
        model = Store
        fields = [
            "id",
            "name",
            "address",
            "city",
            "postcode",
            "latitude",
            "longitude",
            "phone",
            "is_active",
            "opening_hours",
        ]

    def validate_opening_hours(self, value):
        days = [h["weekday"] for h in value]
        if len(days) != len(set(days)):
            raise serializers.ValidationError("Each weekday may appear only once.")
        return value

    @staticmethod
    def _write_hours(store: Store, hours: list[dict[str, Any]]) -> None:
        OpeningHours.objects.bulk_create([OpeningHours(store=store, **h) for h in hours])

    @transaction.atomic
    def create(self, validated_data: dict[str, Any]) -> Store:
        hours = validated_data.pop("opening_hours", [])
        store = Store.objects.create(**validated_data)
        self._write_hours(store, hours)
        return store

    @transaction.atomic
    def update(self, instance: Store, validated_data: dict[str, Any]) -> Store:
        hours = validated_data.pop("opening_hours", None)
        instance = super().update(instance, validated_data)
        if hours is not None:
            instance.opening_hours.all().delete()
            self._write_hours(instance, hours)
        return instance


class FlyerFilterSerializer(serializers.Serializer):
    status = serializers.ChoiceField(choices=Flyer.Status.choices, required=False)


class OfferFilterSerializer(serializers.Serializer):
    flyer = serializers.IntegerField(required=False, min_value=1, max_value=MAX_ID)


class ProductFilterSerializer(serializers.Serializer):
    q = serializers.CharField(required=False)
    category = serializers.IntegerField(required=False, min_value=1, max_value=MAX_ID)


class StoreFilterSerializer(serializers.Serializer):
    q = serializers.CharField(required=False)
    # A real BooleanField treats an absent query param as False (HTML-form semantics).
    is_active = serializers.ChoiceField(choices=["true", "false"], required=False)

    def validate_is_active(self, value: str) -> bool:
        return value == "true"
