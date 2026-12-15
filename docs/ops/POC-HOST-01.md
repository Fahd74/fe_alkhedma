# POC-HOST-01 — Flask Hosting Proof of Concept

## Scope and safety

Non-production Flask health-check deployment on PythonAnywhere Free, as the fallback after Render's Free Web Service flow required payment-card details. This PoC creates one web application only. It does not use a database, separate background worker, scheduled task, persistent disk service, payment method, or paid plan. PythonAnywhere's free web app necessarily runs one WSGI web worker; that is the request-serving process, not a separate background worker.

The app is the existing Flask application and its `/health` route. It exposes no diagnostic endpoint and does not need Firebase, Brevo, or Supabase credentials for the health smoke test. Never upload `backend/env` or put secrets in this PoC's settings, source, or logs.

## PythonAnywhere setup

PythonAnywhere's current supported-version page lists Python 3.13 as the newest available version. Use **Manual Configuration** with Python 3.13, not the provider-specific Flask quickstart, so the existing application factory and WSGI entry point are used. Their Flask guide recommends a virtualenv and configuring the Web tab's WSGI file to import the Flask application.

1. In the PythonAnywhere Web tab, create one Manual Configuration web app using Python 3.13. Keep the account and app on the Free plan; stop if the UI requires payment details.
2. Put a clean checkout of this repository at a home-directory path such as `/home/<username>/fe_alkhedma`. Keep secrets and local env files out of the checkout.
3. In a PythonAnywhere Bash console, create and populate a Python 3.13 virtualenv:

   ```bash
   mkvirtualenv --python=/usr/bin/python3.13 alkhedma-host-poc
   workon alkhedma-host-poc
   cd ~/fe_alkhedma/backend
   python -m pip install -r requirements-hosting.txt
   python -m pip check
   ```

4. Set the Web app's virtualenv path to the `alkhedma-host-poc` virtualenv.
5. In the WSGI configuration file linked from the Web tab, use the actual checkout path:

   ```python
   import sys

   backend_path = "/home/<username>/fe_alkhedma/backend"
   if backend_path not in sys.path:
       sys.path.insert(0, backend_path)

   from wsgi import app as application
   ```

   `backend/wsgi.py` creates the existing Flask app. Do not call `app.run()` and do not launch Gunicorn: PythonAnywhere serves the WSGI callable itself.
6. Reload the web app from the Web tab and verify `https://<username>.pythonanywhere.com/health` returns HTTP 200 with `{"status":"ok"}`. PythonAnywhere supplies HTTPS for its `pythonanywhere.com` subdomains.

The steps above describe the repeatable manual configuration; a file containing example commands is not proof that the app has been deployed.

## Local checks

Run from `backend/` with Python 3.13 for the target-runtime compatibility check:

```powershell
python -m pip install -r requirements-dev.txt -r requirements-hosting.txt
python -m pip check
python -m pytest
```

The probe tests mock HTTP responses and do not claim provider connectivity. `backend/requirements-hosting.txt` reuses the app requirements; it does not install Gunicorn, which PythonAnywhere does not need.

## Outbound HTTPS probe

Run the read-only probe from a PythonAnywhere Bash console after the app environment is prepared:

```bash
cd ~/fe_alkhedma/backend
workon alkhedma-host-poc
python tools/host_poc_probe.py
```

The probe sends unauthenticated HTTPS `HEAD /` requests to Firebase Identity Toolkit, Firestore, FCM, Brevo, and Supabase API hostnames. It uses Python's environment-aware `urllib` opener so the requests can use PythonAnywhere Free's HTTP proxy. A response such as 401, 403, or 404 establishes network/TLS reachability only; it does not prove service authentication, API permission, or end-to-end provider behavior. Output records hostname, HTTP status or exception type, proxy-configured boolean, and elapsed time without printing proxy URLs, response bodies, or credentials. Never set `HOSTING_POC_EXTRA_HOSTS` to a secret or private hostname.

PythonAnywhere Free routes outbound internet through an allowlist proxy. Its published allowlist includes the Firebase `googleapis.com`, Brevo `api.brevo.com`, and Supabase domains. The live probe below verifies these specific requests from the Free account and installed Python runtime.

## Observed outbound HTTPS probe — 2026-12-15

Run in the `alkhedma-host-poc` Python 3.13 virtualenv on PythonAnywhere Free. All five `HEAD /` requests completed through the configured proxy. HTTP 404 is expected from these API roots and confirms DNS/TLS/network reachability only; it does not prove credentials, authorization, or provider operations.

| Host | Result | HTTP | Elapsed |
| --- | --- | ---: | ---: |
| `api.brevo.com` | Reachable (`proxyConfigured=true`) | 404 | 280.09 ms |
| `api.supabase.com` | Reachable (`proxyConfigured=true`) | 404 | 42.35 ms |
| `fcm.googleapis.com` | Reachable (`proxyConfigured=true`) | 404 | 18.24 ms |
| `firestore.googleapis.com` | Reachable (`proxyConfigured=true`) | 404 | 28.06 ms |
| `identitytoolkit.googleapis.com` | Reachable (`proxyConfigured=true`) | 404 | 40.59 ms |

## HTTPS, warm, and post-reload measurements

Keep CSV files outside Git. Capture UTC timestamps and logs from the PythonAnywhere Web tab (`server.log` and `error.log`).

Warm sample:

```powershell
./backend/tools/hosting_smoke.ps1 -BaseUrl https://<username>.pythonanywhere.com -Mode warm -Samples 5 -OutputCsv (Join-Path $env:TEMP "hosting-warm.csv")
```

For each first-request-after-reload sample, reload the web app manually in the Web tab, then run:

```powershell
./backend/tools/hosting_smoke.ps1 -BaseUrl https://<username>.pythonanywhere.com -Mode first-after-reload -Samples 1 -OutputCsv (Join-Path $env:TEMP "hosting-reload-1.csv")
```

Repeat the reload and command three times, using a separate CSV path per run. This measures the first request after an operator-triggered WSGI reload; it is not a claim about an idle timeout or an automatically induced cold start. Record deployment commit, first-live timestamp, each health response and duration, reload timestamps, startup/runtime logs, outbound probe output, and any 502/504/errors.

### Observed results — 2026-12-15

Deployed branch `task/POC-HOST-01-render-hosting-poc`, commit `0c3d8c0b353751eb481ad947a7b3df6e7d5dcca7`. The Web tab showed Python 3.13 and the WSGI server log reported Python 3.13.1.

All requests below returned HTTP 200 with `{"status":"ok"}`. Timestamps are UTC; timings are end-to-end Windows PowerShell 7.6.9 measurements from the test workstation to the public HTTPS URL, so they include network and host-front-door latency.

| Mode | Timestamp (UTC) | HTTP | Elapsed |
| --- | --- | ---: | ---: |
| Warm 1 | 2026-12-15 02:16:33.937 | 200 | 447.21 ms |
| Warm 2 | 2026-12-15 02:16:34.413 | 200 | 473.65 ms |
| Warm 3 | 2026-12-15 02:16:34.889 | 200 | 456.35 ms |
| Warm 4 | 2026-12-15 02:16:35.346 | 200 | 425.00 ms |
| Warm 5 | 2026-12-15 02:16:35.772 | 200 | 512.28 ms |
| First after reload 1 | 2026-12-15 02:17:37.910 | 200 | 622.40 ms |
| First after reload 2 | 2026-12-15 02:20:42.950 | 200 | 699.39 ms |
| First after reload 3 | 2026-12-15 02:21:18.989 | 200 | 648.91 ms |

Warm mean was 462.90 ms (range 425.00–512.28 ms); first-after-reload mean was 656.90 ms (range 622.40–699.39 ms). These are small-sample PoC results, not an SLA or production performance claim. CSVs were written under the workstation's temporary directory and are not committed.

The PythonAnywhere access log recorded `/health` responses as HTTP 200 (16-byte body) with server-side response times around 0.001–0.002 seconds. The server log showed uWSGI 2.0.28, Python 3.13.1, single-process mode, one WSGI worker, and the WSGI app ready in one second after reload. The error log had no entries at inspection. The only non-health 404s observed were `/` and `/favicon.ico`; neither route is part of this PoC.

## Observed Free-tier constraints — 2026-12-15

The PythonAnywhere account Web tab displayed the Free app expiry as **2027-01-15** and requires a monthly login followed by “Run until 1 month from today” to extend it. No payment method was requested or entered during setup. Current provider documentation lists 100 CPU-seconds/day for consoles and scheduled tasks (not web apps), 512 MiB disk, one web app with one web worker, two consoles, and one-month expiry. The deployed app uses the single WSGI worker; no database, separate background worker, scheduled task, paid resource, or payment/billing change was created. Free outbound internet remains restricted to the provider's proxy allowlist.

## Prior Render attempt

On 2026-12-10, Render's Dashboard showed the Hobby workspace and no card on file. The Web Service form was configured for Free, but Deploy required adding a payment card and showed a temporary $1 authorization. The form was cancelled without entering payment details; no Render resource was created. The support chat response said a card was needed, but a human support response was not confirmed. Result: Render remained blocked under the no-payment-method requirement, with no live URL, logs, health check, cold-start, or deployed egress evidence.

## PythonAnywhere deployment result — 2026-12-15

- The account owner created a PythonAnywhere Free account and signed in. One Manual Configuration web app was created at [https://ameerunseen.pythonanywhere.com](https://ameerunseen.pythonanywhere.com); the Web tab showed Force HTTPS enabled and an automatically provided certificate.
- The repository branch above was cloned to `/home/ameerunseen/fe_alkhedma`; the WSGI file imports the existing `backend/wsgi.py` Flask callable. `requirements-hosting.txt` installed successfully in `/home/ameerunseen/.virtualenvs/alkhedma-host-poc`; `python -m pip check` reported `No broken requirements found.`
- `GET /health` was verified over public HTTPS as HTTP 200 with `{"status":"ok"}` and the latency results above. The WSGI server log confirms the app started; the error log was empty at inspection.
- The PoC did not use `backend/env`, store any application secrets on PythonAnywhere, or add a database, separate worker, scheduled task, paid plan, payment method, or Firebase Billing dependency.

## Firebase, Brevo, and Supabase integration test readiness — 2026-12-15

This check reviewed the deployed app's repository implementation and current public health endpoint. The PythonAnywhere dashboard environment settings were not accessible in this check; the setup record above says no application secrets were added, so current provider credentials are not evidenced. No email, push notification, Firestore business operation, or storage upload/download was attempted. `backend/env` was not opened or used.

| Service / operation | Existing Backend support | Live result and blocker |
| --- | --- | --- |
| Firebase Auth / Firestore | Firebase Admin identity and Firestore adapters, plus Auth and protected API routes, are present. | **Not Run.** A dedicated Spark test project, server-side Firebase credentials, and test identity/token were not available to this check. |
| Brevo OTP | A Brevo adapter, OTP API, and `backend/tools/brevo_email_poc.py` exist. The PoC tool expects `BREVO_API_KEY`, `BREVO_SENDER_EMAIL`, and `POC_TEST_RECIPIENT`; the application OTP service also requires `OTP_HMAC_PEPPER`. | **Not Run.** Current PythonAnywhere settings and an authorized test recipient could not be verified. No OTP email was sent. |
| FCM push | The server-side FCM adapter and notification service exist. The repository has no current business-route call site for `notify_business_event`, and no test-device token was available. | **Not Run.** No safe live event path or owned test-device token was available. No push was sent. |
| Supabase Storage | No Supabase storage adapter, runtime media route, or SDK dependency was found in the Backend source. OpenAPI inventory entries do not provide a runnable implementation. | **Not testable with the current Backend.** Upload/download and access-denial checks require the approved storage implementation and test setup. |

The public HTTPS `GET /health` check returned HTTP 200 with `{"status":"ok"}` during this readiness check; it proves host health only. A local attempt to run the focused adapter tests with `python -m pytest tests/test_authentication_api.py tests/test_authentication_email.py tests/test_brevo_email_poc.py tests/test_firebase_identity.py tests/test_fcm_adapter.py tests/test_notifications_service.py -q` was **Blocked** because the available Windows Python 3.15.3 environment has no `pytest` module. The checked-in adapter tests are mocked unit tests and would not prove live provider behavior.

## Result and recommendation

**Status: Verified — Evidence Available for the hosting PoC.** PythonAnywhere Free is a usable no-charge host for this health-check PoC, and the prior Render Dashboard route remains blocked because it requested card details. Keep PythonAnywhere Free as a test/demo option only: it expires monthly, permits one web worker, and restricts outbound internet to an allowlist. The probe establishes network reachability only; Firebase, Brevo, and Supabase authentication and end-to-end provider operations remain untested. This evidence does not establish production readiness or an SLA. No paid plan, payment method, or Firebase billing was enabled.

Official references reviewed on 2026-12-15: [supported Python versions](https://help.pythonanywhere.com/pages/PythonVersions/), [Free account features](https://help.pythonanywhere.com/pages/FreeAccountsFeatures/), [CPU-second scope](https://help.pythonanywhere.com/pages/WhatAreCPUSeconds), [Flask and WSGI setup](https://help.pythonanywhere.com/pages/Flask/), [free-account outbound proxy restrictions](https://help.pythonanywhere.com/pages/403ForbiddenError), [allowlisted hosts](https://www.pythonanywhere.com/whitelist/), [worker and request handling](https://help.pythonanywhere.com/pages/HowManyHitsCanMySiteHandle), [HTTPS on PythonAnywhere subdomains](https://help.pythonanywhere.com/pages/HTTPSCustomCerts), and [Render troubleshooting](https://render.com/docs/troubleshooting-deploys).
