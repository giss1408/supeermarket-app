import pytest
from rest_framework.test import APIClient

from tests.factories import PaymentMethodFactory, RetailerFactory

pytestmark = pytest.mark.django_db

URL = "/api/v1/payment-methods"
FIELDS = {
    "retailer_id",
    "retailer_name",
    "provider",
    "phone_number",
    "display_name",
    "instructions",
    "updated_at",
}


def test_public_lists_only_active_methods():
    PaymentMethodFactory(provider="wave")
    PaymentMethodFactory(provider="mtn_momo", phone_number="+2250100000003", is_active=False)
    res = APIClient().get(URL)
    assert res.status_code == 200
    assert [r["provider"] for r in res.json()["results"]] == ["wave"]


def test_public_includes_updated_at():
    method = PaymentMethodFactory()
    row = APIClient().get(URL).json()["results"][0]
    assert row["updated_at"]
    assert row["phone_number"] == method.phone_number


def test_public_exposes_only_declared_fields():
    PaymentMethodFactory(display_name="Wave CI", instructions="Send the total.")
    row = APIClient().get(URL).json()["results"][0]
    assert set(row) == FIELDS
    assert "is_active" not in row
    assert "id" not in row


def test_public_ignores_bad_bearer_token():
    PaymentMethodFactory()
    client = APIClient()
    client.credentials(HTTP_AUTHORIZATION="Bearer not-a-valid-token")
    assert client.get(URL).status_code == 200


def test_public_empty_page():
    res = APIClient().get(URL)
    assert res.status_code == 200
    assert res.json() == {"next": None, "previous": None, "results": []}


def test_public_ordered_by_provider():
    PaymentMethodFactory.create_all()
    providers = [r["provider"] for r in APIClient().get(URL).json()["results"]]
    assert providers == ["mtn_momo", "orange_money", "wave"]


@pytest.mark.parametrize("method", ["post", "put", "patch", "delete"])
def test_public_writes_are_405_in_standard_shape(method):
    res = getattr(APIClient(), method)(URL, {}, format="json")
    assert res.status_code == 405
    assert res.json()["code"] == "method_not_allowed"
    assert set(res.json()) == {"code", "detail", "fields"}


def test_public_names_the_shop_behind_each_number():
    # Two shops use the same provider: the customer must be able to tell their numbers apart.
    a = PaymentMethodFactory(provider="wave", retailer=RetailerFactory(name="Chez Awa"))
    b = PaymentMethodFactory(
        provider="wave",
        phone_number="+2250100000009",
        retailer=RetailerFactory(name="Marché Kofi"),
    )
    rows = APIClient().get(URL).json()["results"]
    assert {(r["retailer_id"], r["retailer_name"], r["phone_number"]) for r in rows} == {
        (a.retailer_id, "Chez Awa", a.phone_number),
        (b.retailer_id, "Marché Kofi", b.phone_number),
    }
