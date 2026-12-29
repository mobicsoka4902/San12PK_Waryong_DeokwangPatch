# Field interception before the siege (kit 6: the five gateless history maps are the field of their own road; cave_v5b = the kit in Deokwang 1.2.0 and 1.2.1). Usage: intercept.ps1 -Mode On|Off|Status [-Game <game folder>]
# On also builds resfiles_intercept.bin (the river map without gates) from the game's own files. Off removes it.
param([Parameter(Mandatory=$true)][ValidateSet('On','Off','Status')][string]$Mode,[string]$Game)
$ErrorActionPreference='Stop'
trap { Write-Host ('Error: '+$_); exit 1 }
$here=Split-Path -Parent $MyInvocation.MyCommand.Path
$name='San12PK CostModZ.exe'
if(-not $Game){ $Game='D:\Program Files (x86)\Steam\steamapps\common\San12WPK' }
$exe=Join-Path $Game $name
if(-not (Test-Path -LiteralPath $exe)){ Write-Host ('Game folder not found. Run with -Game "<folder that has '+$name+'>"'); exit 2 }
if(Get-Process | Where-Object { $_.ProcessName -like 'San12*' }){ Write-Host 'The game is running. Close it first. Nothing changed.'; exit 4 }
$cave=@{}
foreach($v in 'cave','cave_v1','cave_v2','cave_v3','cave_v4','cave_v5','cave_v5b'){
  $cave[$v]=[IO.File]::ReadAllBytes((Join-Path $here ('data\'+$v+'.bin')))
  if($cave[$v].Length -ne 8192){ Write-Host ('data\'+$v+'.bin is damaged. Nothing changed.'); exit 5 }
}
$new=$cave['cave']
$chance=50
$new[0]=[byte]$chance
$cOff=0x1f5b000
$need=@{O=0x4e48c;B=[byte[]](0xe8,0x80,0xb0,0x10,0x37)}
$arcSha='8F304B83619E43039EBD48F8BAE26CFE5119B69AFDD544D267FBAFAE5B4025DE'
$arcPath=Join-Path $Game 'resfiles_intercept.bin'
$hooks=@(
  @{O=0x310ec5;A=[byte[]](0xe8,0xa6,0x7e,0xff,0xff);V1=[byte[]](0xe8,0xb6,0xbc,0xe4,0x36);V4=[byte[]](0xe8,0xb6,0xbc,0xe4,0x36);V5=[byte[]](0xe8,0xb6,0xbc,0xe4,0x36);B=[byte[]](0xe8,0xb6,0xbc,0xe4,0x36)},
  @{O=0x311285;A=[byte[]](0xe8,0xe6,0xd0,0xd3,0xff);V1=[byte[]](0xe8,0xdf,0xba,0xe4,0x36);V4=[byte[]](0xe8,0xdf,0xba,0xe4,0x36);V5=[byte[]](0xe8,0xdf,0xba,0xe4,0x36);B=[byte[]](0xe8,0x1c,0xbb,0xe4,0x36)},
  @{O=0x4ec42;A=[byte[]](0x8d,0x8d,0x3c,0xaa,0xff,0xff);V1=[byte[]](0xe8,0x54,0xe5,0x10,0x37,0x90);V4=[byte[]](0xe8,0x54,0xe5,0x10,0x37,0x90);V5=[byte[]](0xe8,0x5e,0xe5,0x10,0x37,0x90);B=[byte[]](0xe8,0x22,0xe6,0x10,0x37,0x90)},
  @{O=0x90938;A=[byte[]](0x8b,0x15,0x00,0x91,0x3d,0x03);V1=[byte[]](0xe9,0x8d,0xc8,0x0c,0x37,0x90);V4=[byte[]](0xe9,0x8d,0xc8,0x0c,0x37,0x90);V5=[byte[]](0xe9,0x97,0xc8,0x0c,0x37,0x90);B=[byte[]](0xe9,0x64,0xc9,0x0c,0x37,0x90)},
  @{O=0x982ea;A=[byte[]](0x8b,0x44,0x24,0x10,0x83,0xc0,0xfe);V1=[byte[]](0xe9,0xf6,0x4e,0x0c,0x37,0x90,0x90);V4=[byte[]](0xe9,0x1d,0x4f,0x0c,0x37,0x90,0x90);V5=[byte[]](0xe9,0x27,0x4f,0x0c,0x37,0x90,0x90);B=[byte[]](0xe9,0xf4,0x4f,0x0c,0x37,0x90,0x90)},
  @{O=0x909b1;A=[byte[]](0x83,0x7d,0xf4,0x00,0x75,0x22);V1=[byte[]](0x83,0x7d,0xf4,0x00,0x75,0x22);V4=[byte[]](0xe9,0x2f,0xc8,0x0c,0x37,0x90);V5=[byte[]](0xe9,0x39,0xc8,0x0c,0x37,0x90);B=[byte[]](0xe9,0x06,0xc9,0x0c,0x37,0x90)},
  @{O=0x43415;A=[byte[]](0x33,0xdb,0xe8,0x04,0xe2,0x14,0x00);V1=[byte[]](0xe9,0xf8,0x9d,0x11,0x37,0x90,0x90);V4=[byte[]](0xe9,0x44,0x9e,0x11,0x37,0x90,0x90);V5=[byte[]](0xe9,0x4e,0x9e,0x11,0x37,0x90,0x90);B=[byte[]](0xe9,0x24,0x9f,0x11,0x37,0x90,0x90)},
  @{O=0x148142;A=[byte[]](0xe8,0x89,0xff,0xff,0xff);V1=[byte[]](0xe8,0x89,0xff,0xff,0xff);V4=[byte[]](0xe8,0x89,0xff,0xff,0xff);V5=[byte[]](0xe8,0x4d,0x53,0x01,0x37);B=[byte[]](0xe8,0x23,0x54,0x01,0x37)},
  @{O=0x148217;A=[byte[]](0xe8,0xb4,0xfe,0xff,0xff);V1=[byte[]](0xe8,0xb4,0xfe,0xff,0xff);V4=[byte[]](0xe8,0xb4,0xfe,0xff,0xff);V5=[byte[]](0xe8,0x78,0x52,0x01,0x37);B=[byte[]](0xe8,0x4e,0x53,0x01,0x37)},
  @{O=0x1482bd;A=[byte[]](0xe8,0x0e,0xfe,0xff,0xff);V1=[byte[]](0xe8,0x0e,0xfe,0xff,0xff);V4=[byte[]](0xe8,0x0e,0xfe,0xff,0xff);V5=[byte[]](0xe8,0xd2,0x51,0x01,0x37);B=[byte[]](0xe8,0xa8,0x52,0x01,0x37)},
  @{O=0x148370;A=[byte[]](0xe8,0x5b,0xfd,0xff,0xff);V1=[byte[]](0xe8,0x5b,0xfd,0xff,0xff);V4=[byte[]](0xe8,0x5b,0xfd,0xff,0xff);V5=[byte[]](0xe8,0x1f,0x51,0x01,0x37);B=[byte[]](0xe8,0xf5,0x51,0x01,0x37)},
  @{O=0x28100;A=[byte[]](0xa1,0x00,0x91,0x3d,0x03);V1=[byte[]](0xa1,0x00,0x91,0x3d,0x03);V4=[byte[]](0xa1,0x00,0x91,0x3d,0x03);V5=[byte[]](0xe9,0xcb,0x53,0x13,0x37);B=[byte[]](0xe9,0xa1,0x54,0x13,0x37)},
  @{O=0x27877;A=[byte[]](0xa1,0x08,0x91,0x3d,0x03);V1=[byte[]](0xa1,0x08,0x91,0x3d,0x03);V4=[byte[]](0xa1,0x08,0x91,0x3d,0x03);V5=[byte[]](0xe9,0x74,0x5c,0x13,0x37);B=[byte[]](0xe9,0x90,0x5e,0x13,0x37)}
)
function Same($buf,$off,$b,$from=0){ if($buf.Length -lt $off+$b.Length){return $false}; for($i=$from;$i -lt $b.Length;$i++){ if($buf[$off+$i] -ne $b[$i]){return $false} }; $true }
$sha=[Security.Cryptography.SHA256]::Create()
function HashOf([byte[]]$b){ [BitConverter]::ToString($sha.ComputeHash($b)).Replace('-','') }
function ReadEntry($arc,$ix){
  $f=[IO.File]::Open((Join-Path $Game $arc),'Open','Read','ReadWrite')
  try {
    $h=New-Object byte[] 16; [void]$f.Read($h,0,16)
    if([Text.Encoding]::ASCII.GetString($h,0,4) -ne 'LINK' -or [BitConverter]::ToInt32($h,4) -le $ix){ throw ($arc+' is not what this kit expects') }
    $al=[long][BitConverter]::ToUInt32($h,8)
    [void]$f.Seek(16+8*$ix,'Begin'); $e=New-Object byte[] 8; [void]$f.Read($e,0,8)
    $size=[int][BitConverter]::ToUInt32($e,4); [void]$f.Seek([long][BitConverter]::ToUInt32($e,0)*$al,'Begin')
    $b=New-Object byte[] $size; $p=0
    while($p -lt $size){ $k=$f.Read($b,$p,$size-$p); if($k -le 0){ throw ($arc+' is cut short') }; $p+=$k }
    return ,$b
  } finally { $f.Close() }
}
function KitFile($file,$hash){
  $b=[IO.File]::ReadAllBytes((Join-Path $here ('data\field46\'+$file)))
  if((HashOf $b) -ne $hash){ throw ('data\field46\'+$file+' is damaged') }
  return ,$b
}
function BuildArchive {
  $parts=New-Object Collections.ArrayList
  foreach($l in [IO.File]::ReadAllLines((Join-Path $here 'data\field46\field46.txt'))){
    if(-not $l){ continue }
    $c=$l.Split('|')
    if($c[0] -eq 'R'){
      $b=ReadEntry $c[1] ([int]$c[2]); $hash=HashOf $b
      if($hash -eq $c[4]){
        $r=KitFile $c[6] $c[7]; $p=0
        while($p -lt $r.Length){ $o=[BitConverter]::ToInt32($r,$p); $n=[BitConverter]::ToInt32($r,$p+4); [Array]::Copy($r,$p+8,$b,$o,$n); $p+=8+$n }
        $hash=HashOf $b
      }
      if($hash -ne $c[5]){ throw ($c[1]+' entry '+$c[2]+' is not a known version') }
    } elseif($c[0] -eq 'F'){ $b=KitFile $c[1] $c[2] }
    else { throw 'data\field46\field46.txt is damaged' }
    [void]$parts.Add($b)
  }
  $n=$parts.Count; $pos=[int]([Math]::Ceiling((16+8*$n)/64.0)*64); $total=$pos
  foreach($b in $parts){ $total+=[int]([Math]::Ceiling($b.Length/64.0)*64) }
  $o=New-Object byte[] $total
  [Array]::Copy([Text.Encoding]::ASCII.GetBytes('LINK'),0,$o,0,4)
  [Array]::Copy([BitConverter]::GetBytes([int]$n),0,$o,4,4); [Array]::Copy([BitConverter]::GetBytes([int]64),0,$o,8,4); [Array]::Copy([Text.Encoding]::ASCII.GetBytes('ICP5'),0,$o,12,4)
  for($i=0;$i -lt $n;$i++){
    $b=$parts[$i]; [Array]::Copy([BitConverter]::GetBytes([int]($pos/64)),0,$o,16+8*$i,4); [Array]::Copy([BitConverter]::GetBytes([int]$b.Length),0,$o,20+8*$i,4)
    [Array]::Copy($b,0,$o,$pos,$b.Length); $pos+=[int]([Math]::Ceiling($b.Length/64.0)*64)
  }
  return ,$o
}
# our own file is recognised by the tag in its header
function IsOurs { if(-not (Test-Path -LiteralPath $arcPath)){ return $false }; $f=[IO.File]::OpenRead($arcPath); try { $h=New-Object byte[] 16; return ($f.Read($h,0,16) -eq 16 -and [Text.Encoding]::ASCII.GetString($h,0,4) -eq 'LINK' -and [Text.Encoding]::ASCII.GetString($h,12,4) -eq 'ICP5') } finally { $f.Close() } }
$E=[IO.File]::ReadAllBytes($exe)
$zero=New-Object byte[] $new.Length
$st=[ordered]@{ off=(Same $E $cOff $zero); on=(Same $E $cOff $new 1); v1=(Same $E $cOff $cave['cave_v1'] 1); v2=(Same $E $cOff $cave['cave_v2'] 1); v3=(Same $E $cOff $cave['cave_v3'] 1); v4=(Same $E $cOff $cave['cave_v4'] 1); v5=(Same $E $cOff $cave['cave_v5'] 1); v5b=(Same $E $cOff $cave['cave_v5b'] 1) }
foreach($h in $hooks){
  if(-not (Same $E $h.O $h.A)){ $st.off=$false }; if(-not (Same $E $h.O $h.B)){ $st.on=$false }; if(-not (Same $E $h.O $h.V5)){ $st.v5=$false; $st.v5b=$false }; if(-not (Same $E $h.O $h.V1)){ $st.v1=$false }
  if(-not (Same $E $h.O $h.V4)){ $st.v2=$false; $st.v3=$false; $st.v4=$false }
}
$arcThere=Test-Path -LiteralPath $arcPath; $arcOurs=IsOurs
$arcOk=$arcOurs -and ((Get-FileHash -LiteralPath $arcPath).Hash -eq $arcSha)
if($Mode -eq 'Status'){
  # part = one of the older test kits, another chance, or a missing map file. Turning it on again puts it right
  if(-not ($st.Values -contains $true)){ 'STATE lock other' }
  elseif($arcThere -and -not $arcOurs){ 'STATE lock resfiles_intercept.bin in the game folder is not from this patch' }
  elseif($st.off){ 'STATE off' }
  elseif($st.on -and $E[$cOff] -eq $new[0] -and $arcOk){ 'STATE on' }
  else { 'STATE part' }
  exit 0
}
if(-not ($st.Values -contains $true)){ Write-Host 'Unknown bytes found. Nothing changed.'; exit 3 }
if($Mode -eq 'On' -and -not (Same $E $need.O $need.B)){ Write-Host 'The Deokwang (battlefield) patch is required first. Nothing changed.'; exit 3 }
if($arcThere -and -not $arcOurs){ Write-Host 'resfiles_intercept.bin in the game folder is not from this kit. Nothing changed.'; exit 3 }
if($Mode -eq 'Off' -and $st.off){
  if(Test-Path -LiteralPath $arcPath){ Remove-Item -LiteralPath $arcPath; Write-Host 'Already off. Removed the left over resfiles_intercept.bin.' } else { Write-Host 'Already off. Nothing changed.' }
  exit 0
}
if($Mode -eq 'On' -and $st.on -and $E[$cOff] -eq $new[0] -and $arcOk){ Write-Host 'Already on. Nothing changed.'; exit 0 }
$bk=Join-Path $here 'backup'; if(-not (Test-Path -LiteralPath $bk)){ New-Item -ItemType Directory -Path $bk | Out-Null }
$b=Join-Path $bk ('CostModZ_before_'+$Mode.ToLower()+'.exe.bak')
Copy-Item -LiteralPath $exe -Destination $b -Force
if((Get-FileHash -LiteralPath $b).Hash -ne (Get-FileHash -LiteralPath $exe).Hash){ Write-Host 'Backup failed. Nothing changed.'; exit 5 }
if($Mode -eq 'On' -and -not $arcOk){
  try { $a=BuildArchive } catch { Write-Host ('Cannot build the river map: '+$_.Exception.Message+'. Nothing changed.'); exit 5 }
  if((HashOf $a) -ne $arcSha){ Write-Host 'The river map came out different from the tested one. Nothing changed.'; exit 5 }
  $tmp=$arcPath+'.tmp'
  try { [IO.File]::WriteAllBytes($tmp,$a); if((Get-FileHash -LiteralPath $tmp).Hash -ne $arcSha){ throw 'write check failed' }; Move-Item -LiteralPath $tmp -Destination $arcPath -Force }
  catch { if(Test-Path -LiteralPath $tmp){ Remove-Item -LiteralPath $tmp }; Write-Host ('Cannot write resfiles_intercept.bin: '+$_.Exception.Message+'. The game program was not changed.'); exit 5 }
}
if($Mode -eq 'On'){ [Array]::Copy($new,0,$E,$cOff,$new.Length); foreach($h in $hooks){ [Array]::Copy($h.B,0,$E,$h.O,$h.B.Length) } }
else { [Array]::Copy($zero,0,$E,$cOff,$zero.Length); foreach($h in $hooks){ [Array]::Copy($h.A,0,$E,$h.O,$h.A.Length) } }
$want=HashOf $E
[IO.File]::WriteAllBytes($exe,$E)
if((Get-FileHash -LiteralPath $exe).Hash -ne $want){ Copy-Item -LiteralPath $b -Destination $exe -Force; Write-Host 'Write check failed. The backup was put back.'; exit 6 }
if($Mode -eq 'Off' -and (Test-Path -LiteralPath $arcPath)){ Remove-Item -LiteralPath $arcPath }
Write-Host ('Done: field interception {0} (chance {1}). SHA256 {2}' -f $Mode,$chance,$want); exit 0
