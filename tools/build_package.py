#!/usr/bin/env python3
"""Build OCX Tools release artifacts.

  dist/ocx-tools/                 community addon store package; copy into the game's Lua/ folder,
                                  then /lua reload, /lua check ocx-tools, and Submit to Community
  dist/ocx-tools-<ver>-package.zip   that folder, zipped
  dist/OCX-Tools-<ver>.zip        manual install (ocx-tools.lua + ocx/images), as in earlier releases

The package is checked against the store rules in https://catnipgames.net/lua/agent.html
("Packaging") so a bad build fails here instead of in game.

Usage: python3 tools/build_package.py
"""

import json
import re
import shutil
import struct
import sys
import zipfile
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
DIST = ROOT / "dist"
SOURCE = ROOT / "ocx-tools.lua"
IMAGES = ROOT / "ocx" / "images"

SLUG = "ocx-tools"  # must match ocx.CONST.PACKAGE_SLUG
MIN_API_VERSION = 14

# store limits (agent reference, "Packaging")
RESERVED_SLUGS = {"test", "addon", "addons", "lua", "shroud", "sota", "store", "system"}
MAX_IMAGES = 12
MAX_IMAGE_BYTES = 256 * 1024
MAX_IMAGE_SIDE = 1024
MAX_ENTRIES = 32
MAX_ZIPPED = 1024 * 1024
MAX_UNPACKED = 4 * 1024 * 1024
LUA_NAME = re.compile(r"^[A-Za-z0-9_][A-Za-z0-9_-]{0,63}\.lua$")
ART_NAME = re.compile(r"^[A-Za-z0-9_][A-Za-z0-9_-]{0,63}\.(png|jpg|jpeg)$")
DYNAMIC_CODE = re.compile(r"(?<![\w.:])(load|loadsafe|loadstring|loadfile|loadfilesafe|dofile|require)\s*[(\"'\[]|_G\s*\[|_ENV\s*\[|rawget\s*\(\s*_G")

errors = []


def fail(msg):
    errors.append(msg)


def metadata(source):
    """Read the add-on manager fields (local Name = "value") from the top of the source."""
    fields = {}
    for key in ("ScriptName", "Version", "CreatorName", "Description"):
        m = re.search(r'local %s = "([^"]*)"' % key, source)
        if not m:
            fail(f'{SOURCE.name}: missing `local {key} = "..."`')
        fields[key] = m.group(1) if m else ""
    return fields


def image_size(path):
    data = path.read_bytes()
    if path.suffix == ".png":
        if data[:8] != b"\x89PNG\r\n\x1a\n":
            fail(f"{path.name}: not a PNG")
            return 0, 0
        return struct.unpack(">II", data[16:24])
    if data[:2] != b"\xff\xd8":
        fail(f"{path.name}: not a JPEG")
        return 0, 0
    i = 2
    while i < len(data) - 9:
        marker, length = data[i + 1], struct.unpack(">H", data[i + 2:i + 4])[0]
        if marker in (0xC0, 0xC1, 0xC2):
            h, w = struct.unpack(">HH", data[i + 5:i + 9])
            return w, h
        i += 2 + length
    fail(f"{path.name}: could not read JPEG size")
    return 0, 0


def check_package(meta, source, images):
    if not re.fullmatch(r"[a-z][a-z0-9]*(-[a-z0-9]+)*", SLUG) or not 3 <= len(SLUG) <= 40 or SLUG in RESERVED_SLUGS:
        fail(f"invalid slug {SLUG!r}")
    if not 3 <= len(meta["ScriptName"]) <= 60:
        fail("ScriptName must be 3-60 characters")
    if not meta["Description"]:
        fail("Description is required to submit")
    m = re.fullmatch(r"(0|[1-9]\d{0,3})\.(0|[1-9]\d{0,3})\.(0|[1-9]\d{0,3})", meta["Version"])
    if not m:
        fail(f"Version {meta['Version']!r} must be N.N.N (0-9999 each, no leading zeros)")
    if "VERSION = Version" not in source:
        fail("ocx.VERSION must be set from the Version metadata field")

    for lineno, line in enumerate(source.splitlines(), 1):
        code = line.split("--", 1)[0]
        if DYNAMIC_CODE.search(code):
            fail(f"{SOURCE.name}:{lineno}: runtime code loading is not allowed in a store package: {line.strip()}")

    if len(images) > MAX_IMAGES:
        fail(f"{len(images)} images; the store allows {MAX_IMAGES}")
    for img in images:
        if not ART_NAME.match(img.name) or img.stem == "icon":
            fail(f"{img.name}: image names must be letters, digits, _ and -, with a lower-case .png/.jpg")
        if img.stat().st_size > MAX_IMAGE_BYTES:
            fail(f"{img.name}: larger than 256 KiB")
        w, h = image_size(img)
        if w > MAX_IMAGE_SIDE or h > MAX_IMAGE_SIDE:
            fail(f"{img.name}: {w}x{h}; images may be at most {MAX_IMAGE_SIDE}px a side")


def build_package(meta, images):
    pkg = DIST / SLUG
    pkg.mkdir(parents=True)
    shutil.copy2(SOURCE, pkg / SOURCE.name)
    for img in images:
        shutil.copy2(img, pkg / img.name)
    shutil.copy2(ROOT / "readme.md", pkg / "README.md")

    manifest = {
        "manifest_version": 1,
        "slug": SLUG,
        "name": meta["ScriptName"],
        "version": meta["Version"],
        "description": meta["Description"],
        "author": meta["CreatorName"],
        "files": [SOURCE.name],
        "min_api_version": MIN_API_VERSION,
        "permissions": [],
    }
    (pkg / "manifest.json").write_text(json.dumps(manifest, indent=2) + "\n")

    entries = sorted(pkg.iterdir())
    if len(entries) > MAX_ENTRIES:
        fail(f"{len(entries)} files; the store allows {MAX_ENTRIES}")
    for entry in entries:
        allowed = entry.name in ("manifest.json", "README.md", "icon.png") or LUA_NAME.match(entry.name) or ART_NAME.match(entry.name)
        if not allowed or entry.is_dir():
            fail(f"{entry.name}: not allowed in a store package")
    unpacked = sum(e.stat().st_size for e in entries)
    if unpacked > MAX_UNPACKED:
        fail(f"package is {unpacked} bytes unpacked; the store allows {MAX_UNPACKED}")

    zip_path = DIST / f"{SLUG}-{meta['Version']}-package.zip"
    with zipfile.ZipFile(zip_path, "w", zipfile.ZIP_DEFLATED) as z:
        for entry in entries:
            z.write(entry, f"{SLUG}/{entry.name}")
    # the store zips the files flat; measure that size against its cap
    flat = DIST / "flat-check.zip"
    with zipfile.ZipFile(flat, "w", zipfile.ZIP_DEFLATED) as z:
        for entry in entries:
            z.write(entry, entry.name)
    if flat.stat().st_size > MAX_ZIPPED:
        fail(f"package is {flat.stat().st_size} bytes zipped; the store allows {MAX_ZIPPED}")
    flat.unlink()
    return zip_path


def build_manual_zip(meta, images):
    name = f"OCX-Tools-{meta['Version']}"
    zip_path = DIST / f"{name}.zip"
    with zipfile.ZipFile(zip_path, "w", zipfile.ZIP_DEFLATED) as z:
        z.write(SOURCE, f"{name}/{SOURCE.name}")
        for img in images:
            z.write(img, f"{name}/ocx/images/{img.name}")
        z.write(ROOT / "readme.md", f"{name}/readme.md")
        z.write(ROOT / "DOCS.md", f"{name}/DOCS.md")
    return zip_path


def main():
    source = SOURCE.read_text(encoding="utf-8")
    meta = metadata(source)
    images = sorted(p for p in IMAGES.iterdir() if p.is_file() and not p.name.startswith("."))

    check_package(meta, source, images)
    if not errors:
        if DIST.exists():
            shutil.rmtree(DIST)
        DIST.mkdir()
        outputs = [DIST / SLUG, build_package(meta, images), build_manual_zip(meta, images)]

    if errors:
        for e in errors:
            print(f"error: {e}", file=sys.stderr)
        sys.exit(1)

    print(f"OCX Tools {meta['Version']}")
    for out in outputs:
        print(f"  {out.relative_to(ROOT)}")


if __name__ == "__main__":
    main()
