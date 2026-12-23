"""Contract gate checks for the shared OpenAPI baseline."""

import json
import re
import unittest
from pathlib import Path

try:
    from jsonschema import Draft202012Validator, FormatChecker, RefResolver
except ImportError:  # pragma: no cover - dev dependency is declared in requirements-dev
    Draft202012Validator = FormatChecker = RefResolver = None

try:
    from openapi_spec_validator import validate_spec
except ImportError:  # pragma: no cover - dev dependency is declared in requirements-dev
    validate_spec = None


REPOSITORY_ROOT = Path(__file__).resolve().parents[2]
OPENAPI_PATH = REPOSITORY_ROOT / "docs" / "api" / "openapi.json"


def load_contract():
    return json.loads(OPENAPI_PATH.read_text(encoding="utf-8"))


def schema_from_ref(contract, reference):
    prefix = "#/components/schemas/"
    if not reference.startswith(prefix):
        raise AssertionError(reference)
    return contract["components"]["schemas"][reference[len(prefix):]]


class OpenApiContractTests(unittest.TestCase):
    @classmethod
    def setUpClass(cls):
        cls.contract = load_contract()

    def test_openapi_document_passes_official_spec_validator(self):
        if validate_spec is None:
            self.skipTest("Install backend/requirements-dev.txt for the OpenAPI 3.1 validator")
        validate_spec(self.contract)

    def test_all_operations_have_unique_ids_and_declared_path_parameters(self):
        operation_ids = []
        operations = 0
        for path, path_item in self.contract["paths"].items():
            expected = set(re.findall(r"\{([^}]+)\}", path))
            for method, operation in path_item.items():
                if method not in {"get", "post", "put", "patch", "delete"}:
                    continue
                operations += 1
                operation_ids.append(operation["operationId"])
                actual = {
                    item["name"]
                    for item in operation["parameters"]
                    if item["in"] == "path"
                }
                self.assertEqual(actual, expected, (method, path))
                self.assertIn("default", operation["responses"])
                self.assertTrue(any(code in operation["responses"] for code in ("200", "201", "202")))
        self.assertEqual(operations, 50)
        self.assertEqual(len(operation_ids), len(set(operation_ids)))

    def test_all_local_schema_references_resolve(self):
        schemas = self.contract["components"]["schemas"]
        references = []

        def visit(node):
            if isinstance(node, dict):
                if "$ref" in node:
                    references.append(node["$ref"])
                for child in node.values():
                    visit(child)
            elif isinstance(node, list):
                for child in node:
                    visit(child)

        visit(self.contract)
        for reference in references:
            if reference.startswith("#/components/schemas/"):
                self.assertIn(reference.rsplit("/", 1)[1], schemas, reference)
            elif reference.startswith("#/components/responses/"):
                self.assertIn(reference.rsplit("/", 1)[1], self.contract["components"]["responses"], reference)
            else:
                self.fail(f"Unsupported or unresolved local reference: {reference}")

    def test_request_and_response_examples_match_json_schemas(self):
        if Draft202012Validator is None:
            self.skipTest("Install backend/requirements-dev.txt for JSON Schema example checks")
        resolver = RefResolver.from_schema(self.contract)
        for path, path_item in self.contract["paths"].items():
            for method, operation in path_item.items():
                if method not in {"get", "post", "put", "patch", "delete"}:
                    continue
                request = operation.get("requestBody")
                if request:
                    media = request["content"]["application/json"]
                    schema = schema_from_ref(self.contract, media["schema"]["$ref"])
                    for example in media["examples"].values():
                        validator = Draft202012Validator(schema, resolver=resolver, format_checker=FormatChecker())
                        self.assertEqual(list(validator.iter_errors(example["value"])), [], (method, path, "request"))

                success = next(
                    response for code, response in operation["responses"].items()
                    if code in {"200", "201", "202"}
                )
                media = success["content"]["application/json"]
                schema = schema_from_ref(self.contract, media["schema"]["$ref"])
                for example in media["examples"].values():
                    validator = Draft202012Validator(schema, resolver=resolver, format_checker=FormatChecker())
                    self.assertEqual(list(validator.iter_errors(example["value"])), [], (method, path, "response"))

    def test_shared_security_pagination_and_error_contracts_are_consistent(self):
        schemas = self.contract["components"]["schemas"]
        self.assertEqual(schemas["ErrorResponse"]["required"], ["error", "meta"])
        self.assertEqual(set(schemas["ErrorResponse"]["properties"]), {"error", "meta"})
        self.assertEqual(schemas["Pagination"]["required"], ["nextCursor", "hasMore"])
        self.assertEqual(self.contract["x-contract-decisions"]["pagination"]["defaultLimit"], 20)
        self.assertEqual(self.contract["x-contract-decisions"]["pagination"]["maximumLimit"], 50)
        decisions = self.contract["x-contract-decisions"]
        self.assertEqual(self.contract["servers"][0]["url"], "/api/v1")
        self.assertIn("24 hours", decisions["idempotency"])
        self.assertIn("same canonical payload", decisions["idempotency"])
        self.assertIn("replays the original outcome", decisions["idempotency"])
        self.assertIn("409 IDEMPOTENCY_KEY_REUSED", decisions["idempotency"])
        self.assertIn("atomically", decisions["idempotency"])
        self.assertIn("expectedVersion", decisions["bookingVersion"])
        self.assertIn("initial Booking creation", decisions["bookingVersion"])
        self.assertIn("atomically", decisions["bookingVersion"])
        self.assertIn("409 VERSION_CONFLICT", decisions["bookingVersion"])
        self.assertIn("VERSION_CONFLICT", schemas["ErrorBody"]["properties"]["code"]["enum"])
        self.assertIn("IDEMPOTENCY_KEY_REUSED", schemas["ErrorBody"]["properties"]["code"]["enum"])

        paginated_operations = 0
        idempotent_operations = 0
        booking_aggregate_mutations = 0
        for path, path_item in self.contract["paths"].items():
            for method, operation in path_item.items():
                if method not in {"get", "post", "put", "patch", "delete"}:
                    continue
                context = (method, path)
                headers = {
                    (parameter["in"], parameter["name"]): parameter
                    for parameter in operation["parameters"]
                }
                self.assertIn(("header", "X-Request-ID"), headers, context)
                self.assertIn("default", operation["responses"], context)

                success = next(
                    operation["responses"][code]
                    for code in ("200", "201", "202")
                    if code in operation["responses"]
                )
                response_schema = schema_from_ref(
                    self.contract,
                    success["content"]["application/json"]["schema"]["$ref"],
                )
                expected_properties = {"data", "meta"}
                if "pagination" in response_schema["properties"]:
                    expected_properties.add("pagination")
                self.assertEqual(set(response_schema["properties"]), expected_properties, context)
                meta_schema = schemas["ResponseMeta"]
                self.assertIn("requestId", meta_schema["required"], context)

                if operation.get("security"):
                    self.assertEqual(operation["security"], [{"FirebaseBearer": []}])
                if operation.get("responses", {}).get("409"):
                    self.assertIn("409", operation["responses"], context)

                if "pagination" in response_schema["properties"]:
                    paginated_operations += 1
                    self.assertEqual(method, "get", context)
                    self.assertIn(("query", "cursor"), headers, context)
                    self.assertIn(("query", "limit"), headers, context)
                    self.assertEqual(
                        response_schema["properties"]["pagination"]["$ref"],
                        "#/components/schemas/Pagination",
                        context,
                    )

                idempotency_key = headers.get(("header", "Idempotency-Key"))
                if idempotency_key:
                    idempotent_operations += 1
                    self.assertTrue(idempotency_key["required"], context)
                    self.assertEqual(idempotency_key["schema"].get("format"), "uuid", context)
                    self.assertIn("24 hours", idempotency_key["description"], context)

                if path.startswith("/bookings/") and method in {"post", "patch", "put", "delete"}:
                    if operation["operationId"] not in {
                        "getBookingPartyDisplayBatch", "sendChatMessage", "publishReview"
                    }:
                        booking_aggregate_mutations += 1
                        request = operation["requestBody"]["content"]["application/json"]["schema"]["$ref"]
                        request_schema = schema_from_ref(self.contract, request)
                        self.assertIn("expectedVersion", request_schema["required"], context)
                        self.assertIn("expectedVersion", request_schema["properties"], context)
                        self.assertIn("409", operation["responses"], context)
                        error_code = schemas["ErrorBody"]["properties"]["code"]["enum"]
                        self.assertIn("VERSION_CONFLICT", error_code, context)

        self.assertGreater(paginated_operations, 0)
        self.assertGreater(idempotent_operations, 0)
        self.assertGreater(booking_aggregate_mutations, 0)

    def test_discovery_and_chat_dtos_omit_private_or_excluded_data(self):
        schemas = self.contract["components"]["schemas"]
        for schema_name in ("ProviderCard", "ProviderDetails"):
            properties = schemas[schema_name]["properties"]
            self.assertNotIn("phoneNumber", properties)
            self.assertNotIn("serviceAddress", properties)
        self.assertNotIn("mediaAssetIds", schemas["Message"]["properties"])
        self.assertNotIn("attachments", schemas["Message"]["properties"])
        direct_read_entries = self.contract["x-direct-read-paths"]
        direct_paths = {item["path"] for item in direct_read_entries}
        self.assertIn("providerDiscoveryEntries/{providerId}_{governorateId}", direct_paths)
        self.assertIn("bookingChats/{bookingId}/messages/{messageId}", direct_paths)
        self.assertNotIn(
            "Booking history",
            {item["purpose"] for item in direct_read_entries},
        )
        self.assertEqual(
            self.contract["paths"]["/bookings/me/history"]["get"]["operationId"],
            "listBookingHistory",
        )
        batch = schemas["BookingPartyDisplayRequest"]["properties"]
        self.assertIn("bookingIds", batch)
        self.assertNotIn("accountIds", batch)

    def test_provider_service_id_equals_provider_id_in_the_mvp_contract(self):
        schemas = self.contract["components"]["schemas"]
        self.assertIn(
            "also providerServiceId",
            schemas["ProviderCard"]["properties"]["providerId"]["description"],
        )
        self.assertIn(
            "also providerServiceId",
            schemas["ProviderDetails"]["properties"]["providerId"]["description"],
        )
        self.assertIn(
            "Must equal providerId",
            schemas["BookingCreate"]["properties"]["providerServiceId"]["description"],
        )
        self.assertIn(
            "providerServiceId equals providerId",
            self.contract["x-contract-decisions"]["providerServiceId"],
        )
        create_example = self.contract["paths"]["/bookings"]["post"]["requestBody"]["content"][
            "application/json"
        ]["examples"]["sample"]["value"]
        self.assertEqual(create_example["providerServiceId"], create_example["providerId"])
        booking_example = self.contract["paths"]["/bookings/{bookingId}"]["get"]["responses"]["200"][
            "content"
        ]["application/json"]["examples"]["sample"]["value"]["data"]
        self.assertEqual(booking_example["providerServiceId"], booking_example["providerId"])

    def test_booking_create_media_asset_is_limited_and_request_scoped(self):
        booking_create = self.contract["components"]["schemas"]["BookingCreate"]
        media_ids = booking_create["properties"]["mediaAssetIds"]
        self.assertEqual(media_ids["maxItems"], 1)
        self.assertTrue(media_ids["uniqueItems"])
        self.assertIn("ready MediaAsset", media_ids["description"])
        self.assertIn("authenticated Customer", media_ids["description"])
        self.assertIn("bookingRequest", media_ids["description"])
        self.assertIn("initialOffer", booking_create["required"])
        self.assertIn("requestedAppointmentAt", booking_create["required"])


if __name__ == "__main__":
    unittest.main()
