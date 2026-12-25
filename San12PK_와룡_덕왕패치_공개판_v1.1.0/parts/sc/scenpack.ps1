# 삼국지12 PK 와룡패치 시나리오 모음 — 시나리오를 골라서 넣기 / 빼기
#   ScenarioPack.bat : 목록을 보여 주고 번호를 고르면 그 시나리오를 넣거나 뺍니다.
#   시나리오마다 게임의 PK\Scenario\Scenario번호.dat 한 파일만 새로 넣고, 뺄 때는 그 파일만 지웁니다.
#   시나리오 목록·필요한 패치는 scenarios.csv 에 적혀 있습니다.
#   직접 지정: scenpack.ps1 -Mode on|off -Id 시나리오번호 [-Game 게임폴더]
param([ValidateSet('menu','on','off','list','status')][string]$Mode = 'menu', [int]$Id = -1, [string]$Game = '')
$ErrorActionPreference = 'Stop'
$here = $PSScriptRoot; if (-not $here) { $here = Split-Path -Parent $MyInvocation.MyCommand.Path }
trap { Write-Host ''; Write-Host ('오류: ' + $_) -ForegroundColor Red; Write-Host '아무것도 더 바꾸지 않고 멈췄습니다.' -ForegroundColor Red; exit 1 }

# 필요한 패치가 들어 있는지 보는 기준
$MJ_KAO = '09F44042E5A058D3F02CCE00CC0AC911F3A4C1041178648989F3424C0371C60C'   # 무장패치의 Data\KAODATA.S12
$MJ_SC1 = @('A987CCE632EC788E74B0003F07038ADB2A513334AEFA5EAF51FD5A1806B27EF7', 'B562B04D31CCEE0C750BEB367B14284E5427CFA225CE2DDA50218A4AA1E9C1C1')   # 무장패치 v1.0.1 / v1.0.0 의 Scenario1.dat
$NEWMAP = 'resfiles_newmap.bin'   # 덕왕패치 v1.0.0(옛 이름 전장패치)이 게임 폴더에 만드는 파일
# 게임·와룡패치·다른 묶음이 쓰는 번호. 이 모음의 시나리오는 이 번호를 쓰지 않는다.
$RESERVED = @(0..25) + @(90, 91, 92)

function ShaF([string]$p) { return (Get-FileHash -LiteralPath $p -Algorithm SHA256).Hash.ToUpper() }
function IsGame([string]$d) { if (-not $d) { return $false }; try { return ((Test-Path -LiteralPath ([IO.Path]::Combine($d, 'PK', 'Scenario'))) -and (Test-Path -LiteralPath ([IO.Path]::Combine($d, 'resfiles_01.bin')))) } catch { return $false } }

# 그 밖의 필요한 것(needs.csv): Name, Label(화면에 보일 이름), File(게임 폴더 기준 경로), SHA256(받아들이는 해시들, ; 로 구분), Hint(없을 때 안내)
# 그 파일이 게임에 있고 해시가 그중 하나면 들어 있는 것으로 본다. needs.csv 가 없으면 mujang, battlefield 만 쓴다.
$EXTRA = @{}
$ncsv = Join-Path $here 'needs.csv'
if (Test-Path -LiteralPath $ncsv) {
  foreach ($r in @(Import-Csv -LiteralPath $ncsv -Encoding UTF8)) {
    if (-not $r.Name -or -not $r.File -or -not $r.SHA256) { throw 'needs.csv 에 Name, File, SHA256 이 빈 줄이 있습니다.' }
    if (@('mujang', 'battlefield') -contains $r.Name -or $EXTRA.ContainsKey($r.Name)) { throw "needs.csv 의 이름이 겹칩니다: $($r.Name)" }
    if ($r.File -match '\.\.' -or [IO.Path]::IsPathRooted($r.File)) { throw "needs.csv 의 File 은 게임 폴더 안의 경로여야 합니다: $($r.File)" }
    $EXTRA[$r.Name] = $r
  }
}

# ---- 시나리오 목록 ----
$csv = Join-Path $here 'scenarios.csv'
if (-not (Test-Path -LiteralPath $csv)) { throw "scenarios.csv 가 없습니다. 압축을 다시 풀어 주세요." }
$list = @(Import-Csv -LiteralPath $csv -Encoding UTF8)
if ($list.Count -eq 0) { throw 'scenarios.csv 에 시나리오가 없습니다.' }
$seen = @{}
foreach ($s in $list) {
  $n = 0; if (-not [int]::TryParse($s.Number, [ref]$n)) { throw "scenarios.csv 의 번호가 숫자가 아닙니다: $($s.Number)" }
  if ($n -lt 0 -or $n -gt 99) { throw "시나리오 번호는 0~99 여야 합니다: $n" }
  if ($RESERVED -contains $n) { throw "시나리오 번호 $n 은 게임이나 다른 묶음이 쓰는 번호입니다." }
  if ($seen.ContainsKey($n)) { throw "scenarios.csv 에 번호 $n 이 두 번 있습니다." }
  $seen[$n] = $true
  foreach ($nd in @($s.Needs -split ';' | Where-Object { $_ })) { if ((@('mujang', 'battlefield') -notcontains $nd) -and -not $EXTRA.ContainsKey($nd)) { throw "scenarios.csv 에 모르는 패치 이름이 있습니다: $nd" } }
}

# ---- 게임 폴더 ----
$Game = $Game.Trim().Trim('"')
if ($Game -and -not (IsGame $Game)) { throw "지정한 폴더가 게임 폴더가 아닙니다(PK\Scenario 와 resfiles_01.bin 이 있어야 함): $Game" }
$gdir = $Game
if (-not $gdir) {
  $cand = New-Object System.Collections.Generic.List[string]
  $p = Split-Path -Parent $here
  while ($p) { $cand.Add($p); $q = Split-Path -Parent $p; if (-not $q -or $q -eq $p) { break }; $p = $q }
  $sp = $null; try { $sp = (Get-ItemProperty -Path 'HKCU:\Software\Valve\Steam' -ErrorAction Stop).SteamPath } catch {}
  if ($sp) {
    $cand.Add([IO.Path]::Combine($sp, 'steamapps', 'common', 'San12WPK'))
    $vdf = [IO.Path]::Combine($sp, 'steamapps', 'libraryfolders.vdf')
    if (Test-Path -LiteralPath $vdf) { foreach ($m in [regex]::Matches((Get-Content -LiteralPath $vdf -Raw), '"path"\s+"([^"]+)"')) { $cand.Add([IO.Path]::Combine($m.Groups[1].Value.Replace('\\', '\'), 'steamapps', 'common', 'San12WPK')) } }
  }
  foreach ($dr in 'C', 'D', 'E', 'F', 'G') { $cand.Add("${dr}:\Program Files (x86)\Steam\steamapps\common\San12WPK"); $cand.Add("${dr}:\SteamLibrary\steamapps\common\San12WPK") }
  foreach ($d in $cand) { if (IsGame $d) { $gdir = $d; break } }
  while (-not $gdir) {
    $c = ([string](Read-Host '게임 폴더(resfiles_01.bin 과 PK 폴더가 있는 곳)의 경로를 입력해 주세요')).Trim().Trim('"')
    if (IsGame $c) { $gdir = $c } else { Write-Host '그 폴더는 게임 폴더가 아닙니다.' -ForegroundColor Yellow }
  }
}
Write-Host "게임 폴더: $gdir"

function Dst($s) { return [IO.Path]::Combine($gdir, 'PK', 'Scenario', ('Scenario' + [int]$s.Number + '.dat')) }
function Src($s) { return [IO.Path]::Combine($here, 'scenarios', $s.Folder, ('Scenario' + [int]$s.Number + '.dat')) }
# 상태: none(없음) / on(이 판이 들어 있음) / old(예전 판이 들어 있음) / foreign(남의 파일)
function StateOf($s) {
  $d = Dst $s; if (-not (Test-Path -LiteralPath $d)) { return 'none' }
  $h = ShaF $d
  if ($h -eq $s.SHA256.ToUpper()) { return 'on' }
  if (@($s.OldSHA256.ToUpper() -split ';' | Where-Object { $_ }) -contains $h) { return 'old' }
  return 'foreign'
}
function HasMujang {
  $kao = [IO.Path]::Combine($gdir, 'Data', 'KAODATA.S12'); $sc1 = [IO.Path]::Combine($gdir, 'PK', 'Scenario', 'Scenario1.dat')
  if ((Test-Path -LiteralPath $kao) -and ((ShaF $kao) -eq $MJ_KAO)) { return $true }
  if ((Test-Path -LiteralPath $sc1) -and ($MJ_SC1 -contains (ShaF $sc1))) { return $true }
  return $false
}
function HasBattlefield { return (Test-Path -LiteralPath ([IO.Path]::Combine($gdir, $NEWMAP))) }
function HasExtra([string]$nd) {
  $r = $EXTRA[$nd]; $f = [IO.Path]::Combine($gdir, $r.File.Replace('\', [string][IO.Path]::DirectorySeparatorChar))
  if (-not (Test-Path -LiteralPath $f)) { return $false }
  return (@($r.SHA256.ToUpper() -split ';' | Where-Object { $_ }) -contains (ShaF $f))
}
function ExtraLabel([string]$nd) { $r = $EXTRA[$nd]; if ($r.Label) { return $r.Label }; return $nd }
function NeedText($s) { $t = @(); foreach ($nd in @($s.Needs -split ';' | Where-Object { $_ })) { if ($nd -eq 'mujang') { $t += '무장패치' } elseif ($nd -eq 'battlefield') { $t += '덕왕패치 v1.0.0(옛 이름 전장패치)' } else { $t += (ExtraLabel $nd) } }; if ($t.Count -eq 0) { return '없음' }; return ($t -join ' + ') }
function CheckGameOff { if (Get-Process | Where-Object { $_.ProcessName -like 'San12*' }) { throw '게임이 켜져 있습니다. 게임을 끈 뒤 다시 실행해 주세요.' } }

function TurnOn($s) {
  $name = "$([int]$s.Number)번 「$($s.Title)」"
  $src = Src $s; $dst = Dst $s; $st = StateOf $s
  if (-not (Test-Path -LiteralPath $src)) { throw "묶음 파일이 없습니다: $src (압축을 다시 풀어 주세요)" }
  if ((ShaF $src) -ne $s.SHA256.ToUpper()) { throw "묶음의 $name 파일이 손상됐습니다. 압축을 다시 풀어 주세요." }
  if ($st -eq 'on') { Write-Host "$name 은 이미 들어 있습니다. 바꾼 것이 없습니다."; return }
  if ($st -eq 'foreign') { throw "게임에 이미 다른 Scenario$([int]$s.Number).dat 가 있습니다(이 모음의 파일이 아님). 덮어쓰지 않았습니다. 그 시나리오를 먼저 다른 곳으로 옮긴 뒤 다시 실행해 주세요." }
  $needs = @($s.Needs -split ';' | Where-Object { $_ })
  if (($needs -contains 'mujang') -and -not (HasMujang)) { throw "$name 은 무장패치(추가 무장 413명)가 필요한데, 들어 있지 않거나 꺼져 있습니다. 무장 413명 추가를 먼저 넣어 주세요. 넣지 않았습니다." }
  if (($needs -contains 'battlefield') -and -not (HasBattlefield)) { throw "$name 은 덕왕패치 v1.0.0(옛 이름 전장패치)이 필요한데, 들어 있지 않습니다(게임 폴더에 resfiles_newmap.bin 이 없음). 덕왕패치의 적용.bat 을 먼저 실행한 뒤 다시 해 주세요. 넣지 않았습니다." }
  foreach ($nd in $needs) {
    if ($EXTRA.ContainsKey($nd) -and -not (HasExtra $nd)) { throw "$name 은 $(ExtraLabel $nd) 이(가) 필요한데, 들어 있지 않거나 다른 판입니다. $($EXTRA[$nd].Hint) 넣지 않았습니다." }
  }
  CheckGameOff
  if (($st -eq 'old') -and (Get-Item -LiteralPath $dst).IsReadOnly) { throw "읽기 전용 파일이라 바꿀 수 없습니다: $dst" }
  $tmp = $dst + '.tmp'
  Copy-Item -LiteralPath $src -Destination $tmp -Force
  if ((ShaF $tmp) -ne $s.SHA256.ToUpper()) { Remove-Item -LiteralPath $tmp -Force; throw '복사한 파일이 원본과 다릅니다. 넣지 않았습니다.' }
  if ($st -eq 'old') { Remove-Item -LiteralPath $dst -Force }
  Move-Item -LiteralPath $tmp -Destination $dst
  if ((ShaF $dst) -ne $s.SHA256.ToUpper()) { throw '넣은 파일을 다시 읽어 보니 다릅니다. 이 시나리오를 뺀 뒤 다시 시도해 주세요.' }
  if ($st -eq 'old') { Write-Host '예전 판을 새 판으로 바꿨습니다.' }
  Write-Host "넣었습니다: $name (PK\Scenario\Scenario$([int]$s.Number).dat). 다른 파일은 바꾸지 않았습니다." -ForegroundColor Green
}
function TurnOff($s) {
  $name = "$([int]$s.Number)번 「$($s.Title)」"
  $dst = Dst $s; $st = StateOf $s
  if ($st -eq 'none') { Write-Host "$name 은 이미 빠져 있습니다. 바꾼 것이 없습니다."; return }
  if ($st -eq 'foreign') { throw "게임의 Scenario$([int]$s.Number).dat 가 이 모음이 넣은 파일이 아닙니다(다른 시나리오로 보임). 지우지 않았습니다." }
  CheckGameOff
  if ((Get-Item -LiteralPath $dst).IsReadOnly) { throw "읽기 전용 파일이라 지울 수 없습니다: $dst" }
  Remove-Item -LiteralPath $dst -Force
  if (Test-Path -LiteralPath $dst) { throw "지우지 못했습니다: $dst" }
  Write-Host "뺐습니다: $name (PK\Scenario\Scenario$([int]$s.Number).dat 를 지움). 다른 파일은 바꾸지 않았습니다." -ForegroundColor Green
}
function ShowList {
  Write-Host ''
  Write-Host '번호  상태            시나리오 (필요한 패치)'
  foreach ($s in $list) {
    $st = StateOf $s
    $t = switch ($st) { 'on' { '들어 있음     ' } 'old' { '예전 판 있음  ' } 'foreign' { '남의 파일 있음' } default { '없음          ' } }
    Write-Host ("{0,3}   {1}  {2} ({3})" -f [int]$s.Number, $t, $s.Title, (NeedText $s))
  }
  Write-Host ''
}
function Pick([int]$n) { $r = @($list | Where-Object { [int]$_.Number -eq $n }); if ($r.Count -eq 0) { return $null }; return $r[0] }

if ($Mode -eq 'status') {   # 덕왕패치 창이 부름: 시나리오마다 STATE 번호 none/on/old/foreign
  foreach ($s in $list) { "STATE $([int]$s.Number) $(StateOf $s)" }
  exit 0
}
if ($Mode -eq 'list') { ShowList; exit 0 }
if ($Mode -eq 'on' -or $Mode -eq 'off') {
  $s = Pick $Id; if (-not $s) { throw "이 모음에 $Id 번 시나리오가 없습니다. (-Id 에 시나리오 번호를 넣어 주세요)" }
  if ($Mode -eq 'on') { TurnOn $s } else { TurnOff $s }
  exit 0
}
# ---- 고르는 화면 ----
while ($true) {
  ShowList
  $a = ([string](Read-Host '넣거나 뺄 시나리오 번호를 입력해 주세요 (끝내려면 그냥 Enter)')).Trim()
  if (-not $a) { break }
  $n = -1; if (-not [int]::TryParse($a, [ref]$n)) { Write-Host '숫자를 입력해 주세요.' -ForegroundColor Yellow; continue }
  $s = Pick $n; if (-not $s) { Write-Host '목록에 없는 번호입니다.' -ForegroundColor Yellow; continue }
  try {
    $st = StateOf $s
    if ($st -eq 'on') { TurnOff $s } else { TurnOn $s }
  } catch { Write-Host ('오류: ' + $_) -ForegroundColor Red; Write-Host '이 시나리오는 바꾸지 않았습니다.' -ForegroundColor Red }
}
exit 0
