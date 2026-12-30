import json, pathlib, sys
root = pathlib.Path(__file__).resolve().parents[1]
proj = json.loads((root / "default.project.json").read_text(encoding="utf-8"))
assert proj["name"] == "InvasionAndTheBlock"
for k in ["ReplicatedStorage", "ServerScriptService", "StarterPlayer", "StarterGui", "Workspace"]:
    assert k in proj["tree"], f"Missing {k}"
print("PASS: Invasion and the Block Rojo project is valid")
