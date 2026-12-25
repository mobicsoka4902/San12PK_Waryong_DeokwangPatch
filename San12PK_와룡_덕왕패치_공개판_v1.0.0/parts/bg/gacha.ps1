# 삼국지12 PK 와룡패치(CostModZ) 발탁 코스트 뽑기 이벤트 v1.0 — 켜기 / 끄기
#   켜면: 발탁무장이 수행에서 돌아올 때 배경과 무장 그림이 있는 장면이 뜨고, 능력 5 / 10 / 20 을 쓸지, 하지 않을지 한 번 묻는다. 쓴 만큼 코스트를 뽑고, 하지 않으면 코스트 7.
# 바꾸는 곳은 San12PK CostModZ.exe 의 네 자리뿐: 코스트 계산 길목 8바이트(파일 0x1B67D79), 이벤트 스크립트 읽기 호출 5바이트(파일 0x1FC6FB),
#   빈 자리 1408바이트(파일 0x1F57800), 빈 자리 1024바이트(파일 0x1F5DC00). 이벤트 파일(PK\event)은 건드리지 않는다.
# 파일 전체가 아니라 이 네 자리만 보고 판단하므로 같은 exe 의 다른 자리를 바꾸는 패치와 함께 쓸 수 있다.
param([Parameter(Mandatory=$true)][ValidateSet('On','Off','Status')][string]$Mode,[string]$Game='')
$ErrorActionPreference='Stop'
$here=$PSScriptRoot; if(-not $here){ $here=Split-Path -Parent $MyInvocation.MyCommand.Path }
$name='San12PK CostModZ.exe'
function Die($m,$c){ Write-Host ''; Write-Host ('멈춤: '+$m+' 아무것도 바꾸지 않았습니다.') -ForegroundColor Yellow; exit $c }
trap { Write-Host ''; Write-Host ('오류: '+$_) -ForegroundColor Red; exit 1 }
function GameIn([string]$d){ if(-not $d){ return $false }; try{ return (Test-Path -LiteralPath ([IO.Path]::Combine($d,$name))) }catch{ return $false } }
$Game=$Game.Trim().Trim('"')
if($Game -and -not (GameIn $Game)){ Die ("지정한 폴더에 $name 가 없습니다: $Game") 2 }
$up1=Split-Path $here -Parent; $up2=''; if($up1){ $up2=Split-Path $up1 -Parent }
$gdir=$null
foreach($c in @($Game,$here,$up1,$up2,'D:\Program Files (x86)\Steam\steamapps\common\San12WPK','C:\Program Files (x86)\Steam\steamapps\common\San12WPK')){ if(GameIn $c){ $gdir=$c; break } }
while(-not $gdir){
  $c=([string](Read-Host "게임 폴더($name 가 있는 곳)의 경로를 입력해 주세요")).Trim().Trim('"')
  if(GameIn $c){ $gdir=$c } else { Write-Host "그 폴더에 $name 가 없습니다." -ForegroundColor Yellow }
}
Write-Host "게임 폴더: $gdir"
if(Get-Process | Where-Object { $_.ProcessName -like 'San12*' }){ Die '게임이 켜져 있습니다. 게임을 끈 뒤 다시 실행해 주세요.' 4 }

$HOOK=0x1B67D79; $LD=0x1FC6FB; $CAVE=0x1F57800; $CAVESZ=0x580; $CAVE2=0x1F5DC00; $CAVE2SZ=0x400; $FN=0x1B67C80
[byte[]]$HookOrig=0x8B,0xC7,0x03,0x05,0xC0,0xC5,0x4A,0x37
[byte[]]$HookNew=0xE9,0x82,0xFA,0x3E,0x00,0x90,0x90,0x90
[byte[]]$LdOrig=0xE8,0xA0,0xEC,0xFF,0xFF
[byte[]]$LdNew=0xE8,0x3D,0xC6,0xF5,0x36
[byte[]]$FnHead=0x89,0x88,0x9C,0x00,0x00,0x00,0x60,0x8B,0xF0,0x8B,0x08   # 코스트 계산 함수 첫머리(와룡 CostModZ 확인용)
$OldCaveSha='50F21CFB093F9069F28233576B6751AB70650DDC0D6D4A9FB8763C1A89550631'   # 앞 판(작은 창만 뜨는 판)의 빈 자리 내용
$Old2CaveSha='5FE310B78F153493590E84DAD30B2BBF85F9380232CEBE214BA8D5149EC27E53'   # 앞 판(육성 결과 화면 표시를 고치기 전 판)의 빈 자리 내용
function Load($f,$n,$h){
  $p=[IO.Path]::Combine($here,'data',$f)
  if(-not (Test-Path -LiteralPath $p)){ Die "data\$f 이 없습니다. 압축을 모두 풀었는지 확인해 주세요." 6 }
  [byte[]]$x=[IO.File]::ReadAllBytes($p)
  if($x.Length -ne $n -or (Get-FileHash -LiteralPath $p).Hash -ne $h){ Die "data\$f 이 이 판의 것이 아닙니다." 6 }
  return ,$x
}
[byte[]]$CaveNew=Load 'cave.bin' $CAVESZ '033A47EC7A452E68A6B5F64181A759FBA7DD2CA49E1F83F8A1B4D76840AD2969'
[byte[]]$Cave2New=Load 'scene.bin' $CAVE2SZ 'B4AE4CC946B6172EE748C7F2E9A822B4D0ACF73D2AC1331C1B7DC09D4B2897A7'
function Same($b,$o,[byte[]]$x){ for($i=0;$i -lt $x.Length;$i++){ if($b[$o+$i] -ne $x[$i]){ return $false } }; return $true }
function Zero($b,$o,$n){ for($i=0;$i -lt $n;$i++){ if($b[$o+$i] -ne 0){ return $false } }; return $true }
$sha=[Security.Cryptography.SHA256]::Create()
$exe=[IO.Path]::Combine($gdir,$name); $fi=Get-Item -LiteralPath $exe
if($fi.IsReadOnly){ Die "$name 가 읽기 전용입니다. 파일 속성에서 읽기 전용을 끈 뒤 다시 실행해 주세요." 8 }
[byte[]]$b=[IO.File]::ReadAllBytes($exe)
if($b.Length -lt ($CAVE2+$CAVE2SZ) -or -not (Same $b $FN $FnHead)){ Die "$name 가 와룡패치 CostModZ 실행 파일이 아닌 것 같습니다." 3 }
$h=$(if(Same $b $HOOK $HookOrig){'orig'}elseif(Same $b $HOOK $HookNew){'new'}else{'other'})
$l=$(if(Same $b $LD $LdOrig){'orig'}elseif(Same $b $LD $LdNew){'new'}else{'other'})
$cs=[BitConverter]::ToString($sha.ComputeHash($b,$CAVE,$CAVESZ)).Replace('-','')
$c=$(if(Zero $b $CAVE $CAVESZ){'orig'}elseif(Same $b $CAVE $CaveNew){'new'}elseif($cs -eq $OldCaveSha){'old'}elseif($cs -eq $Old2CaveSha){'old2'}else{'other'})
$c2=$(if(Zero $b $CAVE2 $CAVE2SZ){'orig'}elseif(Same $b $CAVE2 $Cave2New){'new'}else{'other'})
$all=@($h,$l,$c,$c2)
$s=$(if($all -contains 'other'){'other'}
     elseif($c -eq 'old'){ if($h -eq 'new' -and $l -eq 'orig' -and $c2 -eq 'orig'){'old'}else{'other'} }
     elseif($c -eq 'old2'){ if($h -eq 'new' -and $l -eq 'new' -and $c2 -eq 'new'){'old2'}else{'other'} }
     elseif(@($all | Where-Object { $_ -ne 'orig' }).Count -eq 0){'off'}
     elseif(@($all | Where-Object { $_ -ne 'new' }).Count -eq 0){'on'}
     else{'part'})
Write-Host ("지금 상태: {0}" -f $(switch($s){'off'{'꺼져 있음'} 'on'{'켜져 있음'} 'part'{'반쯤 들어가 있음'} 'old'{'앞 판(작은 창만 뜨는 판)이 켜져 있음'} 'old2'{'앞 판(육성 결과 화면 표시를 고치기 전 판)이 켜져 있음'} default{'다른 값'}}))
if($Mode -eq 'Status'){   # 덕왕패치 창이 부름: 바꾸지 않고 상태만 알림
  switch($s){ 'on'{'STATE on'} 'off'{'STATE off'} 'other'{'STATE lock 실행 파일의 그 자리에 다른 내용이 있어 손대지 않습니다'} default{'STATE part'} }
  exit 0
}
if($s -eq 'other'){ Die '이 패치가 쓰는 자리에 다른 값이 들어 있습니다(다른 패치나 다른 판).' 3 }
if($Mode -eq 'On' -and $s -eq 'on'){ Write-Host '이미 켜져 있습니다. 바꾼 것이 없습니다.'; exit 0 }
if($Mode -eq 'Off' -and $s -eq 'off'){ Write-Host '이미 꺼져 있습니다. 바꾼 것이 없습니다.'; exit 0 }
$bk=Join-Path $here 'backup'; if(-not (Test-Path -LiteralPath $bk)){ New-Item -ItemType Directory -Path $bk | Out-Null }
$bf=Join-Path $bk ($name+$(if($Mode -eq 'On'){'.before_on'}else{'.before_off'}))
Copy-Item -LiteralPath $exe -Destination $bf -Force
if((Get-FileHash -LiteralPath $bf).Hash -ne (Get-FileHash -LiteralPath $exe).Hash){ Die '백업 파일이 원본과 다릅니다.' 5 }
$Out=[byte[]]$b.Clone()
if($Mode -eq 'On'){ [Array]::Copy($HookNew,0,$Out,$HOOK,8); [Array]::Copy($LdNew,0,$Out,$LD,5); [Array]::Copy($CaveNew,0,$Out,$CAVE,$CAVESZ); [Array]::Copy($Cave2New,0,$Out,$CAVE2,$CAVE2SZ) }
else { [Array]::Copy($HookOrig,0,$Out,$HOOK,8); [Array]::Copy($LdOrig,0,$Out,$LD,5); [Array]::Clear($Out,$CAVE,$CAVESZ); [Array]::Clear($Out,$CAVE2,$CAVE2SZ) }
$want=[BitConverter]::ToString($sha.ComputeHash($Out)).Replace('-','')
try{ [IO.File]::WriteAllBytes($exe,$Out); $ok=((Get-FileHash -LiteralPath $exe).Hash -eq $want) }catch{ $ok=$false; Write-Host $_ -ForegroundColor Red }
if(-not $ok){ Write-Host "쓰기에 실패했습니다. $bf 를 게임 폴더의 $name 이름으로 복사하면 원래대로 돌아갑니다." -ForegroundColor Red; exit 10 }
if($Mode -eq 'On'){ Write-Host '켰습니다. 발탁무장이 수행에서 돌아올 때 코스트 뽑기 장면이 나옵니다.' -ForegroundColor Green } else { Write-Host '껐습니다. 발탁 코스트는 켜기 전 방식으로 돌아갑니다.' -ForegroundColor Green }
exit 0
