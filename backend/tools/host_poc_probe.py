"""Read-only outbound HTTPS checks for the PythonAnywhere hosting PoC."""

from concurrent.futures import ThreadPoolExecutor, as_completed
import json
import os
import time
from urllib.error import HTTPError, URLError
from urllib.request import Request, build_opener, getproxies


DEFAULT_HOSTS = (
    "identitytoolkit.googleapis.com",
    "firestore.googleapis.com",
    "fcm.googleapis.com",
    "api.brevo.com",
    "api.supabase.com",
)


def probe_host(host: str, timeout: float = 8.0, opener=None) -> dict[str, object]:
    """Check HTTPS reachability using urllib's environment-configured proxy."""
    started = time.perf_counter()
    request = Request(
        f"https://{host}/",
        headers={"User-Agent": "alkhedma-hosting-poc/1.0"},
        method="HEAD",
    )
    proxy_configured = bool(getproxies())
    opener = opener or build_opener()
    try:
        try:
            response = opener.open(request, timeout=timeout)
        except HTTPError as error:
            # An HTTP response, including 401/403/404, proves HTTPS connectivity.
            response = error
        with response:
            status_code = response.status
        return {
            "host": host,
            "status": "reachable",
            "httpStatus": status_code,
            "proxyConfigured": proxy_configured,
            "elapsedMs": round((time.perf_counter() - started) * 1000, 2),
        }
    except (OSError, URLError) as error:
        reason = getattr(error, "reason", error)
        return {
            "host": host,
            "status": "failed",
            "errorType": type(reason).__name__,
            "proxyConfigured": proxy_configured,
            "elapsedMs": round((time.perf_counter() - started) * 1000, 2),
        }


def configured_hosts() -> list[str]:
    """Return known vendor hosts plus optional public hostnames from env."""
    extra_hosts = os.environ.get("HOSTING_POC_EXTRA_HOSTS", "")
    hosts = [*DEFAULT_HOSTS]
    hosts.extend(host.strip() for host in extra_hosts.split(",") if host.strip())
    return list(dict.fromkeys(hosts))


def main() -> None:
    hosts = configured_hosts()
    with ThreadPoolExecutor(max_workers=len(hosts)) as executor:
        futures = [executor.submit(probe_host, host) for host in hosts]
        results = [future.result() for future in as_completed(futures)]

    for result in sorted(results, key=lambda item: str(item["host"])):
        print(json.dumps(result, separators=(",", ":")))


if __name__ == "__main__":
    main()
