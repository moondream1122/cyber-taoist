class_name CyberZombie
extends EnemyBase
## 賽博殭屍（Cyber Zombie）— Phase 3。
##
## 狀態機：IDLE → CHASE → CHARGE_TELEGRAPH → DASH → STUNNED
##   IDLE            ：緩慢漫遊，玩家進入 DETECT_RADIUS 後轉 CHASE。
##   CHASE           ：追向玩家；距離進入 CHARGE_RANGE 且冷卻結束時，鎖定方向進入蓄力。
##   CHARGE_TELEGRAPH：原地不動 0.5 秒，身體轉為明黃並閃爍預警，同時在地面畫出衝刺方向的虛線。
##   DASH            ：沿鎖定方向以 1200 px/s 直線衝撞，撞到玩家造成 2 點傷害、
##                     撞到 Layer 1 牆壁則進入 STUNNED（暈眩 1 秒）。
##   STUNNED         ：原地暈眩 1 秒（左右搖晃），結束後回到 CHASE 並進入衝刺冷卻。
##
## 預警線在蓄力開始時鎖定方向，因此玩家可從虛線判斷閃避方向（不臨時轉向，避免偷襲感）。
## 所有距離以原生 1080p 邏輯像素為單位（原 480x270 值 ×4）。

enum State { IDLE, CHASE, CHARGE_TELEGRAPH, DASH, STUNNED }

const DETECT_RADIUS: float = 464.0
const LOSE_RADIUS: float = 800.0
const CHARGE_RANGE: float = 400.0
const TELEGRAPH_TIME: float = 0.5
const DASH_SPEED: float = 1200.0
const DASH_TIME: float = 0.45
const STUN_TIME: float = 1.0
const DASH_COOLDOWN: float = 1.7
const DASH_DAMAGE: int = 2
## 命中半徑必須大於「玩家半寬 16 + 殭屍半寬 40 = 56」的身體接觸距離，
## 否則兩者會先被物理碰撞擋住、永遠達不到判定距離而撞空。
const HIT_RADIUS: float = 96.0
const ROAM_SPEED: float = 72.0
const ROAM_RETRY: float = 1.6
const HINT_LENGTH: float = 248.0

const COLOR_BODY: Color = Color("#3A0A18")
const COLOR_CORE: Color = Color("#FF0055")
const COLOR_EDGE: Color = Color("#FF7AA8")
const COLOR_EYE: Color = Color("#FFE600")
const COLOR_WARN: Color = Color("#FFE600")
const COLOR_DASH: Color = Color("#FF7AA8")
const COLOR_STUN: Color = Color("#6B5A7A")

var _state: State = State.IDLE
var _state_time: float = 0.0
var _dash_cd: float = 0.0
var _dash_dir: Vector2 = Vector2.RIGHT
var _hit_player: bool = false
var _roam_dir: Vector2 = Vector2.RIGHT
var _roam_timer: float = 0.0

var _core: Polygon2D
var _eye: Polygon2D
var _hint: Node2D

func _configure_stats() -> void:
	max_hp = 32
	move_speed = 184.0
	mp_orb_chance = 0.5
	coin_chance = 0.75
	coin_value = 1

func _build_look() -> void:
	_shell = _add_polygon(_rect_polygon(40.0, 36.0), COLOR_BODY)
	_register_shell(_shell, COLOR_BODY)
	_add_outline(_rect_polygon(40.0, 36.0), COLOR_EDGE, 4.0)

	# 兩條垂下的手臂（斷訊的賽博肢體）。
	_add_polygon(PackedVector2Array([
		Vector2(-40.0, -8.0), Vector2(-60.0, 8.0), Vector2(-60.0, 24.0), Vector2(-40.0, 28.0),
	]), COLOR_BODY)
	_add_polygon(PackedVector2Array([
		Vector2(40.0, -8.0), Vector2(60.0, 8.0), Vector2(60.0, 24.0), Vector2(40.0, 28.0),
	]), COLOR_BODY)

	# 頭部與單眼（故障的紅色瞳孔）。
	_add_polygon(_rect_polygon(20.0, 16.0), COLOR_BODY).position = Vector2(0.0, -48.0)
	_eye = _add_polygon(_rect_polygon(7.2, 7.2), COLOR_EYE)
	_eye.position = Vector2(0.0, -50.0)
	_core = _add_polygon(_rect_polygon(16.0, 12.0), COLOR_CORE)

	_build_dash_hint()

## 衝刺預警虛線：掛在 self（不隨 _visual 搖晃），依 _dash_dir 旋轉。
func _build_dash_hint() -> void:
	_hint = Node2D.new()
	_hint.name = "DashHint"
	_hint.visible = false
	add_child(_hint)
	var dashes: int = 5
	for i: int in range(dashes):
		var from_x: float = 48.0 + float(i) * (HINT_LENGTH / float(dashes))
		var to_x: float = from_x + HINT_LENGTH / float(dashes) * 0.55
		var dash: Line2D = Line2D.new()
		dash.points = PackedVector2Array([Vector2(from_x, 0.0), Vector2(to_x, 0.0)])
		dash.width = 8.0
		dash.default_color = Color(1.0, 0.9, 0.0, 0.75)
		_hint.add_child(dash)

# ---------------------------------------------------------------------------
# 狀態機
# ---------------------------------------------------------------------------
func _ai_process(delta: float) -> void:
	_state_time += delta
	_dash_cd = maxf(_dash_cd - delta, 0.0)
	var target: Node2D = _get_player()

	match _state:
		State.IDLE:
			_tick_idle(delta, target)
		State.CHASE:
			_tick_chase(delta, target)
		State.CHARGE_TELEGRAPH:
			_tick_telegraph(delta)
		State.DASH:
			_tick_dash(delta, target)
		State.STUNNED:
			_tick_stunned(delta)

func _enter(next_state: State) -> void:
	_state = next_state
	_state_time = 0.0

func _tick_idle(delta: float, target: Node2D) -> void:
	_roam_timer -= delta
	if _roam_timer <= 0.0:
		_roam_timer = ROAM_RETRY
		_roam_dir = Vector2.RIGHT.rotated(randf_range(0.0, TAU))
	_move(_roam_dir * ROAM_SPEED * minf(_theme_speed_mult, 1.15), delta)
	if target != null and _distance_to_player() <= DETECT_RADIUS:
		_enter(State.CHASE)

func _tick_chase(delta: float, target: Node2D) -> void:
	if target == null:
		_brake(delta)
		return
	var to_target: Vector2 = target.global_position - global_position
	var dist: float = to_target.length()
	if dist > LOSE_RADIUS:
		_enter(State.IDLE)
		return
	if dist <= CHARGE_RANGE and _dash_cd <= 0.0:
		_dash_dir = to_target.normalized()
		_hit_player = false
		_enter(State.CHARGE_TELEGRAPH)
		return
	_move(to_target.normalized() * move_speed, delta)

func _tick_telegraph(delta: float) -> void:
	_brake(delta)
	if _state_time >= TELEGRAPH_TIME:
		_hint.visible = false
		_enter(State.DASH)

func _tick_dash(delta: float, target: Node2D) -> void:
	# 衝刺速度套用主題移速倍率（上限 1.15 避免過快穿牆）。
	var dash_speed: float = DASH_SPEED * minf(_theme_speed_mult, 1.15)
	_move(_dash_dir * dash_speed, delta)

	# 撞牆 → 暈眩（Layer 1 判定）。
	if _wall_touch():
		EventBus.screen_shake_requested.emit(14.0)
		_hint.visible = false
		_enter(State.STUNNED)
		return

	# 撞到玩家 → 造成傷害並停下（避免穿身而過）。
	if not _hit_player and target != null:
		if global_position.distance_to(target.global_position) <= HIT_RADIUS:
			_hit_player = true
			if target.has_method("take_damage"):
				target.call("take_damage", DASH_DAMAGE)
			EventBus.screen_shake_requested.emit(18.0)
			_hint.visible = false
			_enter(State.STUNNED)
			return

	if _state_time >= DASH_TIME:
		_enter(State.CHASE)
		_dash_cd = DASH_COOLDOWN

func _tick_stunned(delta: float) -> void:
	_brake(delta)
	if _state_time >= STUN_TIME:
		_enter(State.CHASE)
		_dash_cd = DASH_COOLDOWN

# ---------------------------------------------------------------------------
# 外觀更新
# ---------------------------------------------------------------------------
func _refresh_look() -> void:
	if _shell == null:
		return
	var damaged: Color = _shell_color.lerp(Color("#12050B"), 1.0 - hp_ratio())

	match _state:
		State.CHARGE_TELEGRAPH:
			# 蓄力預警：明黃閃爍（頻率隨蓄力進度加快）。
			var pulse: float = 0.5 + 0.5 * sin(_state_time * 46.0)
			_shell.color = damaged.lerp(COLOR_WARN, 0.35 + 0.5 * pulse)
			_core.color = COLOR_WARN
			_eye.color = Color.WHITE
			_hint.visible = true
			_hint.rotation = _dash_dir.angle()
			_hint.modulate.a = 0.35 + 0.65 * pulse
			_visual.scale = Vector2.ONE * (1.0 + 0.08 * pulse)
		State.DASH:
			_shell.color = COLOR_DASH
			_core.color = Color.WHITE
			_eye.color = Color.WHITE
			_visual.scale = Vector2(1.12, 0.92)
		State.STUNNED:
			_shell.color = COLOR_STUN
			_core.color = COLOR_STUN.lightened(0.25)
			_eye.color = COLOR_STUN.lightened(0.5)
			_hint.visible = false
			# 暈眩：左右搖晃（星號般的暈頭轉向感）。
			_visual.rotation = sin(_state_time * 24.0) * 0.16
			_visual.scale = Vector2.ONE
		_:
			_shell.color = damaged
			_core.color = COLOR_CORE.lerp(Color("#5A0A22"), 1.0 - hp_ratio())
			_eye.color = COLOR_EYE
			_hint.visible = false
			_visual.rotation = 0.0
			_visual.scale = Vector2.ONE

func current_state_name() -> String:
	match _state:
		State.IDLE:
			return "IDLE"
		State.CHASE:
			return "CHASE"
		State.CHARGE_TELEGRAPH:
			return "CHARGE_TELEGRAPH"
		State.DASH:
			return "DASH"
		_:
			return "STUNNED"

# --- Phase 7.2：像素精靈圖 key ---
func _sprite_key() -> String:
	return "enemies/cyber_zombie"
