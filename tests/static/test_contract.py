import pathlib, re, unittest
ROOT = pathlib.Path(__file__).resolve().parents[2]
SRC = ROOT / "src"

class ContractTests(unittest.TestCase):
    def test_required_files(self):
        for rel in [
            "ReplicatedStorage/Shared/GameConfig.lua",
            "ServerScriptService/World/WorldBuilder.lua",
            "ServerScriptService/Bootstrap.server.lua",
            "StarterPlayer/StarterPlayerScripts/FirstPersonClient.client.lua",
            "StarterGui/MainUI.client.lua",
        ]:
            self.assertTrue((SRC / rel).is_file(), f"Missing {rel}")

    def test_no_broken_quoted_strings(self):
        for p in sorted(SRC.rglob("*.lua")):
            for i, l in enumerate(p.read_text(encoding="utf-8").splitlines(), 1):
                if l.strip().startswith("--"): continue
                dq = len(re.findall(r'(?<!\\)"', l))
                if dq % 2 == 1 and "[[" not in l and "]]" not in l:
                    self.fail(f"Odd quotes in {p.relative_to(ROOT)}:{i}: {l}")

if __name__ == "__main__":
    unittest.main()
