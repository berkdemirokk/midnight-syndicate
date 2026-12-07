param([string]$tag,[string]$flag="")
Set-Location "C:\Users\berk\car race\.claude\worktrees\w6-night"
$out="evidence/screens/night_wave6"
function Cap($name,[string[]]$a,$src){
  if($flag){$a=$a+$flag}; py -3.10 tools/ui_capture.py tod_tracks @a | Out-Null
  foreach($e in "png","json"){ Copy-Item "evidence/screens/tod_tracks/$src.$e" "$out/${tag}_$name.$e" -Force }
}
Cap "high_night_t6"  @("--only=bogaz:night","--at=6") "bogaz_night_t6"
Cap "high_night_t24" @("--only=bogaz:night","--at=24") "bogaz_night_t24"
Cap "low_night_t6"   @("--only=bogaz:night","--at=6","--preset=low","--phone-profile") "bogaz_night_low_t6"
Cap "low_night_t24"  @("--only=bogaz:night","--at=24","--preset=low","--phone-profile") "bogaz_night_low_t24"
Cap "high_day_t6"    @("--only=bogaz:day","--at=6") "bogaz_day_t6"
Cap "low_day_t6"     @("--only=bogaz:day","--at=6","--preset=low","--phone-profile") "bogaz_day_low_t6"


