# 삼국지12 PK 와룡 동오멸망전 이벤트 패치 (제갈량 방문 + 6개월 부활 + 여성 무장) — 켜기 / 끄기
#   EventPatch_On.bat / EventPatch_Off.bat. 게임 폴더 지정: event_patch.ps1 -Mode On|Off [-Game 게임폴더]
# 바꾸는 파일: San12PK CostModZ.exe(구역 .femevt 와 세 곳), PK\event\ECF00000.SEH·SES, PK\Msg\S12MSG05.s12
# 게임 원본 파일은 이 묶음에 들어 있지 않다. data\*.delta 는 바뀐 부분만 담은 것이고, 사용자의 게임 파일에 맞춰 새 파일을 만든다.
# exe 는 다른 패치가 바꾼 곳을 건드리지 않고, 끌 때도 이 묶음이 쓴 곳만 되돌린다(뒤에 붙은 일기토 등용은 자리만 당긴다). 시나리오 파일은 건드리지 않는다.
param([Parameter(Mandatory=$true)][ValidateSet('On','Off','Status')][string]$Mode,[string]$Game='')
$ErrorActionPreference='Stop'
$here=$PSScriptRoot; if(-not $here){ $here=Split-Path -Parent $MyInvocation.MyCommand.Path }
$name='San12PK CostModZ.exe'
function Die($m,$c){ Write-Host ''; Write-Host ('멈춤: '+$m+' 아무것도 바꾸지 않았습니다.') -ForegroundColor Yellow; exit $c }
trap { Write-Host ''; Write-Host ('오류: '+$_) -ForegroundColor Red; exit 1 }
function GameIn([string]$d){ if(-not $d){ return $false }; try{ return (Test-Path -LiteralPath ([IO.Path]::Combine($d,$name))) }catch{ return $false } }
$Game=$Game.Trim().Trim('"')
if($Game -and -not (GameIn $Game)){ Die "지정한 게임 폴더에 $name 가 없습니다: $Game" 2 }
$up1=Split-Path $here -Parent; $up2=''; if($up1){ $up2=Split-Path $up1 -Parent }
$gdir=$null; $cand=@($Game,$here,$up1,$up2)
$sp=$null; try{ $sp=(Get-ItemProperty -Path 'HKCU:\Software\Valve\Steam' -ErrorAction Stop).SteamPath }catch{}
if($sp){ $cand+=[IO.Path]::Combine($sp,'steamapps','common','San12WPK'); $vdf=[IO.Path]::Combine($sp,'steamapps','libraryfolders.vdf')
  if(Test-Path -LiteralPath $vdf){ foreach($v in [regex]::Matches((Get-Content -LiteralPath $vdf -Raw),'"path"\s+"([^"]+)"')){ $cand+=[IO.Path]::Combine($v.Groups[1].Value.Replace('\\','\'),'steamapps','common','San12WPK') } } }
foreach($dr in 'C','D','E','F','G'){ $cand+="${dr}:\Program Files (x86)\Steam\steamapps\common\San12WPK"; $cand+="${dr}:\SteamLibrary\steamapps\common\San12WPK" }
foreach($c in $cand){ if(GameIn $c){ $gdir=$c; break } }
while(-not $gdir){ $c=([string](Read-Host "게임 폴더($name 가 있는 곳)의 경로를 입력해 주세요")).Trim().Trim('"'); if(GameIn $c){ $gdir=$c }else{ Write-Host "그 폴더에 $name 가 없습니다." -ForegroundColor Yellow } }
Write-Host "게임 폴더: $gdir"
if(Get-Process | Where-Object { $_.ProcessName -like 'San12*' }){ Die '게임이 켜져 있습니다. 게임을 끈 뒤 다시 실행해 주세요.' 4 }

function Hash($p){ (Get-FileHash -LiteralPath $p -Algorithm SHA256).Hash }
function HashB([byte[]]$b){ $h=[Security.Cryptography.SHA256]::Create(); ([BitConverter]::ToString($h.ComputeHash($b))).Replace('-','') }
function State($p){ if(Test-Path -LiteralPath $p){ Hash $p }else{ 'NONE' } }
function U32($b,$o){ [BitConverter]::ToUInt32($b,$o) }
function Put($b,$o,$v){ $x=[BitConverter]::GetBytes([uint32]$v); [Array]::Copy($x,0,$b,$o,4) }
function Same($b,$o,$w){ if($o+$w.Length -gt $b.Length){ return $false }; for($i=0;$i -lt $w.Length;$i++){ if($b[$o+$i] -ne $w[$i]){ return $false } }; $true }
function Up($v){ [uint32]([Math]::Ceiling($v/4096)*4096) }

# ---- 넣을 자료 ----
$Data=@{'section.bin'='127BECC73D342A2E9337C1417C4B347CB4D3F597631751D6A3D2CE1BF39CCFD5'; 'reloc.bin'='E46B9D16CC7338FBEAFC3E560CD686A80AD3BCAEC912D56EC5D12006BBBB5B5F'; 'ask.bin'='93C4665148C9C578202D73013FB48F6CE59DE060CED9B2A258D912A0B326C4F8'; 'duel_reloc.bin'='2C8C4C990B5F14DC376D9E68F6C3A85BCEA613CF547981FE86906BCF7E09C69A'; 'ECF00000.SEH.delta'='1B7AC5E277D6D40D925BE8B2849D5BF733FCC5C011F2857A314071D28B46A1E9'; 'ECF00000.SES.delta'='1783B426F812AA9DB79F82897BAA22B01B584DEDDA0FBE4F451A5C823038C827'; 'S12MSG05.s12.delta'='7839D79CD2C508D1136FB3AE0D391B6730D9893E08F36977627CEB6636A7229E'; 'ECF00000.SEH.back'='4E1FF7CE85EF088BC6353A3564593F08B35A1FB8CAE759A3066DAC8DA1749A32'; 'ECF00000.SES.back'='B92C5EF47DC3F2915CC07043537BD88F749D4A2DA57169EDC9649CF9ACC30D6F'; 'S12MSG05.s12.back'='0AC0A6082993C4163AAFB8C01B5C3B6673EA07DBC178AAB714AF5E47EB926DFE'}
$D=@{}; foreach($k in $Data.Keys){ $p=[IO.Path]::Combine($here,'data',$k)
  if(-not (Test-Path -LiteralPath $p)){ Die "data\$k 가 없습니다. 압축을 모두 풀고 실행해 주세요." 9 }
  $D[$k]=[IO.File]::ReadAllBytes($p); if((HashB $D[$k]) -ne $Data[$k]){ Die "data\$k 가 손상됐습니다. 압축을 다시 풀어 주세요." 9 } }
# Old = 와룡 원본의 해시(이것만 받는다), New = 만든 뒤의 해시
$Files=@(
  @{Rel='PK\event\ECF00000.SEH'; Delta='ECF00000.SEH.delta'; Old='E09BA158DC6E0F1C8DE99DD9BB09A1312C363A0EEDF272C8D0AE623D52CA567E'; New='7F9642B149B25A8755469B43D5DC39AC20C9780BEA792499043903F9AE6FD342'; Rev='ECF00000.SEH.back'},
  @{Rel='PK\event\ECF00000.SES'; Delta='ECF00000.SES.delta'; Old='8B369D51B6A8CE48C5BBDAF14218B5381E4C4C1FEF01685A22288B9A301F570C'; New='8D67A84778F9FC4B18EFA86501B7AF2BEA71560FF57C5D0163EDA98FBC99E61B'; Rev='ECF00000.SES.back'},
  @{Rel='PK\Msg\S12MSG05.s12'; Delta='S12MSG05.s12.delta'; Old='A76540BDEAC17F646DC06AB24157F3A194A3F2EDFC858AD8A53C218B29B973F3'; New='E2B5A9F29FD3AD02CC023B3C997B0B32697E3BF5A2D68426E73B68BB63D385A2'; Rev='S12MSG05.s12.back'}
)
# 바뀐 부분 자료로 새 파일 만들기: 개수, (원본에서 가져올 자리 또는 -1, 길이)들, 새로 넣을 바이트
function Build([byte[]]$o,[byte[]]$d){
  $n=[BitConverter]::ToInt32($d,0); $len=0; for($i=0;$i -lt $n;$i++){ $len+=[BitConverter]::ToInt32($d,8+8*$i) }
  $r=New-Object byte[] $len; $at=0; $lit=4+8*$n
  for($i=0;$i -lt $n;$i++){ $src=[BitConverter]::ToInt32($d,4+8*$i); $c=[BitConverter]::ToInt32($d,8+8*$i)
    if($src -lt 0){ [Array]::Copy($d,$lit,$r,$at,$c); $lit+=$c }else{ [Array]::Copy($o,$src,$r,$at,$c) }; $at+=$c }
  return ,$r
}
# 무장패치가 들어 있는지: 얼굴 자료(v1.0.x 공통) 또는 Scenario1.dat(v1.0.1 / v1.0.0)
$MJ_KAO='09F44042E5A058D3F02CCE00CC0AC911F3A4C1041178648989F3424C0371C60C'
$MJ_SC1=@('A987CCE632EC788E74B0003F07038ADB2A513334AEFA5EAF51FD5A1806B27EF7','B562B04D31CCEE0C750BEB367B14284E5427CFA225CE2DDA50218A4AA1E9C1C1')
function HasMujang{ ((State ([IO.Path]::Combine($gdir,'Data','KAODATA.S12'))) -eq $MJ_KAO) -or ($MJ_SC1 -contains (State ([IO.Path]::Combine($gdir,'PK','Scenario','Scenario1.dat')))) }
# ---- exe 에서 쓰는 자리 ----
$BASEVA=0x3756d000; $BASEIMG=0x3716cbf2
$MEET=0x3080b0; $MEET0=[byte[]](0xe8,0xbb,0xa9,0xcf,0xff)                       # 수행 장면 뒤
$ASK=0x7858;    $ASK0=[byte[]](0xe8,0xf3,0xdd,0xff,0xff); $ASK1=[byte[]](0xe8,0xf3,0xc7,0x9f,0x01)   # 발탁 소문이 날 때
$CAVEAT=0x1a04050; $cave=$D['ask.bin']; $zero=New-Object byte[] $cave.Length
function Section([int64]$va){   # 놓이는 자리에 맞춰 주소를 옮긴 구역
  $s=[byte[]]$D['section.bin'].Clone(); $R=$D["reloc.bin"]; $mv=$va-$BASEVA
  for($i=0;$i -lt $R.Length;$i+=4){ $o=[BitConverter]::ToInt32($R,$i); $g=1; if($o -lt 0){ $o=-$o; $g=-1 }; Put $s $o (([int64](U32 $s $o)+$g*$mv) -band 0xffffffffL) }
  return ,$s
}
$Earlier=@('A65D480372312954A2172E7ECA597D7977473CCB4164949FACD50C18CED663AA','E340A034C3C14A07A0088DBC5738770F6994580368DA4ED8B64AB331E671DD72')   # 1·2판이 끈 뒤 남긴 구역
# exe 를 읽어 지금 상태를 알아낸다. Sec: none(없음) / mine(이 판과 같음) / earlier(옛 판이 남김) / other
function Look([byte[]]$b){
  $h=[BitConverter]::ToInt32($b,0x3c)
  if($b.Length -lt 0x1f66000 -or ($b.Length%512) -ne 0 -or $h -lt 0x40 -or $h -gt 0x200 -or (U32 $b $h) -ne 0x4550){ return $null }
  $n=[BitConverter]::ToUInt16($b,$h+6); $tab=$h+24+[BitConverter]::ToUInt16($b,$h+20); if($n -lt 6 -or $tab+40*$n -gt 0x400){ return $null }
  $r=@{Pe=$h;N=$n;Tab=$tab;Sec='none';Row=0;Rva=0;Raw=0;Last=$false}
  for($i=6;$i -lt $n;$i++){ $q=$tab+40*$i
    if([Text.Encoding]::ASCII.GetString($b,$q,8) -ne ".femevt`0"){ continue }
    $r.Row=$q; $r.Rva=U32 $b ($q+12); $r.Raw=U32 $b ($q+20); $sz=U32 $b ($q+16); $r.Last=(($i -eq $n-1) -and ($r.Raw+$sz -eq $b.Length)); $r.Sec='other'
    if($sz -eq 4096 -and $r.Raw+$sz -le $b.Length){ $x=New-Object byte[] 4096; [Array]::Copy($b,$r.Raw,$x,0,4096); $hx=HashB $x
      if($hx -eq (HashB (Section ($r.Rva+0x400000)))){ $r.Sec='mine' }elseif($Earlier -contains $hx){ $r.Sec='earlier' } } }
  $r.Meet= if(Same $b $MEET $MEET0){'off'}elseif($r.Sec -ne 'none' -and $b[$MEET] -eq 0xe8 -and [BitConverter]::ToInt32($b,$MEET+1) -eq ($r.Rva+0x400000-0x708cb5)){'on'}else{'other'}
  $r.Ask= if((Same $b $ASK $ASK0) -and (Same $b $CAVEAT $zero)){'off'}elseif((Same $b $ASK $ASK1) -and (Same $b $CAVEAT $cave)){'on'}else{'other'}
  return $r
}
# ---- 일기토 등용 패치(v1.0)의 구역 .duelrec ----
# 그 구역이 이 패치의 구역 뒤에 있으면, 끌 때 앞으로 당겨 빈 구역이 남지 않게 한다. 확률 같은 설정 값은 그대로 둔다.
$DSEC=0x3000; $DVS=0x12000; $DCODE='5D75F0B0A4D07447BE0A08F4877E08669DBB2E598815D140FA80BBA575AC0E83'   # 설정 칸을 0 으로 놓은 구역의 해시
$DH=@(@{Off=0x3080c9; Rel=0x36e64332; Old=[byte[]](0xe8,0xf2,0x6f,0x01,0x00); New=[byte[]](0xe8,0,0,0,0)},
      @{Off=0x42640; Rel=0x3712a2be; Old=[byte[]](0x55,0x8b,0xec,0x53,0x8b,0x5d,0x0c); New=[byte[]](0xe9,0,0,0,0,0x90,0x90)})
function MoveDuel([byte[]]$s,[int64]$mv){ $R=$D['duel_reloc.bin']
  for($i=0;$i -lt $R.Length;$i+=4){ $o=[BitConverter]::ToInt32($R,$i); $g=1; if($o -lt 0){ $o=-$o; $g=-1 }; Put $s $o (([int64](U32 $s $o)+$g*$mv) -band 0xffffffffL) } }
function DuelHooks([int64]$rva){ foreach($h in $DH){ $x=[byte[]]$h.New.Clone(); Put $x 1 (([int64]$h.Rel+$rva+0x400000-$BASEVA) -band 0xffffffffL); ,$x } }
# 구역 표의 줄 $q 가 일기토 등용 v1.0 이면 on(켜짐) / off(끄고 빈 구역만 남음), 아니면 other
function DuelAt([byte[]]$b,[int]$q){
  if([Text.Encoding]::ASCII.GetString($b,$q,8) -ne '.duelrec' -or (U32 $b ($q+8)) -ne $DVS -or (U32 $b ($q+16)) -ne $DSEC){ return 'other' }
  $rva=[int64](U32 $b ($q+12)); $raw=U32 $b ($q+20); if($raw+$DSEC -gt $b.Length){ return 'other' }
  $x=New-Object byte[] $DSEC; [Array]::Copy($b,$raw,$x,0,$DSEC); MoveDuel $x ($BASEVA-$rva-0x400000); [Array]::Clear($x,0x2508,20)
  if((HashB $x) -ne $DCODE){ return 'other' }
  $w=@(DuelHooks $rva); $on=$true; $off=$true
  for($i=0;$i -lt 2;$i++){ if(-not (Same $b $DH[$i].Off $w[$i])){ $on=$false }; if(-not (Same $b $DH[$i].Off $DH[$i].Old)){ $off=$false } }
  if($on){ 'on' }elseif($off){ 'off' }else{ 'other' }
}
# 구역 표의 마지막 줄과 파일 끝의 그 구역을 없앤다
function DropLast([byte[]]$b,[int]$pe,[int]$tab){
  $n=[BitConverter]::ToUInt16($b,$pe+6); $q=$tab+40*($n-1); $raw=U32 $b ($q+20)
  $z=New-Object byte[] $raw; [Array]::Copy($b,0,$z,0,$raw); [Array]::Clear($z,$q,40); $z[$pe+6]=[byte]($n-1); $q-=40
  if($n -eq 7){ Put $z ($pe+80) $BASEIMG }else{ Put $z ($pe+80) (Up ((U32 $z ($q+12))+[Math]::Max((U32 $z ($q+8)),(U32 $z ($q+16))))) }
  return ,$z
}
function WriteSafe($path,[byte[]]$b){ $tmp=$path+'.evtmp'; [IO.File]::WriteAllBytes($tmp,$b); if((Hash $tmp) -ne (HashB $b)){ Remove-Item -LiteralPath $tmp -Force; throw "쓰기 확인 실패: $path" }; Move-Item -LiteralPath $tmp -Destination $path -Force }
$bk=Join-Path $here 'backup'; $state=Join-Path $bk 'state.txt'
$T=@([IO.Path]::Combine($gdir,$name)); foreach($f in $Files){ $T+=[IO.Path]::Combine($gdir,$f.Rel.Replace("\",[string][IO.Path]::DirectorySeparatorChar)) }
function Back($i,$was){ if($was -eq 'NONE'){ if(Test-Path -LiteralPath $T[$i]){ Remove-Item -LiteralPath $T[$i] -Force } }else{ WriteSafe $T[$i] ([IO.File]::ReadAllBytes((Join-Path $bk "$i.bak"))) } }
foreach($p in $T){ if((Test-Path -LiteralPath $p) -and (Get-Item -LiteralPath $p).IsReadOnly){ Die "읽기 전용 파일이 있습니다: $p" 8 } }

# 이 폴더에 켠 기록은 있는데 게임은 켜기 전 그대로면(스팀 파일 확인, 게임 다시 설치 등) 그 기록은 옛것이다
function Stale{ $x=Look ([IO.File]::ReadAllBytes($T[0])); if($null -eq $x -or $x.Meet -ne 'off' -or $x.Ask -ne 'off'){ return $false }
  for($i=0;$i -lt 3;$i++){ if((State $T[$i+1]) -ne $Files[$i].Old){ return $false } }; return $true }
# 켠 기록이 없는데 이 판의 것이 그대로 들어 있으면(폴더를 지웠거나 다른 폴더에서 켬) 여기서 이어받을 수 있다: 원본은 넣은 파일과 data\*.back 으로 만든다
function Mine($m){ if($null -eq $m -or $m.Meet -ne 'on' -or $m.Sec -ne 'mine' -or $m.Ask -ne 'on'){ return $false }; for($i=0;$i -lt 3;$i++){ if((State $T[$i+1]) -ne $Files[$i].New){ return $false } }; return $true }
function Adopt{ if(-not (Test-Path -LiteralPath $bk)){ New-Item -ItemType Directory -Path $bk | Out-Null }
  $l=@('-','','','','NONE','','','')   # 첫 줄 '-': exe 는 통째로 되돌리지 않고 이 패치가 바꾼 곳만 되돌린다
  for($i=0;$i -lt 3;$i++){ $x=Build ([IO.File]::ReadAllBytes($T[$i+1])) $D[$Files[$i].Rev]; if((HashB $x) -ne $Files[$i].Old){ Die ('원본을 되살리지 못했습니다: '+$Files[$i].Rel) 5 }
    WriteSafe (Join-Path $bk "$($i+1).bak") $x; $l[$i+1]=$Files[$i].New; $l[$i+5]=$Files[$i].Old }
  [IO.File]::WriteAllLines($state,[string[]]$l) }
if($Mode -eq 'Status'){   # 바꾸지 않고 상태만 알림(덕왕패치 창과 같은 형식)
  $m=Look ([IO.File]::ReadAllBytes($T[0])); $o=0; $n=0; $other=''
  for($i=0;$i -lt 3;$i++){ $x=State $T[$i+1]; if($x -eq $Files[$i].Old){ $o++ }elseif($x -eq $Files[$i].New){ $n++ }else{ $other=$Files[$i].Rel } }
  if($null -eq $m){ 'STATE lock 지원하는 와룡패치 실행 파일이 아닙니다' }
  elseif($m.Meet -eq 'on'){
    if($n -eq 3 -and $m.Sec -eq 'mine' -and $m.Ask -eq 'on'){ 'STATE on' }
    elseif((Test-Path -LiteralPath $state) -and $m.Sec -eq 'mine' -and $m.Ask -eq 'on' -and $other){ "STATE lockon 넣은 뒤에 다른 모드가 $other 를 바꿔서 뺄 수 없습니다. 그 모드를 먼저 뺀 뒤 다시 해 주세요" }
    else{ 'STATE lockon 다른 폴더에서 켠 이벤트 패치가 들어 있습니다. 그 폴더의 끄기를 먼저 실행해 주세요' } }
  elseif($m.Meet -ne 'off' -or $m.Ask -ne 'off' -or $m.Sec -eq 'other'){ 'STATE lock 실행 파일의 그 자리를 다른 패치가 쓰고 있어 손대지 않습니다' }
  elseif($o -ne 3){ if($other){ "STATE lock $other 를 다른 패치가 바꿔서 손대지 않습니다" }else{ 'STATE lock 이벤트 파일이 일부만 바뀌어 있어 손대지 않습니다' } }
  else{ 'STATE off' }
  exit 0
}
if((Test-Path -LiteralPath $state) -and (Stale)){ Remove-Item -LiteralPath $state }
if($Mode -eq 'Off'){
  if(-not (Test-Path -LiteralPath $state) -and (Mine (Look ([IO.File]::ReadAllBytes($T[0]))))){ Adopt }
  if(-not (Test-Path -LiteralPath $state)){ Write-Host '이 폴더의 패치는 켜져 있지 않습니다. 바꾼 것이 없습니다.'; exit 0 }
  $s=@(Get-Content -LiteralPath $state)
  if($s.Count -ne 8){ Die '백업 목록이 손상됐습니다.' 5 }
  for($i=1;$i -lt 4;$i++){ if((State $T[$i]) -ne $s[$i]){ Die ('켠 뒤에 다른 것이 바꾼 파일이 있습니다: '+$T[$i]) 3 } }
  for($i=0;$i -lt 4;$i++){ if($s[$i+4] -ne 'NONE' -and (State (Join-Path $bk "$i.bak")) -ne $s[$i+4]){ Die '백업이 손상됐습니다.' 5 } }
  if((State $T[0]) -eq $s[0]){ $Y=[IO.File]::ReadAllBytes((Join-Path $bk '0.bak')); $note='모든 파일이 켜기 전으로 돌아왔습니다.' }
  else{
    $Y=[IO.File]::ReadAllBytes($T[0]); $m=Look $Y
    if($null -eq $m -or $m.Sec -ne 'mine' -or $m.Meet -ne 'on' -or $m.Ask -ne 'on'){ Die 'exe 에서 이 묶음이 쓰는 자리를 다른 것이 바꿨습니다.' 3 }
    [Array]::Copy($MEET0,0,$Y,$MEET,5); [Array]::Copy($ASK0,0,$Y,$ASK,5); [Array]::Copy($zero,0,$Y,$CAVEAT,$zero.Length); $note='exe 는 이 묶음이 바꾼 곳만 되돌리고 다른 패치는 남겼습니다.'
    if(-not $m.Last){   # 뒤에 일기토 등용의 구역 하나만 있으면 이 패치의 구역 자리로 당긴다
      $q=$m.Row+40; $ds='other'
      if($q -eq $m.Tab+40*($m.N-1) -and (U32 $Y ($q+12)) -eq $m.Rva+4096 -and (U32 $Y ($q+20)) -eq $m.Raw+4096 -and $m.Raw+4096+$DSEC -eq $Y.Length){ $ds=DuelAt $Y $q }
      if($ds -eq 'off'){ $Y=DropLast $Y $m.Pe $m.Tab; $m.Last=$true }
      elseif($ds -eq 'on'){
        $x=New-Object byte[] $DSEC; [Array]::Copy($Y,$m.Raw+4096,$x,0,$DSEC); MoveDuel $x (-4096); $w=@(DuelHooks $m.Rva)
        $Z=New-Object byte[] ($Y.Length-4096); [Array]::Copy($Y,0,$Z,0,$m.Raw); [Array]::Copy($x,0,$Z,$m.Raw,$DSEC)
        [Array]::Copy($Y,$q,$Z,$m.Row,40); [Array]::Clear($Z,$q,40); Put $Z ($m.Row+12) $m.Rva; Put $Z ($m.Row+20) $m.Raw
        $Z[$m.Pe+6]=[byte]($m.N-1); Put $Z ($m.Pe+80) ($m.Rva+$DVS); for($i=0;$i -lt 2;$i++){ [Array]::Copy($w[$i],0,$Z,$DH[$i].Off,$w[$i].Length) }
        if((DuelAt $Z $m.Row) -ne 'on'){ Die '일기토 등용의 자리를 옮겨 보니 값이 다릅니다.' 5 }
        $Y=$Z
      }else{ $note+=' 뒤에 붙은 다른 패치 때문에 실행 파일 끝에 쓰지 않는 구역이 남았습니다.' }
    }
    if($m.Last){ $Y=DropLast $Y $m.Pe $m.Tab
      # 이 패치보다 먼저 켠 일기토 등용을 먼저 껐다면 그 빈 구역도 치운다
      $n=[BitConverter]::ToUInt16($Y,$m.Pe+6); $q=$m.Tab+40*($n-1)
      if($n -gt 6 -and (U32 $Y ($q+20))+$DSEC -eq $Y.Length -and (DuelAt $Y $q) -eq 'off'){ $Y=DropLast $Y $m.Pe $m.Tab } }
  }
  WriteSafe $T[0] $Y; for($i=1;$i -lt 4;$i++){ Back $i $s[$i+4] }
  for($i=1;$i -lt 4;$i++){ if((State $T[$i]) -ne $s[$i+4]){ throw '되돌린 파일이 백업과 다릅니다. 다시 실행해 주세요.' } }
  Remove-Item -LiteralPath $state
  Write-Host ('껐습니다. '+$note) -ForegroundColor Green; exit 0
}
if(Test-Path -LiteralPath $state){ Write-Host '이미 켜져 있습니다. 바꾼 것이 없습니다.'; exit 0 }
if(-not (Test-Path -LiteralPath $T[0])){ Die "$name 가 없습니다." 3 }
$E=[IO.File]::ReadAllBytes($T[0]); $m=Look $E
if($null -eq $m){ Die '지원하는 와룡패치 실행 파일이 아닙니다.' 3 }
if($m.Meet -eq 'on'){ Die '다른 판의 이벤트 합본이 켜져 있습니다. 그 폴더의 끄기 bat(EventAll_Off.bat 이나 EventPatch_Off.bat)을 먼저 실행해 주세요.' 3 }
if($m.Meet -ne 'off' -or $m.Ask -ne 'off' -or $m.Sec -eq 'other'){ Die 'exe 에서 이 묶음이 쓰는 자리를 다른 패치가 쓰고 있습니다.' 3 }
if(-not (HasMujang)){ Die '무장패치(추가 무장 413명)가 필요한데, 들어 있지 않거나 꺼져 있습니다. 무장 413명 추가를 먼저 넣어 주세요.' 6 }
$Made=@()
for($i=0;$i -lt 3;$i++){ if((State $T[$i+1]) -ne $Files[$i].Old){ Die ('와룡패치 원본과 다른 파일이 있습니다: '+$T[$i+1]+' (다른 이벤트 패치를 쓰고 있다면 먼저 꺼 주세요.)') 3 }
  $x=Build ([IO.File]::ReadAllBytes($T[$i+1])) $D[$Files[$i].Delta]; if((HashB $x) -ne $Files[$i].New){ Die ('새 파일을 만들었는데 값이 다릅니다: '+$Files[$i].Rel) 5 }; $Made+=,$x }
if($m.Sec -eq 'none'){
  $slot=$m.Tab+40*$m.N; if($m.N -gt 8 -or $slot+40 -gt 0x400 -or -not (Same $E $slot (New-Object byte[] 40))){ Die 'exe 에 더 넣을 자리가 없습니다.' 3 }
  $q=$slot-40; $rva=Up ((U32 $E ($q+12))+[Math]::Max((U32 $E ($q+8)),(U32 $E ($q+16)))); $raw=$E.Length
  $N=New-Object byte[] ($raw+4096); [Array]::Copy($E,0,$N,0,$raw)
  $x=[Text.Encoding]::ASCII.GetBytes('.femevt'); [Array]::Copy($x,0,$N,$slot,7)
  Put $N ($slot+8) 4096; Put $N ($slot+12) $rva; Put $N ($slot+16) 4096; Put $N ($slot+20) $raw; Put $N ($slot+36) 0x60000020; $N[$m.Pe+6]=[byte]($m.N+1); Put $N ($m.Pe+80) ($rva+4096)
}else{ $rva=$m.Rva; $raw=$m.Raw; $N=[byte[]]$E.Clone() }
$sec=Section ([int64]$rva+0x400000); [Array]::Copy($sec,0,$N,$raw,4096)
$x=[BitConverter]::GetBytes([int32]($rva+0x400000-0x708cb5)); $N[$MEET]=0xe8; [Array]::Copy($x,0,$N,$MEET+1,4)
[Array]::Copy($ASK1,0,$N,$ASK,5); [Array]::Copy($cave,0,$N,$CAVEAT,$cave.Length)
$m=Look $N; if($m.Sec -ne 'mine' -or $m.Meet -ne 'on' -or $m.Ask -ne 'on'){ Die '만든 exe 를 다시 읽어 보니 다릅니다.' 5 }
if(-not (Test-Path -LiteralPath $bk)){ New-Item -ItemType Directory -Path $bk | Out-Null }
$old=@(); for($i=0;$i -lt 4;$i++){ $x=State $T[$i]; if($x -ne 'NONE'){ $b=Join-Path $bk "$i.bak"; Copy-Item -LiteralPath $T[$i] -Destination $b -Force; if((Hash $b) -ne $x){ Die '백업에 실패했습니다.' 5 } }; $old+=$x }
try{
  WriteSafe $T[0] $N; for($i=0;$i -lt 3;$i++){ WriteSafe $T[$i+1] $Made[$i] }
  $new=@(); foreach($p in $T){ $new+=(State $p) }; Set-Content -LiteralPath $state -Value ($new+$old) -Encoding ASCII
}catch{ Write-Host ('넣다가 실패해서 되돌립니다: '+$_) -ForegroundColor Red; for($i=0;$i -lt 4;$i++){ Back $i $old[$i] }; exit 5 }
Write-Host '켰습니다.' -ForegroundColor Green
if(-not (Test-Path -LiteralPath ([IO.Path]::Combine($gdir,'PK','Scenario','Scenario27.dat')))){ Write-Host '이제 시나리오 모음에서 27번 「동오멸망전」을 넣어 주세요. 이벤트는 그 시나리오에서만 나옵니다.' }
exit 0
