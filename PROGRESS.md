# PROGRESS.md — 《賽博道士：電子符咒》開發進度與驗收追蹤表

> **【給 AI 開發代理的強制執行協議】**
> 1. **開工前必讀**：每次開始任務前，請先檢查下方的「當前進度指標」與「AI 交接備忘錄」，確認目前所在階段與現有節點路徑。
> 2. **自動更新進度**：每完成一個功能模組後，請主動將對應的 `- [ ]` 修改為 `- [x]`，並更新「當前進度指標」與「AI 交接備忘錄」。
> 3. **嚴格遵守契約**：所有新增節點、1080p 比例、碰撞層（Layer 1–6）與變數命名必須與 `AGENTS.md` 保持 100% 一致。

---

## 當前進度指標
* **目前階段**：`Phase 1–11 全部完成`（Phase 9 UI 大改版、Phase 10 系統設定、Phase 11.1／11.2 法器核心與煉器爐、Phase 11.3／11.4 12 種神威實戰＋分層精靈＋終局 Boss 與飛升結算，皆於 2026-12-12 完成並通過無頭驗證）
* **下一個待辦任務**：`無（Phase 1–11 結案）。後續擴充建議：武器成長線、Boss 第二型態、道觀永久解鎖存檔、主選單存檔／設定頁`
* **美術管線狀態**：`assets/**/*.png 共 57 張（assets/sprites/ 56 張：原 26 張 ＋ 27 張法器分層部件 ＋ 3 張大關主題地磚；assets/ui/title_bg.png 1 張），尺寸契約校驗全數通過；地牢地磚共 4 套主題圖集（128×64 8 格），法器部件為 3 原型 × 3 槽位 × 3 變體（32×32 RGBA）`
* **基礎解析度狀態**：`1920 x 1080 (原生 1080p / canvas_items / Zoom 1.0)`
* **Phase 10 系統設定狀態**：`SettingsManager`（`RefCounted` 靜態＋`user://settings.cfg`，**非 Autoload**）已接通音量／靜音／顯示模式／解析度／VSync／輝光／震動倍率／瞄準模式／傷害數字／FPS 共 10 項；主選單 `SettingsPanel` 雙分頁、`FpsOverlay` 共用元件與 3 處掛載全部完成（詳見文末「十八」）
* **Phase 11 煉器模式狀態（第一波完成）**：`GameManager.game_mode`（常規／煉器，跨局保留）＋`artifact_archetype`（每局三選一）；部件資料／15 基礎詞條＋6 紅詞條／12 種神威映射／動態編譯器均真實生效；大廳 `ModeStand` 切換、`ArtifactStarterPanel` 三選一、`ArtifactPartPickup` 對比預覽與交換、寶箱／商店／Boss 紅裝掉落、`ForgePanel` 太上煉器爐（進階／升級／重鑄）、回收→起卦→鍛造→換層流程與 `reset_for_run()` 歸零全部接通（詳見文末「十九」）
* **Phase 11 第二波狀態（完成）**：`DivineSkills` 12 種神威全部實作（傷害／清彈／定身／反彈／Buff 真實生效）；`Q`／滑鼠右鍵施放（**排除滾輪誤觸**）、充能來源（傷害 ×1.1／擦彈 +6／符陣 15+3×hit）與天尊迴響返還 20%；`CyberHud` 左下角雙模式切換（法器面板＋神威充能條）；27 張分層部件 PNG 與 `Player` 3 層疊加精靈（`flip_v` 同步）；第 4 層終局單房＋「天道核心・超頻崔珏」＋碰牆十字彈＋金色飛升勝利結算；常規模式全流程零回歸（詳見文末「二十」）
* **新手教學系統狀態（2026-12-12）**：`大廳互動式「道觀入道試煉・7 步實戰新手教學」完成（TutorialStand 入道教學碑 ＋ LobbyTutorial 狀態機／安全練習彈／導引指針／雙層賽博 UI），串通首次入觀歡迎彈窗、主選單直啟與大廳隨時重播 3 大入口；實機 7 步全通並修復 4 處版面／換行瑕疵，編輯器與遊戲日誌 0 錯誤 0 警告`（詳見文末「二十四」）
* **局內系統設定狀態（2026-12-12）**：`大廳與地牢暫停選單皆已接入「⚙ 系統設定」按鈕與內嵌 SettingsPanel（大廳 3 顆 310px／地牢 4 顆 233px），雙層 Esc 返回、即時音量同步與 FPS 疊層切換均通過實機與截圖視覺驗收，編輯器與遊戲日誌 0 錯誤 0 警告`（詳見文末「二十五」）
* **最近實機測試修復（2026-12-12）**：`煉器爐升級後左下角 HUD 即時刷新＋補上品質文字標籤；修復神威無法施放（中文輸入法 physical_keycode ＋ 99.5~99.99 假滿條死鎖）與浮游雷陣雷珠靜止；WraithServer 死亡改延遲掛載消滅 flushing queries 報錯；地牢傳送門改按 E 確認並具戰利品優先防誤觸`（詳見文末「二十三」）
* **最近 UI 全面重構（2026-12-13）**：`名作級賽博道籙 UI 全面翻新（借鏡 Katana ZERO × Cyberpunk 2077 × Hades × Sekiro/Ghostwire）：重構 CyberUI 設計系統（深墨曜石＋朱印落款＋45°切角框＋刻度血條＋儀式標題頭）、升級 title_bg.png 光影與 TitleScreen 動態雨絲／全息八卦／漂浮符籙＋無框斜切刀鋒選單、重構無框化 CyberHud／LobbyHud／Minimap、以及 6 大彈窗介面（PerkCardPanel、PauseMenu、SettingsPanel、GameOverPanel、ArtifactStarterPanel、ForgePanel）；全畫面 1080p 實機截圖驗收通過並清零全部錨點警告，遊戲日誌 0 錯誤 0 警告`（詳見文末「二十七」）
* **最近玩法擴展（2026-12-13）**：`四大主題大關（WorldTheme：壹・霓虹城隍／貳・赤霄煉爐／參・九幽機房／肆・太虛天網）＋ 煉器模式拉長至 13 層長征（4 大關 12 層探索＋第 13 層「終・太古天庭」終局單房），常規模式亦同步啟用四大主題與輪迴（R2·1-1）；新增 3 套大關像素地磚 PNG（總資產 57 張）、4 位守門 Boss 變體與分階保底（W1 紫／W2 橙／W3–W4–終局 紅），無頭全關卡驗證與實機 5 場景 1080p 截圖巡檢全數通過並修掉 2 處 HUD 邊距細節，遊戲日誌 0 錯誤 0 警告`（詳見文末「二十六」）
* **前期玩法擴展（2026-12-12）**：`賽博煉器模式擴展為「7 層三幕征途」（FINAL_FLOOR = 7、分幕房間密度 7–11 房＋中後期雙寶箱房、第 3／6 層雙守門 Boss 紅裝、6 層平滑掉落曲線、第 6→7 層額外天賦與 8 次終局前重鑄、第 7 層超頻崔珏血量校準）`（詳見文末「二十二」）
* **最近 UI 與流程優化（2026-12-12）**：`主選單底部賽博終端狀態列重構（TitleStatusBar）＋ 全遊戲場景「返回標題畫面」選項（地牢／大廳暫停選單、死亡與飛升結算）`（詳見文末「二十一」）
* **最近 Bug 修復（2026-12-12）**：`已通關戰鬥房再次進入時不再誤顯示「戰鬥房 ▸ 電子柵欄封鎖」`（`main.gd` `_on_room_entered` 改為依 `DungeonRoom.cleared` 判斷；`EventBus.room_entered` 簽章未變，詳見文末「十七」）

---

## Phase 1：專案環境與基礎戰鬥原型（已完成）
- [x] **1.1 專案與賽博視覺環境設定**（已升級為 `1920 x 1080` 原生解析度、`canvas_items` 模式與低 Bloom 輝光）。
- [x] **1.2 玩家控制器與三維數值**（八方向移動、陽壽 HP、護體金光 Shield 自動回復、靈力 MP）。
- [x] **1.3 自動瞄準與初始武器射擊**（`AimArea` 最近敵人鎖定、`WeaponPivot` 旋轉、鎮煞電子符槍）。
- [x] **1.4 測試木樁敵人**（`Layer 3` 碰撞、`"enemies"` 群組、受擊扣血與銷毀）。

---

## Phase 2：武器系統、「雙武結印」與打擊感（已完成）
- [x] **2.1 數據驅動武器架構（`WeaponData.gd`）**（含元素枚舉與雙武器切換時間戳記）。
- [x] **2.2 首發 6 把特色武器實作**（電子符槍、雷擊桃木劍砍子彈、五雷散彈砲、紅蓮噴射器、青冥摺扇反彈子彈、八卦浮游砲貫穿雷射）。
- [x] **2.3 核心微創新：「雙武結印（Dual-Weapon Resonance）」**（天雷地火陣、九霄連鎖閃電、三昧焚風護環）。
- [x] **2.4 賽博打擊感系統（Juice）**（Hit Flash 純白閃爍、擊退、飄浮傷害跳字、`Camera2D` 螢幕微震）。

---

## Phase 3：妖魔 AI 狀態機、掉落物與賽博 HUD（已完成）
- [x] **3.1 三種賽博妖魔 AI 狀態機**（賽博殭屍衝撞暈眩、故障紙人三連扇形彈、怨靈伺服器亡語環形彈）。
- [x] **3.2 戰場掉落物系統（`Layer 6`）**（數據靈珠磁吸回藍、賽博銅錢、地面武器按 `E` 互動互換）。
- [x] **3.3 賽博風 HUD 介面**（陽壽、金光、靈力條、雙武器與結印冷卻指示）。

---

## Phase 4：隨機網格地牢、關門刷怪與過關天賦系統（已完成）
- [x] **4.1 隨機網格地牢生成器（`5 x 5` Grid）**（連通房間、走廊與電子柵欄門）。
- [x] **4.2 戰鬥封鎖與波次刷怪機制**（踏入 `Combat` 房關門刷怪、清怪開門生成寶箱）。
- [x] **4.3 過關「三選一」道術天賦與層數遞進**（6 種天賦卡片、保留狀態進入下一層）。
- [x] **4.4 死亡結算與重新開始**（顯示層數與擊殺統計、一鍵乾淨重置）。

---

## Phase 5：戰鬥深化與地牢生態完整化（已完成）
**階段目標**：為玩家補上主動閃避操作上限、豐富戰鬥房地形戰術，並打通金幣消費與迷宮導航閉環。

- [x] **5.1 角色主動技能「賽博縮地術」（`dash` 綁定 `Space` / `Shift`）**
  - [x] 實作 4.5 秒冷卻主動技：向移動方向高速瞬移，期間開啟 0.35 秒無敵幀（不吃 `Layer 5` 彈幕傷害）並生成半透明青色殘影。
  - [x] 瞬移起點留下一張延時 0.6 秒引爆的「爆破符咒」，對周圍敵人造成範圍傷害並清除小範圍敵彈。
  - [x] 在 HUD 左下角顯示主動技能冷卻進度提示。
- [x] **5.2 戰鬥房掩體與可引爆機關**
  - [x] `數據石柱（掩體）`：生成於戰鬥房內部，位於 `Layer 1 (World)`，可阻擋玩家、敵人移動與雙方子彈。
  - [x] `過載電池桶（爆炸物）`：橘紅色發光圓桶（`#FF5500`），受任何子彈擊中即引爆，對半徑 `180 px` 內所有敵我造成傷害並清除範圍內 `EnemyBullet`。
- [x] **5.3 右上角地牢探勘小地圖（Minimap UI）**
  - [x] 在 HUD 右上角繪製半透明賽博雷達小地圖，即時顯示玩家已探索過的房間與連通走廊。
  - [x] 用不同顏色標記特殊房間：`Start`（青色）、`Combat` 已清理（暗藍）／未清理（紅框）、`Treasure`（金色）、`Shop`（綠色/金幣標記）、`Exit / Boss`（紫紅色）。
- [x] **5.4 賽博黑市商店房（`Shop` Room）**
  - [x] 地牢生成器每層隨機配置 1 間 `Shop` 房（不刷怪），中央擺放 3 個可互動販賣台。
  - [x] 支援花費「賽博銅錢」按 `E` 購買：陽壽修復丹（回 2 點 HP）、超頻靈力電池（回滿 MP）、隨機武器或隨機道術天賦（銅錢不足時提示閃紅）。
- [x] **Phase 5 驗收標準**：可用 `Space` 無敵衝刺躲彈並炸怪、戰鬥房內有石柱掩體與可引爆電池桶、右上角小地圖隨探索即時亮起，且能在商店房花費銅錢購物。

---

## Phase 6：關底 Boss 戰、無素材音效與系統選單（已完成）
**階段目標**：建立明確的關卡高潮（Boss 戰）、補齊全套程式合成 8-bit 音效，並加入戰術暫停介面。

- [x] **6.1 關底 Boss「機械判官・崔珏」（每第 3 層登場）**
  - [x] 當 `current_floor % 3 == 0` 時，將 `Exit` 房升級為 `Boss` 房（踏入後鎖門，擊敗 Boss 後才開啟傳送門）。
  - [x] 實作頂部中央專屬「賽博 Boss 大血條」與名稱顯示。
  - [x] 實作三階段彈幕 AI：
    1. **八卦轉輪**：向四周發射旋轉螺旋紅色符咒彈幕。
    2. **生死簿鎖定**：顯示紅色雷射瞄準線預警 1 秒後，發射高速貫穿雷射光束。
    3. **半血狂暴（HP < 50%）**：召喚 2 隻「故障紙人」助陣並加快攻擊頻率。
  - [x] 擊敗 Boss 後必掉 1 個高級寶箱與大量銅錢/靈力珠。
- [x] **6.2 無素材程式合成 8-bit 音效系統（`AudioManager.gd`）**
  - [x] 建立 Autoload 單例 `AudioManager`，使用 Godot 4 `AudioStreamGenerator` 即時生成復古電子波形音效（無需外部音檔）。
  - [x] 接入核心事件音效：符咒發射、散彈/雷射、近戰揮砍與反彈、雙武結印雷鳴、縮地術瞬移、受擊警報、撿銅錢/靈力珠、電池桶爆炸。
- [x] **6.3 戰術暫停選單（`ESC` Pause Menu）**
  - [x] 按 `ESC` 切換遊戲暫停（`Process Mode = Always`），顯示音量滑桿（控制 `AudioManager` 主音量）、當前已獲得的所有「道術天賦」清單，以及「繼續遊戲」與「重新開始」按鈕。
- [x] **Phase 6 驗收標準**：第 3 層可挑戰完整三模式「機械判官」Boss 戰、全程具備清脆的 8-bit 合成音效，且按 `ESC` 可暫停調音量並查看已選天賦。

---

## Phase 7：備戰道觀大廳、多職業與美術替換（擴充規劃）
- [x] **7.1 備戰道觀大廳（Lobby）與多職業切換**：開局進入安全基地，可互動切換「外勤道士（均衡）」、「雷法劍修（高盾近戰）」、「符籙術士（高靈暴擊）」三種初始角色配置後再踏入地牢傳送陣。
- [x] **7.2 正式像素美術資產管線替換**：將程式生成的幾何多邊形替換為 `AnimatedSprite2D` 精靈圖序列幀與 `TileMapLayer` 賽博地磚集（7.2.0–7.2.5 全部完成並通過實機驗收）。
  - [x] **7.2.0 管線規範入憲**：`AGENTS.md` §7 已寫入資產目錄（`res://assets/sprites/{characters,enemies,bosses,weapons,props,tilesets}`）、像素尺寸（角色／敵人／武器／道具 `32×32`、Boss 與傳送門 `64×64`、地磚 `32×32`）、`scale = 2.0`（Boss `2.5`）、`TEXTURE_FILTER_NEAREST` 與 `.import` 關閉 `mipmaps`／`filter`、以及 `ResourceLoader.exists()` 的 Zero-Crash Fallback。
  - [x] **7.2.1 角色精靈**：3 位道士的待機／移動／施法序列幀（32×32，`characters/`），玩家節點改以 `AnimatedSprite2D` 呈現，同時保留幾何色塊作為降級。
  - [x] **7.2.2 敵人與 Boss 精靈**：殭屍／紙人／伺服器（32×32）與機械判官（64×64，`scale 2.5`），受擊白閃改用 `modulate` 疊色以維持既有手感。
  - [x] **7.2.3 武器、道具與地磚**：六把武器持握圖示與彈體、石柱／電池桶／寶箱／傳送門／木樁／販賣台、`TileMapLayer` 用牆壁與地板地磚集。
  - [x] **7.2.4 降級與驗收**：缺圖降級與有圖路徑皆已驗證；5 步端到端實機驗收（職業切換／鎖門門柵／清房開箱／商店購買／Boss 死亡回道觀）全數通過，全程遊戲端零錯誤。
  - [x] **7.2.5 精靈圖接線管道**：`ArtLibrary` ＋ `Player/EnemyBase/MechanicalJudge` 的 `AnimatedSprite2D` 掛載、`AtlasTexture` 切幀、`idle`/`run` 切換、`flip_h`、受擊白閃相容、缺圖自動降級（已驗證）。

---

## Phase 7.3：開局主選單與封面背景（已完成）
**階段目標**：遊戲啟動後先進入主選單，讓玩家先看見封面、標題與操作說明，再踏入道觀出征。

- [x] **7.3.1 封面背景 `assets/ui/title_bg.png`（`480 x 270` 不透明）**
  - 構圖：深夜賽博九龍／重慶風古老道觀山門——背後巨型全息八卦光輪（外環＋八卦爻線＋六角核心）、紫藍色賽博高樓天際線（含直立洋紅霓虹招牌）、**重簷歇山頂牌樓**（上簷短正脊＋寶珠、平座斗拱腰帶、下簷兩端大力起翹的飛簷；瓦壟與瓦層依屋緣切齊）、匾額、明黃電子符咒排、**兩側飛簷尖端各一盞微亮青色霓虹燈籠＋被風掀起的斜掛符咒**、透視石階，以及斗笠＋青色發光道袍的道士背影剪影。
  - 左側與下緣做了漸層壓暗，讓主選單按鈕與標題永遠可讀。
  - 生成器：`tools/generate_sprites.py` 的 `build_title_background()`（Pillow、固定 seed `20261211`、可重跑位元級一致）。
- [x] **7.3.2 主選單場景 `scenes/ui/TitleScreen.tscn` ＋ `scripts/ui/title_screen.gd`**
  - `TextureRect` 以 `STRETCH_SCALE` ＋ `TEXTURE_FILTER_NEAREST` 整數 4 倍鋪滿 `1920 x 1080`；疊 `#090710` 半透明 `Vignette`；兩組程式生成的 `CPUParticles2D` 霓虹微粒向上漂浮。
  - 標題「賽博道士：電子符咒」明黃 `#FFE600` ＋ 青色 `#00F0FF` 外框與發光層（緩慢呼吸）；副標題 `CYBER TAOIST  //  ELECTRONIC TALISMAN` 用等寬 `SystemFont` 上青色。
  - 三顆按鈕（`踏入道觀` / `道法指南` / `斷開連線`）：自訂 `StyleBoxFlat` 的常態／懸停／按下／焦點四態，滑鼠懸停與鍵盤聚焦都會播放 `AudioManager` 的 8-bit 音效。
  - 「道法指南」彈窗列出基礎操作、職業主動技、互動與系統、雙武結印公式速查（火＋雷／雷＋風／火＋風）。
- [x] **7.3.3 啟動流程**：`project.godot` 的 `application/run/main_scene` 由 `Lobby.tscn` 改為 `res://scenes/ui/TitleScreen.tscn`；`_ready()` 會先把 `get_tree().paused` 歸零，避免從暫停狀態回到標題時卡死。
- [x] **7.3.4 驗收（實機）**
  - 啟動即進入 `TitleScreen`：`Background.texture` 非 null、`texture_filter == 1 (NEAREST)`、標題字級 104、三顆按鈕、兩組粒子、CJK 系統字型 theme 生效。
  - 「道法指南」彈窗開啟後 `visible == true`、`get_parsed_text()` 長度 244 且四段齊備、焦點落在關閉鈕。
  - 「踏入道觀」→ 黑幕淡出 0.26s → `Lobby` 載入、3 座傳承台齊備、`run_active == false`（征途由傳送門才開始）。
  - 「斷開連線」→ 0.2s 後 `get_tree().quit()`，實測 `is_playing == false`、`game_status.status == "stopped"`。
  - 遊戲端日誌（`logs_read(source="game")`）全程零錯誤。

---

## Phase 7.4：美術全面精修與視覺升級（已完成）
**階段目標**：在不改動碰撞、節點路徑與數值契約的前提下，把 27 張 PNG 從「可玩級」提升到「可上商店頁」的完成度，並補完封面構圖。

- [x] **7.4.1 Batch 1 精修**：主角三職剪影分化（阿玄／紫霄／丹青）、三種妖魔動態與 glitch 細節、崔珏法輪＋生死簿分層。
- [x] **7.4.2 Batch 2 精修**：六把武器握把與能量核心、玩家／敵方彈體拖尾、靈珠與銅錢掉落物、傳送陣與六種 props 接地陰影＋霓虹描邊。
- [x] **7.4.3 Batch 3 精修**：低對比無縫地磚（消除大面積平鋪棋盤感）、牆面厚度帶與踢腳線、雷射門發射端座＋三道雷射。
- [x] **7.4.4 封面 `title_bg.png` 精修**：遠景天線航空警示點＋水塔、遠近景紫青薄霧、八卦陰爻沿切線 3px 對稱缺口修復＋48 格刻度環、石階兩側石獅燈籠、階面青紫倒影、道士斗笠明暗／飄帶／背劍鞘光。
- [x] **7.4.5 驗收**：`assets/**/*.png` 共 **27 張尺寸契約全數通過（27/27）**；`title_bg.png` 維持 `480×270` 不透明 RGB；左側 `x < 200` 平均亮度 14.2、大標題與按鈕可讀性達標。

---

## Phase 8：玩法革新 — 電子符陣、擦彈回盾與賽博起卦（已完成）
**階段目標**：跳脫《元氣騎士》式的「自動鎖敵＋躲掩體等回盾＋純數值卡」節奏，以道士×賽博專屬動詞重塑核心戰鬥：佈陣連線、以彈養盾、改寫樓層規則。

- [x] **8.1 基礎輸入、訊號與合成音效契約**（`project.godot` 新增 `place_pin` [`F`/滑鼠中鍵] 與 `detonate_array` [`X`]；`EventBus` 新增 5 條 Phase 8 訊號；`AudioManager` 新增 `array_pin`／`array_detonate`／`graze`／`hexagram`；`EnemyBullet` 新增 `grazed` 與 `reflect(dir, damage_mult)`）。
- [x] **8.2 電子符釘連線成陣（`scripts/effects/talisman_array.gd`）**（最多 4 枚符釘、質心角排序防自交、4 種幾何陣型分類、陣內傷敵＋定身＋引爆電池桶＋敵彈轉化為友彈回靈／充能、「八卦超頻」陣心天雷）。
- [x] **8.3 擦彈以彈養盾與混合瞄準（`player.gd` + `melee_swing.gd`）**（取消被動脫戰回盾，改為貼近敵彈擦彈與近戰斬彈／反彈充能回復護體金光；滑鼠優先精準瞄準，按 `J` 退回近敵鎖定）。
- [x] **8.4 賽博起卦改寫樓層規則（`perk_library.gd` + `dungeon_generator.gd` + `overload_barrel.gd` + `enemy_base.gd`）**（新增 5 張唯一卦象卡且過關抽牌第 1 張保底出卦；串聯離火劫加桶擴爆＆亡語餘燼、太極逆轉 3 倍反彈、八卦超頻減耗加雷、功德抵押鎖血 2 換高傷雙倍銅錢、九霄感應擦彈落雷）。
- [x] **8.5 HUD、起卦介面與實機驗收**（`CyberHud` 新增左上擦彈條／符釘 4 燈／啟用卦象標籤、`PerkCardPanel` 強化卦象卡視覺、`TitleScreen` 與 `Lobby` 更新操作指南；啟動 Godot 實機驗證全數邏輯通過、`logs_read(source="game")` 零錯誤）。

---

## AI 交接備忘錄（AI Handover Notes）
> *（本區塊由寫碼 AI 維護。Phase 1–4 已於 `1920 x 1080` 原生遷移後重新校訂，Phase 5 起接續更新。）*

### 一、全域單例（`project.godot` → `[autoload]`，**順序不可顛倒**）
| 名稱 | 路徑 | 說明 |
|---|---|---|
| `EventBus` | `res://scripts/EventBus.gd` | 全域訊號匯流排 |
| `GameManager` | `res://scripts/game_manager.gd` | 層數／擊殺／難度曲線；`_ready` 連 EventBus，故必須排在 EventBus **之後** |
| `AudioManager` | `res://scripts/audio_manager.gd` | 程式合成 8-bit 音效（Phase 6.2）；需排在 `GameManager` 之後 |
| `_mcp_game_helper` | `res://addons/godot_ai/runtime/game_helper.gd` | Godot AI 外掛自動註冊 |

### 二、場景與節點路徑（與 `@onready` 100% 對應）
- `res://scenes/ui/TitleScreen.tscn`（`scripts/ui/title_screen.gd`＝**啟動後的第一個畫面**）
  - `TitleScreen/Background`（`TextureRect`）｜`Vignette`（`ColorRect`）｜`Content/{TitleGlow,TitleLabel,SubtitleLabel,Menu(3 按鈕),Footer}`｜`GuidePanel/{Dim,Frame(GuideTitle,GuideBody,CloseButton)}`
  - 執行期另建：`Fade`（換場黑幕）＋ 2 個 `NeonDust`（`CPUParticles2D`）
- `res://scenes/Lobby.tscn`（`scripts/lobby/lobby.gd`＝備戰道觀）
- `res://scenes/Main.tscn`（`scripts/main.gd`＝關卡導演）
  - `Main/WorldEnvironment`｜`Main/Arena`（執行期掛 `Level`＝`DungeonGenerator`，群組 `level_root`）｜`Main/Player`｜`Main/Camera2D`（掛 `scripts/effects/camera_shake.gd`）
  - 執行期另建：`CyberHud`（CanvasLayer 10）／`PerkCardPanel`（20）／`GameOverPanel`（21）
- `res://scenes/player/Player.tscn`：`Player`（`scripts/player.gd`）→ `CollisionShape2D`（32×56）、`Body`、`AimArea`（mask 只勾 Layer 3，半徑 480）、`WeaponPivot` → `MuzzlePoint`(36,0)
- `DungeonGenerator` 執行期子節點：`Walls`（StaticBody2D layer 1 ＋ N 個合併 `CollisionShape2D`）、`Door_a_b`（128×128）、`Chest_N`、`ExitPortal`、刷出的妖魔

### 三、碰撞層位元與群組
| 用途 | layer | mask |
|---|---|---|
| 玩家 | 2 | 33（World 1 ＋ Pickup 32） |
| 敵人／Boss | 4 | 3（World ＋ Player） |
| 玩家子彈 | 8 | 5（World ＋ Enemy） |
| 敵彈 | 16 | 3（World ＋ Player）；摺扇反彈後改 8／5 |
| 掉落物／寶箱 | 32 | 2 |
| 牆／門／石柱 | 1 | 0 |

群組：`player`、`enemies`、`enemy_bullets`、`weapon_pickups`、`chests`、`exit_portal`、`level_root`

### 四、EventBus 訊號（現有全部）
- 數值：`player_health_changed(hp,max)`、`player_shield_changed(shield,max)`、`player_mp_changed(mp,max)`、`player_damaged(amount)`、`player_died()`
- 敵人：`enemy_damaged(enemy,amount,hp)`、`enemy_died(enemy,at_position)`
- 武器：`weapon_changed(slot,name,element)`、`resonance_triggered(seal_name)`、`resonance_cooldown_changed(left,total)`、`screen_shake_requested(strength)`
- 經濟：`currency_changed(total,delta)`、`pickup_collected(kind,amount)`
- 進程：`floor_changed(floor)`、`kills_changed(total)`、`room_entered(index,kind)`、`room_cleared(index)`、`perk_selected(id,stacks)`、`run_started()`

### 五、關鍵檔案與職責
| 檔案 | 職責 |
|---|---|
| `scripts/main.gd` | 建立地牢／UI、相機跟隨＋limit、換層（暫停→三選一→重生）、死亡結算、F1／F2 除錯鍵 |
| `scripts/player.gd` | 雙武器槽、雙武結印、`apply_perk()`（8 種天賦）、`reset_for_run()`、破盾衝擊波 |
| `scripts/dungeon/dungeon_generator.gd` | 5×5 生長式選格、貪心矩形合併牆體、`_draw()` 畫地板／網格／牆、門、房間事件、波次 |
| `scripts/dungeon/door.gd`／`treasure_chest.gd`／`exit_portal.gd` | 電子柵欄門／寶箱（E 開箱）／傳送門（距離觸發＋0.2s 武裝延遲） |
| `scripts/dungeon/perk_library.gd`＋`resources/perk_data.gd` | 8 種天賦資料與 `pick_three()` |
| `scripts/ui/cyber_hud.gd`／`perk_card_panel.gd`／`game_over_panel.gd` | 賽博 HUD／三選一／結算（皆 `PROCESS_MODE_ALWAYS` 或由 main 暫停時建立） |
| `scripts/effects/*` | 法陣、傷害跳字、震屏、破盾衝擊波、`EffectsRoot`（效果容器解析） |
| `scripts/enemies/*` | `EnemyBase` ＋ 賽博殭屍／故障紙人／怨靈伺服器 |

### 六、1080p 尺度基準（Phase 5 起的新物件一律照此）
- 邏輯解析度 `1920×1080`、`canvas_items`、`keep`、`Zoom 1.0`；地牢 `TILE = 64`
- 房間 21×13 格＝`1344×832`；格距 23×15 格；5×5 → 世界 `7360×4800`（`dungeon_bounds()` 另外擴 1 格＝`1472×960` 餘裕）
- 玩家移速 `360 px/s`、碰撞盒 `32×56`、`AimArea 480`、`BEAM_RANGE 1280`
- 玩家子彈 `600～1040 px/s`；敵彈 `220～312 px/s`；近戰範圍 `136／160`
- HUD：狀態 `(24,20,544,176)`、樓層 `(624,20,672,80)`、銅錢 `(1488,20,408,80)`、武器 `(24,856,680,208)`；字級 `28/32/36/40/44/52/56/80`
- Glow：`glow_intensity 0.55`、`glow_bloom 0.05`、`glow_hdr_threshold 0.9`

### 七、已解決的坑（依重要性排序，開工前先看）
1. `--script` 測試腳本**不可**用靜態型別引用含 EventBus 的類別（autoload 於編譯期尚未註冊）→ 用 `Node` ＋ `call()/get()`。
2. **Area2D 殘留重疊**：關卡重生時新 Area2D 建在玩家當下位置、玩家同幀被傳送 → 下一物理幀仍回報 `body_entered`。傳送門因此改「距離判定」＋`monitoring = false`。
3. 換層／倒數**不可用 `Time.get_ticks_msec()`**（headless 一幀只花幾毫秒）→ 一律 `delta` 累計。
4. `DungeonRoom.kind` 預設 `COMBAT`；`_assign_kinds()` 必須先把起始房設為 `START`，否則 `start_position` 永遠是 `(0,0)`。
5. **傳送門負 `z_index` 會被地板蓋住**（地板由 `DungeonGenerator._draw()` 在同一個 z=0 CanvasItem 畫）→ 一律用 z ≥ 0。
6. 相機 `limit_*` 必須用外擴後的 `dungeon_bounds()`，否則最外圈房間的外牆被裁掉。
7. 子類別不可重複宣告基底成員（`_shell` 等）→ 用 `_register_shell()`。
8. 俯視角 `is_on_wall()` 不可靠（上下牆被判為地板／天花板）→ 檢查滑動碰撞 collider 的 `collision_layer` bit 1。
9. 撞擊判定半徑必須 **大於** 雙方半寬之和，否則會被物理碰撞先擋住而永遠判定不到。
10. `WeaponPickup` 不可 `preload` 自身場景（循環參考）→ 執行期 `load()`。
11. **引擎預設字型沒有中文字形** → HUD 偵測後改用 `SystemFont`（微軟正黑體等）；所有新 UI 若自行建立 Label，務必掛在同一個 `Theme` 底下或沿用 HUD 的 `_root`。
12. 直接改 `player.hp` 不會更新 HUD（只聽訊號）→ 測試要 `call("_broadcast_stats")`。
13. Godot AI `game_eval` 限制：`EventBus`／`GameManager` 全域識別不可用（改 `get_node("/root/…")`）；`for` 迴圈實測只迭代一次（改用 `map/filter`）。
14. `game_eval` 截圖時 `Camera2D` 有 `position_smoothing`：設定位置後必須 `reset_smoothing()` ＋ `force_update_scroll()` 才會拍到正確畫面。
15. 座標系已改為原生 1080p：**舊的 480×270 數值一律要 ×4**，新增物件請直接以 1080p 思考。

### 八、1080p 遷移與 Phase 5 進度

**1080p 遷移（完成，`project.godot`：viewport `1920×1080`／`canvas_items`／`keep`）**
- 全專案距離、速度、半徑、字級、碰撞盒一律 ×4；`DungeonGenerator.TILE` 16 → **64**、`GRID_STEP` 32 → 128
- `dungeon_bounds()` 外擴 1 格 → `Rect2(-1472,-960, 10304, 6720)`；相機 `Zoom 1.0`、四邊 `limit_*` 跟著更新
- Glow 依 AGENTS.md §1 調為 `glow_bloom 0.05`、`glow_intensity 0.55`、`glow_hdr_threshold 0.9`
- 驗證：headless 60 項全過（房間 1344×832、玩家碰撞盒 32×56、撞牆不穿、關門刷怪、寶箱、換層、天賦、死亡重開、HUD 版面），實機截圖確認 1080p 版面與字級正常

**5.1 賽博縮地術（已完成）**
- **操作變更**：`Space` 與 `Shift` 改為 `dash`；`shoot` 改為「**滑鼠左鍵 ＋ `J`**」（原本 Space 開火已取消，否則與縮地衝突）。HUD 底部提示已同步。
- `player.gd`：`DASH_COOLDOWN 4.5`、`DASH_SPEED 1500`、`DASH_DURATION 0.18`（位移約 270 px）、`DASH_INVULN 0.35`、殘影間隔 0.03；`_physics_process` 改為 `_update_dash → _update_movement → …`；`take_damage()` 在無敵幀內直接 return（全傷害免疫，不只 Layer 5）。
- 新檔案：`scripts/effects/dash_afterimage.gd`（殘影淡出 0.3s）、`scripts/effects/dash_talisman.gd`（`FUSE_TIME 0.6`、`BLAST_RADIUS 240`、`BLAST_DAMAGE 12`、引爆清敵彈＋衝擊環）。
- HUD：武器面板新增第二條冷卻條 `DASH_BAR = (40,1020,344,16)` 與「縮地・就緒／縮地 x.xs」，由 `_update_dash()` 每幀讀 `dash_cooldown_left()`；就緒時青色脈動、冷卻時轉金。
- 驗證：headless 全過（位移 287 px、冷卻 4.3s、無敵幀免疫傷害、殘影 6 個、符咒引爆 32→20 並清敵彈、冷卻中無法再衝）；實機截圖確認符咒預警環、殘影與 HUD 冷卻條。

### 九、Phase 5 完成（5.1–5.4）

**5.1 賽博縮地術**
- 操作：`dash` = `Space` ＋ `Shift`；**`shoot` 已改為「滑鼠左鍵 ＋ `J`」**（原 Space 開火取消，避免衝突）。
- `player.gd`：`DASH_COOLDOWN 4.5`、`DASH_SPEED 1500 × DASH_DURATION 0.2 = 300 px`、`DASH_INVULN 0.35`、殘影間隔 0.05（約 4 張）；`take_damage()` 在無敵幀內直接 return（全傷害免疫）。
- 特效：`scripts/effects/dash_afterimage.gd`、`scripts/effects/dash_talisman.gd`（黃色符咒、`FUSE_TIME 0.6`、`BLAST_RADIUS 150`、12 傷、清敵彈）。
- HUD：`DASH_BAR (40,1020,344,16)` ＋「縮地・就緒／縮地 x.xs」。

**5.2 掩體與可引爆機關**
- `scripts/dungeon/data_pillar.gd`（`DataPillar`）：96×96、`Layer 1`、暗藍 `#1E243B` ＋ 青描邊 ＋ 電路刻線。
- `scripts/dungeon/overload_barrel.gd`（`OverloadBarrel`）：八角桶 `#FF5500`、本體 `Layer 1`、子 `Area2D`（`mask = 8|16`）；`area_entered` 與 `take_damage()` 雙路徑引爆（`_exploded` 去重）；爆炸半徑 180、敵 30 傷、玩家 2 傷、清敵彈、震屏 22。
- 生成：`DungeonGenerator._spawn_obstacles()` 每間 `COMBAT` 房放 2 石柱 ＋ 1 電池桶；候選點為 4 對角 ＋ 左右中點，**防呆**：離房間中央 ≥200、離走廊門 ≥200（`OBSTACLE_CENTER_CLEARANCE` / `OBSTACLE_DOOR_CLEARANCE`）。

**5.3 小地圖**
- `scripts/ui/minimap.gd`（`Minimap extends Control`）：由 `EventBus.minimap_updated(level)` 注入關卡；只畫**已探索**房間與兩端都探索過的走廊；玩家為白色光點；`x/y` 分開取格寬以鋪滿面板。
- HUD：`MINIMAP_PANEL (1488,20,408,272)`（右上，標題「地牢探勘」）；`COIN_PANEL` 移到 `(1200,20,272,80)`、`RUN_PANEL` 縮為 `(624,20,560,80)` 以免重疊。
- 分色：Start `#00F0FF`／Combat 已清理暗藍、未清理紅框 `#FF0055`／Treasure `#FFD700`／Shop `#00FF88`／Exit `#FF0055`。

**5.4 賽博黑市商店房**
- `DungeonRoom.Kind` 新增 `SHOP`；`_assign_kinds()` 在 Start/Exit/Treasure 之後，挑**離出生房最近**的剩餘房作為商店房（不鎖門、不刷怪）。
- `scripts/dungeon/shop_stand.gd`（`ShopStand`，`Layer 6`、距離判定、`E` 購買）：陽壽修復丹 4 錢（+2 HP）／超頻靈力電池 3 錢（MP 全滿）／黑市道法盲盒 8 錢（50% 掉隨機武器、50% 給未滿層天賦）。
- 玩家新增：`spend_currency()`、`heal()`、`refill_mp()`；銅錢不足時價格文字閃紅且不扣款；成功購買會播金光環並讓攤位淡出消失。

**Phase 5 新增 EventBus 訊號**
- `player_dashed()`、`room_explored(room_index, room_kind)`、`minimap_updated(level)`、`shop_purchased(item_id, price)`
- （銅錢沿用 Phase 3 的 `currency_changed(total, delta)`，即是 `coins_changed` 的角色）

**Phase 5 新踩到的坑**
1. 電池桶子 `Area2D` 的 mask 必須是 **`8 | 16`**（Layer 4、Layer 5 的位元值），寫成 `4 | 5` 會偵測不到任何子彈。
2. 子彈是 `Area2D`，對它要用 `area_entered`（不是 `body_entered`）；同時保留 `take_damage()` 讓實體命中的子彈也能引爆，並用 `_exploded` 去重。
3. 商店攤位的「購買後消失」有 0.35 秒淡出動畫 → 測試要等 ≥30 幀才驗證 `shop_stands` 數量。
4. 小地圖 `Control` 非正方形時要用 `cell.x / cell.y` 分開換算，否則 5×5 只會擠在面板一角。
5. 硬幣面板與樓層面板會重疊：1080p 下 `RUN_PANEL` 右緣 1184、`COIN_PANEL` 左緣 1200 才安全。

**Phase 5 驗證（headless，全過）**：房間 8 間含 1 商店房；石柱 8 根、電池桶 4 個且皆 `Layer 1`；機關離房心最近 293 px、離走廊口最近 434 px；子彈命中引爆並清敵彈；小地圖在 (1500, 20)、已注入關卡、房間探索即亮；商店 3 攤位、購買 +2 HP／扣 4 錢／攤位消失、銅錢不足不扣款；縮地位移 337 px、冷卻 4.3s、無敵幀免疫、殘影 4 張、黃色符咒；換層後商店與掩體照常重生。

### 十、Phase 6 完成（6.1–6.3）

**6.1 關底 Boss「機械判官・崔珏」**
- `scripts/bosses/mechanical_judge.gd`（`MechanicalJudge extends EnemyBase`）：110×110 六角裝甲（`#D4AF37` 肩甲＋`#FF0033` 額印＋黃核）＋旋轉八卦光環（8 根紅刻度）；`max_hp = 400`（受層數倍率 → 第 3 層 520）；`Layer 3` / `mask 3` / 群組 `enemies`；受擊白閃沿用 `EnemyBase`。
- `DungeonRoom.Kind` 新增 **`BOSS`**；`generate()` 時 `_floor_number % 3 == 0` → Exit 房改為 Boss 房（**不預先放傳送門**）。
- `DungeonGenerator._start_boss_encounter()`：鎖門 → 生成 Boss（房間中央上方 120px）→ 發 `boss_spawned(name, max_hp)`；`boss.defeated` → `_on_boss_defeated()` 解鎖、開門、生成獎勵。
- 三招式：`SPIN`（2 輪 × 12 發、每發 17°、0.09s 間隔、`EnemyBullet` 260px/s）、`LASER`（`LASER_WARN_TIME 1.0s` 紅線預警 → `_fire_laser()` 以 `intersect_ray`（mask `1|2`）判定，命中玩家 3 傷、光束 0.25s）、`ENRAGE`（`hp < 50%` 一次：震屏、紅光環、間隔 ×0.7、召喚 2 隻 `GlitchPaperDoll`）。
- `_die()`：清空全場 `EnemyBullet`、發 `boss_defeated`、無掉落（獎勵由地牢給）。
- `DungeonGenerator._spawn_boss_reward()`：BIG 寶箱 ＋ 4 顆數據靈珠 ＋ 6 枚銅錢（每枚 2）＋ **傳送門**。
- HUD：`BOSS_PANEL (400,104,1120,96)` 大血條＋名稱，`boss_spawned / boss_hp_changed / boss_defeated` 連動（<50% 轉金）；小地圖 `BOSS` 為洋紅框＋紅金雙點標記。

**6.2 無素材 8-bit 音效（`AudioManager` Autoload）**
- `scripts/audio_manager.gd`：`_ready()` 以方波／鋸齒／三角／白噪音 ＋ 頻率滑音 ＋ `(1-p)^decay` 包絡，於記憶體合成 21 個 `AudioStreamWAV`（16-bit / 22050 Hz / 單聲道，資料來自 `PackedByteArray.encode_s16`）；`AudioStreamPlayer` 物件池 16 個支援重疊播放；`play_sfx(name, pitch, volume_db)`、`set_master_volume()`（改 Master bus）。
- 音效清單：`shot / shotgun / laser / flame / slash / reflect / hit / dash / resonance / hurt / shield_break / coin / orb / chest / buy / explosion / enemy_down / boss_roar / boss_hit / boss_defeat / laser_warn`。
- 接線位置：`player._play_weapon_sfx()`（依武器分流）、結印、縮地、受擊、破盾、摺扇反彈、撿銅錢／靈珠、開寶箱、商店購買、電池桶爆炸、敵人死亡、Boss 全事件。

**6.3 戰術暫停選單**
- `scripts/ui/pause_menu.gd` ＋ `scenes/ui/PauseMenu.tscn`（`CanvasLayer`，layer 30，`PROCESS_MODE_ALWAYS`）。
- `pause`（`Escape`=4194305）切換；內容：主音量 `HSlider`（即時改 `AudioManager`）、本局天賦清單（`perk_stacks` → `PerkLibrary.find_by_id` 名稱＋效果）、「繼續戰鬥」「重新開始」。
- 與其他彈窗互斥：開啟前檢查群組 `perk_panel` / `game_over_panel` 是否可見。

**測試便利**：`debug_boss_floor`（**F3**）→ `Main._debug_jump_to_boss()`：跳到下一個 3 的倍數層、重建地牢、把玩家傳送到 Boss 房中央（戰鬥立即開場）。既有 `F1`（清房）、`F2`（跳天賦）保留。

**Phase 6 新踩到的坑**
1. `--script` 測試腳本以 `SceneTree` 為 base 時**沒有** `get_tree()`，要用 `get_first_node_in_group()` / `get_nodes_in_group()`（SceneTree 自身的成員）。
2. 用 `set()` 移動玩家後**同一幀**打 `intersect_ray` 會查到舊位置 → 測試要先 `await` 一幀物理同步。
3. 事件接線順序：`boss_spawned` 在玩家踏進 Boss 房的下一幀就發出，測試必須在跳關**之前**就 connect。
4. PowerShell 的 here-string 會把反引號當轉義字元 → 含 markdown 反引號的字串改用編輯工具處理，不要用 `pwsh -c` 傳中文＋反引號。
5. 編輯器長駐 session 不認識新 Autoload（`AudioManager`）時，外掛會在 Debugger 報 `Identifier "AudioManager" not declared`；那是編輯器端殘留，遊戲端 `project_run` 的 `current_run_errors` 為空。

**Phase 6 驗證（headless，連續 4 次全過）**：21 種音效齊備且為 16-bit/22050Hz、播放池 16；F3 → 第 3 層、1 間 Boss 房、玩家被送入；Boss 520 HP、`Layer 3`、群組 `enemies`、房門鎖死、HUD 血條顯示、未生成傳送門；八卦轉輪產生 14 顆敵彈、雷射光束顯示並命中玩家、半血狂暴召喚 2 隻紙人；Boss 死亡 → 開門、傳送門、高級寶箱、清空敵彈、血條隱藏；ESC 暫停／滑桿改音量／關閉解除、天賦面板開啟時不會誤開暫停選單。

### 十一、Phase 7.1 完成（Lobby ＋ 三職業）

**資料層**
- `resources/character_data.gd`（`CharacterData extends Resource`）：`class_id`、**`class_label`**（GDScript 的 `class_name` 是保留字，故以此代替規格中的 `class_name`）、`title`、`description`、`max_hp / max_shield / max_mp / move_speed`、`primary_color / accent_color`、`starting_weapons: Array[String]`、`skill_name / skill_cooldown / skill_desc`，另加 `stats_summary()`。
- `scripts/player/character_library.gd`（`CharacterLibrary`）：`build_all()` / `find(class_id)` / `default_id()`；常數 `WANDERER / SWORD_SAINT / TALISMAN_MASTER`。
- `scripts/weapons/weapon_library.gd`：新增 `find_by_name(name)`（職業初始武器以名稱為識別）。
- `GameManager`：`selected_character_id`（跨場景保留）、`select_character(class_id)`、`leave_run()`（清層數／擊殺並 `run_active = false`）。
- `EventBus`：新增 `character_changed(class_id, class_label)`。

**三職業與主動技（`dash` = Space/Shift）**
| 職業 | 數值 | 配色 | 初始雙武 | 技能（冷卻） |
|---|---|---|---|---|
| 外勤道士・阿玄 `wanderer` | 6/5/150/360 | `#00F0FF`＋`#FFE600` | 鎮煞電子符槍＋高壓雷擊桃木劍 | 賽博縮地術 4.5s（瞬移 300px、0.35s 無敵、殘影、起點爆破符咒） |
| 雷法劍修・紫霄 `sword_saint` | 4/8/120/390 | `#9D00FF`＋`#00F0FF` | 高壓雷擊桃木劍＋青冥風雷摺扇 | 萬劍歸宗・電磁斬 5.5s（突進 320px、0.4s 無敵、240px 環形劍氣：清彈＋18 傷＋定身 1s） |
| 符籙術士・丹青 `talisman_master` | 5/4/220/340 | `#FF4500`＋`#FFD700` | 紅蓮業火噴射器＋八卦算力浮游砲 | 八門遁甲・超頻法陣 7.0s（260px 八卦陣 3.5s：清彈＋12 MP/s＋射速 +35%），**被動：結印冷卻 -1.5s** |

- `player.gd`：`apply_character()`（數值上限／`base_move_speed`／配色重繪／初始雙武／技能冷卻）、`_start_dash()` 依 `class_id` 分派 `_skill_teleport / _skill_sword_dash / _skill_bagua_field`、`skill_display_name()`、`dash_cooldown_*()` 改讀職業技能、`set_field_buff()`（法陣射速）、`reset_for_run()` 改為「套用當前職業＋清天賦」。
- `enemy_base.gd`：新增 `stun(duration)` / `is_stunned()`（定身時只受擊退、不執行 AI）。
- 新特效：`scripts/effects/sword_wave.gd`（電磁斬劍氣）、`scripts/effects/bagua_field.gd`（超頻法陣）。

**大廳場景**
- `scenes/Lobby.tscn`（`project.godot` 的 `run/main_scene` 已改為此）＋ `scripts/lobby/lobby.gd`：2600×1400 賽博道觀，地板／格線／四面霓虹牆（`Layer 1`）由 `_draw()` 一次畫完；中央 620px 巨型八卦陣（緩慢旋轉）。
- `scripts/lobby/class_stand.gd`（`ClassStand`，`Layer 6`）：3 座傳承台，靠近 170px 顯示 820×300 資訊卡（稱號／三維數值／初始武器／技能說明），按 `E` 切換職業（重繪配色＋重置血盾藍＋換武器＋音效）。
- `scripts/lobby/training_dummy.gd`（`TrainingDummy`）：`Layer 3`／群組 `enemies`、永不死亡、脫戰 1.2s 後每秒回 15 血。
- `scripts/lobby/lobby_portal.gd`（`LobbyPortal`，`Layer 6`）：Deep 傳送陣，靠近按 `E` → `GameManager.start_run()` ＋ `change_scene_to_file("res://scenes/Main.tscn")`。
- 大廳 HUD（`LobbyHud` CanvasLayer）：職業名稱／三維數值／主動技冷卻條／道脈轉換提示／操作提示。

**場景流轉**
`Lobby`（F5 起始）→（傳送陣 E）`Main` 第 1 層 → 死亡／暫停「返回道觀」→ `GameManager.leave_run()` ＋ `player.reset_for_run()`（清天賦）→ `Lobby`。
`Main._ready()` 開頭有保險：若 `run_active == false`（例如編輯器仍快取舊 `main_scene`）會自動轉回 `Lobby`。

**Phase 7.1 新踩到的坑**
1. `class_name` 是 GDScript 保留字，不能當 `@export var` 名稱 → 改用 `class_label`。
2. `ClassStand` 若在 `add_child()` 後才 `setup(data)`，`_ready()` 已用預設色建過外觀 → 必須先移除舊的 `_visual` / `_card_root` / `_active_mark` 再重建，否則三座台會同色。
3. 世界空間的資訊卡會撞上螢幕空間的 HUD → 卡片改放在傳承台**右側**（`+170, -150`）而非正上方。
4. `TrainingDummy` 不走 `EnemyBase`，沒有 `stun()/is_stunned()`；測試定身要用真正的妖魔。
5. 編輯器長駐 session 的 `main_scene` 快取仍是舊值 → `project_run` 會跑 `Main.tscn`；因此 `Main` 加了「未開局就轉回 Lobby」的保險。

**Phase 7.1 驗證（headless，連續 3 次全過）**：3 職業數值／配色／初始武器／技能冷卻皆正確；Lobby 有 3 座傳承台、2 個木樁、1 座傳送陣；切換劍修後 hp4／shield8／移速 390、武器變桃木劍＋摺扇、外觀轉電紫；電磁斬劈碎敵彈、木樁 80→62、技能進 5.5s 冷卻；`EnemyBase.stun` 生效、定身期間位移 0px、1 秒後自動解除；超頻法陣回靈 11→25、射速係數 0.741、冷卻 7.0s；縮地位移 >240px 並生成爆破符咒；出征後地牢沿用劍修（shield 8、技能名同步、武器沿用）；`leave_run()` 清空單局。

### 十二、Phase 7.2 美術管線（已全數產出、接線並通過總驗收）

**規格來源**：`AGENTS.md` §7（Phase 7.2 開工前頒布，屬硬性契約）。

**目錄（已建立，含 README 與 `.gitkeep`）**
```
res://assets/sprites/
├─ characters/   # 三位道士：待機／移動／施法（32×32）
├─ enemies/      # 殭屍／紙人／伺服器（32×32）
├─ bosses/       # 機械判官（64×64）
├─ weapons/      # 六把武器持握與彈體（32×32）
├─ props/        # 石柱／電池桶／寶箱／傳送門(64×64)／木樁／販賣台
└─ tilesets/     # 牆壁與地板地磚（32×32，TileMapLayer 用）
```

**縮放與銳利度**
- `32×32` 精靈 → `scale = Vector2(2.0, 2.0)`；Boss 與傳送門 `64×64` → `scale = Vector2(2.5, 2.5)`。
- 全部節點 `texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST`；`.import` 必須 `mipmaps/generate=false`、`filter=false`。
- **禁止改動任何既有 `CollisionShape2D` 尺寸／半徑**（判定與手感 100% 不變）。

**Zero-Crash Fallback（實作鐵律）**
- 載入前一律 `ResourceLoader.exists(path)`；缺圖時精靈節點隱藏、原幾何色塊照舊顯示。
- 新增視覺一律「有圖才顯示、無圖不報錯」，不得讓缺圖成為啟動失敗原因。

**接線要點（7.2.1 起）**
- `Player`：在 `Body` 之下加 `AnimatedSprite2D`（`scale 2.0`、`NEAREST`），有圖時隱藏 `_hat_poly` / `_torso_poly` 等幾何；`apply_character()` 依 `class_id` 切換對應圖集。
- `EnemyBase`：`_build_look()` 內同樣以「有圖才掛」方式加 `AnimatedSprite2D`，受擊白閃沿用 `modulate`（勿改既有閃白邏輯）。
- `MechanicalJudge`：`scale 2.5`，八卦光環（`Line2D`）保留不解散，精靈僅取代裝甲本體。
- 地磚：`DungeonGenerator._draw()` 的地板／牆若改 `TileMapLayer`，必須維持 `TILE = 64` 與現有房型尺寸（1344×832）。

**目前狀態**：規範與目錄就緒；~~尚未放入任何 PNG~~ → **已全數產出並接線**（見下方第一～三批與 7.2.4 驗收記錄）。

**已完成：精靈圖接線管道（與美術產出無關，先行落地）**
- `scripts/art/art_library.gd`（`ArtLibrary`）：`path_for()` / `path_for_key()` / `exists()` / `build_frames()`（把橫向條帶切成 `idle`＋`run` 兩段 `AtlasTexture`）/ `make_sprite()`（自動 `TEXTURE_FILTER_NEAREST` ＋ `scale`）/ `load_sprite()` 一行式；**任何缺檔或載入失敗都回傳 `null`**。
- `Player._rebuild_sprite()`：依職業選 `characters/taoist_aoxuan|sword_zixiao|talisman_danqing`，有圖 → 隱藏斗笠／長袍／雙眼幾何；無圖 → 全部保留。`_update_sprite()` 依速度切 `idle`/`run` 並 `flip_h`。
- `EnemyBase._setup_enemy_sprite()`：子類別覆寫 `_sprite_key()`（`enemies/cyber_zombie`、`enemies/glitch_doll`、`enemies/wraith_server`），有圖才隱藏 `Polygon2D`（保留 `Line2D`，例如 Boss 八卦光環）並掛 `AnimatedSprite2D`；`_update_sprite()` 每幀切換動畫與翻轉。
- `MechanicalJudge._sprite_key()` → `bosses/boss_cuijue`，覆寫 `_sprite_frame_size()` = `64×64`、`_sprite_scale()` = `2.5`。
- 受擊白閃不動：閃白仍作用在 `modulate`（父節點），`AnimatedSprite2D` 為其子節點，因此新精靈同樣會閃白。
- **驗證**：headless 編譯乾淨、300 幀啟動煙霧零錯誤；實機確認 `player_sprite = false`、`hat_visible = true`（缺圖時幾何完整保留）。

**阻塞：`pixelcore` 無法在本機產出所需 PNG（已實測）**
1. `node .agents/skills/pixelcore/scripts/selftest.mjs` → `FAIL Chrome/Chromium not found`（引擎是 WebGL2，必須有 Chrome 才能 render；本機 Node 24 OK、ffmpeg 缺）。
2. 即使裝了 Chrome，skill 本身**結構上不支援**：`references/formats.md` 第 307 行「**There is no alpha output**」（無透明通道輸出），且 skill 的法則第 2 條明列「**No sprite sheets, no pre-drawn bitmaps**」。
   → 與需求的「透明背景 ＋ 橫向 Sprite Sheet」直接衝突，非設定問題。
3. 因此 7.2.1–7.2.3 的**圖檔尚未產生**；接線管道已就緒，任何符合命名與尺寸的 PNG 放進 `res://assets/sprites/` 即會自動生效。

**第一批美術已產出（改走程式化像素生成器，經使用者核可「選項 A」）**
- 生成器：`tools/generate_sprites.py`（Pillow，確定性、可重跑；`python tools/generate_sprites.py`）。
- 產物（透明背景、1px `#090710` 外輪廓、每材質 3 階明暗＋點狀霓虹高光）：

| 檔案 | 尺寸 | 幀序 |
|---|---|---|
| `characters/taoist_aoxuan.png` | 192×32 | idle 0–1、run 2–5（斗笠＋電光青符文） |
| `characters/sword_zixiao.png` | 192×32 | 同上（電紫戰術道服＋青面罩） |
| `characters/talisman_danqing.png` | 192×32 | 同上（朱紅法袍＋金羅盤頭冠） |
| `enemies/cyber_zombie.png` | 128×32 | idle 0–1、run 2–3（官帽＋機械臂＋額頭紅符） |
| `enemies/glitch_doll.png` | 128×32 | 同上（懸浮＋1px 錯位雜訊） |
| `enemies/wraith_server.png` | 128×32 | 同上（散熱柵格＋紅眼閃爍＋底部電線） |
| `bosses/boss_cuijue.png` | 256×64 | idle 0–3（烏紗帽＋肩甲＋判官筆／生死簿＋背光八卦環） |
| `tools/preview_batch1.png` | 1560×1744 | 6× NEAREST ＋棋盤背景總覽 |

- **實機驗證（Lobby）**：`_sprite != null`、`idle` 2 幀／`run` 4 幀、`scale (2.0, 2.0)`、`texture_filter = NEAREST(1)`、幾何 `_hat_poly` 已隱藏；`velocity.x = -360` → `run` ＋ `flip_h = true`，`+360` → `run` ＋ `flip_h = false`，靜止 → `idle`。截圖確認角色以精靈圖呈現。
- **`.import` 註記**：Godot 4 的貼圖匯入**沒有 `filter` 這個 key**（那是 Godot 3 的設定）。已確認 `mipmaps/generate=false`、`compress/mode=0`，並以「節點 `texture_filter = NEAREST`」＋「專案 `rendering/textures/canvas_textures/default_texture_filter=0`」達成 §7.3 的同一目的。
- 尚未做：7.2.3（六把武器／道具／地磚）與 `TileMapLayer` 地板替換。

**第二批（武器、彈體、掉落物、場景物件）已產出並接線**
- 生成器同一支：`python tools/generate_sprites.py`（第一批 7 張 ＋ 第二批 16 張一次產完）。
- 新增 PNG（全部透明、1px `#090710` 外輪廓、3 階色相偏移＋點狀霓虹）：

| 分類 | 檔案 | 尺寸／幀 |
|---|---|---|
| 武器 | `weapons/weapon_talisman_gun` / `peach_sword` / `thunder_shotgun` / `lotus_flamer` / `wind_fan` / `bagua_pod` | 各 `32×32` 單幀，統一朝右、握把基準 `(7,16)` |
| 彈體 | `projectiles/player_talisman.png`、`projectiles/enemy_glitch.png` | `16×16` |
| 掉落物 | `pickups/mp_orb.png`（2 幀微閃）、`pickups/coin.png`（4 幀旋轉） | `16×16` |
| 場景 | `props/data_pillar.png`（32×48）、`overload_barrel.png`（2 幀）、`cyber_chest.png`（closed/opened 2 幀）、`portal.png`（4 幀 64×64）、`test_dummy.png`、`shop_pedestal.png` | — |

- 預覽：`tools/preview_batch2.png`（5× NEAREST ＋棋盤底）。
- **接線狀態**
  - `ArtLibrary` 新增 `WEAPON_SHEETS` / `weapon_key()` / `attach_sprite(parent, key, frames, size, scale, offset)`。
  - `player.gd`：`_rebuild_weapon_sprite()` 依 `weapon_name` 換圖並隱藏 `_weapon_visual`；**`_update_aim()` 內 `_weapon_sprite.flip_v = absf(rotation) > PI/2`**（瞄左半邊自動上下翻轉，防倒置）。
  - `treasure_chest.gd`：`props/cyber_chest` 2 幀，`open()` 時切 `frame = 1`。
  - `data_pillar.gd` / `overload_barrel.gd` / `exit_portal.gd`：`_attach_art()` 有圖才掛、並隱藏原 `Polygon2D`／`Line2D`（電池桶的 `Area2D` 與碰撞箱完全未動）。
- **驗證**：headless 編譯與 300 幀煙霧零錯誤；實機 `weapon_sprite = true`、朝左 `flip_v = true`（rotation π）、朝右 `false`、`pillar_art = true`、`barrel_art = true`；截圖可見石柱與電池桶已換成像素圖。
- 尚未接線（下一輪與地磚一起做）：`weapon_pickup` 地面掉落圖、`bullet`/`enemy_bullet` 彈體圖、`mp_orb`/`coin` 掉落物圖、`test_dummy`、`shop_pedestal`、寶箱以外的 `TileMapLayer` 地磚集。

**第二批剩餘 6 個接線項（本輪完成）**
- `weapon_pickup.gd`：`_attach_art()` 以 `ArtLibrary.weapon_key(weapon_data.weapon_name)` 換圖（注意屬性名是 **`weapon_data`**，不是 `data`）；浮動與提示文字不動。
- `bullet.gd` / `enemy_bullet.gd`：掛 `projectiles/player_talisman|enemy_glitch`（16×16、scale 2.0），子彈自身的 `rotation` 直接帶動精靈；近戰刀光／摺扇／八卦雷射維持程式光效。
- `mp_orb.gd` / `coin_pickup.gd`：`AnimatedSprite2D` 循環播放（2 幀／4 幀），`_ready()` 內 `super._ready()` ＋ `call_deferred("_attach_art")`。
- `training_dummy.gd`：`props/test_dummy` 接入，受擊閃白仍走 `modulate`（父節點），實機已見紅靶心。
- `shop_stand.gd`：`props/shop_pedestal` 以 `z_index = -1` 墊在底座下方，**不隱藏**原幾何（避免遮住品名／價格標籤）。
- 驗證：編譯＋300 幀煙霧零錯誤；實機 `dummy_art / coin_art / orb_art / bullet_art` 皆 true；`weapon_pickup_art` 首測為 false（誤用 `get("data")`），已改為 `weapon_data` 並通過編譯／煙霧，**尚未再實機複驗**。

**第三批（地磚集與雷射柵欄）已產出，尚未接入**
- `tilesets/dungeon_tileset.png`（128×64、8 格）：4 種深色地板變體 ＋ 走廊格 ＋ 牆頂面（細暗青邊線）＋ 牆正面（`#1E243B` 裝甲板）＋ 備用格；地板一律 `#0D0B14`～`#191628`、只用暗紫／暗青刻線，**無高亮霓虹像素**（彈幕可讀性）。
- `tilesets/lobby_tileset.png`（64×64、4 格）：暗青石板 ＋ 微弱暗金道紋。
- `props/laser_gate.png`（32×32）：紅／青高壓電漿柱。
- 預覽：`tools/preview_batch3.png`。
- **尚未做**：`TileMapLayer` 接線（見下）。

**7.2.3 收尾：TileMapLayer 已接入（純視覺、零碰撞）**
- `scripts/dungeon/tile_visual_layer.gd`（`TileVisualLayer extends TileMapLayer`）：`setup()` 由圖集建 `TileSet`（`tile_size 32`、`AtlasSource` 全格）、節點 `scale 2.0`、`NEAREST`、`z_index -5`；`paint_floors()` 以座標雜湊挑 4 種地板變體、`paint_walls()` 依列分牆頂／牆正面、`paint_floor_rect()` 供大廳使用。**`TileSet` 內不建立任何物理層**。
- `DungeonGenerator`：`_build_tile_layer()` 於 `_build_geometry()` 後建立並鋪 `_floor_rects` / `_wall_rects`；`_draw()` 在 `_tile_layer.ready_for_art` 時**整段 return**（虛空底改由相機 clear color 提供），缺圖則照舊畫純色。
- `Lobby`：`_build_tile_layer()` 鋪 `lobby_tileset`（避開四周牆厚），`_draw()` 只在 `_floor_art_shown == false` 時畫純色地板；中央巨型八卦陣為獨立節點（z 0）**仍在地磚之上**。
- `door.gd`：`_attach_gate_art()` 掛 `props/laser_gate`（z 6）＋ 0.08s `Timer` 同步 `visible = is_locked()`，開門自動隱藏；缺圖時整個分支跳過。
- **實機驗證**：大廳 `TileFloor` → `ready_for_art = true`、`texture_filter = NEAREST(1)`、`scale (2,2)`、`z = -5`；地牢 `TileFloor` → 2760 格已鋪、地磚層正常顯示（截圖確認深色地磚＋微暗青電路刻線，彈幕對比清晰）；`weapon_pickup_art` 複驗 = **true**。編譯與 300 幀煙霧零錯誤。
- **後續已補完（見文末 7.2.4 驗收記錄）**：完整通關流程（戰鬥房關門／開箱 → 商店購物 → F3 Boss → 死亡結算）已於實機逐段實測通過；電子門柵的開關視覺亦已截圖確認。

**電子門柵修正（本輪實測發現）**
- 症狀：戰鬥房鎖門時 `door.is_locked() == true`，但 `laser_gate` 精靈仍 `visible == false`（`z_index = 6` 正確、節點存在）。
- 原因：原本靠 0.08s `Timer` 輪詢 `is_locked()`，在「先 `_ready` 掛圖、後鎖門」的順序下時序會漏掉。
- 修法：改由門自己的 `_apply_locked(locked)` 直接同步 —— 於 `_locked = locked` 之後補
  `if _gate_sprite != null: _gate_sprite.visible = locked`（不再依賴輪詢）。
- 驗證：`_apply_locked` 是 `lock()` / `unlock()` 的唯一收斂點，編譯與 300 幀煙霧測試零錯誤；`Timer` 輪詢分支保留作為相容備援。

**7.2.4 總驗收（2026-12-11 實機 5 步全過，已勾選）**
- 驗收方式：使用者手動操作、AI 以短 `game_eval` 分段讀值取證（先前「長流程腳本化屢次回傳 null」的問題因此繞開，不再用一支腳本跑完整通關）。
- **步驟 1 道觀職業切換 ＋ 木樁**：切至「雷法劍修・紫霄」→ HP 4／金光 8／靈力 120、技能「萬劍歸宗・電磁斬」、武器「高壓雷擊桃木劍」；玩家精靈、武器精靈、木樁精靈皆非 null；木樁受擊後回滿 80/80（脫戰回復正常）。
- **步驟 2 戰鬥房鎖門**：`door.is_locked() == true`、`laser_gate.visible == true`、`gate_z == 6` —— 即前節「電子門柵修正」的實機複驗通過。
- **步驟 3 清房開箱**：`room.cleared == true`、場上敵人 0、門 `is_locked() == false`、門柵自動隱藏、寶箱已開並掉出戰利品（撿取後銅錢 0 → 7、靈力回滿 150）。
- **步驟 4 商店購買**：攤位 **3 → 2**（陽壽修復丹攤位售出後淡出銷毀）、銅錢淨減、剩餘攤位（靈力電池 3 錢／盲盒 8 錢）保留。註：該次購買時 HP 已滿，`heal(2)` 被上限吸收，故「+2 陽壽」無法以數值呈現；「扣款」以攤位消失作為硬證據。
- **步驟 5 F3 Boss → 死亡**：`GameManager.run_active == false`、執行期場景乾淨切回 `Lobby`、`get_tree().paused == false`、道觀完整重建（3 座傳承台／1 座傳送門／2 個木樁／玩家實體）；Boss 戰與死亡流程期間新增錯誤 **0 筆**。
- `game_eval` 讀值限制補記：`level.get("rooms")`、單行 `if`／三元運算會使 eval 回傳 `null` → 一律改用直接屬性存取（`level.rooms`、`level._active_room`、`door._gate_sprite`）；`for` 迴圈只迭代一次 → 改用 `map`／`filter`。

**清房判定修正（本輪實測發現）**
- 症狀：最後一隻敵人被子彈打死的同一物理幀，`_process` 的清房檢查可能仍數到「已 `queue_free()` 但尚未移除」的屍體，導致房間卡在未清理。
- 修法：`DungeonGenerator` 新增 `_living_enemy_count()`，計數時排除 `null`／`is_instance_valid() == false`／`is_queued_for_deletion()` 的節點；清房條件改為 `_living_enemy_count() == 0`。
- 驗證：步驟 3 實機 `cleared_rooms = 1`、`enemies = 0`。

**掉寶生成修正（本輪實測發現）**
- 症狀：敵人被子彈打死時噴 `Can't change this state while flushing queries`（`enemy_base.gd:206 @ _spawn_loot`）與 `Function blocked during in/out signal`（`pickup_base.gd:30 @ _ready`）。
- 原因：子彈的 `body_entered` → `take_damage` → `_die` → `_drop_loot` 整條鏈都在物理查詢沖刷期內，此刻同步 `add_child()` 一個 `Area2D` 會踩到物理伺服器的狀態鎖。
- 修法：`_spawn_loot()` 改為 `root.call_deferred("add_child", node)` ＋ `node.set_deferred("global_position", spawn_pos)`；Godot 訊息佇列為 FIFO，故「先掛載、後設座標」的順序仍成立；`configure_amount()` 仍維持在進樹前呼叫（符合其註解契約）。
- 驗證：以真實 `Bullet.tscn` 擊殺 `CyberZombie` 重現原路徑 → `CoinPickup` 正常生成並掛上關卡根節點，`logs_read(source="game")` **零錯誤**、`project_run` 的 `current_run_errors` 為空。

**寶箱掀蓋視覺（原「已知未修的小瑕疵」，已於 2026-12-11 修復）**
- 原症狀：`treasure_chest.open()` 設定 `frame = 1`（opened 幀）後，同一函式即 0.12s 後開始淡出、0.35s 內 `queue_free()`，掀蓋幀幾乎看不到。
- 修法（`scripts/dungeon/treasure_chest.gd`）：
  1. **開箱瞬間切斷互動**：`set_deferred("monitoring", false)` ＋ `_label.visible = false` ＋ `_opened` 上鎖 → 0.5 秒停留期間連按 `E` 不會開第二次。
  2. **新增常數** `OPEN_HOLD_TIME 0.5`、`FADE_TIME 0.2`；掀蓋 tween（箱蓋上移 28px／旋轉 -0.5 rad／整體 `scale 1.12` 彈一下）之後 `await get_tree().create_timer(0.5).timeout`，讓 opened 幀完整停留。
  3. **淡出後才銷毀**：`create_tween()` 把 `modulate:a` 淡到 0（0.2s），`await fade_tween.finished` 後才 `queue_free()`；兩處 `await` 之後都補 `if not is_inside_tree(): return`，避免換層時對已釋放物件續跑。
  - 註：`monitoring` 走 `set_deferred` 是 Godot 對 Area2D 監測狀態變更的標準做法；本箱互動本來就是 `_process` 內的距離判定、不靠物理訊號，故行為與直接賦值等價。
- 驗證（實機 `game_eval`，在地牢內手動生成 `TreasureChest`）：
  - `monitoring`：**`true → false`**；`_label.visible = false`；`_art_sprite.frame`：**`0 → 1`**。
  - 連續呼叫 `open()` **三次**，掉落物只生成 **4 個**（小寶箱應為 1 武器 ＋ 1 靈珠 ＋ 2 銅錢）→ 防連按有效。
  - 生命週期：`0.30s` 仍存活（掀蓋幀完整可見）、`0.65s` 存活且 `modulate.a = 0.233`（淡出中）、`0.95s` 已釋放。
  - `logs_read(source="game")` 零錯誤。
- 附帶確認：截圖可見戰利品已呈環形散落在原寶箱位置周圍（武器「青冥風雷摺扇」、數據靈珠、賽博銅錢）。

### 十三、Phase 7.3 完成（開局主選單與封面）

**新增檔案**
| 檔案 | 職責 |
|---|---|
| `assets/ui/title_bg.png` | `480 x 270` 不透明封面（道觀山門＋全息八卦＋霓虹天際線＋道士背影） |
| `scenes/ui/TitleScreen.tscn` | 主選單節點樹（Background / Vignette / Content / GuidePanel） |
| `scripts/ui/title_screen.gd` | 標題、按鈕、指南彈窗、粒子、換場黑幕、音效接線 |
| `tools/generate_sprites.py` → `build_title_background()` | 確定性封面生成器（seed `20261211`） |

**場景流轉（已更新）**
`TitleScreen`（F5 起始）→（踏入道觀）`Lobby` →（傳送陣 `E`）`Main` 第 1 層 → 死亡／暫停「返回道觀」→ `Lobby`。
`Main._ready()` 仍保留「`run_active == false` 就轉回 `Lobby`」的保險。

**節點樹與關鍵參數**
```
TitleScreen (Control, PROCESS_MODE_ALWAYS)
├─ Background   TextureRect 480×270 → STRETCH_SCALE、TEXTURE_FILTER_NEAREST
├─ Vignette     ColorRect  #090710 @ alpha .33（保證文字可讀）
├─ Content
│   ├─ TitleGlow     Label（青色外框 26、緩慢呼吸 alpha .45↔1.0）
│   ├─ TitleLabel    Label 104px #FFE600、青色 outline 12、黑陰影
│   ├─ SubtitleLabel Label 30px 等寬 SystemFont #00F0FF
│   ├─ Menu (VBox, separation 20) → StartButton / GuideButton / QuitButton（各 600×96）
│   └─ Footer        Label 24px 操作提示
└─ GuidePanel (Control, PROCESS_MODE_ALWAYS, 預設隱藏)
    ├─ Dim  ColorRect #05040A @ .78
    └─ Frame (Panel 1320×760, 青色 3px 邊＋青色陰影)
        ├─ GuideTitle   44px  #FFE600 ＋ 青 outline
        ├─ GuideBody    RichTextLabel（bbcode）
        └─ CloseButton  320×60
執行期另建：Fade（換場黑幕 z 100）、2 × CPUParticles2D（NeonDust）
```

**操作與音效**
- 滑鼠點擊、`↑ ↓` 移動焦點、`Enter` 確認；彈窗開啟時 `Esc`／`pause` 關閉。
- 音效全走 `AudioManager`：懸停 `orb`(1.2)／指南 `chest`(1.05)／踏入道觀 `buy`／斷開連線 `hurt`(0.85)；`has_sfx()` 先檢查，缺音效時靜默跳過。

**`assets/ui/` 目錄已寫入 `AGENTS.md` §7.1b**（封面類 UI 資產的存放與縮放規範）。

**屋頂改版（2026-12-11 第二輪）：平緩弧頂 → 重簷歇山頂 ＋ 飛簷**
- 原症狀：`title_gate()` 的屋頂是單一「中央高、兩端低」的平滑弧面，在 1× 下讀成圓丘／圓頂，缺乏中式辨識度。
- 改法：
  1. 抽出三支通用工具：`_edge_y()`（在單調折線上求 y）、`_paint_roof()`（用「上緣折線 ＋ 下緣折線」閉合出屋面，瓦壟直立、瓦層橫向，兩者都依折線切齊，翼角尖端自動跳過）、`_rot()` ＋ `_hang_talisman()`（可旋轉的符紙，用來畫被風掀起的斜掛符）。
  2. 屋頂改為**兩層**：上簷 `upper_top/upper_bottom`（短正脊 y78 ＋ 寶珠 ＋ 小飛簷，x 236–364）、**平座帶**（x 244–356, y 104–112 的暗色腰帶 ＋ 斗拱短椽頭）、下簷 `lower_top/lower_bottom`（x 178–422，兩端折線收成尖點 y128，中央垂到 y147）。
  3. 受光方向修正：屋脊線改暗 `(70,78,120,140)`、**簷口線改亮** `(190,204,250,215)` —— 逆光下受光的是出簷下緣，不是屋脊。
  4. 兩側飛簷尖端各掛一盞**微亮**青色霓虹燈籠（核心降到 `#74ECFC`、光暈 alpha 84）＋ 兩張角度 `±0.34 / ±0.60 rad` 的斜掛電子符咒，做出風掀的飄動感。
  5. `title_lanterns_and_talismans()` 移除原本掛在 x190/x450 的重複燈籠，只保留額枋下緣的符咒排。
- 驗證：重新產生 `title_bg.png` → `filesystem_manage(reimport)` → `project_run` 實機截圖，兩層屋簷、起翹翼角、尖端燈籠與符咒皆清楚可辨；`logs_read(source="game")` 零錯誤，主標題／副標題／三顆按鈕／粒子全部正常顯示。

**pixelcore 重新評估結果（本次有條件的環境仍無法產出，已走降級方案）**
1. `selftest.mjs` **通過**：需先設 `CHROME="C:\Program Files\Google\Chrome\Application\chrome.exe"`（本機亦有 Edge，但 Edge 未產出結果）；WebGL2 走 ANGLE + AMD D3D11 硬體加速、FBO RGBA16F、頁面契約全綠。
2. **但 `shot.mjs` 在 `createApp` 階段就失敗**：`[gl] link failed for composite`（`engine/gfx/passes/composite.js:56`）。這是引擎 composite 程式的連結失敗，發生在**任何場景內容載入之前**，與 plan 無關；已確認 composite 只用了 10 個 sampler（未超過 16），換成 Edge 亦無輸出。
3. 因此**不是瀏覽器缺失、也不是 plan 寫錯**（手寫的 `plan.json` 已通過 `plan-check`：無 missing / invalid / contradiction，僅一條「近景平面佔比 2%」的建議），而是該引擎在本機 ANGLE/D3D11 下的 shader 連結相容性問題。
4. 依使用者指定的雙保險方案改走 `tools/generate_sprites.py` 的確定性生成器，成圖與流程 100% 落地。
5. 重試方式（若日後換機器／換驅動）：`$env:CHROME=<chrome path>` → `node .agents/skills/pixelcore/scripts/selftest.mjs` → `new-project.mjs <name> --kind still --size 480x270` → 寫 `plan.json` → `refkit.mjs plan-check plan.json` → `shot.mjs index.html --out shots/first.png --view final,prelut --scale 2`。**注意**：這些腳本會以管線 stdio 啟動 Chrome，在 DSH 沙箱下必須以 `danger-full-access` 執行，否則會得到 `spawn EPERM`。
6. 本次使用的臨時骨架（`tools/pixelcore/`，3.2 MB / 151 檔）已於結束時刪除，管線不留在 repo 內。

---

### 十四、美術全面精修與視覺升級（Phase 7.4）

> 目標：把 Phase 7.2 首批「可玩級」像素圖拉到「可上商店頁」的完成度，並補完封面構圖。
> 全部改動集中在 `tools/generate_sprites.py` 的繪製函式，**未動任何碰撞箱、節點路徑、訊號與數值契約**。

#### Batch 1 — 角色／妖魔／Boss 差異化
- **主角三職輪廓分化**：阿玄（斗笠寬簷＋青袍）、紫霄（長髮劍客剪影＋桃木劍冷光）、丹青（符紙披掛＋黃符漂浮），三人共用 32×32 網格但靠**剪影外輪廓與主色比例**即可在 1× 一眼分辨，不再只是換色。
- **妖魔動態感**：賽博殭屍加入破損管線與電弧、故障紙人加入撕裂缺口與 glitch 位移殘影、怨靈伺服器加入機櫃燈列與亡語環形預兆。
- **崔珏 Boss**：法輪（旋轉刻度環＋六道分段）與生死簿（翻頁高光、硃砂判詞）分離成獨立圖層，暗金 `#D4AF37` ＋ 判官紅 `#FF0033` 對比強化，剪影在 2.5× 仍清楚。

#### Batch 2 — 武器／彈體／掉落物／傳送陣與 props
- 六把武器（符槍、桃木劍、五雷散彈砲、紅蓮噴射器、青冥摺扇、八卦浮游砲）各自補上**握把陰影、能量核心與元素色描邊**，同尺寸下也能靠槍口形狀辨識。
- 彈體：玩家符彈加拖尾與符文軸、敵方 glitch 彈加掃描線抖動。
- 掉落物：靈珠加內部流動高光、銅錢加方孔與磨損邊。
- 傳送陣與 props：數據石柱（能量槽）、過載電池桶（警示斜紋＋液面）、寶箱（鎖扣高光）、木樁、販賣台全部補接地陰影與霓虹描邊。

#### Batch 3 — 地磚／牆面／雷射門
- **低對比無縫地磚**：`dungeon_tileset.png` 改為細微噪點＋極淡接縫，避免 1080p 大面積平鋪出現棋盤感；4 鄰接自動接圖無縫。
- **立體牆面**：加上「上亮下暗」的厚度帶與踢腳線，牆體讀得出高度而非平面色塊。
- **雷射門**：`props/laser_gate.png` 加上發射器端座、三道水平雷射與熱擾動輝光。

#### `assets/ui/title_bg.png` 封面精修（480×270，維持不透明 RGB）
1. **遠近天際線與空氣透視**
   - 遠景樓頂補上**天線紅／青微弱航空警示點**與**水塔剪影**（圓桶＋支架），天際線不再是純方塊森林。
   - 新增 `title_depth_mist()`：在遠景與近景之間鋪極淡紫青薄霧（`y ≈ 146..213`），並用遮罩把 `x < 200` 削到近乎無感，**左側暗面契約不被破壞**。
2. **全息八卦爻線修復**
   - 原本陰爻只做 `mid_x ± 2` 的水平位移，斜向方位的缺口與爻線不共線而歪斜；改為沿**切線單位向量 `(tan_cos, tan_sin)` 對稱留 3px 缺口**，八方位卦爻現在真正清晰對稱。
   - 爻線半徑改為 `radius * 0.72` 起算，避免畫面頂端（y 方向）被裁切。
   - 光輪內圈新增**48 格圓周刻度**（每 6 格為長刻度）＋ 八角刻度環，強化「儀器感」。
3. **石階兩側的賽博石獅／石燈籠**
   - 新增 `_title_stone_guardian()`：三層石座 → 坐姿石獅剪影（頭、鬃、前腿） → 獅口青色靈珠 → 獅背小燈籠（青焰＋托架）。
   - 對稱配置於 `x = 188 / 432`（立柱外側）、底座 `y ≈ 208`，讓牌樓有明確的接地與量體。
   - 石階表面補**青紫高光倒影**：逐階收短、逐階變暗的橫向細線，加上兩側燈籠在階面的青點倒影，與八卦光落地池呼應。
4. **道士背影細化**
   - 斗笠：寬簷下緣亮邊＋簷下暗影帶出厚度、笠頂小結、右側（門洞來光）冷色受光線。
   - 道袍：兩道內凹暗折＋下襬受光細邊，**兩道被風吹起的青藍飄帶**（長短與透明度不同）向左下飄出剪影。
   - 背劍：劍鞘暗面／亮面分離、護手與柄頭反光、**鞘尾一抹青光**；背部電子符咒維持黃符光源。

#### 驗收結果
- 生成指令：`$env:UV_CACHE_DIR = "$env:TEMP\uv-cache"; uv run --with pillow python tools/generate_sprites.py` —— 零錯誤完成。
- **27 張 PNG 尺寸總校驗：全數通過（27/27）**

| 分類 | 檔案數 | 尺寸契約 | 結果 |
|---|---|---|---|
| `characters/` | 3 | 192×32（6 幀 × 32） | ✅ |
| `enemies/` | 3 | 128×32（4 幀 × 32） | ✅ |
| `bosses/` | 1 | 256×64（4 幀 × 64） | ✅ |
| `weapons/` | 6 | 32×32 | ✅ |
| `projectiles/` | 2 | 16×16 | ✅ |
| `pickups/` | 2 | 32×16 / 64×16 | ✅ |
| `props/` | 7 | 32×48 / 64×32 / 256×64 / 32×32 | ✅ |
| `tilesets/` | 2 | 128×64 / 64×64 | ✅ |
| `ui/` | 1 | **480×270、不透明 RGB** | ✅ |
| **合計** | **27** | — | **ALL PASS** |

- 校驗腳本除尺寸外，另檢查「無多餘 PNG、無缺檔、`title_bg.png` 模式必須為 `RGB`」，三項皆過。
- 封面複驗（`read_image`）：重簷歇山頂與起翹翼角、八方位八卦爻線、內圈刻度環、兩側石獅燈籠、道士斗笠明暗＋飄帶＋背劍皆清楚可辨。
- 左側可讀性量化：`x < 200` 區域平均亮度 **14.2 / 255**、最大亮度 182（僅星點與個別霓虹），大標題與三顆按鈕文字對比充足。

---

### 十五、玩法革新與操作差異化（Phase 8）

- **電子符陣（`TalismanArray`）**：
  - 操作：`F`／滑鼠中鍵於腳下釘入電子符釘（常規 `8 MP`、八卦超頻 `4 MP`，上限 4 枚、達上限替換最早一枚，單釘壽命 18s），3 枚以上按 `X` 引爆。
  - 幾何與判定：以質心極角排序保證無自交多邊形，`Geometry2D.is_point_in_polygon` 搭配 `28 px` 邊緣容差；依面積／緊緻度區分「四象鎮嶽陣（×1.35）」「八卦鎖妖陣（×1.25）」「三才貫雷陣（×1.25）」「三才聚靈陣（×1.0）」。
  - 連鎖效果：陣內敵人受傷並定身 `0.45s`、陣內 `OverloadBarrel` 連鎖引爆、陣內 `EnemyBullet` 直接轉向最近敵人反彈為友彈（每顆回 `2 MP` ＋ `+0.12` 擦彈充能）。
- **擦彈回盾與混合瞄準**：
  - 取消 `4s` 脫戰自動回盾，改為 `GRAZE_RADIUS = 96 px` 擦彈感應（`+0.35` 充能／彈），摺扇反彈（`+0.30`）與桃木劍斬彈（`+0.15`）亦共享充能條；滿 `1.0` 回復 `1` 點護體金光（滿盾溢出轉 `+4 MP`）。
  - 瞄準採「滑鼠游標優先，鍵盤 `J` 退回近敵鎖定」混合模式。
- **五種賽博起卦規則卡**：
  - `hex_li_fire`（離火劫）：戰鬥房電池桶 `+2`、爆炸與清彈半徑 `×1.45`、敵人死亡引爆半徑 `136 px` / `10` 傷離火餘燼。
  - `hex_taiji_reflect`（太極逆轉）：反彈敵彈傷害 `×3`（`speed=1120` 金色彈）且擦彈充能效率 `+60%`。
  - `hex_array_overclock`（八卦超頻）：符釘耗靈減半（`4 MP`）、陣法傷害 `+45%`、引爆時陣心追加半徑 `220 px` / `18` 傷天雷轟擊。
  - `hex_karma_wager`（功德抵押）：陽壽上限鎖死 `2`、全傷害 `+60%`、射速 `+25%`（間隔 `×0.75`）、銅錢掉落 `×2`。
  - `hex_thunder_graze`（九霄感應）：擦彈範圍 `+30%`，每次擦彈 `40%` 機率對最近敵人劈出 `8` 傷追蹤閃電。
- **Godot 實機驗證結果（2026-12-12）**：
  - `filesystem_manage(op="scan")` 完成全專案掃描（`global_classes_registered_delta = 1`，`TalismanArray` 註冊成功），編輯器日誌零錯誤。
  - `project_run` 啟動實機並依序走過 `TitleScreen` → `Lobby`（`place_pin` 實機建立 `TalismanArray` 節點）→ `Main` 地牢：實測 3 釘成陣傷木樁 `26` 並將敵彈轉為 `Layer 4 (8)` 友彈；擦彈滿 `1.0` 回復 `1` 護體；`PerkLibrary.pick_three({})` 保證第 1 張為卦象且 `PerkCardPanel` 顯示「天機起卦 × 道術天賦」；套用全部 5 張卦象後驗證 `CyberHud` 卦象標籤顯示、離火劫生成 `12` 個電池桶與敵人亡語 `10` 傷連鎖、太極逆轉摺扇反彈傷害 `9`／速度 `1120`、八卦超頻 4 釘引爆、`reset_for_run()` 乾淨重置；全程 `logs_read(source="game")` 零錯誤。
- **工程規範同步（2026-12-12）**：已同步更新 `AGENTS.md` 並建立 `CLAUDE.md`，完整收錄 Phase 1–8 核心玩法契約（電子符陣、擦彈回盾、混合瞄準、五種賽博起卦）、三職業與 Autoload 順序、碰撞層位元值表、`EventBus` 全訊號、27 張像素美術管線（`tools/generate_sprites.py`）與已知工程雷區／Godot MCP 實機驗證 SOP。

---

### 十六、全遊戲 UI「霓虹道籙」美術與排版升級（Phase 9）

- **統一 UI 設計系統（`scripts/ui/cyber_ui.gd`）**：
  - 建立共用 `CyberUI` 元件工廠：暗曜石半透明面板、四角霓虹 L 形符印角飾（Corner Brackets）、柔光陰影、漸層分隔線、帶殘影與頂緣高光的進度條（`create_bar` / `set_bar_ratio`）、中文元素膠囊徽章、訂製賽博按鈕（`style_button`）與訂製霓虹滑桿（`style_slider`），全面取代舊版平鋪 `ColorRect + Line2D` 與 Godot 原生灰按鈕／灰滑桿。
- **六大介面全面改版與排版 Bug 修復**：
  - **`CyberHud` ＋ `Minimap`**：左上合併為緊湊「道體與法陣儀表板」（含扣血殘影條、菱形符釘與 `[X] 成陣引爆` 徽章），頂部中置整合樓層／擊殺／銅錢膠囊條，右上縮小為精工探勘雷達（格線＋當前房脈動外框＋房型符號），Boss 大血條加入 50% 狂暴分界線與殘影條；左下雙武器卡載入像素武器縮圖（`ArtLibrary.weapon_key`，缺圖安全降級）與中文元素徽章（`炎火`/`紫雷`/`青風`/`無相`），雙武結印與職業主動技改為並排雙槽徹底根除文字壓條；中央事件橫幅加上暗曜石帶狀底板與彈入動畫。
  - **`LobbyHud` ＋ `ClassStand`**：修復原版大廳技能條（`y=214`）掉出面板外框（`y=210`）的排版問題，改為三清道脈名牌面板＋四色數值膠囊＋高質感傳承台資訊卡。
  - **`PerkCardPanel`**：加入統一 CJK 字型、八卦幾何紋章、天機起卦紫金光暈、依序浮現進場動畫、以及滑鼠懸停上浮微放大與音效反饋。
  - **`PauseMenu`**：修復原版音量百分比壓在滑桿上的重疊 Bug，套用訂製賽博 `HSlider` 與按鈕，天賦與卦象清單改為 `ScrollContainer` 卡片列表防止溢出。
  - **`GameOverPanel`**：升級為暗紅雙框結算儀表卡＋雙數據統計卡（抵達層數／斬殺妖魔）＋訂製按鈕與進場動畫。
  - **`TitleScreen`**：保留完整封面與節點契約，新增版本標籤膠囊、左側霓虹標題飾條、重新設計三顆按鈕樣式與道法指南彈窗角飾。
- **Godot 實機驗證（2026-12-12）**：`filesystem_manage(op="scan")` 註冊全域類別 `CyberUI`（`global_class_count = 107`）；實機依序走過 `TitleScreen` → `GuidePanel` → `Lobby`（驗證 `bar_inside_panel = true`）→ `Main`（驗證雙武器像素縮圖載入、`pin_pill_vis = true`、`hex_vis = true`、結印與技能槽不重疊）→ `PerkCardPanel`（驗證懸停與標題）→ `PauseMenu`（驗證 `slider_no_overlap = true`、`perk_rows = 2`）→ `GameOverPanel`；全程 `logs_read(source="game")` **零錯誤、零警告**。
- **全遊戲字體升級（四層次賽博道籙字體系統）**：全面淘汰原本的 `Microsoft JhengHei`（微軟正黑體），改於 `CyberUI` 建立四層次快取字體並透過 `FontVariation.variation_opentype` 顯式鎖定 Variable Font 的 OpenType `wght`（`2003265652`）／`wdth`（`2003072104`）軸，避免可變字體退回最細預設（100/200）：
  - 大標題：`Noto Serif TC`（`wght=900` 特粗思源宋體，`spacing_glyph=3`）
  - 按鈕／武器名／卡片標題／世界互動提示：`Noto Serif TC`（`wght=700` 思源宋體 Bold）
  - 介面正文與粗體：`Noto Sans TC`（`wght=550` / `800` 思源黑體）
  - 數值／傷害跳字／按鍵膠囊：`Cascadia Code`（`wght=650`）；英文賽博副標：`Bahnschrift`（`wght=700, wdth=92`），皆附思源黑體中文回退。實機確認全數精準解析且繁中字形完整、`logs_read(source="game")` 零錯誤。

---

### 十七、Bug 修復：已通關戰鬥房重複顯示封鎖提示（2026-12-12）

**症狀**
- 玩家離開一間已清怪完成（`room.cleared == true`）的戰鬥房，之後再次走進該房時，HUD 中央橫幅仍會跳出「戰鬥房 ▸ 電子柵欄封鎖」，讓人誤以為房門又被鎖上。

**根因**
- `DungeonGenerator._process()`（`scripts/dungeon/dungeon_generator.gd`）每次跨入新房間都會先發 `EventBus.room_entered.emit(room.index, room.kind_name())`，**之後**才檢查 `not room.cleared and not room.active` 決定是否 `_start_encounter()`。
- `Main._on_room_entered()`（`scripts/main.gd`）只依 `room_kind == "COMBAT"` 就無條件 `flash_message("戰鬥房 ▸ 電子柵欄封鎖")`，沒有檢查該房是否已通關 → 已清房重進必跳提示。
- 注意：`room.active` 在「首次進入」當下仍為 `false`（訊號先於 `_start_encounter` 發出），因此**不能用 `room.active` 判斷是否為首次進入**，只能直接檢查 `room.cleared`。

**修法（最小改動，訊號契約不變）**
- `scripts/main.gd` 新增私有查詢 `_room_by_index(room_index: int) -> DungeonRoom`：`DungeonGenerator.rooms[i].index == i`，依索引線性取回房間，找不到回傳 `null`。
- `_on_room_entered(room_index, room_kind)`：先取回 `room`；`"COMBAT"` 分支若 `room != null and room.cleared` 則直接 `return`（不顯示封鎖提示），其餘情況與 `"TREASURE"` / `"SHOP"` 分支完全照舊。
- `EventBus.room_entered(room_index: int, room_kind: String)` 的訊號名稱、參數型別與發射端順序**皆未改動**（不使用 `room.active`，避免首次進入誤判）。

**驗證**
- 無頭編譯檢查：`godot --headless --path . --check-only --script res://scripts/main.gd` → 無任何 parse／compile error（同法檢查 `dungeon_generator.gd` 亦乾淨）。
- 無頭功能驗證（暫用 `tools/_tmp_verify_room_hint.tscn` 實例化 `Main.tscn`，測後已刪除，未留在 repo）：`RESULT: failures=0`，涵蓋
  - `_room_by_index(room.index)` 取回同一房間、`_room_by_index(9999) == null`；
  - 未通關戰鬥房 → 橫幅 `戰鬥房 ▸ 電子柵欄封鎖`；
  - 已通關戰鬥房 → 橫幅維持原內容（不再被覆寫）；
  - 透過真正的 `EventBus.room_entered.emit(...)` 訊號路徑重測上述兩種情況，行為一致（契約未破）；
  - `TREASURE` / `SHOP` 提示與 `room_entered` 連線數皆不受影響。
- 編輯器實機複驗：當下 Godot 編輯器正處於 play 模式（其他工作佔用），MCP 寫入工具被 `EDITOR_NOT_READY` 阻擋，故改用上述獨立無頭實例驗證；建議下次進遊戲後再以實機走一遍「清房 → 離開 → 重進」確認橫幅不再跳出。

---

### 十八、Phase 10：主選單介面優化與完整系統設定（2026-12-12）

> 目標：新增一套「真實連動遊戲功能」的系統設定，並把主選單升級為 4 按鈕、帶狀態徽章與彈窗質感的完整入口。
> **未變動 `project.godot` 的 `[autoload]` 數量與順序**（`SettingsManager` 為 `RefCounted` 靜態類，不是 Autoload）。

#### 18.1 新增檔案
| 檔案 | 職責 |
|---|---|
| `scripts/settings_manager.gd`（`class_name SettingsManager extends RefCounted`） | 10 項設定的靜態真相、`ConfigFile` 持久化（`user://settings.cfg`）、`ensure_loaded/save/apply_all/apply_audio/apply_display/reset_defaults` 與各欄位 getter／setter；任一設定變更即時套用＋存檔＋`EventBus.settings_changed` |
| `scripts/ui/settings_panel.gd`（`class_name SettingsPanel extends Control`） | 雙分頁「◈ 影音顯示／◈ 操控體驗」設定面板：暗曜石底板＋霓虹雙框＋四角符印角飾、訂製滑桿／開關／三段選項、音量試音、恢復預設、完成關閉；`PROCESS_MODE_ALWAYS`、縮放淡入淡出動畫、`open()/close()`／`closed` 訊號、Esc 關閉 |
| `scripts/ui/fps_overlay.gd`（`class_name FpsOverlay extends Control`） | 共用輕量 FPS 疊層（右上角、`mouse_filter=IGNORE`、`PROCESS_MODE_ALWAYS`、依 `get_show_fps()` 即時顯隱、`Engine.get_frames_per_second()` 每 0.2s 更新並依 FPS 變色） |

#### 18.2 修改檔案
| 檔案 | 改動 |
|---|---|
| `scripts/EventBus.gd` | 檔尾新增 `signal settings_changed()`（既有訊號未動） |
| `scripts/audio_manager.gd` | 新增 `var muted: bool`、`set_muted(value)`、`is_muted()`；`set_master_volume()` 改為 `set_bus_mute(bus, muted or master_volume <= 0.005)`；`_ready()` 最後呼叫 `SettingsManager.ensure_loaded()` ＋ `apply_all()` |
| `scripts/effects/camera_shake.gd` | `_on_shake_requested()` 乘上 `SettingsManager.get_screen_shake_scale()`，倍率 `<= 0.001` 直接 return |
| `scripts/effects/damage_number.gd` | `spawn()` 開頭檢查 `SettingsManager.get_show_damage_numbers()` |
| `scripts/player.gd` | `_update_aim()` 依 `SettingsManager.get_aim_mode()` 分派：`auto` 一律鎖敵／`mouse` 一律朝游標／`hybrid` 維持原 `_use_mouse_aim` 邏輯 |
| `scripts/main.gd`、`scripts/lobby/lobby.gd` | `_setup_environment()` 的 `env.glow_enabled` 改讀設定；`_ready()` 呼叫 `ensure_loaded()`；訂閱 `EventBus.settings_changed` → 即時同步 `WorldEnvironment.environment.glow_enabled` |
| `scripts/ui/pause_menu.gd` | `_on_volume_changed()` 改走 `SettingsManager.set_master_volume()`（即時套用＋持久化），`open()` 由 SettingsManager 讀回音量 → 與主選單完全一致 |
| `scripts/ui/cyber_hud.gd` | 新增 `_build_fps_overlay()`，FpsOverlay 置於右上小地圖下緣（`y = 246 + 10`），不與小地圖重疊 |
| `scripts/ui/title_screen.gd` | 4 按鈕選單、左側漸層裝飾、錯落進場動畫、懸停／焦點右移＋發光指示條、三枚系統狀態徽章（即時刷新）、`SettingsPanel`/FpsOverlay 建立與互斥流程、GuidePanel 縮放淡入淡出動畫 |
| `scenes/ui/TitleScreen.tscn` | `Menu` 調整為 4 顆 `600×88` 按鈕（separation 16、`y 470–870`），新增 `SettingsButton` 節點，其餘節點契約不變 |
| `AGENTS.md` / `CLAUDE.md` | §5 訊號速查補 `settings_changed()`；`CLAUDE.md` 補 Phase 10 模組列與狀態說明 |

#### 18.3 設定項目與真實連動
| 設定 | 預設 | 實際作用點 |
|---|---|---|
| `master_volume` | `0.8` | `AudioManager` Master bus 音量（`apply_audio`） |
| `muted` | `false` | Master bus 靜音；暫停選單滑桿同步 |
| `fullscreen` | `true` | `DisplayServer.window_set_mode(WINDOW_MODE_FULLSCREEN / WINDOW_MODE_WINDOWED)` |
| `window_resolution_index` | `1`（1600×900） | 視窗化時 `window_set_size`（超過螢幕 `screen_get_usable_rect` 自動夾限）＋螢幕置中 |
| `vsync` | `true` | `window_set_vsync_mode(VSYNC_ENABLED / VSYNC_DISABLED)` |
| `glow_enabled` | `true` | `Main`/`Lobby` 的 `WorldEnvironment.glow_enabled`（啟動套用＋`settings_changed` 即時同步） |
| `screen_shake_scale` | `1.0` | `CameraShake` 震動強度倍率（`0` 完全停用） |
| `aim_mode` | `"hybrid"` | `Player._update_aim()` 三種瞄準模式分派 |
| `show_damage_numbers` | `true` | `DamageNumber.spawn()` 是否生成飄浮傷害數字 |
| `show_fps` | `false` | `FpsOverlay`（TitleScreen / LobbyHud / CyberHud 三處）即時顯隱 |

- 防呆：`apply_display()` 於 `DisplayServer.get_name() == "headless"` 直接 return（無頭測試／CI 不呼叫視窗與 VSync API）。
- `apply_audio()` 以執行期節點查詢取得 `AudioManager`（`SceneTree.root.get_node_or_null("AudioManager")`），避免 `AudioManager → SettingsManager → AudioManager` 形成 GDScript 編譯期循環相依。

#### 18.4 驗證結果（全部通過）
1. **資源掃描**：`filesystem_manage(op="scan")` → `global_class_count = 110`、`global_classes_registered_delta = 3`（`SettingsManager` / `SettingsPanel` / `FpsOverlay` 註冊成功）；編輯器日誌自掃描後**零新增錯誤**。
2. **腳本編譯**：以編輯器 `script_patch`（no-op，回傳 GDScript 診斷）逐一檢查 13 支新增／修改腳本 → 全部 `diagnostics: []`、`diagnostics_status = checked`。
   - ⚠️ `--check-only` 在本機環境**不可靠**：實測連**未修改**的既有腳本（`training_dummy.gd`、`shop_stand.gd`）都會誤報 `Identifier not found: EventBus/AudioManager`（此模式未註冊 Autoload 全域識別字），故改用編輯器診斷＋真實專案啟動作為等效驗證。
3. **無頭全鏈路驗收**（暫用 `tools/_tmp_verify_settings.tscn`，測後刪除）：`RESULT: failures=0`、**110 項 PASS**，涵蓋：
   - 13 支腳本可載入編譯；`SettingsManager` 10 項預設值、音量／解析度／震動的上下限夾限、非法瞄準模式退回 `hybrid`、`settings_changed` 發射、`ConfigFile` 寫入內容、`reset_defaults()` 寫回預設、無頭 `apply_display()` 安全跳過；
   - `AudioManager` 音量同步／Master bus 靜音與解除、音量 0 自動靜音；
   - `CameraShake` 50% → 強度 50、0% → 完全停用；
   - `DamageNumber` 關閉時不生成／開啟時生成；
   - `Player` `auto`/`hybrid`（鍵盤）/`mouse`/`hybrid`（滑鼠）四種瞄準行為（以假敵人置於正上方，實測 `weapon_pivot.rotation` 分別為 `-π/2`、`-π/2`、游標角度、游標角度）；
   - `Lobby` 與 `Main`：啟動即套用輝光關閉、設定變更即時開啟輝光；
   - `PauseMenu` 滑桿 → `SettingsManager` → `AudioManager` → `settings.cfg` 全鏈路；
   - `FpsOverlay` 顯隱、`CyberHud` 內建疊層存在且 `offset_top >= 246`（不壓小地圖）；
   - `TitleScreen`：4 按鈕、選單底部不擠壓 Footer、Footer 在 1080 內、選單右緣 `<= 960`（不遮右側封面）、`SettingsPanel`/`FpsOverlay` 建立、指南與設定的互斥、分頁切換、面板全部控件（靜音／音量／全螢幕／解析度／VSync／輝光／瞄準／震動／傷害數字／FPS）真實連動、狀態徽章即時刷新、恢復預設、`closed` 訊號與焦點歸還觸發按鈕。
   - 註：本機 DSH 沙盒會阻擋 `%APPDATA%`（`user://`）寫入，驗收時以 `APPDATA=<workspace>\.tmp_appdata` 重導後執行（測後已刪除），因此**使用者真實 `user://settings.cfg` 未被污染**（已確認實際使用者目錄無此檔）。
4. **正式場景無頭啟動**：`godot --headless --path . --quit-after 240`（`TitleScreen` 為主場景）→ `EXIT=0`、stderr 零錯誤零警告。
5. **臨時測試檔清理**：`tools/_tmp_verify_settings.gd` / `.tscn` / `.tmp_appdata` 皆已刪除，repo 內無殘留測試檔。

#### 18.5 已知注意事項
- `SettingsManager` 為靜態狀態（`static var`），單一執行期內首次 `ensure_loaded()` 後不再重讀檔案；`reset_defaults()` 會同步寫回預設值。
- 暫停選單與設定面板的音量滑桿共用 `SettingsManager`，任一處調整都會即時同步並存檔。
- `TitleScreen.tscn` 為直接文字編輯（新增 `SettingsButton`、Menu 尺寸調整），若編輯器此時開啟該場景且為髒狀態，請以「重新載入」取得最新內容。

---

### 十九、Phase 11 第一波：太古電子法器（11.1 核心資料與動態組裝 ＋ 11.2 大廳／鑄胚／掉落／煉器爐）

> 靈感來自《元氣騎士》古大陸神器，結合本專案三元素（FIRE／THUNDER／WIND）、擦彈、電子符陣與賽博起卦。
> **本波只做 11.1 ＋ 11.2；神威技能的實際施放效果（12 招）與分層精靈屬第二波（11.3／11.4）。**
> **未更動 `project.godot` 的 `[autoload]` 順序與數量**；常規模式流程 100% 維持原樣。

#### 19.1 新增檔案
| 檔案 | 職責 |
|---|---|
| `resources/artifact_part_data.gd`（`ArtifactPartData extends Resource`） | 部件資料：`Slot`（陣核／法身／符座）、`Rarity`（白綠藍紫橙紅 0..5，含顏色）、元素沿用 `WeaponData.Element`、`variant_index`、基礎數值修正、`affixes: Array[Dictionary]`、`red_effect_id`；`duplicate_part()`／`max_affix_slots()`（0/1/2/3/4/4）／`rarity_name()`／`rarity_color()`／`slot_name()`／`recycle_value()`（3/5/8/13/20/30） |
| `scripts/weapons/artifact_affix_library.gd`（`ArtifactAffixLibrary extends RefCounted`） | 15 種基礎詞條（tier1..5 數值表，全部由編譯器真實套用）＋6 種專屬紅詞條；`generate_part()`／`generate_starter_parts()`（三件白裝火＋雷＋風）／`roll_rarity_for_floor()`（**Boss 必掉紅**、普通箱不出紅）／`describe_affix()`／`describe_red_effect()`／`roll_new_affix()`（鍛造用） |
| `scripts/weapons/artifact_assembler.gd`（`ArtifactAssembler extends RefCounted`） | `compile(archetype, parts)` → `{weapon, stats, divine}`（飛劍近戰斬彈可反彈／符槍高速彈幕／算器貫穿光束，疊加部件基礎與詞條、紅詞條，嚴格夾限 damage≥1、mp≥0、interval 依原型下限、彈道 1..9、暴擊率 0..0.75、暴擊倍率 1.75..3.5）；`resolve_divine_skill()` 依元素多重集合精確映射 **12 種神威**（三才三原型／火火火／火火風／火火雷／雷雷雷／雷雷風／雷雷火／風風風／風風雷／風風火） |
| `scripts/lobby/mode_stand.gd`（`ModeStand extends Area2D`，Layer 6/32、mask 2） | 大廳「出征模式切換台」：煉器鼎造型＋旋轉光環＋資訊卡，靠近按 `E` 發出 `toggle_requested`（常規 ↔ 賽博煉器），並顯示目前模式 |
| `scripts/ui/artifact_starter_panel.gd`（`ArtifactStarterPanel extends CanvasLayer`，layer 23、群組 `artifact_starter_panel`） | 煉器模式第 1 層開局「鑄胚三選一」：雷擊飛劍／鎮煞符槍／八卦算器三欄 `CyberUI` 卡片（即時計算初始數值與三才神威），`archetype_chosen(archetype)`；縮放淡入、滑鼠／鍵盤操作 |
| `scripts/pickups/artifact_part_pickup.gd`（`ArtifactPartPickup extends Area2D`，Layer 6/32、mask 2、群組 `artifact_pickups`） | 部件掉落物：品質色菱形＋元素光環；靠近顯示對比卡（新部件 vs 同槽位現有部件的詞條差異）並**即時呼叫 `resolve_divine_skill()` 預覽換上後神威**；`E` 交換同槽位部件，舊部件以 `call_deferred("add_child", ...)`＋`set_deferred("global_position", ...)` 掉在玩家腳邊 |
| `scripts/ui/forge_panel.gd`（`ForgePanel extends CanvasLayer`，layer 22、群組 `forge_panel`） | 層間「太上煉器爐」：回收橫幅＋銅錢餘額、3 張槽位卡（點選切換）、詞條清單（點選選中）、神威即時預覽卡、三主操作【進階品質】白→綠6／綠→藍10／藍→紫16／紫→橙24（橙色上限、紅不可進階，每次解鎖並隨機新增 1 條詞條）、【升級選定詞條】`5+tier×4`（tier 上限＝品質階級）、【重鑄選定詞條】`4+(6-left)×2`（每層 6 次，同階換新 id）、【▸ 踏入下一層】`forge_completed`；每次操作即時 `player.recompile_artifact()` |

#### 19.2 修改檔案
| 檔案 | 改動 |
|---|---|
| `scripts/game_manager.gd` | `MODE_STANDARD`／`MODE_ARTIFACT`、`game_mode`／`artifact_archetype`、`set_game_mode()`（發 `game_mode_changed`）／`is_artifact_mode()`／`set_artifact_archetype()`；`hp_multiplier_for_floor()` 煉器模式 ×1.6；`start_run()`／`leave_run()` 保留 `game_mode` 但清空原型 |
| `scripts/EventBus.gd` | 新增 `game_mode_changed(mode)`／`artifact_parts_changed(parts)`／`divine_charge_changed(charge, max_charge)`／`divine_triggered(skill_id, skill_name)`（既有訊號未動） |
| `scripts/audio_manager.gd` | 新增 3 個合成音效：`forge_upgrade`（金屬升調序列）、`forge_reforge`（洗牌雜訊）、`divine_cast`（低音雷鳴和弦） |
| `scripts/player.gd` | 新增煉器狀態（`artifact_mode`／`artifact_archetype`／`artifact_parts`／`artifact_stats`／`divine_skill`／`divine_charge`／`forge_reforges_left`）與 `setup_artifact_run()`／`equip_artifact_part()`／`recompile_artifact()`／`add_divine_charge()`；單武拼裝（`slots=[compiled]`、禁止 Q／數字鍵切槍、不觸發雙武結印）；暴擊判定＋紅詞條（噬彈金光／赤焰爆裂／九霄電弧）與詞條被動（移速／金光上限差值套用、擦彈／符陣／神威充能倍率）；`reset_for_run()` 完整歸零並還原雙武器槽 |
| `scripts/dungeon/treasure_chest.gd` | 新增 `force_red_part`；煉器模式下武器掉落改為部件（小箱 1 件／大箱 2 件，`call_deferred` 掛載），Boss 箱由 `DungeonGenerator` 標記保底紅裝 |
| `scripts/dungeon/shop_stand.gd` | 煉器模式 `MYSTERY` 改名「太古部件匣」（6 銅錢、必得藍～紫部件），購買後於攤位旁 `call_deferred` 生成部件掉落物 |
| `scripts/dungeon/dungeon_generator.gd` | `_spawn_chest()` 改回傳 `TreasureChest`；`_spawn_boss_reward()` 在煉器模式設定 `chest.force_red_part = true` |
| `scripts/dungeon/perk_library.gd` | 新增 `pick_three_hexagrams()`（只抽未持有的 `hex_*`，全持有回空陣列） |
| `scripts/ui/pause_menu.gd` | `_blocked_by_other_panel()` 阻擋名單加入 `artifact_starter_panel`、`forge_panel` |
| `scripts/main.gd` | 建立 `ArtifactStarterPanel`／`ForgePanel` 並接線；煉器模式第 1 層自動彈出原型三選一（暫停至選完；非第 1 層未選原型時自動套用飛劍）；過關流程改為「回收 `artifact_pickups`（排除待刪）→ 發銅錢 → 重鑄次數重置 → 起卦（有未取卦象才開）→ 太上煉器爐 → `advance_floor()` → 下一層」；常規模式流程完全照舊 |
| `scripts/lobby/lobby.gd` | 掛載 `ModeStand`（`(1700, 1180)`，與傳承台／木樁／傳送陣保持淨空）＋`_on_mode_toggle_requested()` 切換模式與音效；HUD 新增「出征模式」徽章並隨 `game_mode_changed` 即時更新 |
| `scripts/ui/artifact_starter_panel.gd`（同新增） | 卡片懸停縮放＋離開復原 |
| `AGENTS.md`／`CLAUDE.md` | 補 Phase 11 訊號契約與模組說明 |

#### 19.3 驗證結果（全部通過）
1. **資源掃描（Godot MCP）**：`filesystem_manage(op="scan")` → `global_class_count = 117`、首次 `delta = 7`（`ArtifactPartData`／`ArtifactAffixLibrary`／`ArtifactAssembler`／`ModeStand`／`ArtifactStarterPanel`／`ArtifactPartPickup`／`ForgePanel`）；最終重掃 `delta = 0`，編輯器日誌僅存「修正前」的歷史 parse error（`treasure_chest.gd` 縮排問題已修），**修正後無新增錯誤**。
2. **腳本編譯**：以編輯器 `script_patch`（no-op，回傳 GDScript 診斷）逐一檢查 15 支新增／修改腳本 → 全部 `diagnostics: []`、`diagnostics_status = checked`。
3. **無頭全鏈路驗收**（臨時場景 `tools/_tmp_verify_phase11.tscn`，測後已刪）：
   - `RESULT: failures=0`、**141 項 PASS**，涵蓋：
     - 資料層：品質名稱／顏色／詞條欄位／回收價值對照表、`duplicate_part` 深拷貝、`generate_part` 詞條數與 tier 上限（紅詞條只出現於紅裝）、開局三件白裝火雷風、Boss 必紅／普通箱不出紅、敘述文字；
     - 詞條庫：15 種基礎詞條 tier1..5 遞增可敘述、6 種紅詞條名稱與說明齊備；
     - **12 種元素多重集合 → 神威 id 全部正確且唯一**；
     - 編譯器：三原型近戰／光束／夾限與神威齊備；15 詞條×3＋3 紅詞條極限疊加後仍滿足 damage≥1／mp≥0／interval 下限／彈道 1..9／暴擊率≤0.75／暴擊倍率 1.75..3.5；詞條真實生效（傷害↑、攻速↑、暴擊↑、護體＋3、移速＋13%）；紅詞條零耗超頻（耗靈減半＋傷害＋35%）、雙重連發（彈道＋2）、天尊迴響（神威充能＋60%）；
     - 玩家：`setup_artifact_run()` 三件部件＋唯一武器槽＋三才神威、神威充能與訊號、部件對比卡含「神威預覽」與新部件名稱、`equip_artifact_part()` 換裝與 parts 訊號、神威依元素改寫（風風火→三昧氣爆）、拾取物交換後舊部件延遲掉地、重複編譯不重複疊加護體／移速、禁止切槍與結印、`reset_for_run()` 全部歸零並恢復雙武；
     - 掉落：小寶箱 1 件部件、`force_red_part` 大寶箱保底紅裝、`DungeonGenerator._spawn_boss_reward()` 標記 `force_red_part`、商店「太古部件匣」6 銅錢且生成藍／紫部件；
     - 大廳：`ModeStand` 存在且不與傳承台／木樁／傳送陣重疊（最近距離 >240px）、切換模式與 `game_mode_changed`、HUD 徽章即時更新（常規 ↔ 賽博煉器）；
     - 主流程：煉器模式第 1 層彈出原型三選一並暫停 → 選定後解除暫停並建立 3 部件法器、回收 2 件殘餘部件折算 +13 銅錢並清空掉落物、重鑄次數重置 6、有未取卦象先開起卦 → 選卦後改開煉器爐（樓層未變）、煉器爐進階／詞條上限規則／升級／重鑄扣次／神威預覽、`forge_completed` 後進入第 2 層且法器保留、5 卦全持有時直接開煉器爐、非第 1 層未選原型自動套用飛劍；
     - 回歸：常規模式不進入煉器流程（雙武、切槍、雙武結印正常）、`hp_multiplier_for_floor` 常規維持原公式／煉器模式 ×1.6、`pick_three()` 仍 3 張、`pick_three_hexagrams()` 全持有回空、`PauseMenu` 被煉器爐與原型面板阻擋、`start_run`／`leave_run` 保留模式但清空原型。
   - 註：沿用 Phase 10 的環境註記——`--check-only` 在本機對 Autoload 識別字有偽陽性，故以編輯器診斷＋實專案無頭啟動取代；`user://` 寫入在 DSH 沙盒需重導 `APPDATA`（本波未寫入任何使用者存檔）。
4. **正式主場景無頭啟動**：`godot --headless --path . --quit-after 180` → `EXIT=0`、stderr 零錯誤零警告。
5. **臨時測試檔清理**：`tools/_tmp_verify_phase11.gd` / `.tscn` / `.tmp_appdata` 皆已刪除。

#### 19.4 第二波待辦（11.3 ＋ 11.4）
- `divine_skill` 目前只提供 id／名稱／說明／主色與 `divine_triggered` 訊號；**12 招的實際戰鬥效果尚未實作**（屬 11.3）。
- `player.divine_charge` 已可由擦彈／暴擊累積（含詞條與天尊迴響加成）並發送 `divine_charge_changed`；**Q 鍵施放、HUD 神威充能條、返還 20% 充能（天尊迴響）屬 11.3**。
- `variant_index` 已預留給 11.4 的分層（品質×原型）精靈；目前部件掉落物使用程式幾何視覺（缺圖零崩潰路徑）。
- 平衡：煉器模式敵人血量 ×1.6 已套用；實際數值手感建議於 11.4 以實機再校準。

---

### 二十、Phase 11 第二波：12 種神威大招 × HUD 模式切換 × 27 張分層美術 × 終局 Boss 與飛升（11.3 ＋ 11.4）

> 本波把第一波的「資料層」接成完整可玩閉環：神威真的能放、HUD 真的切換、法器真的三層疊圖、
> 第 4 層真的進入終局單房並以金色飛升結算收尾。**常規模式 100% 無回歸**。

#### 20.1 新增檔案
| 檔案 | 內容 |
|---|---|
| `scripts/effects/divine_skills.gd`（`DivineSkills extends RefCounted`） | `static func cast(player, skill_id) -> bool` 實作 **12 種神威**：萬劍亂舞（3 波 300px 環形劍氣 22 傷＋定身 0.3s＋清彈＋4.5s 攻速 ×0.72）、超頻鎖定（6s 射速 ×0.5＋命中 110px/14 傷穿甲爆）、算力解放（6s 傷害 ×2＋耗靈 0＋回 40 MP）、赤焰天隕（8 枚紅蓮符雨，0.25s 預警→145px/28 傷＋清彈＋連鎖引爆電池桶）、業火蔓延（腳下火帶＋8s 業火命中留 3.5s 燃燒圈 8 傷/0.35s）、離火新星（2 輪 ×16 穿透灼燒友彈 22 傷）、浮游雷陣（6 雷珠 7s，0.35s 追蹤劈雷 14 傷＋路徑清彈）、球形閃電（2 顆追蹤球 6s，0.3s 電擊 185px/12 傷＋定身 0.2s）、天劫毀滅（720px 最多 10 名敵人 48 傷＋定身 0.8s＋4s 雷火區）、太極颶風（5.5s 龍捲風牽引 340px＋10 傷/0.35s＋反彈敵彈）、風雷風暴（4 波 360px 衝擊波 18 傷＋外推＋反彈／清彈）、三昧氣爆（420px 42 傷＋強擊退＋`stun(1.5)`＋清全部敵彈）。所有延時效果以「掛在宿主底下的 Timer」排程，換層／宿主釋放時自動取消，不會回呼已釋放節點。 |
| `scripts/bosses/overclocked_judge.gd`（`OverclockedJudge extends EnemyBase`＝`CharacterBody2D`） | 第 4 層終局 Boss「天道核心・超頻崔珏」：`layer=4`／`mask=3`／`"enemies"` 群組、基礎 780 HP（`scale_stats()` 依樓層／模式縮放）、`boss_spawned`／`boss_hp_changed`／`boss_defeated`／`enemy_damaged`／`enemy_died` 契約齊備；三招輪替：碰牆爆裂十字彈（撞牆分裂 4 方向高速彈）、超頻雙線雷射（0.9s 預警→兩道高傷光束，可被 `DataPillar` 阻擋）、環形審判彈幕＋延遲召喚 1 枚過載電池桶（上限 4）；半血狂暴（間隔 ×0.75、熾紅脈動、震屏咆哮）。外觀複用 `bosses/boss_cuijue` 並套紅金著色，缺圖保留幾何機甲。 |
| `tools/preview_artifacts.png` | 27 張分層部件「grip→frame→core」組裝預覽（供視覺校驗）。 |

#### 20.2 修改檔案
| 檔案 | 改動 |
|---|---|
| `scripts/player.gd` | 神威充能循環（`enemy_damaged` ×1.1、擦彈 +6.0、`talisman_array_triggered` 15+3×hit；施放後 0.8s 保護窗、Buff 期間 20% 抑制，避免自體永動）；`try_cast_divine_skill()`（滿 100 施放、天尊迴響返還 20、音效／震屏／`divine_triggered`）；`apply_divine_buff()` 與 4 種 Buff 實際生效（攻速／射速／傷害×2／耗靈 0／命中穿甲爆／業火留帶）；`_input()` 僅接受鍵盤 `Q` 與滑鼠右鍵、**明確排除滾輪**；`WeaponPivot` 下建立 3 層疊加 `Sprite2D`（`ArtifactGripSprite` z0／`ArtifactFrameSprite` z1／`ArtifactCoreSprite` z2，scale 2.0、NEAREST、元素色柔光著色、`flip_v` 與瞄準同步、缺圖退回幾何剪影）；`reset_for_run()` 歸零全部神威 Buff／冷卻／分層精靈並還原常規武器視覺。 |
| `scripts/ui/cyber_hud.gd` | 左下角雙模式：常規維持雙武器＋結印區；煉器模式隱藏該區、改顯示「太古電子法器面板」（3 枚部件卡：品質外框／元素徽章／名稱，`artifact_parts_changed` 即時刷新；下排神威充能條＋當前神威名，`divine_charge_changed` 即時刷新，滿 100% 顯示脈動 `[Q / 右鍵] 釋放神威`，`divine_triggered` 觸發「天尊法相 ▸ <名>」橫幅）。 |
| `scripts/weapons/enemy_bullet.gd` | 新增 `split_cross_on_wall`：撞 World（Layer 1）時 `call_deferred`＋`set_deferred` 分裂 4 方向高速十字彈。 |
| `scripts/art/art_library.gd` | 新增 `artifact_part_key(archetype, slot, variant)`（`artifacts/{archetype}_{core/frame/grip}_{variant}`）。 |
| `scripts/pickups/artifact_part_pickup.gd` | 掛載分層部件精靈（`ArtLibrary.attach_sprite`、元素色柔光、缺圖保留原幾何）。 |
| `scripts/dungeon/dungeon_generator.gd` | `_final_arena`（僅煉器模式且 `floor == 4`）：單一 27×19 寬闊戰場、四象限 4 根 `DataPillar`、南側安全出生點、召喚 `OverclockedJudge`、擊敗後中央金色 `ExitPortal`＋紅裝獎勵箱；`_spawn_portal()` 回傳可標記 `golden` 的傳送門；**常規模式第 4 層仍為原隨機網格**。 |
| `scripts/dungeon/exit_portal.gd` | 新增 `golden` 金色飛升主題（金環／金核／標籤「飛升之門」）。 |
| `scripts/ui/game_over_panel.gd` | 新增 `open_victory(floor, kills, archetype, parts, divine_name)`：「太古飛升・天道破譯」暗金主題、最終層數／斬殺／原型、3 件部件（槽位／品質／名稱／元素）、最終神威稱號、`R` 或按鈕返回道觀；`open()` 保留原赤紅失敗結算契約並自動隱藏勝利區塊。 |
| `scripts/main.gd` | 煉器模式 `current_floor >= DungeonGenerator.FINAL_FLOOR(4)` 踏門改呼叫 `_show_victory()`（不再進第 5 層）；`F3` 在煉器模式直跳第 4 層且**保留本局法器與部件**；常規模式流程完全不動。 |
| `tools/generate_sprites.py` | 新增 `build_artifacts()`：27 張 32×32 RGBA 分層部件（3 原型 × 3 槽位 × 3 變體，統一朝右、握把基準 (7,16)、grip/frame/core 三層疊加組成完整武器剪影）＋ `tools/preview_artifacts.png`；原有 27 張仍位元級一致產出。 |
| `AGENTS.md`／`CLAUDE.md` | 補完 §4.9 第二波契約、§7.1 資產表（54 張 PNG）、目前狀態與模組說明。 |

#### 20.3 驗證結果（全部通過）
1. **美術產出**：`uv run --with pillow python tools/generate_sprites.py` 零錯誤；`assets/sprites/artifacts/` **27 張 32×32 RGBA PNG**（27 張 `.import` 齊備），`assets/**/*.png` 合計 **54 張**；原有 27 張（角色／敵人／Boss／武器／彈體／掉落物／props／地磚／封面）完整未損；`preview_artifacts.png` 已目視確認三層組裝剪影清楚。
2. **資源掃描（Godot MCP）**：`filesystem_manage(op="scan")` → `global_class_count = 119`、`delta = 2`（`DivineSkills`／`OverclockedJudge`），最終重掃 `delta = 0`；編輯器日誌自掃描後**零新增錯誤**。
3. **腳本型別診斷**：以編輯器 `script_patch`（no-op）檢查 11 支新增／修改腳本 → 全部 `diagnostics: []`、`checked`。
4. **第二波無頭全鏈路驗收**（臨時 `tools/_tmp_verify_phase11b.tscn`，測後已刪）：**80 項 PASS / 0 FAIL、exit 0、stderr 零錯誤**，涵蓋：
   - 27 張分層 PNG 存在且 key／尺寸正確、原有精靈未受影響；
   - **12 種神威逐一施放**：傷害／定身／清彈／反彈／Buff 皆以真實敵人與敵彈驗證（含天劫定身、三昧氣爆清全彈、風雷風暴清彈、離火新星穿透彈生成、浮游雷陣自動劈雷）；
   - 充能：傷害 ≈ amount×1.1、擦彈 +6、符陣 15+3×2、施放保護窗不回充；未滿不可放、滿充能可放、`divine_triggered` 發出、天尊迴響返還 20；**滑鼠滾輪不誤觸、右鍵與 Q 可施放**；解放 ×2 傷害與 Buff 疊加；
   - HUD：煉器模式隱藏雙武器區並顯示 3 部件＋神威條、100% 顯示釋放提示、`divine_triggered` 橫幅正確；常規模式恢復雙武器區；`reset_for_run()` 隱藏分層精靈；
   - 分層精靈：3 層皆貼圖、z 序 0/1/2、瞄準左半邊 `flip_v` 同步；
   - 終局：第 4 層單房（1 間、BOSS、>1200×900、4 根石柱、南側出生）、超頻崔珏召喚與契約（名稱／layer&mask／群組／血量縮放／`boss_spawned`）、碰牆十字彈分裂、擊敗後中央金色飛升傳送門＋紅裝寶箱、踏門觸發飛升結算（勝利主題／層數／3 部件／神威稱號）、`open()` 失敗主題契約未破；
   - 常規模式第 4 層仍為 ≥6 間隨機網格、無終局單房／超頻崔珏、雙武器與 HUD 正確。
5. **第一波回歸驗證**（另一臨時測試，測後已刪）：**16 項 PASS / 0 FAIL**——開局三選一→選符槍→3 件部件＋3 層精靈→回收折算→起卦→煉器爐進階→第 2 層且法器保留；常規模式第 4 層標準起卦直進第 5 層、不開煉器爐、雙武器。
6. **正式主場景無頭啟動**：`godot --headless --path . --quit-after 180` → `EXIT=0`、stderr **零錯誤零警告**。
7. **清理**：所有 `tools/_tmp_verify_*` 與 `.tmp_appdata` 已刪除，repo 無殘留測試檔；`project.godot` 的 `[autoload]` 仍為原 4 項原順序。

#### 20.4 後續可調校（非阻塞）
- Boss 血量以 `hp_multiplier_for_floor(4) = 2.32` 縮放（780 → ≈1810），實際手感建議實機再校準；若過硬可調 `OverclockedJudge._configure_stats()` 或第 4 層倍率。
- 神威充能在「Buff 期間」給予 20% 抑制以避免自體永動；若實機覺得回充過慢可調整 `Player._gain_divine_charge_from_damage()` 的 `factor`。
- 分層部件精靈目前 3 變體共用同一組配色，元素差異以執行期 `modulate` 柔光呈現；11.4 後續可再細分元素專屬色階。

---

### 二十一、2026-12-12 主選單賽博終端狀態列重構 ＋ 遊戲內全流程「返回標題畫面」

> 解決兩項體驗痛點：(1) 原主選單 3 枚靜態狀態膠囊塞在副標與選單間、超寬選單 74px 且無法點擊；(2) 進入道觀大廳或地牢後無法透過介面返回標題畫面（大廳亦無 `Esc` 暫停選單）。
> 全程未改動 `TitleScreen.tscn` 節點契約與 `project.godot` 的 `[autoload]` 順序。

#### 21.1 新增／修改檔案
| 檔案 | 改動摘要 |
|---|---|
| `scripts/ui/title_status_bar.gd`（**新增**，`TitleStatusBar extends Control`） | 底部懸浮停靠式「賽博終端狀態列」（`Rect2(48, 1004, 1824, 54)`、`PROCESS_MODE_ALWAYS`）：暗曜石毛玻璃底板＋頂緣青金光條＋四角符印角飾；三段式自適應 `HBoxContainer` 排版（左：鍵帽導覽 `[↑↓]`/`[Enter]`/`[Esc]`；中：4 枚 `FOCUS_NONE` 互動狀態模組 `ModeChip`/`DisplayChip`/`AudioChip`/`AimChip`，含發光 LED、字體實測自適應寬度、懸停音效與點擊快捷操作〔切常規↔煉器／開設定影音頁／一鍵靜音／循環瞄準〕；右：呼吸脈動連線燈＋`SYS ONLINE · VER 1.1`）；訂閱 `EventBus.settings_changed` 與 `game_mode_changed` 即時刷新。 |
| `scripts/ui/settings_panel.gd` | 擴充 `open(initial_tab: int = 0)`（零參數 100% 向後相容），支援開啟時直達指定分頁並自動對齊焦點。 |
| `scripts/ui/title_screen.gd` | 移除舊 3 枚超寬靜態膠囊，掛載 `TitleStatusBar` 至 `$Content` 並與選單進場動畫協同；頂部 `tag_pill` 更新為 `VER 1.1 · 電子符陣 × 擦彈回盾 × 賽博起卦 × 太古煉器` 並將寬度切齊 `600px`（`x=122..722`）；保留 `@onready var _footer` 契約並於執行期隱藏。 |
| `scripts/ui/pause_menu.gd` | 新增 `signal title_requested` 與大廳適配模式 `set_lobby_mode(enabled)`；地牢模式底部為三按鈕齊排（`繼續戰鬥`／`返回道觀`／`返回標題`），大廳模式自動隱藏冗餘的「返回道觀」並置中呈現 `繼續備戰`／`返回標題畫面`。 |
| `scripts/lobby/lobby.gd` | 掛載大廳模式 `PauseMenu`（`Esc` 隨時暫停調音量或安全返回 `TitleScreen.tscn`），移除舊 `ui_cancel` 空攔截，並更新底部操作提示條加入 `Esc 暫停 / 返回標題`（寬 1280px 無裁切）。 |
| `scripts/ui/game_over_panel.gd` | 新增 `signal title_requested`；失敗結算與金色飛升勝利結算畫面皆由單按鈕升級為雙按鈕（`返回道觀` ＋ `⌂ 返回標題畫面`），原 `open()`／`open_victory()`／`R` 鍵契約完全保留。 |
| `scripts/main.gd` | 串接 `PauseMenu` 與 `GameOverPanel` 的 `title_requested`，抽出共用清場函式 `_leave_run_to_scene()` 確保解除暫停、關閉全部彈窗、`GameManager.leave_run()` 與 `player.reset_for_run()` 後切回 `TitleScreen.tscn`。 |

#### 21.2 驗證結果
- **Godot MCP 掃描與型別診斷**：`filesystem_manage(op="scan")` 註冊 `TitleStatusBar`（`global_class_count = 120`）；7 支新增／修改腳本全數 `script_patch` 診斷 `diagnostics: []`、`reloaded: true`。
- **主選單實機檢視**：`TitleScreen.tscn` 實機啟動零錯誤，截圖確認底部狀態列 4 枚自適應模組與鍵帽導覽無截字、不與選單／封面重疊，`SettingsPanel.open()` 向後相容並正常進入 `Lobby.tscn`。
- **端到端場景流轉無頭實測**：驗證大廳暫停→返回標題、地牢暫停→返回道觀／返回標題、死亡結算→返回標題、飛升結算→返回標題共 5 條路徑全部正確切至目標場景且 `paused == false`、`run_active == false`；所有臨時測試檔已清除。

---

### 二十二、2026-12-12 賽博煉器模式流程加長（Phase 11.5：7 層三幕征途）

> 回應「煉器模式太短」回饋，將探索層數由 3 層翻倍為 **6 層完整探索 ＋ 第 7 層終局單房**（`FINAL_FLOOR = 7`），讓玩家能在一局內實打實體驗雙紅裝組合、滿階橙裝、全部 5 種賽博卦象與 6 次煉器爐養成。**常規模式全流程零改動、零回歸。**

#### 22.1 流程架構與核心改動
| 檔案 | 改動摘要 |
|---|---|
| `scripts/dungeon/dungeon_generator.gd` | `FINAL_FLOOR` 由 `4` 升至 **`7`**；新增 `_target_room_count()` 使煉器模式房間數隨幕推進（第 1–2 層 7–9 房、第 3–4 層 8–10 房、第 5–6 層 9–11 房；常規模式仍 6–8 房）；新增 `_assign_second_treasure()` 於煉器第 4–6 層（且保留 ≥4 戰鬥房）追加第 2 間寶箱房；第 3／6 層皆為守門 Boss 房（保底紅裝），第 7 層為終局單房。 |
| `scripts/weapons/artifact_affix_library.gd` | 重調 `roll_rarity_for_floor()` 適配 6 個探索層（WHITE 32→2、GREEN 36→16、BLUE 20→35、PURPLE 6→31、ORANGE 1→18.5、RED 仍僅 Boss 保底），大寶箱強化中高階偏移。 |
| `scripts/game_manager.gd` | 新增 `ARTIFACT_KILL_MAX = 8`，`enemy_count_for_floor()` 煉器模式上限提升至 8 敵／房（常規模式維持 7）。 |
| `scripts/bosses/overclocked_judge.gd` | 因應第 7 層倍率 `3.04×`，將基礎 `max_hp` 由 `780` 校準為 `680`（終局實血 ≈ `2067 HP`）。 |
| `scripts/main.gd` | `_begin_artifact_transition()` 於第 6→7 層終局前給予 `ForgePanel.FINAL_REFORGE_COUNT (8)` 次重鑄，且 5 卦取滿後改以 `PerkLibrary.pick_three()` 接續普通天賦三選一；`_start_floor()` 新增第 3／6／7 層里程碑橫幅提示。 |
| `scripts/ui/forge_panel.gd` | 新增 `FINAL_REFORGE_COUNT = 8` 與 `_floor_reforge_cap`（統一用於計費、兩態重鑄按鈕分母與底部提示，第 6 層正確顯示 `8/8` 且自 4 銅錢起跳）；動態呈現下一層進度與第 6→7 層金色「終局前最終鍛造」專屬副標與按鈕文案。 |
| `scripts/ui/cyber_hud.gd` | 頂部 `_floor_pill` 寬度微調至 `144px`（不擠壓「斬妖」），於煉器模式顯示 `第 N/7 層`（常規模式維持 `第 N 層`）。 |
| `scripts/lobby/mode_stand.gd`、`scripts/ui/game_over_panel.gd` | 同步引用 `DungeonGenerator.FINAL_FLOOR` 更新大廳模式卡「7 層三幕征途」說明與飛升結算預設層數。 |
| `AGENTS.md`、`CLAUDE.md` | 同步更新 §4.9／§4.10 與速覽表至 7 層三幕契約。 |

#### 22.2 驗證結果
- `filesystem_manage(op="scan")`：`global_class_count = 120`、`scan_completed = true`、`delta = 0`。
- 全部 9 支修改腳本經編輯器 `script_patch` 解析檢查皆為 `diagnostics: []`、`reloaded: true`；`logs_read(source="editor", since_cursor=104)` 零新增錯誤與警告。

---

### 二十三、2026-12-12 實機試玩回饋修復包（HUD 即時刷新 × 神威施放修復 × 傳送門按 E 確認）

> 針對使用者實機試玩煉器模式時即時回饋的三項核心問題（加附實機日誌捕獲的 `WraithServer` 報錯與 `浮游雷陣` 靜止 Bug），全程不中斷進行中的實機遊戲完成修復並於隔離無頭 Godot 4.8 環境完成完整編譯與行為驗收。

#### 23.1 修改檔案
| 檔案 | 改動摘要 |
|---|---|
| `scripts/player.gd` | 1. **`recompile_artifact()` 統一發出 `EventBus.artifact_parts_changed`**（移除 `setup_artifact_run()` 與 `equip_artifact_part()` 重複發訊），修正煉器爐升級部件後左下角 HUD 需換裝才刷新的 Bug。<br>2. **修復神威無法施放兩大元兇**：`_input()` 改為同時比對 `keycode` 與 `physical_keycode`（修正中文輸入法下 `Q`／`J` 失效，仍嚴格排除滑鼠滾輪）；`add_divine_charge()` 於 `>= 99.5` 自動貼齊 `100.0` 且 `try_cast_divine_skill()` 門檻對齊 `DIVINE_MAX_CHARGE - 0.5`，徹底消除 HUD 亮 100% 卻拒絕施放的假滿條死鎖。 |
| `scripts/ui/cyber_hud.gd` | 左下角 3 張法器部件卡右上角新增即時品質標籤（`_artifact_slot_rarities`）；`_on_floor_changed()` 於煉器模式防禦性刷新法器面板；右下角操作提示條依模式自動切換 `Q 切武` ↔ `Q / 右鍵 神威`。 |
| `scripts/effects/divine_skills.gd` | `_cast_thunder_orbit()` 改用 `Dictionary` 狀態取代基礎型別 lambda 值捕捉，修正 6 顆雷珠原地靜止不旋轉並消除編輯器警告；`_cast_thunder_judgement()` 改為 `0.06 * i` 錯落落雷。 |
| `scripts/enemies/wraith_server.gd` | `_on_death_extra()` 生成死亡爆彈改採 `call_deferred("add_child", ...)` ＋ `set_deferred("global_position", ...)`，消除實機日誌 `Can't change this state while flushing queries` 錯誤。 |
| `scripts/dungeon/exit_portal.gd` | 取消碰觸自動傳送，改為 `INTERACT_RADIUS = 136` 內顯示金色呼吸提示 `[ E ] 確認進入下一層`／`[ E ] 確認踏入飛升之門` 並按 `E` 才觸發 `player_reached`；新增 `_has_closer_loot_interactable()` 於更近處有未開寶箱／部件／武器時禮讓 `E` 優先權防誤傳；`golden` 精靈套用金色調。 |

#### 23.2 驗證結果
- **隔離完整編譯（含 Autoload 與全域類別）**：`player.gd`、`cyber_hud.gd`、`divine_skills.gd`、`wraith_server.gd`、`exit_portal.gd` 全部通過無頭完整編譯（`exit 0`，零語法／型別／腳本錯誤）。
- **傳送門行為自動化驗證**：40 項斷言全 PASS（含距離三態提示、未開寶箱／掉落物優先權阻擋誤傳、確認後觸發 `player_reached` 與金色飛升精靈調色）。

---

### 二十四、大廳互動式新手教學（道觀入道試煉，2026-12-12）

> 於備戰道觀大廳落地完整的「道觀入道試煉」7 步互動實戰新手教學，讓新手在安全空間內親手演練走位、混合瞄準、雙武結印、職業主動技、擦彈回盾、電子符陣轉彈與道觀設施，並透過 `SettingsManager` 持久化結業進度。

#### 24.1 新增檔案
| 檔案 | 用途與實作摘要 |
|---|---|
| `scripts/lobby/tutorial_stand.gd` | `TutorialStand`（`Area2D`，`layer = 32`／`mask = 2`、群組 `"tutorial_stands"`、`PROMPT_RADIUS = 170`）：大廳「入道教學碑」互動立碑，靠近展開浮動資訊卡並依 `SettingsManager.is_tutorial_completed()` 即時切換「未完成 · 推薦體驗」／「✓ 已結業 · 可重播」狀態；按 `E` 發出 `start_requested`。 |
| `scripts/lobby/lobby_tutorial.gd` | `LobbyTutorial`（`Node`）：7 步互動教學狀態機、零傷害安全練習彈發射器（`EnemyBullet.tscn`、`damage = 0`、群組 `"tutorial_bullets"`）、世界導引指針與雙層賽博 UI（`TutorialModalLayer` `layer = 24`、`PROCESS_MODE_ALWAYS`、群組 `"tutorial_modal"`；`TutorialHudLayer` `layer = 15` 右上任務追蹤卡＋中上完成／結業橫幅）；對外發出 `tutorial_finished(completed)`。 |

#### 24.2 修改檔案
| 檔案 | 改動摘要 |
|---|---|
| `scripts/settings_manager.gd` | 於 `user://settings.cfg` 新增 `progress/tutorial_completed`（`is_tutorial_completed()` / `set_tutorial_completed()`），持久化新手教學結業狀態且**不受 `reset_defaults()` 洗回**。 |
| `scripts/game_manager.gd` | 新增 `tutorial_auto_start` 旗標與 `request_tutorial_start()` / `consume_tutorial_auto_start()` 單次消費機制，供主選單直接切換大廳並自動啟動實戰教學。 |
| `scripts/player.gd` | 新增 3 個輕量教學輔助方法（不更動既有戰鬥邏輯）：`reset_skill_and_resonance_cooldowns()`（立即清零主動技與結印冷卻）、`set_shield_silent(value)`（靜默設盾不觸發閃白／破盾波）與 `restore_full_vitals()`（回滿三維數值並歸零擦彈條）。 |
| `scripts/lobby/training_dummy.gd` | 受擊時補發 `EventBus.enemy_damaged.emit(self, amount, hp)`，供教學步驟 2 精準統計命中木樁次數。 |
| `scripts/ui/pause_menu.gd` | `_blocked_by_other_panel()` 納入 `"tutorial_modal"` 群組，避免歡迎彈窗開啟時誤觸 `ESC` 暫停選單。 |
| `scripts/ui/title_screen.gd` | 主選單新增「◈ 新手教學 · 入道實戰演練」按鈕，並於「道法指南」彈窗新增「▸ 進入實戰教學」按鈕，點擊皆呼叫 `GameManager.request_tutorial_start()` 後進入道觀。 |
| `scripts/lobby/lobby.gd` | 於 `(900, 1180)` 掛載 `TutorialStand` 並接入 `LobbyTutorial` 完整生命週期（`_maybe_start_tutorial()` 依自動啟動或未結業開歡迎彈窗、教學碑重播、結業刷新立碑狀態、切場／離觀自動安全停止）。 |

#### 24.3 7 步互動流程與 3 大入口
- **7 步互動流程**：
  1. **步法走位**：WASD／方向鍵移動累計 `260 px`。
  2. **混合瞄準與攻擊**：滑鼠游標或 `J` 自動鎖敵，連續命中右側練功木樁 `3` 次。
  3. **切換法器與雙武結印**：`Q`／右鍵／滾輪切換不同元素法器，於 `1.2 秒` 內開火引爆雙武結印。
  4. **職業主動技**：`Space`／`Shift` 施放當前職業專屬道術。
  5. **擦彈回盾（以彈養盾）**：靜默扣盾後由木樁發射 `0` 傷安全練習彈，貼近擦彈（或近戰斬彈）充能回復護體金光。
  6. **電子符陣・連線轉彈**：`F`／中鍵落釘 `≥3` 枚圍陣並按 `X` 引爆，將練習彈反彈為友方追蹤彈。
  7. **道觀設施與出征準備**：靠近三清傳承台／出征模式台／深淵傳送陣或完成轉職／切換模式，結業並寫入 `progress/tutorial_completed = true`。
- **3 大入口**：
  1. **首次入觀歡迎彈窗**：尚未結業首次進入大廳時自動彈出 `TutorialModalLayer`，可選擇立即開始或暫時略過。
  2. **主選單直啟**：標題頁「新手教學 · 入道實戰演練」或「道法指南 → 進入實戰教學」按鈕透過 `tutorial_auto_start` 進大廳即開練。
  3. **大廳教學碑隨時重播**：隨時靠近大廳 `(900, 1180)` 的 `TutorialStand` 按 `E` 啟動或重播試煉。

#### 24.4 實機驗證結果
- **實機全流程試跑**：全部 7 個互動步驟與 3 大入口皆全通（走位進度、木樁計數、雙武結印、主動技、安全彈擦彈回盾、電子符陣轉彈、設施導引與結業存檔）。
- **視覺截圖走查與修正**：逐頁截圖檢查並修復 4 處 UI 版面／換行瑕疵，確保 1080p 下歡迎彈窗、右上追蹤卡、浮動立碑卡片與結業橫幅無裁切重疊。
- **零報錯驗收**：Godot 編輯器日誌與實機遊戲日誌全程 **0 錯誤、0 警告**。
- **修復滾輪無法切換武器**：`player.gd` 新增 `_unhandled_input` 處理 `MOUSE_BUTTON_WHEEL_UP/DOWN` ＋ `0.08s` 防抖，煉器模式維持忽略（已通過實機 `Lobby.tscn` 與無頭 `Input.parse_input_event` 5 項全驗收，日誌 0 錯誤 0 警告）。

---

### 二十五、2026-12-12 局內系統設定接入（大廳 × 地牢暫停選單）與實機驗收

> 將 Phase 10 雙分頁 `SettingsPanel`（「影音顯示／操控體驗」）直接接入 `PauseMenu`，讓玩家無論於備戰道觀大廳或地牢戰鬥中皆可按 `Esc` →「⚙ 系統設定」即時調整音量、畫面與操控設定，並維持雙層 `Esc` 返回與零破壞既有版面。

#### 25.1 修改檔案
| 檔案 | 改動摘要 |
|---|---|
| `scripts/ui/pause_menu.gd` | 底部按鈕列新增 `SettingsButton`（`⚙ 系統設定`）：大廳模式配置 3 顆等寬 `310px`（`繼續備戰`／`系統設定`／`返回標題`，間距 `31px`、左右邊距 `64px`），地牢模式配置 4 顆等寬 `233px`（`繼續戰鬥`／`系統設定`／`返回道觀`／`返回標題`，間距 `20px`、左右邊距 `64px`）；內嵌 `SettingsPanel`（`PROCESS_MODE_ALWAYS`）並於開啟設定時自動隱藏底層 `_modal`、關閉時恢復並歸還焦點；訂閱 `EventBus.settings_changed` 即時同步音量滑桿，`_unhandled_input` 於設定面板開啟時讓位以實現雙層 `Esc`（先退回暫停選單、再按解除暫停）。 |
| `scripts/ui/settings_panel.gd` | `open(initial_tab := 0)` 支援指定預設分頁，新增 `force_close()` 供父層強制收起時清狀態，並於 `_exit_tree()` 安全斷開 `EventBus.settings_changed`。 |

#### 25.2 實機與視覺截圖驗證結果
- **編輯器掃描與日誌**：`filesystem_manage(op="scan")` 通過（`global_class_count = 122`、`scan_completed = true`）；`logs_read(source="editor", since_cursor=104)` 與 `logs_read(source="game")` 全程 **0 錯誤、0 警告**。
- **大廳實機驗證（`res://scenes/Lobby.tscn`）**：
  - 按 `Esc` 開啟大廳 `PauseMenu`，截圖確認 3 顆底部按鈕（`310 × 76 px`）左右對稱無裁切、文案居中。
  - 點擊 `SettingsButton` 開啟局內雙分頁 `SettingsPanel`，截圖確認 `Frame (300, 100, 1320, 880)` 居中清晰、無重疊且底層 `_modal` 已隱藏。
  - **即時生效實測**：於「影音顯示」拖動主音量滑桿至 `39%`、切至「操控體驗」開啟 `FpsToggle`，畫面右上角即時亮出 `60 FPS` 疊層。
  - **雙層 `Esc` 實測**：第 1 次 `Esc` 僅關閉 `SettingsPanel` 並退回 `PauseMenu`（音量標籤同步顯示 `39%`、維持暫停）；第 2 次 `Esc` 關閉 `PauseMenu` 並解除暫停，角色可立即北行踏入 `DungeonPortal`。
- **地牢實機驗證（`res://scenes/Main.tscn`）**：
  - 由大廳北方傳送陣進地牢後按 `Esc` 開啟地牢 `PauseMenu`，截圖確認 4 顆底部按鈕（`233 × 76 px`、間距 `20px`）文字居中無裁切、對齊勻稱，且 `39%` 音量與 `60 FPS` 狀態跨場保留。
  - 點擊 `SettingsButton` 正常開啟局內 `SettingsPanel` 並隱藏 `_modal`，按 `Esc` 順利退回 4 鍵地牢暫停選單。
- **收尾註記**：遊戲已透過 `project_manage(op="stop")` 停止；因目前 `workspace-write` 沙盒限制寫入 `%APPDATA%\Godot\app_userdata\賽博道士：電子符咒\settings.cfg`，測試中調整的 `master_volume=0.39`、`show_fps=true` 與既有 `tutorial_completed=true` 留待有權限環境或遊戲內按「恢復預設」還原。

---

### 二十六、四大主題大關與煉器模式 13 層長征（2026-12-13）

> 建立全模式通用的「四大主題大關（World 1–4）」視覺、敵人詞綴、機關密度與守門 Boss 變體架構，並將賽博煉器模式由 7 層三幕升級為「4 大關 12 層探索 ＋ 第 13 層太古終局」完整長征（常規模式同步啟用 4 大關與無限輪迴 `R2·1-1`）。

#### 26.1 新增與修改檔案
| 類型 | 檔案 | 改動摘要 |
|---|---|---|
| 新增 | `scripts/dungeon/world_theme.gd` | `WorldTheme`（`RefCounted`）：四大主題大關＋第 13 層終局的唯一資料真相（地磚路徑、色票、石柱／電池桶增量、敵人權重與詞綴、Boss 變體參數、Boss 保底品質、樓層碼與大關標題格式化）。 |
| 新增 | `assets/sprites/tilesets/dungeon_tileset_forge.png`、`dungeon_tileset_nether.png`、`dungeon_tileset_astral.png` | 由 `tools/generate_sprites.py` 確定性產出之 3 套 `128×64`（8 格）大關主題像素地磚（全專案 PNG 由 54 張增為 **57 張**）。 |
| 修改 | `tools/generate_sprites.py` | 新增赤霄煉爐、九幽機房、太虛天網 3 套無縫地牢地磚生成管線與尺寸契約檢查（`57` 張 PNG）。 |
| 修改 | `scripts/dungeon/dungeon_generator.gd` | `FINAL_FLOOR = WorldTheme.ARTIFACT_FINAL_FLOOR (13)`；依 `WorldTheme.for_floor()` 載入對應地磚與色調、套用門／石柱／傳送門染色、敵人權重與詞綴、守門 Boss 變體及大關分階保底獎勵箱（W1 紫／W2 橙／W3–W4–終局 紅）。 |
| 修改 | `scripts/game_manager.gd` | `FLOORS_PER_WORLD = 3`、`TOTAL_WORLDS = 4`、`ARTIFACT_KILL_MAX = 8`；調整數值拉伸曲線：`hp_multiplier_for_floor` 常規每層 `+10%`（F1 `1.00×`→F13 `2.20×`）、煉器每層 `+11%` 再 `×1.6`（F1 `1.60×`→F13 `3.71×`）；`enemy_count_for_floor` 每 2 層 `+1`（常規 3–7／煉器 3–8）。 |
| 修改 | `scripts/weapons/artifact_affix_library.gd` | 將 `roll_rarity_for_floor()` 拉伸至 12 層平滑插值（`WHITE 36→2` / `GREEN 38→12` / `BLUE 19→34` / `PURPLE 6→33` / `ORANGE 1→19`），並支援 `min_rarity` 保底下限。 |
| 修改 | `scripts/dungeon/treasure_chest.gd`、`scripts/dungeon/door.gd`、`scripts/dungeon/data_pillar.gd`、`scripts/dungeon/exit_portal.gd` | 寶箱新增 `guaranteed_min_rarity` 供 Boss 分階保底；門、數據石柱與傳送門新增 `apply_theme()` 同步大關配色與精靈染色。 |
| 修改 | `scripts/enemies/enemy_base.gd`、`cyber_zombie.gd`、`glitch_paper_doll.gd`、`wraith_server.gd`、`scripts/bosses/mechanical_judge.gd` | 敵人新增大關詞綴（移速／彈速／額外彈數／銅錢／精靈染色）；`MechanicalJudge` 新增 `apply_theme_variant()` 支援 4 位大關守門 Boss 稱號、色調與彈幕節奏變體。 |
| 修改 | `scripts/main.gd`、`scripts/ui/cyber_hud.gd`、`scripts/ui/forge_panel.gd`、`scripts/ui/game_over_panel.gd`、`scripts/lobby/mode_stand.gd` | `Main` 同步虛空底色、大關進場橫幅與 `F3` 除錯逐關跳轉（`F3 → F6 → F9 → F12 → F13`）；`CyberHud` 頂部 `860px` 膠囊新增大關主題徽章與 `W-S · N/13`／`終局 · 13/13` 進度碼；`ForgePanel`／`GameOverPanel`／`ModeStand` 同步 13 層與大關標題。實機巡檢時同步修復 `CyberHud`：`BOSS_PANEL` 寬度調為 `952px`（`x=484`）消除與左上 `VITALS_PANEL` 的 8px 邊框重疊；右下操作條由 `784px` 擴寬至 `860px`（`x=1036`）消除煉器模式「ESC 暫停」右端裁切。 |

#### 26.2 四大主題大關 ＋ 終局配置總覽
| 大關 / 樓層 | `WorldTheme` 名稱（ID） | 地磚圖集 | 戰場特色與詞綴 | 守門 Boss 稱號（煉器 HP） | 煉器 Boss 寶箱保底 |
|---|---|---|---|---|---|
| **大關 1**（F1–F3） | **壹・霓虹城隍**（`neon_chenghuang`） | `dungeon_tileset.png` | 經典青藍霓虹城隍基準，均衡配置 | 城隍機判・崔珏（`781`） | 紫色（`Rarity = 3`） |
| **大關 2**（F4–F6） | **貳・赤霄煉爐**（`crimson_forge`） | `dungeon_tileset_forge.png` | 赤銅熔岩地磚、戰鬥房電池桶 `+1`、敵人加速與強化 | 赤霄爐主・炎煞判官（`992`） | 橙色（`Rarity = 4`） |
| **大關 3**（F7–F9） | **參・九幽機房**（`nether_server`） | `dungeon_tileset_nether.png` | 幽綠機櫃地磚、石柱 `+1`、紙人／怨靈高權重、敵彈 `+2` | 九幽總控・幽冥判官（`1203`） | 紅色（`Rarity = 5`） |
| **大關 4**（F10–F12） | **肆・太虛天網**（`astral_net`） | `dungeon_tileset_astral.png` | 紫金星淵地磚、石柱／電池桶各 `+1`、精英高血高彈速＋銅錢 `+1` | 太虛審判・天網判官（`1414`） | 紅色（`Rarity = 5`） |
| **終局**（煉器 F13） | **終・太古天庭**（`primordial_core`） | `dungeon_tileset_astral.png`（暖金染色） | `27×19` 太古暖金寬闊終局單房、四象限石柱、南側安全出生 | 天道核心・超頻崔珏（`2524`） | 紅色（`Rarity = 5`）＋金色飛升之門 |

#### 26.3 無頭驗證、實機視覺巡檢與零報錯結果
- **編輯器掃描與腳本載入**：`filesystem_manage(op="scan")` 通過（`global_class_count = 123`）；全部 16 支核心改動腳本於全新 Godot `--headless` 實例中無錯誤編譯載入。
- **無頭全關卡邏輯驗證（`EXIT_CODE = 0`，0 failures）**：
  - `WorldTheme.for_floor(f, false/true)` 覆蓋 F1..F13 全部命中（常規 F13 輪迴為 `壹・霓虹城隍 (R2·1-1)`；煉器 F13 進入 `終・太古天庭 (終局)`）。
  - `DungeonGenerator.generate()` 實例化驗證 F1／F3／F4／F6／F7／F9／F10／F12／F13：4 套獨立地磚圖集皆成功載入且 `TileVisualLayer.ready_for_art == true`；5 位 Boss 稱號與血量階梯（`781 → 992 → 1203 → 1414 → 2524`）及獎勵箱保底品質（`3 / 4 / 5 / 5 / 5`）全數精準命中。
  - `ArtifactAffixLibrary.roll_rarity_for_floor`（每層 1000 次抽樣）平均品質自 F01 `0.98` 平滑升至 F12 `2.53`，且 `min_rarity`（3/4/5）100% 嚴格遵守。
  - `GameManager` 曲線驗證 F1..F13：常規 `hp 1.00×..2.20×`／`enemies 3..7`；煉器 `hp 1.60×..3.71×`／`enemies 3..8`。
- **實機 1080p 截圖視覺巡檢**：於煉器模式以 `F3` 依序巡檢 F1、F3（壹・霓虹城隍）、F6（貳・赤霄煉爐）、F9（參・九幽機房）、F12（肆・太虛天網）、F13（終・太古天庭），確認 4 大關地磚紋理、色溫、Boss 染色與血條稱號辨識度鮮明，頂部 `860px` 膠囊無重疊裁切；巡檢中即時發現並修復 `BOSS_PANEL` 與左上 `VITALS_PANEL` 8px 邊框重疊及右下操作條「ESC 暫停」裁切，重跑實機截圖二次驗證通過。
- **日誌與收尾**：`logs_read(source="game")` 全程 **0 錯誤、0 警告**；暫存驗證腳本與截圖皆已清除，並已呼叫 `project_manage(op="stop")` 停止遊戲。

---

### 二十七、名作級主畫面與全介面重構（2026-12-13）

> 借鏡 **Katana ZERO × Cyberpunk 2077 × Hades × Sekiro / Ghostwire: Tokyo** 的視覺設計語言，全面淘汰舊版粗圓角霓虹方框，重塑統一的「深墨曜石 × 朱印落款 × 45° 銳利切角 × 符金／電青高對比點綴」介面體驗，並 100% 保留既有場景節點路徑、訊號、命名控制項與玩法契約。

#### 27.1 核心改動檔案
| 模組 | 檔案 | 改動摘要 |
|---|---|---|
| 設計系統 | `scripts/ui/cyber_ui.gd` | 新增 `VERMILION`、`HAIRLINE`；全面收斂底板圓角（`<=3px`）與細線外框；`create_bar()` 支援分段刻槽與前端高光點；新增 `add_chamfer_frame()`、`make_seal_stamp()`、`make_keycap()`、`add_ceremonial_header()` 4 套高階元件。 |
| 封面像素圖 | `tools/generate_sprites.py`、`assets/ui/title_bg.png` | 升級右半部朱砂與電青霓虹店招、暖金八卦月暈、濕石階倒影、斗笠道士金青雙緣逆光與漂浮符籙；維持左側 `x < 195` 低亮度暗區與 `480×270` RGB 契約。 |
| 開局主選單 | `scripts/ui/title_screen.gd`、`scripts/ui/title_status_bar.gd` | 新增 `_TitleBackdropFx`（旋轉全息八卦＋斜落霓虹雨絲＋飄升黃紙符籙＋微距掃描線）；標題改為象牙白特粗宋體「賽博道士」配朱砂印章「電子符咒」（移除粗青色描邊）；選單改為無框編號縱列＋滑動斜切發光刀鋒＋動態單行說明；底部狀態列改為全寬無框終端停靠條。 |
| 戰場與大廳 HUD | `scripts/ui/cyber_hud.gd`、`scripts/ui/minimap.gd`、`scripts/lobby/lobby.gd` | 移除厚重四邊圓角大框：左上改為 45° 切角英雄儀表板（新增像素角色頭像徽章、6 格陽壽／5 格護體／整合擦彈細條）；中上壓縮為 `680×50` 切角征途帶；Boss 血條改為無框儀式感大血條（含 50% 階段刻度）；左下改為無外框雙武／法器卡片與技能底座；大廳 HUD 同步升級頭像徽章與朱印落款。 |
| 六大彈窗介面 | `perk_card_panel.gd`、`pause_menu.gd`、`settings_panel.gd`、`game_over_panel.gd`、`artifact_starter_panel.gd`、`forge_panel.gd` | `PerkCardPanel` 升級 Hades 儀式塔羅牌面與朱金卦象卡；`PauseMenu` 與 `SettingsPanel` 改為 Cyberpunk 風格切角面板＋底線頁籤＋平貼細線列；`GameOverPanel` 失敗／飛升均改為全寬 1920px 橫幅儀式結算；`ArtifactStarterPanel` 與 `ForgePanel` 統一為切角銳利建築風格。 |

#### 27.2 實機 1080p 截圖巡檢與零警告驗證
- **全介面實機截圖巡檢**：透過 Godot 4.8 實機啟動並逐一截圖檢視 `TitleScreen`、`SettingsPanel`、`LobbyHud`、`CyberHud`（常規／煉器雙模式＋Boss 血條）、`PauseMenu`、`PerkCardPanel`、`GameOverPanel`（失敗／飛升雙結算）、`ArtifactStarterPanel` 與 `ForgePanel`，確認字體銳利、層次清晰、零重疊裁切。
- **細節修正與日誌清零**：修復 `PerkCardPanel` 儀式標題兩側翼線過近問題，並清除 7 處 `PRESET_FULL_RECT` 同步設 `size` 觸發的 Godot 4.8 錨點警告；複跑 `filesystem_manage(op="scan")` 與實機啟動檢查 `logs_read(source="game")`，確認全程 **0 錯誤、0 警告**。
- **標題選單滑鼠焦點震動修復**：修復 `TitleScreen` 滑鼠懸停／切換其他選項時第一項（`StartButton`）反彈震動問題——滑鼠懸停同步呼叫 `grab_focus()` 統一滑鼠與鍵盤焦點（消除劃過按鈕間隙時回彈至首項），並改以每顆按鈕獨立 `StyleBoxFlat.content_margin_left` 驅動文字滑動（取代直接改動 `VBoxContainer` 子節點 `position.x`，避免佈局重置與左緣碰撞箱抖動）；實機驗證 0 錯誤、0 警告。

---

### 二十八、電子符釘玩法全面重做：「御劍飛釘 × 高壓結界 × 引雷收陣」（2026-12-13）

> 徹底解決舊版符釘「只能腳下原地落釘、成陣前 1–2 釘零作用、引爆傷害偏低（26 傷）」的痛點，重構為**遠距投擲、全階段即時戰術價值、元素聯動、以彈養爆**的核心戰鬥系統，並保留既有輸入鍵位、`EventBus` 訊號與教學關卡契約。

#### 28.1 核心改動檔案（3 位子代理分範圍協作完成）
| 模組 | 檔案 | 改動摘要 |
|---|---|---|
| 符陣核心與彈體 | `scripts/effects/talisman_array.gd`、`scripts/weapons/bullet.gd`、`scripts/weapons/enemy_bullet.gd` | 支援遠距投擲殘影與落地 `68 px` 震擊／`60 px` 清彈；單釘超頻己彈（`Bullet.apply_overcharge()`：`+35%` 傷、`+20%` 彈速、`+1` 穿透）；2 釘高壓雷索電擊＋`0.16s` 節奏截彈；3–4 釘結界減速敵彈至 `0.52×`（`EnemyBullet.apply_array_slow()`）＋每 `0.60s` 元素脈衝（火灼傷／雷連鎖電弧／風與五行相生安全牽引）；收陣擴大 `64 px` 容差聚怪、以彈養爆（最高 `+100%`）、基礎 `56` 傷（第 4 釘 `+14`）、`1.15s` 定身、資源必回饋、元素終結（離火灼陣／追蹤天雷／疾風加速）與八卦超頻免費起手釘。 |
| 玩家與起卦整合 | `scripts/player.gd`、`scripts/dungeon/perk_library.gd` | `_compute_pin_throw_target()` 依滑鼠／鎖敵模式遠距投釘（`440 px`）並以 Layer 1 射線防穿牆（回縮 `18 px`）；耗靈降為 `6 MP`（八卦超頻 `3 MP`）、冷卻 `0.15s`；繼承當前武器元素；站於自身 3–4 釘結界內享射速 `+25%`（間隔 `×0.80`）與 `+5 MP/s` 回靈；新增 `grant_array_haste()` 與完整 `reset_for_run()` 重置；同步更新 `hex_array_overclock` 說明。 |
| 介面與教學文案 | `scripts/ui/cyber_hud.gd`、`scripts/ui/title_screen.gd`、`scripts/lobby/lobby_tutorial.gd` | `CyberHud` 左上符釘狀態列依階段即時顯示 `F 投釘 → 增幅靈樞 → 雷索截彈 → X 收陣引爆`；同步更新主選單「道法指南」與大廳實戰教學第 6 步文案。 |

#### 28.2 實機驗證結果
- `filesystem_manage(op="scan")` 通過（`global_class_count = 123`），全部 8 支改動腳本經 Godot 解析器驗證無錯誤。
- 於 Godot 4.8 實機執行 `Lobby.tscn` 與 `Main.tscn` 完整驗證：遠距投釘（實測 `F` 鍵扣 `6 MP`）、`Bullet` 超頻增傷與穿透、`EnemyBullet` 結界緩速與反彈、`is_point_in_domain` 站陣判定、高壓收陣引爆＋五行／風加速＋`hex_array_overclock` 免費殘留起手釘、`CyberHud` 階段文案連動與 `Player.reset_for_run()` 全數通過；`logs_read(source="game")` 全程 **0 錯誤、0 警告**，並同步更新 `AGENTS.md` 與 `CLAUDE.md`。






---

### 二十九、GitHub 版本控制綁定（2026-12-13）

> 專案正式納入 Git 版本控制並同步至 GitHub，建立日後協作與回溯的基礎。

#### 29.1 倉庫資訊
| 項目 | 內容 |
|---|---|
| 遠端倉庫 | `https://github.com/moondream1122/cyber-taoist` |
| 分支 | `main`（已設定上游追蹤 `origin/main`） |
| 提交身分 | `moondream1122 <lamgodx250@gmail.com>`（僅限本專案，未改動全域設定） |
| 納入版控 | **638 個檔案**（scripts 136、assets 121、addons/godot_ai 339、scenes 15、tools、resources、project.godot、三份工程文件） |
| 排除項目 | `.godot/` 快取、`.agents/` 技能包、`addons/.godot_ai_update/`、`__pycache__/`、`skills-lock.json`、孤兒檔 `tmp_p73_wire.png.import` |
| 保留項目 | 全部 `.import` / `.uid` 側車檔（維持 Godot 匯入設定與 UID，換機 clone 不失效） |

#### 29.2 提交歷史
1. `1eade4b` chore: 初始化《賽博道士：電子符咒》版本控制
2. `3b23014` Initial commit（GitHub 端既有 README）
3. `5d07507` Merge remote-tracking branch 'origin/main'（合併遠端歷史，零覆蓋）
4. 後續：補上完整 `README.md`（專案介紹、五大核心機制、操作鍵位、目錄結構、開發文件索引）

#### 29.3 環境問題與解法
- **`schannel` TLS 後端取不到憑證**：本機 `git ls-remote` 回報 `SEC_E_NO_CREDENTIALS (0x8009030e)`；已於**本專案**設定 `http.sslBackend=openssl` 修正（未改動全域設定）。
- **沙盒無法完成 GCM 授權**：DSH 沙盒禁止子程序建立具名管線，Git Credential Manager 的 `sh/bash` 提示腳本回報 `couldn't create signal pipe, Win32 error 5`，因此推送需由使用者在一般終端機執行 `git push` 完成（已驗證成功）。
- **安全網分支**：`backup-local-before-sync` 保留合併前的本地狀態，必要時可 `git reset --hard` 回復。

#### 29.4 驗證結果
- `git rev-parse main` 與 `git rev-parse origin/main` 完全一致（`5d07507`），本地與遠端各 **638 個檔案**、差異 `0`。
- `git status --porcelain` 為空（工作區乾淨），上游追蹤為 `origin/main`。
- 本次為純版本控制與文件建置，**未修改任何遊戲程式碼**，故不需重跑 Godot 實機驗證。

#### 29.5 全自動推送機制（PAT + `http.extraHeader`）
> 為了繞開 DSH 沙盒無法執行 Git Credential Manager 具名管線的限制，改以 Fine-grained PAT 搭配單次 `http.extraHeader` 完成授權。

- **憑證存放**：`.git/pat.txt`（Git 內部目錄，永不進入版控）；**不寫入** `.gitconfig`、`git remote -v` 或任何受版控檔案。
- **推送腳本**：`.git/dk-push.ps1`，執行 `powershell.exe -NoProfile -ExecutionPolicy Bypass -File .git\dk-push.ps1`：
  1. 讀取 `.git/pat.txt` → 組 `Basic` 授權標頭 → `git -c http.extraHeader=... push -u origin main`。
  2. `git` 的進度訊息走 stderr，腳本以字串化方式捕捉並改用 `$LASTEXITCODE` 判成敗（避免 PowerShell 將 stderr 誤判為終止性錯誤）。
  3. 推送後自動 `fetch` 並比對 `main` 與 `origin/main` 的 SHA，輸出 `SYNC OK` 或 `SYNC MISMATCH`。
- **編碼雷區**：`.ps1` 若含中文且為「無 BOM 的 UTF-8」，Windows PowerShell 5.1 會誤判為 ANSI 而解析失敗，故腳本主體採**純 ASCII**（與本檔 §6.2 第 6 條同源）。
- **安全提醒**：token 可隨時於 GitHub → Settings → Developer settings 撤銷；撤銷後僅需更新 `.git/pat.txt`。
- **驗證**：實測推送成功，`local == remote (6712db1)`，遠端 638 個檔案、差異 `0`。
