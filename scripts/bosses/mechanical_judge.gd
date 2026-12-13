class_name MechanicalJudge
extends EnemyBase
## 關底 Boss「機械判官・崔珏」（Phase 6.1）— 每第 3 層的 Boss 房。
##
## 契約：`Layer 3 (Enemy)`、`mask = 3`（World + Player）、群組 `"enemies"`（由 `EnemyBase` 處理）。
## 體型 110 x 110、暗金 `#D4AF37` ＋ 判官紅 `#FF0033` 多邊形裝甲 ＋ 旋轉八卦光環。
##
## 三階段彈幕 AI：
##   1. 八卦轉輪（SPIN）：邊繞行邊發射 2 輪旋轉螺旋紅色符咒彈幕（Layer 5）。
##   2. 生死簿判官雷射（LASER）：先鎖定方向畫 1.0 秒細紅預警線，再發射高傷貫穿光束。
##   3. 半血狂暴（HP < 50%，整場一次）：全場震屏＋紅光爆發、間隔縮短 30%、召喚 2 隻故障紙人。
##
## 獎勵與開門由 `DungeonGenerator` 在 `boss_defeated` 後處理。

signal defeated

enum State { IDLE, SPIN, LASER_WARN, LASER_FIRE, RECOVER }

const BOSS_NAME: String = "機械判官・崔珏"
const BODY_SIZE: float = 110.0
const RING_RADIUS: float = 84.0

const SPIN_ROUNDS: int = 2
const SPIN_PER_ROUND: int = 12
const SPIN_INTERVAL: float = 0.09
const SPIN_STEP_DEG: float = 17.0
const SPIN_BULLET_SPEED: float = 260.0
const SPIN_BULLET_DAMAGE: int = 1

const LASER_WARN_TIME: float = 1.0
const LASER_FIRE_TIME: float = 0.25
const LASER_DAMAGE: int = 3
const LASER_LENGTH: float = 1500.0
const LASER_WIDTH: float = 18.0

const ATTACK_INTERVAL: float = 1.6
const ENRAGE_INTERVAL_SCALE: float = 0.7
const ENRAGE_RATIO: float = 0.5
const KEEP_DISTANCE: float = 260.0

const COLOR_GOLD: Color = Color("#D4AF37")
const COLOR_RED: Color = Color("#FF0033")
const COLOR_DARK: Color = Color("#2A1608")
const COLOR_WARN: Color = Color("#FF3355")

const BULLET_SCENE: PackedScene = preload("res://scenes/weapons/EnemyBullet.tscn")
const DOLL_SCENE: PackedScene = preload("res://scenes/enemies/GlitchPaperDoll.tscn")

var _boss_name: String = BOSS_NAME
var _color_gold: Color = COLOR_GOLD
var _color_red: Color = COLOR_RED
var _color_dark: Color = COLOR_DARK
var _base_tint: Color = Color.WHITE
var _core_idle_color: Color = Color("#FFE600")
var _core_enrage_color: Color = COLOR_WARN
var _spin_rounds: int = SPIN_ROUNDS
var _spin_per_round: int = SPIN_PER_ROUND
var _spin_step_deg: float = SPIN_STEP_DEG
var _spin_speed: float = SPIN_BULLET_SPEED
var _attack_interval: float = ATTACK_INTERVAL
var _laser_warn_time: float = LASER_WARN_TIME

var _state: State = State.IDLE
var _state_time: float = 0.0
var _attack_cd: float = 1.2
var _spin_index: int = 0
var _spin_angle: float = 0.0
var _spin_timer: float = 0.0
var _laser_dir: Vector2 = Vector2.LEFT
var _next_attack_spin: bool = true
var _enraged: bool = false

var _ring: Line2D
var _ring_ticks: Array[Line2D] = []
var _armor: Polygon2D = null
var _shoulder_plates: Array[Polygon2D] = []
var _brow: Polygon2D = null
var _core: Polygon2D
var _frame: Line2D = null
var _plates: Array[Polygon2D] = []
var _warn_line: Line2D
var _beam: Line2D

func _configure_stats() -> void:
	max_hp = 400
	move_speed = 72.0
	mp_orb_chance = 0.0
	coin_chance = 0.0
	coin_value = 0

func _build_look() -> void:
	_build_shape()

	# 八卦光環（旋轉）。
	_ring = Line2D.new()
	_ring.points = _circle_points(RING_RADIUS, 40)
	_ring.width = 6.0
	_ring.default_color = Color(_color_gold.r, _color_gold.g, _color_gold.b, 0.75)
	_visual.add_child(_ring)

	_ring_ticks.clear()
	for i: int in range(8):
		var a: float = TAU * float(i) / 8.0
		var tick: Line2D = Line2D.new()
		tick.points = PackedVector2Array([
			Vector2(cos(a), sin(a)) * (RING_RADIUS - 16.0),
			Vector2(cos(a), sin(a)) * (RING_RADIUS + 16.0),
		])
		tick.width = 4.0
		tick.default_color = Color(_color_red.r, _color_red.g, _color_red.b, 0.8)
		_ring.add_child(tick)
		_ring_ticks.append(tick)

	# 裝甲本體（六角）。
	var half: float = BODY_SIZE * 0.5
	_armor = Polygon2D.new()
	_armor.polygon = PackedVector2Array([
		Vector2(0.0, -half),
		Vector2(half * 0.86, -half * 0.5),
		Vector2(half * 0.86, half * 0.5),
		Vector2(0.0, half),
		Vector2(-half * 0.86, half * 0.5),
		Vector2(-half * 0.86, -half * 0.5),
	])
	_armor.color = _color_dark
	_visual.add_child(_armor)
	register_armor_plate(_armor, _color_dark)

	# 左右判官紅肩甲。
	_shoulder_plates.clear()
	for side: float in [-1.0, 1.0]:
		var plate: Polygon2D = Polygon2D.new()
		plate.polygon = PackedVector2Array([
			Vector2(side * 20.0, -half * 0.72),
			Vector2(side * half * 0.8, -half * 0.35),
			Vector2(side * half * 0.8, half * 0.42),
			Vector2(side * 20.0, half * 0.72),
		])
		plate.color = _color_gold
		_visual.add_child(plate)
		_shoulder_plates.append(plate)
		register_armor_plate(plate, _color_gold)

	# 判官紅「額印」與獨眼核心。
	_brow = Polygon2D.new()
	_brow.polygon = PackedVector2Array([
		Vector2(-26.0, -28.0),
		Vector2(26.0, -28.0),
		Vector2(0.0, 0.0),
	])
	_brow.color = _color_red
	_visual.add_child(_brow)

	_core = Polygon2D.new()
	_core.polygon = PackedVector2Array([
		Vector2(0.0, -18.0),
		Vector2(18.0, 0.0),
		Vector2(0.0, 18.0),
		Vector2(-18.0, 0.0),
	])
	_core.color = _core_idle_color
	_visual.add_child(_core)

	_frame = Line2D.new()
	_frame.points = PackedVector2Array()
	for i: int in range(7):
		var a: float = TAU * float(i) / 6.0 - PI * 0.5
		_frame.points.append(Vector2(cos(a), sin(a)) * half)
	_frame.width = 6.0
	_frame.default_color = _color_gold
	_visual.add_child(_frame)

	# 雷射預警線與光束（平時隱藏）。
	_warn_line = Line2D.new()
	_warn_line.points = PackedVector2Array([Vector2.ZERO, Vector2(LASER_LENGTH, 0.0)])
	_warn_line.width = 4.0
	_warn_line.default_color = Color(_core_enrage_color.r, _core_enrage_color.g, _core_enrage_color.b, 0.8)
	_warn_line.visible = false
	add_child(_warn_line)

	_beam = Line2D.new()
	_beam.points = PackedVector2Array([Vector2.ZERO, Vector2(LASER_LENGTH, 0.0)])
	_beam.width = LASER_WIDTH
	_beam.default_color = _color_red
	_beam.visible = false
	_beam.z_index = 30
	add_child(_beam)

func display_name() -> String:
	return _boss_name

## 套用大關主題 Boss 變體（可於 add_child 後呼叫，同步名稱、彈幕節奏與外觀色調）。
func apply_theme_variant(variant: Dictionary) -> void:
	if variant.is_empty():
		return
	if variant.has("boss_name") and String(variant["boss_name"]) != "":
		_boss_name = String(variant["boss_name"])
	elif variant.has("name") and String(variant["name"]) != "":
		_boss_name = String(variant["name"])

	var next_gold: Color = _read_variant_color(variant, PackedStringArray(["color_gold", "gold_color"]), _color_gold)
	var next_red: Color = _read_variant_color(variant, PackedStringArray(["color_red", "red_color"]), _color_red)
	var next_dark: Color = _read_variant_color(variant, PackedStringArray(["color_dark", "dark_color"]), _color_dark)
	var next_tint: Color = _read_variant_color(variant, PackedStringArray(["base_tint", "sprite_tint", "tint"]), _base_tint)

	if next_gold != _color_gold:
		_color_gold = next_gold
		_core_idle_color = _color_gold.lightened(0.25)
	if next_red != _color_red:
		_color_red = next_red
		_core_enrage_color = _color_red.lightened(0.15)
	_color_dark = next_dark
	_base_tint = next_tint
	_theme_tint = _base_tint

	if variant.has("spin_rounds"):
		_spin_rounds = maxi(int(variant["spin_rounds"]), 1)
	if variant.has("spin_per_round"):
		_spin_per_round = maxi(int(variant["spin_per_round"]), 1)
	if variant.has("spin_step_deg"):
		_spin_step_deg = float(variant["spin_step_deg"])
	if variant.has("spin_speed"):
		var s_speed: float = float(variant["spin_speed"])
		if s_speed > 0.0:
			_spin_speed = s_speed
	elif variant.has("spin_bullet_speed"):
		var sb_speed: float = float(variant["spin_bullet_speed"])
		if sb_speed > 0.0:
			_spin_speed = sb_speed
	if variant.has("attack_interval"):
		var interval: float = float(variant["attack_interval"])
		if interval > 0.0:
			_attack_interval = interval
	if variant.has("laser_warn_time"):
		var warn_t: float = float(variant["laser_warn_time"])
		if warn_t > 0.0:
			_laser_warn_time = warn_t
	if variant.has("hp_mult"):
		var hp_mult: float = float(variant["hp_mult"])
		if hp_mult > 0.0:
			max_hp = maxi(int(round(float(max_hp) * hp_mult)), 1)
			hp = maxi(int(round(float(hp) * hp_mult)), 1)
	if variant.has("speed_mult"):
		var speed_mult: float = float(variant["speed_mult"])
		if speed_mult > 0.0:
			_theme_speed_mult = speed_mult
			move_speed *= speed_mult

	_apply_variant_visuals()

func _read_variant_color(data: Dictionary, keys: PackedStringArray, fallback: Color) -> Color:
	for key: String in keys:
		if data.has(key):
			var value: Variant = data[key]
			if value is Color:
				return value as Color
			if value is String and String(value) != "":
				return Color(String(value))
	return fallback

func _apply_variant_visuals() -> void:
	if _ring != null:
		var t: float = 1.0 - hp_ratio()
		_ring.default_color = Color(
			lerpf(_color_gold.r, _color_red.r, t),
			lerpf(_color_gold.g, _color_red.g, t),
			lerpf(_color_gold.b, _color_red.b, t),
			0.75
		)
	var tick_color: Color = Color(_color_red.r, _color_red.g, _color_red.b, 0.8)
	for tick: Line2D in _ring_ticks:
		if tick != null:
			tick.default_color = tick_color
	if _armor != null:
		_armor.color = _color_dark
	for plate: Polygon2D in _shoulder_plates:
		if plate != null:
			plate.color = _color_gold
	if _brow != null:
		_brow.color = _color_red
	if _core != null:
		_core.color = _core_enrage_color if _enraged else _core_idle_color
	if _frame != null:
		_frame.default_color = _color_gold
	if _warn_line != null:
		_warn_line.default_color = Color(_core_enrage_color.r, _core_enrage_color.g, _core_enrage_color.b, 0.8)
	if _beam != null:
		_beam.default_color = _color_red
	if _sprite != null:
		_sprite.modulate = (_base_tint * Color(1.15, 0.85, 0.85)) if _enraged else _base_tint
	if _visual != null:
		_visual.modulate = Color.WHITE if _sprite != null else (Color(1.15, 0.85, 0.85) if _enraged else Color.WHITE)

func _build_shape() -> void:
	var shape: CollisionShape2D = CollisionShape2D.new()
	var rect: RectangleShape2D = RectangleShape2D.new()
	rect.size = Vector2(BODY_SIZE, BODY_SIZE)
	shape.shape = rect
	add_child(shape)

## 供外觀加權重（本體受擊會整體變暗，這裡只記錄以便狂暴時染色）。
func register_armor_plate(plate: Polygon2D, base_color: Color) -> void:
	if plate == null:
		return
	_plates.append(plate)
	_register_shell(plate, base_color)

# ---------------------------------------------------------------------------
# 受擊 / 死亡
# ---------------------------------------------------------------------------
func take_damage(amount: int, knockback_dir: Vector2 = Vector2.ZERO, knockback_force: float = 0.0) -> void:
	if _dead:
		return
	super.take_damage(amount, knockback_dir, knockback_force)
	if not _dead:
		EventBus.boss_hp_changed.emit(hp, max_hp)
		AudioManager.play_sfx("boss_hit", 0.9)

func _die() -> void:
	if _dead:
		return
	_dead = true
	set_physics_process(false)
	_warn_line.visible = false
	_beam.visible = false

	# 清空場上所有敵彈（契約要求）。
	for node: Node in get_tree().get_nodes_in_group("enemy_bullets"):
		if is_instance_valid(node):
			node.queue_free()

	EventBus.screen_shake_requested.emit(30.0)
	AudioManager.play_sfx("boss_defeat", 1.0)
	EventBus.boss_hp_changed.emit(0, max_hp)
	EventBus.enemy_died.emit(self, global_position)
	EventBus.boss_defeated.emit()
	defeated.emit()
	queue_free()

# ---------------------------------------------------------------------------
# 狀態機
# ---------------------------------------------------------------------------
func _ai_process(delta: float) -> void:
	_state_time += delta
	if not _enraged and hp_ratio() < ENRAGE_RATIO:
		_enrage()

	match _state:
		State.IDLE:
			_tick_idle(delta)
		State.SPIN:
			_tick_spin(delta)
		State.LASER_WARN:
			_tick_laser_warn(delta)
		State.LASER_FIRE:
			_tick_laser_fire(delta)
		State.RECOVER:
			_tick_recover(delta)

func _interval() -> float:
	return _attack_interval * (ENRAGE_INTERVAL_SCALE if _enraged else 1.0)

func _enter(next_state: State) -> void:
	_state = next_state
	_state_time = 0.0

func _tick_idle(delta: float) -> void:
	var target: Node2D = _get_player()
	if target != null:
		var to_target: Vector2 = target.global_position - global_position
		var dist: float = to_target.length()
		if dist > KEEP_DISTANCE:
			_move(to_target.normalized() * move_speed, delta)
		else:
			_move(to_target.normalized().orthogonal() * move_speed * 0.6, delta)

	_attack_cd -= delta
	if _attack_cd > 0.0:
		return

	if _next_attack_spin:
		_next_attack_spin = false
		_spin_index = 0
		_spin_angle = 0.0
		_spin_timer = 0.0
		AudioManager.play_sfx("boss_roar", 1.2, -6.0)
		_enter(State.SPIN)
	else:
		_next_attack_spin = true
		_lock_laser_direction()
		AudioManager.play_sfx("laser_warn", 1.0)
		_enter(State.LASER_WARN)

func _tick_spin(delta: float) -> void:
	var target: Node2D = _get_player()
	if target != null:
		_move((target.global_position - global_position).normalized().orthogonal() * move_speed * 0.5, delta)
	else:
		_brake(delta)

	_spin_timer -= delta
	if _spin_timer <= 0.0:
		_spin_timer = SPIN_INTERVAL
		_fire_spin_bullet()
		_spin_index += 1
		if _spin_index >= _spin_rounds * _spin_per_round:
			_attack_cd = _interval()
			_enter(State.RECOVER)

func _tick_laser_warn(delta: float) -> void:
	_brake(delta)
	_warn_line.visible = true
	_warn_line.rotation = _laser_dir.angle()
	_warn_line.modulate.a = 0.35 + 0.65 * absf(sin(_state_time * 12.0))
	if _state_time >= _laser_warn_time:
		_warn_line.visible = false
		_fire_laser()
		_enter(State.LASER_FIRE)

func _tick_laser_fire(delta: float) -> void:
	_brake(delta)
	if _state_time >= LASER_FIRE_TIME:
		_beam.visible = false
		_attack_cd = _interval()
		_enter(State.RECOVER)

func _tick_recover(delta: float) -> void:
	_brake(delta)
	if _state_time >= 0.45:
		_enter(State.IDLE)

# ---------------------------------------------------------------------------
# 招式
# ---------------------------------------------------------------------------
func _fire_spin_bullet() -> void:
	var root: Node = _effects_root()
	if root == null:
		return
	var round_index: int = _spin_index / _spin_per_round
	var angle: float = deg_to_rad(_spin_angle + float(round_index) * (360.0 / float(_spin_per_round)) * 0.5)
	var bullet: Node2D = BULLET_SCENE.instantiate() as Node2D
	bullet.call("configure", angle, _spin_speed, SPIN_BULLET_DAMAGE)
	root.add_child(bullet)
	bullet.global_position = global_position + Vector2.RIGHT.rotated(angle) * (BODY_SIZE * 0.5 + 12.0)
	_spin_angle += _spin_step_deg
	if _spin_index % 3 == 0:
		AudioManager.play_sfx("shot", 0.7, -8.0)

func _lock_laser_direction() -> void:
	var target: Node2D = _get_player()
	if target == null:
		_laser_dir = Vector2.LEFT
		return
	_laser_dir = (target.global_position - global_position).normalized()

func _fire_laser() -> void:
	AudioManager.play_sfx("laser", 0.8, 2.0)
	EventBus.screen_shake_requested.emit(18.0)

	# 命中判定：以實體射線查 World(1) + Player(2)，被牆擋住就不會打到玩家。
	var space: PhysicsDirectSpaceState2D = get_world_2d().direct_space_state
	var from: Vector2 = global_position
	var to: Vector2 = from + _laser_dir * LASER_LENGTH
	var params: PhysicsRayQueryParameters2D = PhysicsRayQueryParameters2D.create(from, to, 1 | 2)
	var hit: Dictionary = space.intersect_ray(params)
	var end_point: Vector2 = to
	if not hit.is_empty():
		var collider: Object = hit.get("collider")
		end_point = hit.get("position", to)
		if collider is Node and (collider as Node).is_in_group("player"):
			if (collider as Node).has_method("take_damage"):
				(collider as Node).call("take_damage", LASER_DAMAGE)

	_beam.points = PackedVector2Array([Vector2.ZERO, _laser_dir * from.distance_to(end_point)])
	_beam.rotation = 0.0
	_beam.visible = true

# ---------------------------------------------------------------------------
# 半血狂暴
# ---------------------------------------------------------------------------
func _enrage() -> void:
	_enraged = true
	EventBus.screen_shake_requested.emit(26.0)
	AudioManager.play_sfx("boss_roar", 0.8, 4.0)

	# 紅光爆發。
	var burst: Line2D = Line2D.new()
	burst.points = _circle_points(RING_RADIUS * 0.4, 32)
	burst.width = 14.0
	burst.default_color = Color(_color_red.r, _color_red.g, _color_red.b, 0.9)
	burst.z_index = 150
	add_child(burst)
	var tween: Tween = burst.create_tween()
	tween.set_parallel(true)
	tween.tween_property(burst, "scale", Vector2.ONE * 3.4, 0.45)
	tween.tween_property(burst, "modulate:a", 0.0, 0.45)
	tween.set_parallel(false)
	tween.tween_callback(burst.queue_free)

	# 召喚 2 隻故障紙人助陣。
	var root: Node = _effects_root()
	if root != null:
		for i: int in range(2):
			var doll: Node2D = DOLL_SCENE.instantiate() as Node2D
			root.add_child(doll)
			var offset: Vector2 = Vector2(-150.0 + float(i) * 300.0, 90.0)
			doll.global_position = global_position + offset

# ---------------------------------------------------------------------------
# 外觀更新
# ---------------------------------------------------------------------------
func _refresh_look() -> void:
	if _ring != null:
		_ring.rotation += 0.02
		var t: float = 1.0 - hp_ratio()
		_ring.default_color = Color(
			lerpf(_color_gold.r, _color_red.r, t),
			lerpf(_color_gold.g, _color_red.g, t),
			lerpf(_color_gold.b, _color_red.b, t),
			0.75
		)
	if _core != null:
		_core.color = _core_enrage_color if _enraged else _core_idle_color
	if _sprite != null:
		_sprite.modulate = (_base_tint * Color(1.15, 0.85, 0.85)) if _enraged else _base_tint
		if _visual != null:
			_visual.modulate = Color.WHITE
	elif _visual != null:
		_visual.modulate = Color(1.15, 0.85, 0.85) if _enraged else Color.WHITE

func _circle_points(radius: float, segments: int) -> PackedVector2Array:
	var points: PackedVector2Array = PackedVector2Array()
	for i: int in range(segments + 1):
		var a: float = TAU * float(i) / float(segments)
		points.append(Vector2(cos(a), sin(a)) * radius)
	return points

# --- Phase 7.2：像素精靈圖（64x64、idle 4 幀、scale 2.5）---
func _sprite_key() -> String:
	return "bosses/boss_cuijue"

func _sprite_frame_size() -> Vector2i:
	return ArtLibrary.FRAME_64

func _sprite_scale() -> float:
	return ArtLibrary.SCALE_BOSS
