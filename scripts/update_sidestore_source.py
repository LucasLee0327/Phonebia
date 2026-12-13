#!/usr/bin/env python3
"""Generate or update an AltStore / SideStore compatible apps.json source feed."""

from __future__ import annotations

import argparse
import json
from pathlib import Path
from typing import Any


def load_existing_source(path: Path) -> dict[str, Any]:
    if path.exists():
        try:
            data = json.loads(path.read_text(encoding="utf-8"))
            if isinstance(data, dict):
                return data
        except Exception:
            pass
    return {}


def build_source(args: argparse.Namespace) -> dict[str, Any]:
    source_path = Path(args.source_json)
    source = load_existing_source(source_path)

    source["name"] = "Phonebia"
    source["identifier"] = "com.phonebia.sidestore.source"
    source["subtitle"] = "iPhone 行為介入與專注防線"
    source["description"] = "Phonebia 官方自動更新源（由 GitHub Actions 自動打包與同步）。"
    source["tintColor"] = "#FF4D1C"
    if args.source_url:
        source["sourceURL"] = args.source_url
    if args.icon_url:
        source["iconURL"] = args.icon_url
    source.setdefault("news", [])

    apps = source.get("apps")
    if not isinstance(apps, list):
        apps = []

    app_entry: dict[str, Any] | None = None
    for item in apps:
        if isinstance(item, dict) and item.get("bundleIdentifier") == "com.phonebia.app":
            app_entry = item
            break

    if app_entry is None:
        app_entry = {
            "name": "Phonebia",
            "bundleIdentifier": "com.phonebia.app",
            "developerName": "LucasLee0327",
            "subtitle": "打破大拇指的無意識反射，把滑手機的衝動瞬間打斷",
            "localizedDescription": (
                "Phonebia 是一款專為 iPhone 打造的行為介入與專注防線 App。"
                "支援全域通話自動放行、通行證嚴格到期警報守衛、自訂錄音輪播、GIF 警示圖與 Safari 網站封鎖。"
            ),
            "category": "utilities",
            "tintColor": "#FF4D1C",
            "versions": [],
        }
        apps.insert(0, app_entry)

    if args.icon_url:
        app_entry["iconURL"] = args.icon_url

    app_entry["appPermissions"] = {
        "entitlements": [],
        "privacy": {
            "NSMicrophoneUsageDescription": "Phonebia 需要麥克風權限，讓您直接在 App 內錄製專屬的自訂語音提醒音（錄音僅儲存在本機裝置中）。"
        },
    }

    existing_versions = app_entry.get("versions")
    if not isinstance(existing_versions, list):
        existing_versions = []

    new_entry = {
        "version": str(args.version),
        "buildVersion": str(args.build),
        "date": str(args.date),
        "localizedDescription": args.description or f"Phonebia v{args.version} (Build {args.build})",
        "downloadURL": str(args.download_url),
        "size": int(args.size),
        "minOSVersion": str(args.min_os),
    }

    filtered = [
        v
        for v in existing_versions
        if isinstance(v, dict)
        and not (
            str(v.get("version")) == str(args.version)
            and str(v.get("buildVersion")) == str(args.build)
        )
    ]
    filtered.insert(0, new_entry)
    app_entry["versions"] = filtered[: max(1, int(args.max_versions))]

    source["apps"] = apps
    return source


def main() -> None:
    parser = argparse.ArgumentParser(description="Update SideStore apps.json source file.")
    parser.add_argument("--source-json", required=True, help="Path to apps.json")
    parser.add_argument("--version", required=True, help="Marketing version (e.g. 1.2.0)")
    parser.add_argument("--build", required=True, help="Monotonically increasing build number")
    parser.add_argument("--date", required=True, help="Release date YYYY-MM-DD")
    parser.add_argument("--download-url", required=True, help="Direct download URL to .ipa")
    parser.add_argument("--size", required=True, type=int, help="IPA size in bytes")
    parser.add_argument("--description", default="", help="Release notes")
    parser.add_argument("--source-url", default="", help="Public URL to apps.json")
    parser.add_argument("--icon-url", default="", help="Public URL to app icon PNG")
    parser.add_argument("--min-os", default="18.0", help="Minimum iOS version")
    parser.add_argument("--max-versions", default=15, type=int, help="Max versions to keep")
    args = parser.parse_args()

    updated = build_source(args)
    out_path = Path(args.source_json)
    out_path.parent.mkdir(parents=True, exist_ok=True)
    out_path.write_text(json.dumps(updated, ensure_ascii=False, indent=2) + "\n", encoding="utf-8")
    print(f"Updated {out_path} with Phonebia {args.version} (build {args.build}, {args.size} bytes)")


if __name__ == "__main__":
    main()
