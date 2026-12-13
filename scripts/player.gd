class_name Player
extends CharacterBody2D
## 玩家「阿玄」— Layer 2（Player），遮罩 Layer 1（World）＋ Layer 6（Pickup）。
## Phase 2 新增：數據驅動雙武器槽（WeaponData）、切換時間戳、六種武器攻擊分流、
## 「雙武結印」三段判定與法陣生成、開火／受擊的螢幕微震請求。
## Phase 3 新增：賽博銅錢、靈力補充（數據靈珠）、地面武器交換（equip_weapon）、
## 結印冷卻狀態轉換訊號。
## Phase 4 新增：可被天賦提升的數值上限（max_hp / max_shield / max_mp）、
## apply_perk() 八種天賦效果、reset_for_run() 死亡重開重置、破盾衝擊波。
## Phase 7.1 新增：可切換職業（CharacterData）：動態數值上限、外觀配色、初始雙武器
## 與三種專屬主動技（賽博縮地術／萬劍歸宗・電磁斬／八門遁甲・超頻法陣）。
## 外觀（斗笠、長袍、面部、雙眼、護體金光環、手持武器色塊）全部程式生成。

# --- 生存數值基礎值（AGENTS.md 第 4 節契約；實際上限見 max_hp / max_shield / max_mp）---
const MAX_HP: int = 6
const MAX_SHIELD: int = 5
const MAX_MP: int = 150

# --- 移動（原生 1080p 邏輯像素；原 480x270 設計值 ×4）---
const MOVE_SPEED: float = 360.0

# --- 主動技能（Phase 5／7.1；冷卻與名稱依職業 CharacterData）---
const DASH_COOLDOWN: float = 4.5
## 衝刺位移：1500 x 0.2 = 300 px（契約要求約 300 px）。
const DASH_SPEED: float = 1500.0
const DASH_DURATION: float = 0.2
## 無敵幀：比位移更長，讓落地瞬間仍能穿過彈幕。
const DASH_INVULN: float = 0.35
## 殘影間隔（0.2 秒內約 4 張）。
const DASH_AFTERIMAGE_INTERVAL: float = 0.05

# --- 雷法劍修：萬劍歸宗・電磁斬 ---
const SWORD_DASH_SPEED: float = 1600.0
const SWORD_DASH_DURATION: float = 0.2
const SWORD_DASH_INVULN: float = 0.4

## 符籙術士被動：雙武結印全域冷卻額外 -1.5 秒。
const TALISMAN_RESONANCE_BONUS: float = -1.5

# --- Phase 8：擦彈回盾（以彈養盾）與電子符陣 ---
const GRAZE_RADIUS: float = 96.0
const GRAZE_CHARGE_STEP: float = 0.35
const GRAZE_MP_OVERFLOW: int = 4
const GRAZE_THUNDER_CHANCE: float = 0.40
const GRAZE_THUNDER_RANGE: float = 680.0
const GRAZE_THUNDER_DAMAGE: int = 8
const PIN_THROW_RANGE: float = 440.0
const PIN_THROW_COOLDOWN: float = 0.15
const PIN_WALL_MARGIN: float = 18.0
const ARRAY_DOMAIN_FIRE_MULT: float = 0.80
const ARRAY_DOMAIN_MP_PER_SEC: float = 5.0
const ARRAY_HASTE_SPEED_MULT: float = 1.22

# --- 瞄準與攻擊 ---
const AIM_RANGE: float = 480.0
const BEAM_RANGE: float = 1280.0

# --- 雙武結印 ---
const RESONANCE_WINDOW: float = 1.2
const RESONANCE_COOLDOWN: float = 6.0
## 滾輪切槍防抖間隔（避免高回報率滾輪一次滑動連觸兩格彈回原武器）。
const WHEEL_SWITCH_COOLDOWN: float = 0.08

# --- 賽博色票 ---
const COLOR_MAIN: Color = Color("#00F0FF")
const COLOR_HAT: Color = Color("#FFE600")
const COLOR_DARK: Color = Color("#071A1F")
const COLOR_SHIELD: Color = Color("#FFD84A")

const BULLET_SCENE: PackedScene = preload("res://scenes/weapons/Bullet.tscn")

# --- Phase 11：太古電子法器（賽博煉器模式）---
const DIVINE_MAX_CHARGE: float = 100.0
const ARTIFACT_REFORGES_PER_FLOOR: int = 6

# --- 狀態 ---
var max_hp: int = MAX_HP
var max_shield: int = MAX_SHIELD
var max_mp: int = MAX_MP

var hp: int = MAX_HP
var shield: int = MAX_SHIELD
var mp: int = MAX_MP
## 賽博銅錢（Phase 3）。目前只增不減。
var currency: int = 0

## 天賦（Phase 4）：id -> 疊層數，以及各種乘算係數。
var perk_stacks: Dictionary = {}
var melee_range_scale: float = 1.0
var fire_interval_scale: float = 1.0
var move_speed_scale: float = 1.0
var resonance_cooldown_scale: float = 1.0
var mp_per_kill: int = 0
var shield_break_wave: bool = false

## Phase 8：擦彈回盾、電子符陣與賽博起卦規則倍率。
var damage_multiplier: float = 1.0
var reflect_damage_mult: float = 1.0
var graze_gain_scale: float = 1.0
var graze_range_scale: float = 1.0
var coin_drop_mult: int = 1
var array_mp_cost: int = 6
var array_overclock: bool = false
var li_fire_active: bool = false
var thunder_graze_active: bool = false
var _karma_wager_locked: bool = false

## 雙武器槽（主／副）。索引 0 為主武器，1 為副武器。
var slots: Array[WeaponData] = []
var active_slot: int = 0

# --- 職業（Phase 7.1）---
var character: CharacterData = null
var base_move_speed: float = MOVE_SPEED
var resonance_cooldown_offset: float = 0.0
var _field_interval_scale: float = 1.0
var _color_main: Color = COLOR_MAIN
var _color_hat: Color = COLOR_HAT
var _hat_poly: Polygon2D
var _torso_poly: Polygon2D
var _eye_polys: Array[Polygon2D] = []

var _library: Array[WeaponData] = []
var _graze_charge: float = 0.0
var _graze_ring: Line2D = null
var _talisman_array: TalismanArray = null
var _pin_throw_cd: float = 0.0
var _in_talisman_domain: bool = false
var _domain_mp_accum: float = 0.0
var _array_haste_left: float = 0.0
var _use_mouse_aim: bool = false
var _fire_cd_left: float = 0.0
var _resonance_cd_left: float = 0.0
var _switch_time: float = -999.0
var _last_wheel_switch_time: float = -999.0
var _facing: Vector2 = Vector2.RIGHT
var _targets: Array[Node2D] = []

# --- Phase 11：煉器模式狀態（單武拼裝、詞條被動、神威充能）---
var artifact_mode: bool = false
var artifact_archetype: String = ""
var artifact_parts: Array[ArtifactPartData] = []
var artifact_stats: Dictionary = {}
var divine_skill: Dictionary = {}
var divine_charge: float = 0.0
var forge_reforges_left: int = ARTIFACT_REFORGES_PER_FLOOR
## 編譯後的主動數值（由 `recompile_artifact()` 從 `artifact_stats` 攤平）。
var artifact_crit_chance: float = 0.0
var artifact_crit_mult: float = 1.75
var artifact_red_effects: Array[String] = []
var _artifact_shield_delta: int = 0
var _artifact_base_move_speed: float = 0.0
var _artifact_graze_bonus: float = 0.0
var _artifact_array_bonus: float = 0.0
var _artifact_divine_bonus: float = 0.0
var _chain_spark_cd: float = 0.0
var _crimson_nova_cd: float = 0.0

# --- Phase 11.3：神威 Buff、充能鎖與命中觸發 ---
var divine_sword_fury_left: float = 0.0
var divine_overclock_left: float = 0.0
var divine_liberate_left: float = 0.0
var divine_fire_trail_left: float = 0.0
var _divine_charge_lock_left: float = 0.0
var _overclock_proc_cd: float = 0.0
var _fire_trail_proc_cd: float = 0.0
## 煉器模式 3 層疊加精靈（grip z=0 / frame z=1 / core z=2）。
var _artifact_sprites: Array[Sprite2D] = []

# --- 賽博縮地術狀態 ---
var _dash_cd_left: float = 0.0
var _dash_time_left: float = 0.0
var _dash_dir: Vector2 = Vector2.RIGHT
var _dash_speed: float = DASH_SPEED
var _invuln_left: float = 0.0
var _afterimage_timer: float = 0.0

var _shield_ring: Line2D
var _weapon_visual: Polygon2D
## Phase 7.2：武器精靈（有圖時隱藏 `_weapon_visual`）。
var _weapon_sprite: Sprite2D = null
## Phase 7.2：像素精靈（有圖才有物件，缺圖維持幾何色塊）。
var _sprite: AnimatedSprite2D = null

@onready var body_root: Node2D = $Body
@onready var aim_area: Area2D = $AimArea
@onready var weapon_pivot: Node2D = $WeaponPivot
@onready var muzzle: Marker2D = $WeaponPivot/MuzzlePoint

func _ready() -> void:
	add_to_group("player")
	_build_visual()
	aim_area.body_entered.connect(_on_aim_body_entered)
	aim_area.body_exited.connect(_on_aim_body_exited)
	EventBus.enemy_died.connect(_on_enemy_died)
	EventBus.enemy_damaged.connect(_on_enemy_damaged)
	EventBus.talisman_array_triggered.connect(_on_talisman_array_triggered)
	_library = WeaponLibrary.build_all()
	slots.append(_library[0])
	slots.append(_library[1])
	# Phase 7.1：套用 GameManager 記住的職業（大廳切換、地牢沿用）。
	apply_character(CharacterLibrary.find(GameManager.selected_character_id))
	_refresh_weapon_visual()
	EventBus.weapon_changed.emit(active_slot, current_weapon().weapon_name, current_weapon().element_name())
	_broadcast_stats()

func _input(event: InputEvent) -> void:
	# Phase 11.3：煉器模式神威施放——僅接受鍵盤 Q 或滑鼠右鍵，**明確排除滑鼠滾輪**。
	# 中文輸入法（Windows 注音／拼音）或非英數鍵盤佈局下 keycode 可能為 0，
	# 只有 physical_keycode 才會是 KEY_Q，故兩者必須同時比對，否則實機按 Q 完全無效。
	if artifact_mode:
		if event is InputEventKey:
			var key_event: InputEventKey = event as InputEventKey
			if key_event.pressed and not key_event.echo and (key_event.keycode == KEY_Q or key_event.physical_keycode == KEY_Q):
				try_cast_divine_skill()
				# 煉器模式下 Q 專屬神威，消費事件避免落入下方一般處理。
				get_viewport().set_input_as_handled()
				return
		elif event is InputEventMouseButton:
			var button_event: InputEventMouseButton = event as InputEventMouseButton
			# 僅右鍵有效；MOUSE_BUTTON_WHEEL_UP / DOWN 一律忽略，嚴禁滾輪誤觸神威。
			if button_event.pressed and button_event.button_index == MOUSE_BUTTON_RIGHT:
				try_cast_divine_skill()
				get_viewport().set_input_as_handled()
				return
	if event is InputEventMouseMotion or event is InputEventMouseButton:
		_use_mouse_aim = true
	elif event is InputEventKey:
		var key_event: InputEventKey = event as InputEventKey
		if key_event.pressed and (key_event.keycode == KEY_J or key_event.physical_keycode == KEY_J):
			_use_mouse_aim = false

func _unhandled_input(event: InputEvent) -> void:
	# 常規模式支援滑鼠滾輪上／下切換雙武器（直接走事件回呼避免 _physics_process 漏幀）；
	# 煉器模式（artifact_mode）一律忽略，維持神威禁滾輪誤觸契約。
	if artifact_mode or hp <= 0 or slots.size() < 2:
		return
	if event is InputEventMouseButton:
		var button_event: InputEventMouseButton = event as InputEventMouseButton
		if button_event.pressed and (
			button_event.button_index == MOUSE_BUTTON_WHEEL_UP
			or button_event.button_index == MOUSE_BUTTON_WHEEL_DOWN
		):
			var now: float = _now()
			if now - _last_wheel_switch_time >= WHEEL_SWITCH_COOLDOWN:
				_last_wheel_switch_time = now
				_switch_weapon()
			get_viewport().set_input_as_handled()

func _physics_process(delta: float) -> void:
	_update_dash(delta)
	_update_movement()
	_update_aim()
	_update_timers(delta)
	_update_weapon_input()
	_update_talisman_array(delta)
	_update_fire()
	_update_graze(delta)
	_update_shield_ring()
	_update_sprite()

# ---------------------------------------------------------------------------
# 賽博縮地術（Space / Shift）
# ---------------------------------------------------------------------------
func _update_dash(delta: float) -> void:
	if _dash_cd_left > 0.0:
		_dash_cd_left = maxf(_dash_cd_left - delta, 0.0)
	if _invuln_left > 0.0:
		_invuln_left = maxf(_invuln_left - delta, 0.0)

	if _dash_time_left > 0.0:
		_dash_time_left = maxf(_dash_time_left - delta, 0.0)
		_afterimage_timer -= delta
		if _afterimage_timer <= 0.0:
			_afterimage_timer = DASH_AFTERIMAGE_INTERVAL
			DashAfterimage.spawn(_effects_root(), global_position)
		return

	if hp <= 0 or _dash_cd_left > 0.0:
		return
	if Input.is_action_just_pressed("dash"):
		_start_dash()

## 依職業分派主動技能（Space / Shift）。
func _start_dash() -> void:
	_dash_cd_left = skill_cooldown_total()
	var class_id: String = character.class_id if character != null else CharacterLibrary.WANDERER
	EventBus.player_dashed.emit()
	match class_id:
		CharacterLibrary.SWORD_SAINT:
			_skill_sword_dash()
		CharacterLibrary.TALISMAN_MASTER:
			_skill_bagua_field()
		_:
			_skill_teleport()

## 1. 外勤道士・賽博縮地術：瞬移 300px ＋ 0.35s 無敵 ＋ 殘影 ＋ 起點爆破符咒。
func _skill_teleport() -> void:
	var input_dir: Vector2 = Input.get_vector("move_left", "move_right", "move_up", "move_down")
	_dash_dir = input_dir.normalized() if input_dir.length() > 0.1 else _facing
	_facing = _dash_dir

	_dash_time_left = DASH_DURATION
	_dash_speed = DASH_SPEED
	_invuln_left = DASH_INVULN
	_afterimage_timer = DASH_AFTERIMAGE_INTERVAL

	var root: Node = _effects_root()
	DashAfterimage.spawn(root, global_position)
	# 起點留下延時 0.6 秒引爆的爆破符咒。
	DashTalisman.spawn(root, global_position)
	EventBus.screen_shake_requested.emit(8.0)
	AudioManager.play_sfx("dash", 1.0, -4.0)

## 2. 雷法劍修・萬劍歸宗・電磁斬：突進 320px ＋ 0.4s 無敵 ＋ 240px 環形劍氣（清彈、18 傷、定身）。
func _skill_sword_dash() -> void:
	var input_dir: Vector2 = Input.get_vector("move_left", "move_right", "move_up", "move_down")
	_dash_dir = input_dir.normalized() if input_dir.length() > 0.1 else _facing
	_facing = _dash_dir

	_dash_time_left = SWORD_DASH_DURATION
	_dash_speed = SWORD_DASH_SPEED
	_invuln_left = SWORD_DASH_INVULN
	_afterimage_timer = DASH_AFTERIMAGE_INTERVAL

	var root: Node = _effects_root()
	DashAfterimage.spawn(root, global_position)
	SwordWave.spawn(root, global_position)
	EventBus.screen_shake_requested.emit(14.0)
	AudioManager.play_sfx("slash", 0.75, 0.0)

## 3. 符籙術士・八門遁甲・超頻法陣：腳下展開 260px 八卦陣 3.5 秒（清彈、回靈、射速 +35%）。
func _skill_bagua_field() -> void:
	var root: Node = _effects_root()
	BaguaField.spawn(root, global_position, self)
	_invuln_left = maxf(_invuln_left, 0.25)
	EventBus.screen_shake_requested.emit(10.0)

## 剩餘冷卻（秒），給 HUD 顯示。
func dash_cooldown_left() -> float:
	return _dash_cd_left

func dash_cooldown_total() -> float:
	return skill_cooldown_total()

## 職業主動技冷卻（秒）。
func skill_cooldown_total() -> float:
	if character != null:
		return character.skill_cooldown
	return DASH_COOLDOWN

## 職業主動技名稱（HUD／大廳顯示用）。
func skill_display_name() -> String:
	if character != null:
		return character.skill_name
	return "賽博縮地術"

func class_label() -> String:
	if character != null:
		return character.class_label
	return "外勤道士・阿玄"

## 由 `BaguaField` 通知：站在法陣內時射速 +35%。
func set_field_buff(active: bool) -> void:
	_field_interval_scale = 1.0 / BaguaField.FIRE_RATE_MULTIPLIER if active else 1.0

func is_invulnerable() -> bool:
	return _invuln_left > 0.0

# ---------------------------------------------------------------------------
# 移動
# ---------------------------------------------------------------------------
func _update_movement() -> void:
	# 衝刺中：以固定方向高速位移，不受輸入影響。
	if _dash_time_left > 0.0:
		velocity = _dash_dir * _dash_speed
		move_and_slide()
		return

	var input_dir: Vector2 = Input.get_vector("move_left", "move_right", "move_up", "move_down")
	var speed_mult: float = move_speed_scale
	if _array_haste_left > 0.0:
		speed_mult *= ARRAY_HASTE_SPEED_MULT
	velocity = input_dir * base_move_speed * speed_mult
	move_and_slide()
	if input_dir.length() > 0.01:
		_facing = input_dir.normalized()

# ---------------------------------------------------------------------------
# 混合瞄準（滑鼠優先；鍵盤 J 射擊時退回近敵鎖定）
# Phase 10：可於系統設定切換「混合 / 強制鎖敵 / 僅滑鼠」三種模式。
# ---------------------------------------------------------------------------
func _update_aim() -> void:
	var aim_dir: Vector2 = _facing
	var aim_mode: String = SettingsManager.get_aim_mode()
	if aim_mode == SettingsManager.AIM_MODE_AUTO:
		# 強制鎖敵：一律瞄準最近敵人；無目標時沿用移動朝向。
		var auto_target: Node2D = _pick_nearest_target()
		if auto_target != null:
			aim_dir = (auto_target.global_position - global_position).normalized()
	elif aim_mode == SettingsManager.AIM_MODE_MOUSE:
		# 僅滑鼠瞄準：無視鍵盤鎖敵，永遠朝游標方向。
		var mouse_only: Vector2 = get_global_mouse_position() - global_position
		if mouse_only.length() > 4.0:
			aim_dir = mouse_only.normalized()
	else:
		# 混合瞄準（預設）：滑鼠移動過就精準跟隨游標，按 J 射擊時退回近敵鎖定。
		if _use_mouse_aim:
			var mouse_offset: Vector2 = get_global_mouse_position() - global_position
			if mouse_offset.length() > 4.0:
				aim_dir = mouse_offset.normalized()
		else:
			var target: Node2D = _pick_nearest_target()
			if target != null:
				aim_dir = (target.global_position - global_position).normalized()
	weapon_pivot.rotation = aim_dir.angle()
	# Phase 7.2：瞄準左半邊（|角度| > 90°）時上下翻轉，避免武器倒置。
	if _weapon_sprite != null:
		_weapon_sprite.flip_v = absf(weapon_pivot.rotation) > PI * 0.5
	# Phase 11.4：分層法器精靈同步翻轉。
	for sprite: Sprite2D in _artifact_sprites:
		if sprite != null and is_instance_valid(sprite):
			sprite.flip_v = absf(weapon_pivot.rotation) > PI * 0.5

func _pick_nearest_target() -> Node2D:
	var best: Node2D = null
	var best_dist: float = AIM_RANGE
	for i: int in range(_targets.size() - 1, -1, -1):
		var candidate: Node2D = _targets[i]
		if not is_instance_valid(candidate):
			_targets.remove_at(i)
			continue
		var dist: float = global_position.distance_to(candidate.global_position)
		if dist <= best_dist:
			best_dist = dist
			best = candidate
	return best

func _on_aim_body_entered(body: Node2D) -> void:
	if body.is_in_group("enemies") and not _targets.has(body):
		_targets.append(body)

func _on_aim_body_exited(body: Node2D) -> void:
	_targets.erase(body)

# ---------------------------------------------------------------------------
# 計時器
# ---------------------------------------------------------------------------
func _update_timers(delta: float) -> void:
	if _chain_spark_cd > 0.0:
		_chain_spark_cd = maxf(_chain_spark_cd - delta, 0.0)
	if _crimson_nova_cd > 0.0:
		_crimson_nova_cd = maxf(_crimson_nova_cd - delta, 0.0)
	# Phase 11.3：神威 Buff 與充能／觸發冷卻。
	divine_sword_fury_left = maxf(divine_sword_fury_left - delta, 0.0)
	divine_overclock_left = maxf(divine_overclock_left - delta, 0.0)
	divine_liberate_left = maxf(divine_liberate_left - delta, 0.0)
	divine_fire_trail_left = maxf(divine_fire_trail_left - delta, 0.0)
	_divine_charge_lock_left = maxf(_divine_charge_lock_left - delta, 0.0)
	_overclock_proc_cd = maxf(_overclock_proc_cd - delta, 0.0)
	_fire_trail_proc_cd = maxf(_fire_trail_proc_cd - delta, 0.0)
	if _fire_cd_left > 0.0:
		_fire_cd_left -= delta
	if _resonance_cd_left > 0.0:
		_resonance_cd_left = maxf(_resonance_cd_left - delta, 0.0)
		if _resonance_cd_left <= 0.0:
			EventBus.resonance_cooldown_changed.emit(0.0, resonance_cooldown_total())

func _now() -> float:
	return float(Time.get_ticks_msec()) / 1000.0

# ---------------------------------------------------------------------------
# 雙武器切換（Q／滑鼠右鍵）與測試快捷鍵（1–6 直接換裝當前槽）
# ---------------------------------------------------------------------------
func _update_weapon_input() -> void:
	# Phase 11：煉器模式單武拼裝，Q／數字鍵不切換武器（Q 留給神威技）。
	if artifact_mode:
		return
	if Input.is_action_just_pressed("switch_weapon"):
		_switch_weapon()

	for i: int in range(6):
		if Input.is_action_just_pressed("weapon_slot_%d" % (i + 1)):
			if slots[active_slot] != _library[i]:
				slots[active_slot] = _library[i]
				_switch_time = _now()
				_refresh_weapon_visual()
				EventBus.weapon_changed.emit(active_slot, current_weapon().weapon_name, current_weapon().element_name())

func _switch_weapon() -> void:
	if artifact_mode:
		return
	active_slot = 1 - active_slot
	_switch_time = _now()
	_fire_cd_left = 0.0
	_refresh_weapon_visual()
	EventBus.weapon_changed.emit(active_slot, current_weapon().weapon_name, current_weapon().element_name())

func current_weapon() -> WeaponData:
	return slots[active_slot]

func resonance_cooldown_left() -> float:
	return _resonance_cd_left

func resonance_cooldown_total() -> float:
	return maxf(2.0, RESONANCE_COOLDOWN * resonance_cooldown_scale + resonance_cooldown_offset)

# ---------------------------------------------------------------------------
# Phase 3 對外 API：靈力補充、銅錢、地面武器交換
# ---------------------------------------------------------------------------
## 數據靈珠（回復靈力）。上限夾在 max_mp（可被天賦提升）。
func add_mp(amount: int) -> void:
	if amount <= 0:
		return
	mp = mini(mp + amount, max_mp)
	EventBus.player_mp_changed.emit(mp, max_mp)

## 賽博銅錢（Phase 3 只累積；Phase 5 起商店會消耗）。
func add_currency(amount: int) -> void:
	if amount <= 0:
		return
	currency += amount
	EventBus.currency_changed.emit(currency, amount)

## 花費銅錢（Phase 5 商店）。餘額不足時不扣款並回傳 false。
func spend_currency(amount: int) -> bool:
	if amount <= 0 or currency < amount:
		return false
	currency -= amount
	EventBus.currency_changed.emit(currency, -amount)
	return true

## 回復陽壽（商店「陽壽修復丹」），不超過上限。
func heal(amount: int) -> void:
	if amount <= 0:
		return
	hp = mini(hp + amount, max_hp)
	_broadcast_stats()

## 靈力全滿（商店「超頻靈力電池」）。
func refill_mp() -> void:
	mp = max_mp
	EventBus.player_mp_changed.emit(mp, max_mp)

## 地面武器交換：把 slot_index 槽換成 weapon，並回傳被換下來的舊武器（供掉落物系統在原地生成新拾取物）。
## 換裝同時刷新切換時間戳，讓玩家在換槍後仍可觸發「雙武結印」。
func equip_weapon(slot_index: int, weapon: WeaponData) -> WeaponData:
	if artifact_mode:
		return null
	if weapon == null or slot_index < 0 or slot_index > 1:
		return null
	var previous: WeaponData = slots[slot_index]
	if previous == weapon:
		return null
	slots[slot_index] = weapon
	_switch_time = _now()
	_fire_cd_left = 0.0
	_refresh_weapon_visual()
	EventBus.weapon_changed.emit(slot_index, weapon.weapon_name, weapon.element_name())
	return previous

# ---------------------------------------------------------------------------
# 開火
# ---------------------------------------------------------------------------
func _update_fire() -> void:
	if not Input.is_action_pressed("shoot"):
		return
	if _fire_cd_left > 0.0:
		return
	var weapon: WeaponData = current_weapon()
	# Phase 11.3：算力解放期間耗靈歸零。
	var cost: int = weapon.mp_cost
	if artifact_mode and divine_liberate_left > 0.0:
		cost = 0
	if mp < cost:
		return

	var interval: float = weapon.fire_interval * fire_interval_scale * _field_interval_scale
	if _in_talisman_domain:
		interval *= ARRAY_DOMAIN_FIRE_MULT
	# Phase 11.3：劍舞（攻速 ×0.72）與超頻鎖定（射速翻倍）神威 Buff。
	if artifact_mode:
		if divine_sword_fury_left > 0.0:
			interval *= 0.72
		if divine_overclock_left > 0.0:
			interval *= 0.5
	_fire_cd_left = maxf(interval, 0.02)
	_try_resonance(weapon)
	mp = maxi(mp - cost, 0)
	EventBus.player_mp_changed.emit(mp, max_mp)
	_attack(weapon)
	_play_weapon_sfx(weapon)
	EventBus.screen_shake_requested.emit(5.6)

func _attack(weapon: WeaponData) -> void:
	if weapon.is_beam:
		_fire_beam(weapon)
	elif weapon.is_melee:
		_swing_melee(weapon)
	else:
		_fire_projectiles(weapon)

## 依武器類型播放對應的 8-bit 合成音效（Phase 6.2）。
func _play_weapon_sfx(weapon: WeaponData) -> void:
	if weapon.is_beam:
		AudioManager.play_sfx("laser", 1.0, -4.0)
	elif weapon.is_melee:
		AudioManager.play_sfx("slash", randf_range(0.95, 1.08), -5.0)
	elif weapon.bullets_per_shot > 3:
		AudioManager.play_sfx("shotgun", 1.0, -5.0)
	elif weapon.fire_interval < 0.1:
		AudioManager.play_sfx("flame", 1.0, -11.0)
	else:
		AudioManager.play_sfx("shot", randf_range(0.96, 1.06), -7.0)

func _scaled_damage(base_damage: int) -> int:
	var mult: float = damage_multiplier
	# Phase 11.3：算力解放（神威 Buff）傷害翻倍。
	if artifact_mode and divine_liberate_left > 0.0:
		mult *= 2.0
	return maxi(int(round(float(base_damage) * mult)), 1)

# ---------------------------------------------------------------------------
# Phase 11：法器編譯、暴擊與詞條被動
# ---------------------------------------------------------------------------
## 煉器模式暴擊判定（每次攻擊擲一次）。
func _roll_artifact_crit() -> bool:
	if not artifact_mode:
		return false
	return randf() < artifact_crit_chance

## 一次攻擊的最終傷害：一般傷害 → 暴擊倍率（並觸發紅詞條效果）。
func _artifact_attack_damage(base_damage: int) -> int:
	var dmg: int = _scaled_damage(base_damage)
	if _roll_artifact_crit():
		dmg = maxi(int(round(float(dmg) * artifact_crit_mult)), 1)
		_on_artifact_crit()
	return dmg

## 暴擊觸發：噬彈金光／赤焰爆裂／神威充能。
func _on_artifact_crit() -> void:
	if not artifact_mode:
		return
	add_divine_charge(2.0)
	if artifact_red_effects.has(ArtifactAffixLibrary.R_VAMPIRIC_SHIELD):
		add_graze_charge(0.35)
	if artifact_red_effects.has(ArtifactAffixLibrary.R_CRIMSON_NOVA) and _crimson_nova_cd <= 0.0:
		_crimson_nova_cd = 0.25
		_spawn_crimson_nova()

## 赤焰爆裂：對周圍敵人造成範圍爆焰傷害。
func _spawn_crimson_nova() -> void:
	var radius: float = 176.0
	var dmg: int = _scaled_damage(8)
	for node: Node in get_tree().get_nodes_in_group("enemies"):
		var enemy: Node2D = node as Node2D
		if enemy == null or not is_instance_valid(enemy) or enemy.is_queued_for_deletion():
			continue
		var to_enemy: Vector2 = enemy.global_position - global_position
		if to_enemy.length() > radius:
			continue
		if enemy.has_method("take_damage"):
			enemy.call("take_damage", dmg, to_enemy.normalized() if to_enemy.length() > 0.01 else Vector2.RIGHT, 180.0)
	var root: Node = _effects_root()
	if root != null:
		var ring: Line2D = Line2D.new()
		ring.points = _make_ring(radius * 0.35, 28)
		ring.width = 8.0
		ring.default_color = Color("#FF5A1F")
		ring.z_index = 130
		root.add_child(ring)
		ring.global_position = global_position
		var tween: Tween = ring.create_tween()
		tween.set_parallel(true)
		tween.tween_property(ring, "scale", Vector2.ONE * 2.6, 0.22)
		tween.tween_property(ring, "modulate:a", 0.0, 0.22)
		tween.set_parallel(false)
		tween.tween_callback(ring.queue_free)
	AudioManager.play_sfx("explosion", 1.35, -8.0)

## 敵人受傷：神威充能、超頻穿甲衝擊波、業火留帶，以及九霄電弧紅詞條。
func _on_enemy_damaged(enemy: Node2D, amount: int, _current_hp: int) -> void:
	if not artifact_mode or hp <= 0 or amount <= 0:
		return
	_gain_divine_charge_from_damage(amount)
	_apply_artifact_hit_procs(enemy)
	if not artifact_red_effects.has(ArtifactAffixLibrary.R_CHAIN_SPARK):
		return
	if _chain_spark_cd > 0.0:
		return
	if randf() > 0.35:
		return
	_chain_spark_cd = 0.18
	_trigger_chain_spark(enemy)

## 一般傷害依 amount × 1.1 充能；神威施放保護窗與 Buff 期間降低倍率，避免神威自身永動。
func _gain_divine_charge_from_damage(amount: int) -> void:
	if _divine_charge_lock_left > 0.0:
		return
	var factor: float = 0.2 if _any_divine_buff_active() else 1.0
	add_divine_charge(float(amount) * 1.1 * factor)

func _any_divine_buff_active() -> bool:
	return divine_sword_fury_left > 0.0 or divine_overclock_left > 0.0 \
		or divine_liberate_left > 0.0 or divine_fire_trail_left > 0.0

## 命中觸發：超頻鎖定的 110px / 14 傷穿甲衝擊波；業火蔓延的 3.5s 燃燒火圈。
func _apply_artifact_hit_procs(enemy: Node2D) -> void:
	if enemy == null or not is_instance_valid(enemy):
		return
	if divine_overclock_left > 0.0 and _overclock_proc_cd <= 0.0:
		_overclock_proc_cd = 0.12
		var blast_center: Vector2 = enemy.global_position
		DivineSkills._damage_enemies_in_radius(blast_center, 110.0, 14, 120.0, 0.0)
		DivineSkills._ring_visual(_effects_root(), blast_center, 110.0, Color("#FFE600"), 6.0, 0.2)
	if divine_fire_trail_left > 0.0 and _fire_trail_proc_cd <= 0.0:
		_fire_trail_proc_cd = 0.4
		DivineSkills._spawn_burn_zone(_effects_root(), enemy.global_position,
			3.5, 0.35, 8, 130.0, Color("#FF5A1F"))

## 對命中目標（或最近的另一名敵人）劈出追蹤電弧。
func _trigger_chain_spark(hit_enemy: Node2D) -> void:
	if hit_enemy == null or not is_instance_valid(hit_enemy):
		return
	var target: Node2D = hit_enemy
	var nearest_other: Node2D = null
	var best_dist: float = 620.0
	for node: Node in get_tree().get_nodes_in_group("enemies"):
		var other: Node2D = node as Node2D
		if other == null or not is_instance_valid(other) or other == hit_enemy:
			continue
		if other.is_queued_for_deletion():
			continue
		var d: float = hit_enemy.global_position.distance_to(other.global_position)
		if d <= best_dist:
			best_dist = d
			nearest_other = other
	if nearest_other != null:
		target = nearest_other
	if target.has_method("take_damage"):
		target.call("take_damage", _scaled_damage(6),
			(target.global_position - global_position).normalized(), 90.0)
	var root: Node = _effects_root()
	if root == null:
		return
	var bolt: Line2D = Line2D.new()
	var from_pt: Vector2 = global_position
	var to_pt: Vector2 = target.global_position
	var perp: Vector2 = (to_pt - from_pt).normalized().orthogonal()
	bolt.points = PackedVector2Array([
		from_pt,
		from_pt.lerp(to_pt, 0.35) + perp * randf_range(-22.0, 22.0),
		from_pt.lerp(to_pt, 0.68) + perp * randf_range(-22.0, 22.0),
		to_pt,
	])
	bolt.width = 5.0
	bolt.default_color = Color("#C77DFF")
	bolt.z_index = 140
	root.add_child(bolt)
	var tween: Tween = bolt.create_tween()
	tween.tween_property(bolt, "modulate:a", 0.0, 0.16)
	tween.tween_callback(bolt.queue_free)

# ---------------------------------------------------------------------------
# Phase 11：煉器模式對外 API
# ---------------------------------------------------------------------------
## 建立煉器模式的一局：生成開局三件白裝（火＋雷＋風）並編譯法器。
func setup_artifact_run(archetype: String) -> void:
	artifact_mode = true
	artifact_archetype = archetype
	artifact_parts = ArtifactAffixLibrary.generate_starter_parts(archetype)
	divine_charge = 0.0
	forge_reforges_left = ARTIFACT_REFORGES_PER_FLOOR
	_artifact_shield_delta = 0
	_artifact_base_move_speed = 0.0
	_chain_spark_cd = 0.0
	_crimson_nova_cd = 0.0
	recompile_artifact()
	_broadcast_stats()
	EventBus.divine_charge_changed.emit(divine_charge, DIVINE_MAX_CHARGE)

## 取回指定槽位（0..2）目前的部件；越界回傳 null。
func get_artifact_part(slot_index: int) -> ArtifactPartData:
	if slot_index < 0 or slot_index >= artifact_parts.size():
		return null
	return artifact_parts[slot_index]

## 以新部件替換同槽位部件，重新編譯並回傳被換下的舊部件（供掉落物生成）。
func equip_artifact_part(new_part: ArtifactPartData) -> ArtifactPartData:
	if not artifact_mode or new_part == null:
		return null
	var slot_index: int = clampi(new_part.slot, 0, 2)
	while artifact_parts.size() < 3:
		artifact_parts.append(null)
	var previous: ArtifactPartData = artifact_parts[slot_index]
	artifact_parts[slot_index] = new_part
	recompile_artifact()
	return previous

## 依目前 3 件部件重新編譯武器與被動數值，並套用到唯一武器槽。
## 移速／護體上限採「差值套用」，反覆編譯不會重複疊加。
func recompile_artifact() -> void:
	if not artifact_mode or artifact_parts.size() < 3:
		return
	var compiled: Dictionary = ArtifactAssembler.compile(artifact_archetype, artifact_parts)
	var weapon: WeaponData = compiled.get("weapon") as WeaponData
	if weapon == null:
		return
	artifact_stats = compiled.get("stats", {}) as Dictionary
	divine_skill = compiled.get("divine", {}) as Dictionary
	artifact_crit_chance = float(artifact_stats.get("crit_chance", 0.05))
	artifact_crit_mult = float(artifact_stats.get("crit_mult", 1.75))
	_artifact_graze_bonus = float(artifact_stats.get("graze_charge_bonus", 0.0))
	_artifact_array_bonus = float(artifact_stats.get("array_damage_bonus", 0.0))
	_artifact_divine_bonus = float(artifact_stats.get("divine_charge_bonus", 0.0))
	artifact_red_effects.clear()
	var reds: Array = artifact_stats.get("red_effects", []) as Array
	for red: Variant in reds:
		artifact_red_effects.append(String(red))

	# 唯一武器槽（單武拼裝）。
	slots.clear()
	slots.append(weapon)
	active_slot = 0
	_switch_time = -999.0
	_fire_cd_left = 0.0

	# 護體上限：套用差值（不重複疊加），並保持目前護體不超過新上限。
	var new_shield_bonus: int = int(artifact_stats.get("max_shield_bonus", 0))
	max_shield = maxi(max_shield - _artifact_shield_delta + new_shield_bonus, 1)
	_artifact_shield_delta = new_shield_bonus
	shield = mini(shield, max_shield)

	# 移速：以職業基礎重算（避免每次編譯累乘）。
	if _artifact_base_move_speed <= 0.0:
		_artifact_base_move_speed = character.move_speed if character != null else MOVE_SPEED
	var move_bonus: float = float(artifact_stats.get("move_speed_bonus", 0.0))
	base_move_speed = _artifact_base_move_speed * (1.0 + move_bonus)

	_refresh_weapon_visual()
	_broadcast_stats()
	EventBus.weapon_changed.emit(active_slot, weapon.weapon_name, weapon.element_name())
	# 所有入口（開局／換裝／煉器爐進階品質／升級詞條／重鑄）統一由此發出一次部件變更，
	# 確保左下角法器 HUD 立即刷新，避免各入口重複或漏發訊號。
	EventBus.artifact_parts_changed.emit(artifact_parts)

## 增加神威充能（含神威充能效率詞條加成），夾限 0..100。
func add_divine_charge(amount: float) -> void:
	if amount <= 0.0:
		return
	var gain: float = amount * (1.0 + _artifact_divine_bonus)
	divine_charge = clampf(divine_charge + gain, 0.0, DIVINE_MAX_CHARGE)
	# 與 HUD 的 99.5% 就緒判定完全對齊：進入 0.5 點容差內即貼齊 100.0，
	# 避免傷害充能（×1.1）卡在 99.5~99.99 造成「顯示 100% 卻永遠無法施放」的假滿條死鎖。
	if divine_charge >= DIVINE_MAX_CHARGE - 0.5:
		divine_charge = DIVINE_MAX_CHARGE
	EventBus.divine_charge_changed.emit(divine_charge, DIVINE_MAX_CHARGE)

## 施放神威（Q／滑鼠右鍵）：需煉器模式且充能滿 100。
## 天尊迴響紅詞條會返還 20 點充能；施放後 0.8 秒內不從傷害回收充能，避免自身永動。
func try_cast_divine_skill() -> bool:
	if not artifact_mode or hp <= 0:
		return false
	# 與 CyberHud._refresh_divine_only() 的 99.5 就緒門檻一致（見 add_divine_charge 貼齊邏輯）。
	if divine_charge < DIVINE_MAX_CHARGE - 0.5:
		return false
	var skill_id: String = String(divine_skill.get("id", ""))
	if skill_id == "":
		return false
	var skill_name: String = String(divine_skill.get("name", ""))
	divine_charge = 0.0
	if artifact_red_effects.has(ArtifactAffixLibrary.R_DIVINE_ECHO):
		divine_charge = 20.0
	EventBus.divine_charge_changed.emit(divine_charge, DIVINE_MAX_CHARGE)
	_divine_charge_lock_left = 0.8
	AudioManager.play_sfx("divine_cast", 1.0, -2.0)
	EventBus.screen_shake_requested.emit(16.0)
	var cast_ok: bool = DivineSkills.cast(self, skill_id)
	if cast_ok:
		EventBus.divine_triggered.emit(skill_id, skill_name)
	return cast_ok

## 神威短時增益：sword_fury / overclock / liberate / fire_trail。
func apply_divine_buff(buff_id: String, duration: float) -> void:
	if not artifact_mode or duration <= 0.0:
		return
	match buff_id:
		"sword_fury":
			divine_sword_fury_left = maxf(divine_sword_fury_left, duration)
		"overclock":
			divine_overclock_left = maxf(divine_overclock_left, duration)
		"liberate":
			divine_liberate_left = maxf(divine_liberate_left, duration)
		"fire_trail":
			divine_fire_trail_left = maxf(divine_fire_trail_left, duration)

## 電子符陣引爆回饋神威充能（15 + 3 × 命中敵人數）。
func _on_talisman_array_triggered(_form_name: String, enemies_hit: int, _bullets: int) -> void:
	if not artifact_mode or hp <= 0:
		return
	add_divine_charge(15.0 + 3.0 * float(maxi(enemies_hit, 0)))

func _fire_projectiles(weapon: WeaponData) -> void:
	var container: Node = _effects_root()
	var base_angle: float = weapon_pivot.global_rotation
	var count: int = maxi(weapon.bullets_per_shot, 1)
	var spread: float = deg_to_rad(weapon.spread_degrees)
	var dmg: int = _artifact_attack_damage(weapon.damage)

	for i: int in range(count):
		var offset: float = 0.0
		if count > 1:
			offset = -spread * 0.5 + spread * float(i) / float(count - 1)
		var bullet: Node2D = BULLET_SCENE.instantiate() as Node2D
		bullet.call("configure", base_angle + offset, weapon.bullet_speed, dmg,
			weapon.bullet_lifetime, weapon.projectile_color, weapon.knockback_force)
		container.add_child(bullet)
		bullet.global_position = muzzle.global_position

func _swing_melee(weapon: WeaponData) -> void:
	var container: Node = _effects_root()
	var swing: MeleeSwing = MeleeSwing.new()
	swing.range_px = weapon.melee_range * melee_range_scale
	swing.arc_degrees = weapon.melee_arc_degrees
	swing.damage = _artifact_attack_damage(weapon.damage)
	swing.tint = weapon.projectile_color
	swing.destroy_bullets = weapon.destroys_enemy_bullets
	swing.reflect_bullets = weapon.can_reflect_bullets
	swing.knockback_force = weapon.knockback_force
	swing.reflect_damage_mult = reflect_damage_mult
	swing.owner_player = self
	container.add_child(swing)
	swing.global_position = global_position
	swing.global_rotation = weapon_pivot.global_rotation
	swing.begin()

func _fire_beam(weapon: WeaponData) -> void:
	var container: Node = _effects_root()
	var beam: BeamShot = BeamShot.new()
	beam.beam_color = weapon.projectile_color
	container.add_child(beam)
	var origin: Vector2 = muzzle.global_position
	var direction: Vector2 = Vector2.RIGHT.rotated(weapon_pivot.global_rotation)
	beam.fire(origin, direction, BEAM_RANGE, _artifact_attack_damage(weapon.damage), weapon.knockback_force)

func _effects_root() -> Node:
	return EffectsRoot.of(self)

# ---------------------------------------------------------------------------
# 雙武結印
# ---------------------------------------------------------------------------
func _try_resonance(_weapon: WeaponData) -> void:
	# Phase 11：煉器模式單武拼裝，不觸發雙武結印。
	if artifact_mode:
		return
	if _resonance_cd_left > 0.0:
		return
	if _now() - _switch_time > RESONANCE_WINDOW:
		return

	var first: WeaponData = slots[0]
	var second: WeaponData = slots[1]
	if first.element == WeaponData.Element.NONE or second.element == WeaponData.Element.NONE:
		return
	if first.element == second.element:
		return

	var kind: ResonanceSeal.Kind = _resonance_kind(first.element, second.element)
	var total: float = resonance_cooldown_total()
	_resonance_cd_left = total
	_switch_time = -999.0
	EventBus.resonance_cooldown_changed.emit(total, total)

	ResonanceSeal.spawn(_effects_root(), kind, self, _pick_nearest_target())
	EventBus.resonance_triggered.emit(_seal_name(kind))
	EventBus.screen_shake_requested.emit(20.0)
	AudioManager.play_sfx("resonance", 1.0, -2.0)

func _resonance_kind(first: WeaponData.Element, second: WeaponData.Element) -> ResonanceSeal.Kind:
	var mask: int = (1 << int(first)) | (1 << int(second))
	if mask == ((1 << int(WeaponData.Element.FIRE)) | (1 << int(WeaponData.Element.THUNDER))):
		return ResonanceSeal.Kind.FIRE_THUNDER
	if mask == ((1 << int(WeaponData.Element.THUNDER)) | (1 << int(WeaponData.Element.WIND))):
		return ResonanceSeal.Kind.THUNDER_WIND
	return ResonanceSeal.Kind.FIRE_WIND

func _seal_name(kind: ResonanceSeal.Kind) -> String:
	match kind:
		ResonanceSeal.Kind.FIRE_THUNDER:
			return "天雷地火陣"
		ResonanceSeal.Kind.THUNDER_WIND:
			return "九霄連鎖閃電"
		_:
			return "三昧焚風護環"

# ---------------------------------------------------------------------------
# Phase 8：電子符釘連線成陣（F / 滑鼠中鍵 遠距飛釘，X 引雷收陣）
# ---------------------------------------------------------------------------
func _update_talisman_array(delta: float) -> void:
	_pin_throw_cd = maxf(_pin_throw_cd - delta, 0.0)
	_array_haste_left = maxf(_array_haste_left - delta, 0.0)
	if hp <= 0:
		_in_talisman_domain = false
		_domain_mp_accum = 0.0
		return

	# Phase 11：法器詞條「電子符陣傷害」以獨立倍率併入陣法傷害。
	var array_dmg_mult: float = damage_multiplier * (1.0 + _artifact_array_bonus)
	if _talisman_array != null and is_instance_valid(_talisman_array):
		_talisman_array.set_combat_context(self, array_dmg_mult, array_overclock, reflect_damage_mult)
		_in_talisman_domain = _talisman_array.is_point_in_domain(global_position)
		if _in_talisman_domain and mp < max_mp:
			_domain_mp_accum += ARRAY_DOMAIN_MP_PER_SEC * delta
			if _domain_mp_accum >= 1.0:
				var gain: int = int(floor(_domain_mp_accum))
				_domain_mp_accum -= float(gain)
				add_mp(gain)
		else:
			_domain_mp_accum = 0.0
	else:
		_in_talisman_domain = false
		_domain_mp_accum = 0.0

	if Input.is_action_just_pressed("place_pin"):
		if _pin_throw_cd <= 0.0 and mp >= array_mp_cost:
			var target_pos: Vector2 = _compute_pin_throw_target()
			var weapon: WeaponData = current_weapon() if active_slot >= 0 and active_slot < slots.size() else null
			var pin_element: int = int(weapon.element) if weapon != null else int(WeaponData.Element.NONE)
			mp = maxi(mp - array_mp_cost, 0)
			EventBus.player_mp_changed.emit(mp, max_mp)
			_pin_throw_cd = PIN_THROW_COOLDOWN
			var arr: TalismanArray = _get_or_create_talisman_array()
			arr.set_combat_context(self, array_dmg_mult, array_overclock, reflect_damage_mult)
			arr.place_pin(target_pos, global_position, pin_element)
			AudioManager.play_sfx("array_pin", randf_range(0.95, 1.12), -4.0)

	if Input.is_action_just_pressed("detonate_array"):
		var arr: TalismanArray = _get_or_create_talisman_array()
		arr.detonate(self, array_dmg_mult, array_overclock, reflect_damage_mult)

## 計算遠距飛釘落點：依瞄準模式鎖定滑鼠／近敵或朝向，再以 Layer 1（World）射線阻擋回縮。
func _compute_pin_throw_target() -> Vector2:
	var desired: Vector2 = global_position
	var aim_mode: String = SettingsManager.get_aim_mode()
	var using_mouse: bool = aim_mode == SettingsManager.AIM_MODE_MOUSE \
		or (aim_mode != SettingsManager.AIM_MODE_AUTO and _use_mouse_aim)
	if using_mouse:
		var to_mouse: Vector2 = get_global_mouse_position() - global_position
		if to_mouse.length() > PIN_THROW_RANGE:
			to_mouse = to_mouse.normalized() * PIN_THROW_RANGE
		desired = global_position + to_mouse
	else:
		var target: Node2D = _pick_nearest_target()
		if target != null and global_position.distance_to(target.global_position) <= PIN_THROW_RANGE:
			desired = target.global_position
		else:
			var aim_dir: Vector2 = Vector2.RIGHT.rotated(weapon_pivot.rotation)
			if aim_dir.length_squared() < 0.0001:
				aim_dir = _facing if _facing.length_squared() > 0.0001 else Vector2.RIGHT
			desired = global_position + aim_dir.normalized() * 260.0

	var to_desired: Vector2 = desired - global_position
	if to_desired.length() > 1.0:
		var world: World2D = get_world_2d()
		var space: PhysicsDirectSpaceState2D = world.direct_space_state if world != null else null
		if space != null:
			var query: PhysicsRayQueryParameters2D = PhysicsRayQueryParameters2D.create(global_position, desired, 1)
			query.collide_with_bodies = true
			query.collide_with_areas = false
			var hit: Dictionary = space.intersect_ray(query)
			if not hit.is_empty():
				var hit_pos: Vector2 = hit["position"] as Vector2
				var back_vec: Vector2 = global_position - hit_pos
				var back_len: float = back_vec.length()
				if back_len > PIN_WALL_MARGIN:
					desired = hit_pos + (back_vec / back_len) * PIN_WALL_MARGIN
				else:
					desired = global_position
	return desired

## 風元素電子符陣引爆後賦予疾風加速。
func grant_array_haste(duration: float = 2.5) -> void:
	_array_haste_left = maxf(_array_haste_left, duration)
	if AudioManager.has_sfx("dash"):
		AudioManager.play_sfx("dash", 1.35, -8.0)

func _get_or_create_talisman_array() -> TalismanArray:
	if _talisman_array != null and is_instance_valid(_talisman_array):
		return _talisman_array
	var root: Node = _effects_root()
	_talisman_array = TalismanArray.new()
	_talisman_array.name = "TalismanArray"
	if root != null:
		root.add_child(_talisman_array)
	return _talisman_array

func clear_talisman_array() -> void:
	_in_talisman_domain = false
	_domain_mp_accum = 0.0
	if _talisman_array != null and is_instance_valid(_talisman_array):
		_talisman_array.clear_pins()
	else:
		EventBus.talisman_pins_changed.emit(0, TalismanArray.MAX_PINS)

func talisman_pin_count() -> int:
	if _talisman_array != null and is_instance_valid(_talisman_array):
		return _talisman_array.pin_count()
	return 0

func graze_charge() -> float:
	return _graze_charge

# ---------------------------------------------------------------------------
# 受擊與擦彈回盾（以彈養盾）
# ---------------------------------------------------------------------------
func take_damage(amount: int) -> void:
	if amount <= 0 or hp <= 0:
		return
	# 賽博縮地術的無敵幀：衝刺期間完全免疫傷害。
	if _invuln_left > 0.0:
		return
	var had_shield: bool = shield > 0
	var remaining: int = amount
	if shield > 0:
		var absorbed: int = mini(shield, remaining)
		shield -= absorbed
		remaining -= absorbed
	if remaining > 0:
		hp = maxi(hp - remaining, 0)
	_broadcast_stats()
	EventBus.player_damaged.emit(amount)
	EventBus.screen_shake_requested.emit(12.0)
	AudioManager.play_sfx("hurt", 1.0, -3.0)
	# 天賦「破盾・清屏衝擊波」：護體被打穿的瞬間釋放。
	if had_shield and shield <= 0 and shield_break_wave:
		_trigger_shield_break_wave()
	if hp <= 0:
		_on_died()

## 擦彈感應：貼近 Layer 5 敵彈而不中彈時累積充能，滿 1.0 回復 1 點護體金光（滿盾則轉為靈力）。
func _update_graze(_delta: float) -> void:
	if _graze_ring != null:
		_graze_ring.scale = Vector2.ONE * graze_range_scale
		_graze_ring.visible = hp > 0
		var base_alpha: float = 0.14 + 0.30 * clampf(_graze_charge, 0.0, 1.0)
		_graze_ring.default_color = Color(0.0, 0.94, 1.0, base_alpha)

	if hp <= 0:
		return
	var radius: float = GRAZE_RADIUS * graze_range_scale
	var tree: SceneTree = get_tree()
	for node: Node in tree.get_nodes_in_group("enemy_bullets"):
		var bullet: Node2D = node as Node2D
		if bullet == null or not is_instance_valid(bullet) or bullet.is_queued_for_deletion():
			continue
		if bool(bullet.get("grazed")) or bool(bullet.get("reflected")):
			continue
		if global_position.distance_to(bullet.global_position) > radius:
			continue
		bullet.set("grazed", true)
		add_graze_charge(GRAZE_CHARGE_STEP)
		# Phase 11.3：擦彈同時累積神威充能（+6.0）。
		add_divine_charge(6.0)
		_spawn_graze_spark(bullet.global_position)
		AudioManager.play_sfx("graze", randf_range(0.95, 1.15), -6.0)
		if thunder_graze_active and randf() <= GRAZE_THUNDER_CHANCE:
			_trigger_graze_thunder()

## 供擦彈、摺扇反彈、電子符陣轉化彈幕共同呼叫，累積擦彈充能並回復護體金光。
func add_graze_charge(amount: float) -> void:
	if amount <= 0.0 or hp <= 0:
		return
	_graze_charge += amount * graze_gain_scale * (1.0 + _artifact_graze_bonus)
	while _graze_charge >= 1.0:
		_graze_charge -= 1.0
		if shield < max_shield:
			shield = mini(shield + 1, max_shield)
			_broadcast_stats()
			EventBus.graze_shield_restored.emit()
			_flash_shield_restore()
		else:
			add_mp(GRAZE_MP_OVERFLOW)
	EventBus.graze_charge_changed.emit(_graze_charge, 1.0)

func _spawn_graze_spark(bullet_pos: Vector2) -> void:
	var root: Node = _effects_root()
	if root == null:
		return
	var spark: Line2D = Line2D.new()
	spark.points = _make_ring(14.0, 8)
	spark.width = 3.0
	spark.default_color = Color("#FFE600")
	spark.z_index = 120
	root.add_child(spark)
	spark.global_position = global_position.lerp(bullet_pos, 0.6)
	var tween: Tween = spark.create_tween()
	tween.set_parallel(true)
	tween.tween_property(spark, "scale", Vector2.ONE * 1.8, 0.14)
	tween.tween_property(spark, "modulate:a", 0.0, 0.14)
	tween.set_parallel(false)
	tween.tween_callback(spark.queue_free)

func _flash_shield_restore() -> void:
	if _shield_ring == null:
		return
	_shield_ring.scale = Vector2(1.35, 1.35)
	var tween: Tween = _shield_ring.create_tween()
	tween.tween_property(_shield_ring, "scale", Vector2.ONE, 0.22)

func _trigger_graze_thunder() -> void:
	var best: Node2D = null
	var best_dist: float = GRAZE_THUNDER_RANGE
	for node: Node in get_tree().get_nodes_in_group("enemies"):
		var enemy: Node2D = node as Node2D
		if enemy == null or not is_instance_valid(enemy) or enemy.is_queued_for_deletion():
			continue
		var d: float = global_position.distance_to(enemy.global_position)
		if d <= best_dist:
			best_dist = d
			best = enemy
	if best == null:
		return
	var dmg: int = _scaled_damage(GRAZE_THUNDER_DAMAGE)
	if best.has_method("take_damage"):
		best.call("take_damage", dmg, (best.global_position - global_position).normalized(), 120.0)
	var root: Node = _effects_root()
	if root == null:
		return
	var bolt: Line2D = Line2D.new()
	var from_pt: Vector2 = global_position
	var to_pt: Vector2 = best.global_position
	var perp: Vector2 = (to_pt - from_pt).normalized().orthogonal()
	bolt.points = PackedVector2Array([
		from_pt,
		from_pt.lerp(to_pt, 0.33) + perp * randf_range(-24.0, 24.0),
		from_pt.lerp(to_pt, 0.66) + perp * randf_range(-24.0, 24.0),
		to_pt,
	])
	bolt.width = 5.0
	bolt.default_color = Color("#B44BFF").lightened(0.3)
	bolt.z_index = 140
	root.add_child(bolt)
	var tween: Tween = bolt.create_tween()
	tween.tween_property(bolt, "modulate:a", 0.0, 0.16)
	tween.tween_callback(bolt.queue_free)

func _on_died() -> void:
	set_physics_process(false)
	EventBus.player_died.emit()

func _broadcast_stats() -> void:
	EventBus.player_health_changed.emit(hp, max_hp)
	EventBus.player_shield_changed.emit(shield, max_shield)
	EventBus.player_mp_changed.emit(mp, max_mp)

# ---------------------------------------------------------------------------
# Phase 4：天賦套用、擊殺回靈、破盾衝擊波、死亡重開
# ---------------------------------------------------------------------------
## 依天賦 id 派發效果並累加疊層（天賦資料見 scripts/dungeon/perk_library.gd）。
func apply_perk(data: PerkData) -> void:
	if data == null or data.id.is_empty():
		return

	if data.id == PerkLibrary.P_SHIELD_MAX:
		max_shield += 2
		shield = max_shield
	elif data.id == PerkLibrary.P_RESONANCE_HALF:
		resonance_cooldown_scale = maxf(0.25, resonance_cooldown_scale * 0.5)
	elif data.id == PerkLibrary.P_MELEE_RANGE:
		melee_range_scale *= 1.4
	elif data.id == PerkLibrary.P_FIRE_RATE:
		fire_interval_scale *= 0.8
	elif data.id == PerkLibrary.P_MP_ON_KILL:
		mp_per_kill += 4
	elif data.id == PerkLibrary.P_SHIELD_WAVE:
		shield_break_wave = true
	elif data.id == PerkLibrary.P_HP_UP:
		max_hp += 1
		hp = mini(hp + 1, max_hp)
	elif data.id == PerkLibrary.P_MOVE_SPEED:
		move_speed_scale *= 1.12
	elif data.id == PerkLibrary.P_HEX_LI_FIRE:
		li_fire_active = true
	elif data.id == PerkLibrary.P_HEX_TAIJI_REFLECT:
		reflect_damage_mult = maxf(reflect_damage_mult, 3.0)
		graze_gain_scale *= 1.6
	elif data.id == PerkLibrary.P_HEX_ARRAY_OVERCLOCK:
		array_overclock = true
		array_mp_cost = 3
	elif data.id == PerkLibrary.P_HEX_KARMA_WAGER:
		_karma_wager_locked = true
		max_hp = 2
		hp = mini(hp, max_hp)
		damage_multiplier *= 1.6
		fire_interval_scale *= 0.75
		coin_drop_mult = 2
	elif data.id == PerkLibrary.P_HEX_THUNDER_GRAZE:
		thunder_graze_active = true
		graze_range_scale *= 1.3
	else:
		return

	if _karma_wager_locked:
		max_hp = mini(max_hp, 2)
		hp = mini(hp, max_hp)

	perk_stacks[data.id] = int(perk_stacks.get(data.id, 0)) + 1
	_broadcast_stats()
	EventBus.perk_selected.emit(data.id, int(perk_stacks[data.id]))
	if PerkLibrary.is_hexagram(data.id):
		EventBus.hexagram_activated.emit(data.id, data.perk_name)
		AudioManager.play_sfx("hexagram", 1.0, -3.0)

func perk_stack_of(perk_id: String) -> int:
	return int(perk_stacks.get(perk_id, 0))

func _on_enemy_died(_enemy: Node2D, _at_position: Vector2) -> void:
	if mp_per_kill > 0:
		add_mp(mp_per_kill)

func _trigger_shield_break_wave() -> void:
	ShieldWave.spawn(_effects_root(), global_position)
	EventBus.screen_shake_requested.emit(24.0)
	AudioManager.play_sfx("shield_break", 1.0, -2.0)

## 死亡重開／出征前重置：清空單局天賦與銅錢，並套用目前選定職業（Phase 4＋7.1）。
func reset_for_run() -> void:
	currency = 0

	# Phase 11：煉器模式狀態完整歸零，並把武器槽還原成常規雙武。
	artifact_mode = false
	artifact_archetype = ""
	artifact_parts.clear()
	artifact_stats.clear()
	divine_skill.clear()
	divine_charge = 0.0
	forge_reforges_left = ARTIFACT_REFORGES_PER_FLOOR
	artifact_crit_chance = 0.0
	artifact_crit_mult = 1.75
	artifact_red_effects.clear()
	_artifact_shield_delta = 0
	_artifact_base_move_speed = 0.0
	_artifact_graze_bonus = 0.0
	_artifact_array_bonus = 0.0
	_artifact_divine_bonus = 0.0
	_chain_spark_cd = 0.0
	_crimson_nova_cd = 0.0
	# Phase 11.3：神威 Buff 與充能鎖歸零，並還原武器視覺。
	divine_sword_fury_left = 0.0
	divine_overclock_left = 0.0
	divine_liberate_left = 0.0
	divine_fire_trail_left = 0.0
	_divine_charge_lock_left = 0.0
	_overclock_proc_cd = 0.0
	_fire_trail_proc_cd = 0.0
	for sprite: Sprite2D in _artifact_sprites:
		if sprite != null and is_instance_valid(sprite):
			sprite.visible = false
	if _weapon_visual != null:
		_weapon_visual.visible = true
	if _weapon_sprite != null and is_instance_valid(_weapon_sprite):
		_weapon_sprite.visible = true
	slots.clear()
	slots.append(_library[0] if _library.size() > 0 else null)
	slots.append(_library[1] if _library.size() > 1 else null)
	active_slot = 0

	perk_stacks.clear()
	melee_range_scale = 1.0
	fire_interval_scale = 1.0
	move_speed_scale = 1.0
	resonance_cooldown_scale = 1.0
	mp_per_kill = 0
	shield_break_wave = false

	damage_multiplier = 1.0
	reflect_damage_mult = 1.0
	graze_gain_scale = 1.0
	graze_range_scale = 1.0
	coin_drop_mult = 1
	array_mp_cost = 6
	array_overclock = false
	li_fire_active = false
	thunder_graze_active = false
	_karma_wager_locked = false
	_pin_throw_cd = 0.0
	_in_talisman_domain = false
	_domain_mp_accum = 0.0
	_array_haste_left = 0.0

	_switch_time = -999.0
	_last_wheel_switch_time = -999.0
	_fire_cd_left = 0.0
	_resonance_cd_left = 0.0
	_graze_charge = 0.0
	_dash_cd_left = 0.0
	_dash_time_left = 0.0
	_invuln_left = 0.0
	_field_interval_scale = 1.0
	_targets.clear()
	velocity = Vector2.ZERO
	_facing = Vector2.RIGHT

	apply_character(CharacterLibrary.find(GameManager.selected_character_id))
	clear_talisman_array()
	_refresh_weapon_visual()
	set_physics_process(true)
	_broadcast_stats()
	EventBus.currency_changed.emit(currency, 0)
	EventBus.weapon_changed.emit(active_slot, current_weapon().weapon_name, current_weapon().element_name())
	EventBus.resonance_cooldown_changed.emit(0.0, resonance_cooldown_total())
	EventBus.graze_charge_changed.emit(_graze_charge, 1.0)
	EventBus.divine_charge_changed.emit(divine_charge, DIVINE_MAX_CHARGE)
	EventBus.artifact_parts_changed.emit(artifact_parts)

# ---------------------------------------------------------------------------
# 新手教學輕量輔助 API（不更動既有戰鬥邏輯）
# ---------------------------------------------------------------------------
## 立即清零主動技能與雙武結印冷卻。
func reset_skill_and_resonance_cooldowns() -> void:
	_dash_cd_left = 0.0
	_resonance_cd_left = 0.0
	EventBus.resonance_cooldown_changed.emit(0.0, resonance_cooldown_total())

## 靜默調整護體金光（不觸發受擊閃白、無敵幀或破盾衝擊波）。
func set_shield_silent(value: int) -> void:
	shield = clampi(value, 0, max_shield)
	EventBus.player_shield_changed.emit(shield, max_shield)

## 瞬間回滿陽壽、護體金光、靈力並清零擦彈充能條。
func restore_full_vitals() -> void:
	hp = max_hp
	shield = max_shield
	mp = max_mp
	_graze_charge = 0.0
	_broadcast_stats()
	EventBus.graze_charge_changed.emit(0.0, 1.0)

# ---------------------------------------------------------------------------
# Phase 7.1：套用職業（數值上限、配色、初始雙武器、技能冷卻）
# ---------------------------------------------------------------------------
func apply_character(data: CharacterData) -> void:
	if data == null:
		return
	character = data

	max_hp = data.max_hp
	max_shield = data.max_shield
	max_mp = data.max_mp
	hp = max_hp
	shield = max_shield
	mp = max_mp
	base_move_speed = data.move_speed

	_color_main = data.primary_color
	_color_hat = data.accent_color
	resonance_cooldown_offset = TALISMAN_RESONANCE_BONUS if data.class_id == CharacterLibrary.TALISMAN_MASTER else 0.0

	# 初始雙武器（以名稱為識別；找不到就退回預設武器）。
	var first: WeaponData = null
	var second: WeaponData = null
	if data.starting_weapons.size() > 0:
		first = WeaponLibrary.find_by_name(data.starting_weapons[0])
	if data.starting_weapons.size() > 1:
		second = WeaponLibrary.find_by_name(data.starting_weapons[1])
	slots[0] = first if first != null else _library[0]
	slots[1] = second if second != null else _library[1]
	active_slot = 0
	_switch_time = _now()
	_fire_cd_left = 0.0
	_dash_cd_left = 0.0
	_dash_time_left = 0.0
	_invuln_left = 0.0
	_field_interval_scale = 1.0

	_refresh_visual_colors()
	_refresh_weapon_visual()
	_rebuild_sprite()
	_broadcast_stats()
	EventBus.weapon_changed.emit(active_slot, slots[0].weapon_name, slots[0].element_name())
	EventBus.character_changed.emit(data.class_id, data.class_label)

## 依職業配色重繪斗笠、長袍與眼部色塊。
func _refresh_visual_colors() -> void:
	if _hat_poly != null:
		_hat_poly.color = _color_hat
	if _torso_poly != null:
		_torso_poly.color = _color_main
	for eye: Polygon2D in _eye_polys:
		if eye != null:
			eye.color = _color_hat
	if _weapon_visual != null:
		_refresh_weapon_visual()

# ---------------------------------------------------------------------------
# 程式生成視覺
# ---------------------------------------------------------------------------
func _build_visual() -> void:
	var hat: Polygon2D = Polygon2D.new()
	hat.polygon = PackedVector2Array([
		Vector2(-36.0, -20.0),
		Vector2(36.0, -20.0),
		Vector2(0.0, -60.0),
	])
	hat.color = _color_hat
	_hat_poly = hat
	body_root.add_child(hat)

	var torso: Polygon2D = Polygon2D.new()
	torso.polygon = PackedVector2Array([
		Vector2(-16.0, -24.0),
		Vector2(16.0, -24.0),
		Vector2(16.0, 28.0),
		Vector2(-16.0, 28.0),
	])
	torso.color = _color_main
	_torso_poly = torso
	body_root.add_child(torso)

	var face: Polygon2D = Polygon2D.new()
	face.polygon = PackedVector2Array([
		Vector2(-12.0, -24.0),
		Vector2(12.0, -24.0),
		Vector2(12.0, -8.0),
		Vector2(-12.0, -8.0),
	])
	face.color = COLOR_DARK
	body_root.add_child(face)

	for offset_x: float in [-6.0, 6.0]:
		var eye: Polygon2D = Polygon2D.new()
		eye.polygon = PackedVector2Array([
			Vector2(offset_x - 3.0, -20.0),
			Vector2(offset_x + 3.0, -20.0),
			Vector2(offset_x + 3.0, -14.0),
			Vector2(offset_x - 3.0, -14.0),
		])
		eye.color = _color_hat
		_eye_polys.append(eye)
		body_root.add_child(eye)

	_shield_ring = Line2D.new()
	_shield_ring.points = _make_ring(56.0, 16)
	_shield_ring.width = 6.0
	_shield_ring.default_color = COLOR_SHIELD
	body_root.add_child(_shield_ring)

	_graze_ring = Line2D.new()
	_graze_ring.points = _make_ring(GRAZE_RADIUS, 28)
	_graze_ring.width = 2.0
	_graze_ring.default_color = Color(0.0, 0.94, 1.0, 0.14)
	body_root.add_child(_graze_ring)

	_weapon_visual = Polygon2D.new()
	weapon_pivot.add_child(_weapon_visual)

func _refresh_weapon_visual() -> void:
	# Phase 11.4：煉器模式改用 3 層疊加的分層法器精靈。
	if artifact_mode:
		_refresh_artifact_sprites()
		return
	for sprite: Sprite2D in _artifact_sprites:
		if sprite != null and is_instance_valid(sprite):
			sprite.visible = false
	if _weapon_visual != null:
		_weapon_visual.visible = true
	if _weapon_sprite != null and is_instance_valid(_weapon_sprite):
		_weapon_sprite.visible = true
	if _weapon_visual == null:
		return
	var weapon: WeaponData = current_weapon()
	if weapon == null:
		return
	var half_len: float = 36.0 if weapon.is_melee else 24.0
	var half_thick: float = 6.0 if weapon.is_melee else 4.0
	_weapon_visual.polygon = PackedVector2Array([
		Vector2(8.0, -half_thick),
		Vector2(8.0 + half_len, -half_thick),
		Vector2(8.0 + half_len, half_thick),
		Vector2(8.0, half_thick),
	])
	_weapon_visual.color = weapon.projectile_color
	_rebuild_weapon_sprite(weapon)

## Phase 11.4：建立／更新 WeaponPivot 下的 3 層法器精靈（grip z=0 / frame z=1 / core z=2）。
## 任一層缺圖時保留既有程式幾何剪影（Zero-Crash Fallback）。
func _refresh_artifact_sprites() -> void:
	if _weapon_visual != null:
		_weapon_visual.visible = false
	if _weapon_sprite != null and is_instance_valid(_weapon_sprite):
		_weapon_sprite.visible = false

	while _artifact_sprites.size() < 3:
		var new_sprite: Sprite2D = Sprite2D.new()
		new_sprite.name = "ArtifactLayer_%d" % _artifact_sprites.size()
		new_sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		new_sprite.scale = Vector2(2.0, 2.0)
		new_sprite.centered = true
		new_sprite.position = Vector2(16.0, 0.0)
		weapon_pivot.add_child(new_sprite)
		_artifact_sprites.append(new_sprite)

	var layer_names: Array[String] = ["ArtifactGripSprite", "ArtifactFrameSprite", "ArtifactCoreSprite"]
	var missing: int = 0
	for slot_index: int in range(3):
		var sprite: Sprite2D = _artifact_sprites[slot_index]
		sprite.name = layer_names[slot_index]
		sprite.z_index = slot_index
		var part: ArtifactPartData = get_artifact_part(slot_index)
		var texture: Texture2D = null
		if part != null:
			var key: String = ArtLibrary.artifact_part_key(part.archetype, part.slot, part.variant_index)
			if ArtLibrary.exists(ArtLibrary.path_for_key(key)):
				texture = load(ArtLibrary.path_for_key(key)) as Texture2D
		if texture == null:
			missing += 1
			sprite.visible = false
			continue
		sprite.texture = texture
		sprite.visible = true
		var tint: Color = part.element_color()
		sprite.modulate = Color(1.0, 1.0, 1.0, 1.0).lerp(tint, 0.35)
		sprite.flip_v = absf(weapon_pivot.rotation) > PI * 0.5

	if missing > 0 and _weapon_visual != null:
		_weapon_visual.visible = true

func _update_shield_ring() -> void:
	if _shield_ring == null:
		return
	_shield_ring.visible = shield > 0
	var ratio: float = 0.0
	if max_shield > 0:
		ratio = clampf(float(shield) / float(max_shield), 0.0, 1.0)
	var color: Color = COLOR_SHIELD
	color.a = 0.25 + 0.55 * ratio
	_shield_ring.default_color = color

func _make_ring(radius: float, segments: int) -> PackedVector2Array:
	var points: PackedVector2Array = PackedVector2Array()
	for i: int in range(segments + 1):
		var angle: float = TAU * float(i) / float(segments)
		points.append(Vector2(cos(angle), sin(angle)) * radius)
	return points

# ---------------------------------------------------------------------------
# Phase 7.2：像素精靈圖（AnimatedSprite2D）
# ---------------------------------------------------------------------------
## 職業 → Sprite Sheet 檔名（不含分類與副檔名）。
func _sheet_name() -> String:
	var class_id: String = character.class_id if character != null else CharacterLibrary.WANDERER
	match class_id:
		CharacterLibrary.SWORD_SAINT:
			return "sword_zixiao"
		CharacterLibrary.TALISMAN_MASTER:
			return "talisman_danqing"
		_:
			return "taoist_aoxuan"

## 重建精靈：有圖 → 隱藏幾何色塊；無圖 → 保留原程式幾何（Zero-Crash Fallback）。
func _rebuild_sprite() -> void:
	if _sprite != null:
		body_root.remove_child(_sprite)
		_sprite.queue_free()
		_sprite = null

	_sprite = ArtLibrary.load_sprite(
		"characters/" + _sheet_name(), ArtLibrary.FRAME_32, 2, 4, ArtLibrary.SCALE_CHARACTER)
	if _sprite == null:
		_set_geometry_visible(true)
		return
	body_root.add_child(_sprite)
	_sprite.play("idle")
	_set_geometry_visible(false)

## 幾何佔位圖（斗笠／長袍／雙眼）的顯示開關。
func _set_geometry_visible(visible_state: bool) -> void:
	if _hat_poly != null:
		_hat_poly.visible = visible_state
	if _torso_poly != null:
		_torso_poly.visible = visible_state
	for eye: Polygon2D in _eye_polys:
		if eye != null:
			eye.visible = visible_state

## 依移動狀態切換 idle / run，並依水平方向翻轉。
func _update_sprite() -> void:
	if _sprite == null:
		return
	var moving: bool = velocity.length() > 20.0
	var target_anim: String = "run" if moving else "idle"
	if _sprite.animation != target_anim and _sprite.sprite_frames != null \
			and _sprite.sprite_frames.has_animation(target_anim):
		_sprite.play(target_anim)
	if absf(velocity.x) > 1.0:
		_sprite.flip_h = velocity.x < 0.0

## Phase 7.2：把手上的武器換成精靈圖（缺檔時保留幾何色塊）。
func _rebuild_weapon_sprite(weapon: WeaponData) -> void:
	if _weapon_sprite != null:
		weapon_pivot.remove_child(_weapon_sprite)
		_weapon_sprite.queue_free()
		_weapon_sprite = null
	if weapon == null or _weapon_visual == null:
		return
	var key: String = ArtLibrary.weapon_key(weapon.weapon_name)
	if key == "":
		_weapon_visual.visible = true
		return
	var sprite: Sprite2D = ArtLibrary.attach_sprite(
		weapon_pivot, key, 1, Vector2i(32, 32), 2.0, Vector2(16.0, 0.0))
	if sprite == null:
		_weapon_visual.visible = true
		return
	_weapon_visual.visible = false
	_weapon_sprite = sprite
