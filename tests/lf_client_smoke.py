# -*- coding: utf-8 -*-
"""End-to-end smoke test: talk to a running zScrapling-LF service over LingoFuse.

Usage:  python tests/lf_client_smoke.py [endpoint] [--shutdown-server]
"""

from __future__ import annotations

import json
import os
import sys

HERE = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
sys.path.insert(0, os.path.join(HERE, "src"))
if os.name == "nt":
    try:
        os.add_dll_directory(os.path.join(HERE, "deploy"))
    except Exception:  # noqa: BLE001
        pass
    os.environ["PATH"] = os.path.join(HERE, "deploy") + os.pathsep + os.environ.get("PATH", "")

from scraplinglf import config  # noqa: E402

config.ensure_lingofuse_importable()
from lingofuse import C4  # noqa: E402

TEST_URL = "https://quotes.toscrape.com/"


def main() -> int:
    args = [a for a in sys.argv[1:] if not a.startswith("-")]
    endpoint = args[0] if args else "ipc:scrapling"
    shutdown = "--shutdown-server" in sys.argv
    client = C4("Scrapling", endpoint, timeout=180000)
    checks = []

    def check(name, cond, detail=""):
        checks.append((name, bool(cond)))
        print("[%s] %s %s" % ("PASS" if cond else "FAIL", name, detail))

    info = client.json_call("scrapling.info", {})
    check("info", info.get("ok") and info.get("data", {}).get("backend") == "scrapling", "version=%s backend=%s" % (info.get("data", {}).get("version"), info.get("data", {}).get("backend_version")))

    health = client.json_call("scrapling.health", {})
    check("health", health.get("ok") and health.get("data", {}).get("backend_ready") is True, "status=%s" % health.get("data", {}).get("status"))

    ping = client.json_call("scrapling.ping", {"note": "smoke"})
    check("ping", ping.get("ok") and ping.get("data", {}).get("pong") is True)

    fetch = client.json_call("scrapling.fetch", {"url": TEST_URL})
    d = fetch.get("data", {})
    check("fetch", fetch.get("ok") and d.get("status") == 200 and len(d.get("html", "")) > 1000, "title=%r html_bytes=%s" % (d.get("title"), d.get("html_bytes")))

    blob_fetch = client.json_call("scrapling.fetch", {"url": TEST_URL, "save_blob": True})
    bd = blob_fetch.get("data", {})
    blob = bd.get("blob", {})
    blob_ok = bool(blob.get("path")) and os.path.isfile(blob.get("path", "")) and os.path.getsize(blob.get("path")) == blob.get("size") and "html" not in bd
    check("fetch_save_blob", blob_fetch.get("ok") and blob_ok, "size=%s path=%s" % (blob.get("size"), blob.get("name")))

    ext = client.json_call("scrapling.extract", {
        "url": TEST_URL,
        "follow": {"enabled": True, "max_pages": 2, "same_domain": True, "selector": "li.next a::attr(href)"},
        "rules": [
            {"name": "quote", "selector": "div.quote span.text::text", "all": True},
            {"name": "author", "selector": "div.quote small.author::text", "all": True},
            {"name": "top_tag", "selector": "div.quote a.tag::text"},
        ],
    })
    ed = ext.get("data", {})
    check("extract", ext.get("ok") and ed.get("items_count", 0) >= 2 and ed.get("pages_crawled", 0) == 2, "items=%s pages=%s first_author=%s" % (ed.get("items_count"), ed.get("pages_crawled"), (ed.get("items") or [{}])[0].get("author")))

    ext_blob = client.json_call("scrapling.extract", {
        "url": TEST_URL,
        "follow": {"enabled": True, "max_pages": 1},
        "rules": [{"name": "author", "selector": "small.author::text", "all": True}],
        "save_blob": True,
    })
    ebd = ext_blob.get("data", {})
    eb = ebd.get("blob", {})
    check("extract_save_blob", ext_blob.get("ok") and os.path.isfile(eb.get("path", "")) and "items" not in ebd and ebd.get("items_count", 0) > 0, "items=%s blob_size=%s" % (ebd.get("items_count"), eb.get("size")))

    links = client.json_call("scrapling.links", {"url": TEST_URL, "follow": {"enabled": True, "max_pages": 1, "pattern": "tag/"}})
    ld = links.get("data", {})
    check("links", links.get("ok") and ld.get("links_count", 0) >= 5, "links=%s first=%s" % (ld.get("links_count"), (ld.get("links") or [{}])[0].get("url")))

    bad = client.json_call("scrapling.fetch", {"url": "not-a-url"})
    check("error_invalid_url", bad.get("ok") is False and bad.get("error", {}).get("code") == "INVALID_URL", "code=%s" % bad.get("error", {}).get("code"))

    badrule = client.json_call("scrapling.extract", {"url": TEST_URL, "rules": [{"selector": "a"}]})
    check("error_invalid_rule", badrule.get("ok") is False and badrule.get("error", {}).get("code") == "INVALID_RULE", "code=%s" % badrule.get("error", {}).get("code"))

    passed = sum(1 for _, c in checks if c)
    print("SMOKE %s passed=%d/%d" % ("PASS" if passed == len(checks) else "FAIL", passed, len(checks)))
    if shutdown:
        try:
            client.json_call("scrapling.shutdown", {"reason": "smoke"})
            print("shutdown requested")
        except Exception as exc:  # noqa: BLE001
            print("shutdown call error (expected on teardown):", exc)
    else:
        try:
            client.json_call("scrapling.bye", {"reason": "smoke"})
        except Exception as exc:  # noqa: BLE001
            print("bye call error:", exc)
    try:
        C4.full_cleanup()
    except Exception as exc:  # noqa: BLE001
        print("full_cleanup error:", exc)
    return 0 if passed == len(checks) else 1


if __name__ == "__main__":
    try:
        code = main()
    except Exception as exc:  # noqa: BLE001
        print("SMOKE FAIL:", type(exc).__name__, exc)
        code = 1
    sys.stdout.flush()
    sys.stderr.flush()
    os._exit(code)