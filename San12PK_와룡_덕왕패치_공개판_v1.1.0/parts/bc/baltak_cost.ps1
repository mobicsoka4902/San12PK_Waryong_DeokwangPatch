# 삼국지12 PK 와룡패치(CostModZ) 발탁무장 코스트 패치 v1.0 — 켜기 / 끄기
#   BaltakCost_On.bat  : 켜기. 발탁무장 코스트 = (통솔+무력+지력+정치 - 175) / 25 (소수점 버림), 최소 3, 최대 7
#                        불세지재 기준(능력 합 315)이 5 칸 안에 들어가 불세지재가 아니면 3~5, 불세지재면 5~7
#   BaltakCost_Off.bat : 끄기. 원래 고정값(와룡 7.91 = 7)으로 되돌림
# 바꾸는 곳은 rules\Scenario*.dc 안의 발탁 코스트 계산 값 세 자리(능력 구간표 208바이트, 능력 가중치 16바이트, 더할 값·최소·최대 12바이트)뿐이다.
# 실행 파일은 건드리지 않는다. 파일 전체가 아니라 이 세 자리만 보고 판단하므로, 같은 dc 의 다른 자리를 바꾸는 패치(전장패치 코스트 제한 4단계, 무장패치 특기, 여성 발탁 등)와 함께 쓸 수 있다.
param([Parameter(Mandatory=$true)][ValidateSet('On','Off','Status')][string]$Mode,[string]$Game='')
$ErrorActionPreference='Stop'
$here=$PSScriptRoot; if(-not $here){ $here=Split-Path -Parent $MyInvocation.MyCommand.Path }
$name='San12PK CostModZ.exe'
function Die($m,$c){ Write-Host ''; Write-Host ('멈춤: '+$m+' 아무것도 바꾸지 않았습니다.') -ForegroundColor Yellow; exit $c }
trap { Write-Host ''; Write-Host ('오류: '+$_) -ForegroundColor Red; exit 1 }

# ---- 게임 폴더 찾기 ----
function GameIn([string]$d){ if(-not $d){ return $false }; try{ return ((Test-Path -LiteralPath ([IO.Path]::Combine($d,$name))) -and (Test-Path -LiteralPath ([IO.Path]::Combine($d,'rules','Scenario0.dc')))) }catch{ return $false } }
$Game=$Game.Trim().Trim('"')
if($Game -and -not (GameIn $Game)){ Die ("지정한 폴더에 $name 와 rules\Scenario0.dc 가 없습니다: $Game") 2 }
$up1=Split-Path $here -Parent; $up2=''; if($up1){ $up2=Split-Path $up1 -Parent }
$gdir=$null
foreach($c in @($Game,$here,$up1,$up2,'D:\Program Files (x86)\Steam\steamapps\common\San12WPK','C:\Program Files (x86)\Steam\steamapps\common\San12WPK')){ if(GameIn $c){ $gdir=$c; break } }
while(-not $gdir){
  $c=([string](Read-Host "게임 폴더($name 와 rules 폴더가 있는 곳)의 경로를 입력해 주세요")).Trim().Trim('"')
  if(GameIn $c){ $gdir=$c } else { Write-Host "그 폴더에 $name 또는 rules\Scenario0.dc 가 없습니다." -ForegroundColor Yellow }
}
Write-Host "게임 폴더: $gdir"
if(Get-Process | Where-Object { $_.ProcessName -like 'San12*' }){ Die '게임이 켜져 있습니다. 게임을 끈 뒤 다시 실행해 주세요.' 4 }

# ---- 바꿀 자리 (dc 파일 안 위치) ----
$SIZE=1810432
$TBL=0x147F00   # 능력 4개 x 52바이트 (5점 구간 51칸)
$W=0x146558     # 능력 가중치 dword 4개
$OFS=0x1465C0   # 더할 값, 최소, 최대 (dword 3개)
$NewW=40000; $NewOfs=-7000000; $NewMin=3; $NewMax=7
# 앞선 시험판 값(더할 값, 최소, 최대)도 알아본다
$OldSets=@(@(-3000000,1,10),@(-3000000,4,7))
function I32($b,$o){ [BitConverter]::ToInt32($b,$o) }
function PutI32($b,$o,[int]$v){ $x=[BitConverter]::GetBytes($v); [Array]::Copy($x,0,$b,$o,4) }
# on = 이 패치 값 / old = 앞선 시험판 값 / orig = 원래 모양(구간표·가중치 0, 최소 1, 최대 12, 더할 값 = 1~12 의 고정값) / other = 다른 값
function State($b){
  if($b.Length -ne $SIZE){ return 'size' }
  $z=$true; $one=$true
  for($i=0;$i -lt 208;$i++){ $v=$b[$TBL+$i]; $want=$(if(($i % 52) -lt 51){1}else{0}); if($v -ne 0){$z=$false}; if($v -ne $want){$one=$false} }
  $wz=$true; $wn=$true
  for($a=0;$a -lt 4;$a++){ $v=I32 $b ($W+4*$a); if($v -ne 0){$wz=$false}; if($v -ne $NewW){$wn=$false} }
  $o=I32 $b $OFS; $mn=I32 $b ($OFS+4); $mx=I32 $b ($OFS+8)
  if($one -and $wn -and $o -eq $NewOfs -and $mn -eq $NewMin -and $mx -eq $NewMax){ return 'on' }
  foreach($q in $OldSets){ if($one -and $wn -and $o -eq $q[0] -and $mn -eq $q[1] -and $mx -eq $q[2]){ return 'old' } }
  if($z -and $wz -and $mn -eq 1 -and $mx -eq 12 -and $o -ge 1000000 -and $o -le 12000000 -and ($o % 1000000) -eq 0){ return 'orig' }
  return 'other'
}

# 게임은 시나리오 번호의 rules\ScenarioN.dc 가 있으면 그것을, 없으면 Scenario0.dc 를 읽는다. 있는 것 모두 같이 바꾼다.
$rules=[IO.Path]::Combine($gdir,'rules')
$files=@(Get-ChildItem -LiteralPath $rules -Filter 'Scenario*.dc' | Where-Object { $_.Name -match '^Scenario[0-9]+\.dc$' } | Sort-Object Name)
$list=@()
foreach($f in $files){
  if($f.IsReadOnly){ Die ("rules\$($f.Name) 가 읽기 전용입니다. 파일 속성에서 읽기 전용을 끈 뒤 다시 실행해 주세요.") 8 }
  $b=[IO.File]::ReadAllBytes($f.FullName); $s=State $b
  Write-Host ("rules\{0}: {1}" -f $f.Name, $(switch($s){'on'{'켜져 있음'} 'old'{'앞선 시험판 값'} 'orig'{'원래 값 (고정 '+((I32 $b $OFS)/1000000)+')'} 'size'{'크기가 다름'} default{'다른 값'}}))
  if($s -eq 'size'){ Die ("rules\$($f.Name) 의 크기가 와룡패치 dc 와 다릅니다.") 3 }
  if($s -eq 'other'){ Die ("rules\$($f.Name) 의 발탁 코스트 자리가 이 패치가 아는 값과 다릅니다(다른 패치나 직접 고친 값).") 3 }
  $list+=,@{F=$f; B=$b; S=$s}
}
if($Mode -eq 'Status'){   # 덕왕패치 창이 부름: 바꾸지 않고 상태만 알림
  if($list.Count -eq 0){ 'STATE lock rules\Scenario0.dc 가 없어 넣을 수 없습니다' }
  elseif(@($list | Where-Object { $_.S -ne 'on' }).Count -eq 0){ 'STATE on' } elseif(@($list | Where-Object { $_.S -ne 'orig' }).Count -eq 0){ 'STATE off' } else { 'STATE part' }
  exit 0
}
$todo=@($list | Where-Object { ($Mode -eq 'On' -and $_.S -ne 'on') -or ($Mode -eq 'Off' -and $_.S -ne 'orig') })
if($todo.Count -eq 0){ if($Mode -eq 'On'){ Write-Host '이미 켜져 있습니다. 바꾼 것이 없습니다.' } else { Write-Host '이미 꺼져 있습니다. 바꾼 것이 없습니다.' }; exit 0 }

$bk=Join-Path $here 'backup'; if(-not (Test-Path -LiteralPath $bk)){ New-Item -ItemType Directory -Path $bk | Out-Null }
$sha=[Security.Cryptography.SHA256]::Create()
foreach($t in $todo){
  $f=$t.F; $b=$t.B
  $bf=Join-Path $bk ($f.Name+$(if($Mode -eq 'On'){'.before_on'}else{'.before_off'}))
  Copy-Item -LiteralPath $f.FullName -Destination $bf -Force
  if((Get-FileHash -LiteralPath $bf).Hash -ne (Get-FileHash -LiteralPath $f.FullName).Hash){ Die '백업 파일이 원본과 다릅니다.' 5 }
  $Out=[byte[]]$b.Clone()
  $keep=Join-Path $bk ($f.Name+'.cost_orig')
  if($Mode -eq 'On'){
    if($t.S -eq 'orig'){ [IO.File]::WriteAllBytes($keep,[byte[]]$b[$OFS..($OFS+11)]) }   # 끌 때 돌려놓을 원래 고정값
    for($i=0;$i -lt 208;$i++){ $Out[$TBL+$i]=[byte]$(if(($i % 52) -lt 51){1}else{0}) }
    for($a=0;$a -lt 4;$a++){ PutI32 $Out ($W+4*$a) $NewW }
    PutI32 $Out $OFS $NewOfs; PutI32 $Out ($OFS+4) $NewMin; PutI32 $Out ($OFS+8) $NewMax
  } else {
    $orig=7000000
    if(Test-Path -LiteralPath $keep){ $k=[IO.File]::ReadAllBytes($keep); if($k.Length -eq 12){ $v=I32 $k 0; if($v -ge 1000000 -and $v -le 12000000 -and ($v % 1000000) -eq 0){ $orig=$v } } }
    else { Write-Host ("backup 에 켜기 전 값이 없어 와룡 7.91 의 고정값 7 로 되돌립니다 (rules\{0})." -f $f.Name) -ForegroundColor Yellow }
    for($i=0;$i -lt 208;$i++){ $Out[$TBL+$i]=0 }
    for($a=0;$a -lt 4;$a++){ PutI32 $Out ($W+4*$a) 0 }
    PutI32 $Out $OFS $orig; PutI32 $Out ($OFS+4) 1; PutI32 $Out ($OFS+8) 12
  }
  $want=[BitConverter]::ToString($sha.ComputeHash($Out)).Replace('-','')
  try{ [IO.File]::WriteAllBytes($f.FullName,$Out); $ok=((Get-FileHash -LiteralPath $f.FullName).Hash -eq $want) }catch{ $ok=$false; Write-Host $_ -ForegroundColor Red }
  if(-not $ok){ Write-Host ("쓰기에 실패했습니다. $bf 를 rules\{0} 이름으로 복사하면 원래대로 돌아갑니다." -f $f.Name) -ForegroundColor Red; exit 10 }
  if($Mode -eq 'On'){ Write-Host ("켰습니다: rules\{0}" -f $f.Name) -ForegroundColor Green } else { Write-Host ("껐습니다: rules\{0} (고정 {1})" -f $f.Name,($orig/1000000)) -ForegroundColor Green }
}
if($Mode -eq 'On'){ Write-Host '발탁무장 코스트 = 능력 합 기준 (능력 합 274 이하 = 3, 275~299 = 4, 300~324 = 5, 325~349 = 6, 350 이상 = 7). 켠 뒤 수행에서 돌아오는 발탁무장부터 적용됩니다.' -ForegroundColor Green }
exit 0
