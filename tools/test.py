#!/usr/bin/env python3
"""Run bundle regression checks and deterministic Luau lifecycle/state checks.
Usage: LUAU=/path/to/luau python3 tools/test.py
The Roblox model does not replace in-engine visual/input validation.
"""
import importlib.util
import os
import shutil
import subprocess
import sys
from pathlib import Path
import tempfile

sys.dont_write_bytecode = True

ROOT = Path(__file__).resolve().parent.parent
spec = importlib.util.spec_from_file_location("build_dist", ROOT / "tools/build-dist.py")
build = importlib.util.module_from_spec(spec)
spec.loader.exec_module(build)
literal = '"  hello,   world! -- literal  "'
assert literal in build.minify_luau(f"local s = {literal} -- comment\nreturn s")
assert "[=[ a   b ]=]" in build.minify_luau("return [=[ a   b ]=]")
bundle, _, _ = build.build()
assert bundle == (ROOT / "dist/main.luau").read_text(), "Rebuild dist"
runner = os.environ.get("LUAU") or shutil.which("luau")
assert runner, "Set LUAU to the Luau CLI path"
template = (ROOT / "tests/runtime.luau").read_text()
# Workspace-owned temporary directory.
with tempfile.TemporaryDirectory(dir=ROOT / "tests") as folder:
    script = Path(folder) / "runtime.luau"
    demo = (ROOT / "examples/test-all.luau").read_text()
    template = template.replace("-- TEST_ALL_BODY", demo[demo.index("ExodusUi:RegisterAsset"):])
    script.write_text(template.replace("local loadLibrary = BUNDLE_FACTORY", "local loadLibrary = " + "function()\n" + bundle + "\nend"))
    subprocess.run([runner, str(script)], check=True, cwd=ROOT)
print("Bundle literal preservation and freshness checks passed")
