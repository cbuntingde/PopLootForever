import hashlib
import re
import zipfile
from pathlib import Path

ADDON = "PopLootForever"
root = Path(__file__).resolve().parents[1]
toc = root / f"{ADDON}.toc"
lines = toc.read_text(encoding="utf-8").splitlines()
version = next(line.split(":", 1)[1].strip() for line in lines if line.startswith("## Version:"))
core = (root / "Core.lua").read_text(encoding="utf-8")
core_version = re.search(r'ns\.VERSION\s*=\s*"([^"]+)"', core)
assert core_version and core_version.group(1) == version, "Core.lua ns.VERSION does not match TOC Version"
assert "## Interface: 16001" in lines
assert f"## IconTexture: Interface\\AddOns\\{ADDON}\\Media\\{ADDON}" in lines

listed = [line.strip() for line in lines if line.strip() and not line.startswith("#")]
media = [f"Media/{path.name}" for path in sorted((root / "Media").iterdir()) if path.is_file()]
assert media == [f"Media/{ADDON}.tga"], f"Unexpected media files: {media}"
files = [toc.name] + listed + media + ["LICENSE"]
assert len(files) == len(set(files))
assert all((root / f).is_file() for f in files)

root_lua = sorted(path.name for path in root.glob("*.lua"))
assert root_lua == sorted(f for f in listed if f.endswith(".lua")), "Stray or unlisted Lua files at addon root"

out = root / "dist" / f"{ADDON}-{version}.zip"
out.parent.mkdir(exist_ok=True)
with zipfile.ZipFile(out, "w", zipfile.ZIP_DEFLATED) as z:
    for f in files:
        z.write(root / f, f"{ADDON}/{f}")
with zipfile.ZipFile(out) as z:
    assert set(z.namelist()) == {f"{ADDON}/{f}" for f in files}
    assert z.testzip() is None
    for f in files:
        assert hashlib.sha256(z.read(f"{ADDON}/{f}")).digest() == hashlib.sha256((root / f).read_bytes()).digest()
print(f"Verified {out} ({out.stat().st_size} bytes)")
for f in files:
    print(f"  {ADDON}/{f}  {hashlib.sha256((root / f).read_bytes()).hexdigest()}")
