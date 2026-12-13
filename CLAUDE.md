# CLAUDE.md — 《賽博道士：電子符咒》(Cyber Taoist) 開發指引

> **開工必讀**：本檔為快速工程索引；完整契約以同目錄 [`AGENTS.md`](AGENTS.md) 為準，當前階段進度與詳細交接紀錄請先閱讀 [`PROGRESS.md`](PROGRESS.md)。

## 1. 專案速覽
- **引擎與語言**：Godot 4.8（`Mobile` renderer，純 GDScript，強制靜態型別）。
- **畫面基準**：原生 **`1920 x 1080`**（`canvas_items` / `keep` / `Camera2D Zoom 1.0` / `Nearest` / `Snap 2D Transforms to Pixel`）。
- **場景流轉**：`scenes/ui/TitleScreen.tscn`（`main_scene`）→ `scenes/Lobby.tscn`（道觀選職與木樁練習）→ `scenes/Main.tscn`（5×5 隨機網格地牢，每 3 層為 Boss 機械判官・崔珏）。`Main._ready()` 在 `GameManager.run_active == false` 時會自動轉回 `Lobby`。
- **目前狀態**：Phase 1–11 全部完成並通過 Godot 零錯誤驗證（三職業、6 把武器、雙武結印、Boss 戰、54 張精修像素圖、電子符陣、擦彈回盾、混合瞄準、5 種賽博起卦、主選單賽博終端狀態列與系統設定、全場景「返回標題畫面」、賽博煉器模式 **7 層三幕征途**：12 種神威實戰／分層法器精靈／太上煉器爐／第 3＆6 層守門紅裝／第 7 層終局 Boss 與金色飛升結算）。

---

## 2. 核心架構與 Autoload 順序
`project.godot` 的 `[autoload]` 順序**不可顛倒**：
1. `_mcp_game_helper`（Godot AI 外掛）
2. `EventBus`（`scripts/EventBus.gd`）— 全域訊號匯流排
3. `GameManager`（`scripts/game_manager.gd`）— 單局層數、擊殺、難度、已選職業
4. `AudioManager`（`scripts/audio_manager.gd`）— `_ready()` 預合成 16-bit/22050Hz 8-bit `AudioStreamWAV` ＋ 16 槽播放池（無外部音檔）

### 關鍵腳本地圖
| 模組 | 檔案路徑 | 核心職責 |
| :--- | :--- | :--- |
| 關卡導演 | `scripts/main.gd` | 生成地牢、換層清符釘、起卦三選一暫停流、死亡結算、`F1/F2/F3` 除錯鍵 |
| 玩家控制 | `scripts/player.gd` | 三職業切換、混合瞄準、擦彈以彈養盾、落釘引爆、雙武結印、`apply_perk()`、`reset_for_run()` |
| 電子符陣 | `scripts/effects/talisman_array.gd` | 遠距飛釘（`440 px`、元素賦能、落地清彈震擊）、1 釘超頻己彈（`+35%` 傷＋`+1` 穿透）、2 釘高壓雷索截彈、3–4 釘結界減速敵彈＋脈衝＋站陣增幅、收陣聚怪以彈養爆＋元素終結 |
| 武器與彈幕 | `scripts/weapons/{weapon_library,bullet,enemy_bullet,melee_swing,beam_shot}.gd` | 6 把武器、`EnemyBullet.reflect(dir, damage_mult)` 與 `grazed`、`MeleeSwing` 反彈/斬彈充能 |
| 地牢與起卦 | `scripts/dungeon/{dungeon_generator,perk_library,overload_barrel,data_pillar,door,shop_stand,treasure_chest}.gd` | 5×5 房間生成、8 天賦＋5 卦象（第 1 張保底出卦）、離火劫加桶擴爆、機關與商店 |
| 敵人與 Boss | `scripts/enemies/{enemy_base,cyber_zombie,glitch_doll,wraith_server}.gd`、`scripts/bosses/mechanical_judge.gd` | AI 狀態機、`stun()`、離火劫亡語餘燼、功德抵押雙倍掉錢、崔珏三階段 |
| 介面與道觀 | `scripts/ui/{cyber_ui,title_screen,title_status_bar,cyber_hud,perk_card_panel,pause_menu,game_over_panel,minimap}.gd`、`scripts/lobby/{lobby,class_stand}.gd` | 統一 `CyberUI` 元件系統、主選單＋底部互動賽博終端狀態列、HUD（武器像素圖示／擦彈／菱形符釘／卦象／煉器進度）、起卦三選一、地牢與大廳暫停選單、結算卡（含返回標題畫面）、備戰道觀 |
| 系統設定 | `scripts/settings_manager.gd`、`scripts/ui/{settings_panel,fps_overlay}.gd` | `RefCounted` 靜態設定（音量／靜音／顯示模式／解析度／VSync／輝光／震動倍率／瞄準／傷害數字／FPS）以 `user://settings.cfg` 持久化；雙分頁設定面板與共用 FPS 疊層（**不新增 Autoload，`[autoload]` 順序不變**） |
| 煉器模式（Phase 11） | `resources/artifact_part_data.gd`、`scripts/weapons/{artifact_affix_library,artifact_assembler}.gd`、`scripts/effects/divine_skills.gd`、`scripts/lobby/mode_stand.gd`、`scripts/pickups/artifact_part_pickup.gd`、`scripts/ui/{artifact_starter_panel,forge_panel}.gd`、`scripts/bosses/overclocked_judge.gd` | 太古電子法器（**7 層三幕征途**）：3 部件×品質 0..5、15 詞條＋6 紅詞條、動態編譯與 12 種神威映射、**12 招神威實戰（Q／右鍵，排除滾輪）**、大廳模式切換、開局三選一、部件對比交換、分幕房間擴充與雙寶箱房、第 3／6 層 Boss 紅裝、太上煉器爐（回收→起卦／天賦→鍛造→換層，終局前 8 次重鑄）、分層精靈（3 層疊加）、第 7 層終局單房＋超頻崔珏＋金色飛升結算 |
| 美術管線 | `scripts/art/art_library.gd`、`tools/generate_sprites.py` | 確定性生成 54 張 PNG（原 27 ＋ 27 張法器分層部件）、`ArtLibrary` 載入與 Zero-Crash 幾何降級 |

---

## 3. 必須嚴守的玩法與物理契約

### 3.1 碰撞層與位元值（程式碼請填位元值！）
- `Layer 1`（位元 **`1`**）`World`：牆、門、石柱、電池桶本體（mask `0`）
- `Layer 2`（位元 **`2`**）`Player`：玩家本體（mask `1 | 32 = 33`）
- `Layer 3`（位元 **`4`**）`Enemy`：敵人、木樁、Boss（mask `1 | 2 = 3`）
- `Layer 4`（位元 **`8`**）`PlayerBullet`：玩家子彈、反彈後敵彈（mask `1 | 4 = 5`）
- `Layer 5`（位元 **`16`**）`EnemyBullet`：敵方與 Boss 彈幕（mask `1 | 2 = 3`）
- `Layer 6`（位元 **`32`**）`Pickup`：掉落物、寶箱、商店／傳承台／傳送陣（mask `2`）
- 電池桶子 `Area2D` 偵測雙方子彈必須設 `collision_mask = 8 | 16`（不可寫成 `4 | 5`）。

### 3.2 Phase 8 核心機制契約（切勿改回舊版元氣騎士行為）
- **電子符釘「御劍飛釘 × 高壓結界 × 引雷收陣」**：`place_pin`（`F` / 滑鼠中鍵，朝目標遠距投擲、防穿牆、常規 `6 MP`、八卦超頻 `3 MP`，上限 4 枚，落地清彈震擊）＋ 1 釘超頻己彈／2 釘雷索截彈／3–4 釘結界緩速＋脈衝＋站陣射速回靈 ＋ `detonate_array`（`X`，≥3 枚聚怪收陣以彈養爆＋元素終結）。
- **以彈養盾（無自動回盾）**：取消 `4s` 脫戰自動回盾；靠 `96 px` 擦彈（`+0.35`）、摺扇反彈（`+0.30`）、桃木劍斬彈（`+0.15`）集滿 `1.0` 回 `1` 護體金光（滿盾溢出轉 `+4 MP`）。
- **混合瞄準**：滑鼠游標優先精準瞄準；鍵盤 `J` 射擊時退回 `AimArea` 最近敵人鎖定。
- **五種賽博起卦（`PerkLibrary` 唯一卡 `max_stack = 1`）**：
  - `hex_li_fire`（離火劫）：戰鬥房電池桶 `+2`、爆徑 `×1.45`、敵人死亡爆離火餘燼（`136 px` / `10` 傷清彈）。
  - `hex_taiji_reflect`（太極逆轉）：反彈彈幕傷害 `×3`（金彈 `speed=1120`）、擦彈充能 `+60%`。
  - `hex_array_overclock`（八卦超頻）：飛釘 `3 MP`、雷索／結界／收陣傷 `+45%`、陣心追加 `260 px` / `32` 傷天雷並留 `1` 枚免費起手釘。
  - `hex_karma_wager`（功德抵押）：陽壽上限鎖 `2`、全傷害 `+60%`、射速間隔 `×0.75`、銅錢 `×2`。
  - `hex_thunder_graze`（九霄感應）：擦彈範圍 `+30%`、擦彈 `40%` 機率劈 `8` 傷追蹤閃電。
- **Phase 8 新增 `EventBus` 訊號**：`talisman_pins_changed`、`talisman_array_triggered`、`graze_charge_changed`、`graze_shield_restored`、`hexagram_activated`。
- **Phase 10 系統設定**：`SettingsManager`（`RefCounted` 靜態狀態＋`user://settings.cfg`，**非 Autoload**）、`SettingsPanel`（雙分頁影音／操控）、`FpsOverlay`（共用 FPS 疊層）；新增 `EventBus.settings_changed()`。`AudioManager`／`CameraShake`／`DamageNumber`／`Player`／`Main`／`Lobby`／`PauseMenu` 皆已真實連動。
- **Phase 8 新增 `AudioManager` 音效**：`array_pin`、`array_detonate`、`graze`、`hexagram`。
- **Phase 11 煉器模式**：`GameManager.game_mode`（常規／煉器，跨局保留）＋`artifact_archetype`；新增 `EventBus.game_mode_changed`／`artifact_parts_changed`／`divine_charge_changed`／`divine_triggered`；新增音效 `forge_upgrade`／`forge_reforge`／`divine_cast`。完整契約見 `AGENTS.md` §4.9。

---

## 4. 必避工程雷區（踩坑紀錄）
1. **物理沖刷期禁同步 `add_child()`**：在 `body_entered` / `area_entered` 鏈（如掉寶）中掛載 `Area2D` 必須用 `call_deferred("add_child", node)` ＋ `set_deferred("global_position", pos)`。
2. **清房計數排除待刪節點**：同物理幀 `queue_free()` 的敵人仍在 `"enemies"` 群組，請複用 `DungeonGenerator._living_enemy_count()` 排除 `is_queued_for_deletion()`。
3. **保留字與繼承差異**：GDScript 的 `class_name` 是保留字，角色名稱欄位一律用 `class_label`；`TrainingDummy` 不繼承 `EnemyBase`，測 `stun()` 請用真實敵人。
4. **執行期容器與重置**：動態生成的子彈／特效／掉落物一律掛於 `EffectsRoot.of(self)`；`Player` 新增任何戰術旗標都必須同步清零於 `reset_for_run()`。
5. **彈出 UI 暫停相容**：天賦／起卦面板、暫停選單、死亡結算根節點必設 `PROCESS_MODE_ALWAYS`。
6. **美術與碰撞解耦**：嚴禁改動既有 `CollisionShape2D` 尺寸；載入 PNG 一律走 `ArtLibrary` 並確保缺圖時保留幾何降級；地板維持 `#0D0B14` 低對比，封面左側 `x < 200` 保持暗區。

---

## 5. 常用指令與 Godot 驗證慣例
- **重跑全部 54 張像素美術與預覽圖**：
  ```powershell
  $env:UV_CACHE_DIR = "$env:TEMP\uv-cache"; uv run --with pillow python tools/generate_sprites.py
  ```
- **檢查生成器語法**：
  ```powershell
  python -m py_compile tools/generate_sprites.py
  ```
- **Godot MCP 驗證 SOP**：
  1. 新增含 `class_name` 腳本後先執行 `filesystem_manage(op="scan")`，確認全域類別註冊與 `logs_read(source="editor")` 無錯。
  2. 以 `project_run` 啟動實機，完成流程後檢查 `logs_read(source="game")` 必須**零錯誤、零警告**。
  3. 使用 `editor_manage(op="game_eval")` 時，避免 `.get("prop")`、單行三元運算與 `for` 迴圈；改用直接屬性存取（如 `level.rooms`）與短腳本分段驗證。
  4. 修改含反引號與中文的 Markdown / 程式碼時，優先使用檔案編輯工具，避免 PowerShell here-string 轉義問題。

---

## 6. 完工檢查清單
- [ ] 全檔案採 Godot 4 靜態型別、無 Godot 3 過時語法、不破壞既有公開簽章與 `CollisionShape2D`。
- [ ] 新增狀態已接入 `Player.reset_for_run()`（若屬單局狀態）並透過 `EventBus` / `AudioManager` 解耦。
- [ ] 若修改像素圖，已確認 54 張 PNG 尺寸與 RGB/RGBA 模式符合 `AGENTS.md` §7.1 契約。
- [ ] 實機執行驗證通過，`logs_read(source="game")` 零錯誤。
- [ ] 已同步更新 `PROGRESS.md`（若變更契約或新增常規雷區，同步更新 `AGENTS.md` 與 `CLAUDE.md`）。
