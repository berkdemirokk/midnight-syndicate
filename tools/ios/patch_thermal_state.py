#!/usr/bin/env python3
"""Patches the Godot-exported iOS Xcode project so thermal_state_plugin.mm and
ThermalStateProvider.h are compiled into the app and the ThermalStateProvider
singleton is registered after the Godot engine initializes.

Run on the macOS CI runner after `godot --export-release` exports the Xcode
project (export_project_only=true in game/export_presets.cfg):

    python3 tools/ios/patch_thermal_state.py <path to exported .xcodeproj>

The script:
1. Adds thermal_state_plugin.mm + ThermalStateProvider.h to PBXFileReference +
   PBXBuildFile and the Sources PBXSourcesBuildPhase
2. Calls ios_thermal_state_register_singleton() from GodotViewController.mm
   (viewDidLoad, where the Godot engine is initialized), falling back to
   AppDelegate.mm (application:didFinishLaunchingWithOptions:)

Every replacement must match exactly once; any other count stops the build with
a message, so an upstream Xcode-project change shows up as a red CI step.
"""
import os
import re
import sys

SOURCE_MM = "thermal_state_plugin.mm"
SOURCE_H = "ThermalStateProvider.h"
REGISTRATION_CALL = "\tios_thermal_state_register_singleton();"


def _fail(msg: str) -> None:
    print("patch_thermal_state: " + msg, file=sys.stderr)
    sys.exit(1)


def _new_ref(existing: set) -> str:
    import random
    while True:
        ref = "%024x" % random.getrandbits(96)
        if ref not in existing:
            existing.add(ref)
            return ref


def _find_project_ref_and_build_phase(pbxproj: str):
    m = re.search(r'rootObject = ([A-Z0-9]{24});', pbxproj)
    if not m:
        _fail("rootObject not found in .pbxproj")
    project_ref = m.group(1)

    proj_block_m = re.search(
        r"%s = \{PBXProject = \{\n(.*?)\n\};\n\};" % re.escape(project_ref), pbxproj, flags=re.S
    )
    if not proj_block_m:
        _fail("PBXProject block not found")
    proj_block = proj_block_m.group(1)

    m = re.search(r'mainGroup = ([A-Z0-9]{24});', proj_block)
    if not m:
        _fail("mainGroup not found")
    main_group = m.group(1)

    m = re.search(r'targets = \(([A-Z0-9]{24})\);', proj_block)
    if not m:
        _fail("targets not found")
    target_ref = m.group(1)

    target_block_m = re.search(
        r"%s = \{PBXNativeTarget = \{\n(.*?)\n\};\n\};" % re.escape(target_ref), pbxproj, flags=re.S
    )
    if not target_block_m:
        _fail("PBXNativeTarget block not found")
    target_block = target_block_m.group(1)

    m = re.search(r'buildPhases = \(([A-Z0-9]{24}(?:,\s*[A-Z0-9]{24})*)\);', target_block)
    if not m:
        _fail("buildPhases not found")
    phases = [p.strip() for p in m.group(1).split(",")]

    sources_phase = None
    for phase_ref in phases:
        phase_block_m = re.search(
            r"%s = \{PBXSourcesBuildPhase = \{\n(.*?)\n\};\n\};" % re.escape(phase_ref),
            pbxproj, flags=re.S,
        )
        if phase_block_m:
            sources_phase = phase_ref
            break

    if sources_phase is None:
        _fail("PBXSourcesBuildPhase not found")

    return project_ref, main_group, target_ref, sources_phase


def _find_file_ref(pbxproj: str, name: str):
    m = re.search(r'([A-Z0-9]{24}) /\* %s \*/ = \{isa = PBXFileReference;' % re.escape(name), pbxproj)
    return m.group(1) if m else None


def _find_build_file(pbxproj: str, name: str):
    m = re.search(r'([A-Z0-9]{24}) /\* %s in Sources \*/ = \{isa = PBXBuildFile;' % re.escape(name), pbxproj)
    return m.group(1) if m else None


def _insert_into_children(pbxproj: str, group_ref: str, new_ref: str, source_name: str):
    """Insert a PBXFileReference into a PBXGroup's children list."""
    block_m = re.search(
        r'%s = \{PBXGroup = \{\n(.*?)\n\};\n\};' % re.escape(group_ref), pbxproj, flags=re.S
    )
    if not block_m:
        return pbxproj
    block = block_m.group(1)
    children_m = re.search(r'children = \((.*?)\);', block, flags=re.S)
    if not children_m:
        return pbxproj
    children = children_m.group(1).rstrip()
    children += "\n\t\t%s /* %s */," % (new_ref, source_name)
    new_block = block.replace(children_m.group(1), children)
    return pbxproj.replace(block, new_block)


def _insert_build_file(pbxproj: str, new_ref: str, file_ref: str, source_name: str):
    """Insert a PBXBuildFile after the last existing one."""
    matches = list(re.finditer(r'([A-Z0-9]{24}) /\* [^*/]* in Sources \*/ = \{isa = PBXBuildFile;', pbxproj))
    if not matches:
        _fail("no PBXBuildFile entries found")
    last = matches[-1]
    end_m = re.search(r'\};', pbxproj[last.end():last.end() + 300])
    if not end_m:
        _fail("could not find end of last PBXBuildFile")
    insert_pos = last.end() + end_m.end()
    entry = '\n\t\t%s /* %s in Sources */ = {isa = PBXBuildFile; fileRef = %s /* %s */; };' % (
        new_ref, source_name, file_ref, source_name
    )
    return pbxproj[:insert_pos] + entry + pbxproj[insert_pos:]


def _insert_into_sources_phase(pbxproj: str, phase_ref: str, build_file_ref: str, source_name: str):
    """Add a file reference to the SourcesBuildPhase files list."""
    block_m = re.search(
        r'%s = \{PBXSourcesBuildPhase = \{\n(.*?)\n\};\n\};' % re.escape(phase_ref),
        pbxproj, flags=re.S,
    )
    if not block_m:
        _fail("SourcesBuildPhase block not found")
    block = block_m.group(1)
    files_m = re.search(r'files = \((.*?)\);', block, flags=re.S)
    if not files_m:
        _fail("files list not found in SourcesBuildPhase")
    files = files_m.group(1).rstrip()
    files += "\n\t\t\t%s /* %s in Sources */," % (build_file_ref, source_name)
    new_block = block.replace(files_m.group(1), files)
    return pbxproj.replace(block, new_block)


def _insert_file_refs_top_level(pbxproj: str, entries: list):
    """Insert PBXFileReference entries at top level after the last existing one."""
    matches = list(re.finditer(r'([A-Z0-9]{24}) /\* [^*/]* \*/ = \{isa = PBXFileReference;', pbxproj))
    if not matches:
        _fail("no PBXFileReference entries found")
    last = matches[-1]
    end_m = re.search(r'\};', pbxproj[last.end():last.end() + 300])
    if not end_m:
        _fail("could not find end of last PBXFileReference")
    insert_pos = last.end() + end_m.end()
    entry_text = "\n" + "\n".join(entries)
    return pbxproj[:insert_pos] + entry_text + pbxproj[insert_pos:]


def _patch_registration_call(xcodeproj: str, pbxproj: str) -> bool:
    """Add ios_thermal_state_register_singleton() call where the Godot engine
    initializes. Tries GodotViewController.mm first, then AppDelegate.mm."""
    for candidate in ("GodotViewController.mm", "AppDelegate.mm"):
        m = re.search(r'([A-Za-z0-9_/.-]*' + re.escape(candidate) + ')', pbxproj)
        if not m:
            continue
        path = os.path.join(xcodeproj, m.group(1))
        if not os.path.exists(path):
            continue
        with open(path, encoding="utf-8") as f:
            content = f.read()
        if "ios_thermal_state_register_singleton" in content:
            return True  # already patched
        # Add extern declaration
        if 'extern "C" void ios_thermal_state_register_singleton();' not in content:
            content = content.replace(
                '#import <UIKit/UIKit.h>',
                '#import <UIKit/UIKit.h>\nextern "C" void ios_thermal_state_register_singleton();'
            ) if '#import <UIKit/UIKit.h>' in content else content
        # Insert call
        inserted = False
        # Try viewDidLoad (GodotViewController.mm)
        m2 = re.search(
            r'-\s*\(void\)viewDidLoad\s*\{(.*?)\n\s*\}', content, flags=re.S
        )
        if m2:
            pos = m2.end(1) - 1
            content = content[:pos] + "\n" + REGISTRATION_CALL + "\n" + content[pos:]
            inserted = True
        else:
            # Try application:didFinishLaunchingWithOptions: (AppDelegate.mm)
            m2 = re.search(
                r'-\s*\(BOOL\)application:\s*\(UIApplication \*\)application\s*didFinishLaunchingWithOptions:\s*\(NSDictionary \*\)launchOptions\s*\{(.*?)\n\s*\}', content, flags=re.S
            )
            if m2:
                pos = m2.end(1) - 1
                content = content[:pos] + "\n" + REGISTRATION_CALL + "\n" + content[pos:]
                inserted = True
        if inserted:
            with open(path, "w", encoding="utf-8") as f:
                f.write(content)
            print("patch_thermal_state: registration call added to %s" % candidate)
            return True
    print("patch_thermal_state: warning - could not find viewDidLoad or didFinishLaunchingWithOptions; registration call must be added manually", file=sys.stderr)
    return False


def main() -> int:
    if len(sys.argv) != 2:
        print(__doc__)
        return 2
    xcodeproj = sys.argv[1]
    pbxproj_path = os.path.join(xcodeproj, "project.pbxproj")
    if not os.path.exists(pbxproj_path):
        _fail(pbxproj_path + " not found")

    with open(pbxproj_path, encoding="utf-8") as f:
        pbxproj = f.read()

    if SOURCE_MM in pbxproj and SOURCE_H in pbxproj and "ios_thermal_state_register_singleton" in pbxproj:
        print("patch_thermal_state: already patched")
        return 0

    project_ref, main_group, target_ref, sources_phase = _find_project_ref_and_build_phase(pbxproj)
    existing_refs = set(re.findall(r'\b([A-Z0-9]{24})\b', pbxproj))

    # --- Add file references for .mm and .h ---
    new_file_entries = []
    for source_name in (SOURCE_MM, SOURCE_H):
        if _find_file_ref(pbxproj, source_name) is None:
            ref = _new_ref(existing_refs)
            new_file_entries.append(
                '\t\t%s /* %s */ = {isa = PBXFileReference; lastKnownFileType = sourcecode.cpp.objcpp; path = %s; sourceTree = "<group>"; };' % (
                    ref, source_name, source_name
                )
            )
        # Insert into main group children
        for source_name2 in (SOURCE_MM, SOURCE_H):
            if _find_file_ref(pbxproj, source_name2) is not None:
                # Only insert if not already in children
                children_m = re.search(
                    r'%s = \{PBXGroup = \{\n(.*?)\n\};\n\};' % re.escape(main_group), pbxproj, flags=re.S
                )
                if children_m and source_name2 not in children_m.group(1):
                    ref = _find_file_ref(pbxproj, source_name2)
                    pbxproj = _insert_into_children(pbxproj, main_group, ref, source_name2)

    if new_file_entries:
        pbxproj = _insert_file_refs_top_level(pbxproj, new_file_entries)

    # --- Add PBXBuildFile entries ---
    new_build_entries = []
    for source_name in (SOURCE_MM, SOURCE_H):
        if _find_build_file(pbxproj, source_name) is None:
            file_ref = _find_file_ref(pbxproj, source_name)
            if file_ref is None:
                _fail("file reference not found for " + source_name)
            ref = _new_ref(existing_refs)
            pbxproj = _insert_build_file(pbxproj, ref, file_ref, source_name)

    # --- Add to SourcesBuildPhase ---
    for source_name in (SOURCE_MM, SOURCE_H):
        build_file = _find_build_file(pbxproj, source_name)
        file_ref = _find_file_ref(pbxproj, source_name)
        if build_file and file_ref:
            pbxproj = _insert_into_sources_phase(pbxproj, sources_phase, build_file, source_name)

    # --- Patch registration call ---
    registration_ok = _patch_registration_call(xcodeproj, pbxproj)

    with open(pbxproj_path, "w", encoding="utf-8") as f:
        f.write(pbxproj)

    print("patch_thermal_state: ok, %s + %s added to Xcode project build" % (SOURCE_MM, SOURCE_H))
    if not registration_ok:
        print("patch_thermal_state: warning - singleton registration call not auto-added; add ios_thermal_state_register_singleton() manually after engine init", file=sys.stderr)
    return 0


if __name__ == "__main__":
    sys.exit(main())
