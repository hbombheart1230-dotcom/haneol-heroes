# 내보내기 관문 (메인 12-15): 캐시를 지운 pck를 PC에서 --main-pack으로 30초 돌려 SCRIPT ERROR·Parse Error가 0이어야 APK를 만든다.
# lane은 편집기 클래스 캐시 덕에 통과해서 20.2 boss_break.gd:155 Parse Error를 못 잡았다.
# 쓰기: & tools/build/export_gate.ps1 -Proj <프로젝트 폴더> -Godot <godot console exe>   (실패면 throw)
param(
  [string]$Proj = (Get-Location).Path,
  [string]$Godot = "C:/Users/mush2/AppData/Local/Microsoft/WinGet/Packages/GodotEngine.GodotEngine_Microsoft.Winget.Source_8wekyb3d8bbwe/Godot_v4.7.2-stable_win64_console.exe",
  [int]$Seconds = 30,
  [int]$ProbeTimeoutSec = 600,  # 판 탐침 35초(틱) = PC 헤드리스 실제 약 136초
  [string]$ReleaseEngine = "$env:APPDATA/Godot/export_templates/4.7.2.stable/windows_release_x86_64.exe"
)
$ErrorActionPreference = "Continue"
Set-Location $Proj
# 추적 안 되는 .gd가 있으면 멈춘다 (12-27: build/의 임시 복사본이 class_name을 겹쳐 선언해 출시 엔진에서 파스 오류). .gdignore·점 폴더 안은 Godot이 안 읽는다.
$stray = @(git -c core.quotepath=false ls-files --others -- "*.gd" | Where-Object {
  $parts = $_ -split "/"; $dir = ""; $seen = $true
  for ($i = 0; $i -lt $parts.Count - 1; $i++) {
    $dir = if ($dir) { "$dir/$($parts[$i])" } else { $parts[$i] }
    if ($parts[$i].StartsWith(".") -or (Test-Path (Join-Path $dir ".gdignore"))) { $seen = $false }
  }
  $seen
})
if ($LASTEXITCODE -ne 0) { throw "gate: git ls-files failed" }
if ($stray.Count -gt 0) { $stray | ForEach-Object { "  untracked: $_" }; throw "gate: untracked .gd files in the project ($($stray.Count))" }
Remove-Item -Recurse -Force .godot/exported -ErrorAction SilentlyContinue
New-Item -ItemType Directory -Force build/gate | Out-Null
$pck = Join-Path $Proj "build/gate/gate.pck"
Remove-Item -Force $pck -ErrorAction SilentlyContinue
# 가져오기(--import) 기록에도 파스 오류가 없어야 한다 (메인 12-28: dash_cue.gd 형 추론 오류가 33부터 시험·관문을 지나감).
# 새 폴더의 첫 가져오기는 클래스 목록이 없어 가짜 오류가 나므로, 나오면 한 번 더 가져와 그 기록으로 가른다.
foreach ($try in 1, 2) {
  $ilog = @(& $Godot --headless --path . --import 2>&1 | ForEach-Object { "$_" })
  $ibad = @($ilog | Select-String -Pattern "SCRIPT ERROR|Parse Error")
  if ($ibad.Count -eq 0) { break }
}
$ilog | Set-Content -Encoding utf8 (Join-Path $Proj "build/gate/gate_import.log")
"gate: import log SCRIPT ERROR/Parse Error " + $ibad.Count
if ($ibad.Count -gt 0) { $ibad | Select-Object -First 8 | ForEach-Object { "  " + $_.Line }; throw "gate: import log has parse errors" }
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
$bad = @($all | Select-String -Pattern "SCRIPT ERROR|Parse Error|Drawing is only allowed")
$banner = @($all | Select-String -SimpleMatch "Godot Engine v").Count -gt 0
# 둘째: pck 안 res://scripts 전부를 캐시 없이 load (첫 화면에서 안 읽히는 판 안 스크립트까지, 메인 12-15)
$loader = Join-Path $PSScriptRoot "load_all_scripts.gd"
$llog = Join-Path $Proj "build/gate/gate_load_all.log"
Push-Location $run
& $Godot --headless --main-pack $pck --audio-driver Dummy --script $loader *> $llog
$loadRc = $LASTEXITCODE
Pop-Location
$lall = @(Get-Content $llog -ErrorAction SilentlyContinue)
$lbad = @($lall | Select-String -Pattern "SCRIPT ERROR|Parse Error|Drawing is only allowed|\[load-all\] FAIL")
$lsum = @($lall | Select-String -Pattern "\[load-all\] scripts (\d+) failed (\d+)")
$lcount = if ($lsum.Count -gt 0) { [int]$lsum[0].Matches[0].Groups[1].Value } else { 0 }
# 구운 pck의 클래스 목록에 res://build·추적 안 되는 경로가 없어야 한다 (12-27)
$tracked = New-Object "System.Collections.Generic.HashSet[string]"
git -c core.quotepath=false ls-files -- "*.gd" | ForEach-Object { [void]$tracked.Add("res://$_") }
$cpaths = @($lall | Select-String -Pattern "\[load-all\] class (res://.+)$" | ForEach-Object { $_.Matches[0].Groups[1].Value.Trim() })
$cbad = @($cpaths | Where-Object { $_.StartsWith("res://build/") -or -not $tracked.Contains($_) })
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
# 넷째: 출시 엔진 (12-23): 출시 틀은 GDScript를 더 엄하게 본다 (free.call_deferred() = Parse Error → 기대는 스크립트 약 30개가 줄줄이 실패).
# 위 셋은 편집기 엔진이라 못 잡는다. 출시 틀은 --main-pack·--script를 안 받으므로 틀 exe 곁에 같은 이름의 pck를 두고 돌린다:
# 첫 화면 $Seconds초, 그다음 override.cfg 자동 로드(load_all_release.gd)로 모든 스크립트 읽기.
if (-not (Test-Path $ReleaseEngine)) { throw "gate: release engine not found: $ReleaseEngine (export templates not installed)" }
$rexe = Join-Path $run "hh_gate_release.exe"
Copy-Item $ReleaseEngine $rexe
Copy-Item $pck (Join-Path $run "hh_gate_release.pck")
$rlog = Join-Path $Proj "build/gate/gate_release_run.log"
$rp = Start-Process -FilePath $rexe -ArgumentList @("--headless", "--audio-driver", "Dummy") `
  -WorkingDirectory $run -RedirectStandardOutput $rlog -RedirectStandardError "$rlog.err" -PassThru -WindowStyle Hidden
if ($null -eq $rp) { throw "gate: release engine did not start" }
$null = $rp.Handle
Start-Sleep -Seconds $Seconds
$ralive = -not $rp.HasExited
if ($ralive) { Stop-Process -Id $rp.Id -Force }
Start-Sleep -Seconds 2
$rall = @(Get-Content $rlog -ErrorAction SilentlyContinue) + @(Get-Content "$rlog.err" -ErrorAction SilentlyContinue)
$rbad = @($rall | Select-String -Pattern "SCRIPT ERROR|Parse Error|Drawing is only allowed")
Copy-Item (Join-Path $PSScriptRoot "load_all_release.gd") $run
$rloader = (Join-Path $run "load_all_release.gd") -replace "\\", "/"
[IO.File]::WriteAllText((Join-Path $run "override.cfg"), "[autoload]`n`nHHGateLoadAll=`"*$rloader`"`n")
$rllog = Join-Path $Proj "build/gate/gate_release_load_all.log"
$rl = Start-Process -FilePath $rexe -ArgumentList @("--headless", "--audio-driver", "Dummy") `
  -WorkingDirectory $run -RedirectStandardOutput $rllog -RedirectStandardError "$rllog.err" -PassThru -WindowStyle Hidden
if ($null -eq $rl) { throw "gate: release load-all did not start" }
$null = $rl.Handle
$rlDone = $rl.WaitForExit(180000)
if (-not $rlDone) { Stop-Process -Id $rl.Id -Force }
$rloadRc = if ($rlDone) { $rl.ExitCode } else { -1 }
$rlall = @(Get-Content $rllog -ErrorAction SilentlyContinue) + @(Get-Content "$rllog.err" -ErrorAction SilentlyContinue)
$rlbad = @($rlall | Select-String -Pattern "SCRIPT ERROR|Parse Error|Drawing is only allowed|\[load-all\] FAIL")
$rlsum = @($rlall | Select-String -Pattern "\[load-all\] scripts (\d+) failed (\d+)")
$rlcount = if ($rlsum.Count -gt 0) { [int]$rlsum[0].Matches[0].Groups[1].Value } else { 0 }
"gate: release engine: run errors " + $rbad.Count + ", alive at ${Seconds}s " + $ralive + ", load-all scripts " + $rlcount + ", errors " + $rlbad.Count + ", exit code " + $rloadRc
if ($rbad.Count -gt 0 -or $rlbad.Count -gt 0) {
  @($rbad + $rlbad) | Select-Object -First 8 | ForEach-Object { "  " + $_.Line }
  throw "gate: script errors on the release engine"
}
if (-not $ralive) { throw "gate: release engine exited before ${Seconds}s" }
if ($rlcount -lt 100) { throw "gate: release load-all saw only $rlcount scripts (loader did not run?)" }
if ($rloadRc -ne 0) { throw "gate: release load-all exit code $rloadRc" }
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
"gate: pck class list " + $cpaths.Count + ", build/untracked paths " + $cbad.Count
if ($cpaths.Count -lt 100) { throw "gate: pck class list has only $($cpaths.Count) entries (loader did not print it?)" }
if ($cbad.Count -gt 0) { $cbad | Select-Object -First 8 | ForEach-Object { "  " + $_ }; throw "gate: pck class list has build/ or untracked paths" }
"gate: stage probe " + $pline + " (exit code " + $probeRc + ")"
if (-not $probeDone) { throw "gate: stage probe timed out after ${ProbeTimeoutSec}s" }
if ($probeRc -ne 0 -or -not $pline.EndsWith("result PASS")) {
  Get-Content $plog -ErrorAction SilentlyContinue | Select-String -Pattern "\[stage-probe\] (FAIL|script error)" | Select-Object -First 8 | ForEach-Object { "  " + $_.Line }
  throw "gate: stage probe failed"
}
# 다섯째: 만주 판 탐침 (12-25 들불 불씨 고리: _draw 밖 그리기 = 엔진 ERROR, 관문이 놓칠 수 있었다)
$mrun = Join-Path $env:TEMP ("hh_gate_m_" + [guid]::NewGuid().ToString("N"))  # 프로젝트 밖 빈 폴더 (.godot 캐시를 못 보게)
New-Item -ItemType Directory -Force $mrun | Out-Null
$mlog = Join-Path $Proj "build/gate/gate_stage_probe_manchuria.log"
$mp = Start-Process -FilePath $Godot -ArgumentList @("--headless", "--main-pack", "`"$pck`"", "--audio-driver", "Dummy", "--script", "`"$probe`"", "--", "manchuria_395", "yi_sun_sin", "35", "manchuria_blizzard", "5") `
  -WorkingDirectory $mrun -RedirectStandardOutput $mlog -RedirectStandardError "$mlog.err" -PassThru -WindowStyle Hidden
if ($null -eq $mp) { throw "gate: manchuria probe did not start" }
$null = $mp.Handle
$mdone = $mp.WaitForExit($ProbeTimeoutSec * 1000)
if (-not $mdone) { Stop-Process -Id $mp.Id -Force; throw "gate: manchuria probe timed out" }
$mall = @(Get-Content $mlog -ErrorAction SilentlyContinue) + @(Get-Content "$mlog.err" -ErrorAction SilentlyContinue)
$mbad = @($mall | Select-String -Pattern "SCRIPT ERROR|Parse Error|Drawing is only allowed")
$mline = @($mall | Select-String -Pattern "^\[stage-probe\] stage ")
$mline = if ($mline.Count -gt 0) { $mline[-1].Line } else { "(no summary line)" }
"gate: manchuria probe " + $mline + " (exit code " + $mp.ExitCode + ", engine/script errors " + $mbad.Count + ")"
if ($mp.ExitCode -ne 0 -or $mbad.Count -gt 0 -or -not $mline.EndsWith("result PASS")) { $mbad | Select-Object -First 8 | ForEach-Object { "  " + $_.Line }; throw "gate: manchuria probe failed" }
Remove-Item -Recurse -Force $mrun -ErrorAction SilentlyContinue
# 여섯째: 예열 탐침 (메인 12-28): 같은 판을 두 번 시작해 둘째 판이 저장한 글 목록을 읽고, 숨은 예열 화면 배율 = 본 화면 배율
$wrun = Join-Path $env:TEMP ("hh_gate_w_" + [guid]::NewGuid().ToString("N"))
New-Item -ItemType Directory -Force $wrun | Out-Null
$wlog = Join-Path $Proj "build/gate/gate_warm_probe.log"
$warm = Join-Path $PSScriptRoot "warm_probe.gd"
$wp = Start-Process -FilePath $Godot -ArgumentList @("--headless", "--main-pack", "`"$pck`"", "--audio-driver", "Dummy", "--script", "`"$warm`"") `
  -WorkingDirectory $wrun -RedirectStandardOutput $wlog -RedirectStandardError "$wlog.err" -PassThru -WindowStyle Hidden
if ($null -eq $wp) { throw "gate: warm probe did not start" }
$null = $wp.Handle
if (-not $wp.WaitForExit($ProbeTimeoutSec * 1000)) { Stop-Process -Id $wp.Id -Force; throw "gate: warm probe timed out" }
$wall = @(Get-Content $wlog -ErrorAction SilentlyContinue) + @(Get-Content "$wlog.err" -ErrorAction SilentlyContinue)
$wline = @($wall | Select-String -Pattern "^\[warm-probe\] ")
$wline = if ($wline.Count -gt 0) { $wline[-1].Line } else { "(no summary line)" }
"gate: " + $wline + " (exit code " + $wp.ExitCode + ")"
if ($wp.ExitCode -ne 0 -or -not $wline.EndsWith("result PASS")) { throw "gate: warm probe failed" }
Remove-Item -Recurse -Force $wrun -ErrorAction SilentlyContinue
"gate: PASS"
