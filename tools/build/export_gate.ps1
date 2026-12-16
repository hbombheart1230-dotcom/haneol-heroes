# 내보내기 관문 (메인 12-15): 캐시를 지운 pck를 PC에서 --main-pack으로 30초 돌려 SCRIPT ERROR·Parse Error가 0이어야 APK를 만든다.
# lane은 편집기 클래스 캐시 덕에 통과해서 20.2 boss_break.gd:155 Parse Error를 못 잡았다.
# 쓰기: & tools/build/export_gate.ps1 -Proj <프로젝트 폴더> -Godot <godot console exe>   (실패면 throw)
param(
  [string]$Proj = (Get-Location).Path,
  [string]$Godot = "C:/Users/mush2/AppData/Local/Microsoft/WinGet/Packages/GodotEngine.GodotEngine_Microsoft.Winget.Source_8wekyb3d8bbwe/Godot_v4.7.2-stable_win64_console.exe",
  [int]$Seconds = 30,
  [int]$ProbeTimeoutSec = 600   # 판 탐침 35초(틱) = PC 헤드리스 실제 약 136초
)
$ErrorActionPreference = "Continue"
Set-Location $Proj
Remove-Item -Recurse -Force .godot/exported -ErrorAction SilentlyContinue
New-Item -ItemType Directory -Force build/gate | Out-Null
$pck = Join-Path $Proj "build/gate/gate.pck"
Remove-Item -Force $pck -ErrorAction SilentlyContinue
& $Godot --headless --path . --export-pack "Android" $pck 2>&1 | Select-Object -Last 3
$exportRc = $LASTEXITCODE
if ($exportRc -ne 0) { throw "gate: pck export exit code $exportRc" }
if (-not (Test-Path $pck) -or (Get-Item $pck).Length -lt 1MB) { throw "gate: pck export failed (missing or too small)" }
# 프로젝트 밖 빈 폴더에서 돌린다 (편집기 .godot 캐시를 못 보게)
$run = Join-Path $env:TEMP ("hh_gate_" + [guid]::NewGuid().ToString("N"))
New-Item -ItemType Directory -Force $run | Out-Null
$log = Join-Path $Proj "build/gate/gate_run.log"
$p = Start-Process -FilePath $Godot -ArgumentList @("--main-pack", "`"$pck`"", "--audio-driver", "Dummy") `
  -WorkingDirectory $run -RedirectStandardOutput $log -RedirectStandardError "$log.err" -PassThru -WindowStyle Hidden
if ($null -eq $p) { throw "gate: game process did not start" }
$null = $p.Handle
Start-Sleep -Seconds $Seconds
# 30초 뒤에도 살아 있어야 한다 (곧바로 꺼지면 시작 실패로 본다)
$alive = -not $p.HasExited
if ($alive) { Stop-Process -Id $p.Id -Force } else { $exitCode = $p.ExitCode }
Start-Sleep -Seconds 2
$all = @(Get-Content $log -ErrorAction SilentlyContinue) + @(Get-Content "$log.err" -ErrorAction SilentlyContinue)
$bad = @($all | Select-String -Pattern "SCRIPT ERROR|Parse Error")
$banner = @($all | Select-String -SimpleMatch "Godot Engine v").Count -gt 0
# 둘째: pck 안 res://scripts 전부를 캐시 없이 load (첫 화면에서 안 읽히는 판 안 스크립트까지, 메인 12-15)
$loader = Join-Path $PSScriptRoot "load_all_scripts.gd"
$llog = Join-Path $Proj "build/gate/gate_load_all.log"
Push-Location $run
& $Godot --headless --main-pack $pck --audio-driver Dummy --script $loader *> $llog
$loadRc = $LASTEXITCODE
Pop-Location
$lall = @(Get-Content $llog -ErrorAction SilentlyContinue)
$lbad = @($lall | Select-String -Pattern "SCRIPT ERROR|Parse Error|\[load-all\] FAIL")
$lsum = @($lall | Select-String -Pattern "\[load-all\] scripts (\d+) failed (\d+)")
$lcount = if ($lsum.Count -gt 0) { [int]$lsum[0].Matches[0].Groups[1].Value } else { 0 }
# 사건: hansan_allied_barrage는 역사 장면(34a69a6f)으로 한산에서 빠짐 → hansan_teppo_barrage (12-16)
# 셋째: 판 탐침 — 한산·순신 판에 실제로 들어가 사건을 억지로 일으켜 치는지·스크립트 오류 0인지 (stage_probe.gd, 12-15)
$probe = Join-Path $PSScriptRoot "stage_probe.gd"
$plog = Join-Path $Proj "build/gate/gate_stage_probe.log"
$pp = Start-Process -FilePath $Godot -ArgumentList @("--headless", "--main-pack", "`"$pck`"", "--audio-driver", "Dummy", "--script", "`"$probe`"", "--", "hansan_1592", "yi_sun_sin", "35", "hansan_teppo_barrage", "5") `
  -WorkingDirectory $run -RedirectStandardOutput $plog -RedirectStandardError "$plog.err" -PassThru -WindowStyle Hidden
if ($null -eq $pp) { throw "gate: stage probe did not start" }
$null = $pp.Handle   # Start-Process: 핸들을 잡아 두지 않으면 ExitCode가 빈 값으로 온다
$probeDone = $pp.WaitForExit($ProbeTimeoutSec * 1000)
if (-not $probeDone) { Stop-Process -Id $pp.Id -Force }
$probeRc = if ($probeDone) { $pp.ExitCode } else { -1 }
$pline = @(Get-Content $plog -ErrorAction SilentlyContinue | Select-String -Pattern "^\[stage-probe\] stage ")
$pline = if ($pline.Count -gt 0) { $pline[-1].Line } else { "(no summary line)" }
Remove-Item -Recurse -Force $run -ErrorAction SilentlyContinue
Remove-Item -Recurse -Force .godot/exported -ErrorAction SilentlyContinue
"gate: log lines " + $all.Count + ", SCRIPT ERROR/Parse Error " + $bad.Count + ", alive at ${Seconds}s " + $alive + ", engine banner " + $banner
"gate: load-all scripts " + $lcount + ", errors " + $lbad.Count + ", exit code " + $loadRc
if (-not $banner) { throw "gate: no engine banner in log (game did not start)" }
if (-not $alive) { throw "gate: game exited before ${Seconds}s (exit code $exitCode)" }
if ($bad.Count -gt 0) {
  $bad | Select-Object -First 8 | ForEach-Object { "  " + $_.Line }
  throw "gate: script errors in exported pck"
}
if ($lcount -lt 100) { throw "gate: load-all saw only $lcount scripts (loader did not run?)" }
if ($loadRc -ne 0 -or $lbad.Count -gt 0) {
  $lbad | Select-Object -First 8 | ForEach-Object { "  " + $_.Line }
  throw "gate: scripts failed to load from exported pck"
}
"gate: stage probe " + $pline + " (exit code " + $probeRc + ")"
if (-not $probeDone) { throw "gate: stage probe timed out after ${ProbeTimeoutSec}s" }
if ($probeRc -ne 0 -or -not $pline.EndsWith("result PASS")) {
  Get-Content $plog -ErrorAction SilentlyContinue | Select-String -Pattern "\[stage-probe\] (FAIL|script error)" | Select-Object -First 8 | ForEach-Object { "  " + $_.Line }
  throw "gate: stage probe failed"
}
"gate: PASS"
