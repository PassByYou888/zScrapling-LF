# -*- coding: utf-8 -*-
"""Scrapling worker process for zScrapling-LF.

Runs one scraping job in an isolated process (a site parser crash or a
hung request must never take the resident service down).

Usage::

    python -m scraplinglf.worker <job.json> <result.json>
"""

from __future__ import annotations

import json
import logging
import os
import re
import sys
import time
from typing import Any, Dict, List
from urllib.parse import urljoin, urlparse

from scrapling.fetchers import Fetcher

# Keep Scrapling's INFO request log quiet; the worker writes structured JSON.
for _name in ("scrapling", "scrapling.fetchers", "scrapling.engines"):
    logging.getLogger(_name).setLevel(logging.ERROR)


def _apply_regex(value: str, pattern: str) -> Any:
    try:
        m = re.search(pattern, value)
    except re.error:
        return value
    if not m:
        return None
    if m.groups():
        return m.group(1)
    return m.group(0)


def _select(page: Any, selector: str, attr: str = "", take_all: bool = False) -> Any:
    """Select text/attribute values with Scrapling CSS or XPath."""
    is_xpath = selector.startswith("/") or selector.startswith("(")
    if is_xpath:
        q = selector
        if attr and "/@" not in q:
            q = q.rstrip("/") + "/@" + attr
        nodes = page.xpath(q)
    else:
        q = selector
        if attr and "::" not in q:
            q = q + "::attr(" + attr + ")"
        nodes = page.css(q)
    if take_all:
        return [str(v) for v in nodes.getall() if v is not None]
    v = nodes.get()
    return None if v is None else str(v)


def _extract_field(page: Any, rule: Dict[str, Any]) -> Any:
    attr = rule.get("attr") or ""
    take_all = bool(rule.get("all", False))
    values = _select(page, rule["selector"], attr, take_all)
    if values is None:
        values = []
    elif not isinstance(values, list):
        values = [values]
    if rule.get("regex"):
        values = [x for x in (_apply_regex(v, rule["regex"]) for v in values) if x is not None]
    if take_all:
        return values
    if not values:
        return None
    return values[0]


def _html_text(page: Any) -> str:
    body = getattr(page, "body", None)
    if isinstance(body, (bytes, bytearray)):
        return bytes(body).decode("utf-8", errors="replace")
    return str(body or "")


def _content_type(page: Any) -> str:
    h = getattr(page, "headers", None)
    if isinstance(h, dict):
        for k, v in h.items():
            if str(k).lower() == "content-type":
                return str(v)
    return ""


class CrawlSession:
    def __init__(self, job: Dict[str, Any]):
        self.job = job
        self.mode = job["mode"]
        self.timeout = float(job.get("timeout_s", 20))
        self.max_items = int(job.get("max_items", 500))
        self.collector: List[Dict[str, Any]] = []
        self.pages_crawled = 0
        self.close_reason = ""
        self.errors: List[str] = []
        self.merged_links: List[Dict[str, str]] = []

    def fetch(self, url: str) -> Any:
        return Fetcher.get(url, timeout=self.timeout)

    def _filter_links(self, page: Any, hrefs: List[str], pattern: str, same_domain: bool, base_url: str) -> List[str]:
        rx = re.compile(pattern) if pattern else None
        base_host = (urlparse(base_url).hostname or "").lower()
        out: List[str] = []
        seen = set()
        for h in hrefs:
            h = (h or "").strip()
            if not h or h.startswith(("javascript:", "mailto:", "#", "data:")):
                continue
            absolute = urljoin(base_url, h)
            if not absolute.startswith(("http://", "https://")):
                continue
            if same_domain:
                host = (urlparse(absolute).hostname or "").lower()
                if host != base_host:
                    continue
            if rx and not rx.search(absolute):
                continue
            if absolute in seen:
                continue
            seen.add(absolute)
            out.append(absolute)
        return out

    def run(self) -> Dict[str, Any]:
        urls = list(self.job.get("urls") or [])
        follow = self.job.get("follow") or {}
        follow_enabled = bool(follow.get("enabled"))
        max_pages = int(follow.get("max_pages", 1)) if follow_enabled else 1
        scheduled = len(urls)
        queue: List[tuple] = [(u, 0) for u in urls]
        seen_urls = set(urls)
        seen_links = set()

        while queue:
            if self.pages_crawled >= max_pages:
                break
            url, depth = queue.pop(0)
            try:
                page = self.fetch(url)
                status = int(getattr(page, "status", 0) or 0)
            except Exception as exc:  # noqa: BLE001
                self.errors.append("%s: %s: %s" % (url, type(exc).__name__, exc))
                continue
            self.pages_crawled += 1
            final_url = str(getattr(page, "url", url) or url)
            base = {"_url": final_url, "_status": status, "_depth": int(depth)}

            if self.mode == "fetch":
                title = _select(page, "title::text") or ""
                rec = dict(base)
                rec.update(
                    {
                        "url": final_url,
                        "status": status,
                        "title": str(title).strip(),
                        "html": _html_text(page),
                        "html_bytes": len(getattr(page, "body", b"") or b""),
                        "links_count": len(_select(page, "a::attr(href)", take_all=True) or []),
                        "content_type": _content_type(page),
                    }
                )
                self.collector.append(rec)
                continue

            if self.mode == "links":
                sel = follow.get("selector", "a::attr(href)")
                hrefs = _select(page, sel, take_all=True) or []
                links_here = self._filter_links(
                    page, hrefs, follow.get("pattern") or "", bool(follow.get("same_domain", True)), final_url
                )
                for l in links_here:
                    if l not in seen_links:
                        seen_links.add(l)
                        self.merged_links.append({"url": l, "text": ""})
                if follow_enabled and scheduled < max_pages:
                    for l in links_here:
                        if scheduled >= max_pages:
                            break
                        if l not in seen_urls:
                            seen_urls.add(l)
                            scheduled += 1
                            queue.append((l, depth + 1))
                continue

            # mode == "extract"
            rec = dict(base)
            for rule in self.job.get("rules", []):
                rec[rule["name"]] = _extract_field(page, rule)
            self.collector.append(rec)
            if len(self.collector) >= self.max_items:
                self.close_reason = "max_items"
                break
            if follow_enabled and scheduled < max_pages:
                sel = follow.get("selector", "a::attr(href)")
                hrefs = _select(page, sel, take_all=True) or []
                cand = self._filter_links(
                    page, hrefs, follow.get("pattern") or "", bool(follow.get("same_domain", True)), final_url
                )
                enq = 0
                for l in cand:
                    if scheduled >= max_pages:
                        break
                    if l in seen_urls:
                        continue
                    seen_urls.add(l)
                    scheduled += 1
                    queue.append((l, depth + 1))
                    enq += 1
                    if enq >= 100:
                        break
        if not self.close_reason:
            self.close_reason = "finished" if not self.errors else "finished_with_errors"
        return self._build_result()

    def _build_result(self) -> Dict[str, Any]:
        if self.mode == "fetch":
            if self.collector:
                data: Dict[str, Any] = dict(self.collector[0])
            else:
                data = {
                    "url": (self.job.get("urls") or [""])[0],
                    "status": 0,
                    "html": "",
                    "error": self.errors[0] if self.errors else "no response",
                }
            data["pages_crawled"] = self.pages_crawled
        elif self.mode == "links":
            data = {"links": self.merged_links, "links_count": len(self.merged_links), "pages_crawled": self.pages_crawled}
        else:
            data = {"items": self.collector, "items_count": len(self.collector), "pages_crawled": self.pages_crawled}
        data["close_reason"] = self.close_reason
        data["errors"] = self.errors[:20]
        return data


def run_job(job: Dict[str, Any], result_path: str) -> int:
    started = time.time()
    try:
        data = CrawlSession(job).run()
    except Exception as exc:  # noqa: BLE001
        data = {
            "error": "%s: %s" % (type(exc).__name__, exc),
            "close_reason": "worker_exception",
            "items": [],
            "items_count": 0,
            "pages_crawled": 0,
        }
    data["elapsed_ms"] = round((time.time() - started) * 1000.0, 1)
    with open(result_path, "w", encoding="utf-8") as f:
        json.dump(data, f, ensure_ascii=False)
    return 0


if __name__ == "__main__":
    if len(sys.argv) != 3:
        sys.stderr.write("usage: python -m scraplinglf.worker <job.json> <result.json>\n")
        raise SystemExit(2)
    with open(sys.argv[1], "r", encoding="utf-8-sig") as fh:
        _job = json.load(fh)
    os.environ.setdefault("PYTHONIOENCODING", "utf-8")
    raise SystemExit(run_job(_job, sys.argv[2]))