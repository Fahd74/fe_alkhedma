import json

import pytest

from alkhedma_backend import create_app
from alkhedma_backend import reference_data
from alkhedma_backend.config import Config


@pytest.fixture(autouse=True)
def clear_reference_catalogue_cache():
    reference_data.load_reference_catalogue.cache_clear()
    yield
    reference_data.load_reference_catalogue.cache_clear()


def test_loads_expected_canonical_catalogue():
    catalogue = reference_data.load_reference_catalogue()

    assert catalogue.version == 1
    assert len(catalogue.service_categories) == 10
    assert len(catalogue.governorates) == 27
    assert any(item.id == "cat-plumbing" for item in catalogue.service_categories)
    assert any(item.id == "gov-cairo" for item in catalogue.governorates)


def test_rejects_unsupported_catalogue_version(tmp_path, monkeypatch):
    catalogue_path = tmp_path / "catalogue.json"
    catalogue_path.write_text(
        json.dumps({"version": 2, "serviceCategories": [], "governorates": []}),
        encoding="utf-8",
    )
    monkeypatch.setattr(reference_data, "_CATALOGUE_PATH", catalogue_path)

    with pytest.raises(ValueError, match="Unsupported or invalid reference catalogue version"):
        reference_data.load_reference_catalogue()


def test_flask_app_exposes_the_loaded_catalogue():
    class TestConfig(Config):
        LOG_LEVEL = "ERROR"
        AUTH_OTP_SERVICE = object()
        AUTH_ACCOUNT_LOOKUP = object()
        AUTH_PASSWORD_RESET_SERVICE = None
        AUTH_REGISTRATION_SERVICE = None

    app = create_app(TestConfig)

    assert app.extensions["reference_catalogue"].version == 1
