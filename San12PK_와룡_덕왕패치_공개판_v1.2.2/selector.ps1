# 와룡 덕왕패치 v1.2.2 — 골라서 적용하는 창 (Windows PowerShell 5.1, 적용.bat 이 엶)
#   이 창은 고르기만 합니다. 게임 파일을 읽고 쓰는 일은 모두 run.ps1 이 합니다(상태 읽기 -Status, 적용 -Pick, 되돌리기 -Restore, 와룡패치 깔기 -Install).
#   -NoShow : 창을 만들기만 하고 띄우지 않음(시험용)
param([switch]$NoShow)
$ErrorActionPreference = 'Stop'
Add-Type -AssemblyName System.Windows.Forms, System.Drawing
$here = $PSScriptRoot
$title = '와룡 덕왕패치 v1.2.2 - 골라서 적용하기'
$patchPs = Join-Path $here 'run.ps1'
$rememberFile = Join-Path $here 'game_folder.txt'   # 직접 고른 게임 폴더를 기억
trap { [void][System.Windows.Forms.MessageBox]::Show("창을 여는 중 오류가 났습니다. 게임 파일은 바꾸지 않았습니다.`n`n$_", $title, 'OK', 'Error'); break }

# ---- 고를 수 있는 것 (id 는 patch.ps1·run.ps1 의 이름과 같음) ----
# g = 묶음, n = 이름, a = 짧은 설명, def = 추천, t = 자세한 설명, need = 함께 켜야 하는 것, not = 함께 켤 수 없는 것
function Obj([string]$w) { $c = [int][char]$w[$w.Length - 1] - 0xAC00; if ($c % 28) { '을' } else { '를' } }
function M($id, $g, $n, $from, $city, $body, $def) {
  $fromS = $from -replace '·', ', '
  if ($id -eq 'gd') { $t = "어느 쪽에서 ${city}$(Obj $city) 공격하든 이 맵이 열립니다." }
  else { $t = "${fromS}에서 ${city}$(Obj $city) 공격할 때 이 맵이 열립니다. 다른 방향에서 공격하면 원래 ${city} 맵 그대로입니다." }
  $off = $(if ($id -eq 'gd') { "체크를 끄면 원래 ${city} 맵이 열립니다." } else { "체크를 끄면 ${fromS}에서 공격해도 원래 ${city} 맵이 열립니다." })
  @{ id=$id; g=$g; n=$n; a="$from → $city"; def=$def; t="$t`r`n`r`n$body`r`n`r`n$off" }
}
$groups = @(@('o', '무장과 시나리오'), @('f', '기능'), @('h', '역사 전투 맵'), @('c', '성벽 있는 대전맵'), @('p', '나머지 길의 맵 배치'))
$opts = @(
  @{ id='mj'; g='o'; n='무장 413명 추가'; a='삼국지14의 역사 무장'; def=$true
     t="삼국지14에 나오는 역사 무장 413명을 얼굴, 열전, 능력치, 특기와 함께 더합니다. 시나리오 20개에 등장 연도와 소속에 맞춰 들어갑니다.`r`n`r`n넣은 뒤 새로 시작한 게임부터 나옵니다. 얼굴 파일이 커서 넣고 빼는 데 1~3분 걸리고, 게임 폴더에 약 470MB가 더 필요합니다.`r`n`r`n신무장 편집의 앞쪽 110칸에 만든 신무장은 게임에 들어오지 않게 됩니다. 그 칸을 새 무장이 쓰기 때문입니다.`r`n`r`n초상, 열전, 능력치의 권리는 KOEI TECMO GAMES에 있습니다. 허락을 받지 않은 비상업 팬 제작물입니다.`r`n`r`n아래 두 시나리오에는 이 항목이 꼭 필요합니다." }
  @{ id='s26'; g='o'; n='시나리오 창천이사'; a='26번, 184년 2월'; def=$true; need=@('mj')
     t="황건이 막 일어난 184년 2월에서 시작하는 시나리오입니다. v1.1.0까지의 이름은 황건초창기였습니다. 37개 세력이 39개 도시를 나눠 가집니다. 황건은 업, 평원, 남피에서 시작합니다.`r`n`r`n기록에 맞춘 세력도 있지만, 많은 세력은 그 지방과 인연이 있는 인물로 정한 것입니다. 병력과 금, 군량도 정한 값입니다. 자세한 것은 parts\sc\scenarios\26_창천이사 폴더의 읽어주세요에 있습니다.`r`n`r`n무장 413명 추가가 필요합니다." }
  @{ id='s27'; g='o'; n='시나리오 동오멸망전'; a='27번, 279년, 이벤트 포함'; def=$true; need=@('mj')
     t="진나라가 여섯 길로 오나라를 치기 시작한 279년 11월에서 시작하는 어려운 가상 시나리오입니다. 진, 오, 수윤 세 세력이 있습니다.`r`n`r`n전용 이벤트도 함께 들어갑니다. 되살아난 제갈량 찾아가기, 진나라의 반년마다 부활, 여성 무장 만나기입니다. 이벤트는 이 시나리오에서만 나옵니다.`r`n`r`n역사와 다른 가상 이야기입니다. 279년에 이미 죽은 인물도 나옵니다.`r`n`r`n무장 413명 추가가 필요합니다. 이벤트 파일을 바꾸는 다른 패치와는 함께 쓸 수 없습니다." }
  @{ id='s29'; g='o'; n='시나리오 동오멸망전 무이벤트'; a='29번, 279년, 이벤트 없음'; def=$true; need=@('mj')
     t="동오멸망전(27번)에서 이벤트를 뺀 시나리오입니다. 게임의 시나리오 목록에는 「동오멸망2」로 나옵니다. 번호가 달라서 27번과 함께 넣어 두고 골라서 할 수 있습니다.`r`n`r`n제갈량 찾아가기, 반년마다 부활, 여성 무장 만나기가 없습니다. 제갈량, 제갈균, 황월영은 나오지 않고, 이벤트 때문에 빼 두었던 여성 무장 일곱 명은 처음부터 나옵니다. 도시와 세력, 병력은 27번과 같습니다.`r`n`r`n역사와 다른 가상 이야기입니다.`r`n`r`n무장 413명 추가가 필요합니다. 따로 낸 «동오멸망전 무이벤트 v1.0»과 같은 파일이라, 이미 넣었다면 들어 있는 것으로 나옵니다." }
  @{ id='bt'; g='f'; n='발탁무장 랜덤 특기·전법'; a='시골아조씨 님 v1.6.9, 쉬움'; def=$true
     t="발탁한 무장에게 특기와 전법이 랜덤으로 붙습니다. 시골아조씨 님의 발탁랜덤패치 v1.6.9를 난이도 «쉬움»으로 넣은 것입니다.`r`n`r`n다른 난이도로 쓰고 싶으면 그 프로그램으로 먼저 적용해 두세요. 그러면 이 패치는 그 자리를 손대지 않습니다.`r`n`r`n대기만성 발탁무장은 이 기능 위에서 돌아갑니다. 이 체크를 끄면 대기만성도 함께 꺼집니다." }
  @{ id='cls'; g='f'; n='포로 보물 몰수'; a='SRX 님, 매달 초'; def=$true
     t="포로로 잡힌 무장이 가진 보물을 매달 초에 가둔 세력의 군주에게 넘깁니다. SRX 님의 스크립트입니다.`r`n`r`n체크를 끄면 포로가 보물을 그대로 가지고 있습니다." }
  @{ id='cs'; g='f'; n='COST 제한 4단계'; a='모병량은 표준으로 고정'; def=$true
     t="새 게임을 시작할 때 게임 설정의 «COST제한»에서 25/50, 30/50, 35/70, 40/80 가운데 하나를 고를 수 있습니다.`r`n`r`n같은 설정 칸을 모병량이 함께 쓰기 때문에, 이 기능을 넣으면 모병량은 늘 표준입니다.`r`n`r`n체크를 끄면 원래 COST 설정으로 돌아갑니다. 이 기능을 켜고 시작한 세이브의 COST 설정은 다르게 읽힐 수 있습니다." }
  @{ id='hn'; g='f'; n='이름 한글 입력'; a='발탁·신무장 이름 칸'; def=$true
     t="발탁한 무장이나 신무장의 이름 칸에 한글을 그대로 칠 수 있습니다. 뷁어로 바꿔 넣지 않아도 되고, 뷁어로 치던 방식도 그대로 됩니다.`r`n`r`n성 2글자, 이름 2글자까지입니다. 웝, 흇, 힁, 힝은 게임 글꼴에 없어서 들어가지 않습니다. 한국어 윈도우에서만 됩니다.`r`n`r`n일본판 San12PK.exe가 함께 있으면 그쪽에도 넣습니다.`r`n`r`n따로 나온 «이름 한글 입력 패치»를 이미 켰다면 그대로 이어서 쓰면 됩니다." }
  @{ id='dr'; g='f'; n='일기토 등용 이벤트'; a='한 달에 8% 확률'; def=$false
     t="우리 무장이 같은 도시의 재야 무장에게 일기토 도전을 받습니다. 이기면 그 무장이 우리 편이 되고, 지거나 비기면 이웃 도시로 떠납니다. 도전은 거절할 수 있습니다.`r`n`r`n내 차례가 시작될 때 한 달에 8% 확률로 일어나고, 무력 75 이상, 충성 90 이상인 우리 무장이 나섭니다. 하던 세이브에서도 나옵니다.`r`n`r`n게임 진행을 바꾸는 기능이라 처음에는 꺼져 있습니다.`r`n`r`n따로 나온 «일기토 등용 이벤트 패치»를 이미 켰다면 그 값(확률 등)을 그대로 둡니다." }
  @{ id='lb'; g='f'; n='대기만성 발탁무장'; a='발탁무장 열 명 중 세 명쯤'; def=$false; need=@('bt')
     t="발탁한 무장 열 명 중 세 명쯤이 대기만성이 됩니다. 처음에는 평범하지만 쓸수록 남들보다 많이 자랍니다.`r`n`r`n능력이 많이 자라는 능력형, 숨은 특기가 생기는 특기형, 둘 다인 능력+특기가 있습니다. 무장정보 창의 cost 옆에서 볼 수 있습니다.`r`n`r`n게임 진행을 바꾸는 기능이라 처음에는 꺼져 있습니다. 발탁무장 랜덤 특기·전법이 필요합니다." }
  @{ id='bg'; g='f'; n='발탁 코스트 뽑기'; a='능력을 써서 1~10 뽑기'; def=$false; not='bc'
     t="발탁무장이 수행에서 돌아올 때 능력을 5, 10, 20 가운데 얼마나 쓸지 묻고, 쓴 만큼 좋은 확률로 코스트를 뽑습니다. 하지 않으면 와룡 원래 값인 7입니다.`r`n`r`n능력을 많이 쓸수록 낮은 코스트가 잘 나옵니다.`r`n`r`n게임 진행을 바꾸는 기능이라 처음에는 꺼져 있습니다. «발탁 코스트를 능력 합으로»와는 하나만 고를 수 있습니다." }
  @{ id='bc'; g='f'; n='발탁 코스트를 능력 합으로'; a='능력 합에 따라 3~7'; def=$false; not='bg'
     t="발탁무장의 코스트가 늘 7이 아니라 통솔, 무력, 지력, 정치의 합에 따라 정해집니다.`r`n`r`n합이 274 이하면 3, 275부터 4, 300부터 5, 325부터 6, 350 이상이면 7입니다.`r`n`r`n켠 뒤 수행에서 돌아오는 발탁무장부터 적용됩니다. «발탁 코스트 뽑기»와는 하나만 고를 수 있습니다." }
  @{ id='sf'; g='f'; n='출진 유령 무장 고침'; a='원래 있던 버그 수정'; def=$true
     t="도시가 함락될 때 출진해 있던 무장이 «출진» 상태로 남아 아무 데도 못 쓰게 되는 버그를 고칩니다.`r`n`r`n매달 초에 그런 무장을 찾아 자기 세력의 도시로 돌려보냅니다. 이미 그렇게 된 세이브의 무장도 돌아옵니다." }
  @{ id='wb'; g='f'; n='흰 사각형 고치기'; a='무장 정보 창'; def=$true
     t="와룡패치에서 무장 정보 창에 흰 사각형이 뜨는 문제를 고칩니다. 와룡패치가 이미 깔려 있어도 고쳐집니다.`r`n`r`n※ 와룡특기 7.91(와특) 전용입니다. 와특 PK(와롵특기 등)에서는 쓰면 안 됩니다. 그 자리에 와룡 특기 그림을 그리지 않게 하는 고침이라, 나와야 할 그림까지 사라집니다.`r`n`r`n게임 파일을 살펴 와특으로 확인되면 처음부터 체크하고, 아니면 고를 수 없게 막습니다." }
  @{ id='nj'; g='f'; n='내정 튕김 고침'; a='원래 있던 버그 수정'; def=$true
     t="내정을 처리하다가 게임이 꺼질 수 있던 버그를 막습니다. 맞는 무장이 한 명도 없을 때 빈 목록을 읽던 것이 원인입니다.`r`n`r`n시골아조씨 님의 용주패치에서 가져왔습니다." }
  @{ id='rm'; g='f'; n='입체 지도와 사계절'; a='지도 확대 포함'; def=$true
     t="전략 지도가 산줄기가 솟은 입체 그림으로 바뀌고, 달에 맞춰 봄·여름·가을·겨울 색이 됩니다. 전투하는 전장도 계절 색으로 바뀝니다.`r`n`r`n도시마다 성 그림 대신 세력 색 방패가 서고 군주의 성씨가 적힙니다. 지도에서 마우스 휠을 굴리면 2배까지 커지고, 커진 채로 끌면 움직입니다.`r`n`r`n날씨는 그림으로만 나오고 부대 능력은 바꾸지 않습니다. 성도·재동·강주·운남의 전장은 눈이 드문 곳이라 겨울에도 눈 색을 쓰지 않습니다.`r`n`r`n시골아조씨 님의 용주패치에서 가져와 고쳤습니다. 실행 파일이 약 27MB 커집니다. 체크를 끄면 원래 지도로 돌아갑니다." }
  @{ id='cm'; g='f'; n='주도와 도시 특성 표기'; a='입체 지도를 확대했을 때'; def=$true; need=@('rm')
     t="전략 지도를 확대하면 주마다 하나씩인 주도(州都) 13곳에 붉은 네모 관인(州)이, 대도시·농업·상업·의료 도시에 대·농·상·의 동그라미가 보입니다. 통상 도시에는 표시가 없습니다.`r`n`r`n입체 지도의 확대에서만 나오므로 «입체 지도와 사계절»이 함께 필요합니다." }
  @{ id='db'; g='f'; n='전투 중 등짝 보기'; a='전투 화면의 무장 정보'; def=$true
     t="전투 화면의 무장 설명 상자에 등짝 이름 셋이 한 줄에 보라·초록·파랑 칸으로 나옵니다. 설명 글은 나오지 않고, 효과도 바뀌지 않습니다.`r`n`r`n시골아조씨 님의 용주패치에서 가져왔습니다." }
  @{ id='mc'; g='f'; n='상인과 상인회장'; a='달마다 찾아오는 상점과 이야기'; def=$false
     t="달이 바뀌어 내 차례가 시작될 때 상인이 군단장을 찾아옵니다. 보물, 용병, 병장을 사고 금과 병량을 맞바꿀 수 있습니다.`r`n`r`n군단장과 같은 도시에 있는 여성 무장에게는 상인회장이 찾아옵니다. 거래를 거듭하면 친해지고, 나누는 이야기와 값이 달라집니다.`r`n`r`n상인회장은 가상의 인물입니다. 산 물건과 친한 정도는 세이브에 남습니다.`r`n`r`n게임 진행을 바꾸는 기능이라 처음에는 꺼져 있습니다." }
  @{ id='ic'; g='f'; n='길 중간 요격'; a='성 전투 전에 들판 전투'; def=$false
     t="도시를 치러 가는 길에서 들판 전투가 먼저 벌어질 수 있습니다. 내가 낀 전투에서만, 50% 확률로 일어납니다.`r`n`r`n내 도시가 공격받으면 나가서 요격할지 묻습니다. 내가 공격할 때는 수비 쪽 병력이 나보다 많거나 같으면 상대가 길로 나옵니다.`r`n`r`n큰 강을 건너는 길은 도하, 나머지 길은 분지에서 싸웁니다. 두 맵 모두 성벽과 성문이 없습니다. `r`n`r`n성문이 없는 역사 전투 맵 다섯(가정, 유수구, 박망, 계교, 적벽)은 그 맵이 열리던 길의 요격 들판이 됩니다. 이 다섯 길에서는 확률 없이 반드시 들판 전투가 먼저 벌어지고, 이어지는 성 전투는 그 도시의 원래 성 맵에서 합니다. 내가 수비일 때 요격하지 않겠다고 하면 역사 맵을 건너뛰고 바로 성 전투를 합니다. 성문이 있는 역사 전투 맵이 열리는 방향과 허창을 칠 때는 요격이 없습니다.`r`n`r`n공격 쪽이 들판에서 지면 공격이 끝나고, 이기면 남은 부대로 성 전투를 합니다. 성 전투에서 지거나 퇴각하면 들판에서 잡은 포로도 풀려납니다.`r`n`r`n시골아조씨 님의 요격 시험판을 바탕으로 만들었습니다.`r`n`r`n게임 진행을 바꾸는 기능이라 처음에는 꺼져 있습니다." }
  (M 'jt' 'h' '가정' '장안' '천수' "부수는 성문은 없습니다. 작은 성은 열린 성문으로만 들어갑니다.`r`n병법진 1개, 강화진 1개, 중립 진 2개" $true)
  (M 'jq' 'h' '계교' '남피' '업' "성이 없는 맵입니다.`r`n병법진 1개, 중립 진 4개" $true)
  (M 'gd' 'h' '관도' '모든 방향' '허창' "성문 3개`r`n병법진 1개, 중립 진 5개" $true)
  (M 'bw' 'h' '박망' '허창' '완' "성이 없는 맵입니다. 걸어서 지나가는 숲이 있습니다.`r`n병법진 1개, 강화진 2개, 중립 진 3개" $true)
  (M 'bm' 'h' '백마' '업' '복양' "성문 1개 (내구 800)`r`n병법진 1개, 중립 진 2개" $true)
  (M 'sy' 'h' '상용' '양양' '상용' "성문 2개 (내구 800, 800)`r`n병법진 1개, 강화진 5개" $true)
  (M 'sj' 'h' '석정' '수춘' '여강' "성문 1개 (내구 1200)`r`n병법진 1개, 강화진 3개, 중립 진 1개" $true)
  (M 'sz' 'h' '소요진' '여강' '수춘' "낙양 맵을 바탕으로 왼쪽 아래 다리를 끊었습니다.`r`n성문 내구 1200과 200, 병법진 300, 중립 진 2개" $true)
  (M 'yk' 'h' '역경' '남피' '계' "성문 3개 (내구 1200, 400, 200)`r`n병법진 1개, 강화진 2개, 중립 진 1개" $true)
  (M 'ys' 'h' '유수구' '수춘' '건업' "성이 없는 맵입니다.`r`n병법진 1개, 중립 진 2개" $true)
  (M 'yl' 'h' '이릉' '영안' '강릉' "성문 1개 (내구 1200)`r`n병법진 1개, 중립 진 5개" $true)
  (M 'jp' 'h' '장판파' '신야' '양양' "성문 3개 (내구 400, 400, 200)`r`n병법진 1개, 강화진 1개, 중립 진 3개" $true)
  (M 'cb' 'h' '적벽' '강릉' '시상' "성이 없는 맵입니다. 강 위에 이어 묶은 배를 밟고 싸웁니다.`r`n병법진 1개, 강화진 1개, 중립 진 3개" $true)
  (M 'gj' 'c' '숲·절벽' '운남' '강주' "성문 3개 (내구 1200, 600, 200)`r`n병법진 1개, 강화진 2개, 중립 진 1개" $false)
  (M 'ml' 'c' '장성' '강릉' '무릉' "성문 3개 (내구 1100, 800, 800)`r`n병법진 1개, 강화진 2개, 중립 진 1개" $false)
  (M 'gh' 'c' '팔진' '시상' '강하' "성문 3개 (내구 800, 800, 800)`r`n병법진 1개, 강화진 3개, 중립 진 1개" $false)
  @{ id='ps'; g='p'; n='SRX 님 배치'; a='열다섯 도시의 맵 바꾸기'; def=$false; not='pg'
     t="도시마다 나오는 맵을 SRX 님의 맵 패치대로 바꿉니다. 위의 역사 전투 맵과 성벽 있는 대전맵은 정해진 방향에서 그대로 열리고, 나머지 방향에서만 이 배치가 나옵니다.`r`n`r`n무릉 = 평지, 영릉 = 도하, 장사 = 산악, 계양·평원 = 장성, 강릉·소패 = 팔진(대전맵)`r`n완·회계 = 운남, 여남 = 강주, 진양 = 한중 둘째, 복양 = 허창`r`n여강 = 낙양 둘째, 북평 = 장안 둘째, 남피 = 성도 둘째`r`n`r`n운남 맵이 나오는 완과 회계에는 독무가 나오지 않고, 그 성 원래의 병법진 효과가 나옵니다. SRX 님이 새로 그린 관문과 성벽(북평, 서량, 건업)은 들어 있지 않습니다.`r`n`r`n시나리오 파일은 바꾸지 않습니다. 하던 세이브에서도 나오고, 체크를 끄면 원래 맵으로 돌아갑니다. 시골아조씨 님 배치와는 하나만 고를 수 있습니다." }
  @{ id='pg'; g='p'; n='시골아조씨 님 배치'; a='열일곱 도시의 맵 바꾸기'; def=$false; not='ps'
     t="도시마다 나오는 맵을 시골아조씨 님의 용주패치에 든 배치대로 바꿉니다. 위의 역사 전투 맵과 성벽 있는 대전맵은 정해진 방향에서 그대로 열리고, 나머지 방향에서만 이 배치가 나옵니다.`r`n`r`n강릉 = 업, 무릉 = 수춘, 신야 = 여강, 회계 = 영안, 복양 = 허창`r`n북해 = 건업, 평원 = 양양, 진류 = 완, 장사 = 장안, 완 = 성도`r`n계·계양 = 운남, 여강·천수 = 낙양 둘째, 남피 = 성도 둘째, 여남 = 한중 둘째`r`n북평 = 장안 둘째(계와 남피에서 공격할 때만)`r`n`r`n운남 맵이 나오는 계와 계양에는 독무가 나오지 않고, 그 성 원래의 병법진 효과가 나옵니다.`r`n`r`n시나리오 파일은 바꾸지 않습니다. 하던 세이브에서도 나오고, 체크를 끄면 원래 맵으로 돌아갑니다. SRX 님 배치와는 하나만 고를 수 있습니다." }
)
# 상인회장과 요격은 자료가 묶음에 들어 있을 때만 보인다. run.ps1 도 같은 파일로 가린다
if (-not (Test-Path -LiteralPath (Join-Path $here 'parts\mc\data\files.txt'))) { $opts = @($opts | Where-Object { $_.id -ne 'mc' }) }
if (-not (Test-Path -LiteralPath (Join-Path $here 'parts\ic\data\cave.bin'))) { $opts = @($opts | Where-Object { $_.id -ne 'ic' }) }
$byId = @{}; foreach ($o in $opts) { $byId[$o.id] = $o }

# ---- 게임 폴더 찾기 ----
function HasGame([string]$d) {
  if (-not $d) { return $false }
  foreach ($n in 'San12PK CostModZ.exe', 'San12PK.exe', 'San12WPK.exe') { try { if ([System.IO.File]::Exists([System.IO.Path]::Combine($d, $n))) { return $true } } catch { return $false } }
  return $false
}
function IsVanilla([string]$d) {
  # 스팀판만 있고 와룡패치 실행 파일이 없음
  return ([System.IO.File]::Exists([System.IO.Path]::Combine($d, 'San12WPK.exe')) -and -not [System.IO.File]::Exists([System.IO.Path]::Combine($d, 'San12PK CostModZ.exe')) -and -not [System.IO.File]::Exists([System.IO.Path]::Combine($d, 'San12PK.exe')))
}
function FindGame() {
  $c = New-Object System.Collections.Generic.List[string]
  try { if ([System.IO.File]::Exists($rememberFile)) { $c.Add([System.IO.File]::ReadAllText($rememberFile).Trim()) } } catch {}
  $c.Add((Split-Path $here -Parent)); $c.Add($here)
  $steam = @()
  foreach ($r in @(@('HKCU:\Software\Valve\Steam', 'SteamPath'), @('HKLM:\SOFTWARE\WOW6432Node\Valve\Steam', 'InstallPath'))) {
    try { $v = (Get-ItemProperty -Path $r[0] -ErrorAction Stop).($r[1]); if ($v) { $steam += ($v -replace '/', '\') } } catch {}
  }
  foreach ($s in $steam) {
    $c.Add([System.IO.Path]::Combine($s, 'steamapps\common\San12WPK'))
    try {
      $vdf = [System.IO.File]::ReadAllText([System.IO.Path]::Combine($s, 'steamapps\libraryfolders.vdf'))
      foreach ($m in [regex]::Matches($vdf, '"path"\s+"([^"]+)"')) { $c.Add([System.IO.Path]::Combine(($m.Groups[1].Value -replace '\\\\', '\'), 'steamapps\common\San12WPK')) }
    } catch {}
  }
  $c.Add('C:\Program Files (x86)\Steam\steamapps\common\San12WPK'); $c.Add('D:\Program Files (x86)\Steam\steamapps\common\San12WPK')
  foreach ($d in $c) { if (HasGame $d) { return $d } }
  return ''
}

# ---- 상태 ----
$clash = '다른 모드와 겹칩니다: *'   # run.ps1 이 적는 «다른 모드 때문에 못 넣는» 까닭의 첫머리
$S = @{ src=''; gridErr=0; view=''; game=''; cur=@{}; on=@{}; lock=@{}; base='unknown'; jpOnly=$false; ready=$false; busy=$false; proc=$null; kind=''; out=''; count=0; other=@(); new=@(); ban=@{}; told='' }

# ---- 창 ----
[System.Windows.Forms.Application]::EnableVisualStyles()
# 화면 배율(125%, 150% 등)에서 글자가 흐려지지 않게 한다. 아래 자리·크기는 100% 기준으로 적고 $dpiK 를 곱해 쓴다.
try { Add-Type -Namespace WrSel -Name Dpi -MemberDefinition '[DllImport("user32.dll")] public static extern bool SetProcessDPIAware(); [DllImport("user32.dll")] public static extern bool ShowWindow(System.IntPtr h, int n);'; [void][WrSel.Dpi]::SetProcessDPIAware() } catch {}
$dpiK = 1.0; try { $gr0 = [System.Drawing.Graphics]::FromHwnd([IntPtr]::Zero); $dpiK = $gr0.DpiX / 96.0; $gr0.Dispose() } catch {}
function Px([double]$v) { [int][Math]::Round($v * $dpiK) }
$cInk = [System.Drawing.Color]::FromArgb(27, 27, 27); $cGrey = [System.Drawing.Color]::FromArgb(95, 95, 95)
$cIn = [System.Drawing.Color]::FromArgb(31, 107, 52); $cNew = [System.Drawing.Color]::FromArgb(0, 80, 181); $cDel = [System.Drawing.Color]::FromArgb(176, 28, 28)
$font = New-Object System.Drawing.Font('Malgun Gothic', 9.5); $fontB = New-Object System.Drawing.Font('Malgun Gothic', 9.5, [System.Drawing.FontStyle]::Bold)
$form = New-Object System.Windows.Forms.Form
$form.Text = $title; $form.Font = $font; $form.StartPosition = 'CenterScreen'; $form.AutoScaleMode = 'None'
$area = [System.Windows.Forms.Screen]::PrimaryScreen.WorkingArea
$W = [Math]::Min(1040, [int]($area.Width / $dpiK) - 20); $H = [Math]::Min(800, [int]($area.Height / $dpiK) - 60)
$form.ClientSize = New-Object System.Drawing.Size((Px $W), (Px $H))
$form.MinimumSize = New-Object System.Drawing.Size((Px 900), (Px ([Math]::Min(620, $H))))
function Put($ctl, $x, $y, $w, $h, $anchor) { $ctl.SetBounds((Px $x), (Px $y), (Px $w), (Px $h)); $ctl.Anchor = $anchor; $form.Controls.Add($ctl) }

$lbGame = New-Object System.Windows.Forms.Label; $lbGame.Text = '게임 폴더'; $lbGame.TextAlign = 'MiddleLeft'; Put $lbGame 16 14 70 28 'Top,Left'
$tbGame = New-Object System.Windows.Forms.TextBox; $tbGame.ReadOnly = $true; $tbGame.BackColor = [System.Drawing.Color]::White; Put $tbGame 88 16 ($W - 88 - 160) 26 'Top,Left,Right'
$btGame = New-Object System.Windows.Forms.Button; $btGame.Text = '다른 폴더 고르기'; Put $btGame ($W - 148) 13 132 30 'Top,Right'

# 목록은 표(DataGridView)로 그린다. 켬/끔은 $S.on 에 들고 있고 표는 보여 주기만 한다.
$gv = New-Object System.Windows.Forms.DataGridView
$gv.ReadOnly = $true; $gv.AllowUserToAddRows = $false; $gv.AllowUserToDeleteRows = $false; $gv.AllowUserToResizeRows = $false; $gv.AllowUserToResizeColumns = $false
$gv.RowHeadersVisible = $false; $gv.ColumnHeadersVisible = $false; $gv.MultiSelect = $false; $gv.SelectionMode = 'FullRowSelect'; $gv.CellBorderStyle = 'None'; $gv.BorderStyle = 'FixedSingle'
$gv.BackgroundColor = [System.Drawing.Color]::White; $gv.ScrollBars = 'Vertical'; $gv.StandardTab = $true; $gv.RowTemplate.Height = Px 25; $gv.ShowCellToolTips = $false
$gv.DefaultCellStyle.SelectionBackColor = [System.Drawing.Color]::FromArgb(204, 232, 255); $gv.DefaultCellStyle.SelectionForeColor = $cInk; $gv.DefaultCellStyle.ForeColor = $cInk
$cc = New-Object System.Windows.Forms.DataGridViewCheckBoxColumn; $cc.Width = Px 38; [void]$gv.Columns.Add($cc)
foreach ($x in @(188, 100, 96)) { $c1 = New-Object System.Windows.Forms.DataGridViewTextBoxColumn; $c1.Width = Px $x; [void]$gv.Columns.Add($c1) }
$gv.Columns[2].AutoSizeMode = 'Fill'; $gv.Columns[3].DefaultCellStyle.Alignment = 'MiddleRight'; $gv.Columns[3].DefaultCellStyle.Padding = New-Object System.Windows.Forms.Padding(0, 0, (Px 8), 0)
$rowOf = @{}; $grpRow = @{}
$cBlue = [System.Drawing.Color]::FromArgb(0, 51, 153)
foreach ($g in $groups) {
  $i = $gv.Rows.Add(); $r = $gv.Rows[$i]; $grpRow[$g[0]] = $r
  # 제목 줄에는 체크 칸이 없다. 체크 칸 열의 빈 값(false)을 물려받으면 표가 오류 창을 띄우므로 빈 글자로 정해 둔다
  $r.Cells[0] = New-Object System.Windows.Forms.DataGridViewTextBoxCell; $r.Cells[0].Style.NullValue = ''; $r.Cells[0].Value = ''
  $r.DefaultCellStyle.BackColor = [System.Drawing.Color]::FromArgb(243, 246, 251); $r.DefaultCellStyle.SelectionBackColor = $r.DefaultCellStyle.BackColor
  $r.Cells[1].Style.Font = $fontB; $r.Cells[1].Style.ForeColor = $cBlue; $r.Cells[1].Style.SelectionForeColor = $cBlue; $r.Cells[1].Value = $g[1]
  $r.Cells[3].Style.ForeColor = $cGrey; $r.Cells[3].Style.SelectionForeColor = $cGrey
  foreach ($o in $opts) {
    if ($o.g -ne $g[0]) { continue }
    $i = $gv.Rows.Add(); $r = $gv.Rows[$i]; $r.Tag = $o.id; $rowOf[$o.id] = $r; $S.on[$o.id] = $false
    $r.Cells[0].Value = $false; $r.Cells[1].Value = $o.n; $r.Cells[2].Value = $o.a; $r.Cells[2].Style.ForeColor = [System.Drawing.Color]::FromArgb(68, 68, 68)
  }
}
$gv.Add_DataError({ param($src, $e) $e.ThrowException = $false; $S.gridErr++ })   # 표가 스스로 오류 창을 띄우지 않게 함(시험에서는 0 이어야 함)
Put $gv 16 54 540 ($H - 54 - 66) 'Top,Bottom,Left'

$pn = New-Object System.Windows.Forms.Panel; $pn.BackColor = [System.Drawing.Color]::FromArgb(250, 250, 250); $pn.BorderStyle = 'FixedSingle'
Put $pn 568 54 ($W - 568 - 16) ($H - 54 - 66) 'Top,Bottom,Left,Right'
$pw = $pn.ClientSize.Width; $ph = $pn.ClientSize.Height
$pic = New-Object System.Windows.Forms.PictureBox; $pic.SizeMode = 'Zoom'; $pic.SetBounds((Px 12), (Px 12), ($pw - (Px 24)), [int](($pw - (Px 24)) * 0.7225)); $pic.Anchor = 'Top,Left,Right'; $pic.BackColor = $pn.BackColor; $pn.Controls.Add($pic)
$lbName = New-Object System.Windows.Forms.Label; $lbName.Font = New-Object System.Drawing.Font('Malgun Gothic', 13, [System.Drawing.FontStyle]::Bold); $lbName.Anchor = 'Top,Left,Right'; $pn.Controls.Add($lbName)
$tbText = New-Object System.Windows.Forms.TextBox; $tbText.Multiline = $true; $tbText.ReadOnly = $true; $tbText.BorderStyle = 'None'; $tbText.BackColor = $pn.BackColor; $tbText.TabStop = $false; $tbText.ScrollBars = 'None'
$tbText.Anchor = 'Top,Bottom,Left,Right'; $pn.Controls.Add($tbText)
$lbBase = New-Object System.Windows.Forms.Label; $lbBase.ForeColor = $cGrey; $lbBase.Font = New-Object System.Drawing.Font('Malgun Gothic', 8.5)
$lbBase.Text = "항상 들어가는 것: 출진 미리보기 튕김 수정, 전투 AI 수정`r`n일본판 San12PK.exe에는 성벽 있는 대전맵 3곳과 이름 한글 입력만 들어갑니다."
$lbBase.SetBounds((Px 12), ($ph - (Px 80)), ($pw - (Px 24)), (Px 72)); $lbBase.Anchor = 'Bottom,Left,Right'; $pn.Controls.Add($lbBase)

# 첫 그림: 창을 열면 오른쪽 칸 전체를 덮고, 목록에서 항목을 누르면 사라진다. 칸 비율이 다르면 남는 자리는 그림 아래쪽의 어두운 색
$cover = New-Object System.Windows.Forms.PictureBox; $cover.SizeMode = 'Zoom'; $cover.Dock = 'Fill'; $cover.BackColor = [System.Drawing.Color]::FromArgb(16, 10, 17); $cover.Visible = $false; $pn.Controls.Add($cover); $cover.BringToFront()

# 와룡패치가 없는 게임이면 오른쪽 칸을 덮는 «와룡패치 먼저 깔기». 원본 파일은 이용자가 받아 둔 것을 고른다
# 숨어 있는 칸은 창이 저절로 크기를 맞춰 주지 않으므로, 보일 때마다 LayInstall 이 지금 폭에 맞춰 위에서부터 자리를 잡는다
$ins = New-Object System.Windows.Forms.Panel; $ins.AutoScroll = $true; $ins.BackColor = $pn.BackColor; $ins.Visible = $false; $pn.Controls.Add($ins)
function FlowInstall([int]$iw) {
  $m = Px 12; $w = $iw - 2 * $m; $script:insY = Px 16
  function Row($ctl, [int]$gap) { $h = $ctl.GetPreferredSize((New-Object System.Drawing.Size($w, 0))).Height + (Px 2); $ctl.SetBounds($m, $script:insY, $w, $h); $script:insY += $h + (Px $gap) }
  Row $inTitle 8; Row $inText 12
  $inFile.SetBounds($m, ($script:insY + (Px 3)), ($w - (Px 114)), (Px 26)); $inPick.SetBounds(($iw - $m - (Px 108)), $script:insY, (Px 108), (Px 32)); $script:insY += Px 46
  $inCostL.SetBounds($m, $script:insY, (Px 144), (Px 26)); $inCost.SetBounds(($m + (Px 146)), $script:insY, [Math]::Min((Px 150), ($w - (Px 146))), (Px 26)); $script:insY += Px 31
  Row $inNote 14
  $inGo.SetBounds($m, $script:insY, (Px 150), (Px 38)); $script:insY += Px 50
  Row $inTail 8
}
function LayInstall() {
  $ins.AutoScrollPosition = New-Object System.Drawing.Point(0, 0)
  $ins.SetBounds(0, 0, $pn.ClientSize.Width, $pn.ClientSize.Height)
  FlowInstall $ins.Width
  if ($script:insY -gt $ins.Height) { FlowInstall ($ins.Width - [System.Windows.Forms.SystemInformation]::VerticalScrollBarWidth) }
}
$inTitle = New-Object System.Windows.Forms.Label; $inTitle.Font = $lbName.Font; $inTitle.Text = '와룡패치 먼저 깔기'; $ins.Controls.Add($inTitle)
$inText = New-Object System.Windows.Forms.Label
$inText.Text = "이 게임에는 와룡패치가 없습니다. 덕왕패치는 와룡패치 위에 들어가므로 먼저 깔아야 합니다.`r`n`r`n1. «와룡특기 한방패치.zip»(1,243,546,808바이트)을 배포처에서 받아 주세요. 이 묶음에는 들어 있지 않습니다. 이름이 비슷한 다른 판(2026.12.21판 등)은 파일이 달라서 멈춥니다.`r`n2. 풀지 말고 아래에서 그 파일을 고른 뒤 «와룡패치 깔기»를 누르세요."
$ins.Controls.Add($inText)
$inFile = New-Object System.Windows.Forms.TextBox; $inFile.ReadOnly = $true; $inFile.BackColor = [System.Drawing.Color]::White; $ins.Controls.Add($inFile)
$inPick = New-Object System.Windows.Forms.Button; $inPick.Text = '파일 고르기'; $ins.Controls.Add($inPick)
$inCostL = New-Object System.Windows.Forms.Label; $inCostL.Text = '와룡패치의 코스트 제한'; $inCostL.TextAlign = 'MiddleLeft'; $ins.Controls.Add($inCostL)
$inCost = New-Object System.Windows.Forms.ComboBox; $inCost.DropDownStyle = 'DropDownList'; foreach ($x in '최상급 25/50', '상급자 30/50', '중급자 35/70', '초심자 40/80', '무제한') { [void]$inCost.Items.Add($x) }; $inCost.SelectedIndex = 2; $ins.Controls.Add($inCost)
$inNote = New-Object System.Windows.Forms.Label; $inNote.ForeColor = $cGrey; $inNote.Text = '덕왕패치의 «COST 제한 4단계»를 켜면 새 게임을 시작할 때 다시 고릅니다. 한방패치 기본값과 달리 도시버프가 켜집니다.'; $ins.Controls.Add($inNote)
$inGo = New-Object System.Windows.Forms.Button; $inGo.Text = '와룡패치 깔기'; $inGo.Font = $fontB; $inGo.Enabled = $false; $ins.Controls.Add($inGo)
$inTail = New-Object System.Windows.Forms.Label; $inTail.ForeColor = $cGrey; $inTail.Text = "1~5분 걸리고, 디스크에 7GB쯤 비어 있어야 합니다. 바뀌는 파일은 게임 폴더의 _waryong_backup_ 폴더에 남겨 둡니다. 끝나면 이 창에서 이어서 덕왕패치를 넣으면 됩니다."; $ins.Controls.Add($inTail)
function ShowInstall() {
  $o = [System.IO.Path]::Combine($here, 'parts', 'wr', 'originals')
  if (-not $S.src) { try { if (@([System.IO.Directory]::GetFiles($o) | Where-Object { $_ -match '\.(zip|7z|rar)$' }).Count) { $S.src = $o } } catch {} }
  $inFile.Text = $S.src; $inGo.Enabled = [bool]$S.src -and -not $S.busy; $inPick.Enabled = -not $S.busy; $inCost.Enabled = -not $S.busy
  LayInstall; $ins.Visible = $true; $ins.BringToFront(); $S.view = 'install'
}

$btDef = New-Object System.Windows.Forms.Button; $btDef.Text = '추천대로 고르기'; Put $btDef 16 ($H - 52) 128 36 'Bottom,Left'
$btOff = New-Object System.Windows.Forms.Button; $btOff.Text = '전부 되돌리기'; Put $btOff 152 ($H - 52) 118 36 'Bottom,Left'
$pb = New-Object System.Windows.Forms.ProgressBar; $pb.Style = 'Marquee'; $pb.MarqueeAnimationSpeed = 30; $pb.Visible = $false; Put $pb 282 ($H - 40) 120 12 'Bottom,Left'
$lbSum = New-Object System.Windows.Forms.Label; $lbSum.TextAlign = 'MiddleRight'; $lbSum.AutoEllipsis = $true; Put $lbSum 410 ($H - 56) ($W - 410 - 152) 44 'Bottom,Left,Right'
$btGo = New-Object System.Windows.Forms.Button; $btGo.Text = '적용하기'; $btGo.Font = $fontB; $btGo.FlatStyle = 'Flat'; $btGo.FlatAppearance.BorderSize = 0; Put $btGo ($W - 140) ($H - 52) 124 36 'Bottom,Right'

# ---- 보이기 ----
# $S.view = 지금 오른쪽 칸에 보이는 것: 'first'(첫 그림), 'done'(적용 끝), 그 밖에는 항목 id
function LoadPic([string]$name) {
  # 그림이 없거나 깨졌으면 $null. 그림 때문에 적용을 못 하는 일이 없게 한다. (새 Bitmap 에 옮겨 그려서 끝까지 읽히는지 여기서 확인)
  $ms = $null; $im = $null
  try {
    $ms = New-Object System.IO.MemoryStream(,[System.IO.File]::ReadAllBytes([System.IO.Path]::Combine($here, 'images', "$name.jpg")))
    $im = [System.Drawing.Image]::FromStream($ms); return (New-Object System.Drawing.Bitmap($im))
  } catch { return $null } finally { if ($im) { $im.Dispose() }; if ($ms) { $ms.Dispose() } }
}
function SetPic($box, $im) { $old = $box.Image; $box.Image = $im; if ($old) { $old.Dispose() } }
function ShowRight($im, [string]$name, [string]$t) {
  $cover.Visible = $false; $ins.Visible = $false; SetPic $cover $null; SetPic $pic $im
  $pic.Visible = ($null -ne $pic.Image)
  # 그림은 지금 폭에 맞추되, 아래에 이름과 설명이 들어갈 자리(190)는 남긴다
  $pic.Height = [Math]::Max((Px 60), [Math]::Min([int]($pic.Width * 0.7225), $lbBase.Top - (Px 12) - (Px 190)))
  $y = $(if ($pic.Image) { $pic.Bottom + (Px 10) } else { Px 14 })
  $lbName.SetBounds((Px 9), $y, ($pn.ClientSize.Width - (Px 20)), (Px 30)); $lbName.Text = $name
  $tbText.SetBounds((Px 12), ($y + (Px 36)), ($pn.ClientSize.Width - (Px 24)), [Math]::Max((Px 40), $lbBase.Top - $y - (Px 42))); $tbText.Text = $t
  # 설명이 칸보다 길 때만 굴림 막대
  $need = [System.Windows.Forms.TextRenderer]::MeasureText($t, $tbText.Font, (New-Object System.Drawing.Size(($tbText.Width - 8), 0)), 'WordBreak,TextBoxControl').Height
  $tbText.ScrollBars = $(if ($need -gt $tbText.Height) { 'Vertical' } else { 'None' })
}
function ShowDetail([string]$id) {
  $o = $byId[$id]; $S.sel = $id; $S.view = $id
  $t = $o.t; if ($S.ban[$id] -and -not $S.lock[$id]) { $t = "이 게임에서는 쓸 수 없습니다: $($S.ban[$id]). 지금 들어 있으므로 적용하면 뺍니다.`r`n`r`n$t" }
  if ($S.lock[$id]) { $t = "지금은 바꿀 수 없습니다: $($S.lock[$id].TrimEnd('.')).`r`n`r`n$t" }
  ShowRight (LoadPic $id) $o.n $t
}
function ShowFirst() {
  # 첫 그림을 못 읽으면 $false (부르는 쪽이 첫 항목을 보여 줌)
  $im = LoadPic 'first'; if (-not $im) { return $false }
  SetPic $cover $im; $cover.Visible = $true; $cover.BringToFront(); $S.view = 'first'; return $true
}
function ShowDone() {
  $im = LoadPic 'done'; if (-not $im) { return $false }
  $S.view = 'done'; ShowRight $im '적용이 끝났습니다' "평소처럼 게임을 실행하세요.`r`n`r`n되돌리려면 이 창의 «전부 되돌리기»나 되돌리기.bat 을 쓰세요."
  $gv.ClearSelection(); return $true
}
function Redraw() { if ($S.view -eq 'install') { ShowInstall } elseif ($S.view -eq 'done') { [void](ShowDone) } elseif ($S.view -ne 'first') { ShowDetail $S.sel } }
function Changes() {
  # 지금 게임과 다른 것: @(이름, 넣기/빼기)
  $r = @()
  foreach ($o in $opts) {
    if ($S.lock[$o.id]) { continue }
    $on = $S.on[$o.id]; $c = $S.cur[$o.id]
    if ($on -and $c -ne 'on') { $r += ,@($o.n, $(if ($c -eq 'part') { '바꾸기' } else { '넣기' })) } elseif ((-not $on) -and ($c -eq 'on' -or $c -eq 'part')) { $r += ,@($o.n, '빼기') }
  }
  return ,$r
}
function Refresh-View() {
  foreach ($o in $opts) {
    $row = $rowOf[$o.id]; $on = $S.on[$o.id]; $c = $S.cur[$o.id]; $row.Cells[0].Value = $on; $f = $font
    if (-not $S.ready) { $tx = ''; $co = $cGrey }
    elseif ($S.jpOnly) { $tx = '해당 없음'; $co = $cGrey }
    elseif ($S.lock[$o.id] -like $clash) { $tx = '겹침'; $co = $cDel }
    elseif ($S.lock[$o.id]) { $tx = '바꿀 수 없음'; $co = $cGrey }
    elseif ($on -and $c -eq 'on') { $tx = '들어 있음'; $co = $cIn }
    elseif ($on -and $c -eq 'part') { $tx = '바꿀 예정'; $co = $cNew; $f = $fontB }   # 옛 판이 들어 있거나 일부만 든 것
    elseif ($on) { $tx = '넣을 예정'; $co = $cNew; $f = $fontB }
    elseif ($c -eq 'on' -or $c -eq 'part') { $tx = '뺄 예정'; $co = $cDel; $f = $fontB }
    else { $tx = '꺼짐'; $co = $cGrey }
    $cl = $row.Cells[3]; $cl.Value = $tx; $cl.Style.ForeColor = $co; $cl.Style.SelectionForeColor = $co; $cl.Style.Font = $f
  }
  foreach ($g in $groups) {
    $all = @($opts | Where-Object { $_.g -eq $g[0] }); $n = @($all | Where-Object { $S.on[$_.id] }).Count
    $grpRow[$g[0]].Cells[3].Value = "$n/$($all.Count) 고름"
  }
  $ok = $S.ready -and -not $S.busy; $ch = Changes
  $need = ($ch.Count -gt 0) -or ($S.base -ne 'on')
  $retry = (-not $S.ready) -and (-not $S.busy) -and [bool]$S.game   # 상태를 못 읽었으면(게임이 켜져 있는 등) 다시 확인하는 단추로 씀
  $btGo.Text = $(if ($retry) { '다시 확인' } else { '적용하기' })
  $btGo.Enabled = ($ok -and $need) -or $retry; $btGo.BackColor = $(if ($btGo.Enabled) { [System.Drawing.Color]::FromArgb(0, 103, 192) } else { [System.Drawing.Color]::FromArgb(204, 204, 204) }); $btGo.ForeColor = [System.Drawing.Color]::White
  $btOff.Enabled = $ok -and ($S.base -ne 'off' -or @($opts | Where-Object { $_.id -ne 'wb' -and $S.cur[$_.id] -eq 'on' }).Count -gt 0); $btDef.Enabled = $ok -and -not $S.jpOnly; $btGame.Enabled = -not $S.busy
  $pb.Visible = $S.busy
  if ($S.busy) { return }
  $lbSum.ForeColor = $cInk
  if (-not $S.ready) { return }
  if ($S.jpOnly) { $lbSum.Text = $(if ($need) { '일본판만 있습니다. 적용하면 대전맵 3곳과 항상 들어가는 것이 들어갑니다.' } else { '일본판에 모두 들어 있습니다.' }) }
  elseif ($S.base -eq 'off') { $lbSum.Text = "처음 적용합니다. 고른 것 $(@($opts | Where-Object { $S.on[$_.id] }).Count)개를 넣습니다." }
  elseif ($S.base -eq 'old') { $lbSum.Text = '앞서 받은 패치가 들어 있습니다. 적용하기를 누르면 v1.2.2 로 바뀝니다.' }
  elseif ($ch.Count -gt 0) {
    $w = @($ch | ForEach-Object { "$($_[0]) $($_[1])" })
    $lbSum.Text = "바뀌는 것 $($ch.Count)개: " + $(if ($w.Count -gt 4) { ($w[0..3] -join ', ') + ' 등' } else { $w -join ', ' })
  }
  elseif ($S.base -ne 'on') { $lbSum.Text = '적용이 덜 끝난 상태입니다. 적용하기를 누르면 이어서 마칩니다.' }
  else { $lbSum.Text = '바뀌는 것이 없습니다.' }
  $n = @($opts | Where-Object { $S.lock[$_.id] -like $clash }).Count; if ($n) { $lbSum.Text += " 다른 모드와 겹치는 $($n)개는 뺍니다." }
}
function SetChecks([scriptblock]$rule) {
  foreach ($o in $opts) { if (-not $S.lock[$o.id]) { $S.on[$o.id] = [bool](& $rule $o) -and -not $S.ban[$o.id] } }
  DropOrphans; Refresh-View
}
function DropOrphans() {
  # 먼저 있어야 하는 것이 꺼져 있으면 딸린 것도 끈다
  foreach ($o in $opts) { if ($S.on[$o.id] -and -not $S.lock[$o.id]) { foreach ($n in $o.need) { if ($n -and -not $S.on[$n]) { $S.on[$o.id] = $false } } } }
}
function Toggle($id) {
  if (-not $id -or -not $S.ready -or $S.busy -or $S.jpOnly -or $S.lock[$id]) { return }
  if ($S.ban[$id]) { Say "«$($byId[$id].n)» 항목은 이 게임에서 쓸 수 없습니다.`n`n$($S.ban[$id])" 'Information'; return }
  $o = $byId[$id]
  if (-not $S.on[$id]) {
    foreach ($n in $o.need) { if ($n -and $S.lock[$n] -and -not $S.on[$n]) { Say "«$($o.n)»에는 «$($byId[$n].n)» 항목이 필요한데, 지금은 넣을 수 없습니다.`n`n$($S.lock[$n])" 'Information'; return } }
    if ($o.not -and $S.on[$o.not]) { if ($S.lock[$o.not]) { Say "«$($byId[$o.not].n)» 항목이 들어 있어 함께 켤 수 없습니다." 'Information'; return }; $S.on[$o.not] = $false }
    foreach ($n in $o.need) { if ($n) { $S.on[$n] = $true } }
    $S.on[$id] = $true
  } else {
    foreach ($x in $opts) { if ($x.need -contains $id -and $S.on[$x.id] -and $S.lock[$x.id]) { Say "«$($x.n)» 항목이 쓰고 있어 뺄 수 없습니다.`n`n$($S.lock[$x.id])" 'Information'; return } }
    $S.on[$id] = $false; DropOrphans
  }
  Refresh-View
}

# ---- run.ps1 부르기 (숨은 창에서 돌고, 결과는 파일로 받음) ----
function Q([string]$s) { if ($s.EndsWith('\')) { $s += '\' }; '"' + $s + '"' }
function StartJob([string]$kind, [string]$extra) {
  if ($S.view -eq 'done') { ShowDetail $S.sel }   # 다시 적용하거나 되돌리는 동안 «끝났습니다»가 남아 있지 않게
  $S.kind = $kind; $S.busy = $true; $S.out = [System.IO.Path]::GetTempFileName()
  $psi = New-Object System.Diagnostics.ProcessStartInfo
  $psi.FileName = [System.IO.Path]::Combine($PSHOME, 'powershell.exe')
  $psi.Arguments = "-NoProfile -NonInteractive -ExecutionPolicy Bypass -File $(Q $patchPs) -Game $(Q $S.game) -Out $(Q $S.out) $extra"
  $psi.UseShellExecute = $false; $psi.CreateNoWindow = $true
  $lbSum.ForeColor = $cInk; $lbSum.Text = '시작하는 중...'
  Refresh-View
  try { $S.proc = [System.Diagnostics.Process]::Start($psi); $timer.Start() }
  catch { $S.busy = $false; Fail "실행하지 못했습니다: $_" }
}
function ReadOut() {
  try {
    $fs = New-Object System.IO.FileStream($S.out, [System.IO.FileMode]::Open, [System.IO.FileAccess]::Read, [System.IO.FileShare]::ReadWrite)
    try { $rd = New-Object System.IO.StreamReader($fs, [System.Text.Encoding]::UTF8); $x = $rd.ReadToEnd() } finally { $fs.Close() }
    return ,@($x -split "`r?`n" | Where-Object { $_ })
  } catch { return ,@() }
}
function Say([string]$text, [string]$icon) { if ($S.quiet) { $S.said = $text } else { [void][System.Windows.Forms.MessageBox]::Show($form, $text, $title, 'OK', $icon) } }
function Ask([string]$text) { if ($S.quiet) { $S.said = $text; return $true }; return ([System.Windows.Forms.MessageBox]::Show($form, $text, $title, 'YesNo', 'Question', 'Button2') -eq 'Yes') }
function Fail([string]$why) {
  $hit = $why -like '다른 모드와 겹쳐서*'; $why = $why -replace '¶', "`n"
  if ($why -match 'denied|거부') { $why += "`n`n게임 폴더에 쓸 권한이 없는 것 같습니다. 적용.bat 을 마우스 오른쪽 단추로 눌러 «관리자 권한으로 실행»해 보세요." }
  $S.busy = $false; Refresh-View
  $lbSum.ForeColor = $cDel; $lbSum.Text = $(if ($hit) { '다른 모드와 겹쳐서 멈췄습니다. 바꾼 것은 없습니다.' } elseif ($S.kind -eq 'status') { '게임 상태를 확인하지 못했습니다.' } else { '끝까지 마치지 못했습니다.' }); if ($S.view -eq 'install') { ShowInstall }
  Say $why 'Warning'
}
function LoadStatus([string]$after) {
  $S.after = $after; $S.ready = $false; $S.cur = @{}; $S.lock = @{}; $S.other = @(); $S.new = @(); $S.ban = @{}; $S.base = 'unknown'; $S.jpOnly = $false
  $tbGame.Text = $S.game
  if (-not $S.game) { Refresh-View; $lbSum.ForeColor = $cDel; $lbSum.Text = '게임 폴더를 찾지 못했습니다. «다른 폴더 고르기»를 눌러 주세요.'; return }
  if (IsVanilla $S.game) {
    $S.kind = 'status'; $S.busy = $false; Refresh-View; ShowInstall; $btGo.Text = '깔기 화면 보기'; $lbSum.ForeColor = $cInk; $lbSum.Text = '와룡패치를 먼저 깔아야 합니다.'
    if ($after -eq 'failed') { $S.kind = 'install'; Fail $S.failed; $btGo.Text = '깔기 화면 보기' }
    return
  }
  if ($S.view -eq 'install') { ShowDetail $S.sel }
  StartJob 'status' '-Status'
}
function FinishJob() {
  $r = ReadOut; try { [System.IO.File]::Delete($S.out) } catch {}
  $err = @($r | Where-Object { $_ -like 'ERROR *' }); $ok = ($r -contains 'OK')
  $kind = $S.kind
  if ($err.Count -gt 0 -or -not $ok) {
    $why = $(if ($err.Count -gt 0) { $err[0].Substring(6) } else { "중간에 멈췄습니다. 이 폴더의 log_ 로 시작하는 파일에 기록이 있습니다." })
    if ($kind -eq 'status') { if ($S.after -eq 'failed') { $why = $S.failed }; Fail $why } else { $S.failed = $why; LoadStatus 'failed' }
    return
  }
  if ($kind -ne 'status') { LoadStatus $kind; return }
  foreach ($l in $r) {
    $p = $l.Split([char[]]' ', 4)
    if ($p[0] -eq 'OPT') {
      $v = $p[2]; if ($v -like 'lock*') { $S.lock[$p[1]] = $l.Substring($l.IndexOf($v) + $v.Length + 1); $S.cur[$p[1]] = $(if ($v -eq 'lockon') { 'on' } else { 'off' }) } else { $S.cur[$p[1]] = $v }
    } elseif ($p[0] -eq 'BASE') { $S.base = $p[1] } elseif ($p[0] -eq 'JPONLY') { $S.jpOnly = $true } elseif ($p[0] -eq 'BAN') { $S.ban[$p[1]] = $p[2] } elseif ($p[0] -eq 'NEW') { $S.new = @($p[1].Split(',')) } elseif ($p[0] -eq 'OTHER') { $S.other += $l.Substring(6) }
  }
  if ($S.base -eq 'unknown' -or (-not $S.jpOnly -and $S.cur.Count -ne $opts.Count)) { throw '상태를 다 읽지 못했습니다.' }
  foreach ($o in $opts) {
    $c = $S.cur[$o.id]
    $S.on[$o.id] = [bool]$(if ($S.jpOnly) { $false } elseif ($S.lock[$o.id]) { $c -eq 'on' } elseif ($S.ban[$o.id]) { $false } elseif ($S.base -eq 'off') { $o.def -or $c -eq 'on' } else { $c -eq 'on' -or $c -eq 'part' -or $S.new -contains $o.id })   # new = 이 판에서 새로 생긴 항목
  }
  foreach ($o in $opts) { if ($o.not -and $S.on[$o.id] -and $S.on[$o.not] -and -not $S.lock['bc']) { $S.on['bc'] = $false } }   # 따로 켜서 둘 다 든 게임: 뽑기를 남긴다
  DropOrphans; $S.ready = $true; $S.busy = $false; Refresh-View; Redraw
  switch ($S.after) {
    'apply'   { $lbSum.ForeColor = $cIn; $lbSum.Text = '적용이 끝났습니다. 평소처럼 게임을 실행하세요.'; if (-not (ShowDone)) { Say "적용이 끝났습니다.`n평소처럼 게임을 실행하세요.`n`n이 폴더의 backup 폴더는 되돌릴 때 필요하니 지우지 마세요." 'Information' } }
    'install' { $lbSum.ForeColor = $cIn; $lbSum.Text = '와룡패치를 깔았습니다. 이제 «적용하기»를 눌러 덕왕패치를 넣으세요.'; Say "와룡패치를 깔았습니다.`n`n이제 넣을 것을 고르고 «적용하기»를 누르세요." 'Information' }
    'restore' {
      $left = @($opts | Where-Object { $S.lock[$_.id] -like $clash })
      $lbSum.ForeColor = $cIn; $lbSum.Text = '전부 되돌렸습니다.'
      if ($left.Count) { $lbSum.Text = "되돌렸습니다. 다른 모드와 겹치는 항목 $($left.Count)개는 그대로 두었습니다."; Say "되돌렸습니다.`n`n다만 아래 항목은 다른 모드와 겹쳐서 건드리지 않았습니다. 이 패치로 넣은 뒤에 다른 모드가 바꾼 것이라면, 그 모드를 먼저 뺀 뒤 다시 되돌려 주세요.`n`n- $(@($left | ForEach-Object { $_.n }) -join "`n- ")" 'Warning' }
      elseif ($S.lock['s27'] -and $S.cur['s27'] -eq 'on') { Say "되돌렸습니다.`n`n다만 따로 켜 둔 «$($byId['s27'].n)»은 그대로 두었습니다. 이것까지 빼려면 그 이벤트 패치 폴더의 끄기를 실행한 뒤 여기서 한 번 더 되돌려 주세요.`n`n27번 시나리오에는 무장 413명이 필요합니다. 방금 함께 빠졌으니 다시 넣기 전에는 27번으로 시작하지 마세요." 'Information' }
      else { Say '전부 되돌렸습니다. 게임이 이 패치를 넣기 전 상태로 돌아갔습니다.' 'Information' }
    }
    'failed'  { $S.kind = 'apply'; Fail $S.failed }
  }
}
$timer = New-Object System.Windows.Forms.Timer; $timer.Interval = 200
$timer.Add_Tick({
  if (-not $S.proc) { $timer.Stop(); return }
  $done = $S.proc.HasExited
  if (-not $done) { $st = @((ReadOut) | Where-Object { $_ -like 'STEP *' }); if ($st.Count -gt 0) { $lbSum.Text = $st[-1].Substring(5) + '...' }; return }
  $timer.Stop(); $S.proc.Dispose(); $S.proc = $null
  try { FinishJob } catch { $S.kind = 'status'; $S.ready = $false; Fail "결과를 읽는 중 오류가 났습니다: $_" }
})
function ModNotice() {
  # 다른 모드가 바꾼 것이 있으면 적용하기 전에 알리는 글. 없으면 빈 글
  $hit = @($opts | Where-Object { $S.lock[$_.id] -like $clash }); $t = ''
  if ($hit.Count) {
    $t = "다른 모드와 겹치는 항목이 있습니다.`n`n" + (@($hit | ForEach-Object { "- $($_.n)`n   $($S.lock[$_.id].Substring($clash.Length - 1))." }) -join "`n")
    $ids = @($hit | ForEach-Object { $_.id }); $dep = @($opts | Where-Object { $ids -notcontains $_.id -and @($_.need | Where-Object { $ids -contains $_ }).Count } | ForEach-Object { $_.n })
    if ($dep.Count) { $t += "`n`n위 항목이 있어야 하는 «$($dep -join '», «')»도 함께 빠집니다." }
    $t += "`n`n겹치는 항목만 빼고 넣으면 그 모드가 바꾼 것은 그대로 남습니다."
  }
  if ($S.other.Count) {
    $o = @($S.other); if ($o.Count -gt 6) { $o = @($o[0..5]) + "그 밖에 $($o.Count - 6)개" }
    $t += $(if ($t) { "`n`n아래 파일에는 다른 모드가 바꾼 다른 자리도 있습니다. 덕왕패치가 쓰는 자리가 아니라서 그대로 두고 넣습니다.`n`n- " } else { "다른 모드가 바꾼 파일이 있지만 덕왕패치가 쓰는 자리와는 겹치지 않습니다. 그대로 두고 넣습니다.`n`n- " }) + ($o -join "`n- ")
  }
  if ($t) { $t += "`n`n깔린 모드가 많으면 게임 폴더를 따로 하나 더 두고 그쪽에 넣는 것이 가장 안전합니다." }
  return $t
}
function DoApply() {
  $t = ModNotice
  if ($t -and $S.told -ne "$($S.game)|$t") {   # 같은 내용은 창을 연 동안 한 번만 묻는다
    if (-not (Ask "$t`n`n이대로 적용할까요? «아니요»를 누르면 아무것도 바꾸지 않습니다.")) { $lbSum.ForeColor = $cInk; $lbSum.Text = '적용하지 않았습니다. 바꾼 것은 없습니다.'; return }
    $S.told = "$($S.game)|$t"
  }
  $sel = @($opts | Where-Object { $S.on[$_.id] } | ForEach-Object { $_.id })
  $pick = $(if ($sel.Count -gt 0) { $sel -join ',' } else { 'none' })
  StartJob 'apply' "-Pick $pick"
}
function DoRestore() {
  if (Ask "이 패치가 바꾼 것을 전부 되돌릴까요?`n`n맵과 기능이 모두 빠지고, 항상 들어가는 것도 함께 빠집니다.") { StartJob 'restore' '-Restore' }
}

function DoInstall() {
  if (-not $S.src) { return }
  if (-not (Ask "아래 게임에 와룡패치를 깔까요?`n`n$($S.game)`n`n바뀌는 파일은 모두 백업합니다.")) { return }
  StartJob 'install' "-Install -Src $(Q $S.src) -Cost $($inCost.SelectedIndex + 1)"; ShowInstall
}
$inGo.Add_Click({ DoInstall })
$inPick.Add_Click({
  $d = New-Object System.Windows.Forms.OpenFileDialog; $d.Title = '받아 둔 와룡특기 한방패치.zip 을 골라 주세요'; $d.Filter = '압축 파일|*.zip;*.7z;*.rar|모든 파일|*.*'
  if ($d.ShowDialog($form) -eq 'OK') { $S.src = $d.FileName; ShowInstall; $lbSum.ForeColor = $cInk; $lbSum.Text = '파일을 골랐습니다. «와룡패치 깔기»를 누르세요.' }
})
$gv.Add_CellClick({ param($src, $e)
  # 이미 골라져 있던 줄을 누르면 SelectionChanged 가 안 오므로 여기서도 설명으로 바꾼다
  if ($e.RowIndex -ge 0) { $id = $gv.Rows[$e.RowIndex].Tag; if ($id -and $S.view -ne $id) { ShowDetail $id } }
  if ($e.RowIndex -ge 0 -and $e.ColumnIndex -eq 0) { Toggle $gv.Rows[$e.RowIndex].Tag } })
$gv.Add_CellDoubleClick({ param($src, $e) if ($e.RowIndex -ge 0 -and $e.ColumnIndex -gt 0) { Toggle $gv.Rows[$e.RowIndex].Tag } })
$gv.Add_KeyDown({ param($src, $e) if ($e.KeyCode -eq 'Space' -and $gv.CurrentRow) { $e.Handled = $true; Toggle $gv.CurrentRow.Tag } })
$gv.Add_SelectionChanged({ if ($S.shown -and $gv.SelectedRows.Count -gt 0 -and $gv.SelectedRows[0].Tag) { ShowDetail $gv.SelectedRows[0].Tag } })
$btDef.Add_Click({ SetChecks { param($o) $o.def -or ($o.g -eq 'f' -and $S.cur[$o.id] -eq 'on') } })
$btGo.Add_Click({ if ($S.ready) { DoApply } else { LoadStatus '' } })
$btOff.Add_Click({ DoRestore })
$btGame.Add_Click({
  $d = New-Object System.Windows.Forms.FolderBrowserDialog; $d.Description = '삼국지12 파워업키트가 깔린 폴더(San12WPK.exe 가 있는 곳)를 골라 주세요.'; $d.ShowNewFolderButton = $false
  if ($S.game) { $d.SelectedPath = $S.game }
  if ($d.ShowDialog($form) -eq 'OK') {
    if (HasGame $d.SelectedPath) {
      $S.game = $d.SelectedPath; try { [System.IO.File]::WriteAllText($rememberFile, $S.game) } catch {}
      LoadStatus ''
    } else { Say '그 폴더에는 삼국지12 파워업키트가 없습니다.' 'Warning' }
  }
})
$form.Add_FormClosing({ param($src, $e) if ($S.busy -and $S.kind -ne 'status') { $e.Cancel = $true; Say '게임 파일을 바꾸는 중입니다. 끝날 때까지 기다려 주세요.' 'Information' } })
$form.Add_Resize({ if ($S.shown -and $S.sel) { Redraw } })
$pn.Add_Resize({ if ($S.view -eq 'install') { LayInstall } })
$form.Add_Shown({
  # 적용.bat 이 콘솔을 숨기려고 넘긴 "숨김"은 이 프로그램이 처음 보이는 창에 먹는다. 한 번 더 보이게 하면 풀린다
  try { [void][WrSel.Dpi]::ShowWindow($form.Handle, 5) } catch {}
  $form.Activate(); $gv.CurrentCell = $rowOf['mj'].Cells[1]; if ($S.view -eq 'first') { $gv.ClearSelection() }; $S.shown = $true
  if (-not $S.game) { $S.game = FindGame }; LoadStatus '' })
$S.sel = 'mj'; Refresh-View; if (-not (ShowFirst)) { ShowDetail 'mj' }
if (-not $NoShow) {
  # 위와 같은 까닭: 안 보이는 작은 창을 먼저 띄웠다 닫아 "숨김"을 거기에 쓰게 한다
  try { $f0 = New-Object System.Windows.Forms.Form; $f0.ShowInTaskbar = $false; $f0.Opacity = 0; $f0.FormBorderStyle = 'None'; $f0.StartPosition = 'Manual'; $f0.SetBounds(-3000, -3000, 1, 1); $f0.Show(); $f0.Close(); $f0.Dispose() } catch {}
  [System.Windows.Forms.Application]::Run($form)
}
