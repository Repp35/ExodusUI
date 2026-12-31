"""Render the test-all window with r-interface, keeping only the four PNGs."""
import json
import os
from pathlib import Path
import shutil
import subprocess
import tempfile

ROOT = Path(__file__).resolve().parents[1]
THEMES = {"ghost": "Ghost Inc", "kawaii": "Kawaii", "claro": "Claro", "escuro": "Escuro"}
WIDTH, HEIGHT = 840, 520
PAD = 56

# Resolve the same local asset names as the live library without network access.
STORY = """return function(target)
local _G = {
  isfile = function() return true end,
  getcustomasset = function(path)
    local file = path:match("ui_catalog_1_(.*)")
    if file then return "rbxasset://exodus/catalog/" .. file end
    local theme = path:match("ui_theme_[0-9]+_(.*)")
    if theme then return "rbxasset://exodus/themes/" .. theme end
    local builtin = path:match("ui_builtin_[0-9]+_(.*)")
    if builtin then return "rbxasset://exodus/" .. builtin end
    if path:match("ui_logo_ghost_[0-9]+.png$") then return "rbxasset://exodus/ghost-logo.png" end
    error("Unknown image: " .. path)
  end,
}
local ExodusUi = (function()
%s
end)()
%s
local w = ExodusUi._windows[1]
w:Mount()
w:Show()
ExodusUi:SetTheme("%s")
-- Center the original panel in a transparent viewport with room for its shadow.
w:SetSize(UDim2.fromOffset(%d, %d))
w:Center()
w.Instance.Parent = target
end
"""


def prepare_content(content):
    shutil.copytree(ROOT / "assets", content / "exodus")
    fonts = content / "fonts"
    shutil.copytree(ROOT / "tools/fonts", fonts)
    families = fonts / "families"
    families.mkdir()
    faces = []
    for weight, name in [(400, "Regular"), (500, "Medium"), (600, "SemiBold"), (700, "Bold")]:
        face = "700Bold" if weight >= 600 else "400Regular"
        faces.append(dict(name=name, weight=weight, style="normal",
                          assetId=f"rbxasset://fonts/Montserrat_{face}.ttf"))
    for family in ("Montserrat", "GothamSSm", "LegacyArial", "BuilderSans", "SourceSansPro"):
        (families / f"{family}.json").write_text(json.dumps(dict(name=family, faces=faces)))
    shutil.copyfile(fonts / "Montserrat_400Regular.ttf", fonts / "SourceSansPro-Regular.ttf")


def capture(work):
    content = work / "content"
    project = work / "project"
    project.mkdir()
    prepare_content(content)
    bundle = (ROOT / "dist/main.luau").read_text()
    example = (ROOT / "examples/test-all.luau").read_text()
    demo = example[example.index("local function mount()"):]
    for name, theme in THEMES.items():
        story = project / f"{name}.story.luau"
        story.write_text(STORY % (bundle, demo, theme, WIDTH, HEIGHT))
        out = work / name
        subprocess.run(
            ["r-interface", "render", "--offline", "--background", "transparent", "--scale", "1", "--project", str(project),
             "--story", str(story), "--dir", str(out), "--viewport", f"{WIDTH + 2 * PAD}x{HEIGHT + 2 * PAD}", "--time", "2"],
            env={**os.environ, "R_INTERFACE_ROBLOX_CONTENT": str(content)},
            check=True, timeout=120, stdout=subprocess.DEVNULL,
        )
        scene = json.loads((out / "scene.json").read_text())
        png = (out / "render.png").read_bytes()
        panel = next((n for n in scene["nodes"] if n["name"] == "Panel"), None)
        if not scene["fonts"] or not panel:
            raise RuntimeError(f"Missing fonts or window in {name}")
        if panel["rect"] != [PAD, PAD, WIDTH, HEIGHT]:
            raise RuntimeError(f"Incorrect panel bounds for {name}")
        if not panel.get("shadows"):
            raise RuntimeError(f"Missing outer shadow for {name}")
        if png[:8] != b"\x89PNG\r\n\x1a\n" or len(png) < 10000:
            raise RuntimeError(f"Invalid PNG for {name}")
    if len({(work / key / "render.png").read_bytes() for key in THEMES}) != len(THEMES):
        raise RuntimeError("Two themes produced identical images")
    destination = ROOT / "screen"
    destination.mkdir(exist_ok=True)
    for name in THEMES:
        subprocess.run(["bash", ROOT / "tools/trim-shadow.sh", work / name / "render.png",
                        destination / f"{name}.png", str(PAD)], check=True)


if __name__ == "__main__":
    with tempfile.TemporaryDirectory() as folder:
        capture(Path(folder))
