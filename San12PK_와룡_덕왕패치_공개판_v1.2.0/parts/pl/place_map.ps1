# 삼국지12 PK 와룡 덕왕패치 — 맵 배치 (SRX 님의 맵 패치와 시골아조씨 님의 용주패치에 든 배치)
# -Plan ps(SRX 님 배치)|pg(시골아조씨 님 배치) -Mode On|Off|Status [-Game "게임 폴더"]. San12PK CostModZ.exe 의 아래 12 곳만 바꾼다. 다른 패치가 바꾼 곳은 건드리지 않는다.
param([Parameter(Mandatory=$true)][ValidateSet('On','Off','Status')][string]$Mode,[Parameter(Mandatory=$true)][ValidateSet('ps','pg')][string]$Plan,[string]$Game)
$ErrorActionPreference='Stop'
trap { Write-Host ('오류: '+$_) -ForegroundColor Red; exit 1 }
$here=Split-Path -Parent $MyInvocation.MyCommand.Path; $name='San12PK CostModZ.exe'
if(-not $Game){ $Game='D:\Program Files (x86)\Steam\steamapps\common\San12WPK' }
$exe=[IO.Path]::Combine($Game,$name)
function Die($m,$c){ Write-Host ('멈춤: '+$m+' 아무것도 바꾸지 않았습니다.') -ForegroundColor Yellow; exit $c }
function HashB([byte[]]$b){ $h=[Security.Cryptography.SHA256]::Create(); [BitConverter]::ToString($h.ComputeHash($b)).Replace('-','') }
if(-not (Test-Path -LiteralPath $exe)){ Die "$name 가 없습니다. -Game 으로 게임 폴더를 알려 주세요." 2 }
$need=@{ ps='49ED3A5C109242015076AFD9F72297EB70D565ABD43F87112E7189164A9B9ABE'; pg='AC6015D023D894AF8195B77CA9AD963B2D16F4288B20AEE5410411EDB3AB2871' }; $DD=@{}
foreach($k in 'ps','pg'){ $f=[IO.Path]::Combine($here,'data',"$k.bin")
  if(-not (Test-Path -LiteralPath $f)){ Die "data\$k.bin 이 없습니다. 묶음을 다시 받아 새 폴더에 풀어 주세요." 5 }
  $DD[$k]=[IO.File]::ReadAllBytes($f); if((HashB $DD[$k]) -ne $need[$k]){ Die "data\$k.bin 이 손상됐습니다. 묶음을 다시 받아 새 폴더에 풀어 주세요." 5 } }
$other=$(if($Plan -eq 'ps'){'pg'}else{'ps'}); $D=$DD[$Plan]
# Off = 파일 자리, Len = 길이, At = ps.bin·pg.bin 안에서 원래 바이트가 시작하는 곳(바로 뒤에 새 바이트)
$SITES=@(
  @{Off=0x1f4f800;Len=2048;At=0}   # 0x37551800
  @{Off=0x4e426;Len=5;At=4096}   # 0x44f026
  @{Off=0x4e94a;Len=5;At=4106}   # 0x44f54a
  @{Off=0x1896d7;Len=5;At=4116}   # 0x58a2d7
  @{Off=0x1896f4;Len=5;At=4126}   # 0x58a2f4
  @{Off=0x189719;Len=7;At=4136}   # 0x58a319
  @{Off=0x31cae8;Len=5;At=4150}   # 0x71d6e8
  @{Off=0x9098b;Len=5;At=4160}   # 0x49158b
  @{Off=0x43479;Len=7;At=4170}   # 0x444079
  @{Off=0x399de;Len=6;At=4184}   # 0x43a5de
  @{Off=0x9678c;Len=7;At=4196}   # 0x49738c
  @{Off=0x9e6a0;Len=6;At=4210}   # 0x49f2a0
)
function Same([byte[]]$b,$s,[int]$add){ if($s.Off+$s.Len -gt $b.Length){ return $false }; for($i=0;$i -lt $s.Len;$i++){ if($b[$s.Off+$i] -ne $D[$s.At+$add+$i]){ return $false } }; $true }
function Look([byte[]]$b){ $on=0;$off=0; foreach($s in $SITES){ if(Same $b $s 0){ $off++ }elseif(Same $b $s $s.Len){ $on++ } }
  if($off -eq $SITES.Count){ 'off' }elseif($on -eq $SITES.Count){ 'on' }else{ 'other' } }
$E=[IO.File]::ReadAllBytes($exe); $st=Look $E; $to=$Mode.ToLower()
# 두 배치는 같은 자리를 쓴다. 다른 배치가 들어 있으면 이것은 '꺼짐'이고, 켜려면 그것을 먼저 꺼야 한다
$two=$false; if($st -eq 'other'){ $D=$DD[$other]; if((Look $E) -eq 'on'){ $st='off'; $two=$true }; $D=$DD[$Plan] }
if($Mode -eq 'Status'){ if($st -eq 'other'){ 'STATE lock other' }else{ "STATE $st" }; exit 0 }
if(Get-Process | Where-Object { $_.ProcessName -like 'San12*' }){ Die '게임이 켜져 있습니다. 끄고 다시 해 주세요.' 4 }
if($st -eq 'other'){ Die '이 기능이 쓰는 자리를 다른 패치가 바꿨습니다.' 3 }
if($two -and $to -eq 'on'){ Die '다른 배치가 켜져 있습니다. 그것을 먼저 꺼 주세요.' 3 }
# 이 맵들을 읽는 장치는 덕왕패치 본체(patch.ps1)에 있다
if($to -eq 'on' -and $E[321849] -ne 0x32){ Die '덕왕패치 본체가 먼저 들어 있어야 합니다.' 3 }
if($st -eq $to){ Write-Host "이미 $(if($to -eq 'on'){'켜져'}else{'꺼져'}) 있습니다. 바꾼 것이 없습니다."; exit 0 }
if((Get-Item -LiteralPath $exe).IsReadOnly){ Die '실행 파일이 읽기 전용입니다.' 8 }
$N=[byte[]]$E.Clone(); foreach($s in $SITES){ [Array]::Copy($D,$s.At+$(if($to -eq 'on'){$s.Len}else{0}),$N,$s.Off,$s.Len) }
$bk=Join-Path $here 'backup'; if(-not (Test-Path -LiteralPath $bk)){ New-Item -ItemType Directory -Path $bk | Out-Null }
$b=Join-Path $bk "CostModZ_before_$to.exe.bak"; [IO.File]::WriteAllBytes($b,$E); if((HashB ([IO.File]::ReadAllBytes($b))) -ne (HashB $E)){ Die '백업에 실패했습니다.' 5 }
$tmp=$exe+'.dwtmp'
try{ [IO.File]::WriteAllBytes($tmp,$N); if((HashB ([IO.File]::ReadAllBytes($tmp))) -ne (HashB $N)){ throw '쓰기 확인 실패' }; Move-Item -LiteralPath $tmp -Destination $exe -Force }
catch{ if(Test-Path -LiteralPath $tmp){ Remove-Item -LiteralPath $tmp -Force }; Die ('쓰지 못했습니다: '+$_) 6 }
Write-Host "$(if($to -eq 'on'){'켰습니다'}else{'껐습니다'}). SHA256 $(HashB $N)" -ForegroundColor Green; exit 0
