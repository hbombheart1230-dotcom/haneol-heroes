# 내보내기 관문 (메인 12-15): 캐시를 지운 pck를 PC에서 --main-pack으로 30초 돌려 SCRIPT ERROR·Parse Error가 0이어야 APK를 만든다.
# lane은 편집기 클래스 캐시 덕에 통과해서 20.2 boss_break.gd:155 Parse Error를 못 잡았다.
# 쓰기: & tools/build/export_gate.ps1 -Proj <프로젝트 폴더> -Godot <godot console exe>   (실패면 throw)
param(
  [string]$Proj = (Get-Location).Path,
  [string]$Godot = "C:/Users/mush2/AppData/Local/Microsoft/WinGet/Packages/GodotEngine.GodotEngine_Microsoft.Winget.Source_8wekyb3d8bbwe/Godot_v4.7.2-stable_win64_console.exe",
  [int]$Seconds = 30
)
$ErrorActionPreference = "Continue"
Set-Location $Proj
Remove-Item -Recurse -Force .godot/exported -ErrorAction SilentlyContinue
New-Item -ItemType Directory -Force build/gate | Out-Null
$pck = Join-Path $Proj "build/gate/gate.pck"
Remove-Item -Force $pck -ErrorAction SilentlyContinue
& $Godot --headless --path . --export-pack "Android" $pck 2>&1 | Select-Object -Last 3
if (-not (Test-Path $pck)) { throw "gate: pck export failed" }
# 프로젝트 밖 빈 폴더에서 돌린다 (편집기 .godot 캐시를 못 보게)
$run = Join-Path $env:TEMP ("hh_gate_" + [guid]::NewGuid().ToString("N"))
New-Item -ItemType Directory -Force $run | Out-Null
$log = Join-Path $Proj "build/gate/gate_run.log"
$p = Start-Process -FilePath $Godot -ArgumentList @("--main-pack", "`"$pck`"", "--audio-driver", "Dummy") `
  -WorkingDirectory $run -RedirectStandardOutput $log -RedirectStandardError "$log.err" -PassThru -WindowStyle Hidden
Start-Sleep -Seconds $Seconds
if (-not $p.HasExited) { Stop-Process -Id $p.Id -Force }
Start-Sleep -Seconds 2
$all = @(Get-Content $log -ErrorAction SilentlyContinue) + @(Get-Content "$log.err" -ErrorAction SilentlyContinue)
$bad = @($all | Select-String -Pattern "SCRIPT ERROR|Parse Error")
Remove-Item -Recurse -Force $run -ErrorAction SilentlyContinue
Remove-Item -Recurse -Force .godot/exported -ErrorAction SilentlyContinue
"gate: log lines " + $all.Count + ", SCRIPT ERROR/Parse Error " + $bad.Count
if ($bad.Count -gt 0) {
  $bad | Select-Object -First 8 | ForEach-Object { "  " + $_.Line }
  throw "gate: script errors in exported pck"
}
"gate: PASS"
