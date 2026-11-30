"""Notes skill — local notes in data/notes.json. Nothing leaves the device."""
from __future__ import annotations

import re
from datetime import datetime

from ..permissions import PermissionStore
from ..sandbox import Sandbox


class NotesSkill:
    name = "notes"

    def __init__(self, sandbox: Sandbox, grants: PermissionStore,
                 language: str = "ar") -> None:
        self.sandbox = sandbox
        self.grants = grants
        self.language = language

    def _t(self, ar: str, en: str) -> str:
        return ar if self.language == "ar" else en

    def _notes(self) -> list[dict]:
        data = self.sandbox.load_json("notes")
        return data if isinstance(data, list) else []

    def add(self, text: str) -> str:
        notes = self._notes()
        notes.append({"created": datetime.now().isoformat(timespec="minutes"),
                      "text": text})
        self.sandbox.save_json("notes", notes)
        return self._t("✅ حفظت الملاحظة محليًا.",
                       "✅ Note saved locally.")

    def search(self, query: str) -> str:
        hits = [n for n in self._notes() if query.lower() in n.get("text", "").lower()]
        if not hits:
            return self._t(f"📝 لا توجد ملاحظة تحتوي «{query}».",
                           f"📝 No note contains '{query}'.")
        lines = [self._t(f"📝 وجدت {len(hits)} ملاحظة:", f"📝 Found {len(hits)} note(s):")]
        lines += [f"• [{n.get('created', '')}] {n.get('text', '')}" for n in hits]
        return "\n".join(lines)

    def run(self, text: str) -> str:
        m = re.search(r"(?:دوّن|سجّل|note)\s+(.+)", text, re.IGNORECASE)
        if m:
            return self.add(m.group(1).strip())
        m = re.search(r"(?:ابحث في الملاحظات عن|ملاحظات عن)\s+(.+)", text,
                      re.IGNORECASE)
        query = m.group(1).strip() if m else text.strip()
        return self.search(query)
