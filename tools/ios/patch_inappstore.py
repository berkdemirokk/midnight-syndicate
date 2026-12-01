#!/usr/bin/env python3
"""Patches godot-ios-plugins' inappstore (MIT) so the game can tell a cancelled purchase from a failed one and
can see Ask to Buy. Run by .github/workflows/build-ios.yml on the macOS runner after cloning the plugin:

    python3 tools/ios/patch_inappstore.py <path to plugins/inappstore/in_app_store.mm>

Every replacement must match exactly once; any other count stops the build with a message, so an upstream change
shows up as a red CI step and never as a silently different plugin.
"""
import re
import sys

EDITS = [
    # Failed purchase: add the NSError code (SKErrorPaymentCancelled = 2) next to the text.
    (
        r'(case SKPaymentTransactionStateFailed: \{.*?ret\["error"\] = String::utf8\(\[transaction\.error\.localizedDescription UTF8String\]\);)',
        r'\1\n\t\t\t\tret["error_code"] = (int)transaction.error.code;',
    ),
    # Ask to Buy: report "deferred" instead of the same "progress" the purchase sheet uses.
    (
        r'(case SKPaymentTransactionStateDeferred: \{\s*ret\["type"\] = "purchase";\s*ret\["result"\] = )"progress";',
        r'\1"deferred";',
    ),
]


def main() -> int:
    if len(sys.argv) != 2:
        print(__doc__)
        return 2
    path = sys.argv[1]
    with open(path, encoding="utf-8") as f:
        src = f.read()
    for pattern, repl in EDITS:
        found = len(re.findall(pattern, src, flags=re.S))
        if found != 1:
            print(f"patch_inappstore: expected 1 match, found {found} for: {pattern[:70]}...", file=sys.stderr)
            return 1
        src = re.sub(pattern, repl, src, count=1, flags=re.S)
    with open(path, "w", encoding="utf-8") as f:
        f.write(src)
    print("patch_inappstore: ok, %d edits" % len(EDITS))
    return 0


if __name__ == "__main__":
    sys.exit(main())
