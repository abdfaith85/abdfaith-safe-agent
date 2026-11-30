"""Tests for Abdfaith Safe Agent — sandbox, permissions, registry, skills."""
import sys
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parent.parent))

from src.permissions import PermissionRequest, PermissionStore
from src.sandbox import Sandbox, SandboxDenied
from src.skills.registry import SkillRegistry, SkillSpec


def test_sandbox_rejects_path_escape(tmp_path):
    allowed = tmp_path / "allowed"
    allowed.mkdir()
    (tmp_path / "secret.txt").write_text("secret", encoding="utf-8")
    box = Sandbox({"allowed_files_dir": str(allowed)}, data_dir=str(tmp_path / "data"))
    try:
        box.read_text_file("../secret.txt")
    except SandboxDenied:
        return  # expected
    raise AssertionError("path escape was not denied")


def test_permission_store_grant_and_revoke(tmp_path):
    store = PermissionStore(tmp_path / "grants.json")
    assert not store.is_granted("files:read:x")
    store.grant_always("files:read:x")
    assert store.is_granted("files:read:x")
    store.revoke_all()
    assert not store.is_granted("files:read:x")


def test_permission_ask_yes_and_no(tmp_path):
    store = PermissionStore(tmp_path / "grants.json")
    req = PermissionRequest(skill="files", action="قراءة a.txt",
                            reason="اختبار", scope="قراءة فقط", risk="لا شيء")
    assert store.ask(req, input_fn=lambda _: "نعم") is True
    assert store.ask(req, input_fn=lambda _: "لا") is False


def test_registry_rejects_unvetted_skill(tmp_path):
    box = Sandbox({}, data_dir=str(tmp_path / "data"))
    store = PermissionStore(tmp_path / "grants.json")

    class FakeSkill:
        def __init__(self, **kw):
            pass

    specs = [SkillSpec("fake", "unvetted", "read-only", False, FakeSkill)]
    registry = SkillRegistry(specs, sandbox=box, grants=store)
    assert registry.get("fake") is None
    assert registry.list() == []
