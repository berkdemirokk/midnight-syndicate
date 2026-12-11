class_name BuildInfo
## Which commit a shipped build is. The iOS CI writes res://build_info.txt ("<sha8> <ref> run <n>") before the export
## (.github/workflows/build-ios.yml); an editor or local run has no file and reads "". Shown on the main menu's version
## line and on the perf card, so an owner photo of either names the exact build (TestFlight builds were not traceable).

const PATH: String = "res://build_info.txt"


static func tag() -> String:
	if not FileAccess.file_exists(PATH):
		return ""
	return FileAccess.get_file_as_string(PATH).strip_edges().get_slice("\n", 0)
