# 굽는 동안만 project.godot의 application/config/version을 "<판 이름>.<versionCode><꼬리>"로 바꾼다 (메인 12-28).
# TextWarmCache(user://text_warm)의 열쇠가 이 값이라 굽을 때마다 달라야 하고, 시험판(.test-<sha>)과 출시판(꼬리 없음)이 같으면 안 된다.
# 쓰기: . tools/build/stamp_version.ps1 ; $t = Set-BuildVersion -Proj <폴더> -Tag "" ; try { ... } finally { Restore-BuildVersion -Proj <폴더> -Text $t }
function Set-BuildVersion([string]$Proj, [string]$Tag) {
  $presets = [IO.File]::ReadAllText((Join-Path $Proj "export_presets.cfg"))
  $code = [regex]::Match($presets, '(?m)^version/code=(\d+)').Groups[1].Value
  $name = [regex]::Match($presets, '(?m)^version/name="([^"]+)"').Groups[1].Value
  if (-not $code -or -not $name) { throw "stamp: version/code or version/name not found in export_presets.cfg" }
  $path = Join-Path $Proj "project.godot"
  $text = [IO.File]::ReadAllText($path)
  if ($text -notmatch '(?m)^config/version="[^"]*"') { throw "stamp: config/version missing in project.godot" }
  $value = "$name.$code$Tag"
  [IO.File]::WriteAllText($path, ($text -replace '(?m)^config/version="[^"]*"', "config/version=`"$value`""))
  Write-Host "stamp: config/version $value"
  return $text
}
function Restore-BuildVersion([string]$Proj, [string]$Text) {
  [IO.File]::WriteAllText((Join-Path $Proj "project.godot"), $Text)
}
