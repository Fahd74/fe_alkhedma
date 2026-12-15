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

PythonAnywhere Free routes outbound internet through an allowlist proxy. The published allowlist currently includes `googleapis.com`, `api.brevo.com`, `supabase.com`, and `supabase.co`; the live probe is still required to verify the exact requests from the free account and installed Python runtime.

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

## Free-tier constraints to record

As of the current official PythonAnywhere Free account documentation, the listed limits are 100 CPU-seconds per day (for consoles and scheduled tasks, not web apps), 512 MiB disk, one web app with one web worker, two consoles, and a one-month expiry. There is no need to create a database or scheduled task for this PoC. Recheck these terms at test time and record the displayed account/app plan and any dashboard-specific limit.

## Prior Render attempt

On 2026-12-10, Render's Dashboard showed the Hobby workspace and no card on file. The Web Service form was configured for Free, but Deploy required adding a payment card and showed a temporary $1 authorization. The form was cancelled without entering payment details; no Render resource was created. The support chat response said a card was needed, but a human support response was not confirmed. Result: Render remained blocked under the no-payment-method requirement, with no live URL, logs, health check, cold-start, or deployed egress evidence.

## PythonAnywhere attempt — 2026-12-15

- The account owner reported that they do not yet have a PythonAnywhere account.
- No account or web app was created and no credentials or payment details were entered.
- No deployed URL exists yet. HTTPS health, startup/runtime logs, warm/post-reload latency, and outbound connectivity have not been measured on PythonAnywhere.
- Local adaptations and their test results are recorded in the task PR. They do not pass the live Hosting / External Services Gate.

## Current result and recommendation

**Status: Blocked / not verified.** Render was blocked by its card requirement. PythonAnywhere Free is the next fallback to test, but the live portion is blocked until the owner creates or provides access to a Free account. Do not claim a hosting pass, production selection, or gate completion until one live HTTPS deployment provides the URL, health response, timestamps, logs, warm and post-reload measurements, outbound probe output, and observed Free-tier constraints. No paid plan or Firebase billing is approved.

Official references (recheck before the live attempt): [PythonAnywhere supported Python versions](https://help.pythonanywhere.com/pages/PythonVersions/), [Free account features](https://help.pythonanywhere.com/pages/FreeAccountsFeatures/), [Flask and WSGI setup](https://help.pythonanywhere.com/pages/Flask/), [free-account outbound proxy restrictions](https://help.pythonanywhere.com/pages/403ForbiddenError), [allowlisted hosts](https://www.pythonanywhere.com/whitelist/), [HTTPS on PythonAnywhere subdomains](https://help.pythonanywhere.com/pages/HTTPSCustomCerts), and [Render troubleshooting](https://render.com/docs/troubleshooting-deploys).
