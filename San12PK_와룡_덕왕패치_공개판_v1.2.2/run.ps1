# 삼국지12 PK 와룡 덕왕패치 v1.2.2 — 창에서 고른 것을 한꺼번에 넣고 빼는 곳
#   patch.ps1   : 맵과 기본 기능(발탁 랜덤, 보물 몰수, COST 4단계, 이름 한글 입력, 일기토 등용). 혼자서도 돕니다.
#   parts\<이름> : 따로 만든 패치를 그대로 담은 것. 이 파일이 정해진 순서로 켜고 끕니다. 폴더를 빼면 그 항목만 «넣을 수 없음»이 됩니다.
#   켜는 순서   : patch.ps1 → 출진 고침 → 흰 사각형 고침 → 무장 → 대기만성 → 발탁 코스트(둘 중 하나) → 26번 → 27번+이벤트 → 29번 → 상인회장과 요격(자료가 들어 있을 때만). 끄는 순서는 반대입니다.
#   옵션은 patch.ps1 과 같습니다: -Status, -Pick 이름들|default|all|none, -Restore, -Game, -Out
#   -Install -Src 받은파일 [-Cost 1~5] [-WhiteBoxFix] : 와룡패치가 없는 게임에 와룡패치부터 깔기(parts\wr)
param([switch]$Restore, [string]$Game = '', [string]$Pick = 'default', [switch]$Status, [string]$Out = '', [switch]$Install, [string]$Src = '', [string]$Cost = '3', [switch]$WhiteBoxFix)
$ErrorActionPreference = 'Stop'
$here = $PSScriptRoot; $partsDir = Join-Path $here 'parts'
$lines = New-Object System.Collections.Generic.List[string]
function Report([string]$s) { $lines.Add($s); if ($Out) { [System.IO.File]::WriteAllLines($Out, $lines.ToArray(), (New-Object System.Text.UTF8Encoding($false))) } }
function Finish([string]$err) {
  if ($err) { Report ('ERROR ' + ($err -replace '[\r\n]+', ' ')); Write-Host ('오류: ' + ($err -replace '¶', "`n")) -ForegroundColor Red } else { Report 'OK' }
  if ($script:logOn) { try { Stop-Transcript | Out-Null } catch {} }
  exit $(if ($err) { 1 } else { 0 })
}
trap { Finish ([string]$_) }

# ---- 항목 (켜는 순서대로) ----
#   def = 추천, need = 먼저 있어야 하는 것, not = 함께 켤 수 없는 것, kit/on/off/st = 부를 파일과 켜기·끄기·상태 값
$parts = @(
  @{ id='sf';  n='출진 유령 무장 고침';  def=$true;  need=@();     not='';   kit='sf\sortie_fix.ps1';  a=@{} }
  @{ id='wb';  n='무장 정보 창의 흰 사각형 고치기'; def=$true; need=@(); not='';   kit='wb\whitebox.ps1';  a=@{} }
  @{ id='nj';  n='내정 튕김 고침';        def=$true;  need=@();     not='';   kit='nj\naejeong_fix.ps1'; a=@{} }
  @{ id='db';  n='전투 중 등짝 보기';     def=$true;  need=@();     not='';   kit='db\battle_back.ps1';  a=@{} }
  @{ id='ps';  n='SRX 님 배치';          def=$false; need=@();     not='pg'; kit='pl\place_map.ps1';    a=@{ Plan='ps' } }
  @{ id='pg';  n='시골아조씨 님 배치';   def=$false; need=@();     not='ps'; kit='pl\place_map.ps1';    a=@{ Plan='pg' } }
  @{ id='mj';  n='무장 413명 추가';      def=$true;  need=@();     not='';   kit='mj\mujang.ps1';      a=@{}; needGB=0.8; dir='GameDir'; files='face\face_tail.bin' }
  @{ id='lb';  n='대기만성 발탁무장';    def=$false; need=@('bt'); not='';   kit='lb\late_bloomer.ps1'; a=@{} }
  @{ id='bc';  n='발탁 코스트: 능력 합'; def=$false; need=@();     not='bg'; kit='bc\baltak_cost.ps1'; a=@{} }
  @{ id='bg';  n='발탁 코스트: 뽑기';    def=$false; need=@();     not='bc'; kit='bg\gacha.ps1';       a=@{} }
  @{ id='s26'; n='26번 창천이사';        def=$true;  need=@('mj'); not='';   kit='sc\scenpack.ps1';    a=@{ Id=26 } }
  @{ id='ev';  n='동오멸망전 이벤트';    def=$true;  need=@('mj'); not='';   kit='ev\event_patch.ps1'; a=@{}; with='s27' }
  @{ id='s27'; n='27번 동오멸망전';      def=$true;  need=@('mj'); not='';   kit='sc\scenpack.ps1';    a=@{ Id=27 } }
  @{ id='s29'; n='29번 동오멸망전 무이벤트'; def=$true; need=@('mj'); not='';  kit='sc\scenpack.ps1';    a=@{ Id=29 } }
  @{ id='mc';  n='상인과 상인회장';      def=$false; need=@();     not='';   kit='mc\merchant.ps1';    a=@{} }
  @{ id='ic';  n='길 중간 요격';         def=$false; need=@();     not='';   kit='ic\intercept.ps1';   a=@{} }
  @{ id='cm';  n='주도와 도시 특성 표기'; def=$true; need=@('rm'); not='';   kit='cm\city_mark.ps1';    a=@{} }
  @{ id='rm';  n='입체 지도와 사계절';    def=$true;  need=@();     not='';   kit='rm\relief_map.ps1';   a=@{} }   # 실행 파일 끝에 큰 구역을 붙이므로 늘 맨 마지막에 켜고 맨 먼저 끈다
)
# 상인회장과 요격은 자료(parts\mc\data, parts\ic\data)가 묶음에 들어 있을 때만 항목이 생긴다. 창(selector.ps1)도 같은 파일로 가린다
if (-not (Test-Path -LiteralPath (Join-Path $partsDir 'mc\data\files.txt'))) { $parts = @($parts | Where-Object { $_.id -ne 'mc' }) }
if (-not (Test-Path -LiteralPath (Join-Path $partsDir 'ic\data\cave.bin'))) { $parts = @($parts | Where-Object { $_.id -ne 'ic' }) }
$byId = @{}; foreach ($p in $parts) { $byId[$p.id] = $p }
$partIds = @($parts | Where-Object { -not $_.with } | ForEach-Object { $_.id })   # 창에 나오는 것. ev 는 s27 에 묶여 함께 켜고 끔

# 딸린 패치 하나를 부르고 화면에 적은 글을 모두 돌려준다. (각 파일의 exit 는 그 파일만 끝낸다)
function CallKit($p, [string]$mode) {
  $a = $p.a.Clone(); $a['Mode'] = $mode; $a[$(if ($p.dir) { $p.dir } else { 'Game' })] = $script:gdir
  $global:LASTEXITCODE = 0
  $t = @(& (Join-Path $partsDir $p.kit) @a *>&1 | ForEach-Object { "$_" })
  return @{ code=$LASTEXITCODE; text=$t }
}
function Why($r) {
  # 멈춘 까닭: 멈춤/오류/ERROR 줄, 없으면 마지막 줄
  $x = @($r.text | Where-Object { $_ -match '^(멈춤|오류|ERROR|Error)' } | Select-Object -First 1)
  if (-not $x) { $x = @($r.text | Where-Object { $_ } | Select-Object -Last 1) }
  if ([string]$x[0] -match '다른 프로세스에서 사용|used by another process') {
    $f = $(if ([string]$x[0] -match "([^\\/'""]+\.\w+)['""]") { "«$($Matches[1])» 파일을" } else { '게임 파일을' })
    return "다른 프로그램이 $f 쓰고 있습니다. 게임과 편집 프로그램을 끈 뒤 다시 해 주세요"
  }
  return ((([string]$x[0]) -replace '^(멈춤|오류|ERROR|Error)( \(unexpected\))?: *', '') -replace ' *(아무것도 바꾸지 않았습니다|Nothing changed)\.', '').TrimEnd(' ', '.')
}
# 이 판에서 새로 생긴 «처음부터 체크» 항목. 이 폴더에서 이 판을 아직 적용한 적이 없으면(앞 판이 든 게임) 창이 이것도 체크해 보여 준다
$newIn = @('wb', 's27', 's29', 'nj', 'db', 'ps', 'pg', 'cm', 'rm'); $applied = Join-Path $here 'applied_v1.2.0.txt'   # v1.2.1, v1.2.2 도 이 이름을 그대로 쓴다(1.2.0 폴더 위에 풀어도 고른 것이 남게). v1.2.2 에서 생긴 항목은 s29 하나
$clash = 'lock 다른 모드와 겹칩니다: '   # 창(selector.ps1)이 이 말로 «다른 모드 때문에 못 넣는 것»을 가려낸다
function KitState($p) {
  $miss = @(@($p.kit, $(if ($p.files) { Join-Path (Split-Path $p.kit -Parent) $p.files })) | Where-Object { $_ -and -not (Test-Path -LiteralPath (Join-Path $partsDir $_)) })
  if ($miss.Count) { return "lock 패치 폴더에 parts\$($miss[0]) 가 없습니다. 묶음을 다시 받아 새 폴더에 풀어 주세요" }
  $r = CallKit $p 'Status'
  $s = @($r.text | Where-Object { $_ -like 'STATE *' })
  if ($s.Count -eq 0) { $w = Why $r; return $(if ($w -match '다른 패치|다릅니다') { $clash } else { 'lock ' }) + $w }
  if ($p.a.Id) {
    $s = @($s | Where-Object { $_ -like "STATE $($p.a.Id) *" }); $w = $s[0].Split(' ')[2]
    return $(switch ($w) { 'none' {'off'} 'on' {'on'} 'old' {'part'} default {"${clash}PK\Scenario 에 다른 Scenario$($p.a.Id).dat 가 이미 있습니다"} })
  }
  if ($p.id -eq 'wb') { $x = @($r.text | Where-Object { $_ -like 'PIC *' }); $script:pic = $(if ($x.Count) { $x[0].Substring(4) } else { 'unknown 확인하지 못했습니다' }) }
  $s = $s[0].Substring(6)
  if ($p.id -eq 'mj' -and $s -like 'lock *') { 
    $f = @($s.Substring(5) -split ', '); if ($f.Count -gt 3) { $f = @($f[0..2]) + "그 밖에 $($f.Count - 3)개" }
    return "${clash}$($f -join ', ') 가 원본과 다릅니다. parts\mj 폴더의 MujangPatch_Repair.bat 으로 원본을 되살리면 넣을 수 있지만, 그 파일들에 다른 모드가 바꾼 것(얼굴, 시나리오 등)은 원본으로 돌아갑니다"
  }
  if ($p.id -eq 'ic' -and $s -like 'lock resfiles_intercept*') { return "${clash}게임 폴더에 이 패치가 만들지 않은 resfiles_intercept.bin 이 있습니다" }
  if ($s -eq 'lock other') { return "${clash}San12PK CostModZ.exe 의 같은 자리를 다른 패치가 쓰고 있습니다" }
  if ($s -match '^lock .*(다른 내용이 있어|다른 패치가 바꿔서|다른 패치가 쓰고)') { return "${clash}$(($s.Substring(5) -replace '^실행 파일', 'San12PK CostModZ.exe') -replace ' 손대지 않습니다$', ' 그대로 둡니다')" }
  return $s
}
function Others() {
  # 다른 모드가 바꿨지만 이 묶음이 쓰는 자리와는 겹치지 않는 파일. 알리기만 하고 건드리지 않는다. 목록 = data\others.txt
  #   F 이름 크기 해시 설명 : 이 묶음이 안 바꾸는 파일 (해시가 - 이면 크기만 봄)
  #   X 이름 길이 해시 설명 자리:길이,... : 이 묶음이 쓰는 자리를 0 으로 채우고 견줌
  $h = [System.Security.Cryptography.SHA256]::Create(); $r = @(); $cls = [System.IO.Path]::Combine($gdir, 'rules', 'CLS', 'Scenario0')
  foreach ($l in [System.IO.File]::ReadAllLines((Join-Path $here 'data\others.txt'), [System.Text.Encoding]::UTF8)) {
    $f = $l.Split("`t"); if ($f.Length -lt 5) { continue }
    $p = [System.IO.Path]::Combine($gdir, $f[1]); if (-not [System.IO.File]::Exists($p)) { continue }
    $n = [long]$f[2]; $len = (New-Object System.IO.FileInfo($p)).Length
    $same = $(if ($f[0] -eq 'X') { $len -ge $n } else { $len -eq $n })
    if ($same -and $f[3] -ne '-') {
      $b = [System.IO.File]::ReadAllBytes($p)
      if ($f[0] -eq 'X') { foreach ($x in $f[5].Split(',')) { $o = $x.Split(':'); [Array]::Clear($b, [int]$o[0], [int]$o[1]) } }
      $same = ([BitConverter]::ToString($h.ComputeHash($b, 0, [int]$n)) -replace '-', '') -eq $f[3]
    }
    if (-not $same) { $r += "$($f[1]) ($($f[4]))" }
  }
  if ([System.IO.Directory]::Exists($cls)) { foreach ($p in [System.IO.Directory]::GetFiles($cls, '*.cls')) { $n = [System.IO.Path]::GetFileName($p); if (@('Logic00.cls', '1. 와룡특기_포로보물몰수.cls') -notcontains $n) { $r += "rules\CLS\Scenario0\$n (더 넣은 규칙)" } } }
  return ,$r
}
function Q([string]$n) { return "«$n» 항목" }
function Kind([string]$s) { return $s.Split(' ')[0] }
function RunBase($a) {
  # patch.ps1 을 부르고 그 결과 줄을 내 결과에 이어 붙인다. 도는 동안에는 patch.ps1 이 -Out 에 바로 적어서 창이 진행을 볼 수 있다
  $o = $(if ($Out) { $Out } else { [System.IO.Path]::GetTempFileName() })
  $msg = ''
  try { & (Join-Path $here 'patch.ps1') -Game $script:gdir -Out $o @a *>&1 | Out-Host } catch { $msg = [string]$_ }
  $r = @([System.IO.File]::ReadAllLines($o, [System.Text.Encoding]::UTF8)); if (-not $Out) { [System.IO.File]::Delete($o) }
  $e = @($r | Where-Object { $_ -like 'ERROR *' })
  if ($e.Count) { throw $e[0].Substring(6) }
  if ($r -notcontains 'OK') { throw $(if ($msg) { $msg } else { '맵과 기본 기능을 넣는 중에 멈췄습니다. log_ 로 시작하는 파일을 봐 주세요.' }) }
  return ,@($r | Where-Object { $_ -ne 'OK' })
}
function TurnPart($p, [bool]$on) {
  $word = $(if ($on) { '넣는' } else { '빼는' })
  Report "STEP $($p.n) $word 중$(if ($p.id -eq 'mj') { ' (1~3분 걸립니다)' })"
  $r = CallKit $p $(if ($on) { 'On' } else { 'Off' })
  $r.text | Out-Host
  $st = Kind (KitState $p)
  if ($r.code -ne 0 -or $st -ne $(if ($on) { 'on' } else { 'off' })) {
    throw "«$($p.n)» $(if ($on) { '넣기' } else { '빼기' })를 마치지 못했습니다: $(Why $r) (앞서 끝난 것은 그대로 있습니다. 고친 뒤 다시 적용하면 이어서 합니다.)"
  }
  $script:st[$p.id] = $st
}

# ---- 게임 폴더와 지금 상태 ----
function HasExe([string]$d) {
  # 와룡패치를 깔 때는 스팀판만 있으면 되고, 나머지는 고칠 실행 파일이 있어야 한다
  foreach ($n in $(if ($Install) { @('San12WPK.exe') } else { @('San12PK CostModZ.exe', 'San12PK.exe') })) { try { if ($d -and [System.IO.File]::Exists([System.IO.Path]::Combine($d, $n))) { return $true } } catch { return $false } }
  return $false
}
function FindGame() {
  # 창(selector.ps1)과 같은 순서: 창에서 직접 고른 폴더, 이 폴더의 위, 이 폴더, 스팀이 아는 폴더, 흔한 자리
  $c = New-Object System.Collections.Generic.List[string]
  try { $c.Add([System.IO.File]::ReadAllText((Join-Path $here 'game_folder.txt')).Trim()) } catch {}
  $c.Add((Split-Path $here -Parent)); $c.Add($here)
  foreach ($r in @(@('HKCU:\Software\Valve\Steam', 'SteamPath'), @('HKLM:\SOFTWARE\WOW6432Node\Valve\Steam', 'InstallPath'))) {
    $v = ''; try { $v = ([string](Get-ItemProperty -Path $r[0] -ErrorAction Stop).($r[1])) -replace '/', '\' } catch {}
    if (-not $v) { continue }
    $c.Add([System.IO.Path]::Combine($v, 'steamapps\common\San12WPK'))
    try {
      foreach ($m in [regex]::Matches([System.IO.File]::ReadAllText([System.IO.Path]::Combine($v, 'steamapps\libraryfolders.vdf')), '"path"\s+"([^"]+)"')) { $c.Add([System.IO.Path]::Combine(($m.Groups[1].Value -replace '\\\\', '\'), 'steamapps\common\San12WPK')) }
    } catch {}
  }
  $c.Add('C:\Program Files (x86)\Steam\steamapps\common\San12WPK'); $c.Add('D:\Program Files (x86)\Steam\steamapps\common\San12WPK')
  foreach ($d in $c) { if (HasExe $d) { return $d } }
  return ''
}
$Game = $Game.Trim().Trim('"')
if (-not $Game) { $Game = FindGame }
if (-not $Game) {
  $no = '게임 폴더를 찾지 못했습니다. 아무것도 바꾸지 않았습니다. 「적용.bat」의 창에서 «다른 폴더 고르기»로 게임 폴더를 고른 뒤 다시 해 주세요.'
  if ($Out -or $Status) { throw $no }
  Write-Host '게임 폴더를 찾지 못했습니다. San12PK CostModZ.exe 가 있는 폴더의 경로를 넣고 Enter 를 눌러 주세요.' -ForegroundColor Yellow
  try { $Game = ([string](Read-Host '게임 폴더')).Trim().Trim('"') } catch { $Game = '' }
  if (-not (HasExe $Game)) { throw $no }
}
if (-not $Out) { Write-Host "게임 폴더: $Game" }
$script:gdir = $Game
if (-not $Status) { try { Start-Transcript -Path (Join-Path $here ('log_all_' + (Get-Date -Format 'MMdd_HHmmss') + '.txt')) | Out-Null; $script:logOn = $true } catch {} }
if ($Install) {
  $wr = Join-Path $partsDir 'wr\waryong.ps1'
  if (-not (Test-Path -LiteralPath $wr)) { throw '패치 폴더에 parts\wr\waryong.ps1 이 없습니다. 묶음을 다시 받아 새 폴더에 풀어 주세요.' }
  if (-not $Src -or -not (Test-Path -LiteralPath $Src)) { throw "고른 파일이 없습니다: $Src" }
  # 압축은 이 폴더에서 풀기 때문에 이쪽 드라이브에도 자리가 있어야 한다
  $free = $null; try { $free = (New-Object System.IO.DriveInfo ([System.IO.Path]::GetPathRoot($here))).AvailableFreeSpace } catch {}
  if ($null -ne $free -and $free -lt 3GB) { throw '패치 폴더가 있는 드라이브에 빈 공간이 3GB 넘게 있어야 합니다. 아무것도 바꾸지 않았습니다.' }
  Report 'STEP 받은 파일을 풀고 검사하는 중 (몇 분 걸릴 수 있습니다)'
  $a = @{ Mode='Install'; Game=$gdir; Src=$Src; Cost=$Cost; Yes=$true; NoPause=$true }; if ($WhiteBoxFix) { $a.WhiteBoxFix = $true }
  $global:LASTEXITCODE = 0; $t = New-Object System.Collections.Generic.List[string]
  & $wr @a *>&1 | ForEach-Object {
    $l = ([string]$_).Trim(); $t.Add($l); Write-Host $l
    if ($l -like '`[3/4`]*') { Report 'STEP 와룡패치를 까는 중' } elseif ($l -like '`[4/4`]*') { Report 'STEP 깔린 파일을 대조하는 중' }
  }
  if ($LASTEXITCODE -ne 0) { $m = @($t | Where-Object { $_ -like '`[멈춤`]*' }); throw $(if ($m.Count) { (($m[-1] -replace '^\[멈춤\] *', '') -replace 'originals 폴더에 넣고 다시 실행하세요\.', '맞는 파일을 고른 뒤 다시 해 주세요.') } else { '와룡패치를 깔지 못했습니다. parts\wr 폴더의 log_ 파일을 봐 주세요.' }) }
  Finish ''
}
Report 'STEP 게임 파일을 확인하는 중'
$base = RunBase @{ Status=$true }
$jpOnly = $base -contains 'JPONLY'
$baseCur = @{}; foreach ($l in $base) { if ($l -like 'OPT *') { $x = $l.Split([char[]]' ', 3); $baseCur[$x[1]] = $x[2] } }
$script:st = @{}; $full = @{}; $script:pic = 'unknown 확인하지 못했습니다'
if (-not $jpOnly) { foreach ($p in $parts) { $full[$p.id] = KitState $p; $script:st[$p.id] = Kind $full[$p.id] } }
# 흰 사각형 고침은 와룡 특기 그림을 아예 안 그리게 한다. 와룡특기 7.91(와특)이고 그 그림이 없는 것이 확인된 게임에만 넣는다
if ($pic -ne 'none') { $byId['wb'].def = $false }
if ($pic -ne 'none' -and $script:st['wb'] -eq 'off') { $full['wb'] = "lock $($pic -replace '^(has|unknown) ', ''). 와룡특기 7.91(와특)로 확인된 게임에만 넣을 수 있습니다"; $script:st['wb'] = 'lock' }
# 창에는 27번과 이벤트를 하나로 보여 준다
function Joined() {
  $a = $full['ev']; $b = $full['s27']
  foreach ($x in $a, $b) { if ((Kind $x) -like 'lock*') { return $x } }
  if ($a -eq $b) { return $a }; return 'part'
}
if ($Status) {
  $lines.Clear()
  foreach ($l in $base) {
    # 대기만성도 이 창에서 끌 수 있으므로 그 때문에 잠긴 발탁은 풀어 보여 준다
    if ($l -like 'OPT bt lockon*' -and $script:st['lb'] -notlike 'lock*') { $l = 'OPT bt on' }
    if ($l -notlike 'STEP *') { Report $l }
  }
  if (-not $jpOnly) { foreach ($id in $partIds) { Report ("OPT $id " + $(if ($id -eq 's27') { Joined } else { $full[$id] })) } }
  if (-not $jpOnly -and $base -notcontains 'BASE off' -and -not [System.IO.File]::Exists($applied)) { $x = @($newIn | Where-Object { $byId[$_].def }); if ($x.Count) { Report "NEW $($x -join ',')" } }
  if (-not $jpOnly) { if ($pic -like 'has *') { Report "BAN wb $($pic.Substring(4))" } }
  try { foreach ($x in (Others)) { Report "OTHER $x" } } catch { Write-Host "다른 모드 살피기를 건너뜀: $_" }   # 알림일 뿐이라 여기서 막히지 않게 한다
  Finish ''
}

# ---- 무엇을 켤지 ----
$pickList = @($Pick.ToLower().Split(',') | ForEach-Object { $_.Trim() } | Where-Object { $_ })
$want = @{}
foreach ($id in $partIds) {
  $p = $byId[$id]
  $want[$id] = (-not $Restore) -and (-not $jpOnly) -and (($pickList -contains $id) -or (($pickList -contains 'all') -and $id -ne 'bc' -and $id -ne 'pg') -or (($pickList -contains 'default') -and ($p.def -or $script:st[$id] -eq 'on')))
}
$want['ev'] = $want['s27']
if (-not $Restore -and $pic -like 'has *' -and $want['wb'] -and $script:st['wb'] -eq 'on') {
  if ($pickList -contains 'wb') { throw "$(Q $byId['wb'].n)은 쓸 수 없습니다: $($pic.Substring(4)). 이 고침이 들어 있으면 그 그림이 안 나옵니다. 빼고 다시 해 주세요. 아무것도 바꾸지 않았습니다." }
  $want['wb'] = $false
}
$wbOn = Join-Path $partsDir 'wb\backup\on.txt'; $wbWas = Join-Path $partsDir 'wb\backup\was.txt'
if ($Restore -and (($script:st['wb'] -eq 'on' -and -not (Test-Path -LiteralPath $wbOn)) -or ($script:st['wb'] -in 'on', 'off' -and $pic -eq 'none' -and (Test-Path -LiteralPath $wbWas)))) { $want['wb'] = $true }   # 이 묶음을 넣기 전부터 고쳐져 있던 게임: 되돌려도 고친 채로 둔다
if ($want['bg'] -and $want['bc'] -and ($pickList -notcontains 'bc')) { $want['bc'] = $false }   # 따로 켜서 둘 다 든 게임에서 추천대로 할 때: 뽑기를 남긴다
$basePick = @($pickList | Where-Object { $partIds -notcontains $_ }); if ($basePick.Count -eq 0) { $basePick = @('none') }
$odd = @($basePick | Where-Object { @('default', 'all', 'none') -notcontains $_ -and -not $baseCur.ContainsKey($_) })
if ($odd.Count -and -not $Restore -and -not $jpOnly) { throw "-Pick 에 모르는 이름이 있습니다: $($odd -join ', '). 아무것도 바꾸지 않았습니다." }
if (-not $Restore -and -not $jpOnly) {
  foreach ($p in $parts) {
    if (-not $want[$p.id]) { continue }
    # 추천대로·전부일 때 넣을 수 없는 것은 건너뛰고, 직접 고른 것이면 까닭을 말하고 멈춘다
    if ($script:st[$p.id] -eq 'lock') {
      if ($pickList -contains $p.id -or ($p.with -and $pickList -contains $p.with)) { throw "$(Q $p.n)은 넣을 수 없습니다: $($full[$p.id].Substring(5)). 아무것도 바꾸지 않았습니다." }
      $want[$p.id] = $false; if ($p.with) { $want[$p.with] = $false } elseif ($p.id -eq 's27') { $want['ev'] = $false }; Write-Host "건너뜀 $($p.n): $($full[$p.id].Substring(5))" -ForegroundColor Yellow
    }
  }
  foreach ($p in $parts) {
    if (-not $want[$p.id]) { continue }
    if ($p.not -and $want[$p.not]) { throw "$(Q $p.n)과 $(Q $byId[$p.not].n)은 함께 켤 수 없습니다. 하나만 골라 주세요. 아무것도 바꾸지 않았습니다." }
    foreach ($nd in $p.need) {
      $has = $(if ($byId[$nd]) { $want[$nd] } else { ($basePick -contains $nd) -or ($basePick -contains 'default') -or ($basePick -contains 'all') })
      if ($has) { continue }
      $nn = $(if ($nd -eq 'bt') { '발탁무장 랜덤 특기·전법' } else { $byId[$nd].n })
      if ($pickList -contains $p.id -or ($p.with -and $pickList -contains $p.with)) { throw "$(Q $p.n)에는 $(Q $nn)이 먼저 필요합니다. 함께 골라 주세요. 아무것도 바꾸지 않았습니다." }
      $want[$p.id] = $false; Write-Host "건너뜀 $($p.n): $nn 이 없음" -ForegroundColor Yellow
    }
  }
  if ($want['lb'] -and $baseCur['bt'] -like 'lock *') { throw "«대기만성 발탁무장»은 이 패치에 든 발탁 랜덤(쉬움) 위에서만 돕니다. $($baseCur['bt'].Substring(5)). 아무것도 바꾸지 않았습니다." }
  foreach ($p in $parts) {
    if (-not $want[$p.id] -or $script:st[$p.id] -eq 'on' -or -not $p.needGB) { continue }
    $free = $null; try { $free = (New-Object System.IO.DriveInfo ([System.IO.Path]::GetPathRoot($gdir))).AvailableFreeSpace } catch {}
    $gb = $p.needGB + $(if (($base -join "`n") -match 'BASE on') { 0 } else { 0.8 })
    if ($null -ne $free -and $free -lt $gb * 1GB) { throw "게임이 있는 드라이브의 빈 공간이 모자랍니다. $gb GB 넘게 비워 주세요. 아무것도 바꾸지 않았습니다." }
  }
}
# 이벤트 패치를 따로(다른 폴더에서) 켜 둔 게임: 그 이벤트와 27번 시나리오는 그대로 두고 나머지만 바꾸거나 되돌린다
$keepEv = -not $jpOnly -and -not $want['s27'] -and $script:st['ev'] -eq 'lockon' -and $full['ev'] -like '*다른 폴더에서 켠*'
if ($keepEv) { $want['ev'] = $true; $want['s27'] = $true; Write-Host '따로 켜 둔 동오멸망전 이벤트와 27번 시나리오는 그대로 둡니다. 빼려면 그 이벤트 패치 폴더의 끄기를 실행해 주세요.' -ForegroundColor Yellow }
# 넣은 뒤에 다른 모드가 바꾼 것도 여기서 끌 수 없다: 빼야 하는데 뺄 수 없으면 쓰기 전에 멈춘다
foreach ($p in $parts) { if (-not $jpOnly -and $script:st[$p.id] -eq 'lockon' -and -not $want[$p.id]) { throw "«$($p.n)»: $($full[$p.id].Substring(7)). 아무것도 바꾸지 않았습니다." } }

# ---- 빼기 (반대 순서) → 맵과 기본 기능 → 넣기 ----
if (-not $jpOnly) {
  $rev = @($parts); [array]::Reverse($rev); $offed = 0
  # 이벤트와 일기토는 둘 다 실행 파일 끝에 구역을 덧붙인다. 일기토가 바뀔 때는 뒤에 붙은 이벤트를 잠시 뺐다가 다시 넣어야 구역이 깨끗이 정리된다
  $drWant = (-not $Restore) -and (($basePick -contains 'dr') -or ($basePick -contains 'all') -or (($basePick -contains 'default') -and $baseCur['dr'] -eq 'on'))
  $cycleEv = $script:st['ev'] -eq 'on' -and ($drWant -ne ($baseCur['dr'] -eq 'on')) -and $baseCur['dr'] -notlike 'lock*'
  # 입체 지도는 그 뒤에 구역이 붙으면 깨끗이 못 떼므로, 일기토나 이벤트가 바뀔 때는 잠시 뺐다가 맨 나중에 다시 넣는다
  $cycleRm = $script:st['rm'] -eq 'on' -and ($cycleEv -or ($baseCur['dr'] -notlike 'lock*' -and $drWant -ne ($baseCur['dr'] -eq 'on')) -or ($script:st['ev'] -ne 'lockon' -and $script:st['ev'] -ne 'lock' -and [bool]$want['ev'] -ne ($script:st['ev'] -eq 'on')))
  foreach ($p in $rev) {
    $s = $script:st[$p.id]
    if (($s -eq 'on' -or $s -eq 'part') -and ((-not $want[$p.id]) -or ($p.id -eq 'ev' -and $cycleEv) -or ($p.id -eq 'rm' -and $cycleRm))) { TurnPart $p $false; $offed++ }
  }
}
$lines.Clear()
try { [void](RunBase $(if ($Restore) { @{ Restore=$true } } else { @{ Pick=($basePick -join ',') } })) }
catch {
  # 앞에서 이미 뺀 것이 있으면 «아무것도 바꾸지 않았습니다»는 틀린 말이 된다
  $m = [string]$_; if ($offed) { $m = ($m -replace ' *아무것도 바꾸지 않았습니다\.', '') + " 먼저 뺀 항목 $offed 개는 빠진 채입니다. 까닭을 없앤 뒤 다시 하면 이어집니다." }
  throw $m
}
if (-not $jpOnly) { foreach ($p in $parts) { if ($want[$p.id] -and -not ($keepEv -and $p.id -eq 's27') -and $script:st[$p.id] -ne 'on' -and $script:st[$p.id] -ne 'lockon') { TurnPart $p $true } } }
if ($Restore) { foreach ($f in $applied, $wbOn, $wbWas) { if (Test-Path -LiteralPath $f) { [System.IO.File]::Delete($f) } } } elseif (-not $jpOnly) { [System.IO.File]::WriteAllText($applied, 'ok') }
Write-Host $(if ($Restore) { '전부 되돌렸습니다.' } else { '모두 마쳤습니다.' }) -ForegroundColor Green
Finish ''
