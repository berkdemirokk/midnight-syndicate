# SUPERSEDED: tools/gpu_verify.py (or tools\gpu_verify.bat) runs this Barcelona pass together with every Istanbul track,
# the garage and the launch peaks, and writes one PASS/FAIL report. Kept for a Barcelona-only rerun.
# Consolidated Barcelona render pass for the LOCAL GPU session (Windows 11, RTX 5060 Ti). Cloud sessions have no GPU:
# their software renders are never quality or performance evidence. Run from the repo root in PowerShell:
#   powershell -ExecutionPolicy Bypass -File tools\render_barcelona.ps1 [-Track eixample] [-Tod night] [-LowOnly]
# Output: evidence/screens/barcelona_tracks/bcn_<track>_<tod>_<view>[_low].png + .json (perf probe: draw calls,
# primitives, frame times). Budgets to check: High 450k primitives / 500 draws, Low ~230k / 230 draws (desktop numbers,
# NOT iPhone numbers). Look at every frame before calling anything done (CLAUDE.md "Graphics first").
param([string]$Track = "", [string]$Tod = "", [switch]$LowOnly)
$godot = "C:\Users\berk\tools\godot\Godot_v4.7.2-stable_win64_console.exe"
& $godot --headless --path game --import | Out-Null
$extra = @()
if ($Track -ne "") { $extra += "--track=$Track" }
if ($Tod -ne "") { $extra += "--tod=$Tod" }
$presets = if ($LowOnly) { @("low") } else { @("high", "low") }
foreach ($p in $presets) {
    $args = @("--path", "game", "--audio-driver", "Dummy", "--resolution", "1920x1080", "--position", "20000,0",
              "res://devtools/capture_boot.tscn", "--", "--capture=barcelona_tracks", "--timeout=1800", "--preset=$p") + $extra
    Write-Host "== preset $p =="
    & $godot @args
    if ($LASTEXITCODE -ne 0) { Write-Error "capture failed on preset $p (exit $LASTEXITCODE)"; exit $LASTEXITCODE }
}
py -3.10 -c "import json,glob;rows=[json.load(open(f)) for f in sorted(glob.glob('evidence/screens/barcelona_tracks/*.json'))];[print(r['name'],r['preset'],r['perf'].get('draw_calls'),r['perf'].get('primitives')) for r in rows]"
