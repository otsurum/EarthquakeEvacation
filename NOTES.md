# NOTES

保留事項と、防災の記述の出典。採点表の各項目は、ここに出典を書けるものだけを加点対象にする。

## 防災の記述の出典

### 背の高い家具は部屋の中へ倒れる／家具の高さぶん離れる

消防庁「地震防災マニュアル 家具の固定」
<https://www.fdma.go.jp/relocation/bousai_manual/pre/preparation123.html>

> 壁を背にした家具は前方に倒れてきますから、就寝位置は、家具の高さ分だけ離れるか、
> 家具の脇に決めた方が安全です

実装では `QuakeHazard.fallDirection(of:)` が「部屋の中へ倒れる」を、
`QuakeHazard.fallZone(of:)` が「家具の高さ分」を、そのまま距離にしている。

同マニュアルは「寝室や子供・高齢者の部屋、出入口付近にはできるだけ背の高い家具は
置かないようにしましょう」とも書いている。

### 本棚は強い揺れで倒れ、怪我の主な原因になる

FEMA P-530 *Earthquake Safety at Home*
<https://www.fema.gov/sites/default/files/2020-08/fema_earthquakes_fema-p-530-earthquake-safety-at-home-march-2020.pdf>
および ShakeOut *Drop, Cover, and Hold On* 資料 <https://www.shakeout.org/>

本棚・書類棚・食器棚は壁の間柱へ固定するよう勧めている。

### 揺れの最中に動かない

USGS "What should I do DURING an earthquake?"
<https://www.usgs.gov/faqs/what-should-i-do-during-earthquake>
および Earthquake Country Alliance Step 5
<https://www.earthquakecountry.org/step5/>

FEMA は「数歩だけなら危険を避けて動いてよい」とするが、USGS と ShakeOut は
揺れている最中の移動を勧めていない。California Earthquake Authority は
「伏せる前に 5〜7 フィート以上は動かない」。

**この作品での扱い**: 安全な場所への移動は**警報の段まで**を加点対象にし、
揺れの最中の移動は加点しない。結果画面の解説も「揺れる前に離れる」と書く。

### 現代の住宅では戸口は安全な場所ではない

上記 USGS / Earthquake Country Alliance。古い「戸口に立つ」は採点表に入れない。

## 保留（加点対象に入れるか決まっていない）

### 出口確保のタイミング

揺れの最中に扉を開けに行くのは、身の安全の確保より先に動くことになり、
上の「揺れの最中に動かない」と衝突する。

**今の扱い**: 揺れが収まってからのみ加点。揺れの最中の扉操作は加点しない。
**残っている確認**: 消防署・防災の専門家に、このタイミングで正しいか確認する（Phase 7）。

### 揺れの強さの設定と、学べる内容の食い違い

`ShakeStrength.topplesFurniture` は `full` でのみ true。`gentle` と `none` では本棚が倒れない
（ユーザーの指示: 2026-12-25、弱めた段で物が倒れてくるのは強すぎるため）。

**残っている問題**: 倒れない段を選んだ人は、背の高い家具の危険をこの作品では学べない。
Phase 4 で採点を入れると、設定によって取れる点が変わって比較できなくなる。

**決めること**: 次のどれを採るか。
1. 倒れない段では、本棚の項目を満点・減点なしの扱いにする（設定で損をさせない）
2. 倒れない段では、本棚の代わりに文字で危険を伝える（結果画面の解説に必ず出す）
3. 倒れる動きだけ弱める（倒すが、ゆっくり・小さく倒す）

### 揺れの後の被害

割れた硝子を踏む、落ちてきた物に当たる、などで体力が減る道はまだ無い。
`Timeline.incapacitate()` は揺れの最中しか通らない。これを起こす行動を入れる段で一緒に広げる。

## 書面回答（Written Responses）

審査の 1/3 を占める。下書きはこのファイルではなく、提出前に別途用意する。
AI の利用は全面開示が要る（どのタスクに使ったかを記録しておく）。
