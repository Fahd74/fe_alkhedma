from pathlib import Path
import sys
from urllib.error import HTTPError

sys.path.insert(0, str(Path(__file__).resolve().parents[1] / "tools"))
import host_poc_probe


class FakeResponse:
    def __init__(self, status):
        self.status = status

    def __enter__(self):
        return self

    def __exit__(self, *_args):
        return False


class FakeOpener:
    def __init__(self, response=None, error=None):
        self.response = response
        self.error = error

    def open(self, request, timeout):
        assert request.full_url == "https://example.test/"
        assert request.get_method() == "HEAD"
        assert request.get_header("User-agent") == "alkhedma-hosting-poc/1.0"
        assert timeout == 8.0
        if self.error:
            raise self.error
        return self.response


def test_probe_host_reports_http_response_as_reachable(monkeypatch):
    monkeypatch.setattr(host_poc_probe, "getproxies", lambda: {"https": "http://proxy:3128"})

    result = host_poc_probe.probe_host("example.test", opener=FakeOpener(FakeResponse(204)))

    assert result["host"] == "example.test"
    assert result["status"] == "reachable"
    assert result["httpStatus"] == 204
    assert result["proxyConfigured"] is True
    assert result["elapsedMs"] >= 0


def test_probe_host_treats_http_error_as_reachable(monkeypatch):
    monkeypatch.setattr(host_poc_probe, "getproxies", lambda: {})
    error = HTTPError("https://example.test/", 403, "denied", {}, None)

    result = host_poc_probe.probe_host("example.test", opener=FakeOpener(error=error))

    assert result["status"] == "reachable"
    assert result["httpStatus"] == 403
    assert result["proxyConfigured"] is False


def test_probe_host_reports_network_failure_without_error_details(monkeypatch):
    monkeypatch.setattr(host_poc_probe, "getproxies", lambda: {})
    error = TimeoutError("sensitive network diagnostic")

    result = host_poc_probe.probe_host("example.test", opener=FakeOpener(error=error))

    assert result["status"] == "failed"
    assert result["errorType"] == "TimeoutError"
    assert "sensitive network diagnostic" not in str(result)


def test_configured_hosts_deduplicate_and_ignore_empty_values(monkeypatch):
    monkeypatch.setenv("HOSTING_POC_EXTRA_HOSTS", " example.test, ,api.brevo.com ")

    hosts = host_poc_probe.configured_hosts()

    assert hosts.count("api.brevo.com") == 1
    assert hosts[-1] == "example.test"
