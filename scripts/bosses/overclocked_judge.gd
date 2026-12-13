class_name OverclockedJudge
extends EnemyBase
## Phase 11.5：第 7 層終局 Boss「天道核心・超頻崔珏」（7 層三幕征途的最終決戰）。
##
## 契嚴守 Boss 契約（沿用 `EnemyBase` 的 `CharacterBody2D` 基底）：
##   - `collision_layer = 4`（Enemy）、`collision_mask = 3`（World | Player）、群組 `"enemies"`（由基底處理）
##   - 發出 `EventBus.boss_spawned` / `boss_hp_changed` / `boss_defeated` / `enemy_damaged` / `enemy_died`
## 基礎血量 680：第 7 層倍率 `(1.0 + 0.15 * 6) * 1.6 = 3.04×` → 實際終局約 2067 HP，
## 對抗雙紅裝＋滿編 5 卦的玩家剛好具史詩感又不拖沓（由 `DungeonGenerator` 呼叫 `scale_stats()` 縮放）。
##
## 三套標誌性攻擊輪替：
##   1. 碰牆爆裂十字彈：大型金紅爆破彈，撞牆後分裂為上下左右 4 方向高速十字彈。
##   2. 超頻雙線雷射：紅線預警後同時發射兩道高傷光束（可被 `DataPillar` 掩體阻擋）。
##   3. 環形審判彈幕 ＋ 場中延遲召喚 1 枚過載電池桶（場上最多 4 枚）。
## 半血進入二階段狂暴：外觀熾紅脈動、攻速 ×0.75（間隔）、震屏咆哮。

signal defeated

enum State { IDLE, CROSS, LASER_WARN, LASER_FIRE, RING, RECOVER }

const BOSS_NAME: String = "天道核心・超頻崔珏"
const BODY_SIZE: float = 120.0
const RING_RADIUS: float = 92.0

const ATTACK_INTERVAL: float = 1.8
const ENRAGE_RATIO: float = 0.5
const ENRAGE_INTERVAL_SCALE: float = 0.75
const KEEP_DISTANCE: float = 300.0

const CROSS_SPEED: float = 330.0
const CROSS_DAMAGE: int = 2
const CROSS_COUNT: int = 3

const LASER_WARN_TIME: float = 0.9
const LASER_FIRE_TIME: float = 0.28
const LASER_DAMAGE: int = 2
const LASER_LENGTH: float = 1600.0
const LASER_WIDTH: float = 16.0

const RING_BULLETS: int = 18
const RING_SPEED: float = 250.0
const RING_DAMAGE: int = 1
const MAX_BARRELS: int = 4

const COLOR_GOLD: Color = Color("#FFC94A")
const COLOR_RED: Color = Color("#FF2244")
const COLOR_DARK: Color = Color("#2A0A14")
const COLOR_ENERGY: Color = Color("#FFE600")

const BULLET_SCENE: PackedScene = preload("res://scenes/weapons/EnemyBullet.tscn")

var _state: State = State.IDLE
var _state_time: float = 0.0
var _attack_cd: float = 1.4
var _attack_index: int = 0
var _laser_dirs: Array[Vector2] = []
var _enraged: bool = false

var _ring: Line2D
var _core: Polygon2D
var _warn_lines: Array[Line2D] = []
var _beams: Array[Line2D] = []

func _configure_stats() -> void:
	max_hp = 680
	move_speed = 82.0
	mp_orb_chance = 0.0
	coin_chance = 0.0
	coin_value = 0

func display_name() -> String:
	return BOSS_NAME

func _build_look() -> void:
	_build_shape()

	_ring = Line2D.new()
	_ring.points = _circle_points(RING_RADIUS, 44)
	_ring.width = 7.0
	_ring.default_color = Color(COLOR_GOLD.r, COLOR_GOLD.g, COLOR_GOLD.b, 0.8)
	_visual.add_child(_ring)
	for i: int in range(12):
		var angle: float = TAU * float(i) / 12.0
		var tick: Line2D = Line2D.new()
		tick.points = PackedVector2Array([
			Vector2(cos(angle), sin(angle)) * (RING_RADIUS - 18.0),
			Vector2(cos(angle), sin(angle)) * (RING_RADIUS + 18.0),
		])
		tick.width = 4.0
		tick.default_color = Color(COLOR_RED.r, COLOR_RED.g, COLOR_RED.b, 0.85)
		_ring.add_child(tick)

	var half: float = BODY_SIZE * 0.5
	var armor: Polygon2D = Polygon2D.new()
	armor.polygon = PackedVector2Array([
		Vector2(0.0, -half),
		Vector2(half * 0.88, -half * 0.5),
		Vector2(half * 0.88, half * 0.5),
		Vector2(0.0, half),
		Vector2(-half * 0.88, half * 0.5),
		Vector2(-half * 0.88, -half * 0.5),
	])
	armor.color = COLOR_DARK
	_visual.add_child(armor)

	for side: float in [-1.0, 1.0]:
		var plate: Polygon2D = Polygon2D.new()
		plate.polygon = PackedVector2Array([
			Vector2(side * 24.0, -half * 0.74),
			Vector2(side * half * 0.82, -half * 0.36),
			Vector2(side * half * 0.82, half * 0.44),
			Vector2(side * 24.0, half * 0.74),
		])
		plate.color = COLOR_GOLD
		_visual.add_child(plate)

	_core = Polygon2D.new()
	_core.polygon = PackedVector2Array([
		Vector2(0.0, -22.0), Vector2(22.0, 0.0),
		Vector2(0.0, 22.0), Vector2(-22.0, 0.0),
	])
	_core.color = COLOR_ENERGY
	_visual.add_child(_core)

	var frame: Line2D = Line2D.new()
	var frame_points: PackedVector2Array = PackedVector2Array()
	for i: int in range(7):
		var angle: float = TAU * float(i) / 6.0 - PI * 0.5
		frame_points.append(Vector2(cos(angle), sin(angle)) * half)
	frame.points = frame_points
	frame.width = 6.0
	frame.default_color = COLOR_RED
	_visual.add_child(frame)

	for i: int in range(2):
		var warn_line: Line2D = Line2D.new()
		warn_line.points = PackedVector2Array([Vector2.ZERO, Vector2(LASER_LENGTH, 0.0)])
		warn_line.width = 4.0
		warn_line.default_color = Color(1.0, 0.2, 0.28, 0.85)
		warn_line.visible = false
		add_child(warn_line)
		_warn_lines.append(warn_line)

		var beam: Line2D = Line2D.new()
		beam.points = PackedVector2Array([Vector2.ZERO, Vector2(LASER_LENGTH, 0.0)])
		beam.width = LASER_WIDTH
		beam.default_color = COLOR_RED
		beam.visible = false
		beam.z_index = 30
		add_child(beam)
		_beams.append(beam)

func _build_shape() -> void:
	var shape: CollisionShape2D = CollisionShape2D.new()
	var rect: RectangleShape2D = RectangleShape2D.new()
	rect.size = Vector2(BODY_SIZE, BODY_SIZE)
	shape.shape = rect
	add_child(shape)

# ---------------------------------------------------------------------------
# 受擊 / 死亡（Boss 契約）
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
	for line: Line2D in _warn_lines:
		if is_instance_valid(line):
			line.visible = false
	for beam: Line2D in _beams:
		if is_instance_valid(beam):
			beam.visible = false

	# 清空場上所有敵彈（Boss 死亡契約）。
	for node: Node in get_tree().get_nodes_in_group("enemy_bullets"):
		if is_instance_valid(node):
			node.queue_free()

	EventBus.screen_shake_requested.emit(34.0)
	AudioManager.play_sfx("boss_defeat", 1.0)
	EventBus.boss_hp_changed.emit(0, max_hp)
	EventBus.enemy_died.emit(self, global_position)
	EventBus.boss_defeated.emit()
	defeated.emit()
	queue_free()

# ---------------------------------------------------------------------------
# 狀態機：十字 → 雙線雷射 → 環形審判（循環）
# ---------------------------------------------------------------------------
func _ai_process(delta: float) -> void:
	_state_time += delta
	if not _enraged and hp_ratio() < ENRAGE_RATIO:
		_enrage()

	match _state:
		State.IDLE:
			_tick_idle(delta)
		State.CROSS:
			_tick_cross(delta)
		State.LASER_WARN:
			_tick_laser_warn(delta)
		State.LASER_FIRE:
			_tick_laser_fire(delta)
		State.RING:
			_tick_ring(delta)
		State.RECOVER:
			_tick_recover(delta)

func _interval() -> float:
	return ATTACK_INTERVAL * (ENRAGE_INTERVAL_SCALE if _enraged else 1.0)

func _enter(next_state: State) -> void:
	_state = next_state
	_state_time = 0.0

func _tick_idle(delta: float) -> void:
	var target: Node2D = _get_player()
	if target != null:
		var to_target: Vector2 = target.global_position - global_position
		if to_target.length() > KEEP_DISTANCE:
			_move(to_target.normalized() * move_speed, delta)
		else:
			_move(to_target.normalized().orthogonal() * move_speed * 0.65, delta)
	else:
		_brake(delta)

	_attack_cd -= delta
	if _attack_cd > 0.0:
		return
	match _attack_index:
		0:
			_attack_index = 1
			_fire_cross()
			_enter(State.CROSS)
		1:
			_attack_index = 2
			_lock_laser_directions()
			AudioManager.play_sfx("laser_warn", 1.0)
			_enter(State.LASER_WARN)
		_:
			_attack_index = 0
			_fire_ring()
			_enter(State.RING)

func _tick_cross(delta: float) -> void:
	_brake(delta)
	if _state_time >= 0.5:
		_attack_cd = _interval()
		_enter(State.RECOVER)

func _tick_laser_warn(delta: float) -> void:
	_brake(delta)
	for line: Line2D in _warn_lines:
		line.visible = true
		line.modulate.a = 0.35 + 0.65 * absf(sin(_state_time * 12.0))
	if _state_time >= LASER_WARN_TIME:
		for line: Line2D in _warn_lines:
			line.visible = false
		_fire_lasers()
		_enter(State.LASER_FIRE)

func _tick_laser_fire(delta: float) -> void:
	_brake(delta)
	if _state_time >= LASER_FIRE_TIME:
		for beam: Line2D in _beams:
			beam.visible = false
		_attack_cd = _interval()
		_enter(State.RECOVER)

func _tick_ring(delta: float) -> void:
	_brake(delta)
	if _state_time >= 0.6:
		_attack_cd = _interval()
		_enter(State.RECOVER)

func _tick_recover(delta: float) -> void:
	_brake(delta)
	if _state_time >= 0.4:
		_enter(State.IDLE)

# ---------------------------------------------------------------------------
# 招式
# ---------------------------------------------------------------------------
## 碰牆爆裂十字彈：大型金紅爆破彈（撞牆分裂 4 方向高速十字彈）。
func _fire_cross() -> void:
	var root: Node = _effects_root()
	if root == null:
		return
	var target: Node2D = _get_player()
	var base_angle: float = 0.0
	if target != null:
		base_angle = (target.global_position - global_position).angle()
	for i: int in range(CROSS_COUNT):
		var offset: float = deg_to_rad(-12.0 + 12.0 * float(i))
		var bullet: Node2D = BULLET_SCENE.instantiate() as Node2D
		bullet.call("configure", base_angle + offset, CROSS_SPEED, CROSS_DAMAGE)
		bullet.set("split_cross_on_wall", true)
		bullet.set("color", Color("#FFB000"))
		bullet.set("scale", Vector2(1.6, 1.6))
		root.add_child(bullet)
		bullet.global_position = global_position + Vector2.RIGHT.rotated(base_angle + offset) * (BODY_SIZE * 0.5 + 14.0)
	AudioManager.play_sfx("shotgun", 0.85, -4.0)
	EventBus.screen_shake_requested.emit(10.0)

## 超頻雙線雷射：鎖定玩家方向後左右各偏 8° 的兩道預警線。
func _lock_laser_directions() -> void:
	_laser_dirs.clear()
	var target: Node2D = _get_player()
	var base_angle: float = 0.0
	if target != null:
		base_angle = (target.global_position - global_position).angle()
	_laser_dirs.append(Vector2.RIGHT.rotated(base_angle - deg_to_rad(8.0)))
	_laser_dirs.append(Vector2.RIGHT.rotated(base_angle + deg_to_rad(8.0)))
	for i: int in range(_warn_lines.size()):
		_warn_lines[i].rotation = _laser_dirs[i].angle()

func _fire_lasers() -> void:
	AudioManager.play_sfx("laser", 0.75, 2.0)
	EventBus.screen_shake_requested.emit(16.0)
	var space: PhysicsDirectSpaceState2D = get_world_2d().direct_space_state
	for i: int in range(_beams.size()):
		var direction: Vector2 = _laser_dirs[i]
		var from: Vector2 = global_position
		var to: Vector2 = from + direction * LASER_LENGTH
		var params: PhysicsRayQueryParameters2D = PhysicsRayQueryParameters2D.create(from, to, 1 | 2)
		var hit: Dictionary = space.intersect_ray(params)
		var end_point: Vector2 = to
		if not hit.is_empty():
			end_point = hit.get("position", to)
			var collider: Object = hit.get("collider")
			if collider is Node and (collider as Node).is_in_group("player"):
				if (collider as Node).has_method("take_damage"):
					(collider as Node).call("take_damage", LASER_DAMAGE)
		var beam: Line2D = _beams[i]
		beam.points = PackedVector2Array([Vector2.ZERO, direction * from.distance_to(end_point)])
		beam.visible = true

## 環形審判彈幕 ＋ 場中延遲召喚 1 枚過載電池桶（上限 4）。
func _fire_ring() -> void:
	var root: Node = _effects_root()
	if root == null:
		return
	for i: int in range(RING_BULLETS):
		var angle: float = TAU * float(i) / float(RING_BULLETS)
		var bullet: Node2D = BULLET_SCENE.instantiate() as Node2D
		bullet.call("configure", angle, RING_SPEED, RING_DAMAGE)
		root.add_child(bullet)
		bullet.global_position = global_position + Vector2.RIGHT.rotated(angle) * (BODY_SIZE * 0.5 + 10.0)
	AudioManager.play_sfx("boss_roar", 1.1, -8.0)
	_after_spawn_barrel()

func _after_spawn_barrel() -> void:
	if get_tree() == null:
		return
	get_tree().create_timer(0.5).timeout.connect(_spawn_barrel)

func _spawn_barrel() -> void:
	if not is_inside_tree() or _dead:
		return
	var barrels: int = 0
	for node: Node in get_tree().get_nodes_in_group("explosives"):
		if node != null and is_instance_valid(node) and not node.is_queued_for_deletion():
			barrels += 1
	if barrels >= MAX_BARRELS:
		return
	var root: Node = _effects_root()
	if root == null:
		return
	var barrel: OverloadBarrel = OverloadBarrel.new()
	barrel.name = "JudgeBarrel"
	root.call_deferred("add_child", barrel)
	var offset: Vector2 = Vector2(randf_range(-320.0, 320.0), randf_range(-220.0, 220.0))
	barrel.set_deferred("global_position", global_position + offset)

# ---------------------------------------------------------------------------
# 半血狂暴
# ---------------------------------------------------------------------------
func _enrage() -> void:
	_enraged = true
	EventBus.screen_shake_requested.emit(28.0)
	AudioManager.play_sfx("boss_roar", 0.8, 4.0)
	var burst: Line2D = Line2D.new()
	burst.points = _circle_points(RING_RADIUS * 0.4, 32)
	burst.width = 16.0
	burst.default_color = Color(COLOR_RED.r, COLOR_RED.g, COLOR_RED.b, 0.9)
	burst.z_index = 150
	add_child(burst)
	var tween: Tween = burst.create_tween()
	tween.set_parallel(true)
	tween.tween_property(burst, "scale", Vector2.ONE * 3.6, 0.5)
	tween.tween_property(burst, "modulate:a", 0.0, 0.5)
	tween.set_parallel(false)
	tween.tween_callback(burst.queue_free)

func _refresh_look() -> void:
	if _ring != null:
		_ring.rotation += 0.025
		var t: float = 1.0 - hp_ratio()
		_ring.default_color = Color(
			lerpf(COLOR_GOLD.r, COLOR_RED.r, t),
			lerpf(COLOR_GOLD.g, COLOR_RED.g, t),
			lerpf(COLOR_GOLD.b, COLOR_RED.b, t),
			0.82
		)
	if _core != null:
		_core.color = COLOR_RED if _enraged else COLOR_ENERGY
		var pulse: float = 0.85 + 0.15 * sin(_state_time * 8.0 if _enraged else _state_time * 3.0)
		_core.modulate = Color(pulse, pulse, pulse)
	if _enraged:
		_visual.modulate = Color(1.2, 0.72, 0.74)
	else:
		_visual.modulate = Color.WHITE

func _circle_points(radius: float, segments: int) -> PackedVector2Array:
	var points: PackedVector2Array = PackedVector2Array()
	for i: int in range(segments + 1):
		var angle: float = TAU * float(i) / float(segments)
		points.append(Vector2(cos(angle), sin(angle)) * radius)
	return points

# --- 精靈圖：複用崔珏 64x64，套用超頻紅金著色 ---
func _sprite_key() -> String:
	return "bosses/boss_cuijue"

func _sprite_frame_size() -> Vector2i:
	return ArtLibrary.FRAME_64

func _sprite_scale() -> float:
	return ArtLibrary.SCALE_BOSS

func _setup_enemy_sprite() -> void:
	super._setup_enemy_sprite()
	if _sprite != null:
		_sprite.modulate = Color(1.25, 0.78, 0.72)
