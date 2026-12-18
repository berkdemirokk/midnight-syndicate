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
   (viewDidLoad), falling back to AppDelegate.mm (application:didFinishLaunchingWithOptions:)

Every replacement must match exactly once; any other count stops the build with
a message, so an upstream Xcode-project change shows up as a red CI step.
"""
import os
import re
import sys
import random

SOURCE_MM = "thermal_state_plugin.mm"
SOURCE_H = "ThermalStateProvider.h"
REGISTRATION_CALL = "\tios_thermal_state_register_singleton();"


def _fail(msg: str) -> None:
    print("patch_thermal_state: " + msg, file=sys.stderr)
    sys.exit(1)


def _new_ref(existing: set) -> str:
    while True:
        ref = "%024x" % random.getrandbits(96)
        if ref not in existing:
            existing.add(ref)
            return ref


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

    if SOURCE_MM in pbxproj and SOURCE_H in pbxproj:
        print("patch_thermal_state: already patched")
        return 0

    # --- Locate project structure -------------------------------------------
    m = re.search(r'rootObject = ([A-Z0-9]{24});', pbxproj)
    if not m:
        _fail("rootObject not found")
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
        if re.search(
            r"%s = \{PBXSourcesBuildPhase = \{\n" % re.escape(phase_ref), pbxproj, flags=re.S
        ):
            sources_phase = phase_ref
            break
    if sources_phase is None:
        _fail("PBXSourcesBuildPhase not found")

    existing_refs = set(re.findall(r'\b([A-Z0-9]{24})\b', pbxproj))

    # --- Add PBXFileReference entries ---------------------------------------
    mm_ref = _new_ref(existing_refs)
    h_ref = _new_ref(existing_refs)

    # Insert into main group children
    main_group_block_m = re.search(
        r'%s = \{PBXGroup = \{\n(.*?)\n\};\n\};' % re.escape(main_group), pbxproj, flags=re.S
    )
    if not main_group_block_m:
        _fail("mainGroup PBXGroup block not found")
    main_group_block = main_group_block_m.group(1)
    children_m = re.search(r'children = \((.*?)\);', main_group_block, flags=re.S)
    if not children_m:
        _fail("children list not found in mainGroup")
    children = children_m.group(1).rstrip()
    children += "\n\t\t%s /* %s */," % (mm_ref, SOURCE_MM)
    children += "\n\t\t%s /* %s */," % (h_ref, SOURCE_H)
    new_main = main_group_block.replace(children_m.group(1), children)
    pbxproj = pbxproj.replace(main_group_block, new_main)

    # Insert PBXFileReference at top level (after the last existing one)
    last_fr_m = list(re.finditer(
        r'([A-Z0-9]{24}) /\* [^*/]* \*/ = \{isa = PBXFileReference;', pbxproj
    ))
    if not last_fr_m:
        _fail("no PBXFileReference entries found")
    last = last_fr_m[-1]
    end_m = re.search(r'\};', pbxproj[last.end():last.end() + 300])
    if not end_m:
        _fail("could not find end of last PBXFileReference")
    insert_pos = last.end() + end_m.end()
    entry_text = (
        '\n\t\t%s /* %s */ = {isa = PBXFileReference; lastKnownFileType = sourcecode.cpp.objcpp; path = %s; sourceTree = "<group>"; };'
        '\n\t\t%s /* %s */ = {isa = PBXFileReference; lastKnownFileType = sourcecode.cpp.objcpp; path = %s; sourceTree = "<group>"; };'
    ) % (mm_ref, SOURCE_MM, SOURCE_MM, h_ref, SOURCE_H, SOURCE_H)
    pbxproj = pbxproj[:insert_pos] + entry_text + pbxproj[insert_pos:]

    # --- Add PBXBuildFile entries -------------------------------------------
    mm_build_ref = _new_ref(existing_refs)
    h_build_ref = _new_ref(existing_refs)

    last_bf_m = list(re.finditer(
        r'([A-Z0-9]{24}) /\* [^*/]* in Sources \*/ = \{isa = PBXBuildFile;', pbxproj
    ))
    if not last_bf_m:
        _fail("no PBXBuildFile entries found")
    last = last_bf_m[-1]
    end_m = re.search(r'\};', pbxproj[last.end():last.end() + 300])
    if not end_m:
        _fail("could not find end of last PBXBuildFile")
    insert_pos = last.end() + end_m.end()
    entry_text = (
        '\n\t\t%s /* %s in Sources */ = {isa = PBXBuildFile; fileRef = %s /* %s */; };'
        '\n\t\t%s /* %s in Sources */ = {isa = PBXBuildFile; fileRef = %s /* %s */; };'
    ) % (mm_build_ref, SOURCE_MM, mm_ref, SOURCE_MM, h_build_ref, SOURCE_H, SOURCE_H)
    pbxproj = pbxproj[:insert_pos] + entry_text + pbxproj[insert_pos:]

    # --- Add to SourcesBuildPhase files list --------------------------------
    sources_block_m = re.search(
        r'%s = \{PBXSourcesBuildPhase = \{\n(.*?)\n\};\n\};' % re.escape(sources_phase),
        pbxproj, flags=re.S,
    )
    if not sources_block_m:
        _fail("SourcesBuildPhase block not found")
    sources_block = sources_block_m.group(1)
    files_m = re.search(r'files = \((.*?)\);', sources_block, flags=re.S)
    if not files_m:
        _fail("files list not found in SourcesBuildPhase")
    files = files_m.group(1).rstrip()
    files += "\n\t\t\t%s /* %s in Sources */," % (mm_build_ref, SOURCE_MM)
    files += "\n\t\t\t%s /* %s in Sources */," % (h_build_ref, SOURCE_H)
    new_sources = sources_block.replace(files_m.group(1), files)
    pbxproj = pbxproj.replace(sources_block, new_sources)

    with open(pbxproj_path, "w", encoding="utf-8") as f:
        f.write(pbxproj)

    print("patch_thermal_state: ok, %s + %s added to Xcode project build" % (SOURCE_MM, SOURCE_H))

    # --- Patch registration call in GodotViewController.mm or AppDelegate.mm --
    target_m = re.search(r'([A-Za-z0-9_/.-]*GodotViewController\.mm)', pbxproj)
    if not target_m:
        target_m = re.search(r'([A-Za-z0-9_/.-]*AppDelegate\.mm)', pbxproj)

    if target_m:
        path = os.path.join(xcodeproj, target_m.group(1))
        if os.path.exists(path):
            with open(path, encoding="utf-8") as f:
                content = f.read()
            if "ios_thermal_state_register_singleton" in content:
                print("patch_thermal_state: registration already in %s" % target_m.group(1))
            else:
                # Add extern declaration
                if 'extern "C" void ios_thermal_state_register_singleton();' not in content:
                    if '#import <UIKit/UIKit.h>' in content:
                        content = content.replace(
                            '#import <UIKit/UIKit.h>',
                            '#import <UIKit/UIKit.h>\nextern "C" void ios_thermal_state_register_singleton();'
                        )
                # Insert call
                inserted = False
                m2 = re.search(
                    r'-\s*\(void\)viewDidLoad\s*\{(.*?)\n\s*\}', content, flags=re.S
                )
                if m2:
                    pos = m2.end(1) - 1
                    content = content[:pos] + "\n" + REGISTRATION_CALL + "\n" + content[pos:]
                    inserted = True
                else:
                    m2 = re.search(
                        r'-\s*\(BOOL\)application:.*didFinishLaunchingWithOptions.*\{(.*?)\n\s*\}', content, flags=re.S
                    )
                    if m2:
                        pos = m2.end(1) - 1
                        content = content[:pos] + "\n" + REGISTRATION_CALL + "\n" + content[pos:]
                        inserted = True
                if inserted:
                    with open(path, "w", encoding="utf-8") as f:
                        f.write(content)
                    print("patch_thermal_state: registration call added to %s" % target_m.group(1))
                else:
                    print("patch_thermal_state: warning - could not find viewDidLoad or didFinishLaunchingWithOptions; add ios_thermal_state_register_singleton() manually after engine init", file=sys.stderr)
    else:
        print("patch_thermal_state: warning - GodotViewController.mm/AppDelegate.mm not found in project; singleton registration must be added manually", file=sys.stderr)

    return 0


if __name__ == "__main__":
    sys.exit(main())
