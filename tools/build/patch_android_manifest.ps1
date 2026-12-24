# android/build 틀(깃 제외)에 우리 선언을 넣는다. 내보내기 전에 매번 부른다 (이미 있으면 그대로).
#  - android.hardware.screen.portrait 선택사항: 세로 고정이 끼워 넣는 필수 기능 때문에 Play가 기기를 거르지 않게 (화면 방향은 그대로)
#  - 백업 규칙 (2026-12-24, 사용자 결정): 내보내기 설정의 user_data_backup/allow = true와 짝. 규칙이 없으면 구매 파일·로그까지 다 백업된다.
#    규칙 파일: tools/build/android_res/xml/ (안드로이드 11 이하 hh_backup_rules, 12 이상 hh_data_extraction_rules)
# src/release·src/debug 매니페스트는 Godot가 내보낼 때마다 새로 쓰므로 src/main에 넣는다 (합쳐진다).
param([string]$Proj = (Get-Location).Path)
$ErrorActionPreference = "Stop"
$mf = Join-Path $Proj "android/build/src/main/AndroidManifest.xml"
if (-not (Test-Path $mf)) { throw "android/build가 없습니다 (README의 gradle 템플릿 설치 참고): $mf" }
$text = [System.IO.File]::ReadAllText($mf)
$before = $text
if ($text.IndexOf("    <application") -lt 0) { throw "$mf 에 <application 이 없습니다" }
if ($text -notmatch 'android\.hardware\.screen\.portrait') {
    $decl = "    <uses-feature`r`n        android:name=`"android.hardware.screen.portrait`"`r`n        android:required=`"false`" />`r`n`r`n    <application"
    $idx = $text.IndexOf("    <application")
    $text = $text.Substring(0, $idx) + $decl + $text.Substring($idx + "    <application".Length)
}
if ($text -notmatch 'hh_data_extraction_rules') {
    $idx = $text.IndexOf("    <application") + "    <application".Length
    $attrs = "`r`n        android:fullBackupContent=`"@xml/hh_backup_rules`"`r`n        android:dataExtractionRules=`"@xml/hh_data_extraction_rules`""
    $text = $text.Substring(0, $idx) + $attrs + $text.Substring($idx)
}
if ($text -ne $before) { [System.IO.File]::WriteAllText($mf, $text, (New-Object System.Text.UTF8Encoding $false)) }
$dst = Join-Path $Proj "android/build/res/xml"
New-Item -ItemType Directory -Force $dst | Out-Null
Copy-Item -Force (Join-Path $PSScriptRoot "android_res/xml/*.xml") $dst
"안드로이드 틀: 세로 화면 선택사항 + 백업 규칙 넣음"
