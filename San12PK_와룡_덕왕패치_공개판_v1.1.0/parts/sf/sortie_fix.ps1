# Monthly repair of officers left "on sortie" in a unit that no longer exists. Usage: sortie_fix.ps1 -Mode On|Off [-Game <game folder>]
# Changes 9 bytes at 0x31f0c0 and fills 426 unused zero bytes at 0x1f56180. Every other byte stays as it is.
param([Parameter(Mandatory=$true)][ValidateSet('On','Off','Status')][string]$Mode,[string]$Game)
$ErrorActionPreference='Stop'
trap { Write-Host ('Error: '+$_); exit 1 }
$here=Split-Path -Parent $MyInvocation.MyCommand.Path
$name='San12PK CostModZ.exe'
if(-not $Game){ $Game='D:\Program Files (x86)\Steam\steamapps\common\San12WPK' }
$exe=[IO.Path]::Combine($Game,$name)
if(-not (Test-Path -LiteralPath $exe)){ Write-Host ('Game folder not found. Run with -Game "<folder that has '+$name+'>"'); exit 2 }
if(Get-Process | Where-Object { $_.ProcessName -like 'San12*' }){ Write-Host 'The game is running. Close it first. Nothing changed.'; exit 4 }
$codeFile=[IO.Path]::Combine($here,'data','code.bin')
if(-not (Test-Path -LiteralPath $codeFile) -or (Get-FileHash -LiteralPath $codeFile).Hash -ne 'BB8179EA48905380FDA6B70BA6C3031C7C4238F7B2393E1BDC6BBFAA45EBCD16'){ Write-Host 'data\code.bin is missing or damaged. Nothing changed.'; exit 5 }
$code=[IO.File]::ReadAllBytes($codeFile); $zero=New-Object byte[] $code.Length
$cOff=0x1f56180; $hOff=0x31f0c0
$hOld=[byte[]](0x55,0x8b,0xec,0x81,0xec,0x40,0x0c,0x00,0x00)
$hNew=[byte[]](0xe9,0xbb,0x84,0xe3,0x36,0x90,0x90,0x90,0x90)
function Same($buf,$off,$b){ if($buf.Length -lt $off+$b.Length){return $false}; for($i=0;$i -lt $b.Length;$i++){ if($buf[$off+$i] -ne $b[$i]){return $false} }; $true }
$E=[IO.File]::ReadAllBytes($exe)
$isOff=(Same $E $hOff $hOld) -and (Same $E $cOff $zero); $isOn=(Same $E $hOff $hNew) -and (Same $E $cOff $code)
if($Mode -eq 'Status'){ if($isOn){ 'STATE on' } elseif($isOff){ 'STATE off' } else { 'STATE lock other' }; exit 0 }
if(-not $isOff -and -not $isOn){ Write-Host 'Unknown bytes found. Nothing changed.'; exit 3 }
if(($Mode -eq 'On' -and $isOn) -or ($Mode -eq 'Off' -and $isOff)){ Write-Host ('Already {0}. Nothing changed.' -f $Mode.ToLower()); exit 0 }
$bk=Join-Path $here 'backup'; if(-not (Test-Path -LiteralPath $bk)){ New-Item -ItemType Directory -Path $bk | Out-Null }
$b=Join-Path $bk ('CostModZ_before_'+$Mode.ToLower()+'.exe.bak')
Copy-Item -LiteralPath $exe -Destination $b -Force
if((Get-FileHash -LiteralPath $b).Hash -ne (Get-FileHash -LiteralPath $exe).Hash){ Write-Host 'Backup failed. Nothing changed.'; exit 5 }
if($Mode -eq 'On'){ $c=$code; $h=$hNew } else { $c=$zero; $h=$hOld }
[Array]::Copy($c,0,$E,$cOff,$c.Length); [Array]::Copy($h,0,$E,$hOff,$h.Length)
$sha=[Security.Cryptography.SHA256]::Create(); $want=[BitConverter]::ToString($sha.ComputeHash($E)).Replace('-','')
[IO.File]::WriteAllBytes($exe,$E)
if((Get-FileHash -LiteralPath $exe).Hash -ne $want){ Copy-Item -LiteralPath $b -Destination $exe -Force; Write-Host 'Write check failed. The backup was put back.'; exit 6 }
Write-Host ('Done: sortie fix {0}. SHA256 {1}' -f $Mode,$want); exit 0
