# 시험 APK 만들기 (S20·사용자용): 내보내기 관문 → 캐시 지우고 디버그 내보내기 → 업로드 키 서명 → 캐시 지움.
# 쓰기: & tools/build/build_test_apk.ps1 -Version 20.3
# 관문(export_gate.ps1)이 실패하면 APK를 만들지 않는다 (메인 12-15, 20.2 boss_break Parse Error).
param([Parameter(Mandatory = $true)][string]$Version, [string]$Proj = (Get-Location).Path)
$ErrorActionPreference = "Continue"
$godot = "C:/Users/mush2/AppData/Local/Microsoft/WinGet/Packages/GodotEngine.GodotEngine_Microsoft.Winget.Source_8wekyb3d8bbwe/Godot_v4.7.2-stable_win64_console.exe"
Set-Location $Proj
$env:GRADLE_OPTS = "-Dorg.gradle.daemon=false"  # 데몬이 출력 파이프를 잡아 Godot 내보내기가 안 끝나던 것 (18.3)
if (-not $env:JAVA_HOME) { $env:JAVA_HOME = Join-Path $env:LOCALAPPDATA "Programs\Temurin\jdk-17.0.21+9" }
& $godot --headless --path . --import 2>&1 | Select-Object -Last 3
# 판 번호를 굽을 때마다 새로 (메인 12-28: 글 목록 저장의 열쇠 — 같으면 업데이트한 폰이 옛 목록을 쓴다). 끝나면 되돌린다.
. (Join-Path $Proj "tools/build/stamp_version.ps1")
$sha = (git rev-parse --short HEAD)
$stamp = Set-BuildVersion -Proj $Proj -Tag ".test-$sha"
try {
& (Join-Path $Proj "tools/build/export_gate.ps1") -Proj $Proj -Godot $godot   # 실패면 throw → 여기서 멈춘다
Set-Location $Proj
Remove-Item -Recurse -Force .godot/exported -ErrorAction SilentlyContinue
New-Item -ItemType Directory -Force build/android | Out-Null
& (Join-Path $Proj "tools/build/patch_android_manifest.ps1") -Proj $Proj   # 백업 규칙 (없으면 throw)
$raw = "build/android/haneol-heroes-$Version-test$Version-debug.apk"
$out = "build/android/haneol-heroes-$Version-test$Version.apk"
Remove-Item -Force $raw, $out -ErrorAction SilentlyContinue
& $godot --headless --path . --export-debug "Android" $raw 2>&1 | Select-Object -Last 5
if ($LASTEXITCODE -ne 0 -or -not (Test-Path $raw)) { throw "export failed (exit code $LASTEXITCODE)" }
$k = @{}
foreach ($line in Get-Content (Join-Path $env:USERPROFILE ".haneol-keys\upload-key.txt")) {
  $i = $line.IndexOf("="); if ($i -gt 0) { $k[$line.Substring(0, $i).Trim()] = $line.Substring($i + 1).Trim() }
}
$env:HH_KS_PASS = $k["password"]
try {
  $signer = Join-Path $env:LOCALAPPDATA "Android\Sdk\build-tools\36.1.0\apksigner.bat"
  & $signer sign --ks $k["path"] --ks-key-alias $k["alias"] --ks-pass env:HH_KS_PASS --key-pass env:HH_KS_PASS --out $out $raw
  & $signer verify --print-certs $out | Select-String "SHA-256"
  "size MB: " + [math]::Round((Get-Item $out).Length / 1MB, 1)
} finally { Remove-Item Env:HH_KS_PASS -ErrorAction SilentlyContinue }
Remove-Item -Force $raw -ErrorAction SilentlyContinue   # 서명 전 -debug.apk는 남기지 않음 (디스크, 메인 12-15). 오래된 APK는 릴리스 올린 뒤 최근 두 판만 남김
Remove-Item -Recurse -Force .godot/exported -ErrorAction SilentlyContinue
} finally { Restore-BuildVersion -Proj $Proj -Text $stamp }
# AAB: 시험판은 굽지 않음 (사용자 12-07, 계정 풀린 뒤 한 번만)
