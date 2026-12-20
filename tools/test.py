#!/usr/bin/env python3
"""Check literal preservation, source and bundle parity, and UI contracts."""
import importlib.util
import json
import os
import shutil
import subprocess
import sys
import tempfile
from pathlib import Path

sys.dont_write_bytecode = True
ROOT = Path(__file__).resolve().parent.parent


def long_string(source):
    marker = "="
    while f"]{marker}]" in source:
        marker += "="
    return f"[{marker}[{source}]{marker}]"


def modular_factory(build):
    paths = build.collect(build.INIT)
    sources = ",\n".join(
        f"  [{json.dumps(path.relative_to(ROOT).as_posix())}] = {long_string(path.read_text(encoding='utf-8'))}"
        for path in paths
    )
    return f"""function()
local sources = {{
{sources}
}}
local folder = {{}}
for path in pairs(sources) do
  local target = folder
  for segment in path:gsub("%.luau$", ""):gmatch("[^/]+") do
    if not target[segment] then target[segment] = {{ Parent = target }} end
    target = target[segment]
  end
  target.Path = path
end
local loaded, resolving = {{}}, {{}}
local function import(module)
  assert(module and module.Path, "require must reference a ModuleScript")
  assert(not resolving[module], "cyclic ModuleScript dependency")
  if loaded[module] then return loaded[module] end
  local chunk = assert(loadstring(sources[module.Path], "=" .. module.Path))
  local context = setmetatable({{ script = module, require = import }}, {{ __index = getfenv() }})
  setfenv(chunk, context)
  resolving[module] = true
  local result = chunk()
  resolving[module] = nil
  loaded[module] = result
  return result
end
return import(folder.init)
end"""


def main():
    spec = importlib.util.spec_from_file_location("build_dist", ROOT / "tools/build-dist.py")
    build = importlib.util.module_from_spec(spec)
    spec.loader.exec_module(build)
    for literal in ('"  hello,   world! -- literal  "', "[=[ a   b ]=]", r'"\001\005"', '"EXODUSLITERAL0TOKEN"'):
        assert literal in build.minify_luau(f"return {literal}")
    assert "T> =" in build.minify_luau("type Box<T> = {value:T}")
    assert "- -" in build.minify_luau("return 1 - -2")
    symbols = "local EXODUSLITERAL0TOKEN = 1; return EXODUSLITERAL0TOKEN, 'two'"
    assert "EXODUSLITERAL0TOKEN" in build.minify_luau(symbols)
    bundle, _, _ = build.build()
    assert bundle == (ROOT / "dist/main.luau").read_text(encoding="utf-8"), "Rebuild dist"
    runner = os.environ.get("LUAU") or shutil.which("luau")
    assert runner, "Set LUAU to the Luau CLI path"

    examples = {path.stem: path.read_text(encoding="utf-8") for path in (ROOT / "examples").glob("*.luau")}
    example_code = ",\n".join(f"  [{json.dumps(name)}] = {long_string(source)}" for name, source in examples.items())
    cases = (ROOT / "tests/runtime.luau").read_text(encoding="utf-8")
    cases = cases.replace("-- EXAMPLES", f"local examples = {{\n{example_code}\n}}")
    cases = cases.replace("-- BUNDLE_SOURCE", f"local BUNDLE_SOURCE = {long_string(bundle)}")
    factories = {
        "modules": modular_factory(build),
        "bundle": f"function()\n{bundle}\nend",
    }
    with tempfile.TemporaryDirectory(dir=ROOT / "tests") as folder:
        for label, factory in factories.items():
            script = Path(folder) / f"{label}.luau"
            script.write_text(cases.replace("local loadLibrary = BUNDLE_FACTORY", f"local loadLibrary = {factory}"), encoding="utf-8")
            subprocess.run([runner, str(script)], check=True, cwd=ROOT)
    print("Source, bundle, literal preservation and freshness checks passed")


if __name__ == "__main__":
    main()
