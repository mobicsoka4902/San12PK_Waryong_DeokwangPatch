# 삼국지12 PK 와룡 덕왕패치 — 전투 중 등짝 보기 (바탕: 시골아조씨 님의 용주패치 v1.6.19)
# -Mode On|Off|Status [-Game "게임 폴더"]. San12PK CostModZ.exe 의 아래 6 곳만 바꾼다. 다른 패치가 바꾼 곳은 건드리지 않는다.
param([Parameter(Mandatory=$true)][ValidateSet('On','Off','Status')][string]$Mode,[string]$Game)
$ErrorActionPreference='Stop'
trap { Write-Host ('오류: '+$_) -ForegroundColor Red; exit 1 }
$here=Split-Path -Parent $MyInvocation.MyCommand.Path; $name='San12PK CostModZ.exe'
if(-not $Game){ $Game='D:\Program Files (x86)\Steam\steamapps\common\San12WPK' }
$exe=[IO.Path]::Combine($Game,$name)
function Die($m,$c){ Write-Host ('멈춤: '+$m+' 아무것도 바꾸지 않았습니다.') -ForegroundColor Yellow; exit $c }
function HashB([byte[]]$b){ $h=[Security.Cryptography.SHA256]::Create(); [BitConverter]::ToString($h.ComputeHash($b)).Replace('-','') }
if(-not (Test-Path -LiteralPath $exe)){ Die "$name 가 없습니다. -Game 으로 게임 폴더를 알려 주세요." 2 }
$f=[IO.Path]::Combine($here,'data','sites.bin')
if(-not (Test-Path -LiteralPath $f)){ Die 'data\sites.bin 이 없습니다. 묶음을 다시 받아 새 폴더에 풀어 주세요.' 5 }
$D=[IO.File]::ReadAllBytes($f); if((HashB $D) -ne 'B1549FB1EADE718AEF3473E794202E3AE2FE94C293BBA600FC7BD59E3D92B79A'){ Die 'data\sites.bin 이 손상됐습니다. 묶음을 다시 받아 새 폴더에 풀어 주세요.' 5 }
# Off = 파일 자리, Len = 길이, At = sites.bin 안에서 원래 바이트가 시작하는 곳(바로 뒤에 새 바이트)
$SITES=@(
  @{Off=0x1f50000;Len=723;At=0}   # 0x37552000
  @{Off=0x1b6b211;Len=5;At=1446}   # 0x3716d211
  @{Off=0x1b6b07c;Len=5;At=1456}   # 0x3716d07c
  @{Off=0x1ab73e4;Len=4;At=1466}   # 0x1eb8be4
  @{Off=0x1ab73f4;Len=4;At=1474}   # 0x1eb8bf4
  @{Off=0x1ab7654;Len=4;At=1482}   # 0x1eb8e54
)
function Same([byte[]]$b,$s,[int]$add){ if($s.Off+$s.Len -gt $b.Length){ return $false }; for($i=0;$i -lt $s.Len;$i++){ if($b[$s.Off+$i] -ne $D[$s.At+$add+$i]){ return $false } }; $true }
function Look([byte[]]$b){ $on=0;$off=0; foreach($s in $SITES){ if(Same $b $s 0){ $off++ }elseif(Same $b $s $s.Len){ $on++ } }
  if($off -eq $SITES.Count){ 'off' }elseif($on -eq $SITES.Count){ 'on' }else{ 'other' } }
$E=[IO.File]::ReadAllBytes($exe); $st=Look $E; $to=$Mode.ToLower()
if($Mode -eq 'Status'){ if($st -eq 'other'){ 'STATE lock other' }else{ "STATE $st" }; exit 0 }
if(Get-Process | Where-Object { $_.ProcessName -like 'San12*' }){ Die '게임이 켜져 있습니다. 끄고 다시 해 주세요.' 4 }
if($st -eq 'other'){ Die '이 기능이 쓰는 자리를 다른 패치가 바꿨습니다.' 3 }
if($st -eq $to){ Write-Host "이미 $(if($to -eq 'on'){'켜져'}else{'꺼져'}) 있습니다. 바꾼 것이 없습니다."; exit 0 }
if((Get-Item -LiteralPath $exe).IsReadOnly){ Die '실행 파일이 읽기 전용입니다.' 8 }
$N=[byte[]]$E.Clone(); foreach($s in $SITES){ [Array]::Copy($D,$s.At+$(if($to -eq 'on'){$s.Len}else{0}),$N,$s.Off,$s.Len) }
$bk=Join-Path $here 'backup'; if(-not (Test-Path -LiteralPath $bk)){ New-Item -ItemType Directory -Path $bk | Out-Null }
$b=Join-Path $bk "CostModZ_before_$to.exe.bak"; [IO.File]::WriteAllBytes($b,$E); if((HashB ([IO.File]::ReadAllBytes($b))) -ne (HashB $E)){ Die '백업에 실패했습니다.' 5 }
$tmp=$exe+'.dwtmp'
try{ [IO.File]::WriteAllBytes($tmp,$N); if((HashB ([IO.File]::ReadAllBytes($tmp))) -ne (HashB $N)){ throw '쓰기 확인 실패' }; Move-Item -LiteralPath $tmp -Destination $exe -Force }
catch{ if(Test-Path -LiteralPath $tmp){ Remove-Item -LiteralPath $tmp -Force }; Die ('쓰지 못했습니다: '+$_) 6 }
Write-Host "$(if($to -eq 'on'){'켰습니다'}else{'껐습니다'}). SHA256 $(HashB $N)" -ForegroundColor Green; exit 0
