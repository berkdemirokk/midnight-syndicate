class_name BuildInfo
## Which commit a shipped build is. The iOS CI writes res://build_info.txt ("<sha8> <ref> run <n>") before the export
## (.github/workflows/build-ios.yml); an editor or local run has no file and reads "". Shown on the main menu's version
## line and on the perf card, so an owner photo of either names the exact build (TestFlight builds were not traceable).

const PATH: String = "res://build_info.txt"


static func tag() -> String:
	if not FileAccess.file_exists(PATH):
		return ""
	return FileAccess.get_file_as_string(PATH).strip_edges().get_slice("\n", 0)


## What follows the version number in the main menu: a debug or device-test build names the commit, the store build
## shows the build number alone, the way iOS writes it: "1.0 (46)".
static func suffix(t: String, name_commit: bool) -> String:
	if t.is_empty():
		return ""
	return "  ·  " + t if name_commit else " (%s)" % t.get_slice(" run ", 1)
