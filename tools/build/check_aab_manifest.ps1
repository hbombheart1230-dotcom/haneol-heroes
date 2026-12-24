# AAB 매니페스트 점검: Play 사전 점검에서 걸린 것을 올리기 전에 잡는다.
#  - 권한은 허용 목록만: VIBRATE + Play 결제(BILLING, 결제 라이브러리가 붙이는 INTERNET·ACCESS_NETWORK_STATE,
#    androidx가 붙이는 <패키지>.DYNAMIC_RECEIVER_NOT_EXPORTED_PERMISSION). VIBRATE·BILLING이 없거나 다른 권한이 붙으면 실패 (2026-12-07 전체판 구매)
#  - android.hardware.screen.portrait 는 선택사항 (세로 고정이 넣는 필수 기능 선언 때문에 기기가 걸러지지 않게)
#  - 대상 SDK 36 이상 (Play 2026-08-31부터), 64비트 라이브러리 있음, 16KB 메모리 쪽 (Play 2027-02-01부터: arm64 ELF 정렬 0x4000 + 묶음 설정 16K) (2026-12-24)
#  - 백업 켬 + 규칙 둘 다 (규칙이 빠지면 구매 파일·로그까지 백업된다, patch_android_manifest.ps1)
#  - 필수 하드웨어 기능 목록을 찍는다 (GLES 3.0 은 엔진에 필요해서 필수로 둔다)
# AAB 의 매니페스트는 proto 형식이라 aapt2 가 읽을 수 있게 임시 zip 으로 옮겨 dump badging 한다.
#   powershell -ExecutionPolicy Bypass -File tools/build/check_aab_manifest.ps1 [-Aab build/android/haneol-heroes.aab]
param([string]$Aab = "build/android/haneol-heroes.aab")
$ErrorActionPreference = "Stop"
$minTargetSdk = 36

# ELF(64비트) LOAD 구역의 가장 작은 정렬. 머리 부분만 읽는다 (라이브러리가 수십 MB라).
function Get-ElfLoadAlign([System.IO.Compression.ZipArchiveEntry]$Entry) {
    $buf = New-Object byte[] 8192; $got = 0; $in = $Entry.Open()
    try { while ($got -lt $buf.Length) { $n = $in.Read($buf, $got, $buf.Length - $got); if ($n -le 0) { break }; $got += $n } }
    finally { $in.Dispose() }
    if ($buf[0] -ne 0x7F -or $buf[4] -ne 2) { return 0 }
    $off = [BitConverter]::ToInt64($buf, 32); $size = [BitConverter]::ToUInt16($buf, 54); $count = [BitConverter]::ToUInt16($buf, 56)
    $min = [long]::MaxValue
    for ($i = 0; $i -lt $count; $i++) {
        $at = $off + $i * $size
        if ($at + 56 -gt $got) { return 0 }
        if ([BitConverter]::ToUInt32($buf, $at) -eq 1) { $min = [Math]::Min($min, [BitConverter]::ToInt64($buf, $at + 48)) }
    }
    if ($min -eq [long]::MaxValue) { return 0 }
    return $min
}
$sdk = if ($env:ANDROID_HOME) { $env:ANDROID_HOME } else { Join-Path $env:LOCALAPPDATA "Android\Sdk" }
$aapt2 = (Get-ChildItem (Join-Path $sdk "build-tools\*\aapt2.exe") | Sort-Object FullName | Select-Object -Last 1).FullName
if (-not $aapt2) { throw "aapt2 를 찾지 못했습니다 ($sdk\build-tools)" }
Add-Type -AssemblyName System.IO.Compression
Add-Type -AssemblyName System.IO.Compression.FileSystem
$probe = Join-Path ([System.IO.Path]::GetTempPath()) ("aab_manifest_{0}.zip" -f [guid]::NewGuid().ToString("N"))
$src = [System.IO.Compression.ZipFile]::OpenRead((Resolve-Path $Aab).Path)
$dst = [System.IO.Compression.ZipFile]::Open($probe, [System.IO.Compression.ZipArchiveMode]::Create)
$fail = @(); $arm64 = 0; $page16 = $false
try {
    foreach ($e in $src.Entries) {
        if ($e.FullName -like "base/lib/arm64-v8a/*.so") {
            $arm64++
            $align = Get-ElfLoadAlign $e
            "{0}: LOAD 정렬 0x{1:X}" -f $e.Name, $align
            if ($align -lt 0x4000) { $fail += "$($e.Name) 가 16KB 쪽에 안 맞습니다" }
        } elseif ($e.FullName -eq "BundleConfig.pb") {
            $in = $e.Open(); $mem = New-Object System.IO.MemoryStream
            try { $in.CopyTo($mem) } finally { $in.Dispose() }
            # UncompressNativeLibraries {enabled=1, alignment=PAGE_ALIGNMENT_16K(2)}
            $page16 = [BitConverter]::ToString($mem.ToArray()).Contains("12-04-08-01-10-02")
        }
        $name = $null
        if ($e.FullName -eq "base/manifest/AndroidManifest.xml") { $name = "AndroidManifest.xml" }
        elseif ($e.FullName -eq "base/resources.pb" -or $e.FullName.StartsWith("base/res/")) { $name = $e.FullName.Substring(5) }
        if ($name) {
            $out = $dst.CreateEntry($name).Open(); $in = $e.Open()
            try { $in.CopyTo($out) } finally { $in.Dispose(); $out.Dispose() }
        }
    }
} finally { $dst.Dispose(); $src.Dispose() }
try {
    $badging = & $aapt2 dump badging $probe 2>&1 | ForEach-Object { "$_" }
    $tree = (& $aapt2 dump xmltree --file AndroidManifest.xml $probe 2>&1 | ForEach-Object { "$_" }) -join "`n"
}
finally { Remove-Item $probe -ErrorAction SilentlyContinue }
if ($tree -notmatch "android:allowBackup\([^)]*\)=true") { $fail += "백업이 꺼져 있습니다 (user_data_backup/allow)" }
foreach ($rule in @("fullBackupContent", "dataExtractionRules")) {
    if ($tree -notmatch "android:$rule\(") { $fail += "백업 규칙 $rule 이 없습니다 (구매 파일까지 백업됨)" }
}
if ($arm64 -eq 0) { $fail += "arm64-v8a 라이브러리가 없습니다 (64비트 필수)" }
if (-not $page16) { $fail += "묶음 설정이 16KB 쪽 정렬이 아닙니다 (BundleConfig PAGE_ALIGNMENT_16K)" }
$perms = @($badging | Select-String "^uses-permission: name='([^']+)'" | ForEach-Object { $_.Matches[0].Groups[1].Value })
"권한: " + ($perms -join ", ")
$pkg = if ((($badging | Select-String "^package: name='([^']+)'") | Select-Object -First 1)) { (($badging | Select-String "^package: name='([^']+)'") | Select-Object -First 1).Matches[0].Groups[1].Value } else { "" }
$allowed = @("android.permission.VIBRATE", "com.android.vending.BILLING", "android.permission.INTERNET",
    "android.permission.ACCESS_NETWORK_STATE", "$pkg.DYNAMIC_RECEIVER_NOT_EXPORTED_PERMISSION")
$extra = @($perms | Where-Object { $allowed -notcontains $_ })
if ($extra.Count -gt 0) { $fail += "허용 밖 권한: " + ($extra -join ", ") }
foreach ($need in @("android.permission.VIBRATE", "com.android.vending.BILLING")) {
    if ($perms -notcontains $need) { $fail += "$need 권한이 없습니다" }
}
$required = @($badging | Select-String "^\s*uses-feature: name='([^']+)'" | ForEach-Object { $_.Matches[0].Groups[1].Value })
$optional = @($badging | Select-String "^\s*uses-feature-not-required: name='([^']+)'" | ForEach-Object { $_.Matches[0].Groups[1].Value })
$gl = @($badging | Select-String "^\s*uses-gl-es: '([^']+)'" | ForEach-Object { $_.Matches[0].Groups[1].Value })
"필수 기능: " + (($required + ($gl | ForEach-Object { "GLES $_" })) -join ", ")
"선택 기능: " + ($optional -join ", ")
if ($required -contains "android.hardware.screen.portrait" -or $optional -notcontains "android.hardware.screen.portrait") {
    $fail += "android.hardware.screen.portrait 가 선택사항이 아닙니다"
}
$target = $badging | Select-String "^targetSdkVersion:'(\d+)'" | Select-Object -First 1
$targetSdk = if ($target) { [int]$target.Matches[0].Groups[1].Value } else { 0 }
"대상 SDK: $targetSdk"
if ($targetSdk -lt $minTargetSdk) { $fail += "대상 SDK $targetSdk (Play는 $minTargetSdk 이상)" }
($badging | Select-String "^package:").Line
if ($fail.Count -gt 0) { throw ("매니페스트 점검 실패: " + ($fail -join "; ")) }
"매니페스트 점검 통과"
