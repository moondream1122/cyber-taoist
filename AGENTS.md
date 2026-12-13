# AGENTS.md — 《賽博道士：電子符咒》(Cyber Taoist) 工作區規範

> 本檔為專案最高架構與工程契約（Phase 1–8 全部落地並通過 Godot 實機驗證）。開工前請同步閱讀根目錄 `PROGRESS.md` 的「當前進度指標」與「AI 交接備忘錄」。

## 1. 專案概覽與 1080p 渲染規範
- **遊戲類型**：2D 俯視角賽博龐克像素風 Roguelike 彈幕地牢動作遊戲（核心差異化：**電子符陣佈陣 × 擦彈以彈養盾 × 賽博起卦改寫樓層規則**）。
- **引擎版本**：Godot 4.x（目前專案為 `4.8` / `Mobile` renderer，純 GDScript）。
- **啟動與場景流轉**：
  - `res://scenes/ui/TitleScreen.tscn`（`main_scene`，開局主選單）→ `res://scenes/Lobby.tscn`（備戰道觀／選職練功）→ `res://scenes/Main.tscn`（隨機網格地牢）。
  - `Main._ready()` 具安全防呆：若 `GameManager.run_active == false` 會自動轉回 `Lobby.tscn`。
- **解析度與縮放**：
  - 基礎邏輯解析度（Viewport）：**`1920 x 1080`（原生 1080p）**，Stretch Mode = `canvas_items`，Aspect = `keep`。
  - 玩家 `Camera2D` 預設 `Zoom = Vector2(1.0, 1.0)`。
  - 貼圖過濾（Texture Filter）= `Nearest`（`default_texture_filter = 0`），開啟 `Snap 2D Transforms to Pixel`。
  - `WorldEnvironment` 開啟低強度 `Glow`（`Bloom <= 0.05`，避免高解析度下畫面發糊）。
- **1080p 實體與房間比例基準（新增物件必須對齊此尺度）**：
  - 玩家碰撞箱 `32 x 56 px`（視覺比例約 `40–64 px`），移速依職業 `340–390 px/s`（預設外勤道士・阿玄 `360 px/s`）。
  - 地牢格寬 `TILE = 64 px`，標準房間 `21 x 13` 格（`1344 x 832 px`），5×5 網格世界 `7360 x 4800 px`。
  - `AimArea` 半徑 `480 px`、`BEAM_RANGE = 1280 px`、玩家子彈 `600–1040 px/s`、敵彈 `220–312 px/s`。
- **美術狀態（Phase 7.2–7.4 正式像素美術期 ＋ Phase 11.4 法器分層 ＋ 四大主題大關地磚 ＋ 零崩潰幾何降級）**：
  - 正式像素圖檔（共 **57 張 PNG**：原 27 張 ＋ 27 張法器分層部件 ＋ 3 張大關主題地磚，共 4 套地牢主題地磚）統一由 `tools/generate_sprites.py` 確定性生成，透過 `ArtLibrary` 載入；若圖檔缺漏則自動回退至程式幾何（`Polygon2D`、`Line2D`、`ColorRect`），嚴禁讓缺圖阻斷啟動（詳見 §7）。

---

## 2. 目錄結構與 Autoload 單例規範
新增或修改檔案時，必須嚴格遵守以下路徑，禁止將檔案散落在根目錄：
- `res://scenes/`：所有 `.tscn` 場景檔（`Lobby.tscn`、`Main.tscn`，及子目錄 `player/`, `enemies/`, `bosses/`, `weapons/`, `dungeon/`, `ui/`）。
- `res://scripts/`：對應的 `.gd` 腳本（頂層 `EventBus.gd`、`game_manager.gd`、`audio_manager.gd`、`main.gd`、`player.gd`，及子目錄 `art/`, `bosses/`, `dungeon/`, `effects/`, `enemies/`, `lobby/`, `pickups/`, `player/`, `ui/`, `weapons/`）。
- `res://resources/`：自訂 `Resource` 腳本（`weapon_data.gd`、`perk_data.gd`、`character_data.gd`）及其 `.tres` 資料檔。
- `res://shaders/`：受擊閃白（Hit Flash）與賽博故障效果等 `.gdshader` 檔案。
- `res://assets/`：正式像素圖檔（`sprites/` 56 張 ＋ `ui/title_bg.png` 1 張，含 4 套地牢大關地磚與 27 張法器分層部件）。
- `res://tools/`：確定性像素美術生成器 `generate_sprites.py` 與視覺檢查圖 `preview_batch*.png`。

### Autoload 載入順序（`project.godot` → `[autoload]`，不可顛倒）
1. `_mcp_game_helper`：`res://addons/godot_ai/runtime/game_helper.gd`（Godot AI 外掛自動註冊）
2. `EventBus`：`res://scripts/EventBus.gd`（全域事件匯流排）
3. `GameManager`：`res://scripts/game_manager.gd`（單局層數、擊殺、難度與已選職業；`_ready()` 連 `EventBus`，須排在 `EventBus` 之後）
4. `AudioManager`：`res://scripts/audio_manager.gd`（程式合成 8-bit 音效單例；排在 `GameManager` 之後）

---

## 3. 物理碰撞層、位元值與群組契約（不可任意更改）
修改或新增任何 `CollisionObject2D`（`CharacterBody2D`、`Area2D`、`StaticBody2D`）時，必須嚴格對照此表；**程式碼指定 `collision_layer` / `collision_mask` 一律填位元值，不可誤填層號**：

| Layer | 位元值 | 名稱 | 用途 | 預設 Mask（層 / 位元值） |
| :--- | :---: | :--- | :--- | :--- |
| **1** | `1` | `World` | 牆壁、封鎖門、數據石柱（掩體）、過載電池桶本體 | `0` |
| **2** | `2` | `Player` | 玩家本體 | `1, 6`（`1 \| 32 = 33`） |
| **3** | `4` | `Enemy` | 敵人本體、練功木樁、關底 Boss 本體 | `1, 2`（`1 \| 2 = 3`） |
| **4** | `8` | `PlayerBullet` | 玩家子彈、反彈後的敵彈 | `1, 3`（`1 \| 4 = 5`） |
| **5** | `16` | `EnemyBullet` | 敵方彈幕、Boss 彈幕（反彈後轉為 `layer=8, mask=5`） | `1, 2`（`1 \| 2 = 3`） |
| **6** | `32` | `Pickup` | 數據靈珠、賽博銅錢、掉落武器、寶箱、商店／傳承台／傳送陣互動區 | `2`（`2`） |

- **可破壞機關規則（`OverloadBarrel`）**：實體阻擋設於 `Layer 1 (1)`、`mask = 0`；子節點 `Area2D` 設 `collision_mask = 8 | 16`（偵測 Layer 4 與 Layer 5），並同時保留 `area_entered` 與 `take_damage()` 雙引爆路徑，以 `_exploded` 旗標去重。
- **標準群組（Groups）**：
  - 玩家：`"player"`
  - 所有敵人、木樁與 Boss：`"enemies"`
  - 所有敵方子彈：`"enemy_bullets"`
  - 互動與場景物件：`"weapon_pickups"`、`"chests"`、`"exit_portal"`、`"level_root"`（供 `EffectsRoot.of(self)` 解析換層自動清理容器）、`"lobby_dummy"`、`"lobby_portal"`

---

## 4. 核心玩法、操作輸入與視覺色票契約（Phase 1–8）

### 4.1 標準賽博色票
- 背景地板：`#0D0B14`（維持深色低對比，確保彈幕可讀性）｜牆壁與石柱掩體：`#1E243B`（霓虹描邊 `#00F0FF`）
- 三位主角：外勤道士・阿玄（`#00F0FF` ＋ 斗笠 `#FFE600`）、雷法劍修・紫霄（`#9D00FF` ＋ `#00F0FF`）、符籙術士・丹青（`#FF4500` ＋ `#FFD700`）
- 普通敵人（AI 妖魔）：`#FF0055`｜關底 Boss（機械判官・崔珏）：暗金 `#D4AF37` ＋ 判官紅 `#FF0033`
- 商店／寶箱／銅錢：`#FFD700`｜過載電池桶（危險機關）：`#FF5500`

### 4.2 三職業與主動技能（`dash` 綁定 `Space` / `Shift`）
| 職業 | `class_id` | HP / 金光 / MP / 移速 | 初始雙武 | 主動技（冷卻） |
| :--- | :--- | :--- | :--- | :--- |
| 外勤道士・阿玄 | `wanderer` | `6 / 5 / 150 / 360` | 鎮煞電子符槍＋高壓雷擊桃木劍 | 賽博縮地術（`4.5s`，瞬移 `300 px`、`0.35s` 無敵、殘影、起點 `0.6s` 爆破符咒） |
| 雷法劍修・紫霄 | `sword_saint` | `4 / 8 / 120 / 390` | 高壓雷擊桃木劍＋青冥風雷摺扇 | 萬劍歸宗・電磁斬（`5.5s`，突進 `320 px`、`0.4s` 無敵、`240 px` 環形劍氣清彈＋`18` 傷＋定身 `1s`） |
| 符籙術士・丹青 | `talisman_master` | `5 / 4 / 220 / 340` | 紅蓮業火噴射器＋八卦算力浮游砲 | 八門遁甲・超頻法陣（`7.0s`，`260 px` 八卦陣 `3.5s`：清彈＋`12 MP/s`＋射速 `+35%`；被動結印冷卻 `-1.5s`） |

### 4.3 輸入映射契約（`project.godot` → `[input]`）
- 移動：`move_up / move_down / move_left / move_right`（WASD / 方向鍵）
- 攻擊與武器：`shoot`（滑鼠左鍵 / `J`）、`switch_weapon`（`Q` / 滑鼠右鍵 / 滾輪）、`weapon_slot_1..6`（數字鍵 `1–6`）
- 主動技與電子符陣：`dash`（`Space` / `Shift`）、`place_pin`（`F` / 滑鼠中鍵）、`detonate_array`（`X`）
- 系統與互動：`interact`（`E`）、`pause`（`Esc`）、`restart_run`
- 除錯快捷鍵：`debug_clear_room`（`F1`）、`debug_next_floor`（`F2`）、`debug_boss_floor`（`F3` 跳至第 3 層 Boss）

### 4.4 「以彈養盾」與混合瞄準（Phase 8）
- **取消被動脫戰回盾**：護體金光（`shield`）不再隨時間自動回復，改為**主動擦彈與近戰清彈充能**：
  - 敵彈進入玩家周圍 `GRAZE_RADIUS = 96 px` 且尚未標記 `EnemyBullet.grazed` 時觸發擦彈（`+0.35` 充能／彈）。
  - `MeleeSwing` 與充能條聯動：青冥摺扇反彈敵彈 `+0.30`/彈、桃木劍斬碎敵彈 `+0.15`/彈。
  - 充能條達 `1.0` 時回復 `1` 點護體金光並發出 `EventBus.graze_shield_restored`（滿盾時溢出轉換為 `+4 MP`）。
- **混合瞄準**：採**滑鼠游標優先**（移動或點擊滑鼠即精準朝游標開火）；使用鍵盤 `J` 射擊時退回 `AimArea` 最近敵人自動鎖定。

### 4.5 電子符釘「御劍飛釘 × 高壓結界 × 引雷收陣」（`TalismanArray`，`scripts/effects/talisman_array.gd`）
- **遠距飛釘投擲**：按 `place_pin`（`F` / 滑鼠中鍵）朝滑鼠游標（或自動瞄準鎖定敵人／朝向）投擲元素符釘（射程 `440 px`，以 Layer 1 射線阻擋回縮 `18 px` 防穿牆）：常規耗靈 `6 MP`（八卦超頻 `3 MP`）、冷卻 `0.15s`、場上上限 `4` 枚（替換最早一枚）、單釘壽命 `24s`，繼承當前武器元素（`FIRE / THUNDER / WIND / NONE`）。落地瞬間觸發 `68 px` 震擊（基礎 `14` 傷＋`0.30s` 微暈）並清除 `60 px` 內敵彈（每顆 `+0.08` 擦彈充能）。
- **全階段即時戰術價值**：
  - **1+ 枚（超頻靈樞）**：玩家子彈（`Bullet`，`"player_bullets"` 群組）穿過任一符釘 `46 px` 或封閉結界內即觸發 `apply_overcharge()`（傷害 `+35%`、彈速 `+20%`、額外穿透 `+1`）。
  - **2+ 枚（高壓雷索）**：相鄰符釘形成即時高壓雷索，每 `0.30s` 電擊觸線敵人（基礎 `10` 傷），並以 `0.16s` 節奏截斷觸線敵彈（每顆 `+0.08` 擦彈充能）。
  - **3–4 枚（結界領域）**：封閉多邊形內敵彈即時減速至 `0.52×`（`EnemyBullet.apply_array_slow()`）；每 `0.60s` 觸發結界脈衝（火 `+35%` 灼傷／雷微暈＋外圈連鎖電弧／風或五行相生向陣心安全牽引 `36 px`）；玩家站於自身結界內（`is_point_in_domain()`）享射速 `+25%`（間隔 `×0.80`）與 `+5 MP/s` 回靈。
- **按 `detonate_array`（`X`）收陣引爆（需 ≥3 枚）**：
  - 邊緣容差擴大至 `64 px`，先逆轉陣內敵彈為友彈（每顆 `+3 MP`、`+0.18` 擦彈充能，並提供 `+10%` 以彈養爆增傷、上限 `+100%`），再將敵人向陣心安全聚怪牽引並造成高壓符爆（基礎 `56`、第 4 釘 `+14`、定身 `1.15s`，每命中 1 敵額外回 `6 MP` ＋ `+0.22` 擦彈充能）。
  - 陣型倍率：**四象鎮嶽陣**（`×1.55`）、**八卦鎖妖陣**（`×1.40`）、**三才貫雷陣**（`×1.30`）、**三才聚靈陣**（`×1.15`）；含 2 種以上元素追加 **五行相生**（`×1.25`）。
  - 元素終結：火留 `2.4s` 離火灼陣、雷劈最多 3 名敵人追蹤天雷、風賦予玩家 `2.5s` 疾風加速（`+22%` 移速）。
- 換層時由 `Main._start_floor()` 自動清除前一層殘留符釘；玩家新增欄位（`_pin_throw_cd`、`_in_talisman_domain`、`_domain_mp_accum`、`_array_haste_left`）皆於 `Player.reset_for_run()` 歸零。

### 4.6 武器數據驅動與雙武結印
- 所有武器封裝於 `WeaponData`（`resources/weapon_data.gd`），含元素枚舉 `Element { NONE, FIRE, THUNDER, WIND }`、`is_melee` 與 `can_reflect_bullets`。
- `EnemyBullet` 提供 `grazed: bool` 與向後相容簽章 `reflect(new_direction: Vector2, damage_mult: float = 1.0)`（`damage_mult > 1.2` 時升級為金色高速彈 `speed = 1120.0`）。
- **雙武結印**：切換武器後 `1.2 秒` 內開火且兩武元素不同（非 `NONE`），觸發法陣（全域冷卻 `6 秒`；丹青被動 `-1.5s`）：`FIRE+THUNDER`（天雷地火陣）、`THUNDER+WIND`（九霄連鎖閃電）、`FIRE+WIND`（三昧焚風護環）。

### 4.7 賽博起卦改寫樓層規則（`PerkLibrary`，Phase 8）
- `PerkLibrary` 包含 8 種普通天賦 ＋ **5 種唯一賽博卦象卡**（`max_stack = 1`，ID 以 `"hex_"` 開頭）。
- 過關三選一由 `PerkLibrary.pick_three()` 抽取：**只要卦象池非空，第 1 張必為卦象卡**；`PerkCardPanel` 標題為「天機起卦 × 道術天賦 ▸ 三選一」並以 `【卦】` 徽章區隔。
- 5 種卦象契約與跨模組聯動點（所有卦象旗標與倍率**必須在 `Player.reset_for_run()` 中完整歸零**）：
  1. `hex_li_fire`（**離火劫**）：戰鬥房 `OverloadBarrel` 數量 `+2`（`dungeon_generator.gd`）、爆炸與清彈半徑 `×1.45`（`overload_barrel.gd`）、敵人死亡引爆半徑 `136 px` / `10` 傷離火餘燼並清彈（`enemy_base.gd`）。
  2. `hex_taiji_reflect`（**太極逆轉**）：摺扇與符陣反彈敵彈傷害 `×3`（`speed = 1120` 金彈），擦彈充能效率 `+60%`（`player.gd` / `melee_swing.gd` / `talisman_array.gd`）。
  3. `hex_array_overclock`（**八卦超頻**）：飛釘耗靈減半（`3 MP`）、雷索／結界／收陣傷害 `+45%`、收陣時陣心追加半徑 `260 px` / `32` 傷天雷轟擊，並於陣心免費殘留 `1` 枚起手釘（`player.gd` / `talisman_array.gd`）。
  4. `hex_karma_wager`（**功德抵押**）：陽壽上限鎖死 `2`，換取全傷害 `+60%`、射速間隔 `×0.75`（`player.gd`）與銅錢掉落 `×2`（`enemy_base.gd`）。
  5. `hex_thunder_graze`（**九霄感應**）：擦彈範圍 `+30%`，每次擦彈 `40%` 機率對最近敵人劈出 `8` 傷追蹤閃電（`player.gd`）。

### 4.8 地牢房間類型與無素材音效契約
- **房間類型**：`Start`（出生房）、`Combat`（戰鬥房，封門清怪掉寶箱）、`Treasure`（寶箱房）、`Shop`（賽博黑市商店房）、`Exit`（傳送門房，每第 3 層 `floor % 3 == 0` 轉為 `Boss` 房，Boss 為機械判官・崔珏）。
- **無素材音效契約**：`AudioManager`（`scripts/audio_manager.gd`）在 `_ready()` 以數學波形（方波／鋸齒／三角／白噪音）預先合成 16-bit / 22050 Hz `AudioStreamWAV`，搭配 16 槽 `AudioStreamPlayer` 物件池播放（含 Phase 8 新增 `array_pin`、`array_detonate`、`graze`、`hexagram`），不依賴任何外部 `.wav` / `.ogg` 檔。呼叫前若不確定存在與否可先查 `AudioManager.has_sfx(name)`。

### 4.9 賽博煉器模式「太古電子法器」（Phase 11.1／11.2 核心，11.3／11.4 神威與終局見 §4.10）
- **模式切換**：大廳 `ModeStand`（Layer 6, mask 2）按 `E` 切換 `GameManager.game_mode`（`"standard"` ↔ `"artifact"`）；模式**跨局保留**（同 `selected_character_id`），但法器原型 `artifact_archetype`（`sword`／`gun`／`bagua`）每局由 `ArtifactStarterPanel` 重新三選一。
- **平衡契約**：`GameManager.hp_multiplier_for_floor()` 於煉器模式乘上 `1.6`；常規模式公式不變。
- **部件與編譯**：每局 3 件部件（`ArtifactPartData.Slot.CORE/FRAME/GRIP`）＋品質 `Rarity.WHITE..RED`（0..5，詞條欄位 0/1/2/3/4/4、回收價 3/5/8/13/20/30）；`ArtifactAssembler.compile()` 編譯唯一 `WeaponData` 並**強制夾限**（damage≥1、mp_cost≥0、fire_interval 依原型下限 0.14／0.08／0.16、彈道 1..9、暴擊率 0..0.75、暴擊倍率 1.75..3.5）。15 種基礎詞條＋6 種紅詞條皆真實生效。
- **神威映射**：3 件部件元素多重集合 → 12 種神威（三才三原型／單元素 ×3／雙元素組合）；`ArtifactAssembler.resolve_divine_skill()` 為唯一真相，掉落物與煉器爐預覽必須即時呼叫同一函式。
- **單武拼裝**：煉器模式 `player.slots == [compiled_weapon]`（長度 1），**禁止切換雙武器、不觸發雙武結印**；`equip_weapon()` 在煉器模式回傳 `null`（`WeaponPickup` 不作用）；`reset_for_run()` 必須還原雙武器槽與所有煉器欄位。
- **掉落契約**：寶箱煉器模式掉部件（小 1／大 2，`call_deferred` 掛載）；Boss 大寶箱 `force_red_part = true`（保底紅色品質）；黑市 `MYSTERY` 改為「太古部件匣」（6 銅錢、必得藍～紫）。部件掉落物群組 `"artifact_pickups"`、Layer 6/32、mask 2。
- **過關流程（煉器模式）**：`_request_floor_transition()` → 回收全部 `"artifact_pickups"`（排除待刪，折算銅錢並清空）→ 重鑄次數重置（常規層 `6` 次；第 6→7 層終局前最終鍛造 `8` 次）→ `PerkLibrary.pick_three_hexagrams()` 有未取卦象先開起卦（5 卦取滿後改開普通天賦三選一）→ `ForgePanel`（進階品質／升級詞條／重鑄詞條）→ `forge_completed` → `advance_floor()` → 下一層。常規模式流程不得改動。
- **暫停相容**：`ArtifactStarterPanel`（layer 23、群組 `artifact_starter_panel`）、`ForgePanel`（layer 22、群組 `forge_panel`）皆 `PROCESS_MODE_ALWAYS`；`PauseMenu._blocked_by_other_panel()` 必須同時阻擋這兩個群組。

### 4.10 神威技能、四大主題大關與 13 層太古終局（Phase 11.3–11.5 ＋ 四大主題大關擴展）
- **神威施放**：`Player.try_cast_divine_skill()` 需煉器模式且 `divine_charge >= 100`；**僅接受鍵盤 `Q` 或滑鼠右鍵，嚴禁滑鼠滾輪誤觸**（`MOUSE_BUTTON_WHEEL_UP/DOWN` 一律忽略）。施放後歸零充能（天尊迴響 `red_divine_echo` 返還 20）、播 `divine_cast`、震屏 16、`DivineSkills.cast()`、發 `divine_triggered(skill_id, name)`。
- **12 種神威**：`scripts/effects/divine_skills.gd` 的 `DivineSkills.cast()` 為唯一執行點，12 招全部真實生效（傷害／清彈／定身／反彈／短時 Buff），特效掛 `EffectsRoot.of(player)`；延時效果一律用「掛在宿主底下的 Timer」排程（換層／宿主釋放自動取消，禁止 `SceneTree.create_timer` 捕捉節點造成 freed-capture 錯誤）。
- **充能來源**：敵人受傷 `amount × 1.1`（施放後 0.8s 保護窗、Buff 期間 20% 抑制防自體永動）、擦彈 `+6.0`、電子符陣引爆 `15 + 3 × 命中敵數`；一律經 `Player.add_divine_charge()`（含 `divine_charge_pct` 詞條加成）。
- **HUD 雙模式與大關標題列**：`CyberHud` 左下角依 `GameManager.is_artifact_mode()` 切換——常規＝雙武器＋雙武結印；煉器＝「太古電子法器面板」（3 部件卡＋神威充能條＋滿充能釋放提示＋`divine_triggered` 橫幅）。頂部 `860px` 膠囊同步顯示大關主題徽章與進度碼（煉器模式顯示 `W-S · N/13`／`終局 · 13/13`；常規模式顯示 `W-S · 第 N 層` 或二周目起 `R2·W-S`）。切換不得破壞常規模式原版面。
- **分層法器精靈**：27 張 `assets/sprites/artifacts/{archetype}_{core|frame|grip}_{0..2}.png`（32×32 RGBA，統一朝右、握把基準 (7,16)）；`Player` 在 `WeaponPivot` 下建立 3 層 `Sprite2D`（grip z0／frame z1／core z2、scale 2.0、NEAREST、元素色柔光、`flip_v` 同步）；任一層缺圖 → 保留程式幾何剪影（Zero-Crash Fallback）；`reset_for_run()` 必須隱藏分層精靈並還原常規武器視覺。
- **四大主題大關（`WorldTheme`，`scripts/dungeon/world_theme.gd`）**：全模式共用 4 大關（每大關 3 層探索：F1–3 **壹・霓虹城隍** `dungeon_tileset.png`、F4–6 **貳・赤霄煉爐** `dungeon_tileset_forge.png`、F7–9 **參・九幽機房** `dungeon_tileset_nether.png`、F10–12 **肆・太虛天網** `dungeon_tileset_astral.png`），統一驅動地磚圖集、虛空／門／石柱／傳送門配色、機關增量、敵人權重與詞綴、以及 4 位守門 Boss 變體（城隍機判・崔珏／赤霄爐主・炎煞判官／九幽總控・幽冥判官／太虛審判・天網判官）。常規模式自第 13 層起循環進入輪迴（`R2·1-1` 起跳），無終局單房。
- **煉器模式 13 層長征與終局單房（`DungeonGenerator.FINAL_FLOOR = 13`）**：煉器模式為「4 大關 12 層探索 ＋ 第 13 層『終・太古天庭』終局單房」；第 3／6／9／12 層皆為守門 Boss 戰（獎勵箱採大關分階保底：W1 紫 `3`／W2 橙 `4`／W3–W4–終局 紅 `5`），掉落品質曲線平滑拉伸至 12 層（F12→13 終局前鍛造保留 8 次重鑄）。僅當 `GameManager.is_artifact_mode() and floor_number >= 13` 才生成單一 27×19 太古暖金終局戰場（四象限 4 根 `DataPillar`、南側安全出生、踏入召喚 `OverclockedJudge`）；擊敗後中央生成 `golden = true` 的 `ExitPortal`（飛升之門）＋保底紅裝獎勵箱。
- **終局 Boss**：`scripts/bosses/overclocked_judge.gd`（`OverclockedJudge extends EnemyBase`＝`CharacterBody2D`），`layer=4`／`mask=3`／`"enemies"`、680 基礎 HP（第 13 層煉器倍率 `×3.71` ≈ `2524 HP`）、三招輪替（碰牆分裂十字彈／雙線雷射／環形彈幕＋電池桶召喚上限 4）、半血狂暴；`EventBus.boss_*` 與 `defeated` 訊號契約齊備。
- **飛升結算**：煉器模式 `current_floor >= DungeonGenerator.FINAL_FLOOR (13)` 踏門改呼叫 `GameOverPanel.open_victory(floor, kills, archetype, parts, divine_name)`（暗金「太古飛升・天道破譯」主題），不再進下一層；`open(floor, kills)` 失敗結算契約與赤紅主題**必須完全不變**並自動隱藏勝利區塊。

---

## 5. GDScript 編碼規範與 EventBus 通訊契約
1. **強制靜態型別**：所有變數、函式參數與回傳值必須明確標註型別（例如 `var hp: int = 6`、`func take_damage(amount: int) -> void:`），優先使用 `:=` 進行型別推斷。
2. **嚴禁 Godot 3 過時語法**：使用 `CharacterBody2D`（非 `KinematicBody2D`）、無參數 `move_and_slide()`、`await`（非 `yield`）、`create_tween()`、`TileMapLayer`（非舊版 `TileMap`）、`super()`、`@export` / `@onready`。
3. **通訊原則（Signal Up, Call Down）**：跨系統通訊一律透過 `EventBus` 訊號或 `AudioManager` 方法，禁止脆弱的深層 `get_parent()` 鏈。
4. **暫停相容性**：所有彈出式 UI（天賦／起卦三選一、死亡結算、ESC 暫停選單、標題頁）根節點必須設為 `Process Mode = Node.PROCESS_MODE_ALWAYS`，確保在 `get_tree().paused = true` 時仍可操作。

### `EventBus` 關鍵訊號速查（新增通訊優先復用，勿隨意更名）
- **玩家與敵人**：`player_health_changed(hp, hp_max)`、`player_shield_changed(shield, shield_max)`、`player_mp_changed(mp, mp_max)`、`player_damaged(amount)`、`player_died()`、`enemy_damaged(enemy, amount, current_hp)`、`enemy_died(enemy, at_position)`
- **武器與經濟**：`weapon_changed(slot, weapon_name, element_name)`、`resonance_triggered(seal_name)`、`resonance_cooldown_changed(left, total)`、`screen_shake_requested(strength)`、`currency_changed(total, delta)`、`pickup_collected(kind, amount)`
- **進程、探索與 Boss**：`floor_changed(floor_number)`、`kills_changed(total)`、`room_entered(room_index, room_kind)`、`room_cleared(room_index)`、`room_explored(room_index, room_kind)`、`minimap_updated(level)`、`perk_selected(perk_id, stacks)`、`shop_purchased(item_id, price)`、`run_started()`、`player_dashed`、`boss_spawned(boss_name, max_hp)`、`boss_hp_changed(hp, max_hp)`、`boss_defeated()`、`character_changed(class_id, class_label)`
- **Phase 8 玩法系統**：`talisman_pins_changed(count, max_count)`、`talisman_array_triggered(form_name, enemies_hit, bullets_converted)`、`graze_charge_changed(charge, max_charge)`、`graze_shield_restored()`、`hexagram_activated(hex_id, hex_name)`
- **Phase 10 系統設定**：`settings_changed()`（`SettingsManager` 任一設定變更時發出，供主選單狀態徽章／設定面板／WorldEnvironment 輝光即時同步）
- **Phase 11 煉器模式**：`game_mode_changed(mode)`、`artifact_parts_changed(parts)`、`divine_charge_changed(charge, max_charge)`、`divine_triggered(skill_id, skill_name)`

---

## 6. AI 代理執行護欄、已知雷區與實機驗證規範

### 6.0 AI 任務自動委派規則（強制，每次任務皆適用）

> 本專案採「主代理統籌、子代理執行」的多代理協作模式。使用者已明確要求：**每次收到任務，主代理必須先將任務交給子代理（subagents）執行，不得自行單獨完成整項任務。**

- **主代理（lead / root）職責**：拆解任務為可獨立驗收的子任務、定義驗收標準、建立共享任務（`team_task_create`）或派發子代理（`subagent` / `subagent_fork`）、審查與整合子代理產出、執行最終 Godot 實機驗證、同步 `PROGRESS.md`。
- **委派前必做**：先以 `list_agents` 確認可用子代理與容量（同時運行上限 8 個）；把任務拆成互不重疊的寫入範圍（write scope），避免多代理同時修改同一檔案。
- **子代理職責**：實際執行調查、程式實作、測試與驗證，回報完整結果（含檔案路徑與行號）。
- **例外（主代理可自行處理，無須委派）**：純資訊問答、單一指令查詢、需要立即回覆使用者的確認問題（如 `ask_user_question`），以及總量極小且無法拆分的一次性操作。
- **整合紀律**：所有子代理結果必須由主代理審查 diff、執行相關測試、確認 `logs_read(source="game")` 零錯誤後，才可作為最終交付。
- **依賴排序**：任務有先後依賴時使用 `blocked_by` 排序，或等前置子代理完成後再派發，不得盲目平行。

### 6.1 基本護欄
- **最小改動原則**：實作新功能或修復 Bug 時，保留既有公開函式簽章與訊號名稱，勿無故重構已驗收通過的模組。
- **`.tscn` 檔案安全**：優先以程式掛載或輸出清晰節點步驟；若直接修改 `.tscn`，必須確保所有 `ext_resource` 與節點路徑 100% 正確。
- **進度追蹤同步（強制）**：每次完成或修改功能後，必須同步更新根目錄的 `PROGRESS.md`（勾選 `[x]`、更新「當前進度指標」與「AI 交接備忘錄」）；若修改核心架構或玩法契約，亦須同步本檔與 `CLAUDE.md`。

### 6.2 已知工程雷區（已驗證，開發時必避）
1. **物理查詢沖刷期禁同步 `add_child()`**：在 `body_entered` / `area_entered` 回呼鏈（例如子彈擊殺敵人掉寶）中掛載 `Area2D`，必須使用 `root.call_deferred("add_child", node)` ＋ `node.set_deferred("global_position", pos)`，否則會觸發 `Can't change this state while flushing queries`。
2. **清房計數排除待刪節點**：敵人同物理幀被 `queue_free()` 時仍在 `"enemies"` 群組內，判斷清房必須排除 `null`、`not is_instance_valid()` 與 `is_queued_for_deletion()`（見 `DungeonGenerator._living_enemy_count()`）。
3. **碰撞位元值 vs 層號**：`collision_layer` / `collision_mask` 必須用位元值（`1, 2, 4, 8, 16, 32`），例如偵測 Layer 4 與 5 要寫 `8 | 16`（而非 `4 | 5`）。
4. **GDScript 保留字與節點契約**：
   - `class_name` 為保留字，不可作變數名（本專案角色名稱欄位一律稱 `class_label`）。
   - `TrainingDummy` 不繼承 `EnemyBase`，無 `stun()` / `is_stunned()`；測試定身請使用真實敵人。
   - 電子門鎖精靈於 `Door._apply_locked(locked)` 直接同步 `visible = locked`，勿僅靠 `Timer` 輪詢。
   - 動態生成子特效／掉落物一律掛於 `EffectsRoot.of(self)`（指向 `level_root`），確保換層時自動清場。
5. **跨局狀態重置**：任何新增在 `Player` 上的戰術狀態、卦象旗標或倍率，都必須同步補入 `Player.reset_for_run()`。
6. **PowerShell 與 Markdown 寫入**：含反引號或中文的 `.md` / `.gd` 修改一律使用檔案編輯工具，避免 PowerShell here-string 轉義破壞反引號。

### 6.3 Godot 編輯器與實機驗證流程
- 新增或更名含 `class_name` 的腳本後，先呼叫 `filesystem_manage(op="scan")` 註冊全域類別，再檢查 `logs_read(source="editor")`。
- 啟動實機測試（`project_run`）後，務必呼叫 `logs_read(source="game")` 確認**零錯誤、零警告**。
- **`editor_manage(op="game_eval")` 限制**：避免使用 `obj.get("prop")`、單行三元運算與 `for` 迴圈（容易回傳 `null` 或僅迭代一次）；一律改用直接屬性存取（如 `level.rooms`）並以短腳本分段驗證。

---

## 7. 美術管線規範（Phase 7.2–7.4 正式像素美術期）

> 本節自 Phase 7.2 起生效；Phase 1–7.1 的「全程式幾何視覺」仍為合法降級路徑（見 §7.4）。

### 7.1 資產生成器與存放目錄（不可任意更動）
本專案的像素資產統一由 **`tools/generate_sprites.py`**（Python + Pillow 確定性程式化像素生成器）產出（`pixelcore` 因不支援透明背景與橫向精靈表，不作為本專案精靈圖生成器）。

- 重跑全部 57 張圖檔與預覽圖：
  ```powershell
  $env:UV_CACHE_DIR = "$env:TEMP\uv-cache"; uv run --with pillow python tools/generate_sprites.py
  ```
- 所有精靈圖與地磚統一存放於 `res://assets/sprites/`，尺寸契約共 **57 張 PNG（56 張 RGBA ＋ 1 張 RGB 封面；含 4 套地牢大關主題地磚與 27 張法器分層部件）**：

| 目錄 | 檔案數 | 內容與鎖定尺寸契約 |
| :--- | :---: | :--- |
| `assets/sprites/characters/` | 3 | 阿玄／紫霄／丹青：`192 x 32`（6 幀 × 32，idle 0–1 / run 2–5） |
| `assets/sprites/enemies/` | 3 | 賽博殭屍、故障紙人、怨靈伺服器：`128 x 32`（4 幀 × 32） |
| `assets/sprites/bosses/` | 1 | 機械判官・崔珏：`256 x 64`（4 幀 × 64） |
| `assets/sprites/weapons/` | 6 | 六把武器持握圖：`32 x 32`（朝右，握把基準 `(7, 16)`） |
| `assets/sprites/projectiles/` | 2 | 玩家／敵方彈體：`16 x 16` |
| `assets/sprites/pickups/` | 2 | 靈珠 `32 x 16`（2 幀）、銅錢 `64 x 16`（4 幀） |
| `assets/sprites/props/` | 7 | `data_pillar` (`32x48`)、`overload_barrel` (`64x32`)、`cyber_chest` (`64x32`)、`portal` (`256x64`)、`test_dummy` (`32x32`)、`shop_pedestal` (`32x32`)、`laser_gate` (`32x32`) |
| `assets/sprites/tilesets/` | 5 | `dungeon_tileset` / `dungeon_tileset_forge` / `dungeon_tileset_nether` / `dungeon_tileset_astral`（4 套大關各 `128x64` 8 格）、`lobby_tileset` (`64x64` 4 格) |
| `assets/sprites/artifacts/` | 27 | 法器分層部件 `32×32` RGBA：3 原型 × 3 槽位 × 3 變體，命名 `{sword\|gun\|bagua}_{core\|frame\|grip}_{0..2}.png`，三層疊加組成完整武器 |
| `assets/ui/` | 1 | `title_bg.png`（**`480 x 270` 不透明 RGB**，4 倍整數放大鋪滿 `1920 x 1080`） |

### 7.1b UI 與彈幕可讀性原則
- `title_bg.png` **不做 alpha 去背**，外框由 `Vignette` 負責；左側 `x < 200` 區域必須保持低亮度暗區（平均亮度 ~14/255），確保大標題與三顆按鈕文字清晰。
- `TextureRect` 一律 `texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST`、`stretch_mode = STRETCH_SCALE`。
- 地牢地板地磚必須維持 `#0D0B14` 低對比、無高飽和霓虹且四邊無縫拼接，確保紅彈與金／青技能特效清晰可辨。

### 7.2 像素尺寸與 1080p 縮放標準
- 角色、普通敵人、武器、一般道具、地磚、法器分層部件：單幀 **`32 x 32 px`**；彈體／掉落物 **`16 x 16 px`**；Boss 與傳送門 **`64 x 64 px`**。
- 原生 `1920 x 1080`（`Zoom = 1.0`）下，`Sprite2D` / `AnimatedSprite2D` 預設套用 **`scale = Vector2(2.0, 2.0)`**（Boss 與傳送門為 **`2.5`**）。
- **嚴禁修改既有的 `CollisionShape2D` 碰撞箱尺寸／半徑**：換美術或精修精靈圖不得改變任何碰撞判定與手感。

### 7.3 像素銳利度（強制）
- 所有精靈圖節點必須設 `texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST`。
- 對應 `.import` 必須關閉 `mipmaps`（`mipmaps/generate=false`）。（註：Godot 4 已無 Godot 3 的 `filter` 匯入鍵，由節點 `TEXTURE_FILTER_NEAREST` ＋ 專案 `default_texture_filter = 0` 保證銳利。）

### 7.4 安全降級機制（Zero-Crash Fallback）
- 載入貼圖統一走 `ArtLibrary`（`scripts/art/art_library.gd`），載入前先檢查 `ResourceLoader.exists(path)`。
- 圖檔缺漏或載入失敗時回傳 `null` 並**自動保留原本程式幾何色塊**；新增精靈圖一律採「有圖才顯示、無圖則隱藏」，確保任何時候按 F5 都能正常運行、不報錯。
