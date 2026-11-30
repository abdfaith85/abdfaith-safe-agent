"""Core agent loop: route a user request to one vetted skill, inside the sandbox.

Design rules (see ARCHITECTURE.md / SECURITY.md):
- The agent never touches files, network, or storage directly. Only skills do,
  and only through the Sandbox object passed to them.
- A skill that is not registered and vetted cannot run — the registry rejects it.
- Any sensitive action first goes through the plain-language permission check.
"""
from __future__ import annotations

import re
from dataclasses import dataclass

from .permissions import PermissionRequest, PermissionStore
from .sandbox import Sandbox
from .skills.registry import SkillRegistry, build_default_registry


@dataclass
class AgentConfig:
    language: str = "ar"
    timezone: str = "Asia/Amman"


class SafeAgent:
    """Routes plain-text requests to the 5 vetted skills."""

    # Simple keyword routing for v0.1 (Arabic + English). A real NLU/router
    # can replace this later without changing skills or permissions.
    ROUTES = [
        (r"(حدث|أحداث|تقويم|موعد|calendar|event|appointment)", "calendar"),
        (r"(ملف|ملفات|ابحث في|اقرأ|file|folder|read)", "files"),
        (r"(ابحث|بحث|ما هو|ما هي|أخبار|search|what is|news)", "web_search"),
        (r"(ملاحظة|ملاحظات|دوّن|سجّل|note|notes)", "notes"),
        (r"(ذكّرني|تذكير|ذكّر|remind|reminder)", "reminders"),
    ]

    def __init__(self, config: dict | None = None,
                 registry: SkillRegistry | None = None,
                 grants: PermissionStore | None = None) -> None:
        config = config or {}
        agent_cfg = config.get("agent", {})
        self.language = agent_cfg.get("language", "ar")
        self.timezone = agent_cfg.get("timezone", "Asia/Amman")
        self.sandbox = Sandbox(config.get("sandbox", {}),
                               data_dir=config.get("storage", {}).get("data_dir", "./data"))
        self.grants = grants or PermissionStore()
        enabled = config.get("skills", {}).get("enabled")
        self.registry = registry or build_default_registry(
            sandbox=self.sandbox, grants=self.grants, language=self.language,
            enabled=enabled)

    # -- routing ---------------------------------------------------------
    def _route(self, text: str) -> str | None:
        lowered = text.lower()
        for pattern, skill in self.ROUTES:
            if re.search(pattern, lowered):
                return skill
        return None

    def _t(self, ar: str, en: str) -> str:
        return ar if self.language == "ar" else en

    # -- main entry ------------------------------------------------------
    def handle(self, text: str) -> str:
        """Handle one user request and return a reply string."""
        skill_name = self._route(text)
        if skill_name is None:
            return self._t(
                "عذرًا، لم أفهم الطلب. يمكنني مساعدتك في: التقويم، الملفات، "
                "البحث على الويب، الملاحظات، والتذكيرات.",
                "Sorry, I didn't understand. I can help with: calendar, files, "
                "web search, notes, and reminders.",
            )
        skill = self.registry.get(skill_name)
        if skill is None:
            return self._t(
                f"المهارة «{skill_name}» غير مفعّلة في هذا الإعداد.",
                f"The skill '{skill_name}' is not enabled in this setup.",
            )
        try:
            return skill.run(text)
        except PermissionError as exc:
            return self._t(
                f"⛔ لم أنفّذ الطلب لأن الإذن رُفض أو لم يُمنح: {exc}",
                f"⛔ I didn't run that because permission was denied or not granted: {exc}",
            )
        except Exception as exc:  # keep the agent alive on skill errors
            return self._t(
                f"⚠️ حدث خطأ أثناء تنفيذ «{skill_name}»: {exc}",
                f"⚠️ An error occurred while running '{skill_name}': {exc}",
            )

    def request_permission(self, request: PermissionRequest) -> bool:
        """Ask the user in plain language; used by skills for sensitive acts."""
        return self.grants.ask(request, language=self.language)
