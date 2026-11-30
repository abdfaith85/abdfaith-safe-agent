"""Sandbox: the only way skills reach files, network, or storage.

Rules:
- Files: only inside `allowed_files_dir`, only text files, size-capped.
  Any path that escapes that folder (../, absolute paths, symlinks) is denied.
- Network: read-only HTTP GET through one helper; no POST, no uploads.
- Shell: not provided at all — there is no method to run a command.
- Storage: JSON files under `data_dir` only, one file per skill.
"""
from __future__ import annotations

import json
from pathlib import Path

import requests


class SandboxDenied(PermissionError):
    """Raised when a skill tries to do something outside its sandbox."""


class Sandbox:
    def __init__(self, config: dict | None = None, data_dir: str = "./data") -> None:
        config = config or {}
        raw_dir = config.get("allowed_files_dir", "~/safe-agent-files")
        self.allowed_dir = Path(raw_dir).expanduser().resolve()
        self.max_file_size_kb = int(config.get("max_file_size_kb", 512))
        self.allow_network = bool(config.get("allow_network", True))
        # allow_shell is accepted in config for forward-compat but NEVER honoured.
        self.data_dir = Path(data_dir)
        self.data_dir.mkdir(parents=True, exist_ok=True)

    # -- files -----------------------------------------------------------
    def _resolve_inside(self, relative: str) -> Path:
        """Resolve `relative` and deny anything outside the allowed folder."""
        candidate = (self.allowed_dir / relative).resolve()
        if candidate != self.allowed_dir and self.allowed_dir not in candidate.parents:
            raise SandboxDenied(
                f"Path escapes the allowed folder: {relative!r}")
        return candidate

    def read_text_file(self, relative: str) -> str:
        path = self._resolve_inside(relative)
        if not path.is_file():
            raise FileNotFoundError(f"File not found in the allowed folder: {relative!r}")
        if path.stat().st_size > self.max_file_size_kb * 1024:
            raise SandboxDenied(f"File too large (>{self.max_file_size_kb} KB): {relative!r}")
        return path.read_text(encoding="utf-8", errors="replace")

    def list_files(self, relative: str = ".", pattern: str = "*") -> list[str]:
        folder = self._resolve_inside(relative)
        if not folder.is_dir():
            raise FileNotFoundError(f"Folder not found: {relative!r}")
        return sorted(p.name for p in folder.glob(pattern) if p.is_file())

    def search_files(self, query: str, relative: str = ".") -> list[str]:
        """Return relative paths of text files containing `query` (case-insensitive)."""
        folder = self._resolve_inside(relative)
        hits: list[str] = []
        for path in folder.rglob("*.txt"):
            try:
                if query.lower() in path.read_text(encoding="utf-8",
                                                   errors="replace").lower():
                    hits.append(str(path.relative_to(self.allowed_dir)))
            except OSError:
                continue
        return hits

    # -- network (read-only) ---------------------------------------------
    def http_get(self, url: str, timeout: int = 10) -> str:
        if not self.allow_network:
            raise SandboxDenied("Network access is disabled in this configuration.")
        if not url.startswith(("https://", "http://")):
            raise SandboxDenied(f"Only http(s) URLs are allowed: {url!r}")
        response = requests.get(url, timeout=timeout,
                                headers={"User-Agent": "AbdfaithSafeAgent/0.1"})
        response.raise_for_status()
        return response.text

    # -- local JSON storage (one file per skill) --------------------------
    def load_json(self, name: str) -> list | dict:
        path = self.data_dir / f"{name}.json"
        if not path.exists():
            return []
        try:
            return json.loads(path.read_text(encoding="utf-8"))
        except (json.JSONDecodeError, OSError):
            return []

    def save_json(self, name: str, data: list | dict) -> None:
        path = self.data_dir / f"{name}.json"
        path.write_text(json.dumps(data, ensure_ascii=False, indent=2),
                        encoding="utf-8")
