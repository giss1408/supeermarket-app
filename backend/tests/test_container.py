"""Container settings that keep the server alive for weeks: no zombie processes.

A shell-form HEALTHCHECK runs `/bin/sh -c "<cmd>"`. When a check times out Docker kills
the shell, and its child is re-parented to PID 1 (gunicorn, caddy or a shell loop), which
may never reap it: one zombie per timed-out check, until pids_limit is reached and the
server can no longer start a worker or run its health check (scolaris and eventAfrik,
2026-12-07: 188 zombies). Two guards: every check in exec form, and an init process
(tini, `init: true`) as PID 1."""

import re
from pathlib import Path

import yaml

REPO = Path(__file__).resolve().parents[2]


def _dockerfiles() -> list[Path]:
    skip = {"node_modules", ".dart_tool", ".venv", "build"}
    return [p for p in REPO.rglob("Dockerfile*") if not skip.intersection(p.parts)]


def _healthchecks() -> list[tuple[Path, str]]:
    """Each HEALTHCHECK instruction, with its continuation lines joined."""
    found = []
    for path in _dockerfiles():
        text = re.sub(r"\\\n\s*", " ", path.read_text())
        found += [
            (path.relative_to(REPO), line.strip())
            for line in text.splitlines()
            if line.lstrip().startswith("HEALTHCHECK")
        ]
    return found


def test_every_dockerfile_healthcheck_is_in_exec_form():
    checks = _healthchecks()
    assert checks, "no HEALTHCHECK found"
    shell_form = [
        c for c in checks if not re.search(r"\bCMD \[", c[1]) and not c[1].endswith("NONE")
    ]
    assert not shell_form, (
        f"shell-form HEALTHCHECK leaks a zombie per timed-out check: {shell_form}"
    )


def test_every_compose_healthcheck_is_in_exec_form():
    services = yaml.safe_load((REPO / "compose.platform.yaml").read_text())["services"]
    shell_form = {
        name: s["healthcheck"]["test"]
        for name, s in services.items()
        if "healthcheck" in s and s["healthcheck"]["test"][0] != "CMD"
    }
    assert not shell_form, f"shell-form healthcheck in compose: {shell_form}"


def test_every_platform_service_runs_an_init_process():
    services = yaml.safe_load((REPO / "compose.platform.yaml").read_text())[
        "services"
    ]  # resolves the `<<: *common` merges
    assert services, "no services parsed"
    missing = [name for name, s in services.items() if s.get("init") is not True]
    assert not missing, f"services without `init: true` (PID 1 would not reap zombies): {missing}"
