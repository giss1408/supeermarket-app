"""What the installed app asks at startup (platform/docs/app-config.md)."""

import json

import pytest
from rest_framework.test import APIClient

from common.app_config import parse_app_config, resolve_app_config

NOTHING: dict[str, object] = {"min_build": 0, "update_url": None, "features": {}}
RAW = json.dumps(
    {
        "supermarket": {
            "features": {"card": False},
            "android": {"min_build": 7, "update_url": "https://example.com/get"},
        }
    }
)


def test_empty_blocks_nothing_and_hides_nothing():
    assert resolve_app_config(parse_app_config("  "), "supermarket", "android") == NOTHING


def test_configured_app_and_platform():
    assert resolve_app_config(parse_app_config(RAW), "supermarket", "android") == {
        "min_build": 7,
        "update_url": "https://example.com/get",
        "features": {"card": False},
    }


@pytest.mark.parametrize("app_id, platform", [("other", "android"), ("", "ios")])
def test_unknown_app_gets_the_defaults(app_id, platform):
    assert resolve_app_config(parse_app_config(RAW), app_id, platform) == NOTHING


@pytest.mark.parametrize("platform", ["ios", "web", "features", ""])
def test_switches_apply_without_a_platform_block(platform):
    expected = {**NOTHING, "features": {"card": False}}
    assert resolve_app_config(parse_app_config(RAW), "supermarket", platform) == expected


@pytest.mark.parametrize(
    "raw",
    [
        "{not json",
        "[]",
        '{"supermarket": 1}',
        '{"supermarket": {"andriod": {}}}',
        '{"supermarket": {"android": {"minbuild": 2}}}',
        '{"supermarket": {"android": {"min_build": "2"}}}',
        '{"supermarket": {"android": {"min_build": -1}}}',
        '{"supermarket": {"android": {"min_build": true}}}',
        '{"supermarket": {"android": {"update_url": "http://example.com"}}}',
        '{"supermarket": {"features": {"card": "off"}}}',
        '{"supermarket": {"features": []}}',
    ],
)
def test_a_mistake_is_refused(raw):
    with pytest.raises(ValueError):
        parse_app_config(raw)


def test_endpoint_needs_no_sign_in(settings):
    settings.APP_CONFIG = parse_app_config(RAW)
    client = APIClient()
    client.credentials(HTTP_AUTHORIZATION="Bearer stale-token")
    res = client.get("/api/v1/app-config?app=supermarket&platform=android")
    assert res.status_code == 200
    assert res.json() == {
        "min_build": 7,
        "update_url": "https://example.com/get",
        "features": {"card": False},
    }
    assert client.get("/api/v1/app-config").json() == NOTHING
