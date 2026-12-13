extends Node
## Autoload：EventBus
## 全域事件匯流排（Signal Up, Call Down）。
## Phase 1：玩家三維數值、受擊／死亡、敵人受擊／死亡。
## Phase 2：武器切換、雙武結印觸發、螢幕震動請求。
## Phase 3：賽博銅錢、掉落物拾取回饋、雙武結印冷卻狀態轉換。

# --- 玩家數值 ---
signal player_health_changed(hp: int, hp_max: int)
signal player_shield_changed(shield: int, shield_max: int)
signal player_mp_changed(mp: int, mp_max: int)
signal player_damaged(amount: int)
signal player_died()

# --- 敵人 ---
signal enemy_damaged(enemy: Node2D, amount: int, current_hp: int)
signal enemy_died(enemy: Node2D, at_position: Vector2)

# --- 武器與打擊感（Phase 2）---
signal weapon_changed(slot: int, weapon_name: String, element_name: String)
signal resonance_triggered(seal_name: String)
signal screen_shake_requested(strength: float)

# --- 掉落物與經濟（Phase 3）---
## 賽博銅錢總量變動。total = 變動後總數，delta = 本次增量（供 HUD 播跳字動畫）。
signal currency_changed(total: int, delta: int)
## 拾取物被吸走時發出。kind 為 "mp_orb" / "coin"，amount 為該次增量。
signal pickup_collected(kind: String, amount: int)

# --- 雙武結印冷卻狀態（Phase 3）---
## 僅在「狀態轉換」時發出（觸發結印 → left = total；冷卻結束 → left = 0），
## 供 HUD 播霓虹亮起動畫；連續的進度條填充由 HUD 每幀讀取玩家數值。
signal resonance_cooldown_changed(left: float, total: float)

# --- 單局進程（Phase 4）---
## 進入新的一層時發出（1 起算）。HUD 顯示層數。
signal floor_changed(floor_number: int)
## 擊殺數變動。由 GameManager 統一計數。
signal kills_changed(total: int)
## 玩家進入某個房間。room_kind 為 "START"/"COMBAT"/"TREASURE"/"EXIT"。
signal room_entered(room_index: int, room_kind: String)
## 戰鬥房清空（房門解鎖、獎勵寶箱生成）。
signal room_cleared(room_index: int)
## 取得天賦。stacks 為該天賦目前層數。
signal perk_selected(perk_id: String, stacks: int)
## 新的一局開始（死亡重開或首次啟動）。
signal run_started()

# --- Phase 5：主動技能、探索與小地圖 ---
## 玩家使用「賽博縮地術」（音效／教學提示用）。
signal player_dashed
## 首次踏入某個房間（小地圖據此點亮房間與走廊）。
signal room_explored(room_index: int, room_kind: String)
## 地牢重新生成時發出，攜帶關卡節點（`DungeonGenerator`），小地圖據此重建佈局。
signal minimap_updated(level: Node)
## 商店購買成功（item_id 為 "heal" / "mp" / "mystery"）。
signal shop_purchased(item_id: String, price: int)

# --- Phase 6：關底 Boss ---
## Boss 登場（HUD 顯示大血條）。
signal boss_spawned(boss_name: String, max_hp: int)
## Boss 血量變動。
signal boss_hp_changed(hp: int, max_hp: int)
## Boss 被擊敗（清彈、開門、顯現傳送門與獎勵）。
signal boss_defeated()

# --- Phase 7.1：職業 ---
## 玩家切換職業（class_id 見 `CharacterLibrary`，class_label 為職業稱號）。
signal character_changed(class_id: String, class_label: String)

# --- Phase 8：電子符陣、擦彈回盾與賽博起卦 ---
## 電子符釘數量變動（count = 場上現有數，max_count = 上限 4）。
signal talisman_pins_changed(count: int, max_count: int)
## 電子符陣成陣引爆（form_name = 陣法名稱，enemies_hit = 命中敵人數，bullets_converted = 轉化彈幕數）。
signal talisman_array_triggered(form_name: String, enemies_hit: int, bullets_converted: int)
## 擦彈感應充能進度（0.0 ~ max_charge）。
signal graze_charge_changed(charge: float, max_charge: float)
## 擦彈充能滿額並回復護體金光。
signal graze_shield_restored()
## 啟用賽博起卦規則卡。
signal hexagram_activated(hex_id: String, hex_name: String)

# --- Phase 10：系統設定 ---
## 任一系統設定變更（音量／靜音／顯示模式／解析度／VSync／輝光／震動倍率／瞄準／傷害數字／FPS）。
## 由 `SettingsManager` 的 setter 發出；UI 與場景據此即時同步。
signal settings_changed()

# --- Phase 11：太古電子法器（賽博煉器模式）---
## 出征模式切換（"standard" / "artifact"）。
signal game_mode_changed(mode: String)
## 玩家持有的 3 件法器部件（`Array[ArtifactPartData]`）變更。
signal artifact_parts_changed(parts: Array)
## 神威技能充能進度（0.0 ~ 100.0）。
signal divine_charge_changed(charge: float, max_charge: float)
## 神威技能施放（skill_id / skill_name）。
signal divine_triggered(skill_id: String, skill_name: String)
