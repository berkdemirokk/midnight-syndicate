#!/usr/bin/env python3
"""Patches godot-ios-plugins' inappstore (MIT) so the game can tell a cancelled purchase from a failed one and
can see Ask to Buy, and adds request_review() (the system rating sheet, SKStoreReviewController) for the game's
ReviewPrompt. Run by .github/workflows/build-ios.yml on the macOS runner after cloning the plugin:

    python3 tools/ios/patch_inappstore.py <path to plugins/inappstore/in_app_store.mm>

Every replacement must match exactly once; any other count stops the build with a message, so an upstream change
shows up as a red CI step and never as a silently different plugin. The review edits are all-or-nothing and optional:
if upstream moved, the build warns and ships without the method (the game checks has_method and asks nothing).
"""
import os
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

# request_review(): header declaration, binding, UIKit import and the method (iOS 14+ scene API, older fallback).
REVIEW_H = [
    (r'(\tvoid set_auto_finish_transaction\(bool b\);)', r'\1\n\tvoid request_review();'),
]
REVIEW_MM = [
    (r'(#import <StoreKit/StoreKit\.h>)', r'\1\n#import <UIKit/UIKit.h>'),
    (
        r'(\tClassDB::bind_method\(D_METHOD\("set_auto_finish_transaction"\), &InAppStore::set_auto_finish_transaction\);)',
        r'\1\n\tClassDB::bind_method(D_METHOD("request_review"), &InAppStore::request_review);',
    ),
    (
        r'(void InAppStore::set_auto_finish_transaction\(bool b\) \{\s*transactions_observer\.shouldAutoFinishTransactions = b;\s*\})',
        r"""\1

void InAppStore::request_review() {
	if (@available(iOS 14.0, *)) {
		for (UIScene *scene in [UIApplication sharedApplication].connectedScenes) {
			if (scene.activationState == UISceneActivationStateForegroundActive && [scene isKindOfClass:[UIWindowScene class]]) {
				[SKStoreReviewController requestReviewInScene:(UIWindowScene *)scene];
				return;
			}
		}
	}
	[SKStoreReviewController requestReview];
}""",
    ),
]


def _count_all(edits, src):
    return all(len(re.findall(p, src, flags=re.S)) == 1 for p, _ in edits)


def _apply(edits, src):
    for pattern, repl in edits:
        src = re.sub(pattern, repl, src, count=1, flags=re.S)
    return src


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
    header = os.path.join(os.path.dirname(path), "in_app_store.h")
    hsrc = open(header, encoding="utf-8").read() if os.path.exists(header) else ""
    review = _count_all(REVIEW_MM, src) and _count_all(REVIEW_H, hsrc)
    if review:
        src = _apply(REVIEW_MM, src)
        with open(header, "w", encoding="utf-8") as f:
            f.write(_apply(REVIEW_H, hsrc))
    else:
        print("::warning::patch_inappstore: request_review not added (upstream changed); no rating sheet in this build")
    with open(path, "w", encoding="utf-8") as f:
        f.write(src)
    print("patch_inappstore: ok, %d edits, request_review %s" % (len(EDITS), "added" if review else "skipped"))
    return 0


if __name__ == "__main__":
    sys.exit(main())
