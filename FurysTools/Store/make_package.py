#!/usr/bin/env python3
"""Builds the Microsoft Store version of Fury's Tools and packs it as an .msix, on any system.

    python3 make_package.py <output folder>

Needs the .NET SDK 8 or newer and ImageMagick. The package is not signed: the Store signs it after certification.
An .msix is a zip file with a manifest and a list of SHA-256 hashes, one for every 64 KB of each file.
"""
import base64
import hashlib
import os
import re
import subprocess
import sys
import tempfile
import zipfile
from xml.sax.saxutils import quoteattr

HERE = os.path.dirname(os.path.abspath(__file__))
PROJECT = os.path.dirname(HERE)
LOGOS = {"StoreLogo": 50, "Square44x44Logo": 44, "Square150x150Logo": 150}
BLOCK = 65536
TYPES = (
    '<?xml version="1.0" encoding="UTF-8" standalone="yes"?>\n'
    '<Types xmlns="http://schemas.openxmlformats.org/package/2006/content-types">'
    '<Default Extension="exe" ContentType="application/x-msdownload"/>'
    '<Default Extension="png" ContentType="image/png"/>'
    '<Default Extension="xml" ContentType="application/vnd.ms-appx.manifest+xml"/>'
    '<Override PartName="/AppxBlockMap.xml" ContentType="application/vnd.ms-appx.blockmap+xml"/>'
    "</Types>"
)


def build(folder):
    subprocess.run(["dotnet", "build", PROJECT, "-c", "Release", "-p:Store=true", "-o", folder, "-v", "q", "--nologo"],
                   check=True)
    with open(os.path.join(folder, "FurysTools.exe"), "rb") as f:
        return f.read()


def logo(size):
    command = ["convert", os.path.join(PROJECT, "icon.ico") + "[-1]", "-resize", "%dx%d" % (size, size), "-strip", "png:-"]
    return subprocess.run(command, check=True, stdout=subprocess.PIPE).stdout


def store_version():
    """The program's 2026.12.29.01 as 2026.12.2901.0: the Store keeps the fourth number for itself and wants a 0 there."""
    with open(os.path.join(PROJECT, "FurysTools.csproj"), encoding="utf-8") as f:
        year, month, day, build_of_day = re.search(r"<Version>(\d{4})\.(\d\d)\.(\d\d)\.(\d\d)</Version>", f.read()).groups()
    return "%s.%d.%d.0" % (year, int(month), int(day + build_of_day))


def manifest(version):
    with open(os.path.join(HERE, "AppxManifest.xml"), encoding="utf-8") as f:
        text = f.read()
    return text.replace('Version="0.0.0.0"', 'Version="%s"' % version).encode("utf-8")


def block_map(files):
    lines = ['<?xml version="1.0" encoding="UTF-8" standalone="no"?>',
             '<BlockMap xmlns="http://schemas.microsoft.com/appx/2010/blockmap" HashMethod="http://www.w3.org/2001/04/xmlenc#sha256">']
    for name, data in files.items():
        head = 30 + len(name.encode("utf-8"))   # the size of the file's own header in the zip
        lines.append('<File Name=%s Size="%d" LfhSize="%d">' % (quoteattr(name.replace("/", "\\")), len(data), head))
        for at in range(0, len(data), BLOCK):
            digest = base64.b64encode(hashlib.sha256(data[at:at + BLOCK]).digest()).decode()
            lines.append('<Block Hash="%s"/>' % digest)
        lines.append("</File>")
    lines.append("</BlockMap>")
    return "\n".join(lines).encode("utf-8")


def pack(files, target):
    parts = dict(files)
    parts["AppxBlockMap.xml"] = block_map(files)
    parts["[Content_Types].xml"] = TYPES.encode("utf-8")
    with zipfile.ZipFile(target, "w", zipfile.ZIP_STORED) as z:
        for name, data in parts.items():
            z.writestr(zipfile.ZipInfo(name, (2026, 1, 1, 0, 0, 0)), data)   # one date, so the same source gives the same file


def main():
    if len(sys.argv) != 2:
        sys.exit(__doc__)
    out = sys.argv[1]
    with tempfile.TemporaryDirectory() as folder:
        program = build(folder)
    files = {"FurysTools.exe": program, "FurysToolsStart.exe": program}
    with open(os.path.join(PROJECT, "NoGame", "Lua", "lua.exe"), "rb") as f:
        files["lua.exe"] = f.read()   # the no-game test runs it; the website version carries it inside
    files.update(("Assets/%s.png" % name, logo(size)) for name, size in LOGOS.items())
    files["AppxManifest.xml"] = manifest(store_version())
    os.makedirs(out, exist_ok=True)
    target = os.path.join(out, "FurysTools-Store.msix")
    pack(files, target)
    print(target, store_version(), os.path.getsize(target), "bytes")


if __name__ == "__main__":
    main()
