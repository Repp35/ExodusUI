#!/usr/bin/env python3
"""Render the production TestAll in r-interface without duplicating its UI."""
import argparse
import json
import os
from pathlib import Path
import shutil
import subprocess
import tempfile

ROOT = Path(__file__).resolve().parent.parent

OPEN = {"type": "click", "t": .4, "node": "Launcher.Reopen"}
REVERSALS = [OPEN, {"type": "click", "t": .5, "node": "Launcher.Reopen"},
             {"type": "click", "t": .6, "node": "Launcher.Reopen"}]
SCENES = {
    "01-painel": ("1000x740", "desktop", "overview", 1.2, [OPEN]),
    "02-filhos-avaliacoes": ("1000x740", "desktop", "groups", 1.3, [OPEN]),
    "03-seletor-opacidade": ("1000x740", "desktop", "color", 1.7, [
        OPEN, {"type": "click", "t": .9, "node": "QAColor"},
        {"type": "click", "t": 1.4, "node": "Alpha.SliderHit", "anchor": {"x": .38, "y": .5}},
    ]),
    "04-confirmacao": ("1000x740", "desktop", "overview", 1.45, [
        OPEN, {"type": "click", "t": .9, "node": "HeaderActions.Close"},
    ]),
    "05-minis": ("1000x740", "desktop", "minis", 1.28, [
        OPEN, {"type": "move", "t": 1.05, "x": 908, "y": 445},
        {"type": "down", "t": 1.15},
    ]),
    "06-celular": ("390x844", "touch", "groups", 1.3, [OPEN]),
    "07-dropdown": ("1000x740", "desktop", "dropdown", 1.42, [
        OPEN, {"type": "click", "t": .9, "node": "QADropdown"},
    ]),
    "08-redimensionado": ("1000x740", "desktop", "resize", 1.7, [
        OPEN, {"type": "move", "t": .72, "x": 811, "y": 654}, {"type": "down", "t": .8},
        {"type": "move", "t": 1.27, "x": 639, "y": 598}, {"type": "up", "t": 1.49},
    ]),
    "09-transicoes": ("1000x740", "desktop", "overview", .9, REVERSALS),
    "10-rolagem": ("844x390", "touch", "last", 2, [
        OPEN, {"type": "click", "t": .87, "node": "QAInsert"},
        {"type": "drag", "t": 1.35, "from": {"x": 449, "y": 279}, "to": {"x": 449, "y": 156}},
    ]),
    "11-modal-aninhado": ("390x844", "touch", "modal", 1.75, [
        OPEN, {"type": "click", "t": .85, "node": "QAEdit"},
        {"type": "click", "t": 1.35, "node": "QAModalColor"},
    ]),
    "12-catalogo": ("1000x740", "desktop", "catalog", 1.4, [OPEN]),
    "13-reinicio": ("1000x740", "desktop", "restart", 2.1, [
        OPEN, {"type": "click", "t": .82, "node": "HeaderActions.Restart"},
        {"type": "click", "t": 1.22, "node": "QARestart"},
    ]),
    "14-confirmacao-cancelada": ("1000x740", "desktop", "cancel", 1.8, [
        OPEN, {"type": "click", "t": .85, "node": "HeaderActions.Close"},
        {"type": "click", "t": 1.23, "node": "QACancel"},
    ]),
}


def story(case):
    demo = (ROOT / "examples/test-all.luau").read_text(encoding="utf-8")
    setup = r'''
local window = runtime._windows[1]
local options = runtime.Options
game:GetService("StarterGui"):SetCoreGuiEnabled(Enum.CoreGuiType.PlayerList, false)
assert(window.Gui:FindFirstChild("LogoHolder", true):FindFirstChildWhichIsA("ImageLabel", true),
    "The production logo must resolve to the compressed ghost image")

local function align(handle)
    local page = window._selectedTab.Instance
    local offset = handle.Instance.AbsolutePosition.Y - page.AbsolutePosition.Y
    page.CanvasPosition = Vector2.new(0, page.CanvasPosition.Y + offset - 14)
end

local function mark(handle, name, marker)
    local target = assert(handle.Instance:FindFirstChild(name, true), name)
    target.Name = marker
end

local function button(text, name)
    for _, item in ipairs(runtime._windows[1].Gui.Parent:GetDescendants()) do
        if item:IsA("TextButton") and item.Text == text then
            item.Name = name
            return item
        end
    end
    error("Botão ausente: " .. text)
end

local case = CASE
if case == "groups" then
    task.delay(.6, function() options.LockedFeature:SetExpanded(true) end)
    task.delay(.94, function() align(options.LockedFeature) end)
elseif case == "color" then
    mark(options.Tint, "OpenColor", "QAColor")
    task.delay(.66, function() align(options.Tint) end)
elseif case == "dropdown" then
    mark(options.Destination, "Dropdown", "QADropdown")
    task.delay(.66, function() align(options.Destination) end)
elseif case == "minis" then
    task.delay(.62, function()
        local compact = window._minis.Modes
        compact:SetPosition(UDim2.new(1, -122, 0, 230))
        compact:Show()
        local action = window._minis.Manual
        action:SetPosition(UDim2.new(1, -176, 0, 330))
        action:Show()
        local pill = window._minis.Pill
        pill:SetPosition(UDim2.fromOffset(16, 250))
        pill:Show()
    end)
    task.delay(1.24, function() assert(options.Status:GetValue() == "Pressionado", "Mini press was not routed") end)
elseif case == "resize" then
    for _, target in ipairs(window.Instance:GetChildren()) do
        if target.Name == "ResizeEdge" and target.Position.X.Scale == 1 and target.Position.Y.Scale == 1 then
            target.Name = "QAResize"
        end
    end
elseif case == "last" then
    local insert = button("Inserir ou remover o último item", "QAInsert")
    task.delay(.64, function() align({ Instance = insert }) end)
    task.delay(1.1, function() options.LayoutNested:SetExpanded(true) end)
elseif case == "modal" then
    local edit = button("Editar no modal", "QAEdit")
    task.delay(.64, function() align({ Instance = edit }) end)
    task.delay(1.13, function() mark(options.ModalColor, "OpenColor", "QAModalColor") end)
elseif case == "catalog" then
    task.delay(.64, function()
        local page = window._selectedTab.Instance
        for _, label in ipairs(page:GetDescendants()) do
            if label:IsA("TextLabel") and label.Text == "Logo padrão" then
                align({ Instance = label })
                break
            end
        end
    end)
elseif case == "restart" then
    task.delay(1.08, function() button("Reiniciar", "QARestart") end)
elseif case == "cancel" then
    task.delay(1.08, function() button("Cancelar", "QACancel") end)
end
'''
    return "return function()\n" + demo + setup.replace("CASE", json.dumps(case)) + "\nend\n"


def visible(scene, name):
    return [node for node in scene["nodes"] if node["name"] == name and node["visible"]]


def read_scene(path):
    scene = json.loads(path.read_text(encoding="utf-8"))
    assert scene["status"] == "ok", path
    errors = [event for event in scene.get("diagnostics", {}).get("output", []) if event["kind"] == "error"]
    assert not errors, errors
    return scene


def validate(name, output):
    if name == "09-transicoes":
        frames = [read_scene(path) for path in sorted((output / "scenes").glob("*.json"))]
        assert len(frames) == 14 and not visible(frames[0], "Panel")
        alpha = [visible(frame, "Panel")[0]["group"]["transparency"] for frame in frames[1:]]
        assert alpha[0] > alpha[2] < alpha[4] > alpha[6] > alpha[-1] == 0, alpha
        return
    scene = read_scene(output / "scene.json")
    panel = visible(scene, "Panel")
    assert bool(panel) == (name != "13-reinicio"), name
    dialog_count = {"03-seletor-opacidade": 1, "04-confirmacao": 1, "11-modal-aninhado": 2}.get(name, 0)
    assert len(visible(scene, "Dialog")) == dialog_count, name
    if name == "07-dropdown":
        assert len(visible(scene, "Choices")) == 1
    if name == "08-redimensionado":
        assert panel[0]["rect"][2] < 500 and visible(scene, "Nav")[0]["rect"][3] == 60


def run(args):
    args.output.mkdir(parents=True, exist_ok=True)
    work_parent = args.output.resolve().parent
    env = os.environ.copy()
    if args.content:
        env["R_INTERFACE_ROBLOX_CONTENT"] = str(args.content.resolve())
    with tempfile.TemporaryDirectory(prefix="exodus-render-", dir=work_parent) as temporary:
        folder = Path(temporary)
        shutil.copytree(ROOT / "src", folder / "src")
        shutil.copyfile(ROOT / "init.luau", folder / "Library.luau")
        project = {"name": "ExodusUI Visual TestAll", "tree": {
            "$className": "DataModel", "ReplicatedStorage": {"$className": "ReplicatedStorage",
            "ExodusUi": {"$className": "Folder", "init": {"$path": "Library.luau"}, "src": {"$path": "src"}}},
        }}
        (folder / "default.project.json").write_text(json.dumps(project), encoding="utf-8")
        for name in args.case or SCENES:
            viewport, device, case, time, actions = SCENES[name]
            out = args.output.resolve() / name
            out.mkdir(exist_ok=True)
            (folder / "TestAll.story.luau").write_text(story(case), encoding="utf-8")
            timeline = out / "actions.json"
            timeline.write_text(json.dumps(actions, indent=2), encoding="utf-8")
            sequence = name == "09-transicoes"
            command = [args.renderer, "sequence" if sequence else "render", "--dir", str(out), "--story", "TestAll.story.luau",
                       "--viewport", viewport, "--scale", "1", "--time", str(time), "--mode", "play",
                       "--device", device, "--all-layers", "1", "--actions", str(timeline), "--offline"]
            if sequence:
                command.extend(["--from", "0.35", "--to", "1.05", "--fps", "20", "--scenes", "--no-video"])
            if args.no_png:
                command.append("--no-png")
            with (out / "render.log").open("w", encoding="utf-8") as log:
                subprocess.run(command, cwd=folder, env=env, stdout=log, stderr=subprocess.STDOUT, check=True)
            validate(name, out)
            print(f"{name}: renderização concluída", flush=True)


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--renderer", default="r-interface")
    parser.add_argument("--content", type=Path)
    parser.add_argument("--output", type=Path, required=True)
    parser.add_argument("--case", choices=SCENES, action="append")
    parser.add_argument("--no-png", action="store_true")
    run(parser.parse_args())
