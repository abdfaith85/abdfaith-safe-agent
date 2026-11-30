"""Calendar skill — local-only events stored in data/calendar.json.

Read-only listing needs no permission. Adding an event asks first, in plain
language, because it writes the user's data.
"""
from __future__ import annotations

import re
from datetime import date

from ..permissions import PermissionRequest, PermissionStore
from ..sandbox import Sandbox


class CalendarSkill:
    name = "calendar"

    def __init__(self, sandbox: Sandbox, grants: PermissionStore,
                 language: str = "ar") -> None:
        self.sandbox = sandbox
        self.grants = grants
        self.language = language

    def _t(self, ar: str, en: str) -> str:
        return ar if self.language == "ar" else en

    def _events(self) -> list[dict]:
        data = self.sandbox.load_json("calendar")
        return data if isinstance(data, list) else []

    def list_today(self) -> str:
        today = str(date.today())
        events = [e for e in self._events() if e.get("date") == today]
        if not events:
            return self._t(f"📅 لا توجد أحداث اليوم ({today}).",
                           f"📅 No events today ({today}).")
        lines = [self._t(f"📅 أحداث اليوم ({today}):",
                         f"📅 Today's events ({today}):")]
        lines += [f"• {e.get('time', '')} — {e.get('title', '')}" for e in events]
        return "\n".join(lines)

    def add_event(self, title: str, when: str) -> str:
        req = PermissionRequest(
            skill="calendar",
            action=self._t(f"إضافة حدث «{title}» في {when} إلى تقويمك المحلي",
                           f"Add event '{title}' at {when} to your local calendar"),
            reason=self._t("طلبتَ إضافة هذا الحدث",
                           "You asked to add this event"),
            scope=self._t("كتابة في ملف التقويم المحلي فقط؛ لا إرسال لأي خادم",
                          "Write to the local calendar file only; nothing sent to any server"),
            risk=self._t("منخفض — يمكنك حذف الحدث لاحقًا من الملف نفسه",
                         "Low — you can delete the event later from the same file"),
            grant_key="calendar:add",
        )
        if not self.grants.ask(req, language=self.language):
            raise PermissionError(self._t("رفضتَ إضافة الحدث.", "You declined to add the event."))
        events = self._events()
        events.append({"date": str(date.today()), "time": when, "title": title})
        self.sandbox.save_json("calendar", events)
        return self._t(f"✅ أضفت الحدث «{title}» في {when}.",
                       f"✅ Added event '{title}' at {when}.")

    def run(self, text: str) -> str:
        # "أضف حدث X الساعة Y" / "add event X at Y"
        m = re.search(r"(?:أضف حدث|add event)\s+(.+?)\s+(?:الساعة|at)\s+(.+)$",
                      text, re.IGNORECASE)
        if m:
            return self.add_event(m.group(1).strip(), m.group(2).strip())
        return self.list_today()
