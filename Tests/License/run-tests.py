#!/usr/bin/env python3
"""Run license checks with Swift Testing"""

from pathlib import Path
import shutil
import subprocess
import tempfile

tests_directory = Path(__file__).resolve().parent
license_feature = tests_directory.parents[1] / "FanControl" / "Features" / "License"

with tempfile.TemporaryDirectory(prefix="FanControl-license-tests-") as directory:
    package = Path(directory)
    sources = package / "Sources" / "FanControl"
    tests = package / "Tests" / "LicenseTests"
    sources.mkdir(parents=True)
    tests.mkdir(parents=True)

    for path in license_feature.rglob("*.swift"):
        shutil.copy2(path, sources)
    for path in tests_directory.glob("*.swift"):
        shutil.copy2(path, tests)

    (package / "Package.swift").write_text('''// swift-tools-version: 6.2
import PackageDescription

let package = Package(name: "FanControl", platforms: [.macOS(.v14)], targets: [
    .target(name: "FanControl", swiftSettings: [.defaultIsolation(MainActor.self), .swiftLanguageMode(.v5)]),
    .testTarget(name: "LicenseTests", dependencies: ["FanControl"], swiftSettings: [.swiftLanguageMode(.v5)])
])
''')
    subprocess.run(["xcrun", "swift", "test", "--package-path", str(package)], check=True)
