from decimal import Decimal

import pytest
from django.db import IntegrityError, transaction

from tests.factories import ProductFactory

pytestmark = pytest.mark.django_db


@pytest.mark.parametrize("quantity,unit", [(Decimal("500"), ""), (None, "g"), (Decimal("0"), "g")])
def test_the_database_refuses_half_or_empty_sizes(quantity, unit):
    with pytest.raises(IntegrityError), transaction.atomic():
        ProductFactory(size_quantity=quantity, size_unit=unit)


def test_shoppers_see_the_size():
    ProductFactory(size_quantity=Decimal("500"), size_unit="g")
    from catalog.models import Product
    from catalog.serializers import ProductSerializer

    data = ProductSerializer(Product.objects.get()).data
    assert (data["size_quantity"], data["size_unit"]) == ("500.000", "g")
