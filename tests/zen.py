#!/usr/bin/env python3
"""Runs ol-zen on a made-up Zen profile in a temporary folder."""
import importlib.util
import json
import os
import subprocess
import sys
import tempfile
from importlib.machinery import SourceFileLoader
from pathlib import Path

sys.dont_write_bytecode = True
repo = Path(__file__).resolve().parent.parent
loader = SourceFileLoader("ol_zen", str(repo / "bin/ol-zen"))
ol_zen = importlib.util.module_from_spec(importlib.util.spec_from_loader("ol_zen", loader))
loader.exec_module(ol_zen)
failed = False


def check(what, good, detail=""):
    global failed
    print(f"  {'ok   ' if good else 'FAIL '} {what}")
    if not good:
        failed = True
        print("       ", detail)


print("== ol-zen on a made-up profile")
with tempfile.TemporaryDirectory(prefix="ol-zen-test.") as tmp:
    tmp = Path(tmp)
    profile, config = tmp / "profile", tmp / "config/omarchy-lite"
    profile.mkdir()
    config.mkdir(parents=True)
    want = json.loads((repo / "config/zen/zen.example.json").read_text())
    (config / "zen.json").write_text(json.dumps(want))
    (profile / "containers.json").write_text(json.dumps({"lastUserContextId": 0, "identities": []}))
    mine = {"uuid": "{mine}", "name": "Mine"}
    (profile / "zen-sessions.jsonlz4").write_bytes(ol_zen.pack({"spaces": [mine], "tabs": ["é" * 500]}))

    def files():
        return {p.name: p.read_bytes() for p in profile.iterdir() if p.is_file()}

    def run(*args):
        return subprocess.run([sys.executable, repo / "bin/ol-zen", "--profile", profile, *args], capture_output=True,
                              text=True, env={**os.environ, "HOME": str(tmp), "XDG_CONFIG_HOME": str(tmp / "config")})

    before = files()
    r = run("--dry-run")
    check("--dry-run works and changes nothing", r.returncode == 0 and "Would add" in r.stdout and files() == before, r)
    r = run()
    check("adds everything", r.returncode == 0, r)
    session = ol_zen.unpack((profile / "zen-sessions.jsonlz4").read_bytes())
    names = {s["name"] for s in session["spaces"]}
    check("the spaces are there", {s["name"] for s in want.get("spaces", [])} <= names, names)
    check("your own space and tabs are kept", session["spaces"][0] == mine and session["tabs"] == ["é" * 500])
    backups = list(profile.glob("omarchy-lite-backup-*"))
    check("the old files are backed up", len(backups) == 1 and {p.name: p.read_bytes() for p in backups[0].iterdir()} == before)
    after = files()
    r = run()
    check("a second run changes nothing", r.returncode == 0 and "already has everything" in r.stdout and files() == after, r)
sys.exit(failed)
