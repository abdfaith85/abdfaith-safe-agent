"""Abdfaith Safe Agent — sandboxed-by-default personal agent.

Original code, written for this project. No third-party agent code is used.
Run:  python -m src.main            (interactive terminal mode)
       python -m src.main --once "…" (single request, then exit)
"""
from __future__ import annotations

import argparse
import sys
from pathlib import Path

# Allow `python -m src.main` from the project root.
sys.path.insert(0, str(Path(__file__).resolve().parent.parent))

from src.agent import SafeAgent
from src.permissions import PermissionStore


def load_config(path: str = "config.yaml") -> dict:
    """Load YAML config if present, else fall back to safe defaults."""
    try:
        import yaml  # type: ignore
    except ImportError:
        return {}
    p = Path(path)
    if not p.exists():
        return {}
    with p.open(encoding="utf-8") as f:
        return yaml.safe_load(f) or {}


def build_parser() -> argparse.ArgumentParser:
    parser = argparse.ArgumentParser(
        description="وكيل عبد الإيمان الآمن — Safe-by-default personal agent"
    )
    parser.add_argument("--once", metavar="TEXT", help="Handle one request and exit")
    parser.add_argument("--config", default="config.yaml", help="Path to config.yaml")
    parser.add_argument("--lang", choices=["ar", "en"], default=None,
                        help="UI language (overrides config)")
    return parser


def main(argv: list[str] | None = None) -> int:
    args = build_parser().parse_args(argv)
    config = load_config(args.config)
    if args.lang:
        config.setdefault("agent", {})["language"] = args.lang

    agent = SafeAgent(config=config, grants=PermissionStore())
    lang = agent.language

    if args.once:
        print(agent.handle(args.once))
        return 0

    greeting = (
        "👋 أهلًا بك في وكيل عبد الإيمان الآمن.\n"
        "أنا أعمل داخل صندوق رمل، وأطلب إذنك بلغة بسيطة قبل أي إجراء حساس.\n"
        "جرّب: «ما أحداث اليوم؟» أو «ذكّرني غدًا الساعة 9 صباحًا بالاتصال بأحمد».\n"
        "اكتب «خروج» للإنهاء."
        if lang == "ar" else
        "👋 Welcome to Abdfaith Safe Agent.\n"
        "I run inside a sandbox and ask your permission in plain language "
        "before any sensitive action.\n"
        "Try: \"What are today's events?\" or \"Remind me tomorrow at 9am to call Ahmed\".\n"
        "Type \"exit\" to quit."
    )
    print(greeting)
    while True:
        try:
            text = input("\n> ").strip()
        except (EOFError, KeyboardInterrupt):
            print("\n👋 " + ("إلى اللقاء!" if lang == "ar" else "Goodbye!"))
            return 0
        if text.lower() in {"exit", "quit", "خروج", "انهاء", "إنهاء"}:
            print("👋 " + ("إلى اللقاء!" if lang == "ar" else "Goodbye!"))
            return 0
        if not text:
            continue
        print(agent.handle(text))


if __name__ == "__main__":
    raise SystemExit(main())
