"""Files skill — read-only, inside one allowed folder only.

All access goes through Sandbox, which denies any path outside the allowed
folder. Reading a file asks first in plain language (it reveals file content
to the agent), and writing is not offered at all in v0.1.
"""
from __future__ import annotations

import re

from ..permissions import PermissionRequest, PermissionStore
from ..sandbox import Sandbox, SandboxDenied


class FilesSkill:
    name = "files"

    def __init__(self, sandbox: Sandbox, grants: PermissionStore,
                 language: str = "ar") -> None:
        self.sandbox = sandbox
        self.grants = grants
        self.language = language

    def _t(self, ar: str, en: str) -> str:
        return ar if self.language == "ar" else en

    def _ask_read(self, relative: str) -> bool:
        req = PermissionRequest(
            skill="files",
            action=self._t(f"قراءة الملف: {relative}",
                           f"Read the file: {relative}"),
            reason=self._t("طلبتَ قراءة أو البحث في هذا الملف",
                           "You asked to read or search this file"),
            scope=self._t("قراءة فقط، هذا الملف فقط، داخل المجلد المسموح",
                          "Read-only, this file only, inside the allowed folder"),
            risk=self._t("لا شيء — لن أغيّر الملف ولن أرسل محتواه لأي مكان",
                         "None — I won't change the file or send its content anywhere"),
            grant_key=f"files:read:{relative}",
        )
        return self.grants.ask(req, language=self.language)

    def run(self, text: str) -> str:
        m = re.search(r"(?:اقرأ|read)\s+(\S+)", text, re.IGNORECASE)
        if m:
            relative = m.group(1).strip()
            if not self._ask_read(relative):
                raise PermissionError(self._t("رفضتَ قراءة الملف.", "You declined to read the file."))
            try:
                content = self.sandbox.read_text_file(relative)
            except (FileNotFoundError, SandboxDenied) as exc:
                return self._t(f"⚠️ لا يمكن قراءة الملف: {exc}",
                               f"⚠️ Cannot read the file: {exc}")
            preview = content[:2000]
            return self._t(f"📄 محتوى {relative}:\n\n{preview}",
                           f"📄 Contents of {relative}:\n\n{preview}")

        m = re.search(r"(?:ابحث في|search)\s+(.+)", text, re.IGNORECASE)
        query = m.group(1).strip() if m else text.strip()
        try:
            hits = self.sandbox.search_files(query)
        except SandboxDenied as exc:
            return self._t(f"⛔ {exc}", f"⛔ {exc}")
        if not hits:
            return self._t(f"🔍 لم أجد «{query}» في أي ملف داخل المجلد المسموح.",
                           f"🔍 No file in the allowed folder contains '{query}'.")
        lines = [self._t("🔍 وجدتُ المطابقة في:", "🔍 Found matches in:")]
        lines += [f"• {h}" for h in hits]
        return "\n".join(lines)
