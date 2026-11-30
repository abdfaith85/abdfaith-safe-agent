"""Vetted skill registry.

A skill can run ONLY if it is listed here with:
  - a name, a short description, and its permission level
  - a `vetted` flag (True only after the SECURITY.md checklist was passed)
  - a factory that builds it with a Sandbox (skills never get raw access)

Adding a skill means: write the module, pass the checklist, set vetted=True,
and list it here. Anything not listed is rejected by SafeAgent.
"""
from __future__ import annotations

from dataclasses import dataclass
from typing import Callable

from ..permissions import PermissionStore
from ..sandbox import Sandbox
from . import calendar, files, notes, reminders, web_search


@dataclass
class SkillSpec:
    name: str
    description: str
    permission_level: str   # "read-only" | "writes-local-data" | "sensitive"
    vetted: bool
    factory: Callable[..., object]


# The 5 safe tools of v0.1 — nothing else is registered.
_SPECS: list[SkillSpec] = [
    SkillSpec("calendar", "View and add calendar events (local only)",
              "writes-local-data", True, calendar.CalendarSkill),
    SkillSpec("files", "Search and read text files inside one allowed folder",
              "read-only", True, files.FilesSkill),
    SkillSpec("web_search", "Read-only web search, no data sent except the query",
              "read-only", True, web_search.WebSearchSkill),
    SkillSpec("notes", "Create and search local notes",
              "writes-local-data", True, notes.NotesSkill),
    SkillSpec("reminders", "Create local timed reminders",
              "writes-local-data", True, reminders.RemindersSkill),
]


class SkillRegistry:
    def __init__(self, specs: list[SkillSpec], sandbox: Sandbox,
                 grants: PermissionStore, language: str = "ar",
                 enabled: list[str] | None = None) -> None:
        self._skills: dict[str, object] = {}
        allowed = set(enabled) if enabled else {s.name for s in specs}
        for spec in specs:
            if not spec.vetted:
                continue  # unvetted skills never load, even if listed
            if spec.name not in allowed:
                continue
            self._skills[spec.name] = spec.factory(
                sandbox=sandbox, grants=grants, language=language)

    def get(self, name: str):
        return self._skills.get(name)

    def list(self) -> list[str]:
        return sorted(self._skills)


def build_default_registry(sandbox: Sandbox, grants: PermissionStore,
                           language: str = "ar",
                           enabled: list[str] | None = None) -> SkillRegistry:
    return SkillRegistry(_SPECS, sandbox=sandbox, grants=grants,
                         language=language, enabled=enabled)
