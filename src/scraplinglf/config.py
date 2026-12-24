# -*- coding: utf-8 -*-
"""Configuration for the zScrapling-LF service (App "Scrapling", endpoint ipc:scrapling)."""

from __future__ import annotations

import json
import os
import sys
from typing import Any, Dict, List, Optional

SERVICE_APP_NAME = "Scrapling"
SERVICE_DESCRIPTION = "zScrapling-LF web scraping service (Scrapling backend)"
DEFAULT_ENDPOINT = "ipc:scrapling"
DEFAULT_VERSION = "0.1.0"

API_INFO = "scrapling.info"
API_HEALTH = "scrapling.health"
API_PING = "scrapling.ping"
API_BYE = "scrapling.bye"
API_SHUTDOWN = "scrapling.shutdown"
API_FETCH = "scrapling.fetch"
API_EXTRACT = "scrapling.extract"
API_LINKS = "scrapling.links"

ALL_APIS = (
    API_INFO,
    API_HEALTH,
    API_PING,
    API_BYE,
    API_SHUTDOWN,
    API_FETCH,
    API_EXTRACT,
    API_LINKS,
)


def _find_root() -> str:
    """Repository root = directory that contains this src/ package."""
    here = os.path.dirname(os.path.abspath(__file__))
    return os.path.dirname(os.path.dirname(here))


def default_config() -> Dict[str, Any]:
    return {
        "app": SERVICE_APP_NAME,
        "endpoint": DEFAULT_ENDPOINT,
        "version": DEFAULT_VERSION,
        "spool_dir": "",
        "max_parallel": 3,
        "job_timeout_s": 120,
        "user_agent": "zScrapling-LF/0.1 (+https://github.com/PassByYou888/zScrapling-LF)",
        "log_dir": "",
        "python_candidates": [],
    }


def load_config(path: Optional[str] = None) -> Dict[str, Any]:
    cfg = default_config()
    root = _find_root()
    cfg["root"] = root
    cand = path or os.environ.get("SCRAPLING_LF_CONFIG") or os.path.join(root, "config", "service.json")
    if cand and os.path.isfile(cand):
        with open(cand, "r", encoding="utf-8-sig") as f:
            data = json.load(f)
        if isinstance(data, dict):
            cfg.update(data)
    # Local untracked override (machine-specific paths never enter the repository).
    local = os.path.join(root, "config", "service.local.json")
    if os.path.isfile(local):
        try:
            with open(local, "r", encoding="utf-8-sig") as f:
                data = json.load(f)
            if isinstance(data, dict):
                cfg.update(data)
        except Exception:  # noqa: BLE001
            pass
    log_dir = cfg.get("log_dir") or os.path.join(root, "logs")
    cfg["log_dir"] = log_dir
    spool = cfg.get("spool_dir") or os.path.join(root, "spool")
    cfg["spool_dir"] = spool
    return cfg


def ensure_lingofuse_importable() -> str:
    """Put deploy/ on the DLL search path and return the directory used."""
    root = _find_root()
    deploy = os.path.join(root, "deploy")
    if os.name == "nt" and os.path.isdir(deploy):
        try:
            os.add_dll_directory(deploy)
        except Exception:  # noqa: BLE001
            pass
        os.environ["PATH"] = deploy + os.pathsep + os.environ.get("PATH", "")
    return deploy


def find_worker_python(cfg: Dict[str, Any]) -> str:
    """Locate a Python interpreter that can import scrapling.

    Priority: SCRAPLING_LF_PYTHON env -> cfg python_candidates -> repo envs ->
    configured absolute candidates -> current interpreter.
    """
    def works(exe: str) -> bool:
        if not exe or not os.path.isfile(exe):
            return False
        try:
            import subprocess

            r = subprocess.run(
                [exe, "-c", "import scrapling,sys;sys.stdout.write(scrapling.__version__)"],
                capture_output=True,
                text=True,
                timeout=25,
                env=dict(os.environ, PYTHONIOENCODING="utf-8"),
            )
            return r.returncode == 0 and bool(r.stdout.strip())
        except Exception:  # noqa: BLE001
            return False

    env_exe = os.environ.get("SCRAPLING_LF_PYTHON", "").strip()
    candidates: List[str] = []
    if env_exe:
        candidates.append(env_exe)
    root = cfg.get("root") or _find_root()
    for rel in ("envs/scrapling/Scripts/python.exe", "envs/scrapling/bin/python", "envs/scrapling/bin/python3"):
        candidates.append(os.path.join(root, rel))
    for extra in cfg.get("python_candidates") or []:
        if isinstance(extra, str) and extra:
            candidates.append(extra if os.path.isabs(extra) else os.path.join(root, extra))
    candidates.append(sys.executable)
    for exe in candidates:
        if works(exe):
            return exe
    return ""