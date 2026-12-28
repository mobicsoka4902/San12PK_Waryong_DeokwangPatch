# 삼국지12 PK 와룡 덕왕패치 — 입체 전략 지도 · 사계절 · 지도 확대 (바탕: 시골아조씨 님의 용주패치 v1.6.19)
# -Mode On|Off|Status [-Game "게임 폴더"]. 바꾸는 파일: San12PK CostModZ.exe 하나 (아래 자리들 + 맨 뒤 구역 .dwmap)
#   덕왕패치에서 바꾼 것: 날씨가 부대의 기동·시야를 바꾸던 것을 뺌, 확대를 함께 켬, 출진 표식과 함께 쓰게 함, 눈이 드문 네 도시의 전장은 눈 없는 색, 새 전장의 물 색
#   이벤트·일기토도 실행 파일 끝에 구역을 붙이므로 이것을 가장 나중에 켜고 가장 먼저 끈다
param([Parameter(Mandatory=$true)][ValidateSet('On','Off','Status')][string]$Mode,[string]$Game)
$ErrorActionPreference='Stop'
trap { Write-Host ('오류: '+$_) -ForegroundColor Red; exit 1 }
$here=Split-Path -Parent $MyInvocation.MyCommand.Path; $name='San12PK CostModZ.exe'
if(-not $Game){ $Game='D:\Program Files (x86)\Steam\steamapps\common\San12WPK' }
$exe=[IO.Path]::Combine($Game,$name)
function Die($m,$c){ Write-Host ('멈춤: '+$m+' 아무것도 바꾸지 않았습니다.') -ForegroundColor Yellow; exit $c }
function HashB([byte[]]$b,[int]$o=0,[int]$n=-1){ if($n -lt 0){ $n=$b.Length }; $h=[Security.Cryptography.SHA256]::Create(); [BitConverter]::ToString($h.ComputeHash($b,$o,$n)).Replace('-','') }
function U32([byte[]]$b,[int64]$o){ [int64][BitConverter]::ToUInt32($b,$o) }
function Put([byte[]]$b,[int64]$o,[int64]$v){ $x=[BitConverter]::GetBytes([uint32]($v -band 0xffffffffL)); [Array]::Copy($x,0,$b,$o,4) }
function Hex([string]$s){ $b=New-Object byte[] ($s.Length/2); for($i=0;$i -lt $b.Length;$i++){ $b[$i]=[Convert]::ToByte($s.Substring(2*$i,2),16) }; return ,$b }
function Same([byte[]]$b,[int64]$o,[byte[]]$w){ if($o+$w.Length -gt $b.Length){ return $false }; for($i=0;$i -lt $w.Length;$i++){ if($b[$o+$i] -ne $w[$i]){ return $false } }; $true }
function Up([int64]$v){ ($v+0xfff) -band 0xfffff000L }
if(-not (Test-Path -LiteralPath $exe)){ Die "$name 가 없습니다. -Game 으로 게임 폴더를 알려 주세요." 2 }
$SZ=0x1a30000; $VS=0x3a04000; $BASEVA=0x3756d000L; $BASEIMG=0x3716cbf2; $TAG='.dwmap'
# 자리: Kind e8 부르기 / e9 넘어가기(뒤는 90 으로 채움) / ptr 주소 / raw 그대로, To = 구역 안 자리
$SITES=@(
  @{Off=0x2f8b51;Va=0x6f9751;Kind='e8';To=0x0;Old='e84aa06a01';New=''},
  @{Off=0x2f8133;Va=0x6f8d33;Kind='e8';To=0xa80;Old='8b0689485c';New=''},
  @{Off=0x2f8d70;Va=0x6f9970;Kind='e8';To=0xab0;Old='8b8f1c0f000089595c';New=''},
  @{Off=0x2f8c01;Va=0x6f9801;Kind='e8';To=0xaf0;Old='e83ac16801';New=''},
  @{Off=0x198c8d6;Va=0x1d8d4d6;Kind='e9';To=0x1a2f000;Old='85c9740583';New=''},
  @{Off=0x2f66f6;Va=0x6f72f6;Kind='e8';To=0x1c10;Old='e885546901';New=''},
  @{Off=0x2f77cd;Va=0x6f83cd;Kind='e8';To=0x1a90;Old='e84e6ee5ff';New=''},
  @{Off=0x30eb8;Va=0x431ab8;Kind='e8';To=0x1a2f009;Old='8d8d9cfdffff';New=''},
  @{Off=0x37f66;Va=0x438b66;Kind='e8';To=0x1a2f018;Old='e835ac9601';New=''},
  @{Off=0x1b439b0;Va=0x1f451b0;Kind='raw';To=0;Old='8306000073000000010000000100000006050000c700000001000000010000009a040000ca0000000100000001000000c6040000270100000100000001000000480400008c0100000100000001000000d0030000510100000100000001000000b6040000640100000100000001000000240500005e0100000100000001000000800500000402000001000000010000001c050000f70100000100000001000000bf040000a7010000010000000100000059040000dd010000010000000100000034040000190200000100000001000000a5040000520200000100000001000000b3030000fc0100000100000001000000';New='8306000073000000010000000100000006050000b500000001000000010000009a040000b50000000100000001000000c60400000f010000010000000100000048040000730100000100000001000000d0030000510100000100000001000000b6040000690100000100000001000000240500005e0100000100000001000000810500000402000001000000010000001b050000020200000100000001000000bf040000c3010000010000000100000059040000cc010000010000000100000034040000260200000100000001000000a5040000520200000100000001000000b3030000ce0100000100000001000000'},
  @{Off=0x1b43aa0;Va=0x1f452a0;Kind='raw';To=0;Old='e402000002020000010000000100000028020000f30100000100000001000000e1010000870100000100000001000000110500005e0200000100000001000000f1040000b102000001000000010000007c050000870200000100000001000000f30500007302000001000000010000000a060000bc0200000100000001000000b5040000010300000100000001000000bb030000340200000100000001000000000400006f0200000100000001000000a60300007c02000001000000010000004c040000b402000001000000010000003a030000650200000100000001000000c5030000c30200000100000001000000';New='e402000002020000010000000100000023020000f30100000100000001000000e1010000870100000100000001000000110500005c0200000100000001000000f1040000b602000001000000010000007c050000870200000100000001000000f30500006b02000001000000010000000a060000c40200000100000001000000b5040000100300000100000001000000bb030000280200000100000001000000010400008002000001000000010000009b03000082020000010000000100000055040000bf02000001000000010000003a0300005c0200000100000001000000cd030000dc0200000100000001000000'},
  @{Off=0x1b43b90;Va=0x1f45390;Kind='raw';To=0;Old='1a040000390300000100000001000000830300000e0300000100000001000000300400009e03000001000000010000009903000087030000010000000100000014030000ad0200000100000001000000720200003c0200000100000001000000fa01000089020000010000000100000063020000f90200000100000001000000d3010000e80200000100000001000000cb010000700300000100000001000000';New='1a0400003903000001000000010000007b0300002a0300000100000001000000300400009e03000001000000010000009903000087030000010000000100000014030000b60200000100000001000000770200003c0200000100000001000000fa01000089020000010000000100000063020000f90200000100000001000000d3010000e80200000100000001000000cb010000700300000100000001000000'},
  @{Off=0x198e1b3;Va=0x1d8edb3;Kind='e8';To=0x1c20;Old='e8888cffff';New=''},
  @{Off=0x1a6f9d4;Va=0x1e707d4;Kind='ptr';To=0x10280;Old='90c8d801';New=''},
  @{Off=0x198c914;Va=0x1d8d514;Kind='raw';To=0;Old='cc';New='01'},
  @{Off=0x198b377;Va=0x1d8bf77;Kind='e8';To=0x1a2df66;Old='e854fdffff';New=''},
  @{Off=0x2fa53b;Va=0x6fb13b;Kind='e8';To=0x1a2e349;Old='e820dcffff';New=''},
  @{Off=0x2fa5fb;Va=0x6fb1fb;Kind='e8';To=0x1a2e397;Old='e88076fcff';New=''},
  @{Off=0x2fa665;Va=0x6fb265;Kind='e8';To=0x1a2e397;Old='e81676fcff';New=''},
  @{Off=0x2fa6bf;Va=0x6fb2bf;Kind='e8';To=0x1a2e397;Old='e8bc75fcff';New=''}
)
$NEED=@(
  @{Off=0x192d80;Old='8b881c153100'},
  @{Off=0x2f6e2a;Old='8988'},
  @{Off=0x2f6e2c;Old='d808b403'},
  @{Off=0x198c8d6;Old='85c9740583c1e0eb0233c95785c074058d78e0eb0233ff3bcf74215685c9741b8b412885c074058d70e0eb0233f68b118b422cffd08bce3bf775e15e5fc3'}
)
foreach($s in $SITES){ $s.O=Hex $s.Old; if($s.Kind -eq 'raw'){ $s.W=Hex $s.New } }
foreach($s in $NEED){ $s.O=Hex $s.Old }
function NewBytes($s,[int64]$base){ if($s.Kind -eq 'raw'){ return ,$s.W }
  $b=New-Object byte[] $s.O.Length; if($s.Kind -eq 'ptr'){ Put $b 0 ($base+$s.To); return ,$b }
  for($i=5;$i -lt $b.Length;$i++){ $b[$i]=0x90 }; $b[0]=[Convert]::ToByte($s.Kind,16); Put $b 1 ($base+$s.To-$s.Va-5); return ,$b }
$script:R0=$null
function LoadData{
  $fs=[IO.Path]::Combine($here,'data','section.bin.z'); $fr=[IO.Path]::Combine($here,'data','reloc.bin')
  foreach($p in $fs,$fr){ if(-not (Test-Path -LiteralPath $p)){ throw 'data 폴더의 파일이 없습니다. 묶음을 다시 받아 새 폴더에 풀어 주세요.' } }
  $z=[IO.File]::ReadAllBytes($fs); $script:R0=[IO.File]::ReadAllBytes($fr)
  if((HashB $z) -ne '055ABDDFD5CCAA885264D6D61F047A6B284EE669F64A9DF8B0D071A6AB09839F' -or (HashB $R0) -ne '8DC33FA557C061232962648E1D84583D0D9D20D4104307997AE7FD9FEA478F0B'){ throw 'data 폴더의 파일이 손상됐습니다. 묶음을 다시 받아 새 폴더에 풀어 주세요.' }
  $script:S0=New-Object byte[] $SZ; $m=New-Object IO.MemoryStream (,$z); $d=New-Object IO.Compression.DeflateStream ($m,[IO.Compression.CompressionMode]::Decompress)
  $at=0; while($at -lt $SZ){ $k=$d.Read($script:S0,$at,$SZ-$at); if($k -le 0){ break }; $at+=$k }; $d.Dispose()
  if((HashB $script:S0) -ne '0F93B93C465D1FB6B51FAF841D5247003ACFA17A8E4709414CAB547987E3A6FD'){ throw 'data 폴더의 파일을 풀지 못했습니다.' }
}
function Section([int64]$base){ if($null -eq $script:R0){ LoadData }; $s=[byte[]]$script:S0.Clone(); $mv=$base-$BASEVA; if($mv -eq 0){ return ,$s }
  for($i=0;$i -lt $R0.Length;$i+=4){ $o=[BitConverter]::ToInt32($R0,$i); $g=1; if($o -lt 0){ $o=-$o; $g=-1 }; Put $s $o ((U32 $s $o)+$g*$mv) }
  return ,$s }
# Sec: none / mine(이 판과 같음) / other(이름은 같은데 내용이 다름)
function Look([byte[]]$b){
  if($b.Length -lt 0x1f66000 -or ($b.Length%512) -ne 0){ return $null }
  $h=[BitConverter]::ToInt32($b,0x3c); if($h -lt 0x40 -or $h -gt 0x200 -or (U32 $b $h) -ne 0x4550){ return $null }
  $n=[BitConverter]::ToUInt16($b,$h+6); $tab=$h+24+[BitConverter]::ToUInt16($b,$h+20); if($n -lt 6 -or $tab+40*$n -gt 0x400){ return $null }
  $r=@{Pe=$h;N=$n;Tab=$tab;Sec='none';Row=0;Rva=0L;Raw=0L;Last=$false;Site='other';Need=$true}
  for($i=6;$i -lt $n;$i++){ $q=$tab+40*$i; if([Text.Encoding]::ASCII.GetString($b,$q,8) -ne ($TAG+"`0`0")){ continue }
    $r.Row=$q; $r.Rva=U32 $b ($q+12); $r.Raw=U32 $b ($q+20); $len=U32 $b ($q+16); $r.Sec='other'; $r.Last=(($i -eq $n-1) -and ($r.Raw+$len -eq $b.Length))
    if($len -eq $SZ -and (U32 $b ($q+8)) -eq $VS -and $r.Raw+$len -le $b.Length){ if((HashB $b $r.Raw $SZ) -eq (HashB (Section ($r.Rva+0x400000)))){ $r.Sec='mine' } } }
  $on=0;$off=0
  foreach($s in $SITES){ if(Same $b $s.Off $s.O){ $off++ }elseif($r.Sec -eq 'mine' -and (Same $b $s.Off (NewBytes $s ($r.Rva+0x400000)))){ $on++ } }
  if($on -eq $SITES.Count){ $r.Site='on' }elseif($off -eq $SITES.Count){ $r.Site='off' }
  foreach($s in $NEED){ if(-not (Same $b $s.Off $s.O)){ $r.Need=$false } }
  return $r }
# ---- 일기토 등용 패치(v1.0)의 구역 .duelrec: 입체 지도를 켠 뒤에 단독판으로 켜면 우리 구역 뒤에 붙는다. 끌 때 앞으로 당겨 27MB 짜리 빈 구역이 남지 않게 한다. 확률 같은 설정 값은 그대로 둔다 ----
$DSEC=0x3000; $DVS=0x12000; $DCODE='5D75F0B0A4D07447BE0A08F4877E08669DBB2E598815D140FA80BBA575AC0E83'   # 설정 칸을 0 으로 놓은 구역의 해시
$DH=@(@{Off=0x3080c9;Rel=0x36e64332;Old=(Hex 'e8f26f0100');New=(Hex 'e800000000')},@{Off=0x42640;Rel=0x3712a2be;Old=(Hex '558bec538b5d0c');New=(Hex 'e9000000009090')})
function MoveDuel([byte[]]$s,[int64]$mv){ $f=[IO.Path]::Combine($here,'data','duel_reloc.bin'); if(-not (Test-Path -LiteralPath $f)){ throw 'data\duel_reloc.bin 이 없습니다. 묶음을 다시 받아 새 폴더에 풀어 주세요.' }
  $R=[IO.File]::ReadAllBytes($f); if((HashB $R) -ne '2C8C4C990B5F14DC376D9E68F6C3A85BCEA613CF547981FE86906BCF7E09C69A'){ throw 'data\duel_reloc.bin 이 손상됐습니다. 묶음을 다시 받아 새 폴더에 풀어 주세요.' }
  for($i=0;$i -lt $R.Length;$i+=4){ $o=[BitConverter]::ToInt32($R,$i); $g=1; if($o -lt 0){ $o=-$o; $g=-1 }; Put $s $o ((U32 $s $o)+$g*$mv) } }
function DuelOn([byte[]]$b,[int]$q){   # 구역 표의 줄 $q 가 켜져 있는 일기토 등용 v1.0 인가
  if([Text.Encoding]::ASCII.GetString($b,$q,8) -ne '.duelrec' -or (U32 $b ($q+8)) -ne $DVS -or (U32 $b ($q+16)) -ne $DSEC){ return $false }
  $rva=U32 $b ($q+12); $raw=U32 $b ($q+20); if($raw+$DSEC -ne $b.Length){ return $false }
  $x=New-Object byte[] $DSEC; [Array]::Copy($b,$raw,$x,0,$DSEC); MoveDuel $x ($BASEVA-$rva-0x400000); [Array]::Clear($x,0x2508,20); if((HashB $x) -ne $DCODE){ return $false }
  foreach($h in $DH){ $w=[byte[]]$h.New.Clone(); Put $w 1 ($h.Rel+$rva+0x400000-$BASEVA); if(-not (Same $b $h.Off $w)){ return $false } }
  $true }
$E=[IO.File]::ReadAllBytes($exe); $m=Look $E
if($Mode -eq 'Status'){
  if($null -eq $m){ 'STATE lock 지원하는 와룡패치 실행 파일이 아닙니다' }
  elseif($m.Site -eq 'on'){ 'STATE on' }
  elseif($m.Sec -eq 'other' -or $m.Site -eq 'other' -or -not $m.Need){ 'STATE lock other' }
  elseif($m.Sec -eq 'none' -and $m.Tab+40*$m.N+40 -gt 0x400){ 'STATE lock 실행 파일에 더 넣을 자리가 없습니다' }
  else{ 'STATE off' }
  exit 0 }
if($null -eq $m){ Die '지원하는 와룡패치 실행 파일이 아닙니다.' 3 }
if(Get-Process | Where-Object { $_.ProcessName -like 'San12*' }){ Die '게임이 켜져 있습니다. 끄고 다시 해 주세요.' 4 }
$to=$Mode.ToLower()
if($m.Site -eq $to){ Write-Host "이미 $(if($to -eq 'on'){'켜져'}else{'꺼져'}) 있습니다. 바꾼 것이 없습니다."; exit 0 }
if($m.Sec -eq 'other' -or $m.Site -eq 'other' -or ($to -eq 'on' -and -not $m.Need)){ Die '이 기능이 쓰는 자리를 다른 패치가 바꿨습니다.' 3 }
if((Get-Item -LiteralPath $exe).IsReadOnly){ Die '실행 파일이 읽기 전용입니다.' 8 }
if($to -eq 'on'){
  if($m.Sec -eq 'none'){
    $slot=$m.Tab+40*$m.N; if($slot+40 -gt 0x400 -or -not (Same $E $slot (New-Object byte[] 40))){ Die '실행 파일에 더 넣을 자리가 없습니다.' 3 }
    $q=$slot-40; $rva=Up ((U32 $E ($q+12))+[Math]::Max((U32 $E ($q+8)),(U32 $E ($q+16)))); $raw=$E.Length
    $N=New-Object byte[] ($raw+$SZ); [Array]::Copy($E,0,$N,0,$raw); $x=[Text.Encoding]::ASCII.GetBytes($TAG); [Array]::Copy($x,0,$N,$slot,$x.Length)
    Put $N ($slot+8) $VS; Put $N ($slot+12) $rva; Put $N ($slot+16) $SZ; Put $N ($slot+20) $raw; Put $N ($slot+36) 0xE0000060L
    $N[$m.Pe+6]=[byte]($m.N+1); Put $N ($m.Pe+80) (Up ($rva+$VS)); $sec=Section ($rva+0x400000); [Array]::Copy($sec,0,$N,$raw,$SZ)
  }else{ $N=[byte[]]$E.Clone(); $rva=$m.Rva }
  foreach($s in $SITES){ $x=NewBytes $s ($rva+0x400000); [Array]::Copy($x,0,$N,$s.Off,$x.Length) }
}else{
  $N=[byte[]]$E.Clone(); foreach($s in $SITES){ [Array]::Copy($s.O,0,$N,$s.Off,$s.O.Length) }
  $q=$m.Row+40; $dr=(-not $m.Last) -and $m.Sec -eq 'mine' -and $q -eq $m.Tab+40*($m.N-1) -and (U32 $E ($q+20)) -eq $m.Raw+$SZ -and (DuelOn $E $q)
  if($dr){   # 뒤에 일기토 등용 하나만 있음: 우리 구역 자리로 당긴다
    $x=New-Object byte[] $DSEC; [Array]::Copy($N,$m.Raw+$SZ,$x,0,$DSEC); MoveDuel $x ($m.Rva-(U32 $N ($q+12)))
    $Z=New-Object byte[] ($m.Raw+$DSEC); [Array]::Copy($N,0,$Z,0,$m.Raw); [Array]::Copy($x,0,$Z,$m.Raw,$DSEC)
    [Array]::Copy($N,$q,$Z,$m.Row,40); [Array]::Clear($Z,$q,40); Put $Z ($m.Row+12) $m.Rva; Put $Z ($m.Row+20) $m.Raw; $Z[$m.Pe+6]=[byte]($m.N-1); Put $Z ($m.Pe+80) ($m.Rva+$DVS)
    foreach($h in $DH){ $w=[byte[]]$h.New.Clone(); Put $w 1 ($h.Rel+$m.Rva+0x400000-$BASEVA); [Array]::Copy($w,0,$Z,$h.Off,$w.Length) }
    if(-not (DuelOn $Z $m.Row)){ Die '뒤에 붙은 일기토 등용을 옮겨 보니 값이 다릅니다. 일기토 등용을 먼저 꺼 주세요.' 5 }; $N=$Z
  }elseif($m.Last){   # 우리 구역이 맨 뒤면 떼어 낸다. 뒤에 다른 패치의 구역이 있으면 쓰이지 않는 채로 둔다
    [Array]::Clear($N,$m.Row,40); $N[$m.Pe+6]=[byte]($m.N-1); $q=$m.Row-40
    if($m.N -eq 7){ Put $N ($m.Pe+80) $BASEIMG }else{ Put $N ($m.Pe+80) (Up ((U32 $N ($q+12))+[Math]::Max((U32 $N ($q+8)),(U32 $N ($q+16))))) }
    $Z=New-Object byte[] $m.Raw; [Array]::Copy($N,0,$Z,0,$m.Raw); $N=$Z }
}
$k=Look $N; if($null -eq $k -or $k.Site -ne $to){ Die '만든 파일을 다시 읽어 보니 다릅니다.' 5 }
$bk=Join-Path $here 'backup'; if(-not (Test-Path -LiteralPath $bk)){ New-Item -ItemType Directory -Path $bk | Out-Null }
$b=Join-Path $bk "CostModZ_before_$to.exe.bak"; [IO.File]::WriteAllBytes($b,$E); if((HashB ([IO.File]::ReadAllBytes($b))) -ne (HashB $E)){ Die '백업에 실패했습니다.' 5 }
$tmp=$exe+'.dwtmp'
try{ [IO.File]::WriteAllBytes($tmp,$N); if((HashB ([IO.File]::ReadAllBytes($tmp))) -ne (HashB $N)){ throw '쓰기 확인 실패' }; Move-Item -LiteralPath $tmp -Destination $exe -Force }
catch{ if(Test-Path -LiteralPath $tmp){ Remove-Item -LiteralPath $tmp -Force }; Die ('쓰지 못했습니다: '+$_) 6 }
Write-Host "$(if($to -eq 'on'){'켰습니다'}else{'껐습니다'}). SHA256 $(HashB $N)" -ForegroundColor Green; exit 0
