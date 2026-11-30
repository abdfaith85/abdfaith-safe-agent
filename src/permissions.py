"""Plain-language permission model.

Every sensitive action is described in four plain parts before it runs:
  action — what exactly will happen
  reason — why the agent wants to do it
  scope  — the narrow limits (which file, which folder, read-only, …)
  risk   — what could go wrong if the user approves

Grants are stored locally (data/grants.json) and can be revoked by deleting
that file. Nothing is ever sent to a server.
"""
from __future__ import annotations

import json
from dataclasses import asdict, dataclass
from pathlib import Path


@dataclass
class PermissionRequest:
    skill: str
    action: str       # e.g. "قراءة الملف notes/shopping.txt"
    reason: str       # e.g. "طلبتَ البحث عن «قائمة التسوق»"
    scope: str        # e.g. "قراءة فقط، هذا الملف فقط"
    risk: str         # e.g. "لا شيء — لن أغيّر أي ملف"
    # Stable key so an "always allow" grant can be remembered, e.g.
    # "files:read:~/safe-agent-files/notes"
    grant_key: str = ""

    def render(self, language: str = "ar") -> str:
        if language == "ar":
            return (
                "🔐 طلب إذن — قبل أن أتابع:\n\n"
                f"• ماذا سأفعل: {self.action}\n"
                f"• لماذا: {self.reason}\n"
                f"• النطاق: {self.scope}\n"
                f"• المخاطر: {self.risk}\n\n"
                "اكتب «نعم» للسماح مرة واحدة، «دائمًا» للسماح دائمًا لهذا النطاق، "
                "أو «لا» للرفض."
            )
        return (
            "🔐 Permission request — before I continue:\n\n"
            f"• What I will do: {self.action}\n"
            f"• Why: {self.reason}\n"
            f"• Scope: {self.scope}\n"
            f"• Risks: {self.risk}\n\n"
            "Type \"yes\" to allow once, \"always\" to always allow this scope, "
            "or \"no\" to refuse."
        )


class PermissionStore:
    """Asks the user and remembers 'always allow' grants locally."""

    def __init__(self, path: str | Path = "data/grants.json") -> None:
        self.path = Path(path)
        self._grants: set[str] = set()
        self._load()

    def _load(self) -> None:
        if self.path.exists():
            try:
                data = json.loads(self.path.read_text(encoding="utf-8"))
                self._grants = set(data.get("always_allow", []))
            except (json.JSONDecodeError, OSError):
                self._grants = set()

    def _save(self) -> None:
        self.path.parent.mkdir(parents=True, exist_ok=True)
        self.path.write_text(
            json.dumps({"always_allow": sorted(self._grants)},
                       ensure_ascii=False, indent=2), encoding="utf-8")

    def is_granted(self, grant_key: str) -> bool:
        return bool(grant_key) and grant_key in self._grants

    def grant_always(self, grant_key: str) -> None:
        if grant_key:
            self._grants.add(grant_key)
            self._save()

    def revoke_all(self) -> None:
        self._grants.clear()
        self._save()

    def ask(self, request: PermissionRequest, language: str = "ar",
            input_fn=input) -> bool:
        """Render the request, read the answer, and return True if allowed."""
        if request.grant_key and self.is_granted(request.grant_key):
            return True
        print(request.render(language))
        answer = input_fn("> ").strip().lower()
        if answer in {"دائمًا", "دائما", "always", "always allow"}:
            self.grant_always(request.grant_key)
            return True
        if answer in {"نعم", "yes", "y", "موافق", "سماح"}:
            return True
        return False
