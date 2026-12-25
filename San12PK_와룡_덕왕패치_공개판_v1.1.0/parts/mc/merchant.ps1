# 삼국지12 PK 와룡패치(CostModZ) 상인과 상인회장 — 켜기 / 끄기 / 상태
#   켜면: 달이 바뀌어 플레이어 차례가 시작될 때 상인이나 상인회장이 찾아온다.
# 바꾸는 곳은 San12PK CostModZ.exe 의 길목 몇 곳(5바이트씩)과 빈 자리 한 곳, 그리고 게임 폴더에 더하는 Merchant.dll 과 Merchant_pic.bin.
# 판이 바뀌면 data 폴더만 바꾸면 된다. 자리와 해시는 모두 data\files.txt 에 있다:
#   dll / pic / stub 해시 = 이 판의 파일,  cave 자리 크기 = 빈 자리,  hook 자리 원래값 바꾼값 = 길목
#   olddll / oldpic / oldcave 해시, oldhook 자리 원래값 바꾼값 = 알아보고 이어받는 앞 판
param([Parameter(Mandatory=$true)][ValidateSet('On','Off','Status')][string]$Mode,[Parameter(Mandatory=$true)][string]$Game)
$ErrorActionPreference='Stop'
$here=$PSScriptRoot; $name='San12PK CostModZ.exe'
function Die($m,$c){ Write-Host ('멈춤: '+$m+' 아무것도 바꾸지 않았습니다.') -ForegroundColor Yellow; exit $c }
trap { Write-Host ('오류: '+$_) -ForegroundColor Red; exit 1 }
$gdir=$Game.Trim().Trim('"'); $exe=[IO.Path]::Combine($gdir,$name)
if(-not (Test-Path -LiteralPath $exe)){ Die "지정한 폴더에 $name 가 없습니다: $gdir" 2 }
if(Get-Process | Where-Object { $_.ProcessName -like 'San12*' }){ Die '게임이 켜져 있습니다. 게임을 끈 뒤 다시 실행해 주세요.' 4 }
function Sha($p){ return (Get-FileHash -LiteralPath $p -Algorithm SHA256).Hash }

# ---- 이 판의 자료 ----
$data=Join-Path $here 'data'; $known=@{ dll=@(); pic=@(); stub=@(); olddll=@(); oldpic=@(); oldcave=@() }; $hooks=@{}; $CAVE=0; $CAVESZ=0
function Hex([string]$x){ $r=New-Object byte[] ($x.Length/2); for($i=0;$i -lt $r.Length;$i++){ $r[$i]=[Convert]::ToByte($x.Substring($i*2,2),16) }; return ,$r }
foreach($l in [IO.File]::ReadAllLines((Join-Path $data 'files.txt'))){
  $w=@($l.Trim() -split ' +')
  if($w[0] -eq 'cave'){ $CAVE=[Convert]::ToInt32($w[1],16); $CAVESZ=[Convert]::ToInt32($w[2],16) }
  elseif($w[0] -eq 'hook' -or $w[0] -eq 'oldhook'){
    # 이 판에 없는 앞 판의 길목은 New 가 비어 있다: 켤 때도 원래 값으로 되돌린다
    if(-not $hooks.ContainsKey($w[1])){ $hooks[$w[1]]=@{ O=[Convert]::ToInt32($w[1],16); Orig=(Hex $w[2]); New=$null; Olds=@() } }
    if($w[0] -eq 'hook'){ $hooks[$w[1]].New=(Hex $w[3]) } else { $hooks[$w[1]].Olds+=$w[3] }
  }
  elseif($known.ContainsKey($w[0])){ $known[$w[0]]+=$w[1] }
}
if($CAVE -eq 0 -or @($hooks.Values | Where-Object { $_.New }).Count -eq 0){ Die '패치 폴더의 parts\mc\data\files.txt 가 온전하지 않습니다. 묶음을 다시 받아 새 폴더에 풀어 주세요.' 6 }
$files=@( @{K='dll';N='Merchant.dll'}, @{K='pic';N='Merchant_pic.bin'} )
foreach($f in @($files)+@(@{K='stub';N='stub.bin'})){
  $p=Join-Path $data $f.N
  if(-not (Test-Path -LiteralPath $p)){ Die "패치 폴더의 parts\mc\data\$($f.N) 가 없습니다. 묶음을 다시 받아 새 폴더에 풀어 주세요." 6 }
  if($known[$f.K].Count -ne 1 -or (Sha $p) -ne $known[$f.K][0]){ Die "패치 폴더의 parts\mc\data\$($f.N) 가 이 판의 것이 아닙니다. 묶음을 다시 받아 새 폴더에 풀어 주세요." 6 }
}

# ---- 실행 파일의 자리 ----
$FN=0x1B67C80
$sha=[Security.Cryptography.SHA256]::Create()
[byte[]]$FnHead=0x89,0x88,0x9C,0x00,0x00,0x00,0x60,0x8B,0xF0,0x8B,0x08   # 코스트 계산 함수 첫머리(와룡 CostModZ 확인용)
[byte[]]$Stub=[IO.File]::ReadAllBytes((Join-Path $data 'stub.bin'))
if($Stub.Length -gt $CAVESZ){ Die 'parts\mc\data\stub.bin 이 빈 자리보다 큽니다.' 6 }
[byte[]]$CaveNew=New-Object byte[] $CAVESZ; [Array]::Copy($Stub,0,$CaveNew,0,$Stub.Length)
function Same($b,$o,[byte[]]$x){ for($i=0;$i -lt $x.Length;$i++){ if($b[$o+$i] -ne $x[$i]){ return $false } }; return $true }
[byte[]]$b=[IO.File]::ReadAllBytes($exe)
if($b.Length -lt ($CAVE+$CAVESZ) -or -not (Same $b $FN $FnHead)){ Die "$name 가 와룡패치 CostModZ 실행 파일이 아닌 것 같습니다." 3 }
$c=$(if(Same $b $CAVE (New-Object byte[] $CAVESZ)){'orig'}elseif(Same $b $CAVE $CaveNew){'new'}elseif($known.oldcave -contains [BitConverter]::ToString($sha.ComputeHash($b,$CAVE,$CAVESZ)).Replace('-','')){'old'}else{'other'})
$sites=@($c)
foreach($k in $hooks.Values){
  $x=[BitConverter]::ToString($b,$k.O,$k.Orig.Length).Replace('-','')
  if($k.New -and (Same $b $k.O $k.New)){ $sites+='new' } elseif(Same $b $k.O $k.Orig){ if($k.New){ $sites+='orig' } } elseif($k.Olds -contains $x){ $sites+='old' } else { $sites+='other' }
}

# ---- 게임 폴더의 두 파일: none 없음 / ours 이 판 / old 앞 판 / other 모르는 파일 ----
$alien=''
foreach($f in $files){
  $f.P=[IO.Path]::Combine($gdir,$f.N); $f.S='none'
  if(Test-Path -LiteralPath $f.P){ $x=Sha $f.P; $f.S=$(if($known[$f.K] -contains $x){'ours'}elseif($known['old'+$f.K] -contains $x){'old'}else{'other'}) }
  if($f.S -eq 'other'){ $alien=$f.N }
}
$all=$sites+@($files | ForEach-Object { switch($_.S){ 'none'{'orig'} 'ours'{'new'} default{$_} } })
$s=$(if($sites -contains 'other'){'other'}elseif($alien){'alien'}elseif(@($all | Where-Object { $_ -ne 'orig' }).Count -eq 0){'off'}elseif(@($all | Where-Object { $_ -ne 'new' }).Count -eq 0){'on'}else{'part'})
if($Mode -eq 'Status'){   # 덕왕패치 창이 부름: 바꾸지 않고 상태만 알림
  switch($s){ 'on'{'STATE on'} 'off'{'STATE off'} 'part'{'STATE part'} 'alien'{"STATE lock 게임 폴더에 이 패치가 모르는 $alien 이 있어 손대지 않습니다"} default{'STATE lock 실행 파일의 그 자리에 다른 내용이 있어 손대지 않습니다'} }
  exit 0
}
if($s -eq 'other'){ Die '이 패치가 쓰는 자리에 다른 값이 들어 있습니다(다른 패치나 다른 판).' 3 }
if($s -eq 'alien'){ Die "게임 폴더에 이 패치가 모르는 $alien 이 있습니다. 넣었던 곳의 끄기를 먼저 해 주세요." 3 }
if($s -eq $Mode.ToLower()){ Write-Host '이미 그 상태입니다. 바꾼 것이 없습니다.'; exit 0 }
foreach($p in @($exe)+@($files | Where-Object { $_.S -ne 'none' } | ForEach-Object { $_.P })){ if((Get-Item -LiteralPath $p).IsReadOnly){ Die "$(Split-Path $p -Leaf) 가 읽기 전용입니다. 파일 속성에서 읽기 전용을 끈 뒤 다시 실행해 주세요." 8 } }

# ---- 쓰기: 켤 때는 파일 먼저, 끌 때는 실행 파일 먼저(실행 파일만 켜진 채로 남지 않게) ----
$bk=Join-Path $here 'backup'; if(-not (Test-Path -LiteralPath $bk)){ New-Item -ItemType Directory -Path $bk | Out-Null }
$bf=Join-Path $bk ($name+$(if($Mode -eq 'On'){'.before_on'}else{'.before_off'}))
Copy-Item -LiteralPath $exe -Destination $bf -Force
if((Sha $bf) -ne (Sha $exe)){ Die '백업 파일이 원본과 다릅니다.' 5 }
function WriteExe([bool]$on){
  $o=[byte[]]$b.Clone()
  foreach($k in $hooks.Values){ $v=$(if($on -and $k.New){$k.New}else{$k.Orig}); [Array]::Copy([byte[]]$v,0,$o,$k.O,$k.Orig.Length) }
  if($on){ [Array]::Copy($CaveNew,0,$o,$CAVE,$CAVESZ) } else { [Array]::Clear($o,$CAVE,$CAVESZ) }
  $want=[BitConverter]::ToString($sha.ComputeHash($o)).Replace('-','')
  $ok=$false; try{ [IO.File]::WriteAllBytes($exe,$o); $ok=((Sha $exe) -eq $want) }catch{ Write-Host $_ -ForegroundColor Red }
  if(-not $ok){ Write-Host "오류: 실행 파일 쓰기에 실패했습니다. $bf 를 게임 폴더의 $name 이름으로 복사하면 원래대로 돌아갑니다." -ForegroundColor Red; exit 10 }
}
if($Mode -eq 'On'){
  foreach($f in $files){
    if($f.S -eq 'ours'){ continue }
    Copy-Item -LiteralPath (Join-Path $data $f.N) -Destination $f.P -Force
    if((Sha $f.P) -ne $known[$f.K][0]){ throw "$($f.N) 를 게임 폴더에 복사하지 못했습니다. 다시 적용하면 이어집니다" }
  }
  WriteExe $true; Write-Host '켰습니다.' -ForegroundColor Green
} else {
  WriteExe $false
  foreach($f in $files){ if($f.S -ne 'none'){ Remove-Item -LiteralPath $f.P -Force } }
  Write-Host '껐습니다. 원래대로 돌아갔습니다.' -ForegroundColor Green
}
exit 0
