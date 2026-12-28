# 무장 정보 창의 흰 사각형 고치기 — 켜기 / 끄기 / 상태. 덕왕패치의 run.ps1 이 부릅니다: whitebox.ps1 -Mode On|Off|Status -Game 게임폴더
# San12PK CostModZ.exe 의 0x1B6B70E 두 바이트만 바꿉니다(je → nop+jmp). 와룡패치의 특기 그림 그리기를 건너뛰어 흰 사각형이 안 뜹니다.
# 와룡패치를 깔 때 고르는 고침(parts\wr\waryong.ps1), 예전에 따로 나눠 준 고침과 바이트가 같아서 그것으로 고친 게임도 알아봅니다.
# 와룡특기 7.91(와특)이고 와룡 특기 그림(얼굴 1860~1877번)이 없는 것이 확인된 게임에서만 켭니다. 와특 PK(와롵특기 등)처럼 특기 그림이 나오는 판에서는 그 그림까지 안 나오게 되기 때문입니다.
# Status 는 STATE 줄 다음에 PIC 줄을 적습니다. 켜기는 none 일 때만 합니다.
#   PIC none         : 와특이고 특기 그림이 없음
#   PIC has 까닭     : 특기 그림이 있음
#   PIC unknown 까닭 : 와특인지 확인하지 못함
param([Parameter(Mandatory=$true)][ValidateSet('On','Off','Status')][string]$Mode, [Parameter(Mandatory=$true)][string]$Game)
$ErrorActionPreference = 'Stop'
trap { Write-Host ('오류: ' + $_); exit 1 }
$here = $PSScriptRoot; $exe = [IO.Path]::Combine($Game, 'San12PK CostModZ.exe'); $off = 0x1B6B70EL
$old = '0F8457010000'; $new = '90E957010000'      # 뒤 네 바이트(뛰는 거리)는 그대로 두고 견주기만 한다
$mark = Join-Path $here 'backup\on.txt'           # 이 폴더에서 켰다는 표시. 전부 되돌릴 때 원래 고쳐져 있던 게임은 고친 채로 두려고 남긴다
$was = Join-Path $here 'backup\was.txt'         # 이 폴더에서 켠 적 없이 처음부터 고쳐져 있던 것을 뺐다는 표시. 전부 되돌리면 다시 고친 채로 돌려놓는다(run.ps1)
if (-not (Test-Path -LiteralPath $exe)) { Write-Host '멈춤: 게임 폴더에 San12PK CostModZ.exe 가 없습니다. 아무것도 바꾸지 않았습니다.'; exit 2 }
# 실행 파일은 얼굴 1860+2k, 1861+2k번을 resfiles_01.bin 의 512x512 그림 묶음(셋째 칸)에서 꺼내 그린다. k = rules\Scenario0.dc 의 무장마다 32바이트짜리 표(0x19EE02~)의 한 바이트.
if (-not ('S12Emblem' -as [type])) { Add-Type -TypeDefinition @'
using System; using System.IO; using System.Security.Cryptography;
public static class S12Emblem {
  const int PX = 512 * 512 * 4, HEAD = 44;
  // 게임에 원래 든 1860~1864번(일본 무장 얼굴)의 픽셀 해시. 위아래 순서 두 가지
  static readonly string[] Orig = { "2E4986736FAC4990E42F4E2234A3F1403A48B76F6E8C0F2539C024554ADA1FAC", "BF4C3B03F1CD5BB16859DA5BAA195A7F1CD678EA5E60B1C3ABBAEBB779FC1740", "BC887A52EF9134645B788BEB8017B62F4D529904950BB65ACE24C3D4EF3F4141", "C0E34F637137017A7A444A98BBF37814D3F58E035B6561279EF74F3152ED9104", "71CAC5120747B75CACE5B3C174869F228184B150AD53BA098A25433945EDFA9E", "4B28DDC65A94154A0B67E673EA22632DDACA66EAAEE6D5F0209E57C94B33E389", "1EDF5DDBAA3032532EB51AD7D1A9A23D1E7E4E2AD51066F88F164452A131F68A", "C8E3B2FA83AB29ED1D9C46DA0E49E571074090AD49E92DA6170AC8C6EA7BDDE7", "6A19EA29DF95D9F791F0486BF6D60A78BC7DCFDFB43FA1F8111B6F27769F71C3", "527205B023448AEC2B369988FF5248F4B6AC92AAED7960DF10C5AC3459F6F74E" };
  static bool Fill(Stream f, long at, byte[] b) { if (at < 0 || at + b.Length > f.Length) return false; f.Position = at; int g = 0; while (g < b.Length) { int k = f.Read(b, g, b.Length - g); if (k <= 0) return false; g += k; } return true; }
  static bool Link(byte[] b) { return b[0] == 'L' && b[1] == 'I' && b[2] == 'N' && b[3] == 'K'; }
  public static string Look(string res, string dc, string msg) {
    using (var f = new FileStream(res, FileMode.Open, FileAccess.Read, FileShare.ReadWrite)) using (var sha = SHA256.Create()) {
      var h = new byte[64]; const string odd = "unknown resfiles_01.bin 의 짜임이 아는 것과 다릅니다";
      if (!Fill(f, 0, h) || !Link(h) || BitConverter.ToInt32(h, 4) < 3) return odd;
      long part = BitConverter.ToUInt32(h, 32), plen = BitConverter.ToUInt32(h, 36);
      var p = new byte[16]; if (!Fill(f, part, p) || !Link(p)) return odd;
      int table = BitConverter.ToInt32(p, 8), n = BitConverter.ToInt32(p, 12); if (table < 16 || table > 4096 || n < 1878) return odd;
      var t = new byte[18 * 8]; if (!Fill(f, part + table + 1860L * 8, t)) return odd;
      string bad = null; var px = new byte[PX];
      for (int i = 0; i < 18; i++) {
        long at = part + BitConverter.ToUInt32(t, i * 8), len = BitConverter.ToUInt32(t, i * 8 + 4);
        if (len == 48) continue;                                              // 빈 칸
        if (len != HEAD + PX || !Fill(f, at + HEAD, px)) { bad = odd; continue; }
        if (Array.IndexOf(Orig, BitConverter.ToString(sha.ComputeHash(px)).Replace("-", "")) >= 0) continue;   // 원래 얼굴
        for (int j = 0; j < PX; j += 4) if (px[j + 3] != 0 && (px[j] < 250 || px[j + 1] < 250 || px[j + 2] < 250)) return "has 얼굴 " + (1860 + i) + "번에 와룡 특기 그림이 들어 있습니다";   // 비었거나 흰색뿐이면 그림이 아님
      }
      if (bad != null) return bad;
    }
    if (!File.Exists(dc)) return "unknown rules 폴더에 Scenario0.dc 가 없습니다";
    using (var f = new FileStream(dc, FileMode.Open, FileAccess.Read, FileShare.ReadWrite)) {
      var b = new byte[1500 * 32]; if (!Fill(f, 0x19EE00, b)) return "unknown Scenario0.dc 의 크기가 아는 것과 다릅니다";
      for (int i = 2; i < b.Length; i += 32) if (b[i] != 0) return "unknown Scenario0.dc 가 무장마다 특기 그림을 고르게 돼 있는데 그림이 보이지 않습니다";
    }
    // 와룡특기 7.91 의 글 파일. 덕왕패치와 무장패치는 이 파일을 바꾸지 않는다. 와롵특기 2026.12.21 판은 이 파일이 다르다
    if (!File.Exists(msg)) return "unknown PK\\Msg 폴더에 S12MSG04.s12가 없습니다";
    using (var f = new FileStream(msg, FileMode.Open, FileAccess.Read, FileShare.ReadWrite)) using (var sha = SHA256.Create())
      if (BitConverter.ToString(sha.ComputeHash(f)).Replace("-", "") != "8D609D7AE88E8F2945A04CF16F1FA9FD5C1886A04693650F754BCAB4A9CF1710") return "unknown PK\\Msg\\S12MSG04.s12가 와룡특기 7.91의 것과 다릅니다";
    return "none";
  }
}
'@ }
function Pic() {
  $r = [IO.Path]::Combine($Game, 'resfiles_01.bin')
  if (-not (Test-Path -LiteralPath $r)) { return 'unknown 게임 폴더에 resfiles_01.bin 이 없습니다' }
  try { return [S12Emblem]::Look($r, [IO.Path]::Combine($Game, 'rules', 'Scenario0.dc'), [IO.Path]::Combine($Game, 'PK', 'Msg', 'S12MSG04.s12')) } catch { return 'unknown 그림 파일을 읽지 못했습니다' }
}
function Now() {
  $f = [IO.File]::Open($exe, 'Open', 'Read', 'ReadWrite')
  try { $b = New-Object byte[] 6; [void]$f.Seek($off, 'Begin'); if ($f.Read($b, 0, 6) -ne 6) { return '' }; return ([BitConverter]::ToString($b) -replace '-', '') } finally { $f.Close() }
}
$c = Now
if ($Mode -eq 'Status') { if ($c -eq $new) { 'STATE on' } elseif ($c -eq $old) { 'STATE off' } else { 'STATE lock other' }; 'PIC ' + (Pic); exit 0 }
if ($c -ne $old -and $c -ne $new) { Write-Host '멈춤: San12PK CostModZ.exe 의 그 자리를 다른 패치가 쓰고 있습니다. 아무것도 바꾸지 않았습니다.'; exit 3 }
if (Get-Process | Where-Object { $_.ProcessName -like 'San12*' }) { Write-Host '멈춤: 게임이 켜져 있습니다. 게임을 끈 뒤 다시 해 주세요. 아무것도 바꾸지 않았습니다.'; exit 4 }
if ($Mode -eq 'On' -and $c -eq $old) { $k = Pic; if ($k -ne 'none') { Write-Host "멈춤: $($k -replace '^(has|unknown) ', ''). 와룡특기 7.91(와특)에서만 쓸 수 있는 고침이라 넣지 않습니다. 아무것도 바꾸지 않았습니다."; exit 6 } }
$want = $(if ($Mode -eq 'On') { $new } else { $old }); $keep = $Mode -eq 'Off' -and $c -eq $new -and -not (Test-Path -LiteralPath $mark) -and (Pic) -eq 'none'
if ($c -eq $want) { Write-Host '이미 그 상태입니다. 바꾼 것이 없습니다.' }
else {
  $f = [IO.File]::Open($exe, 'Open', 'ReadWrite', 'None')
  try { [void]$f.Seek($off, 'Begin'); $b = $(if ($Mode -eq 'On') { [byte[]](0x90, 0xE9) } else { [byte[]](0x0F, 0x84) }); $f.Write($b, 0, 2); $f.Flush() } finally { $f.Close() }
  if ((Now) -ne $want) { Write-Host '오류: 쓰기 확인에 실패했습니다.'; exit 5 }
  if ($Mode -eq 'On') { [void][IO.Directory]::CreateDirectory((Split-Path $mark -Parent)); [IO.File]::WriteAllText($mark, 'on') }
  Write-Host $(if ($Mode -eq 'On') { '흰 사각형을 고쳤습니다.' } else { '흰 사각형 고침을 뺐습니다.' })
}
if ($keep) { [void][IO.Directory]::CreateDirectory((Split-Path $was -Parent)); [IO.File]::WriteAllText($was, 'was') }
if ($Mode -eq 'Off' -and (Test-Path -LiteralPath $mark)) { [IO.File]::Delete($mark) }
exit 0
