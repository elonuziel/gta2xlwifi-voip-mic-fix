#!/usr/bin/env python3
"""Build a flashable KernelSU / APatch / Magisk module ZIP archive."""

from __future__ import annotations

import argparse
from pathlib import Path
import xml.etree.ElementTree as ET
import zipfile

ROOT = Path(__file__).resolve().parent

MODULE_FILES: list[tuple[str, int]] = [
    ("module.prop", 0o644),
    ("customize.sh", 0o755),
    ("post-fs-data.sh", 0o755),
    ("uninstall.sh", 0o755),
    ("system/vendor/etc/mixer_paths.xml", 0o644),
    ("system/vendor/etc/audio_effects.xml", 0o644),
]

TEXT_EXTENSIONS = {".sh", ".prop", ".xml"}
FIXED_DATE_TIME = (2026, 1, 1, 0, 0, 0)


def validate_xml(xml_path: Path) -> None:
    """Parse mixer_paths.xml to ensure it is well-formed XML."""
    ET.parse(xml_path)


def make_dir_info(rel_dir: str, mode: int = 0o755) -> zipfile.ZipInfo:
    arcname = rel_dir.rstrip("/") + "/"
    info = zipfile.ZipInfo(arcname, date_time=FIXED_DATE_TIME)
    info.create_system = 3
    info.external_attr = ((0o040000 | mode) << 16) | 0x10
    return info


def make_file_info(rel_path: str, mode: int) -> zipfile.ZipInfo:
    info = zipfile.ZipInfo(rel_path, date_time=FIXED_DATE_TIME)
    info.create_system = 3
    info.compress_type = zipfile.ZIP_DEFLATED
    info.external_attr = (0o100000 | mode) << 16
    return info


def read_normalized_bytes(path: Path) -> bytes:
    raw = path.read_bytes()
    if path.suffix in TEXT_EXTENSIONS or path.name == "module.prop":
        return raw.replace(b"\r\n", b"\n")
    return raw


def build_zip(output_path: Path) -> None:
    validate_xml(ROOT / "system/vendor/etc/mixer_paths.xml")
    validate_xml(ROOT / "system/vendor/etc/audio_effects.xml")

    for rel, _ in MODULE_FILES:
        if not (ROOT / rel).is_file():
            raise FileNotFoundError(f"Missing required module file: {rel}")

    dirs_added: set[str] = set()
    output_path.parent.mkdir(parents=True, exist_ok=True)

    with zipfile.ZipFile(output_path, "w", compression=zipfile.ZIP_DEFLATED) as zf:
        for rel, mode in MODULE_FILES:
            parts = Path(rel).parts[:-1]
            for i in range(1, len(parts) + 1):
                dir_rel = "/".join(parts[:i])
                if dir_rel not in dirs_added:
                    zf.writestr(make_dir_info(dir_rel), b"")
                    dirs_added.add(dir_rel)

            zf.writestr(make_file_info(rel, mode), read_normalized_bytes(ROOT / rel))

    with zipfile.ZipFile(output_path, "r") as zf:
        bad = zf.testzip()
        if bad is not None:
            raise RuntimeError(f"Corrupted entry in ZIP: {bad}")


def main() -> int:
    parser = argparse.ArgumentParser(description="Build flashable VoIP Mic Fix module ZIP.")
    parser.add_argument(
        "-o",
        "--output",
        default=str(ROOT / "gta2xlwifi-voip-mic-fix.zip"),
        help="Output ZIP path (default: ./gta2xlwifi-voip-mic-fix.zip)",
    )
    args = parser.parse_args()
    out = Path(args.output).resolve()
    build_zip(out)
    print(f"Built: {out}")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
