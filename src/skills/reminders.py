"""Reminders skill — local timed reminders in data/reminders.json.

v0.1 stores the reminder; delivery (Telegram/WhatsApp push at the due time)
arrives with the messaging channels in v0.2.0.
"""
from __future__ import annotations

import re

from ..permissions import PermissionStore
from ..sandbox import Sandbox


class RemindersSkill:
    name = "reminders"

    def __init__(self, sandbox: Sandbox, grants: PermissionStore,
                 language: str = "ar") -> None:
        self.sandbox = sandbox
        self.grants = grants
        self.language = language

    def _t(self, ar: str, en: str) -> str:
        return ar if self.language == "ar" else en

    def _reminders(self) -> list[dict]:
        data = self.sandbox.load_json("reminders")
        return data if isinstance(data, list) else []

    def add(self, when: str, text: str) -> str:
        items = self._reminders()
        items.append({"when": when, "text": text, "done": False})
        self.sandbox.save_json("reminders", items)
        return self._t(
            f"⏰ سأذكّرك: «{text}» — {when}. (يُحفَظ محليًا؛ التنبيه عبر "
            "تيليجرام/واتساب يصل في الإصدار 0.2.0)",
            f"⏰ Reminder set: '{text}' — {when}. (Stored locally; "
            "Telegram/WhatsApp delivery arrives in v0.2.0)")

    def run(self, text: str) -> str:
        # "ذكّرني غدًا الساعة 9 بالاتصال بأحمد" / "remind me tomorrow at 9 to call Ahmed"
        m = re.search(r"(?:ذكّرني|remind me)\s+(.+?)\s+(?:ب|to)\s+(.+)$",
                      text, re.IGNORECASE)
        if m:
            return self.add(m.group(1).strip(), m.group(2).strip())
        items = [r for r in self._reminders() if not r.get("done")]
        if not items:
            return self._t("⏰ لا توجد تذكيرات قادمة.",
                           "⏰ No upcoming reminders.")
        lines = [self._t("⏰ التذكيرات القادمة:", "⏰ Upcoming reminders:")]
        lines += [f"• {r.get('when', '')} — {r.get('text', '')}" for r in items]
        return "\n".join(lines)
