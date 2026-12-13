class_name WraithServer
extends EnemyBase
## 怨靈伺服器（Wraith Server）— Phase 3。
##
## 行為：高血量、移動緩慢的機櫃造型色塊敵人，會持續以極慢速度逼近玩家；
## 死亡瞬間向四周爆出 6 發環形子彈（Layer 5: EnemyBullet），懲罰貼身貪刀。
##
## 視覺：機櫃本體＋通風柵欄＋三顆狀態指示燈（隨血量轉紅）＋背後的紫色怨靈光環。
## 所有距離以原生 1080p 邏輯像素為單位（原 480x270 值 ×4）。

const STOP_DISTANCE: float = 224.0
const SWAY_SPEED: float = 0.9
const BURST_COUNT: int = 6
const BURST_SPEED: float = 248.0
const BURST_DAMAGE: int = 1
const BURST_SPAWN_RADIUS: float = 52.0
const BURST_RING_RADIUS: float = 104.0
const BULLET_SCENE: PackedScene = preload("res://scenes/weapons/EnemyBullet.tscn")

const COLOR_BODY: Color = Color("#1A1030")
const COLOR_PANEL: Color = Color("#2A1A4A")
const COLOR_TRIM: Color = Color("#B44BFF")
const COLOR_LIGHT_ON: Color = Color("#3CE8B8")
const COLOR_LIGHT_WARN: Color = Color("#FF0055")

var _panel: Polygon2D
var _lights: Array[Polygon2D] = []
var _aura: Line2D
var _vent_lines: Array[Line2D] = []
var _age: float = 0.0

func _configure_stats() -> void:
	max_hp = 64
	move_speed = 88.0
	mp_orb_chance = 0.85
	coin_chance = 0.9
	coin_value = 2

func _build_look() -> void:
	# 背後的怨靈光環（兩圈紫色）。
	_aura = Line2D.new()
	_aura.points = _circle_points(80.0, 22)
	_aura.width = 6.0
	_aura.default_color = Color(0.71, 0.29, 1.0, 0.45)
	_visual.add_child(_aura)

	var inner_aura: Line2D = Line2D.new()
	inner_aura.points = _circle_points(56.0, 18)
	inner_aura.width = 4.0
	inner_aura.default_color = Color(0.71, 0.29, 1.0, 0.22)
	_visual.add_child(inner_aura)

	# 機櫃本體（直立長方）。
	_panel = _add_polygon(_rect_polygon(44.0, 64.0), COLOR_BODY)
	_register_shell(_panel, COLOR_BODY)
	_add_outline(_rect_polygon(44.0, 64.0), COLOR_TRIM, 4.0)

	# 正面面板與通風柵欄。
	_add_polygon(_rect_polygon(32.0, 44.0), COLOR_PANEL).position = Vector2(0.0, 8.0)
	for i: int in range(4):
		var y: float = 20.0 - float(i) * 12.0
		var vent: Line2D = Line2D.new()
		vent.points = PackedVector2Array([Vector2(-24.0, y), Vector2(24.0, y)])
		vent.width = 4.0
		vent.default_color = Color(0.71, 0.29, 1.0, 0.6)
		_visual.add_child(vent)
		_vent_lines.append(vent)

	# 頂部三顆狀態指示燈。
	for i: int in range(3):
		var light: Polygon2D = _add_polygon(_rect_polygon(5.6, 5.6), COLOR_LIGHT_ON)
		light.position = Vector2(-20.0 + float(i) * 20.0, -48.0)
		_lights.append(light)

# ---------------------------------------------------------------------------
# AI：緩慢逼近
# ---------------------------------------------------------------------------
func _ai_process(delta: float) -> void:
	_age += delta
	var target: Node2D = _get_player()
	if target == null:
		_brake(delta)
		return
	var to_target: Vector2 = target.global_position - global_position
	var dist: float = to_target.length()
	if dist <= STOP_DISTANCE:
		# 貼到玩家身邊後改為極慢的水平飄移，避免完全僵住。
		_move(Vector2.RIGHT * sin(_age * SWAY_SPEED) * move_speed * 0.4, delta)
		return
	_move(to_target.normalized() * move_speed, delta)

# ---------------------------------------------------------------------------
# 死亡：環形彈幕
# ---------------------------------------------------------------------------
func _on_death_extra() -> void:
	var root: Node = _effects_root()
	if root == null:
		return
	var base_angle: float = randf_range(0.0, TAU)
	var count: int = BURST_COUNT + mini(_theme_extra_bullets, 4)
	var bullet_speed: float = BURST_SPEED * _theme_bullet_speed_mult
	var step: float = TAU / float(count)
	for i: int in range(count):
		var angle: float = base_angle + step * float(i)
		var bullet: Node2D = BULLET_SCENE.instantiate() as Node2D
		bullet.call("configure", angle, bullet_speed, BURST_DAMAGE)
		# 死亡回呼可能落在物理查詢沖刷期（body_entered / area_entered 鏈），
		# 同步 add_child() 會噴「Can't change this state while flushing queries」，
		# 故一律延遲掛載並延遲定位。
		var spawn_pos: Vector2 = global_position + Vector2.RIGHT.rotated(angle) * BURST_SPAWN_RADIUS
		root.call_deferred("add_child", bullet)
		bullet.set_deferred("global_position", spawn_pos)
	_spawn_burst_ring(root)
	EventBus.screen_shake_requested.emit(24.0)

## 死亡瞬間的擴散光環（純視覺，0.4 秒淡出）。
func _spawn_burst_ring(root: Node) -> void:
	var ring: Line2D = Line2D.new()
	ring.points = _circle_points(BURST_RING_RADIUS, 28)
	ring.width = 8.0
	ring.default_color = Color(0.71, 0.29, 1.0, 0.9)
	ring.z_index = 150
	root.add_child(ring)
	ring.global_position = global_position
	var tween: Tween = ring.create_tween()
	tween.set_parallel(true)
	tween.tween_property(ring, "scale", Vector2(2.4, 2.4), 0.4)
	tween.tween_property(ring, "modulate:a", 0.0, 0.4)
	tween.set_parallel(false)
	tween.tween_callback(ring.queue_free)

# ---------------------------------------------------------------------------
# 外觀更新
# ---------------------------------------------------------------------------
func _refresh_look() -> void:
	if _panel == null:
		return
	_panel.color = _shell_color.lerp(Color("#0E0818"), 1.0 - hp_ratio())

	# 血量越低，指示燈越紅、閃爍越快。
	var warn: float = 1.0 - hp_ratio()
	var blink: float = 0.5 + 0.5 * sin(_age * (3.0 + 10.0 * warn))
	var light_color: Color = COLOR_LIGHT_ON.lerp(COLOR_LIGHT_WARN, warn)
	light_color.a = 0.35 + 0.65 * blink
	for light: Polygon2D in _lights:
		light.color = light_color

	_aura.rotation = _age * 0.9
	_aura.default_color = Color(0.71, 0.29, 1.0, 0.25 + 0.3 * (1.0 - warn))

# --- Phase 7.2：像素精靈圖 key ---
func _sprite_key() -> String:
	return "enemies/wraith_server"
