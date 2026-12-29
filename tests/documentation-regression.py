#!/usr/bin/env python3

import json
from pathlib import Path
import re
import shutil
import subprocess
import sys
import tempfile
from urllib.parse import unquote, urlsplit


REPO_ROOT = Path(__file__).resolve().parents[1]
# Inline links and pictures, reference definitions and HTML used in the guides.
LINK = re.compile(
    r'!?\[[^\]\n]*\]\(\s*<?([^\s)>]+)>?'
    r'|^ {0,3}\[[^\]\n]+\]:\s*<?([^\s>]+)>?'
    r'|<(?:a|img)\b[^>]*?\s(?:href|src)\s*=\s*["\']([^"\']+)["\']', re.M | re.I
)


def fail(message: str) -> None:
    print(f"documentation regression failed: {message}", file=sys.stderr)
    raise SystemExit(1)


def anchors(text: str) -> set[str]:
    # GitHub keeps hyphens, removes punctuation and numbers duplicate headings.
    result = set()
    for heading in re.findall(r"^ {0,3}#{1,6}[ \t]+(.+)$", text, re.M):
        heading = re.sub(r"\[([^]]+)\]\([^)]+\)", r"\1", heading)
        base = re.sub(r"[^\w -]", "", heading.strip().lower()).replace(" ", "-")
        slug, suffix = base, 0
        while slug in result:
            suffix += 1
            slug = f"{base}-{suffix}"
        result.add(slug)
    result.update(re.findall(r'<[^>]+\s(?:id|name)=["\']([^"\']+)["\']', text))
    return result


def check_links(documents: dict[str, str]) -> None:
    prose = {
        name: re.sub(r"^ {0,3}(```|~~~).*?^ {0,3}\1\s*$|<!--.*?-->", "", text, flags=re.M | re.S)
        for name, text in documents.items()
    }
    ids = {name: anchors(text) for name, text in prose.items()}
    for name, text in prose.items():
        source = REPO_ROOT / name
        pictures = 0
        for match in LINK.finditer(text):
            picture = match[0].lower().startswith(("!", "<img"))
            pictures += picture
            raw = next(value for value in match.groups() if value)
            url = urlsplit(raw)
            if url.scheme or url.netloc:
                continue
            path = unquote(url.path)
            target = (source.parent / path).resolve() if path else source
            if not target.is_relative_to(REPO_ROOT) or not target.exists() or (picture and not target.is_file()):
                fail(f"broken local target in {name}: {raw}")
            relative = target.relative_to(REPO_ROOT).as_posix()
            if url.fragment and unquote(url.fragment) not in ids.get(relative, set()):
                fail(f"broken anchor in {name}: {raw}")
        if name == "README.md" and not 2 <= pictures <= 6:
            fail("README must contain two to six pictures")


def verify_source_install(script: str, tag: str) -> None:
    # Run the exact pasted block outside the checkout, without network or privilege.
    with tempfile.TemporaryDirectory(prefix="shibumi-doc-install.") as temporary:
        home = Path(temporary)
        tools = home / "bin"
        tools.mkdir()
        for command, body in {
            "sudo": 'echo "sudo:$*"',
            "git": '''echo "git:$*"
mkdir -p "$5/scripts"
cp "$HOME/bin/suite" "$5/scripts/shibumi-suite"''',
            "suite": 'echo "suite:$*"',
        }.items():
            stub = tools / command
            stub.write_text(f"#!/bin/bash\nset -eu\n{body}\n", encoding="utf-8")
            stub.chmod(0o755)
        result = subprocess.run(
            ["bash"], input=script, cwd=tools, text=True, capture_output=True,
            env={"HOME": temporary, "PATH": f"{tools}:/usr/bin:/bin"}, check=True,
        )
        if result.stdout.splitlines() != [
            "sudo:pacman -S --needed ttf-material-symbols-variable",
            f"git:clone -b {tag} https://github.com/HANCORE-linux/Shibumi-Shell.git {home}/Shibumi-Shell",
            "suite:install --yes",
        ]:
            fail("source install did not run as pasted")


def check_commands(readme: str, guide: str) -> None:
    tag = "v" + (REPO_ROOT / "VERSION").read_text().strip()
    repo = "https://github.com/HANCORE-linux/Shibumi-Shell.git"
    suite = "~/Shibumi-Shell/scripts/shibumi-suite"
    install = (
        "sudo pacman -S --needed ttf-material-symbols-variable\n"
        f"git clone -b {tag} {repo} ~/Shibumi-Shell\n"
        f"{suite} install --yes"
    )
    update = (
        f"[ -d ~/Shibumi-Shell ] || git clone {repo} ~/Shibumi-Shell\n"
        f"git -C ~/Shibumi-Shell fetch origin tag {tag}\n"
        f"git -C ~/Shibumi-Shell checkout {tag}\n"
        f"{suite} update --yes"
    )
    for name, text in (("README", readme), ("install", guide)):
        blocks = re.findall(r"^```(?:ba)?sh\n(.*?)\n```$", text, re.M | re.S)
        for command in (
            install, update,
            "omarchy pkg add shibumi-shell\nshibumi-shell install --yes",
            "omarchy update\nshibumi-shell update --yes",
            "shibumi-shell uninstall --yes && omarchy pkg drop shibumi-shell",
            f"{suite} uninstall --yes",
        ):
            if blocks.count(command) != 1:
                fail(f"{name} must show this command block once: {command}")
    for shell in ("bash", "fish"):
        if shell == "bash" or shutil.which(shell):
            subprocess.run([shell, "-n"], input=f"{install}\n{update}\n", text=True, check=True)
    verify_source_install(install, tag)
    if "docs/plugin-compatibility.md" not in readme:
        fail("README is missing the plugin compatibility guide")


def check_contracts(docs: dict[str, str]) -> None:
    # Only the two migration contracts should describe the retired storage key.
    migration = {
        "ARCHITECTURE.md": "The drained suite lifecycle migrates legacy `bar.shibumi` once",
        "docs/architecture/shared-runtime-v1.md": "Runtime never revives legacy `bar.shibumi`.",
    }
    private_root = "/home/" + "hancore/Projects/"
    for name, content in docs.items():
        if any(private_root + path in content for path in ("Quickshell-Dots", "omarchy-updates-pr")):
            fail(f"private baseline path in {name}")
        if name.startswith("docs/") or name in ("README.md", "ARCHITECTURE.md"):
            if (content.count("bar.shibumi") != int(name in migration)
                    or migration.get(name, "") not in " ".join(content.split())):
                fail(f"retired State storage outside its migration context: {name}")

    suite = json.loads((REPO_ROOT / "contracts/plugin-suite-v1.json").read_text())
    count = len(suite["plugins"])
    def mentions(text: str, number: int) -> bool:
        return bool(re.search(
            rf"\b{number}\b.{{0,80}}\b(?:plugins?|roots?)\b|\b(?:plugins?|roots?)\b.{{0,80}}\b{number}\b",
            text, re.I,
        ))

    for name in ("ARCHITECTURE.md", "docs/plugins/README.md", "docs/architecture/overview.md", "docs/development/setup.md"):
        if not mentions(docs[name], count) or mentions(docs[name], 25):
            fail(f"incorrect plugin count in {name}")

    testing = docs["docs/development/testing.md"]
    compatibility = docs["docs/architecture/quattro-compatibility.md"]
    forward = "470ba00c"
    manifest = REPO_ROOT / f"contracts/baselines/omarchy-forward-compat-{forward}.json"
    revision = json.loads(manifest.read_text())["sourceRevision"]
    if f"Immutable forward-compatibility revision | `{revision}`" not in compatibility:
        fail("host compatibility record does not match the forward reference")
    for marker in (
        "contracts/baselines/omarchy-installed-package-v4.0.3.json",
        "contracts/baselines/omarchy-installed-source-parity-v4.0.3.json",
        "SHIBUMI_OMARCHY_BASELINE_VERSION=4.0.2",
        f"contracts/baselines/omarchy-forward-compat-{forward}.json",
        "./tests/omarchy-installed-package-contract-regression.sh",
        "./tests/omarchy-installed-source-parity-contract-regression.sh",
        "./tests/omarchy-forward-compat-contract-regression.sh",
        "contracts/baselines/quickshell-dots-d0896fc-v2-deec8103.json",
        "Shibumi complete contract regression passed",
        "python3 tests/native-catalog-regression.py --controls",
        "python3 tests/native-catalog-instance-selection-regression.py",
        "python3 tests/catalog-demand-regression.py --controls",
        "python3 tests/native-catalog-fallback-regression.py",
        "python3 tests/native-catalog-resource-regression.py",
        "python3 tests/all24-scoped-service-regression.py",
        "FixtureCatalogService.qml` only exposes observation IPC",
        "exact 18 service owners",
        "`--max-filesize 131072`",
        "`--max-filesize 65536`",
        "Loader destruction stops that timer",
    ):
        if marker not in testing:
            fail(f"testing guide lost baseline contract: {marker}")
    for stale in (
        "remain separate unfinished work", "consumer and mutation workflow remain unwired",
        "does not yet exercise the Bar consumer", "are not exercised as completed integrations",
        "**not transfer-time byte limits**", "all twenty-one current",
        "Existing Weather transport and lifecycle gaps remain open",
        "cross-plugin services, catalog/clone authority",
    ):
        if stale in testing:
            fail(f"stale testing guide claim: {stale}")

    gate = (REPO_ROOT / "tests/contract-regression.sh").read_text()
    for required in (
        'tests/native-catalog-regression.py" --controls',
        'tests/native-catalog-instance-selection-regression.py"',
        'tests/catalog-demand-regression.py" --controls',
    ):
        if gate.count(required) != 1:
            fail(f"complete contract lost catalog gate: {required}")

    shared = docs["docs/architecture/shared-runtime-v1.md"]
    commands = re.findall(r"`(quickshell\s+ipc[^`]*)`", shared)
    if [" ".join(cmd.split()) for cmd in commands] != [
        "quickshell ipc --pid <Quickshell.processId> call -- shell listPlugins"
    ]:
        fail("shared runtime must document only the exact catalog PID selector")
    for marker in (
        "PluginUpdateService` owns its local", "At most 64 live catalog",
        "quickshell ipc --pid <Quickshell.processId> call -- shell",
        "includes observed descendants in warm-cycle CPU accounting",
        "active Control Center page holds its", "all-suite gate",
    ):
        if marker not in shared:
            fail(f"shared runtime lost catalog integration contract: {marker}")

    bluetooth = "\n".join(" ".join(text.split()) for text in (
        docs["ARCHITECTURE.md"], docs["docs/phase2-ownership-map.md"],
        docs["docs/plugins/README.md"], docs["docs/release-readiness.md"],
        docs["docs/v1-widget-parity-audit.md"],
        (REPO_ROOT / "tests/fixtures/ControlCenterTestPanel.qml").read_text(),
    )).lower()
    for stale in (
        "one hidden registered `omarchy.bluetooth` component",
        "complete official `omarchy.bluetooth` backend",
        "official `omarchy.bluetooth` |",
        "one shared official backend with local v1-style widgets",
        "the adapter has only two bounded action timers",
        "shibumi bluetooth presentation over omarchy's bluez and audio owner",
        "presentation and service facade have no bluetooth/pipewire import, process, timer, or file watcher",
    ):
        if stale in bluetooth:
            fail(f"stale Bluetooth ownership claim: {stale}")
    if "at most one temporary 30-second retry/expiry timer per native adapter" not in bluetooth:
        fail("Bluetooth teardown guard timer is missing from the timer inventory")


def main() -> None:
    # Include newly added pages and skip pending deletions before staging a patch.
    if (REPO_ROOT / ".git").exists():
        names = subprocess.check_output(
            ["git", "ls-files", "-z", "--cached", "--others", "--exclude-standard", "*.md"],
            cwd=REPO_ROOT, text=True,
        ).split("\0")
        paths = (REPO_ROOT / name for name in names if name)
    else:
        paths = REPO_ROOT.rglob("*.md")  # Exported source fixture.
    docs = {
        path.relative_to(REPO_ROOT).as_posix(): path.read_text(encoding="utf-8")
        for path in paths if path.is_file()
    }
    check_links(docs)
    check_commands(docs["README.md"], docs["docs/install.md"])
    check_contracts(docs)
    print(f"documentation regression passed ({len(docs)} Markdown files)")


if __name__ == "__main__":
    main()
