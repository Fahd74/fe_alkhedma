"""Build the checked-in OpenAPI document from the API contract catalog.

The catalog is deliberately limited to transport rules and approved domain
facts. Feature behavior remains owned by its Backend capability.
"""

from __future__ import annotations

import json
from pathlib import Path


ROOT = Path(__file__).resolve().parents[2]
OUTPUT = ROOT / "docs" / "api" / "openapi.json"
REF = lambda name: {"$ref": f"#/components/schemas/{name}"}


def string(*, minimum=None, maximum=None, fmt=None, enum=None, pattern=None):
    schema = {"type": "string"}
    if minimum is not None:
        schema["minLength"] = minimum
    if maximum is not None:
        schema["maxLength"] = maximum
    if fmt:
        schema["format"] = fmt
    if enum:
        schema["enum"] = enum
    if pattern:
        schema["pattern"] = pattern
    return schema


def integer(*, minimum=None, maximum=None, enum=None):
    schema = {"type": "integer"}
    if minimum is not None:
        schema["minimum"] = minimum
    if maximum is not None:
        schema["maximum"] = maximum
    if enum:
        schema["enum"] = enum
    return schema


def array(items, *, minimum=None, maximum=None, unique=False):
    schema = {"type": "array", "items": items}
    if minimum is not None:
        schema["minItems"] = minimum
    if maximum is not None:
        schema["maxItems"] = maximum
    if unique:
        schema["uniqueItems"] = True
    return schema


def obj(properties, required=(), *, description=None, min_properties=None):
    schema = {
        "type": "object",
        "properties": properties,
        "additionalProperties": False,
    }
    if required:
        schema["required"] = list(required)
    if min_properties is not None:
        schema["minProperties"] = min_properties
    if description:
        schema["description"] = description
    return schema


def envelope(data, *, paginated=False):
    properties = {"data": data, "meta": REF("ResponseMeta")}
    required = ["data", "meta"]
    if paginated:
        properties["pagination"] = REF("Pagination")
        required.append("pagination")
    return obj(properties, required)


def response_schema(name, data, *, paginated=False):
    return envelope(data, paginated=paginated)


def path_params(path):
    names = []
    parts = path.split("/")
    for part in parts:
        if part.startswith("{") and part.endswith("}"):
            names.append(part[1:-1])
    return names


def param(name, schema, description, required=False):
    return {
        "name": name,
        "in": "query",
        "required": required,
        "description": description,
        "schema": schema,
    }


def operation(method, path, operation_id, tag, summary, *, request=None,
              response="Ack", status="200", auth=True, paginated=False,
              idempotency=False,
              query=(), errors=(400, 401, 403, 404, 409, 422, 429, 500, 503),
              description=None):
    parameters = [
        {
            "name": name,
            "in": "path",
            "required": True,
            "schema": string(minimum=1),
        }
        for name in path_params(path)
    ]
    parameters.extend(query)
    parameters.append({
        "name": "X-Request-ID", "in": "header", "required": False,
        "description": "Correlation ID. If omitted, the Backend generates one and returns it as meta.requestId.",
        "schema": string(minimum=1, maximum=128),
    })
    if idempotency:
        parameters.append({
            "name": "Idempotency-Key", "in": "header", "required": True,
            "description": "UUID reused for an explicit retry of the same canonical command; retained for 24 hours.",
            "schema": string(minimum=36, maximum=36, fmt="uuid"),
        })
    result = {
        "operationId": operation_id,
        "tags": [tag],
        "summary": summary,
        "parameters": parameters,
        "responses": {},
    }
    if description:
        result["description"] = description
    if auth:
        result["security"] = [{"FirebaseBearer": []}]
    if request:
        result["requestBody"] = {
            "required": True,
            "content": {"application/json": {
                "schema": REF(request),
                "examples": {"sample": {"summary": "Representative request", "value": REQUEST_EXAMPLES.get(request, {})}},
            }},
        }
    data_schema = {"type": "array", "items": REF(response)} if paginated else REF(response)
    result["responses"][status] = {
        "description": "Successful response",
        "content": {"application/json": {
            "schema": REF(f"{operation_id}Response"),
            "examples": {"sample": {"summary": "Representative response", "value": success_example(response, paginated)}},
        }},
    }
    for code in errors:
        result["responses"][str(code)] = {"$ref": f"#/components/responses/Http{code}Error"}
    result["responses"]["default"] = {"$ref": "#/components/responses/DefaultError"}
    return result, response_schema(
        f"{operation_id}Response", data_schema, paginated=paginated
    )


EMAIL = string(minimum=3, maximum=254, fmt="email")
ID = string(minimum=1, maximum=128)
DATE_TIME = string(fmt="date-time")
PRICE = integer(minimum=30000)
CURSOR = param("cursor", string(minimum=1), "Opaque cursor returned by the previous page.")
LIMIT = param(
    "limit", integer(minimum=1, maximum=50),
    "Page size; defaults to 20 and is capped at 50.",
)


SCHEMAS = {
    "ResponseMeta": obj({"requestId": string(minimum=1)}, ["requestId"]),
    "Pagination": obj({
        "nextCursor": {"type": ["string", "null"]},
        "hasMore": {"type": "boolean"},
    }, ["nextCursor", "hasMore"]),
    "FieldErrors": {
        "type": "object",
        "description": "Map from JSON field path to one or more stable validation codes.",
        "additionalProperties": array(string(minimum=1)),
    },
    "ErrorBody": obj({
        "code": string(enum=["INVALID_REQUEST", "VALIDATION_ERROR", "UNAUTHENTICATED", "FORBIDDEN", "NOT_FOUND", "STATE_CONFLICT", "VERSION_CONFLICT", "IDEMPOTENCY_KEY_REUSED", "DUPLICATE_REVIEW", "RATE_LIMITED", "INTERNAL_ERROR", "SERVICE_UNAVAILABLE"]),
        "message": string(minimum=1),
        "details": obj({
            "fieldErrors": REF("FieldErrors"),
            "expectedVersion": integer(minimum=1),
            "currentVersion": integer(minimum=1),
            "retryAfterSeconds": integer(minimum=1),
        }),
    }, ["code", "message"]),
    "ErrorResponse": obj({"error": REF("ErrorBody"), "meta": REF("ResponseMeta")}, ["error", "meta"]),
    "Ack": obj({"accepted": {"type": "boolean"}}, ["accepted"]),
    "OtpRequest": obj({"email": EMAIL}, ["email"]),
    "RegistrationRequest": obj({
        "verificationCode": string(minimum=6, maximum=6, pattern="^[0-9]{6}$"),
        "fullName": string(minimum=1, maximum=100),
        "role": string(enum=["customer", "provider"]),
        "phoneNumber": string(minimum=1, maximum=32),
        "defaultAddress": REF("Address"),
    }, ["verificationCode", "fullName", "role"],
       description="Email is taken from the Firebase ID Token and must match the OTP challenge. Customer registration requires defaultAddress; Provider registration must omit it. Password and confirmation stay in Firebase Authentication / Flutter.") | {
           "oneOf": [
               {"properties": {"role": {"const": "customer"}}, "required": ["role", "defaultAddress"]},
               {"properties": {"role": {"const": "provider"}}, "required": ["role"], "not": {"required": ["defaultAddress"]}},
           ]
       },
    "PasswordResetRequest": obj({
        "email": EMAIL,
        "verificationCode": string(minimum=6, maximum=6, pattern="^[0-9]{6}$"),
        "newPassword": string(minimum=8, maximum=256),
    }, ["email", "verificationCode", "newPassword"]),
    "Account": obj({
        "accountId": ID, "fullName": string(minimum=1, maximum=100),
        "email": EMAIL, "phoneNumber": string(minimum=1, maximum=32),
        "profilePictureMediaAssetId": ID, "role": string(enum=["customer", "provider"]),
        "status": string(enum=["pendingVerification", "active"]),
        "createdAt": DATE_TIME, "updatedAt": DATE_TIME,
    }, ["accountId", "fullName", "email", "role", "status", "createdAt", "updatedAt"]),
    "AccountPatch": obj({
        "fullName": string(minimum=1, maximum=100),
        "phoneNumber": {"type": ["string", "null"], "maxLength": 32},
        "profilePictureMediaAssetId": {"type": ["string", "null"], "maxLength": 128},
    }, min_properties=1),
    "Address": obj({
        "governorateId": ID, "cityArea": string(minimum=1, maximum=120),
        "street": string(minimum=1, maximum=160),
        "buildingNumber": string(minimum=1, maximum=32),
        "floorApartment": string(maximum=32), "landmark": string(maximum=160),
    }, ["governorateId", "cityArea", "street", "buildingNumber"]),
    "CustomerProfile": obj({
        "defaultAddress": {"oneOf": [REF("Address"), {"type": "null"}]},
    }, ["defaultAddress"]),
    "ProviderProfile": obj({
        "bio": string(maximum=2000), "yearsOfExperience": integer(minimum=0, maximum=80),
    }),
    "ServiceRepresentation": obj({
        "serviceCategoryId": ID, "startingPricePiastres": PRICE,
    }, ["serviceCategoryId", "startingPricePiastres"]),
    "CoverageRepresentation": obj({
        "governorateIds": array(ID, minimum=1, maximum=27, unique=True),
    }, ["governorateIds"]),
    "WorkingPeriod": obj({
        "startTime": string(pattern="^([01][0-9]|2[0-3]):[0-5][0-9]$"),
        "endTime": string(pattern="^([01][0-9]|2[0-3]):[0-5][0-9]$"),
    }, ["startTime", "endTime"]),
    "WorkingDay": obj({
        "weekday": integer(minimum=1, maximum=7),
        "periods": array(REF("WorkingPeriod"), minimum=1),
    }, ["weekday", "periods"]),
    "ScheduleRepresentation": obj({
        "workingDays": array(REF("WorkingDay"), minimum=1, maximum=7, unique=True),
    }, ["workingDays"]),
    "LookupItem": obj({"id": ID, "name": string(minimum=1)}, ["id", "name"]),
    "ProviderCard": obj({
        "providerId": {
            **ID,
            "description": "Provider Account ID; in the MVP this is also providerServiceId.",
        },
        "providerName": string(minimum=1),
        "profilePictureMediaAssetId": {"type": ["string", "null"]},
        "serviceCategory": REF("LookupItem"), "startingPricePiastres": PRICE,
        "averageRating": {"type": ["number", "null"], "minimum": 1, "maximum": 5},
        "reviewCount": integer(minimum=0), "hasReviews": {"type": "boolean"},
    }, ["providerId", "providerName", "serviceCategory", "startingPricePiastres", "reviewCount", "hasReviews"]),
    "ProviderDetails": obj({
        "providerId": {
            **ID,
            "description": "Provider Account ID; in the MVP this is also providerServiceId.",
        },
        "providerName": string(minimum=1),
        "profilePictureMediaAssetId": {"type": ["string", "null"]},
        "bio": {"type": ["string", "null"]},
        "yearsOfExperience": {"type": ["integer", "null"], "minimum": 0, "maximum": 80},
        "service": REF("ServiceRepresentation"),
        "governorates": array(REF("LookupItem")),
        "workingDays": array(REF("WorkingDay")),
        "averageRating": {"type": ["number", "null"], "minimum": 1, "maximum": 5},
        "reviewCount": integer(minimum=0), "hasReviews": {"type": "boolean"},
    }, ["providerId", "providerName", "service", "governorates", "workingDays", "reviewCount", "hasReviews"]),
    "OfferInput": obj({"amountPiastres": integer(minimum=30000), "note": string(maximum=500)}, ["amountPiastres"]),
    "BookingCreate": obj({
        "providerId": {
            **ID,
            "description": "Provider Account ID. For the MVP, it equals providerServiceId.",
        },
        "providerServiceId": {
            **ID,
            "description": "Must equal providerId in the MVP. Backend verifies this mapping and the service's providerAccountId.",
        },
        "problemDescription": string(minimum=1, maximum=1000),
        "mediaAssetIds": {
            **array(ID, maximum=1, unique=True),
            "description": "At most one optional image. The ID must refer to a ready MediaAsset owned by the authenticated Customer and created for purpose bookingRequest.",
        },
        "serviceAddress": REF("Address"), "initialOffer": REF("OfferInput"),
        "requestedAppointmentAt": DATE_TIME,
    }, ["providerId", "providerServiceId", "problemDescription", "initialOffer", "requestedAppointmentAt"], description="For the MVP's one-service-per-provider model, providerServiceId equals providerId. The Backend verifies that mapping and the service's providerAccountId. If serviceAddress is omitted, the current Customer default address is snapshotted. If no usable default exists, the request is rejected."),
    "BookingRequestPatch": obj({
        "expectedVersion": integer(minimum=1),
        "problemDescription": string(minimum=1, maximum=1000),
        "mediaAssetIds": array(ID, maximum=1, unique=True),
        "serviceAddress": REF("Address"), "initialOffer": REF("OfferInput"),
        "requestedAppointmentAt": DATE_TIME,
    }, ["expectedVersion"], description="At least one editable field is also required; only before the Provider's first response.", min_properties=2),
    "BookingAction": obj({"expectedVersion": integer(minimum=1)}, ["expectedVersion"]),
    "RejectAction": obj({
        "expectedVersion": integer(minimum=1),
        "reasonCode": string(enum=["serviceUnavailable", "outsideCoverage", "outsideServiceScope", "scheduleUnavailable", "other"]),
        "details": string(maximum=500),
    }, ["expectedVersion", "reasonCode"], description="Details are accepted only when reasonCode is other.") | {
        "if": {"properties": {"reasonCode": {"const": "other"}}, "required": ["reasonCode"]},
        "then": {},
        "else": {"not": {"required": ["details"]}},
    },
    "CancelAction": obj({
        "expectedVersion": integer(minimum=1),
        "reasonCode": string(enum=["noLongerNeedService", "foundAnotherProvider", "priceUnsuitable", "appointmentUnsuitable", "customerUnableToReceiveProvider", "providerUnableToAttendOrSchedulingConflict", "serviceOutsideOfferedScope", "unableToCompleteService", "emergencyOrPersonalCircumstances", "other"]),
        "details": string(maximum=500),
    }, ["expectedVersion", "reasonCode"]),
    "ExecutionStatusAction": obj({
        "expectedVersion": integer(minimum=1),
        "status": string(enum=["onTheWay", "inProgress", "completed"]),
    }, ["expectedVersion", "status"]),
    "Booking": obj({
        "bookingId": ID, "customerId": ID, "providerId": ID,
        "providerServiceId": ID, "status": string(enum=["pending", "clarification", "accepted", "onTheWay", "inProgress", "completed", "rejected", "cancelled"]),
        "version": integer(minimum=1), "problemDescription": string(minimum=1, maximum=1000),
        "serviceAddress": REF("Address"), "startingPricePiastres": PRICE,
        "agreedPricePiastres": integer(minimum=0),
        "latestProposedPricePiastres": integer(minimum=0),
        "serviceCategory": obj({"id": ID, "name": string(minimum=1, maximum=100)}, ["id", "name"]),
        "requestedAppointmentAt": DATE_TIME,
        "confirmedAppointmentAt": DATE_TIME, "createdAt": DATE_TIME,
        "updatedAt": DATE_TIME, "latestActivityAt": DATE_TIME,
    }, ["bookingId", "customerId", "providerId", "providerServiceId", "status", "version", "problemDescription", "serviceAddress", "startingPricePiastres", "createdAt", "updatedAt", "latestActivityAt"]),
    "BookingPartyDisplayRequest": obj({
        "bookingIds": array(ID, minimum=1, maximum=50, unique=True),
    }, ["bookingIds"]),
    "BookingPartyDisplay": obj({
        "bookingId": ID,
        "counterpartDisplayName": string(minimum=1, maximum=100),
        "counterpartProfilePictureMediaAssetId": {"type": ["string", "null"]},
    }, ["bookingId", "counterpartDisplayName"]),
    "BookingPartyDisplayBatch": array(REF("BookingPartyDisplay"), minimum=1, maximum=50),
    "OfferCreate": obj({"expectedVersion": integer(minimum=1), "amountPiastres": integer(minimum=30000), "note": string(maximum=500)}, ["expectedVersion", "amountPiastres"]),
    "Offer": obj({
        "offerId": ID, "senderRole": string(enum=["customer", "provider"]),
        "amountPiastres": integer(minimum=30000), "note": {"type": ["string", "null"]},
        "status": string(enum=["pending", "accepted", "rejected", "cancelled", "superseded"]),
        "createdAt": DATE_TIME,
    }, ["offerId", "senderRole", "amountPiastres", "status", "createdAt"]),
    "OfferDecision": obj({"expectedVersion": integer(minimum=1)}, ["expectedVersion"]),
    "ClarificationCreate": obj({
        "expectedVersion": integer(minimum=1), "text": string(maximum=1000),
        "mediaAssetIds": array(ID, maximum=3, unique=True),
    }, ["expectedVersion"], description="Text or at least one media asset is required.", min_properties=2) | {
        "anyOf": [{"required": ["text"], "properties": {"text": string(minimum=1, maximum=1000)}}, {"required": ["mediaAssetIds"], "properties": {"mediaAssetIds": array(ID, minimum=1, maximum=3, unique=True)}}]
    },
    "ClarificationResponse": obj({
        "expectedVersion": integer(minimum=1), "text": string(maximum=1000),
        "mediaAssetIds": array(ID, maximum=1, unique=True),
    }, ["expectedVersion"], description="Text or at least one media asset is required.", min_properties=2) | {
        "anyOf": [{"required": ["text"], "properties": {"text": string(minimum=1, maximum=1000)}}, {"required": ["mediaAssetIds"], "properties": {"mediaAssetIds": array(ID, minimum=1, maximum=1, unique=True)}}]
    },
    "Clarification": obj({
        "clarificationId": ID, "text": {"type": ["string", "null"]},
        "mediaAssetIds": array(ID, maximum=3), "status": string(enum=["open", "answered"]),
        "createdAt": DATE_TIME, "responseText": {"type": ["string", "null"]},
        "responseMediaAssetIds": array(ID, maximum=1), "respondedAt": DATE_TIME,
    }, ["clarificationId", "mediaAssetIds", "status", "createdAt"]),
    "AppointmentProposalCreate": obj({
        "expectedVersion": integer(minimum=1), "appointmentAt": DATE_TIME,
    }, ["expectedVersion", "appointmentAt"]),
    "AppointmentDecision": obj({"expectedVersion": integer(minimum=1)}, ["expectedVersion"]),
    "AppointmentProposal": obj({
        "proposalId": ID, "proposedByRole": string(enum=["customer", "provider"]),
        "appointmentAt": DATE_TIME,
        "status": string(enum=["pending", "accepted", "declined", "superseded"]),
        "createdAt": DATE_TIME,
    }, ["proposalId", "proposedByRole", "appointmentAt", "status", "createdAt"]),
    "MessageCreate": obj({"text": string(minimum=1, maximum=1000)}, ["text"]),
    "Message": obj({"messageId": ID, "senderRole": string(enum=["customer", "provider"]), "text": string(minimum=1, maximum=1000), "createdAt": DATE_TIME}, ["messageId", "senderRole", "text", "createdAt"]),
    "ReviewCreate": obj({"rating": integer(minimum=1, maximum=5), "comment": string(maximum=1000)}, ["rating"]),
    "ReviewReplyCreate": obj({"text": string(minimum=1, maximum=1000)}, ["text"]),
    "Review": obj({
        "reviewId": ID, "bookingId": ID, "providerId": ID, "customerDisplayName": string(minimum=1),
        "rating": integer(minimum=1, maximum=5), "comment": {"type": ["string", "null"]},
        "reply": {"oneOf": [obj({"text": string(minimum=1, maximum=1000), "createdAt": DATE_TIME}, ["text", "createdAt"]), {"type": "null"}]},
        "createdAt": DATE_TIME,
    }, ["reviewId", "bookingId", "providerId", "customerDisplayName", "rating", "createdAt"]),
    "MediaUploadCreate": obj({
        "purpose": string(enum=["providerProfilePicture", "customerProfilePicture", "bookingRequest", "bookingClarificationRequest", "bookingClarificationResponse"]),
        "contentType": string(enum=["image/jpeg", "image/png", "image/webp"]),
        "sizeBytes": integer(minimum=1, maximum=5242880),
        "bookingId": ID,
    }, ["purpose", "contentType", "sizeBytes"], description="bookingId is required when purpose is bookingClarificationRequest or bookingClarificationResponse; it is omitted for bookingRequest and either profile-picture purpose. providerProfilePicture requires a Provider account; customerProfilePicture requires a Customer account."),
    "MediaUploadSession": obj({
        "mediaAssetId": ID, "uploadUrl": string(minimum=1, fmt="uri"),
        "expiresAt": DATE_TIME, "requiredHeaders": {"type": "object", "additionalProperties": {"type": "string"}},
    }, ["mediaAssetId", "uploadUrl", "expiresAt"]),
    "MediaComplete": obj({
        "purpose": string(enum=[
            "providerProfilePicture", "customerProfilePicture", "bookingRequest",
            "bookingClarificationRequest", "bookingClarificationResponse",
        ])
    }, ["purpose"]),
    "MediaAsset": obj({
        "mediaAssetId": ID,
        "purpose": string(enum=[
            "providerProfilePicture", "customerProfilePicture", "bookingRequest",
            "bookingClarificationRequest", "bookingClarificationResponse",
        ]),
        "contentType": string(enum=["image/jpeg", "image/png", "image/webp"]),
        "sizeBytes": integer(minimum=1, maximum=5242880),
        "status": string(enum=["ready"]),
    }, ["mediaAssetId", "purpose", "contentType", "sizeBytes", "status"]),
    "MediaDownload": obj({"downloadUrl": string(minimum=1, fmt="uri"), "expiresAt": DATE_TIME}, ["downloadUrl", "expiresAt"]),
    "DeviceRegistration": obj({"fcmToken": string(minimum=1, maximum=4096)}, ["fcmToken"]),
    "DeviceStatus": obj({"deviceId": ID, "active": {"type": "boolean"}}, ["deviceId", "active"]),
}

REQUEST_EXAMPLES = {
    "OtpRequest": {"email": "customer@example.com"},
    "RegistrationRequest": {"verificationCode": "123456", "fullName": "Mona Hassan", "role": "customer", "defaultAddress": {"governorateId": "gov-cairo", "cityArea": "Nasr City", "street": "Example Street", "buildingNumber": "12"}},
    "PasswordResetRequest": {"email": "customer@example.com", "verificationCode": "123456", "newPassword": "a-long-password-of-at-least-eight-characters"},
    "AccountPatch": {"fullName": "Mona Hassan"},
    "CustomerProfilePatch": {"defaultAddress": {"governorateId": "gov-cairo", "cityArea": "Nasr City", "street": "Example Street", "buildingNumber": "12"}},
    "ProviderProfilePatch": {"bio": "Home service professional", "yearsOfExperience": 5},
    "RoleProfilePatch": {"defaultAddress": {"governorateId": "gov-cairo", "cityArea": "Nasr City", "street": "Example Street", "buildingNumber": "12"}},
    "ServiceRepresentation": {"serviceCategoryId": "cat-plumbing", "startingPricePiastres": 30000},
    "CoverageRepresentation": {"governorateIds": ["gov-cairo"]},
    "ScheduleRepresentation": {"workingDays": [{"weekday": 1, "periods": [{"startTime": "09:00", "endTime": "17:00"}]}]},
    "BookingCreate": {"providerId": "provider-1", "providerServiceId": "provider-1", "problemDescription": "Repair a leaking kitchen tap", "mediaAssetIds": [], "serviceAddress": {"governorateId": "gov-cairo", "cityArea": "Nasr City", "street": "Example Street", "buildingNumber": "12"}, "initialOffer": {"amountPiastres": 30000}, "requestedAppointmentAt": "2026-12-10T09:00:00Z"},
    "BookingPartyDisplayRequest": {"bookingIds": ["booking-1", "booking-2"]},
    "BookingRequestPatch": {"expectedVersion": 1, "problemDescription": "Updated issue description"},
    "CancelAction": {"expectedVersion": 1, "reasonCode": "noLongerNeedService", "details": "Plans changed"},
    "RejectAction": {"expectedVersion": 1, "reasonCode": "outsideCoverage"},
    "ExecutionStatusAction": {"expectedVersion": 1, "status": "inProgress"},
    "OfferCreate": {"expectedVersion": 1, "amountPiastres": 35000, "note": "Includes required materials"},
    "OfferDecision": {"expectedVersion": 1},
    "ClarificationCreate": {"expectedVersion": 1, "text": "Please provide a closer photo."},
    "ClarificationResponse": {"expectedVersion": 1, "text": "Here is the requested information."},
    "AppointmentProposalCreate": {"expectedVersion": 1, "appointmentAt": "2026-12-11T10:00:00Z"},
    "AppointmentDecision": {"expectedVersion": 1},
    "MessageCreate": {"text": "I will arrive at the agreed time."},
    "ReviewCreate": {"rating": 5, "comment": "Excellent service."},
    "ReviewReplyCreate": {"text": "Thank you for your review."},
    "MediaUploadCreate": {"purpose": "bookingRequest", "contentType": "image/jpeg", "sizeBytes": 1200000},
    "MediaComplete": {"purpose": "bookingRequest"},
    "DeviceRegistration": {"fcmToken": "example-fcm-token"},
}

ERROR_EXAMPLE = {
    "error": {"code": "VALIDATION_ERROR", "message": "One or more fields are invalid.", "details": {"fieldErrors": {"requestedAppointmentAt": ["MUST_BE_FUTURE"]}}},
    "meta": {"requestId": "req-example-001"},
}

RESPONSE_EXAMPLES = {
    "Ack": {"accepted": True},
    "Account": {"accountId": "account-1", "fullName": "Mona Hassan", "email": "customer@example.com", "role": "customer", "status": "active", "createdAt": "2026-12-08T10:00:00Z", "updatedAt": "2026-12-08T10:00:00Z"},
    "RoleProfile": {"defaultAddress": {"governorateId": "gov-cairo", "cityArea": "Nasr City", "street": "Example Street", "buildingNumber": "12"}},
    "ServiceRepresentation": {"serviceCategoryId": "cat-plumbing", "startingPricePiastres": 30000},
    "CoverageRepresentation": {"governorateIds": ["gov-cairo"]},
    "ScheduleRepresentation": {"workingDays": [{"weekday": 1, "periods": [{"startTime": "09:00", "endTime": "17:00"}]}]},
    "LookupItem": {"id": "gov-cairo", "name": "Cairo"},
    "ProviderCard": {"providerId": "provider-1", "providerName": "Ahmed Ali", "serviceCategory": {"id": "cat-plumbing", "name": "Plumbing"}, "startingPricePiastres": 30000, "reviewCount": 0, "hasReviews": False},
    "ProviderDetails": {"providerId": "provider-1", "providerName": "Ahmed Ali", "service": {"serviceCategoryId": "cat-plumbing", "startingPricePiastres": 30000}, "governorates": [{"id": "gov-cairo", "name": "Cairo"}], "workingDays": [{"weekday": 1, "periods": [{"startTime": "09:00", "endTime": "17:00"}]}], "reviewCount": 0, "hasReviews": False},
    "Booking": {"bookingId": "booking-1", "customerId": "customer-1", "providerId": "provider-1", "providerServiceId": "provider-1", "status": "pending", "version": 1, "problemDescription": "Repair a leaking kitchen tap", "serviceAddress": {"governorateId": "gov-cairo", "cityArea": "Nasr City", "street": "Example Street", "buildingNumber": "12"}, "startingPricePiastres": 30000, "createdAt": "2026-12-08T10:00:00Z", "updatedAt": "2026-12-08T10:00:00Z", "latestActivityAt": "2026-12-08T10:00:00Z"},
    "BookingPartyDisplayBatch": [{"bookingId": "booking-1", "counterpartDisplayName": "Ahmed Ali", "counterpartProfilePictureMediaAssetId": "media-profile-1"}],
    "Offer": {"offerId": "offer-1", "senderRole": "customer", "amountPiastres": 30000, "status": "pending", "createdAt": "2026-12-08T10:00:00Z"},
    "Clarification": {"clarificationId": "clarification-1", "mediaAssetIds": [], "status": "open", "createdAt": "2026-12-08T10:00:00Z"},
    "AppointmentProposal": {"proposalId": "proposal-1", "proposedByRole": "provider", "appointmentAt": "2026-12-10T09:00:00Z", "status": "pending", "createdAt": "2026-12-08T10:00:00Z"},
    "Message": {"messageId": "message-1", "senderRole": "customer", "text": "I will be available.", "createdAt": "2026-12-08T10:00:00Z"},
    "Review": {"reviewId": "review-1", "bookingId": "booking-1", "providerId": "provider-1", "customerDisplayName": "Mona H.", "rating": 5, "createdAt": "2026-12-08T10:00:00Z"},
    "MediaUploadSession": {"mediaAssetId": "media-1", "uploadUrl": "https://storage.example.invalid/signed-upload", "expiresAt": "2026-12-08T10:15:00Z", "requiredHeaders": {"content-type": "image/jpeg"}},
    "MediaAsset": {"mediaAssetId": "media-1", "purpose": "bookingRequest", "contentType": "image/jpeg", "sizeBytes": 1200000, "status": "ready"},
    "MediaDownload": {"downloadUrl": "https://storage.example.invalid/signed-download", "expiresAt": "2026-12-08T10:15:00Z"},
    "DeviceStatus": {"deviceId": "device-1", "active": True},
}


def success_example(response, paginated):
    data = RESPONSE_EXAMPLES[response]
    if paginated:
        data = [data]
    result = {"data": data, "meta": {"requestId": "req-example-001"}}
    if paginated:
        result["pagination"] = {"nextCursor": None, "hasMore": False}
    return result


def standard_error_responses():
    descriptions = {
        400: "Malformed request",
        401: "Missing, invalid, or expired identity token",
        403: "Actor is not permitted to perform this operation",
        404: "Resource is unavailable to this actor",
        409: "Idempotency, version, duplicate, or current-state conflict",
        422: "Field or domain validation failed",
        429: "Rate limit exceeded",
        500: "Unexpected server error",
        503: "Required dependency is temporarily unavailable",
    }
    responses = {}
    for code, description in descriptions.items():
        response = {
            "description": description,
            "content": {"application/json": {
                "schema": REF("ErrorResponse"),
                "examples": {"validation": {"summary": "Field validation error", "value": ERROR_EXAMPLE}},
            }},
        }
        if code == 429:
            response["headers"] = {
                "Retry-After": {
                    "description": "Seconds until a rate-limited operation may be attempted again.",
                    "schema": integer(minimum=1),
                }
            }
        responses[f"Http{code}Error"] = response
    responses["DefaultError"] = {
        "description": "Unclassified error using the standard error envelope",
        "content": {"application/json": {
            "schema": REF("ErrorResponse"),
            "examples": {"validation": {"summary": "Field validation error", "value": ERROR_EXAMPLE}},
        }},
    }
    return responses


def build():
    operations = {}

    def add(method, path, operation_id, tag, summary, **kwargs):
        kwargs["idempotency"] = operation_id in {
            "registerAccount", "resetPassword", "createBooking", "editBookingRequest",
            "rejectBooking", "cancelBooking", "transitionBookingStatus", "createOffer",
            "acceptOffer", "rejectOffer", "createClarification", "respondToClarification",
            "createAppointmentProposal", "acceptAppointmentProposal",
            "declineAppointmentProposal", "sendChatMessage", "publishReview",
            "publishReviewReply", "createMediaUploadSession", "completeMediaUpload",
        }
        operation_item, wrapper = operation(method, path, operation_id, tag, summary, **kwargs)
        operations.setdefault(path, {})[method.lower()] = operation_item
        SCHEMAS[f"{operation_id}Response"] = wrapper

    add("POST", "/auth/registration-otp", "requestRegistrationOtp", "Authentication", "Request email verification code", request="OtpRequest", response="Ack", auth=False, status="202", errors=(400, 422, 429, 500, 503), description="Returns the same accepted response whether or not the email is eligible, to prevent account enumeration. The six-digit code is valid for five minutes; resend is available after 60 seconds, with at most five sends per hour per email and purpose.")
    add("POST", "/auth/register", "registerAccount", "Authentication", "Verify email and create the application account", request="RegistrationRequest", response="Account", status="201", errors=(400, 401, 409, 422, 429, 500, 503), description="Requires a Firebase ID Token for the just-created Firebase identity. Flask verifies the email OTP before creating the UserAccount and exactly one role profile; the new application account is active only after OTP success. The optional phone number is contact data only. Password and confirmation stay in Firebase Authentication / Flutter.")
    add("POST", "/auth/password-reset-otp", "requestPasswordResetOtp", "Authentication", "Request password reset code", request="OtpRequest", response="Ack", auth=False, status="202", errors=(400, 422, 429, 500, 503), description="Returns the same accepted response regardless of account existence. The reset purpose is separate from email verification.")
    add("POST", "/auth/password-reset", "resetPassword", "Authentication", "Verify reset code and set a new password", request="PasswordResetRequest", response="Ack", auth=False, errors=(400, 409, 422, 429, 500, 503))
    add("GET", "/accounts/me", "getMyAccount", "Accounts", "Read the authenticated account", response="Account")
    add("PATCH", "/accounts/me", "patchMyAccount", "Accounts", "Update permitted shared account fields", request="AccountPatch", response="Account", errors=(400, 401, 403, 404, 422, 429, 500, 503))
    add("GET", "/accounts/me/profile", "getMyProfile", "Accounts", "Read the authenticated role profile", response="RoleProfile")
    add("PATCH", "/accounts/me/profile", "patchMyProfile", "Accounts", "Update permitted fields on the authenticated role profile", request="RoleProfilePatch", response="RoleProfile", errors=(400, 401, 403, 404, 422, 429, 500, 503))
    add("GET", "/provider-services/me", "getMyService", "Provider Management", "Read the provider service", response="ServiceRepresentation")
    add("PUT", "/provider-services/me", "replaceMyService", "Provider Management", "Create or replace the provider service", request="ServiceRepresentation", response="ServiceRepresentation", errors=(400, 401, 403, 409, 422, 429, 500, 503))
    add("GET", "/provider-coverage/me", "getMyCoverage", "Provider Management", "Read covered governorates", response="CoverageRepresentation")
    add("PUT", "/provider-coverage/me", "replaceMyCoverage", "Provider Management", "Replace covered governorates", request="CoverageRepresentation", response="CoverageRepresentation", errors=(400, 401, 403, 409, 422, 429, 500, 503))
    add("GET", "/provider-schedule/me", "getMySchedule", "Provider Management", "Read the working schedule", response="ScheduleRepresentation")
    add("PUT", "/provider-schedule/me", "replaceMySchedule", "Provider Management", "Replace the working schedule", request="ScheduleRepresentation", response="ScheduleRepresentation", errors=(400, 401, 403, 409, 422, 429, 500, 503))
    add("GET", "/discovery/providers", "searchProviders", "Discovery", "Search providers", response="ProviderCard", paginated=True, query=(param("governorateId", ID, "Required governorate filter.", True), param("serviceCategoryId", ID, "Optional service category filter."), param("name", string(minimum=1, maximum=100), "Optional provider-name search; matches the start of any word in the name or the start of the full name."), param("sortBy", string(enum=["rating", "startingPrice"]), "Sort key; defaults to rating."), CURSOR, LIMIT), errors=(400, 401, 422, 429, 500, 503), description="Filters combine with AND. Geographic filtering is governorate-only. Rating sort puts providers without reviews last; ties use stable provider ID order. The client may use the approved Firestore read path only after the Security Gate passes.")
    add("GET", "/discovery/providers/{providerId}", "getProviderDetails", "Discovery", "Read provider details", response="ProviderDetails", errors=(400, 401, 404, 429, 500, 503))
    add("GET", "/discovery/service-categories", "listServiceCategories", "Discovery", "List fixed service categories", response="LookupItem", paginated=True, query=(CURSOR, LIMIT), errors=(400, 401, 429, 500, 503))
    add("GET", "/discovery/governorates", "listGovernorates", "Discovery", "List governorates", response="LookupItem", paginated=True, query=(CURSOR, LIMIT), errors=(400, 401, 429, 500, 503))
    add("POST", "/bookings", "createBooking", "Booking", "Create a booking request", request="BookingCreate", response="Booking", status="201", errors=(400, 401, 403, 404, 409, 422, 429, 500, 503), description="Requires Idempotency-Key. The server revalidates provider service, governorate coverage, schedule and starting price and creates Booking, first offer, requested appointment and address/service snapshots atomically.")
    add("GET", "/bookings/{bookingId}", "getBooking", "Booking", "Read booking details", response="Booking", errors=(400, 401, 403, 404, 429, 500, 503))
    add("POST", "/bookings/party-display/batch", "getBookingPartyDisplayBatch", "Booking", "Resolve counterpart display fields for participant bookings", request="BookingPartyDisplayRequest", response="BookingPartyDisplayBatch", errors=(400, 401, 403, 404, 422, 429, 500, 503), description="Accepts Booking IDs only, verifies that the caller participates in every Booking, returns only the current counterpart display name and profile-picture reference, preserves input order, and fails the whole batch if any Booking is missing or inaccessible.")
    add("PATCH", "/bookings/{bookingId}/request", "editBookingRequest", "Booking", "Edit the request before the first provider response", request="BookingRequestPatch", response="Booking", errors=(400, 401, 403, 404, 409, 422, 429, 500, 503), description="Requires Idempotency-Key and expectedVersion. Only the listed editable request fields are accepted.")
    add("GET", "/bookings/me/active", "listActiveBookings", "Booking", "List active bookings or provider requests", response="Booking", paginated=True, query=(CURSOR, LIMIT), errors=(400, 401, 403, 429, 500, 503), description="Role-scoped: Customer active bookings, or Provider Pending/Clarification requests. Results use latest activity descending, then stable Booking ID.")
    add("GET", "/bookings/me/history", "listBookingHistory", "Booking", "List terminal booking history", response="Booking", paginated=True, query=(CURSOR, LIMIT, param("status", string(enum=["completed", "cancelled", "rejected"]), "Optional terminal-status filter.")), errors=(400, 401, 403, 422, 429, 500, 503), description="Participant-scoped terminal bookings, ordered by most recent service appointment, then stable Booking ID.")
    add("GET", "/bookings/me/schedule", "listProviderScheduleBookings", "Booking", "List provider bookings for a calendar month", response="Booking", paginated=True, query=(param("month", string(pattern="^[0-9]{4}-(0[1-9]|1[0-2])$"), "Calendar month in YYYY-MM format.", True), CURSOR, LIMIT), errors=(400, 401, 403, 422, 429, 500, 503), description="Provider-only Accepted/On The Way/In Progress bookings, ordered by confirmed appointment ascending, then stable Booking ID.")
    add("POST", "/bookings/{bookingId}/reject", "rejectBooking", "Booking", "Reject a pending booking", request="RejectAction", response="Booking", errors=(400, 401, 403, 404, 409, 422, 429, 500, 503))
    add("POST", "/bookings/{bookingId}/cancel", "cancelBooking", "Booking", "Cancel a booking when permitted", request="CancelAction", response="Booking", errors=(400, 401, 403, 404, 409, 422, 429, 500, 503))
    add("POST", "/bookings/{bookingId}/status-transitions", "transitionBookingStatus", "Booking", "Update service execution status", request="ExecutionStatusAction", response="Booking", errors=(400, 401, 403, 404, 409, 422, 429, 500, 503))
    add("GET", "/bookings/{bookingId}/offers", "listOffers", "Price Negotiation", "Read offer history", response="Offer", paginated=True, query=(CURSOR, LIMIT), errors=(400, 401, 403, 404, 429, 500, 503))
    add("POST", "/bookings/{bookingId}/offers", "createOffer", "Price Negotiation", "Create an offer or counteroffer", request="OfferCreate", response="Offer", status="201", errors=(400, 401, 403, 404, 409, 422, 429, 500, 503), description="Requires Idempotency-Key and expectedVersion.")
    for action in ("accept", "reject"):
        add("POST", f"/bookings/{{bookingId}}/offers/{{offerId}}/{action}", f"{action}Offer", "Price Negotiation", f"{action.title()} a specific offer", request="OfferDecision", response="Booking", errors=(400, 401, 403, 404, 409, 422, 429, 500, 503), description="Requires Idempotency-Key and expectedVersion.")
    add("GET", "/bookings/{bookingId}/clarifications", "listClarifications", "Clarification", "Read clarification history", response="Clarification", paginated=True, query=(CURSOR, LIMIT), errors=(400, 401, 403, 404, 429, 500, 503))
    add("POST", "/bookings/{bookingId}/clarifications", "createClarification", "Clarification", "Request booking clarification", request="ClarificationCreate", response="Clarification", status="201", errors=(400, 401, 403, 404, 409, 422, 429, 500, 503), description="Requires Idempotency-Key and expectedVersion. Provider request permits up to three media assets.")
    add("POST", "/bookings/{bookingId}/clarifications/{clarificationId}/response", "respondToClarification", "Clarification", "Submit the customer clarification response", request="ClarificationResponse", response="Clarification", errors=(400, 401, 403, 404, 409, 422, 429, 500, 503), description="Requires Idempotency-Key and expectedVersion. Customer response permits at most one media asset in the MVP.")
    add("GET", "/bookings/{bookingId}/appointment-proposals", "listAppointmentProposals", "Appointment Proposals", "Read appointment proposal history", response="AppointmentProposal", paginated=True, query=(CURSOR, LIMIT), errors=(400, 401, 403, 404, 429, 500, 503))
    add("POST", "/bookings/{bookingId}/appointment-proposals", "createAppointmentProposal", "Appointment Proposals", "Create an appointment proposal", request="AppointmentProposalCreate", response="AppointmentProposal", status="201", errors=(400, 401, 403, 404, 409, 422, 429, 500, 503), description="Requires Idempotency-Key and expectedVersion. Proposed time must be future and within the provider's current schedule.")
    for action in ("accept", "decline"):
        add("POST", f"/bookings/{{bookingId}}/appointment-proposals/{{proposalId}}/{action}", f"{action}AppointmentProposal", "Appointment Proposals", f"{action.title()} an appointment proposal", request="AppointmentDecision", response="Booking", errors=(400, 401, 403, 404, 409, 422, 429, 500, 503), description="Requires Idempotency-Key and expectedVersion.")
    add("GET", "/bookings/{bookingId}/chat/messages", "listChatMessages", "Chat", "Read booking chat messages", response="Message", paginated=True, query=(CURSOR, LIMIT), errors=(400, 401, 403, 404, 409, 429, 500, 503), description="Participant-only. Available after acceptance (Accepted, On The Way, In Progress), read-only after Completed or Cancelled, and unavailable (409 STATE_CONFLICT) before acceptance including Rejected, which has no chat at all. Results are newest first; ties use message ID descending. No chat message push is sent.")
    add("POST", "/bookings/{bookingId}/chat/messages", "sendChatMessage", "Chat", "Send a text-only chat message", request="MessageCreate", response="Message", status="201", errors=(400, 401, 403, 404, 409, 422, 429, 500, 503), description="Requires Idempotency-Key. Participant-only and writable only while the booking is active after acceptance. No attachments.")
    add("GET", "/providers/{providerId}/reviews", "listProviderReviews", "Reviews", "Read published provider reviews", response="Review", paginated=True, query=(CURSOR, LIMIT), errors=(400, 401, 404, 422, 429, 500, 503), description="Newest first, with review ID as the stable tie-breaker.")
    add("POST", "/bookings/{bookingId}/review", "publishReview", "Reviews", "Publish one review for a completed booking", request="ReviewCreate", response="Review", status="201", errors=(400, 401, 403, 404, 409, 422, 429, 500, 503), description="Requires Idempotency-Key. Customer participant only, after completion; one immutable review per booking.")
    add("POST", "/reviews/{reviewId}/reply", "publishReviewReply", "Reviews", "Publish the provider reply", request="ReviewReplyCreate", response="Review", errors=(400, 401, 403, 404, 409, 422, 429, 500, 503), description="Requires Idempotency-Key. Associated provider only; one immutable reply per review.")
    add("POST", "/media/upload-sessions", "createMediaUploadSession", "Shared Media", "Create an authorized signed upload session", request="MediaUploadCreate", response="MediaUploadSession", status="201", errors=(400, 401, 403, 404, 409, 422, 429, 500, 503), description="Requires Idempotency-Key. Provider and Customer profile-picture purposes are restricted to the matching trusted account role. Supabase upload URLs use the provider-native two-hour lifetime; expiresAt is authoritative. Same-key replay returns the original response, including its original expiry.")
    add("POST", "/media/{mediaAssetId}/complete", "completeMediaUpload", "Shared Media", "Verify uploaded object and complete the media asset", request="MediaComplete", response="MediaAsset", errors=(400, 401, 403, 404, 409, 422, 429, 500, 503))
    add("GET", "/media/{mediaAssetId}/download-url", "getMediaDownloadUrl", "Shared Media", "Issue an authorized signed download URL", response="MediaDownload", errors=(400, 401, 404, 409, 429, 500, 503), description="Returns 404 for missing, not-ready, or inaccessible MediaAssets to avoid revealing whether another account's asset exists. Download URLs expire after 600 seconds and are issued only after fresh authorization.")
    add("DELETE", "/media/{mediaAssetId}", "deleteMediaAsset", "Shared Media", "Delete an eligible unused media asset", response="Ack", errors=(400, 401, 403, 404, 409, 429, 500, 503))
    add("PUT", "/devices/{deviceId}", "registerDevice", "Device Registration", "Register or refresh this installation's push token", request="DeviceRegistration", response="DeviceStatus", errors=(400, 401, 403, 409, 422, 429, 500, 503))
    add("DELETE", "/devices/{deviceId}", "deactivateDevice", "Device Registration", "Deactivate this installation on logout", response="DeviceStatus", errors=(400, 401, 403, 404, 409, 429, 500, 503))

    SCHEMAS["RoleProfile"] = {"oneOf": [REF("CustomerProfile"), REF("ProviderProfile")]}
    SCHEMAS["RoleProfilePatch"] = {"oneOf": [REF("CustomerProfilePatch"), REF("ProviderProfilePatch")]}
    SCHEMAS["CustomerProfilePatch"] = obj({"defaultAddress": {"oneOf": [REF("Address"), {"type": "null"}]}})
    SCHEMAS["ProviderProfilePatch"] = obj({"bio": {"type": ["string", "null"], "maxLength": 2000}, "yearsOfExperience": {"type": ["integer", "null"], "minimum": 0, "maximum": 80}})

    wrapper_schemas = {k: v for k, v in SCHEMAS.items() if k.endswith("Response")}
    components = {k: v for k, v in SCHEMAS.items() if k not in wrapper_schemas}
    components.update(wrapper_schemas)
    return {
        "openapi": "3.1.0",
        "info": {
            "title": "Alkhedma Marketplace API",
            "version": "1.0.0",
            "description": "SH-API-01 contract baseline. Business rules stay with their owning capability. All routes are relative to /api/v1.",
        },
        "servers": [{"url": "/api/v1", "description": "Version 1 application API"}],
        "tags": [{"name": name} for name in ["Authentication", "Accounts", "Provider Management", "Discovery", "Booking", "Price Negotiation", "Clarification", "Appointment Proposals", "Chat", "Reviews", "Shared Media", "Device Registration"]],
        "paths": operations,
        "components": {
            "securitySchemes": {"FirebaseBearer": {"type": "http", "scheme": "bearer", "bearerFormat": "Firebase ID Token"}},
            "responses": standard_error_responses(),
            "schemas": components,
        },
        "x-direct-read-paths": [
            {"purpose": "Provider discovery cards", "path": "providerDiscoveryEntries/{providerId}_{governorateId}", "access": "Authenticated read only; exact query allowlist and Security Gate evidence required."},
            {"purpose": "Booking chat realtime messages", "path": "bookingChats/{bookingId}/messages/{messageId}", "query": "Booking status is Accepted, On The Way, In Progress, Completed, or Cancelled; Rejected has no chat.", "access": "Booking participants read only; Security Gate evidence required."},
            {"purpose": "Customer active bookings", "path": "bookings/{bookingId}", "query": "customerAccountId equals authenticated account and status is Pending, Clarification, Accepted, On The Way, or In Progress; order latestActivityAt descending then document ID.", "access": "Authenticated Customer only; Security Gate evidence required."},
            {"purpose": "Provider booking requests", "path": "bookings/{bookingId}", "query": "providerAccountId equals authenticated account and status is Pending or Clarification; order latestActivityAt descending then document ID.", "access": "Authenticated Provider only; Security Gate evidence required."},
            {"purpose": "Provider schedule", "path": "bookings/{bookingId}", "query": "providerAccountId equals authenticated account and status is Accepted, On The Way, or In Progress; constrain to selected calendar view.", "access": "Authenticated Provider only; Security Gate evidence required."},
            {"purpose": "Booking history (Backend API, not a direct Firestore client query)", "path": "bookings/{bookingId}", "query": "Backend query: participantAccountIds contains authenticated account and terminal status Completed, Cancelled, or Rejected; optional terminal-status filter; newest service appointment first. Ordered direct client history lists are not supported (no role-field composite index); see docs/database/SH-DB-01-query-index-mapping.md.", "access": "Booking participants only via Backend; Security Gate evidence required."},
        ],
        "x-contract-decisions": {
            "jsonStyle": "camelCase; IDs in path for individual resources; amounts are integer piastres; timestamps are RFC 3339 date-time.",
            "pagination": {"defaultLimit": 20, "maximumLimit": 50, "cursor": "Opaque, server-owned; clients round-trip unchanged; stable per-endpoint ordering and ID tie-breaker."},
            "patch": "Omitted properties are unchanged; explicit null clears only nullable fields; PUT replaces the complete representation.",
            "providerServiceId": "For the MVP's one-service-per-provider model, providerServiceId equals providerId. Discovery exposes providerId, which is sent in both BookingCreate fields; Booking verifies the equality and service ownership.",
            "errors": {"malformedRequest": "400 INVALID_REQUEST", "authentication": "401 UNAUTHENTICATED", "authorization": "403 FORBIDDEN", "resourceUnavailable": "404 NOT_FOUND", "validation": "422 VALIDATION_ERROR", "conflict": "409; use VERSION_CONFLICT for stale Booking expectedVersion and IDEMPOTENCY_KEY_REUSED for same key with a different canonical payload.", "rateLimit": "429 RATE_LIMITED", "server": "500 INTERNAL_ERROR", "dependency": "503 SERVICE_UNAVAILABLE"},
            "idempotency": "Where required by an operation, the same key with the same canonical payload replays the original outcome; the same key with a different payload returns 409 IDEMPOTENCY_KEY_REUSED. Concurrent duplicates are handled atomically. Records are retained for 24 hours; reconcile an ambiguous outcome before creating a new key after that window.",
            "bookingVersion": "expectedVersion is required for Booking Aggregate mutations except initial Booking creation, which starts at version 1. Compare the version and write atomically; increment once per successful relevant mutation. A stale value returns 409 VERSION_CONFLICT and is never silently retried. Chat and Review are independent Aggregates and do not use Booking expectedVersion.",
        },
        "x-contract-status": {
            "wbs": "SH-API-01",
            "humanOwner": "Fahd",
            "approval": "Shared baseline approved by Fahd, SH-API-01 Owner, on 2026-12-13; capability-owner contract reviews and pull request review remain pending.",
            "date": "2026-12-08",
        },
    }


def main():
    document = build()
    OUTPUT.parent.mkdir(parents=True, exist_ok=True)
    OUTPUT.write_text(json.dumps(document, ensure_ascii=False, indent=2) + "\n", encoding="utf-8")


if __name__ == "__main__":
    main()
