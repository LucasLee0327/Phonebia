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
    source["subtitle"] = "iPhone 人生電影院 × 專注防線"
    source["description"] = "Phonebia 官方自動更新源（由 GitHub Actions 自動打包與同步）。"
    source["tintColor"] = "#E5A93C"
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
            "category": "utilities",
            "versions": [],
        }
        apps.insert(0, app_entry)

    app_entry["subtitle"] = "35mm 人生電影院 × 開拍專注計時器 × 社死防線"
    app_entry["localizedDescription"] = (
        "Phonebia 2.1（Reel of Life）將專注化為一場 35mm 電影拍攝。"
        "支援 4 分頁工作台（片場 / 防線 / 影展 / 個人）、15 款 Nano Banana 典藏海報圖鑑、離線個人化防麻木階梯、行為洞察、年度影展回顧與 Safari 網站封鎖。"
    )
    app_entry["tintColor"] = "#E5A93C"

    if args.icon_url:
        app_entry["iconURL"] = args.icon_url

    app_entry["appPermissions"] = {
        "entitlements": [
            "com.apple.security.application-groups",
        ],
        "privacy": {
            "NSMicrophoneUsageDescription": "Phonebia 需要麥克風權限，讓您直接在 App 內錄製專屬的自訂語音提醒音（錄音僅儲存在本機裝置中）。",
            "NSCameraUsageDescription": "Phonebia 需要相機權限，僅用於 L4 選配模式掃描你預先列印的實體 QR Code 鑰匙解除鎖定。",
            "NSAlarmKitUsageDescription": "Phonebia 需要鬧鐘權限，用於在你設定的開拍專注計時殺青或通行證到期時可靠喚醒提醒。",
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
    parser.add_argument("--date", required=True, help="Release timestamp (ISO-8601 YYYY-MM-DDTHH:MM:SSZ or YYYY-MM-DD)")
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
