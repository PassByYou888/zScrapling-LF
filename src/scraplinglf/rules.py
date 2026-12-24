# -*- coding: utf-8 -*-
"""Job validation and rule normalisation for zScrapling-LF."""

from __future__ import annotations

from typing import Any, Dict, List
from urllib.parse import urlparse

from . import proto

MAX_URLS = 50
MAX_RULES = 64
MAX_PAGES_LIMIT = 500


def _check_url(u: Any) -> str:
    if not isinstance(u, str):
        raise proto.ProtocolError(proto.E_INVALID_URL, "url must be a string")
    u = u.strip()
    p = urlparse(u)
    if p.scheme not in ("http", "https") or not p.netloc:
        raise proto.ProtocolError(proto.E_INVALID_URL, "only http/https URLs are supported: %s" % u[:200])
    return u


def normalise_urls(params: Dict[str, Any]) -> List[str]:
    urls: List[str] = []
    raw = params.get("urls")
    if isinstance(raw, str):
        raw = [raw]
    if isinstance(raw, list):
        for u in raw:
            urls.append(_check_url(u))
    if params.get("url"):
        urls.append(_check_url(params.get("url")))
    # de-dup, keep order
    seen = set()
    out = []
    for u in urls:
        if u not in seen:
            seen.add(u)
            out.append(u)
    if not out:
        raise proto.ProtocolError(proto.E_INVALID_URL, "at least one url is required (params.url or params.urls)")
    if len(out) > MAX_URLS:
        raise proto.ProtocolError(proto.E_TOO_MANY_URLS, "too many urls: %d (max %d)" % (len(out), MAX_URLS))
    return out


def normalise_rules(params: Dict[str, Any]) -> List[Dict[str, Any]]:
    raw = params.get("rules")
    if raw is None:
        raw = []
    if not isinstance(raw, list):
        raise proto.ProtocolError(proto.E_INVALID_RULE, "rules must be a list of objects")
    if len(raw) > MAX_RULES:
        raise proto.ProtocolError(proto.E_INVALID_RULE, "too many rules: %d (max %d)" % (len(raw), MAX_RULES))
    out: List[Dict[str, Any]] = []
    for i, r in enumerate(raw):
        if not isinstance(r, dict):
            raise proto.ProtocolError(proto.E_INVALID_RULE, "rule #%d must be an object" % i)
        name = r.get("name")
        sel = r.get("selector") or r.get("css") or r.get("xpath")
        if not name or not isinstance(name, str):
            raise proto.ProtocolError(proto.E_INVALID_RULE, "rule #%d requires a string 'name'" % i)
        if not sel or not isinstance(sel, str):
            raise proto.ProtocolError(proto.E_INVALID_RULE, "rule '%s' requires 'selector'" % name)
        item = {
            "name": name,
            "selector": sel.strip(),
            "attr": (r.get("attr") or "").strip() or None,
            "all": bool(r.get("all", False)),
            "regex": r.get("regex") or None,
            "join": r.get("join") if isinstance(r.get("join"), str) else " ",
        }
        if item["regex"] is not None and not isinstance(item["regex"], str):
            raise proto.ProtocolError(proto.E_INVALID_RULE, "rule '%s' regex must be a string" % name)
        out.append(item)
    return out


def normalise_follow(params: Dict[str, Any]) -> Dict[str, Any]:
    raw = params.get("follow")
    if isinstance(raw, bool):
        raw = {"enabled": raw}
    if not isinstance(raw, dict):
        raw = {}
    max_pages = raw.get("max_pages", params.get("max_pages", 1))
    try:
        max_pages = int(max_pages)
    except Exception:  # noqa: BLE001
        max_pages = 1
    max_pages = max(1, min(MAX_PAGES_LIMIT, max_pages))
    return {
        "enabled": bool(raw.get("enabled", max_pages > 1)),
        "selector": (raw.get("selector") or params.get("link_selector") or "a::attr(href)").strip(),
        "pattern": raw.get("pattern") or params.get("link_pattern") or None,
        "max_pages": max_pages,
        "same_domain": bool(raw.get("same_domain", True)),
    }


def build_job(mode: str, params: Dict[str, Any], cfg: Dict[str, Any]) -> Dict[str, Any]:
    urls = normalise_urls(params)
    obey_robots = params.get("obey_robots")
    if obey_robots is None:
        obey_robots = False
    delay = params.get("download_delay_ms", 0)
    try:
        delay = max(0.0, min(10000.0, float(delay))) / 1000.0
    except Exception:  # noqa: BLE001
        delay = 0.0
    timeout = params.get("timeout_s", 20)
    try:
        timeout = max(1.0, min(120.0, float(timeout)))
    except Exception:  # noqa: BLE001
        timeout = 20.0
    max_items = params.get("max_items", 500)
    try:
        max_items = max(1, min(5000, int(max_items)))
    except Exception:  # noqa: BLE001
        max_items = 500
    job: Dict[str, Any] = {
        "mode": mode,
        "urls": urls,
        "rules": normalise_rules(params) if mode in ("extract", "fetch") else [],
        "follow": normalise_follow(params) if mode in ("extract", "links") else {"enabled": False, "max_pages": 1},
        "obey_robots": bool(obey_robots),
        "download_delay_s": delay,
        "timeout_s": timeout,
        "max_items": max_items,
        "user_agent": params.get("user_agent") or cfg.get("user_agent") or "zScrapling-LF/0.1",
        "headers": params.get("headers") if isinstance(params.get("headers"), dict) else {},
    }
    return job