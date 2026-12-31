import os
import unittest

ROOT = os.path.abspath(os.path.join(os.path.dirname(__file__), "..", ".."))

def read_rel(rel):
    with open(os.path.join(ROOT, rel), "r", encoding="utf-8") as f:
        return f.read()

class ContractTests(unittest.TestCase):
    def test_required_files(self):
        required = [
            "default.project.json",
            "src/ReplicatedStorage/Shared/GameConfig.lua",
            "src/ServerScriptService/World/WorldBuilder.lua",
            "src/ServerScriptService/Bootstrap.server.lua",
            "src/StarterPlayer/StarterPlayerScripts/FirstPersonClient.client.lua",
            "src/StarterGui/MainUI.client.lua",
        ]
        for rel in required:
            self.assertTrue(os.path.isfile(os.path.join(ROOT, rel)), f"Missing {rel}")

    def test_no_broken_quoted_strings(self):
        for dirpath, _, files in os.walk(os.path.join(ROOT, "src")):
            for fn in files:
                if not fn.endswith(".lua"):
                    continue
                path = os.path.join(dirpath, fn)
                with open(path, "r", encoding="utf-8") as f:
                    for idx, line in enumerate(f, 1):
                        if line.count('"') % 2 != 0:
                            self.fail(f"Unbalanced quote in {fn}:{idx}")

    def test_v03_survival_fixes(self):
        boot = read_rel("src/ServerScriptService/Bootstrap.server.lua")
        self.assertIn("ATTACK_COOLDOWN", boot)
        self.assertIn("GATHER_COOLDOWN", boot)
        self.assertIn("VERTICAL_HIT_TOLERANCE", boot)
        self.assertIn("PLAYER_CHASE_RANGE", boot)
        self.assertIn("IAB_WallHP", boot)
        self.assertIn("clearEnemies()", boot)
        self.assertIn("resetMatch(", boot)
        self.assertIn("for _, pl in ipairs(Players:GetPlayers()) do", boot)

    def test_v03_ui_and_cam_fixes(self):
        ui = read_rel("src/StarterGui/MainUI.client.lua")
        fp = read_rel("src/StarterPlayer/StarterPlayerScripts/FirstPersonClient.client.lua")
        self.assertIn("b.Modal = false", ui)
        self.assertIn("closeBtn.Modal = open", ui)
        self.assertIn("snapZoomOut", fp)
        self.assertIn("target.Parent:GetAttribute(\"IAB_Resource\")", fp)


    def test_v04_fixes(self):
        boot = read_rel("src/ServerScriptService/Bootstrap.server.lua")
        fp = read_rel("src/StarterPlayer/StarterPlayerScripts/FirstPersonClient.client.lua")
        self.assertIn("if not e then break end", boot)
        self.assertIn("if resettingMatch then break end", boot)
        self.assertIn("CFrame.new(0, 4.5, -14)", boot)
        self.assertLess(fp.index("player.CameraMaxZoomDistance = 13"), fp.index("player.CameraMinZoomDistance = 13"))
        self.assertIn("Enum.KeyCode.V", fp)
        self.assertIn("Enum.KeyCode.C", fp)


    def test_v05_expanded_map(self):
        wb = read_rel("src/ServerScriptService/World/WorldBuilder.lua")
        boot = read_rel("src/ServerScriptService/Bootstrap.server.lua")
        self.assertIn("OldWatchtower", wb)
        self.assertIn("DeepQuarry", wb)
        self.assertIn("HuntersFarm", wb)
        self.assertIn("RaiderCamp", wb)
        self.assertIn("BlacksmithForge", wb)
        self.assertIn("VillageWell", wb)
        self.assertIn("IAB_ChestTier", boot)


    def test_v06_voxel_and_transparent_ui(self):
        ui = read_rel("src/StarterGui/MainUI.client.lua")
        wb = read_rel("src/ServerScriptService/World/WorldBuilder.lua")
        self.assertIn("b.BackgroundTransparency = 0.42", ui)
        self.assertIn("drawer.BackgroundTransparency = 0.36", ui)
        self.assertIn("VoxelPetal", wb)
        self.assertIn("Apron", wb)

if __name__ == "__main__":
    unittest.main()
