"""Web search skill — read-only.

Sends only the search query to a public search endpoint (DuckDuckGo HTML,
no API key). No file access, no personal data, no tracking parameters.
Results are summaries with links; the agent never clicks or downloads.
"""
from __future__ import annotations

import html
import re
from urllib.parse import quote_plus

from ..permissions import PermissionStore
from ..sandbox import Sandbox


class WebSearchSkill:
    name = "web_search"

    def __init__(self, sandbox: Sandbox, grants: PermissionStore,
                 language: str = "ar") -> None:
        self.sandbox = sandbox
        self.grants = grants
        self.language = language

    def _t(self, ar: str, en: str) -> str:
        return ar if self.language == "ar" else en

    def search(self, query: str, limit: int = 5) -> str:
        url = f"https://html.duckduckgo.com/html/?q={quote_plus(query)}"
        try:
            page = self.sandbox.http_get(url)
        except Exception as exc:
            return self._t(f"⚠️ تعذّر البحث على الويب: {exc}",
                           f"⚠️ Web search failed: {exc}")
        titles = re.findall(r'class="result__a"[^>]*>(.*?)</a>', page)
        snippets = re.findall(r'class="result__snippet"[^>]*>(.*?)</a>', page)
        if not titles:
            return self._t(f"🔍 لم أجد نتائج لـ «{query}».",
                           f"🔍 No results for '{query}'.")
        lines = [self._t(f"🔍 نتائج البحث عن «{query}»:",
                         f"🔍 Results for '{query}':")]
        for title, snippet in list(zip(titles, snippets))[:limit]:
            clean_title = html.unescape(re.sub(r"<[^>]+>", "", title)).strip()
            clean_snippet = html.unescape(re.sub(r"<[^>]+>", "", snippet)).strip()
            lines.append(f"• {clean_title}")
            if clean_snippet:
                lines.append(f"  {clean_snippet}")
        return "\n".join(lines)

    def run(self, text: str) -> str:
        m = re.search(r"(?:ابحث عن|بحث عن|ابحث|search for|search)\s+(.+)",
                      text, re.IGNORECASE)
        query = m.group(1).strip() if m else text.strip()
        return self.search(query)
