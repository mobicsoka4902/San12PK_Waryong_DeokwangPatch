# 삼국지12PK 와룡패치 설치 도우미
# 게임 파일은 들어 있지 않습니다. originals 폴더에 넣어 둔 원본 압축을 검사해 순서대로 깝니다.
param([ValidateSet('Install','Restore')][string]$Mode = 'Install', [string]$Game = '', [string]$Src = '',
      [string]$Cost = '', [string]$EditDir = '', [switch]$WhiteBoxFix, [switch]$Yes, [switch]$NoPause)
$ErrorActionPreference = 'Stop'
$ProgressPreference = 'SilentlyContinue'
$Here = $PSScriptRoot
if (-not $Src) { $Src = Join-Path $Here 'originals' }
$Work = Join-Path $Here ('_temp_' + $PID)
$LogFile = Join-Path $Here ('log_{0}_{1}.txt' -f $Mode, (Get-Date -Format 'yyyyMMdd_HHmmss'))

function Say($m, $c = 'Gray') { Write-Host $m -ForegroundColor $c; Add-Content -LiteralPath $LogFile -Value $m -Encoding UTF8 }
function Stop-Now($m) { throw [System.InvalidOperationException]$m }
function Ask($q) { if ($Yes) { return $true }; return ((Read-Host "$q (Y/N)") -match '^[Yy]') }
function Hash($p) { (Get-FileHash -LiteralPath $p -Algorithm SHA256).Hash }
function Norm($rel) { $rel -replace '\\', [string][IO.Path]::DirectorySeparatorChar }
function MakeParent($p) { [void][IO.Directory]::CreateDirectory([IO.Path]::GetDirectoryName($p)) }

function Find-Game {
    if ($Game) {
        $g = $Game.Trim().Trim('"')
        if (-not (Test-Path -LiteralPath (Join-Path $g 'San12WPK.exe'))) { Stop-Now "이 폴더에 San12WPK.exe 가 없습니다: $g" }
        return (Get-Item -LiteralPath $g).FullName.TrimEnd('\', '/')
    }
    $c = @()
    $d = $Here
    while ($d) { $c += $d; $d = [IO.Path]::GetDirectoryName($d) }
    try {
        $sp = (Get-ItemProperty 'HKCU:\Software\Valve\Steam' -ErrorAction Stop).SteamPath
        $c += [IO.Path]::Combine($sp, 'steamapps\common\San12WPK')
        $vdf = Join-Path $sp 'steamapps\libraryfolders.vdf'
        if (Test-Path -LiteralPath $vdf) {
            Select-String -LiteralPath $vdf -Pattern '"path"\s+"([^"]+)"' -Encoding UTF8 | ForEach-Object {
                $c += [IO.Path]::Combine($_.Matches[0].Groups[1].Value.Replace('\\', '\'), 'steamapps\common\San12WPK')
            }
        }
    } catch {}
    $seen = @()
    foreach ($x in $c) {
        try { $x = [IO.Path]::GetFullPath($x).TrimEnd('\', '/') } catch { continue }
        if ($seen -contains $x) { continue }
        $seen += $x
        if ([IO.File]::Exists([IO.Path]::Combine($x, 'San12WPK.exe'))) {
            Say "게임 폴더를 찾았습니다: $x"
            if (Ask '이 폴더가 맞습니까?') { return (Get-Item -LiteralPath $x).FullName.TrimEnd('\', '/') }
        }
    }
    if ($Yes) { Stop-Now '게임 폴더를 찾지 못했습니다.' }
    $g = (Read-Host '게임 폴더(San12WPK.exe 가 있는 폴더) 경로를 붙여 넣으세요').Trim().Trim('"')
    if (-not $g -or -not (Test-Path -LiteralPath (Join-Path $g 'San12WPK.exe'))) { Stop-Now '그 폴더에 San12WPK.exe 가 없습니다.' }
    return (Get-Item -LiteralPath $g).FullName.TrimEnd('\', '/')
}

# 다른 패치가 위에 깔려 있으면 덮어쓰지 않는다
function Assert-NoOtherPatch($g) {
    if (Get-Process -ErrorAction SilentlyContinue | Where-Object { $_.ProcessName -like 'San12PK*' -or $_.ProcessName -like 'San12WPK*' }) {
        Stop-Now '게임이 켜져 있습니다. 끄고 다시 실행하세요.'
    }
    $bad = @()
    if (Test-Path -LiteralPath (Join-Path $g 'resfiles_newmap.bin')) { $bad += 'resfiles_newmap.bin (덕왕패치(옛 이름 전장패치)나 맵패치)' }
    foreach ($n in 'San12PK CostModZ.exe', 'San12PK.exe') {
        $p = Join-Path $g $n
        $o = $List | Where-Object { $_.Path -eq $n } | Select-Object -First 1
        if ((Test-Path -LiteralPath $p) -and ((Hash $p) -notin $o.SHA256, $WbSha)) { $bad += "$n (원본이 아님)" }
    }
    if ($bad) {
        Stop-Now ("와룡패치 위에 다른 패치가 깔려 있습니다: " + ($bad -join ', ') +
            "`n그 패치들의 «되돌리기»를 먼저 실행한 뒤 다시 하세요. 아무것도 바꾸지 않았습니다.")
    }
}

function Expand-One($file, $dest) {
    [void][IO.Directory]::CreateDirectory($dest)
    $z7 = $null
    foreach ($p in "$env:ProgramFiles\7-Zip\7z.exe", "${env:ProgramFiles(x86)}\7-Zip\7z.exe") { if (Test-Path -LiteralPath $p) { $z7 = $p; break } }
    $bz = "$env:ProgramFiles\Bandizip\bz.exe"
    $ErrorActionPreference = 'Continue'
    if ($file.Extension -eq '.zip') {
        try {
            Add-Type -AssemblyName System.IO.Compression.FileSystem
            [IO.Compression.ZipFile]::ExtractToDirectory($file.FullName, $dest, [Text.Encoding]::GetEncoding(949))
            return $true
        } catch { Remove-Item -LiteralPath $dest -Recurse -Force -ErrorAction SilentlyContinue; [void][IO.Directory]::CreateDirectory($dest) }
    }
    if ($z7) { & $z7 x -y "-o$dest" $file.FullName 2>&1 | Out-Null; if ($LASTEXITCODE -eq 0) { return $true } }
    if (Test-Path -LiteralPath $bz) { & $bz x -y "-o:$dest" $file.FullName 2>&1 | Out-Null; if ($LASTEXITCODE -eq 0) { return $true } }
    if (Get-Command tar -ErrorAction SilentlyContinue) { & tar -xf $file.FullName -C $dest 2>&1 | Out-Null; if ($LASTEXITCODE -eq 0) { return $true } }
    return $false
}

# 무장 정보 창 흰 사각형 고침: CostModZ 의 특기 그림 그리기를 건너뛴다 (je -> nop+jmp, 2바이트)
$WbOff = 0x1B6B70E
$WbOld = [byte[]](0x0F, 0x84, 0x57, 0x01, 0x00, 0x00)
$WbNew = [byte[]](0x90, 0xE9)
$WbSha = 'C3B4E2002E408DF09D32B4524ECB775DF3EE3C7C0CAE8458F14AE86B78DB5AF9'
function Set-WhiteBoxFix($exe) {
    $fs = [IO.File]::Open($exe, 'Open', 'ReadWrite')
    try {
        [void]$fs.Seek($WbOff, 'Begin'); $c = New-Object byte[] 6; [void]$fs.Read($c, 0, 6)
        if ((@($c) -join ',') -ne (@($WbOld) -join ',')) { throw '흰 사각형을 고칠 자리가 예상과 다릅니다.' }
        [void]$fs.Seek($WbOff, 'Begin'); $fs.Write($WbNew, 0, 2)
    } finally { $fs.Dispose() }
}

# 폴더 대신 압축 파일 하나를 바로 줄 수도 있다
function Files-Under($p) {
    if (Test-Path -LiteralPath $p -PathType Leaf) { return Get-Item -LiteralPath $p -Force }
    Get-ChildItem -LiteralPath $p -Recurse -File -Force
}

$HashCache = @{}
function CachedHash($p) { if (-not $HashCache.ContainsKey($p)) { $HashCache[$p] = Hash $p }; return $HashCache[$p] }

# 이름·크기·해시로 원본을 찾는다. 압축이나 폴더 이름은 상관없다.
function Find-Sources($roots) {
    $all = @{}
    foreach ($r in $roots) {
        if (-not (Test-Path -LiteralPath $r)) { continue }
        Files-Under $r | ForEach-Object {
            $k = $_.Name.ToLowerInvariant()
            if (-not $all.ContainsKey($k)) { $all[$k] = New-Object System.Collections.ArrayList }
            [void]$all[$k].Add($_)
        }
    }
    $res = @{ Found = @{}; Missing = New-Object System.Collections.ArrayList; Warn = New-Object System.Collections.ArrayList }
    # 한글패치: San12PK.exe 가 있는 폴더를 기준으로 잡는다
    $exe = $List | Where-Object { $_.Layer -eq 'korean' -and $_.Path -eq 'San12PK.exe' }
    $korRoots = @(@($all['san12pk.exe']) | Where-Object { $_ -and $_.Length -eq [long]$exe.Size -and (CachedHash $_.FullName) -eq $exe.SHA256 } | ForEach-Object { $_.DirectoryName })
    foreach ($e in $List) {
        $key = $e.Layer + '|' + $e.Path
        $leaf = ($e.Path -split '\\')[-1].ToLowerInvariant()
        $hit = $null
        if ($e.Layer -eq 'korean') {
            foreach ($r in $korRoots) {
                $p = Join-Path $r (Norm $e.Path)
                if (-not (Test-Path -LiteralPath $p)) { continue }
                $same = ((Get-Item -LiteralPath $p).Length -eq [long]$e.Size) -and ((-not $e.SHA256) -or ((CachedHash $p) -eq $e.SHA256))
                if ($same) { $hit = $p; break }
                if ($e.Level -eq 'warn') { $hit = $p; [void]$res.Warn.Add($e.Path); break }
            }
        } else {
            foreach ($f in @($all[$leaf])) {
                if ($f -and $f.Length -eq [long]$e.Size -and (CachedHash $f.FullName) -eq $e.SHA256) { $hit = $f.FullName; break }
            }
        }
        if ($hit) { $res.Found[$key] = $hit } else { [void]$res.Missing.Add($e) }
    }
    return $res
}

function Undo-Backup($g, $b) {
    $cf = Join-Path $b 'created_files.txt'
    if (Test-Path -LiteralPath $cf) {
        foreach ($rel in (Get-Content -LiteralPath $cf -Encoding UTF8)) {
            if (-not $rel) { continue }
            $p = Join-Path $g (Norm $rel)
            if (Test-Path -LiteralPath $p) { Remove-Item -LiteralPath $p -Force }
        }
    }
    $root = Join-Path $b 'files'
    if (Test-Path -LiteralPath $root) {
        Get-ChildItem -LiteralPath $root -Recurse -File -Force | ForEach-Object {
            $dst = Join-Path $g $_.FullName.Substring($root.Length + 1)
            MakeParent $dst
            if (Test-Path -LiteralPath $dst) { Remove-Item -LiteralPath $dst -Force }
            Move-Item -LiteralPath $_.FullName -Destination $dst
        }
    }
    $ep = Join-Path $b 'editdata_path.txt'
    if (Test-Path -LiteralPath $ep) {
        $t = Get-Content -LiteralPath $ep -Encoding UTF8 | Select-Object -First 1
        $o = Join-Path $b 'editdata_MakeData.s12'
        if (Test-Path -LiteralPath $o) { Copy-Item -LiteralPath $o -Destination $t -Force }
        elseif (Test-Path -LiteralPath $t) { Remove-Item -LiteralPath $t -Force }
    }
    foreach ($d in 'rules\CLS\Scenario0', 'rules\CLS', 'rules') {
        $p = Join-Path $g (Norm $d)
        if ((Test-Path -LiteralPath $p) -and -not (Get-ChildItem -LiteralPath $p -Force)) { Remove-Item -LiteralPath $p -Force }
    }
    Rename-Item -LiteralPath $b -NewName ((Split-Path $b -Leaf) + '_restored')
}

function Install-All {
    $g = Find-Game
    Say "게임 폴더: $g" Cyan
    Assert-NoOtherPatch $g
    if (-not (Test-Path -LiteralPath $Src)) { Stop-Now "원본을 넣는 폴더가 없습니다: $Src" }

    Say "`n[1/4] 원본을 찾고 검사합니다. 몇 분 걸릴 수 있습니다." Cyan
    $roots = @($Src)
    $r = Find-Sources $roots
    if ($r.Missing.Count) {
        $i = 0
        foreach ($a in (Files-Under $Src | Where-Object { $_.Extension -in '.zip', '.7z', '.rar' })) {
            $i++; Say "  압축 푸는 중: $($a.Name)"
            if (-not (Expand-One $a (Join-Path $Work "$i"))) { Say "  풀지 못했습니다: $($a.Name) (직접 풀어서 originals 폴더에 넣어 주세요)" Yellow }
        }
        $r = Find-Sources ($roots + $Work)
    }
    $names = @{ korean = '한글패치 (S12PK1007_150430_3RD)'; costmodz = 'CostModZ [160921]'; scenario = '특기모드전용 시나리오 Ver7.91' }
    $miss = @()
    foreach ($l in 'korean', 'costmodz', 'scenario') {
        $m = @($r.Missing | Where-Object { $_.Layer -eq $l })
        $n = @($List | Where-Object { $_.Layer -eq $l }).Count
        if ($m.Count) {
            $miss += $names[$l]
            Say ("  X {0}: {1}개 중 {2}개가 없거나 다른 판입니다." -f $names[$l], $n, $m.Count) Red
            $m | Select-Object -First 5 | ForEach-Object { Say ("      " + $_.Path) Red }
        } else { Say ("  O {0}: {1}개 확인" -f $names[$l], $n) Green }
    }
    $costOk = @(1..5 | Where-Object { $r.Found.ContainsKey("cost$_|rules\Scenario0.dc") })
    if (-not $costOk) { $miss += '전용특기 Ver 7.91'; Say '  X 전용특기 Ver 7.91: 없거나 다른 판입니다.' Red }
    else { Say ("  O 전용특기 Ver 7.91: 코스트 {0}종 확인" -f $costOk.Count) Green }
    if ($miss) { Stop-Now ("원본이 모자랍니다: " + ($miss -join ', ') + "`noriginals 폴더에 넣고 다시 실행하세요. 아무것도 바꾸지 않았습니다.") }
    if ($r.Warn.Count) {
        Say "`n  제작자가 확인한 것과 다른 한글패치 파일이 있습니다:" Yellow
        $r.Warn | ForEach-Object { Say "      $_" Yellow }
        Say '  다른 판이거나 고친 파일일 수 있습니다. 그대로 깔면 덕왕패치(옛 이름 전장패치)나 무장패치가 멈출 수 있습니다.' Yellow
        if ($Yes -or -not (Ask '  그래도 계속할까요?')) { Stop-Now '멈췄습니다. 아무것도 바꾸지 않았습니다.' }
    }

    Say "`n[2/4] 코스트 제한을 고르세요." Cyan
    $labels = @{ 1 = '최상급 [25,50]'; 2 = '상급자 [30,50]'; 3 = '중급자 [35,70]'; 4 = '초심자 [40,80]'; 5 = '무제한' }
    $costOk | ForEach-Object { Say ("  {0}. {1}" -f $_, $labels[[int]$_]) }
    $lv = $Cost
    while ("$lv" -notin ($costOk | ForEach-Object { "$_" })) {
        if ($Yes) { Stop-Now '코스트 번호가 없거나 틀렸습니다.' }
        $lv = (Read-Host '번호').Trim()
    }
    $edTarget = $null
    if (-not $EditDir -and -not $Yes) { $EditDir = Join-Path ([Environment]::GetFolderPath('MyDocuments')) 'TecmoKoei\San12\EDITPK' }
    if ($EditDir -and (Test-Path -LiteralPath $EditDir) -and $r.Found.ContainsKey('editdata|MakeData.s12')) {
        Say "`n7.91에 함께 들어 있는 신무장 파일(MakeData.s12)도 넣을 수 있습니다."
        Say '지금 만들어 둔 신무장이 있으면 그 파일로 바뀝니다(백업은 남김). 잘 모르겠으면 N 을 누르세요.' Yellow
        if (Ask '넣을까요?') { $edTarget = Join-Path $EditDir 'MakeData.s12' }
    }

    $wb = $WhiteBoxFix
    if (-not $Yes) {
        Say "`n무장 정보 창에 흰 사각형이 뜨는 문제를 고칠 수 있습니다(실행 파일 2바이트, 와룡 특기 그림을 그리지 않게 함)."
        $wb = Ask '고칠까요?'
    }

    # 뒤에 오는 것이 앞의 것을 덮는다
    $plan = New-Object System.Collections.Specialized.OrderedDictionary
    foreach ($l in 'korean', 'costmodz', "cost$lv", 'scenario') {
        foreach ($e in ($List | Where-Object { $_.Layer -eq $l })) { $plan[$e.Path] = $r.Found[$l + '|' + $e.Path] }
    }
    $need = 0L; foreach ($s in $plan.Values) { $need += (Get-Item -LiteralPath $s).Length }
    try { $free = (New-Object IO.DriveInfo ([IO.Path]::GetPathRoot($g))).AvailableFreeSpace } catch { $free = [long]::MaxValue }
    if ($free -lt $need + 200MB) { Stop-Now ("디스크 공간이 모자랍니다. {0:N1}GB 가 필요합니다." -f (($need + 200MB) / 1GB)) }
    if (-not (Ask ("`n파일 {0}개({1:N1}GB)를 깝니다. 바뀌는 파일은 모두 백업합니다. 시작할까요?" -f $plan.Count, ($need / 1GB)))) { Stop-Now '멈췄습니다. 아무것도 바꾸지 않았습니다.' }

    Say "`n[3/4] 까는 중입니다. 창을 닫지 마세요." Cyan
    $b = Join-Path $g ('_waryong_backup_' + (Get-Date -Format 'yyyyMMdd_HHmmss'))
    [void][IO.Directory]::CreateDirectory((Join-Path $b 'files'))
    try {
        foreach ($rel in $plan.Keys) {
            $dst = Join-Path $g (Norm $rel)
            if (Test-Path -LiteralPath $dst) {
                $bk = Join-Path (Join-Path $b 'files') (Norm $rel)
                MakeParent $bk
                Move-Item -LiteralPath $dst -Destination $bk
            } else { Add-Content -LiteralPath (Join-Path $b 'created_files.txt') -Value $rel -Encoding UTF8 }
            MakeParent $dst
            Copy-Item -LiteralPath $plan[$rel] -Destination $dst
            (Get-Item -LiteralPath $dst).IsReadOnly = $false
        }
        if ($edTarget) {
            if (Test-Path -LiteralPath $edTarget) { Copy-Item -LiteralPath $edTarget -Destination (Join-Path $b 'editdata_MakeData.s12') }
            Set-Content -LiteralPath (Join-Path $b 'editdata_path.txt') -Value $edTarget -Encoding UTF8
            Copy-Item -LiteralPath $r.Found['editdata|MakeData.s12'] -Destination $edTarget -Force
        }
        Say '[4/4] 깔린 파일을 원본과 대조합니다.' Cyan
        foreach ($rel in $plan.Keys) {
            if ((Hash (Join-Path $g (Norm $rel))) -ne (CachedHash $plan[$rel])) { throw "깔린 파일이 원본과 다릅니다: $rel" }
        }
        if ($wb) {
            $x = Join-Path $g 'San12PK CostModZ.exe'
            Set-WhiteBoxFix $x
            if ((Hash $x) -ne $WbSha) { throw '흰 사각형 고침 결과가 예상과 다릅니다.' }
        }
        Set-Content -LiteralPath (Join-Path $b 'done.txt') -Value (Get-Date -Format s) -Encoding UTF8
    } catch {
        $msg = $_.Exception.Message
        Say "`n도중에 오류가 나서 원래대로 되돌립니다: $msg" Yellow
        Undo-Backup $g $b
        Stop-Now "설치하지 못했습니다. 게임 파일은 설치 전으로 되돌렸습니다.`n원인: $msg"
    }
    Say "`n설치가 끝났습니다. 파일 $($plan.Count)개가 모두 원본과 같은 것을 확인했습니다." Green
    if ($wb) { Say '그다음 흰 사각형 고침을 실행 파일에 넣었습니다.' Green }
    Say "게임 폴더의 «San12PK CostModZ.exe» 로 실행하세요. 스팀의 플레이 단추로 켜면 와룡패치가 적용되지 않습니다."
    Say "백업: $b (되돌리기에 필요하니 지우지 마세요)"
}

function Restore-All {
    $g = Find-Game
    Assert-NoOtherPatch $g
    $b = Get-ChildItem -LiteralPath $g -Directory | Where-Object { $_.Name -match '^_waryong_backup_\d{8}_\d{6}$' } | Sort-Object Name -Descending | Select-Object -First 1
    if (-not $b) { Stop-Now '이 도우미가 만든 백업(_waryong_backup_*)이 없습니다.' }
    Say "되돌릴 백업: $($b.FullName)" Cyan
    if (-not (Ask '와룡패치를 깔기 전으로 되돌릴까요?')) { Stop-Now '멈췄습니다. 아무것도 바꾸지 않았습니다.' }
    Undo-Backup $g $b.FullName
    Say "`n되돌렸습니다." Green
}

$code = 0
try {
    try { [Text.Encoding]::RegisterProvider([Text.CodePagesEncodingProvider]::Instance) } catch {}
    $List = @(Import-Csv -LiteralPath (Join-Path $Here 'files.csv') -Encoding UTF8)
    Say "=== 삼국지12PK 와룡패치 설치 도우미 ($Mode) ===" Cyan
    if ($Mode -eq 'Install') { Install-All } else { Restore-All }
} catch {
    $code = 1
    Say "`n[멈춤] $($_.Exception.Message)" Red
} finally {
    if (Test-Path -LiteralPath $Work) { Remove-Item -LiteralPath $Work -Recurse -Force -ErrorAction SilentlyContinue }
}
if (-not $NoPause) { [void](Read-Host "`n엔터를 누르면 닫힙니다") }
exit $code
