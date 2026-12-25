# 삼국지12 PK 와룡패치(CostModZ) 대기만성 패치 v1.1 — 켜기 / 끄기
#   덕왕패치(v1.0.0 이상, 옛 이름 전장패치)나 전장패치 v0.1.3 의 적용.bat 으로 발탁 랜덤 패치(v1.6.9)가 들어 있어야 켤 수 있습니다.
#   LateBloomer_On.bat  : 켜기 (exe 13곳 + 빈 자리 코드, 메시지 S12MSG02 끝에 문구 15개 추가). 원본은 이 폴더 backup 에 보관
#   LateBloomer_Off.bat : 끄기 (바꾼 곳만 원래 바이트로 되돌림)
#   발탁 무장(무장 칸 750~785번) 중 30%가 대기만성. 역사 무장 칸(무장패치로 추가한 무장 포함)은 건드리지 않음. 능력형·둘 다: 경험 성장 한 번 +2, 상한 +15 / 특기형: +1, 상한 +10
#   특기형·둘 다: 가장 높은 능력의 성장분이 +8에 닿으면 숨은 특기 하나 각성(경험·진정 해결 모두). 선택창 평가 문구가 대기만성용으로 바뀜.
#   무장정보 창: 이름 줄의 cost 옆에 능력형 / 특기형 / 능력+특기, 열전 탭의 빈 칸에 설명과 지금까지 자란 값.
#   종류는 발탁할 때 정해 무장 기록에 적어 둠(수행·코스트 뽑기·능력 편집으로 기본 능력이 바뀌어도 그대로).
param([ValidateSet('on','off','status')][string]$Mode = 'on', [string]$Game = '')
$ErrorActionPreference = 'Stop'
$here = $PSScriptRoot; if (-not $here) { $here = Split-Path -Parent $MyInvocation.MyCommand.Path }
$bak = Join-Path $here 'backup'; $data = Join-Path $here 'data'
$exeName = 'San12PK CostModZ.exe'
trap { Write-Host ''; Write-Host ('오류: ' + $_) -ForegroundColor Red; Write-Host '아무것도 더 바꾸지 않고 멈췄습니다.' -ForegroundColor Red; exit 1 }
$cands = @($Game, 'D:\Program Files (x86)\Steam\steamapps\common\San12WPK', (Split-Path $here -Parent), 'C:\Program Files (x86)\Steam\steamapps\common\San12WPK')
function ExeIn([string]$d) { if (-not $d) { return $false }; try { return (Test-Path -LiteralPath ([System.IO.Path]::Combine($d, $exeName))) } catch { return $false } }
if ($Game -and -not (ExeIn $Game.Trim('"'))) { throw "지정한 게임 폴더에 San12PK CostModZ.exe 가 없습니다: $Game" }
$gdir = $null
foreach ($c in $cands) { if (ExeIn $c) { $gdir = $c; break } }
while (-not $gdir) {
  $c = Read-Host '게임 폴더(San12PK CostModZ.exe 가 있는 곳)의 경로를 입력해 주세요'
  if ($c -and (ExeIn $c.Trim('"'))) { $gdir = $c.Trim('"') } else { Write-Host '그 폴더에 San12PK CostModZ.exe 가 없습니다.' -ForegroundColor Yellow }
}
Write-Host "게임 폴더: $gdir"
$exe = [System.IO.Path]::Combine($gdir, $exeName)
$msg = [System.IO.Path]::Combine($gdir, 'PK', 'Msg', 'S12MSG02.s12')
if (-not (Test-Path -LiteralPath $msg)) { throw "메시지 파일이 없습니다: $msg" }
foreach ($f in @($exe, $msg)) { if ((Get-Item -LiteralPath $f).IsReadOnly) { throw "읽기 전용 파일이라 바꿀 수 없습니다: $f (속성에서 읽기 전용을 끈 뒤 다시 실행)" } }
if (Get-Process | Where-Object { $_.ProcessName -like 'San12*' }) { throw '게임이 켜져 있습니다. 게임을 끈 뒤 다시 실행해 주세요.' }

function Hx([string]$s) { $b = New-Object 'byte[]' ($s.Length / 2); for ($i = 0; $i -lt $b.Length; $i++) { $b[$i] = [Convert]::ToByte($s.Substring(2 * $i, 2), 16) }; return ,$b }
function ShaB([byte[]]$b) { $h = [System.Security.Cryptography.SHA256]::Create(); return ([BitConverter]::ToString($h.ComputeHash($b))).Replace('-', '') }
function ShaF([string]$p) { return (Get-FileHash -LiteralPath $p -Algorithm SHA256).Hash }
function Same([byte[]]$d, [int]$off, [byte[]]$b) { for ($i = 0; $i -lt $b.Length; $i++) { if ($d[$off + $i] -ne $b[$i]) { return $false } }; return $true }

# ---- exe 자리 ----
$CAVE_OFF = 0x1F5F800; $CAVE_LEN = 0x800
$CAVE_SHA = 'FBA132359D1FED281D0328C64F0BF1AA39EA898A021862C6764C10A38ED040A8'
# o = 원래 바이트, n = 이 판, v11 = 공개하지 않은 시험판이 켜져 있을 때의 바이트(시험판부터 있던 표식 자리만), v12 = 이 판에서 더한 자리
#   0x227FF4(열전)는 시험판이 쓰던 자리. 이 판은 원래대로 두고 0x228004 를 쓴다(그래서 o 와 n 이 같음)
#   0x7482 발탁한 순간 종류 적기 / 0x228C94 무장정보, 0x289F6B 무장 명감, 0xF1F1·0x1D0EF3 그 밖의 무장 창의 이름 줄 / 0x228004 무장정보 열전
$sites = @(
  @{ off = 0x95BF;   o = 'B86B2B0000';               n = 'E83C761537' },
  @{ off = 0x9615;   o = 'B86C2B0000';               n = 'E8F0751537' },
  @{ off = 0x9686;   o = 'B86D2B0000';               n = 'E889751537' },
  @{ off = 0x96BB;   o = 'B86E2B0000';               n = 'E85E751537' },
  @{ off = 0x96EA;   o = 'B86F2B0000';               n = 'E839751537' },
  @{ off = 0x1AE5CD; o = '89B5A8FBFFFF89B5B4FBFFFF'; n = 'E85D26FB3690909090909090' },
  @{ off = 0x227FF4; o = 'E857AEF4FF';               n = 'E857AEF4FF'; v11 = 'E8C28EF336' },
  @{ off = 0x1B66B96; o = '68B9D87200';              n = '68F51A5637'; v11 = '687F1A5637' },
  @{ off = 0x7482;     o = '8B560433C0668982F0000000'; n = 'E8429A153790909090909090'; v12 = $true },
  @{ off = 0x228C94;   o = 'E87751F4FF'; n = 'E89882F336'; v12 = $true },
  @{ off = 0x289F6B;   o = 'E8A03EEEFF'; n = 'E8C16FED36'; v12 = $true },
  @{ off = 0xF1F1;     o = 'E81AEC1500'; n = 'E83B1D1537'; v12 = $true },
  @{ off = 0x1D0EF3;   o = 'E818CFF9FF'; n = 'E83900F936'; v12 = $true },
  @{ off = 0x228004;   o = 'E8F7440200'; n = 'E8668FF336'; v12 = $true }
)
$caveFile = Join-Path $data 'lb_cave.bin'
if (-not (Test-Path -LiteralPath $caveFile)) { throw "data\lb_cave.bin 이 없습니다." }
$cave = [IO.File]::ReadAllBytes($caveFile)
if ((ShaB $cave) -ne $CAVE_SHA) { throw 'data\lb_cave.bin 내용이 다릅니다(손상).' }
$caveNew = New-Object 'byte[]' $CAVE_LEN; [Array]::Copy($cave, $caveNew, $cave.Length)
$caveZero = New-Object 'byte[]' $CAVE_LEN
# 예전 판의 코드(빈 자리 0x800 바이트 전체의 SHA256). 켜져 있으면 알아보고 이 판으로 바꾸거나 끈다.
$oldCaves = @{
  'D65512A9DFF150FD51751C07AC2E84F7E882C6395F42831211F1115B4DE8B42A' = 'v11'    # 공개하지 않은 시험판
  '0CD493305834EA0B9BB08355409B7E22757BDB533AD699BB8D3BFA8E712853C4' = 'v101'   # 대기만성 패치 v1.0.1
  '9E853C70E6196696CA9E12367C8B003607D5ACA165E7F2C9AB62E7EF7588988F' = 'v10'    # 대기만성 패치 v1.0
  'E1D51A3AA5ED87470CD1E2BEEC368F67AA3091065F64E1FFD9038EA3F8C9F3A7' = 'v013'   # 전장패치 v0.1.3 에 들어 있던 대기만성
}

function ExeState([byte[]]$d) {
  if ($d.Length -lt ($CAVE_OFF + $CAVE_LEN)) { return 'other' }
  $all = $sites.Count; $no = 0; $nn = 0
  foreach ($s in $sites) { if (Same $d $s.off (Hx $s.o)) { $no++ }; if (Same $d $s.off (Hx $s.n)) { $nn++ } }
  if ($no -eq $all -and (Same $d $CAVE_OFF $caveZero)) { return 'off' }
  if ($nn -eq $all -and (Same $d $CAVE_OFF $caveNew)) { return 'on' }
  # 예전 판: 처음부터 있던 6곳은 이 판과 같고, 이 판에서 더한 자리는 원래 바이트, 표식 자리는 시험판이면 시험판 바이트 그 전이면 원래 바이트
  $reg = New-Object 'byte[]' $CAVE_LEN; [Array]::Copy($d, $CAVE_OFF, $reg, 0, $CAVE_LEN)
  $old = $oldCaves[(ShaB $reg)]
  if ($old) {
    foreach ($s in $sites) {
      $want = $s.n
      if ($s.v12) { $want = $s.o }
      if ($s.v11) { if ($old -eq 'v11') { $want = $s.v11 } else { $want = $s.o } }
      if (-not (Same $d $s.off (Hx $want))) { return 'other' }
    }
    return $old
  }
  return 'other'
}

# ---- 메시지 ----
$MSG_ORIG = '24478484F6A8BA5E90E04265C559E607012C4470D9600DF095DF7B79B7BA6777'
$MSG_NEW  = 'D8CFFEED459C9199679B32A9D942C709E782F7886DBC2ADEAECC4F39C2F5A2C2'
$MSG_OLD  = '430C38D1C09C0614282AD03DBE48D297B32B0345A67F77FF3CBB3377EA8C1895'   # v1.0 / v1.0.1 / 전장패치 v0.1.3 의 문구
$OLDTXT = @{   # 그때의 문구 가운데 이 판에서 줄인 것(번호는 0부터). 카드 한 줄은 전각 8자라 끝이 넷째 줄로 넘어가던 것들
  3 = '91BC906C89B3209AD893B98A840A028C8B420A91E58AEEE4DD90AC8C6093FC93F291BD2E050505'
  7 = '028C9A73E4DD2098B193F297860A028D9C8B93B90A8DDD8EE589C6209B539C7A8EBC93F291BD2E050505'
  8 = '028C9A73E4DD2098B193F297860A028D9C8B93B90A9FE198F3209370208AFB88B793FC93F291BD2E050505'
  10 = '028C89B3208DFA8DEC9CF08DEB0A96CD93DE2096CA9C8B0A8DDD8EE589C6209B539C7A8EBC93F291BD2E050505'
  11 = '028C89B3208DFA8DEC9CF08DEB0A96CD93DE2096CA9C8B90BC0A9FE198F3209370208AFB88B793FC93F291BD2E050505'
}
$NEW = @(
  '028C9A732098B193F297860A918698F3209FE198F32093700A957390A2926E8DDD93FC93F291BD2E050505',
  '028C9A732098B193F297860A8DDD8EE589C6208E6293DE0A957390A2926E8DDD93FC93F291BD2E050505',
  '028C9A732098B193F297860A948097C5208AEE91BD979D916B0A957390A2926E8DDD93FC93F291BD2E050505',
  '91BC906C89B3209AD893B98A840A028C8B420A91E58AEEE4DD90AC8C6093FC93F291BD050505',
  '956D8B99926720028C9C8B0A9B538942208DDD8EE58B9C926E0A95699C7A8EBC93F291BD2E050505',
  '91BC906C89B3209AD893B98A840A028C8B420A9FE3208AFB88B793FC93F291BD2E050505',
  '028C9A73E4DD2098B193F297860A028D9C8B93B90A918698F3208D42954B208DDD96D82E050505',
  '028C9A73E4DD2098B193F297860A028D9C8B93B90A8DDD8EE589C6209D4E8EBC93F291BD2E050505',
  '028C9A73E4DD2098B193F297860A028D9C8B93B90A9FE3208AFB88B793FC93F291BD2E050505',
  '028C89B3208DFA8DEC9CF08DEB0A96CD93DE2096CA93F10A918698F3208D42954B208DDD96D82E050505',
  '028C89B3208DFA8DEC9CF08DEB0A96CD93DE2096CA9C8B0A8DDD8EE589C6209D4E8EBC93F291BD2E050505',
  '028C89B3208DFA8DEC9CF08DEB0A96CD93DE2096CA9C8B90BC0A9FE3208AFB88B793FC93F291BD2E050505',
  '028C9C8B208EA990569D4E8B990A95DB93F198CB20918698F30A9FE1916B208DDD96D893FC93F291BD2E050505',
  '028C9C8B208EA990569D4E8B990A95DB93F198CB209B5389420A8DDD8EE589C6209D4E8EBC93F291BD2E050505',
  '028C9C8B208EA990569D4E8B990A95DB93F198CB209FE198F30A9370208AFB88B793FC93F291BD2E050505'
)
function MsgBuild([byte[]]$d) {
  $cnt = [BitConverter]::ToUInt16($d, 0)
  $offs = New-Object 'int[]' ($cnt + 1)
  for ($i = 0; $i -lt $cnt; $i++) { $offs[$i] = [BitConverter]::ToInt32($d, 2 + 4 * $i) }
  $offs[$cnt] = $d.Length
  $last = $offs[$cnt - 1]; $end = -1
  for ($p = $last; $p -le $d.Length - 3; $p++) { if ($d[$p] -eq 5 -and $d[$p + 1] -eq 5 -and $d[$p + 2] -eq 5) { $end = $p + 3; break } }
  if ($end -lt 0) { throw '메시지 파일 끝을 찾지 못했습니다.' }
  $lens = New-Object System.Collections.ArrayList
  for ($i = 0; $i -lt $cnt - 1; $i++) { [void]$lens.Add($offs[$i + 1] - $offs[$i]) }
  [void]$lens.Add($end - $last)
  $nb = @(); foreach ($h in $NEW) { $nb += ,(Hx $h) }
  $tot = $cnt + $nb.Count
  $ms = New-Object IO.MemoryStream; $bw = New-Object IO.BinaryWriter($ms)
  $bw.Write([uint16]$tot)
  $o = 2 + 4 * $tot
  foreach ($l in $lens) { $bw.Write([int32]$o); $o += $l }
  foreach ($b in $nb) { $bw.Write([int32]$o); $o += $b.Length }
  $bw.Write($d, 2 + 4 * $cnt, $end - (2 + 4 * $cnt))
  foreach ($b in $nb) { $bw.Write($b) }
  $bw.Write($d, $end, $d.Length - $end)
  $bw.Flush(); return ,$ms.ToArray()
}
function MsgStrip([byte[]]$d, [string]$st) {
  $tot = [BitConverter]::ToUInt16($d, 0); $k = $NEW.Count; $cnt = $tot - $k
  if ($cnt -lt 1) { throw '메시지 파일 개수가 이상합니다.' }
  $offs = New-Object 'int[]' $tot
  for ($i = 0; $i -lt $tot; $i++) { $offs[$i] = [BitConverter]::ToInt32($d, 2 + 4 * $i) }
  $p = $offs[$cnt]
  $list = @($NEW); if ($st -eq 'old') { foreach ($i in $OLDTXT.Keys) { $list[$i] = $OLDTXT[$i] } }
  foreach ($h in $list) { $b = Hx $h; if (-not (Same $d $p $b)) { throw '추가 문구가 예상과 다릅니다.' }; $p += $b.Length }
  $ms = New-Object IO.MemoryStream; $bw = New-Object IO.BinaryWriter($ms)
  $bw.Write([uint16]$cnt)
  for ($i = 0; $i -lt $cnt; $i++) { $bw.Write([int32]($offs[$i] - 4 * $k)) }
  $bw.Write($d, 2 + 4 * $tot, $offs[$cnt] - (2 + 4 * $tot))
  $bw.Write($d, $p, $d.Length - $p)
  $bw.Flush(); return ,$ms.ToArray()
}
function MsgState([string]$h) { if ($h -eq $MSG_ORIG) { return 'off' }; if ($h -eq $MSG_NEW) { return 'on' }; if ($h -eq $MSG_OLD) { return 'old' }; return 'other' }

function SafeWrite([string]$path, [byte[]]$bytes, [string]$sha) {
  $tmp = $path + '.lbtmp'
  [IO.File]::WriteAllBytes($tmp, $bytes)
  if ((ShaF $tmp) -ne $sha) { Remove-Item -LiteralPath $tmp -Force; throw "임시 파일 검사 실패: $path" }
  Move-Item -LiteralPath $tmp -Destination $path -Force
  if ((ShaF $path) -ne $sha) { throw "쓰기 검사 실패: $path" }
}

$ed = [IO.File]::ReadAllBytes($exe); $es = ExeState $ed; $eh = ShaB $ed
$md = [IO.File]::ReadAllBytes($msg); $mh = ShaB $md; $ms_ = MsgState $mh
Write-Host ("exe 상태: {0} ({1}...)" -f $es, $eh.Substring(0, 16))
Write-Host ("메시지 상태: {0} ({1}...)" -f $ms_, $mh.Substring(0, 16))
if ($Mode -eq 'status') {   # 덕왕패치 창이 부름: 바꾸지 않고 상태만 알림
  if ($es -eq 'other') { 'STATE lock 실행 파일의 대기만성 자리에 다른 내용이 있어 손대지 않습니다' }
  elseif ($ms_ -eq 'other') { 'STATE lock PK\Msg\S12MSG02.s12 를 다른 패치가 바꿔서 손대지 않습니다' }
  elseif ($es -eq 'on' -and $ms_ -eq 'on') { 'STATE on' } elseif ($es -eq 'off' -and $ms_ -eq 'off') { 'STATE off' } else { 'STATE part' }
  exit 0
}
if ($es -eq 'other') { throw 'exe 의 대기만성 자리가 원본도 패치본도 아닙니다(다른 패치와 겹침 또는 지원하지 않는 exe). 손대지 않았습니다.' }
if ($ms_ -eq 'other') { throw 'S12MSG02.s12 가 알려진 원본도 패치본도 아닙니다. 손대지 않았습니다.' }

if ($Mode -eq 'on') {
  if ($es -eq 'on' -and $ms_ -eq 'on') { Write-Host '이미 켜져 있습니다.' -ForegroundColor Green; exit 0 }
  # 발탁 랜덤 패치(전장패치에 든 v1.6.9)가 있어야 한다. 대기만성은 발탁 무장 칸과 그 코드에 기대기 때문.
  $BT_OFF = 32899072; $BT_LEN = 16384; $BT_SHA = '8F7D761113F7FCEB96E4D5DBCCAA7C6337739E933104BABBAA67E77DB458C263'
  if ($ed.Length -lt ($BT_OFF + $BT_LEN)) { throw '지원하지 않는 exe 입니다(길이가 다름). 손대지 않았습니다.' }
  $bt = New-Object 'byte[]' $BT_LEN; [Array]::Copy($ed, $BT_OFF, $bt, 0, $BT_LEN)
  if (Same $bt 0 (New-Object 'byte[]' $BT_LEN)) { throw '발탁 랜덤 패치가 들어 있지 않습니다. 덕왕패치(옛 이름 전장패치)의 적용.bat 을 먼저 실행한 뒤 다시 켜 주세요. 손대지 않았습니다.' }
  if ((ShaB $bt) -ne $BT_SHA) { throw '발탁 랜덤 패치가 덕왕패치(옛 이름 전장패치)에 든 것(v1.6.9, 특기+전법 랜덤)과 다릅니다. 그 상태에서는 확인하지 못해 켜지 않습니다. 손대지 않았습니다.' }
  if (-not (Test-Path -LiteralPath $bak)) { New-Item -ItemType Directory -Path $bak | Out-Null }
  $stamp = Get-Date -Format 'MMdd_HHmmss'
  if ($es -ne 'on') {
    $b1 = Join-Path $bak ($exeName + '.' + $stamp + '.bak'); Copy-Item -LiteralPath $exe -Destination $b1
    if ((ShaF $b1) -ne $eh) { throw 'exe 백업 검사 실패' }
    $nd = [byte[]]$ed.Clone()
    foreach ($s in $sites) { $nb = Hx $s.n; [Array]::Copy($nb, 0, $nd, $s.off, $nb.Length) }
    [Array]::Copy($caveNew, 0, $nd, $CAVE_OFF, $CAVE_LEN)
    if ((ExeState $nd) -ne 'on') { throw '조립한 exe 검사 실패' }
    SafeWrite $exe $nd (ShaB $nd)
    if ($es -eq 'v11') { Write-Host '대기만성 시험판이 켜져 있어 이 판으로 바꿨습니다.' }
    if ($es -eq 'v101') { Write-Host '대기만성 v1.0.1 이 켜져 있어 이 판으로 바꿨습니다.' }
    if ($es -eq 'v10') { Write-Host '대기만성 v1.0 이 켜져 있어 이 판으로 바꿨습니다.' }
    if ($es -eq 'v013') { Write-Host '전장패치 v0.1.3 의 대기만성이 켜져 있어 이 판으로 바꿨습니다.' }
    Write-Host ('exe 켬: ' + (ShaB $nd).Substring(0, 16) + '...  백업: ' + $b1)
  }
  if ($ms_ -ne 'on') {
    $b2 = Join-Path $bak ('S12MSG02.s12.' + $stamp + '.bak'); Copy-Item -LiteralPath $msg -Destination $b2
    if ((ShaF $b2) -ne $mh) { throw '메시지 백업 검사 실패' }
    try {
      $base = $md
      if ($ms_ -eq 'old') { $base = MsgStrip $md 'old'; if ((ShaB $base) -ne $MSG_ORIG) { throw '예전 문구를 뺀 메시지 파일 검사 실패' } }
      $nm = MsgBuild $base
      if ((ShaB $nm) -ne $MSG_NEW) { throw '조립한 메시지 파일 검사 실패' }
      SafeWrite $msg $nm $MSG_NEW
    } catch {
      $err = $_
      if ($es -ne 'on') { SafeWrite $exe $ed $eh; Write-Host 'exe 도 원래대로 되돌렸습니다.' -ForegroundColor Yellow }
      throw $err
    }
    Write-Host ('메시지 켬: 문구 15개 추가  백업: ' + $b2)
  }
  Write-Host '대기만성 패치를 켰습니다.' -ForegroundColor Green
} else {
  if ($es -eq 'off' -and $ms_ -eq 'off') { Write-Host '이미 꺼져 있습니다.' -ForegroundColor Green; exit 0 }
  if ($es -ne 'off') {
    $nd = [byte[]]$ed.Clone()
    foreach ($s in $sites) { $ob = Hx $s.o; [Array]::Copy($ob, 0, $nd, $s.off, $ob.Length) }
    [Array]::Copy($caveZero, 0, $nd, $CAVE_OFF, $CAVE_LEN)
    if ((ExeState $nd) -ne 'off') { throw '되돌린 exe 검사 실패' }
    SafeWrite $exe $nd (ShaB $nd)
    Write-Host ('exe 끔: ' + (ShaB $nd).Substring(0, 16) + '...')
  }
  if ($ms_ -ne 'off') {
    $om = MsgStrip $md $ms_
    if ((ShaB $om) -ne $MSG_ORIG) { throw '되돌린 메시지 파일 검사 실패' }
    SafeWrite $msg $om $MSG_ORIG
    Write-Host '메시지 끔: 추가 문구 15개 뺌'
  }
  Write-Host '대기만성 패치를 껐습니다.' -ForegroundColor Green
}
