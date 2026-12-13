class_name LobbyTutorial
extends Node
## 備戰道觀大廳「7 步互動實戰新手教學」狀態機、安全練習彈發射器、世界導引指針與賽博 UI 疊層。
##
## 契約：
##   - 對外訊號：`tutorial_finished(completed: bool)`
##   - 對外方法：`setup(...)`、`open_welcome_prompt()`、`start_tutorial()`、
##     `skip_step()`、`stop_tutorial(mark_completed)`、`is_active()`
##   - 歡迎彈窗：`TutorialModalLayer`（`layer = 24`、`PROCESS_MODE_ALWAYS`、群組 `"tutorial_modal"`）
##   - 進行中疊層：`TutorialHudLayer`（`layer = 15`，右上任務卡＋中上完成／結業橫幅）
##   - 安全練習彈：一律以 `EnemyBullet.tscn` 實例化、`damage = 0`、群組 `"tutorial_bullets"`。

signal tutorial_finished(completed: bool)

const ENEMY_BULLET_SCENE: PackedScene = preload("res://scenes/weapons/EnemyBullet.tscn")

const TOTAL_STEPS: int = 7
const STEP1_DIST_TARGET: float = 260.0
const STEP2_HITS_TARGET: int = 3
const STEP5_FIRE_INTERVAL: float = 0.75
const STEP6_FIRE_INTERVAL: float = 1.0
const STEP7_FACILITY_RADIUS: float = 220.0

const MODAL_RECT: Rect2 = Rect2(436.0, 250.0, 1048.0, 560.0)
const TRACKER_RECT: Rect2 = Rect2(1408.0, 72.0, 488.0, 356.0)
const BANNER_RECT: Rect2 = Rect2(604.0, 108.0, 784.0, 76.0)

const STEP_TITLES: Array[String] = [
	"步法走位",
	"混合瞄準與攻擊",
	"切換法器與雙武結印",
	"職業主動技",
	"擦彈回盾（以彈養盾）",
	"電子符陣・飛釘結界",
	"道觀設施與出征準備",
]

const STEP_DESCS: Array[String] = [
	"使用移動鍵於道觀內自由走位，熟悉閃避與拉開距離的基礎手感。",
	"滑鼠游標精準瞄準（或按 J 自動鎖敵），朝右側練功木樁連續命中 3 次。",
	"切換另一把不同元素的法器，並在 1.2 秒內開火，即可引爆強力「雙武結印」！",
	"按下主動技施放當前職業專屬道術，享有短暫無敵幀與戰術爆發效果。",
	"護體金光不會自動回復！貼近木樁射出的安全練習彈邊緣「擦彈」（或近戰斬彈）充能回盾。",
	"朝練功木樁周圍投擲 3 枚符釘（雙釘成高壓雷索截彈、3 釘展開減速增幅結界），再按 X 聚怪收陣引爆！",
	"左：三清傳承台轉職｜右下：出征模式台切換常規／煉器｜北：深淵傳送陣踏門出征。",
]

const STEP_KEY_HINTS: Array[String] = [
	"W A S D / 方向鍵 自由移動（累計 260 px）",
	"滑鼠左鍵 / J 瞄準並命中右側練功木樁 ×3",
	"Q / 右鍵 / 滾輪 切武  →  1.2 秒內立刻開火",
	"Space / Shift 施放職業主動技",
	"貼近粉色安全練習彈邊緣擦彈（0 傷害 · 回 1 盾）",
	"F / 中鍵 朝目標投釘 ≥3 枚  →  X 收陣引爆",
	"靠近任一座道觀設施，或切換職業／出征模式",
]

# --- 外部場景引用 ---
var _lobby: Node2D = null
var _player: Player = null
var _dummies: Array[TrainingDummy] = []
var _stands: Array[ClassStand] = []
var _mode_stand: ModeStand = null
var _portal: LobbyPortal = null
var _tutorial_stand: TutorialStand = null

# --- 教學狀態 ---
var _active: bool = false
var _step: int = 0
var _signals_connected: bool = false
var _ui_built: bool = false

var _last_player_pos: Vector2 = Vector2.ZERO
var _move_distance: float = 0.0
var _dummy_hits: int = 0
var _weapon_switched: bool = false
var _switch_window_left: float = 0.0
var _bullet_spawn_timer: float = 0.0
var _pin_count: int = 0

# --- 歡迎彈窗 UI（layer = 24）---
var _modal_layer: CanvasLayer = null
var _modal_panel: Panel = null
var _modal_start_btn: Button = null
var _modal_skip_btn: Button = null

# --- 教學追蹤卡與橫幅 UI（layer = 15）---
var _hud_layer: CanvasLayer = null
var _tracker_panel: Panel = null
var _step_pill: Panel = null
var _step_dots: Array[ColorRect] = []
var _step_title_label: Label = null
var _step_desc_label: Label = null
var _key_hint_label: Label = null
var _progress_bar: Dictionary = {}
var _status_label: Label = null
var _skip_step_btn: Button = null
var _stop_btn: Button = null

var _banner_panel: Panel = null
var _banner_label: Label = null
var _banner_tween: Tween = null

# --- 世界空間導引指針 ---
var _guide_overlay: _GuideOverlay = null

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_ensure_built()
	_connect_signals()

func _exit_tree() -> void:
	_disconnect_signals()
	_clear_tutorial_bullets()
	if _banner_tween != null and _banner_tween.is_valid():
		_banner_tween.kill()
	_banner_tween = null
	if _guide_overlay != null and is_instance_valid(_guide_overlay):
		_guide_overlay.queue_free()
	_guide_overlay = null
	if _is_welcome_open() and get_tree() != null:
		get_tree().paused = false

# ---------------------------------------------------------------------------
# 對外 API
# ---------------------------------------------------------------------------
func setup(lobby: Node2D, player: Player, dummies: Array[TrainingDummy],
		stands: Array[ClassStand], mode_stand: ModeStand,
		portal: LobbyPortal, tutorial_stand: TutorialStand) -> void:
	_lobby = lobby
	_player = player
	_dummies = dummies.duplicate()
	_stands = stands.duplicate()
	_mode_stand = mode_stand
	_portal = portal
	_tutorial_stand = tutorial_stand
	if is_inside_tree():
		_ensure_built()
		_ensure_guide_overlay()
		_connect_signals()

func open_welcome_prompt() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_ensure_built()
	if _modal_layer == null:
		return
	if _active:
		stop_tutorial(false)
	_modal_layer.visible = true
	if get_tree() != null:
		get_tree().paused = true
	if _modal_panel != null:
		_modal_panel.scale = Vector2(0.95, 0.95)
		_modal_panel.modulate.a = 0.0
		var tw: Tween = create_tween()
		tw.set_parallel(true)
		tw.tween_property(_modal_panel, "scale", Vector2.ONE, 0.18).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		tw.tween_property(_modal_panel, "modulate:a", 1.0, 0.16)
	if _modal_start_btn != null:
		_modal_start_btn.grab_focus()
	if AudioManager.has_sfx("buy"):
		AudioManager.play_sfx("buy", 1.05, -8.0)

func start_tutorial() -> void:
	_ensure_built()
	_ensure_guide_overlay()
	_connect_signals()
	if _modal_layer != null and _modal_layer.visible:
		_modal_layer.visible = false
	if get_tree() != null and get_tree().paused:
		get_tree().paused = false

	_clear_tutorial_bullets()
	if _player != null and is_instance_valid(_player):
		_player.clear_talisman_array()

	_active = true
	_step = 0
	if _hud_layer != null:
		_hud_layer.visible = true
	if _tracker_panel != null:
		_tracker_panel.visible = true
	_hide_banner_immediate()
	_enter_step(0)
	if AudioManager.has_sfx("buy"):
		AudioManager.play_sfx("buy", 1.15, -6.0)

func skip_step() -> void:
	if not _active:
		return
	if AudioManager.has_sfx("orb"):
		AudioManager.play_sfx("orb", 1.12, -8.0)
	if _step < TOTAL_STEPS - 1:
		_show_banner("▸ 已跳過步驟 %d · 進入下一步" % (_step + 1), CyberUI.CYAN, 1.05)
		_step += 1
		_enter_step(_step)
	else:
		_graduate()

func stop_tutorial(mark_completed: bool = false) -> void:
	var was_active: bool = _active
	var was_welcome: bool = _is_welcome_open()
	_active = false
	if was_welcome:
		_modal_layer.visible = false
		if get_tree() != null:
			get_tree().paused = false
	_clear_tutorial_bullets()
	if _player != null and is_instance_valid(_player):
		_player.clear_talisman_array()
	_set_guide_target(false, Vector2.ZERO, CyberUI.GOLD)
	if _tracker_panel != null:
		_tracker_panel.visible = false
	_hide_banner_immediate()
	if mark_completed:
		SettingsManager.set_tutorial_completed(true)
		_refresh_tutorial_stand()
	if was_active:
		tutorial_finished.emit(mark_completed)

func is_active() -> bool:
	return _active

# ---------------------------------------------------------------------------
# 輸入與每幀更新
# ---------------------------------------------------------------------------
func _input(event: InputEvent) -> void:
	if _is_welcome_open():
		if event.is_action_pressed("pause") or event.is_action_pressed("ui_cancel"):
			get_viewport().set_input_as_handled()
			_on_welcome_skip_pressed()
			return
		return

	if not _active:
		return
	if get_tree() != null and get_tree().paused:
		return
	if event is InputEventKey:
		var key_event: InputEventKey = event as InputEventKey
		if key_event.pressed and not key_event.echo and key_event.keycode == KEY_TAB:
			get_viewport().set_input_as_handled()
			skip_step()

func _unhandled_input(event: InputEvent) -> void:
	if not _is_welcome_open():
		return
	if event.is_action_pressed("ui_accept"):
		get_viewport().set_input_as_handled()
		_on_welcome_start_pressed()

func _process(delta: float) -> void:
	if not _active:
		return
	if get_tree() != null and get_tree().paused:
		return
	if _player == null or not is_instance_valid(_player):
		return

	match _step:
		0:
			_tick_step1_move()
		2:
			_tick_step3_resonance(delta)
		4:
			_tick_step5_graze(delta)
		5:
			_tick_step6_talisman(delta)
		6:
			_tick_step7_facilities()

# ---------------------------------------------------------------------------
# 步驟進入與推進
# ---------------------------------------------------------------------------
func _enter_step(step_index: int) -> void:
	_step = clampi(step_index, 0, TOTAL_STEPS - 1)
	_move_distance = 0.0
	_dummy_hits = 0
	_weapon_switched = false
	_switch_window_left = 0.0
	_bullet_spawn_timer = 0.28
	_pin_count = 0

	if _player != null and is_instance_valid(_player):
		_last_player_pos = _player.global_position

	_refresh_tracker_header()
	_set_guide_target(false, Vector2.ZERO, CyberUI.GOLD)

	match _step:
		0:
			_set_progress(0.0, CyberUI.CYAN, "累計位移：0 / %d px" % int(STEP1_DIST_TARGET))
		1:
			_set_progress(0.0, CyberUI.CYAN, "命中練功木樁：0 / %d 次" % STEP2_HITS_TARGET)
			var dummy: Node2D = _primary_dummy()
			if dummy != null:
				_set_guide_target(true, dummy.global_position, CyberUI.GOLD)
		2:
			_call_player_reset_cooldowns()
			if _player != null and is_instance_valid(_player):
				_player.refill_mp()
			var dummy_s3: Node2D = _primary_dummy()
			if dummy_s3 != null:
				_set_guide_target(true, dummy_s3.global_position, CyberUI.CYAN)
			if _player_can_trigger_resonance():
				_set_progress(0.0, CyberUI.GOLD, "① 按 Q / 右鍵 / 滾輪 切換武器，再立刻開火")
			else:
				_set_progress(0.0, CyberUI.AMBER, "當前職業含無相法器：可轉職阿玄／紫霄體驗，或按 Tab 跳過")
		3:
			_call_player_reset_cooldowns()
			var skill_name: String = _player.skill_display_name() if (_player != null and is_instance_valid(_player)) else "主動技"
			_set_progress(0.0, CyberUI.CYAN, "按 Space / Shift 施放：%s" % skill_name)
		4:
			_ensure_shield_gap()
			var dummy_s5: Node2D = _primary_dummy()
			if dummy_s5 != null:
				_set_guide_target(true, dummy_s5.global_position, Color("#FF3388"))
			var charge: float = _player.graze_charge() if (_player != null and is_instance_valid(_player)) else 0.0
			_set_progress(charge, CyberUI.MINT, "擦彈充能：%d%%（滿 100%% 回復護體金光）" % int(round(clampf(charge, 0.0, 1.0) * 100.0)))
		5:
			_clear_tutorial_bullets()
			if _player != null and is_instance_valid(_player):
				_player.clear_talisman_array()
				_player.refill_mp()
			var dummy_s6: Node2D = _primary_dummy()
			if dummy_s6 != null:
				_set_guide_target(true, dummy_s6.global_position, CyberUI.PURPLE)
			_set_progress(0.0, CyberUI.PURPLE, "已投 0/3（瞄準木樁按 F / 中鍵 投釘）")
		6:
			_clear_tutorial_bullets()
			if _player != null and is_instance_valid(_player):
				_player.clear_talisman_array()
			var guide_pos: Vector2 = _step7_guide_position()
			if guide_pos != Vector2.ZERO:
				_set_guide_target(true, guide_pos, CyberUI.GOLD)
			_set_progress(0.15, CyberUI.GOLD, "靠近傳承台／模式切換台／傳送陣，或切換職業與模式")

func _complete_current_step() -> void:
	if not _active:
		return
	var finished_step: int = _step
	if finished_step < TOTAL_STEPS - 1:
		AudioManager.play_sfx("coin", 1.15, -4.0)
		_show_banner("✓ 步驟 %d 完成 · %s" % [finished_step + 1, STEP_TITLES[finished_step]], CyberUI.MINT, 1.25)
		_step = finished_step + 1
		_enter_step(_step)
	else:
		_graduate()

func _graduate() -> void:
	_active = false
	_clear_tutorial_bullets()
	if _player != null and is_instance_valid(_player):
		_player.clear_talisman_array()
		_call_player_restore_vitals()
	_set_guide_target(false, Vector2.ZERO, CyberUI.GOLD)
	if _tracker_panel != null:
		_tracker_panel.visible = false
	SettingsManager.set_tutorial_completed(true)
	_refresh_tutorial_stand()
	if AudioManager.has_sfx("hexagram"):
		AudioManager.play_sfx("hexagram", 1.0, -2.0)
	if AudioManager.has_sfx("forge_upgrade"):
		AudioManager.play_sfx("forge_upgrade", 1.0, -3.0)
	_show_banner("★ 入道試煉結業 · 踏入北方傳送陣即可出征！", CyberUI.GOLD, 2.6)
	tutorial_finished.emit(true)

# ---------------------------------------------------------------------------
# 各步驟每幀邏輯與練習彈生成
# ---------------------------------------------------------------------------
func _tick_step1_move() -> void:
	var dist: float = _player.global_position.distance_to(_last_player_pos)
	_last_player_pos = _player.global_position
	if dist > 0.0:
		_move_distance += dist
		var ratio: float = clampf(_move_distance / STEP1_DIST_TARGET, 0.0, 1.0)
		var shown: int = mini(int(_move_distance), int(STEP1_DIST_TARGET))
		_set_progress(ratio, CyberUI.CYAN, "累計位移：%d / %d px" % [shown, int(STEP1_DIST_TARGET)])
		if _move_distance >= STEP1_DIST_TARGET:
			_complete_current_step()

func _tick_step3_resonance(delta: float) -> void:
	if _player.mp < 30:
		_player.refill_mp()
	if _weapon_switched and _switch_window_left > 0.0:
		_switch_window_left -= delta
		if _switch_window_left <= 0.0:
			_set_progress(0.5, CyberUI.AMBER, "① 切換武器 ✓ · 已過 1.2s，請再切一次並立刻開火！")

func _tick_step5_graze(delta: float) -> void:
	_bullet_spawn_timer -= delta
	if _bullet_spawn_timer <= 0.0:
		_bullet_spawn_timer = STEP5_FIRE_INTERVAL
		_spawn_practice_bullet(190.0, 0.18, 5.5)
	var charge: float = clampf(_player.graze_charge(), 0.0, 1.0)
	_set_progress(charge, CyberUI.MINT, "擦彈充能：%d%%（滿 100%% 回復護體金光）" % int(round(charge * 100.0)))

func _tick_step6_talisman(delta: float) -> void:
	if _player.mp < 40:
		_player.add_mp(60)
	_bullet_spawn_timer -= delta
	if _bullet_spawn_timer <= 0.0:
		_bullet_spawn_timer = STEP6_FIRE_INTERVAL
		_spawn_practice_bullet(165.0, 0.20, 6.0)

func _tick_step7_facilities() -> void:
	var best_dist: float = INF
	var best_name: String = ""
	var p_pos: Vector2 = _player.global_position

	for stand: ClassStand in _stands:
		if stand == null or not is_instance_valid(stand):
			continue
		var d: float = p_pos.distance_to(stand.global_position)
		if d < best_dist:
			best_dist = d
			best_name = "三清傳承台"

	if _mode_stand != null and is_instance_valid(_mode_stand):
		var d_mode: float = p_pos.distance_to(_mode_stand.global_position)
		if d_mode < best_dist:
			best_dist = d_mode
			best_name = "出征模式切換台"

	if _portal != null and is_instance_valid(_portal):
		var d_portal: float = p_pos.distance_to(_portal.global_position)
		if d_portal < best_dist:
			best_dist = d_portal
			best_name = "深淵地牢傳送陣"

	if best_dist <= STEP7_FACILITY_RADIUS:
		_set_progress(1.0, CyberUI.GOLD, "已抵達：%s ✓" % best_name)
		_complete_current_step()
		return

	if best_dist < INF:
		var ratio: float = clampf(1.0 - (best_dist - STEP7_FACILITY_RADIUS) / 680.0, 0.08, 0.94)
		_set_progress(ratio, CyberUI.GOLD, "最近設施：%s（距離 %d px）" % [best_name, int(best_dist)])

func _spawn_practice_bullet(speed: float, spread_rad: float, life_sec: float) -> void:
	if _player == null or not is_instance_valid(_player):
		return
	var root: Node = EffectsRoot.of(_lobby) if (_lobby != null and is_instance_valid(_lobby)) else null
	if root == null:
		root = _lobby
	if root == null:
		return

	var origin: Vector2 = _get_practice_origin()
	var angle: float = origin.direction_to(_player.global_position).angle() + randf_range(-spread_rad, spread_rad)
	var bullet: EnemyBullet = ENEMY_BULLET_SCENE.instantiate() as EnemyBullet
	if bullet == null:
		return
	bullet.lifetime = life_sec
	bullet.color = Color("#FF3388")
	bullet.configure(angle, speed, 0)
	bullet.add_to_group("tutorial_bullets")
	root.add_child(bullet)
	bullet.global_position = origin

func _clear_tutorial_bullets() -> void:
	var tree: SceneTree = get_tree()
	if tree == null:
		return
	for node: Node in tree.get_nodes_in_group("tutorial_bullets"):
		if node != null and is_instance_valid(node) and not node.is_queued_for_deletion():
			node.queue_free()

# ---------------------------------------------------------------------------
# EventBus 訊號回呼
# ---------------------------------------------------------------------------
func _connect_signals() -> void:
	if _signals_connected or EventBus == null:
		return
	_signals_connected = true
	EventBus.enemy_damaged.connect(_on_enemy_damaged)
	EventBus.weapon_changed.connect(_on_weapon_changed)
	EventBus.resonance_triggered.connect(_on_resonance_triggered)
	EventBus.player_dashed.connect(_on_player_dashed)
	EventBus.graze_shield_restored.connect(_on_graze_shield_restored)
	EventBus.talisman_pins_changed.connect(_on_talisman_pins_changed)
	EventBus.talisman_array_triggered.connect(_on_talisman_array_triggered)
	EventBus.character_changed.connect(_on_character_changed)
	EventBus.game_mode_changed.connect(_on_game_mode_changed)

func _disconnect_signals() -> void:
	if not _signals_connected or EventBus == null:
		return
	_signals_connected = false
	if EventBus.enemy_damaged.is_connected(_on_enemy_damaged):
		EventBus.enemy_damaged.disconnect(_on_enemy_damaged)
	if EventBus.weapon_changed.is_connected(_on_weapon_changed):
		EventBus.weapon_changed.disconnect(_on_weapon_changed)
	if EventBus.resonance_triggered.is_connected(_on_resonance_triggered):
		EventBus.resonance_triggered.disconnect(_on_resonance_triggered)
	if EventBus.player_dashed.is_connected(_on_player_dashed):
		EventBus.player_dashed.disconnect(_on_player_dashed)
	if EventBus.graze_shield_restored.is_connected(_on_graze_shield_restored):
		EventBus.graze_shield_restored.disconnect(_on_graze_shield_restored)
	if EventBus.talisman_pins_changed.is_connected(_on_talisman_pins_changed):
		EventBus.talisman_pins_changed.disconnect(_on_talisman_pins_changed)
	if EventBus.talisman_array_triggered.is_connected(_on_talisman_array_triggered):
		EventBus.talisman_array_triggered.disconnect(_on_talisman_array_triggered)
	if EventBus.character_changed.is_connected(_on_character_changed):
		EventBus.character_changed.disconnect(_on_character_changed)
	if EventBus.game_mode_changed.is_connected(_on_game_mode_changed):
		EventBus.game_mode_changed.disconnect(_on_game_mode_changed)

func _on_enemy_damaged(enemy: Node2D, _amount: int, _current_hp: int) -> void:
	if not _active or _step != 1:
		return
	if not (enemy is TrainingDummy):
		return
	_dummy_hits += 1
	var ratio: float = clampf(float(_dummy_hits) / float(STEP2_HITS_TARGET), 0.0, 1.0)
	_set_progress(ratio, CyberUI.CYAN, "命中練功木樁：%d / %d 次" % [mini(_dummy_hits, STEP2_HITS_TARGET), STEP2_HITS_TARGET])
	if _dummy_hits >= STEP2_HITS_TARGET:
		_complete_current_step()

func _on_weapon_changed(_slot: int, _weapon_name: String, _element_name: String) -> void:
	if not _active or _step != 2:
		return
	_weapon_switched = true
	_switch_window_left = 1.25
	if _player_can_trigger_resonance():
		_set_progress(0.5, CyberUI.GOLD, "① 切換武器 ✓ → 1.2 秒內立刻開火觸發雙武結印！")
	else:
		_set_progress(0.5, CyberUI.AMBER, "① 切換武器 ✓（當前雙武含無相，可轉職或按 Tab 跳過）")

func _on_resonance_triggered(_seal_name: String) -> void:
	if not _active or _step != 2:
		return
	_set_progress(1.0, CyberUI.MINT, "雙武結印觸發成功 ✓")
	_complete_current_step()

func _on_player_dashed() -> void:
	if not _active or _step != 3:
		return
	_set_progress(1.0, CyberUI.MINT, "職業主動技施放完成 ✓")
	_complete_current_step()

func _on_graze_shield_restored() -> void:
	if not _active or _step != 4:
		return
	_set_progress(1.0, CyberUI.MINT, "護體金光回復成功 ✓")
	_complete_current_step()

func _on_talisman_pins_changed(count: int, _max_count: int) -> void:
	if not _active or _step != 5:
		return
	_pin_count = count
	var ratio: float = clampf(float(count) / 3.0, 0.0, 1.0)
	if count >= 3:
		_set_progress(ratio, CyberUI.GOLD, "高壓結界已成（%d/3），按 X 收陣引爆！" % count)
	elif count == 2:
		_set_progress(ratio, CyberUI.PURPLE, "已投 2/3 · 雷索截彈中（再投 1 枚成結界）")
	elif count == 1:
		_set_progress(ratio, CyberUI.PURPLE, "已投 1/3 · 增幅靈樞（按 F / 中鍵 續投）")
	else:
		_set_progress(ratio, CyberUI.PURPLE, "已投 0/3（瞄準木樁按 F / 中鍵 投釘）")

func _on_talisman_array_triggered(_form_name: String, _enemies_hit: int, _bullets_converted: int) -> void:
	if not _active or _step != 5:
		return
	_set_progress(1.0, CyberUI.MINT, "電子符陣收陣引爆成功 ✓")
	_complete_current_step()

func _on_character_changed(_class_id: String, _class_label: String) -> void:
	if not _active:
		return
	if _step == 2:
		_call_player_reset_cooldowns()
		if _player_can_trigger_resonance():
			_set_progress(0.0, CyberUI.GOLD, "① 按 Q / 右鍵 / 滾輪 切換武器，再立刻開火")
	elif _step == 4:
		# 換職會重設最大護盾，確保第 5 步仍保留 1 點缺口以供擦彈回盾。
		_ensure_shield_gap()
	elif _step == 6:
		_complete_current_step()

func _on_game_mode_changed(_mode: String) -> void:
	if not _active:
		return
	if _step == 6:
		_complete_current_step()

# ---------------------------------------------------------------------------
# 玩家狀態防呆輔助
# ---------------------------------------------------------------------------
func _call_player_reset_cooldowns() -> void:
	if _player != null and is_instance_valid(_player) and _player.has_method("reset_skill_and_resonance_cooldowns"):
		_player.call("reset_skill_and_resonance_cooldowns")

func _ensure_shield_gap() -> void:
	if _player == null or not is_instance_valid(_player):
		return
	if _player.shield < _player.max_shield:
		return
	var target: int = maxi(_player.max_shield - 1, 0)
	if _player.has_method("set_shield_silent"):
		_player.call("set_shield_silent", target)
	else:
		_player.shield = target
		EventBus.player_shield_changed.emit(_player.shield, _player.max_shield)

func _call_player_restore_vitals() -> void:
	if _player == null or not is_instance_valid(_player):
		return
	if _player.has_method("restore_full_vitals"):
		_player.call("restore_full_vitals")
	else:
		_player.heal(_player.max_hp)
		_player.refill_mp()

func _player_can_trigger_resonance() -> bool:
	if _player == null or not is_instance_valid(_player):
		return true
	if _player.slots.size() < 2:
		return false
	var first: WeaponData = _player.slots[0]
	var second: WeaponData = _player.slots[1]
	if first == null or second == null:
		return false
	if first.element == WeaponData.Element.NONE or second.element == WeaponData.Element.NONE:
		return false
	return first.element != second.element

func _refresh_tutorial_stand() -> void:
	if _tutorial_stand != null and is_instance_valid(_tutorial_stand):
		_tutorial_stand.refresh_status()

func _primary_dummy() -> Node2D:
	for dummy: TrainingDummy in _dummies:
		if dummy != null and is_instance_valid(dummy):
			return dummy
	if is_inside_tree():
		return get_tree().get_first_node_in_group("lobby_dummy") as Node2D
	return null

func _get_practice_origin() -> Vector2:
	var dummy: Node2D = _primary_dummy()
	if dummy != null:
		return dummy.global_position
	if _player != null and is_instance_valid(_player):
		return _player.global_position + Vector2(360.0, 0.0)
	return Vector2(2040.0, 620.0)

func _step7_guide_position() -> Vector2:
	if _portal != null and is_instance_valid(_portal):
		return _portal.global_position
	for stand: ClassStand in _stands:
		if stand != null and is_instance_valid(stand):
			return stand.global_position
	if _mode_stand != null and is_instance_valid(_mode_stand):
		return _mode_stand.global_position
	return Vector2.ZERO

func _is_welcome_open() -> bool:
	return _modal_layer != null and is_instance_valid(_modal_layer) and _modal_layer.visible

# ---------------------------------------------------------------------------
# UI 建構（歡迎彈窗＋右上任務追蹤卡＋中上橫幅）
# ---------------------------------------------------------------------------
func _ensure_built() -> void:
	if _ui_built:
		return
	_ui_built = true
	_build_welcome_modal()
	_build_hud_layer()
	_ensure_guide_overlay()

func _build_welcome_modal() -> void:
	_modal_layer = CanvasLayer.new()
	_modal_layer.name = "TutorialModalLayer"
	_modal_layer.layer = 24
	_modal_layer.process_mode = Node.PROCESS_MODE_ALWAYS
	_modal_layer.add_to_group("tutorial_modal")
	_modal_layer.visible = false
	add_child(_modal_layer)

	var root: Control = Control.new()
	root.name = "Root"
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_STOP
	root.theme = CyberUI.build_theme()
	_modal_layer.add_child(root)

	var dim: ColorRect = ColorRect.new()
	dim.color = Color(0.02, 0.024, 0.055, 0.84)
	dim.size = Vector2(1920.0, 1080.0)
	dim.mouse_filter = Control.MOUSE_FILTER_STOP
	root.add_child(dim)

	_modal_panel = CyberUI.add_panel(root, MODAL_RECT, CyberUI.CYAN, CyberUI.BG_VOID, 22.0, 12, true)
	_modal_panel.pivot_offset = MODAL_RECT.size * 0.5
	_modal_panel.mouse_filter = Control.MOUSE_FILTER_STOP

	CyberUI.make_pill(_modal_panel, "道觀實戰引導 · 7 步快速上手", CyberUI.GOLD,
		Vector2(384.0, 22.0), Vector2(280.0, 30.0), 17, true, CyberUI.mono_font())

	CyberUI.make_label(_modal_panel, "天機接引・入道教學", 44, CyberUI.GOLD,
		Vector2(0.0, 58.0), Vector2(MODAL_RECT.size.x, 56.0),
		HORIZONTAL_ALIGNMENT_CENTER, 10, CyberUI.title_font())

	CyberUI.make_label(_modal_panel, "CYBER TAOIST ONBOARDING  //  零傷害實戰演練，約 60 秒精通核心系統", 18, CyberUI.TEXT_DIM,
		Vector2(0.0, 114.0), Vector2(MODAL_RECT.size.x, 28.0),
		HORIZONTAL_ALIGNMENT_CENTER, 0, CyberUI.mono_font())

	CyberUI.add_divider(_modal_panel, Vector2(48.0, 150.0), MODAL_RECT.size.x - 96.0, CyberUI.CYAN)

	var list_card: Panel = CyberUI.add_panel(
		_modal_panel, Rect2(48.0, 166.0, MODAL_RECT.size.x - 96.0, 256.0),
		CyberUI.CYAN, CyberUI.BG_CARD, 12.0, 8, false)

	var overview_items: Array[Dictionary] = [
		{"num": "01", "title": "步法走位", "desc": "WASD / 方向鍵靈活閃避", "color": CyberUI.CYAN},
		{"num": "02", "title": "混合瞄準", "desc": "滑鼠指哪打哪 · J 鍵自動鎖敵", "color": CyberUI.CYAN},
		{"num": "03", "title": "雙武結印", "desc": "Q 切武 1.2s 內開火引爆法陣", "color": CyberUI.GOLD},
		{"num": "04", "title": "職業主動技", "desc": "Space / Shift 無敵幀與專屬大招", "color": CyberUI.GOLD},
		{"num": "05", "title": "擦彈回盾", "desc": "貼近敵彈充能，以彈養盾回金光", "color": CyberUI.MINT},
		{"num": "06", "title": "電子符陣", "desc": "F 投釘 ≥3 枚建結界，X 收陣引爆", "color": CyberUI.PURPLE},
		{"num": "07", "title": "道觀設施", "desc": "三清轉職台 · 模式切換台 · 傳送陣", "color": CyberUI.AMBER},
	]

	for i: int in range(overview_items.size()):
		var item: Dictionary = overview_items[i]
		var col: int = 0 if i < 4 else 1
		var row: int = i if i < 4 else (i - 4)
		var base_x: float = 20.0 + float(col) * 462.0
		var base_y: float = 20.0 + float(row) * 56.0
		var accent: Color = item["color"] as Color
		CyberUI.make_pill(list_card, String(item["num"]), accent,
			Vector2(base_x, base_y + 4.0), Vector2(42.0, 32.0), 16, true, CyberUI.mono_font())
		CyberUI.make_label(list_card, String(item["title"]), 19, accent.lightened(0.22),
			Vector2(base_x + 50.0, base_y), Vector2(108.0, 40.0), HORIZONTAL_ALIGNMENT_LEFT, 0, CyberUI.heading_font())
		CyberUI.make_label(list_card, String(item["desc"]), 16, CyberUI.TEXT_SOFT,
			Vector2(base_x + 166.0, base_y), Vector2(284.0, 40.0), HORIZONTAL_ALIGNMENT_LEFT)

	# 右下角補齊安全提示膠囊
	CyberUI.make_pill(list_card, "練習彈零傷害 · 隨時可按 Tab 跳過單步", CyberUI.CYAN,
		Vector2(482.0, 192.0), Vector2(450.0, 36.0), 17, false, CyberUI.mono_font())

	# 兩顆底部大按鈕
	_modal_start_btn = Button.new()
	_modal_start_btn.name = "StartTutorialButton"
	_modal_start_btn.text = "▸ 開始入道教學（約 60 秒）"
	_modal_start_btn.position = Vector2(48.0, 446.0)
	_modal_start_btn.size = Vector2(464.0, 74.0)
	_modal_start_btn.process_mode = Node.PROCESS_MODE_ALWAYS
	_modal_start_btn.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	CyberUI.style_button(_modal_start_btn, CyberUI.GOLD, 24, true)
	_modal_start_btn.add_theme_color_override("font_color", CyberUI.GOLD)
	_modal_start_btn.pressed.connect(_on_welcome_start_pressed)
	_modal_start_btn.mouse_entered.connect(_on_button_hover)
	_modal_panel.add_child(_modal_start_btn)

	_modal_skip_btn = Button.new()
	_modal_skip_btn.name = "SkipTutorialButton"
	_modal_skip_btn.text = "✕ 略過教學（可隨時於教學碑重啟）"
	_modal_skip_btn.position = Vector2(532.0, 446.0)
	_modal_skip_btn.size = Vector2(468.0, 74.0)
	_modal_skip_btn.process_mode = Node.PROCESS_MODE_ALWAYS
	_modal_skip_btn.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	CyberUI.style_button(_modal_skip_btn, CyberUI.TEXT_DIM, 19, true)
	_modal_skip_btn.add_theme_color_override("font_color", CyberUI.TEXT_SOFT)
	_modal_skip_btn.pressed.connect(_on_welcome_skip_pressed)
	_modal_skip_btn.mouse_entered.connect(_on_button_hover)
	_modal_panel.add_child(_modal_skip_btn)

	CyberUI.make_label(_modal_panel, "Enter 開始教學   ·   Esc 略過並自由探索道觀", 16, CyberUI.TEXT_DIM,
		Vector2(0.0, 526.0), Vector2(MODAL_RECT.size.x, 26.0), HORIZONTAL_ALIGNMENT_CENTER, 0, CyberUI.mono_font())

func _build_hud_layer() -> void:
	_hud_layer = CanvasLayer.new()
	_hud_layer.name = "TutorialHudLayer"
	_hud_layer.layer = 15
	_hud_layer.visible = true
	add_child(_hud_layer)

	var root: Control = Control.new()
	root.name = "Root"
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.theme = CyberUI.build_theme()
	_hud_layer.add_child(root)

	# 1. 右上任務追蹤卡（位於大廳右上 FPS y=20..56 下方）
	_tracker_panel = CyberUI.add_panel(root, TRACKER_RECT, CyberUI.CYAN, CyberUI.BG_PANEL, 16.0, 10, true)
	_tracker_panel.visible = false

	_step_pill = CyberUI.make_pill(_tracker_panel, "STEP 1 / 7", CyberUI.GOLD,
		Vector2(18.0, 14.0), Vector2(126.0, 28.0), 16, true, CyberUI.mono_font())

	_step_dots.clear()
	for i: int in range(TOTAL_STEPS):
		var dot: ColorRect = ColorRect.new()
		dot.position = Vector2(162.0 + float(i) * 44.0, 24.0)
		dot.size = Vector2(38.0, 8.0)
		dot.color = Color(0.26, 0.32, 0.46, 0.65)
		dot.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_tracker_panel.add_child(dot)
		_step_dots.append(dot)

	_step_title_label = CyberUI.make_label(_tracker_panel, STEP_TITLES[0], 26, CyberUI.CYAN.lightened(0.18),
		Vector2(18.0, 48.0), Vector2(452.0, 38.0), HORIZONTAL_ALIGNMENT_LEFT, 6, CyberUI.heading_font())

	CyberUI.add_divider(_tracker_panel, Vector2(18.0, 90.0), 452.0, CyberUI.CYAN)

	_step_desc_label = CyberUI.make_label(_tracker_panel, STEP_DESCS[0], 18, CyberUI.TEXT_SOFT,
		Vector2(18.0, 98.0), Vector2(452.0, 74.0), HORIZONTAL_ALIGNMENT_LEFT)
	_step_desc_label.autowrap_mode = TextServer.AUTOWRAP_ARBITRARY
	_step_desc_label.vertical_alignment = VERTICAL_ALIGNMENT_TOP

	# 高亮按鍵指令箱
	var key_box: Panel = Panel.new()
	key_box.position = Vector2(18.0, 176.0)
	key_box.size = Vector2(452.0, 44.0)
	key_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	key_box.add_theme_stylebox_override("panel",
		CyberUI.make_panel_style(CyberUI.GOLD, Color(0.14, 0.11, 0.04, 0.78), 1, 6, 8))
	_tracker_panel.add_child(key_box)

	_key_hint_label = CyberUI.make_label(key_box, STEP_KEY_HINTS[0], 16, CyberUI.GOLD,
		Vector2(10.0, 0.0), Vector2(432.0, 44.0), HORIZONTAL_ALIGNMENT_CENTER, 0, CyberUI.mono_font())

	# 即時進度條與狀態文字
	_progress_bar = CyberUI.create_bar(_tracker_panel, Vector2(18.0, 230.0), Vector2(452.0, 16.0), CyberUI.CYAN, true)
	CyberUI.set_bar_ratio(_progress_bar, 0.0)

	_status_label = CyberUI.make_label(_tracker_panel, "", 17, CyberUI.TEXT,
		Vector2(18.0, 252.0), Vector2(452.0, 30.0), HORIZONTAL_ALIGNMENT_LEFT, 0, CyberUI.mono_font())

	CyberUI.add_divider(_tracker_panel, Vector2(18.0, 288.0), 452.0, Color(CyberUI.CYAN.r, CyberUI.CYAN.g, CyberUI.CYAN.b, 0.55))

	# 底部兩顆小型賽博按鈕
	_skip_step_btn = _make_compact_button(_tracker_panel, "跳過本步 [Tab]", CyberUI.CYAN, CyberUI.TEXT,
		Vector2(18.0, 298.0), Vector2(242.0, 42.0), _on_skip_step_pressed)
	_stop_btn = _make_compact_button(_tracker_panel, "結束教學", CyberUI.CRIMSON, Color("#FF9BB0"),
		Vector2(274.0, 298.0), Vector2(196.0, 42.0), _on_stop_pressed)

	# 2. 中上步驟完成／結業橫幅（避開左側大廳面板 x=24..584、上方提示條 y=24..82 與右側任務卡 x=1408..1896）
	_banner_panel = CyberUI.add_panel(root, BANNER_RECT, CyberUI.GOLD, Color(0.05, 0.055, 0.11, 0.92), 16.0, 10, true)
	_banner_panel.visible = false

	_banner_label = CyberUI.make_label(_banner_panel, "", 26, CyberUI.GOLD,
		Vector2(20.0, 8.0), Vector2(BANNER_RECT.size.x - 40.0, BANNER_RECT.size.y - 16.0),
		HORIZONTAL_ALIGNMENT_CENTER, 8, CyberUI.title_font())

func _make_compact_button(parent: Node, text: String, accent: Color, font_color: Color,
		pos: Vector2, btn_size: Vector2, handler: Callable) -> Button:
	var btn: Button = Button.new()
	btn.text = text
	btn.position = pos
	btn.size = btn_size
	btn.focus_mode = Control.FOCUS_NONE
	btn.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	CyberUI.style_button(btn, accent, 17, true)
	btn.add_theme_color_override("font_color", font_color)
	for state_name: String in ["normal", "hover", "pressed", "focus"]:
		var sb: StyleBoxFlat = btn.get_theme_stylebox(state_name) as StyleBoxFlat
		if sb != null:
			sb.content_margin_left = 12.0
			sb.content_margin_right = 12.0
			sb.content_margin_top = 4.0
			sb.content_margin_bottom = 4.0
	btn.pressed.connect(handler)
	btn.mouse_entered.connect(_on_button_hover)
	parent.add_child(btn)
	return btn

func _ensure_guide_overlay() -> void:
	if _lobby == null or not is_instance_valid(_lobby):
		return
	if _guide_overlay != null and is_instance_valid(_guide_overlay):
		_guide_overlay.player = _player
		return
	_guide_overlay = _GuideOverlay.new()
	_guide_overlay.name = "TutorialGuideOverlay"
	_guide_overlay.player = _player
	_lobby.add_child(_guide_overlay)

func _set_guide_target(enabled: bool, world_pos: Vector2, accent: Color) -> void:
	_ensure_guide_overlay()
	if _guide_overlay == null or not is_instance_valid(_guide_overlay):
		return
	_guide_overlay.player = _player
	_guide_overlay.set_target(enabled, world_pos, accent)

func _refresh_tracker_header() -> void:
	if _step_pill != null:
		CyberUI.update_pill(_step_pill, "STEP %d / %d" % [_step + 1, TOTAL_STEPS], CyberUI.GOLD, true)
	for i: int in range(_step_dots.size()):
		if i < _step:
			_step_dots[i].color = CyberUI.MINT
		elif i == _step:
			_step_dots[i].color = CyberUI.GOLD
		else:
			_step_dots[i].color = Color(0.26, 0.32, 0.46, 0.65)
	if _step_title_label != null:
		_step_title_label.text = STEP_TITLES[_step]
	if _step_desc_label != null:
		_step_desc_label.text = STEP_DESCS[_step]
	if _key_hint_label != null:
		_key_hint_label.text = STEP_KEY_HINTS[_step]

func _set_progress(ratio: float, bar_color: Color, status_text: String) -> void:
	CyberUI.set_bar_ratio(_progress_bar, ratio, bar_color)
	if _status_label != null:
		_status_label.text = status_text

func _show_banner(text: String, accent: Color, hold_sec: float) -> void:
	if _banner_panel == null or _banner_label == null:
		return
	if _banner_tween != null and _banner_tween.is_valid():
		_banner_tween.kill()
	_banner_panel.add_theme_stylebox_override("panel",
		CyberUI.make_panel_style(accent, Color(0.05, 0.055, 0.11, 0.94), 2, 10, 18))
	_banner_label.text = text
	_banner_label.add_theme_color_override("font_color", accent.lightened(0.15))
	_banner_panel.visible = true
	_banner_panel.modulate.a = 0.0
	_banner_tween = create_tween()
	_banner_tween.tween_property(_banner_panel, "modulate:a", 1.0, 0.16)
	_banner_tween.tween_interval(hold_sec)
	_banner_tween.tween_property(_banner_panel, "modulate:a", 0.0, 0.42)
	_banner_tween.tween_callback(func() -> void:
		if _banner_panel != null and is_instance_valid(_banner_panel):
			_banner_panel.visible = false
	)

func _hide_banner_immediate() -> void:
	if _banner_tween != null and _banner_tween.is_valid():
		_banner_tween.kill()
	_banner_tween = null
	if _banner_panel != null and is_instance_valid(_banner_panel):
		_banner_panel.visible = false
		_banner_panel.modulate.a = 1.0

# ---------------------------------------------------------------------------
# 按鈕事件
# ---------------------------------------------------------------------------
func _on_welcome_start_pressed() -> void:
	start_tutorial()

func _on_welcome_skip_pressed() -> void:
	if _modal_layer != null:
		_modal_layer.visible = false
	if get_tree() != null:
		get_tree().paused = false
	SettingsManager.set_tutorial_completed(true)
	_refresh_tutorial_stand()
	if AudioManager.has_sfx("orb"):
		AudioManager.play_sfx("orb", 0.95, -6.0)
	tutorial_finished.emit(false)

func _on_skip_step_pressed() -> void:
	skip_step()

func _on_stop_pressed() -> void:
	if AudioManager.has_sfx("orb"):
		AudioManager.play_sfx("orb", 0.9, -6.0)
	stop_tutorial(false)

func _on_button_hover() -> void:
	if AudioManager.has_sfx("orb"):
		AudioManager.play_sfx("orb", 1.2, -10.0)

# ---------------------------------------------------------------------------
# 內部輕量世界導引指針（掛在 _lobby 下，z_index = 45）
# ---------------------------------------------------------------------------
class _GuideOverlay extends Node2D:
	const ARROW_MIN_DIST: float = 160.0

	var player: Node2D = null
	var target_pos: Vector2 = Vector2.ZERO
	var active: bool = false
	var accent: Color = CyberUI.GOLD
	var _time: float = 0.0

	func _ready() -> void:
		z_index = 45

	func set_target(enabled: bool, pos: Vector2, color: Color) -> void:
		active = enabled
		target_pos = pos
		accent = color
		visible = enabled
		queue_redraw()

	func _process(delta: float) -> void:
		if not active:
			return
		_time += delta
		queue_redraw()

	func _draw() -> void:
		if not active:
			return
		var local_target: Vector2 = to_local(target_pos)
		var pulse: float = 0.5 + 0.5 * sin(_time * 4.5)
		var outer_r: float = 78.0 + pulse * 16.0
		var inner_r: float = 54.0 + pulse * 6.0

		# 目標處脈動霓虹外環與旋轉弧線
		draw_arc(local_target, outer_r, 0.0, TAU, 40,
			Color(accent.r, accent.g, accent.b, 0.42 + 0.38 * pulse), 4.0, true)
		draw_arc(local_target, inner_r, _time * 1.8, _time * 1.8 + PI * 1.35, 28,
			Color(CyberUI.CYAN.r, CyberUI.CYAN.g, CyberUI.CYAN.b, 0.85), 3.0, true)

		# 四向聚焦刻度線
		for i: int in range(4):
			var a: float = _time * 0.85 + float(i) * PI * 0.5
			var radial: Vector2 = Vector2(cos(a), sin(a))
			draw_line(
				local_target + radial * (outer_r + 14.0),
				local_target + radial * (outer_r + 2.0),
				accent, 3.0, true)

		# 玩家腳邊朝向目標的方向指針（距離 > 160 px 時顯示）
		if player == null or not is_instance_valid(player):
			return
		var local_player: Vector2 = to_local(player.global_position)
		var to_target: Vector2 = local_target - local_player
		var dist: float = to_target.length()
		if dist <= ARROW_MIN_DIST:
			return
		var dir: Vector2 = to_target / dist
		var perp: Vector2 = Vector2(-dir.y, dir.x)
		var base: Vector2 = local_player + dir * (74.0 + pulse * 10.0)
		var tip: Vector2 = base + dir * 28.0
		var wing_l: Vector2 = base - dir * 8.0 + perp * 16.0
		var wing_r: Vector2 = base - dir * 8.0 - perp * 16.0
		var arrow_pts: PackedVector2Array = PackedVector2Array([tip, wing_l, base, wing_r])
		draw_colored_polygon(arrow_pts, Color(accent.r, accent.g, accent.b, 0.92))
		draw_polyline(PackedVector2Array([tip, wing_l, base, wing_r, tip]), Color.WHITE, 2.0, true)
