#!/usr/bin/env python3
"""Single-source version helper for OrbitPILE (VERSION -> project.yml -> XcodeGen)."""

from __future__ import annotations

import argparse
import re
import subprocess
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
VERSION_FILE = ROOT / "VERSION"
PROJECT_YML = ROOT / "project.yml"

VERSION_RE = re.compile(r"^(\d+)\.(\d+)\.(\d+)\+(\d+)$")
MARKETING_RE = re.compile(r'(MARKETING_VERSION:\s*)"([^"]+)"')
BUILD_RE = re.compile(r'(CURRENT_PROJECT_VERSION:\s*)"([^"]+)"')


def parse_version(text: str) -> tuple[int, int, int, int]:
    match = VERSION_RE.match(text.strip())
    if not match:
        raise ValueError(f"Invalid VERSION format: {text!r} (expected MAJOR.MINOR.PATCH+BUILD)")
    return tuple(int(part) for part in match.groups())  # type: ignore[return-value]


def read_project_versions() -> tuple[str, str]:
    yml = PROJECT_YML.read_text(encoding="utf-8")
    marketing_match = MARKETING_RE.search(yml)
    build_match = BUILD_RE.search(yml)
    if not marketing_match or not build_match:
        raise ValueError("Could not locate MARKETING_VERSION or CURRENT_PROJECT_VERSION in project.yml")
    return marketing_match.group(2), build_match.group(2)


def write_version(major: int, minor: int, patch: int, build: int) -> None:
    marketing = f"{major}.{minor}.{patch}"
    build_str = str(build)
    VERSION_FILE.write_text(f"{marketing}+{build_str}\n", encoding="utf-8")

    yml = PROJECT_YML.read_text(encoding="utf-8")
    yml, m_count = MARKETING_RE.subn(rf'\1"{marketing}"', yml, count=1)
    yml, b_count = BUILD_RE.subn(rf'\1"{build_str}"', yml, count=1)
    if m_count != 1 or b_count != 1:
        raise ValueError("Failed to update version fields in project.yml")
    PROJECT_YML.write_text(yml, encoding="utf-8")

    subprocess.run(["xcodegen", "generate"], cwd=ROOT, check=True)
    print(f"Updated OrbitPILE version to {marketing} ({build_str})")


def main() -> int:
    parser = argparse.ArgumentParser(description="Manage OrbitPILE version and build number.")
    group = parser.add_mutually_exclusive_group(required=True)
    group.add_argument("--check", action="store_true", help="Verify VERSION matches project.yml")
    group.add_argument("--build", action="store_true", help="Increment build number only")
    group.add_argument("--patch", action="store_true", help="Bump patch version and increment build")
    group.add_argument("--minor", action="store_true", help="Bump minor version and increment build")
    group.add_argument("--major", action="store_true", help="Bump major version and increment build")
    args = parser.parse_args()

    major, minor, patch, build = parse_version(VERSION_FILE.read_text(encoding="utf-8"))
    expected_marketing = f"{major}.{minor}.{patch}"
    expected_build = str(build)

    if args.check:
        actual_marketing, actual_build = read_project_versions()
        if (actual_marketing, actual_build) != (expected_marketing, expected_build):
            print(
                f"Version mismatch: VERSION={expected_marketing}+{expected_build}, "
                f"project.yml={actual_marketing}+{actual_build}",
                file=sys.stderr,
            )
            return 1
        print(f"OK: OrbitPILE {expected_marketing} ({expected_build})")
        return 0

    if args.build:
        build += 1
    elif args.patch:
        patch += 1
        build += 1
    elif args.minor:
        minor += 1
        patch = 0
        build += 1
    elif args.major:
        major += 1
        minor = 0
        patch = 0
        build += 1

    write_version(major, minor, patch, build)
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
