import pytest

from tests.factories import CategoryFactory

pytestmark = pytest.mark.django_db


def test_staff_set_both_or_neither(staff_client):
    base = {"name": "Riz", "category": CategoryFactory().id, "unit": "sac"}
    url = "/api/v1/staff/products"
    ok = staff_client.post(url, {**base, "size_quantity": "5", "size_unit": "kg"}, format="json")
    assert ok.status_code == 201, ok.json()
    assert ok.json()["size_unit"] == "kg"
    half = staff_client.post(url, {**base, "name": "Riz 2", "size_quantity": "5"}, format="json")
    assert half.status_code == 400
    assert "size_unit" in half.json()["fields"]
    cleared = staff_client.patch(
        f"{url}/{ok.json()['id']}", {"size_quantity": None, "size_unit": ""}, format="json"
    )
    assert cleared.status_code == 200
    wrong = staff_client.post(
        url, {**base, "name": "Riz 3", "size_quantity": "5", "size_unit": "lb"}, format="json"
    )
    assert wrong.status_code == 400
    assert "size_unit" in wrong.json()["fields"]
