#!/usr/bin/env python3
"""Run bundle regression checks and deterministic Luau lifecycle/state checks.
Usage: LUAU=/path/to/luau python3 tools/test.py
The Roblox model does not replace in-engine visual/input validation.
"""
import importlib.util
import os
import re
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
# Validate the public catalog against the actual PNGs, including builtin aliases.
assets = (ROOT / "src/theme/assets.luau").read_text()
catalog = ROOT / "assets/catalog"
entries = re.findall(r'Id = "([^"]+)", File = "([^"]+)"', assets)
assert len(entries) == len(dict(entries)), "Duplicate asset ID"
files = {file for _, file in entries}
assert files == {p.name for p in catalog.glob("*.png")}, "Catalog and PNGs differ"
for file in re.findall(r'Image = "([^"]+\.png)"', assets):
    assert (ROOT / "assets" / file).is_file() or file in files, file
for path in [*(ROOT / "assets").glob("*.png"), *catalog.glob("*.png")]:
    assert path.read_bytes().startswith(b"\x89PNG\r\n\x1a\n"), path
bundle, _, _ = build.build()
assert bundle == (ROOT / "dist/main.luau").read_text(), "Rebuild dist"
runner = os.environ.get("LUAU") or shutil.which("luau")
assert runner, "Set LUAU to the Luau CLI path"
subprocess.run([runner, str(ROOT / "tests/fade.luau")], check=True, cwd=ROOT)
template = (ROOT / "tests/runtime.luau").read_text()
template += "\n" + (ROOT / "tests/professional.luau").read_text()
# Workspace-owned temporary directory.
with tempfile.TemporaryDirectory(dir=ROOT / "tests") as folder:
    script = Path(folder) / "runtime.luau"
    demo = (ROOT / "examples/test-all.luau").read_text()
    registry = (ROOT / "src/ui/tab.luau").read_text().split("local components = {", 1)[1].split("}", 1)[0]
    missing = set(re.findall(r'"(\w+)"', registry)) - set(re.findall(r":Add(\w+)\(", demo))
    assert not missing, f"Test All lacks examples for {sorted(missing)}"
    template = template.replace("-- TEST_ALL_BODY", demo[demo.index("local function mount()"):])
    for filename, variable in [("basic.luau", "ExodusUi"), ("showcase.luau", "UI")]:
        code = (ROOT / "examples" / filename).read_text().split("))()", 1)[1]
        template += f"\ndo\nlocal {variable} = loadLibrary()\n{code}\n{variable}:Destroy(true)\nend\n"
    script.write_text(template.replace("local loadLibrary = BUNDLE_FACTORY", "local loadLibrary = " + "function()\n" + bundle + "\nend"))
    subprocess.run([runner, str(script)], check=True, cwd=ROOT)
print("Basic and showcase checks passed")
print("Bundle literal preservation and freshness checks passed")
