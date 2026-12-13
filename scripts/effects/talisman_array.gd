class_name TalismanArray
extends Node2D
## 電子符釘連線成陣系統（御劍飛釘 × 高壓結界 × 引雷收陣）。
##
## 玩家遠距飛釘佈陣（最多 4 枚，超額自動替換最早一枚）：
##   1. 落地即刻觸發 68 px 衝擊震盪（傷害、微擊退、短定身、清彈回充能）。
##   2. 1+ 枚：高壓增幅信標（46 px 內或封閉陣內之玩家子彈自動增傷、提速、+1 穿透）。
##   3. 2+ 枚：高壓電網絆線（0.30s 持續電擊觸線敵人；0.16s 電容截斷敵彈回充能）。
##   4. 3–4 枚：賽博結界領域（陣內敵彈減速、0.60s 元素脈衝＋吸聚／感電連鎖、玩家站陣增幅）。
##   5. 按 `X` 引雷收陣：先轉化陣內敵彈增幅倍率 → 內爆聚怪高傷＋重定身 → 資源返還 → 元素終結技 → 八卦超頻自動留種。

const MAX_PINS: int = 4
const EDGE_HIT_PADDING: float = 64.0
const MIN_PIN_SEPARATION: float = 16.0
const PIN_MAX_AGE: float = 24.0

const BASE_DAMAGE: int = 56
const FOURTH_PIN_BONUS_DAMAGE: int = 14
const KNOCKBACK_FORCE: float = 340.0
const STUN_DURATION: float = 1.15
const MP_PER_BULLET: int = 3
const MP_PER_ENEMY: int = 6
const GRAZE_PER_BULLET: float = 0.18
const GRAZE_PER_ENEMY: float = 0.22

const OVERCLOCK_DAMAGE_MULT: float = 1.45
const OVERCLOCK_THUNDER_RADIUS: float = 260.0
const OVERCLOCK_THUNDER_DAMAGE: int = 32

const LANDING_BLAST_RADIUS: float = 68.0
const LANDING_BULLET_CLEAR_RADIUS: float = 60.0
const LANDING_DAMAGE: int = 14
const LANDING_KNOCKBACK: float = 200.0
const LANDING_STUN_DURATION: float = 0.30
const LANDING_GRAZE_PER_BULLET: float = 0.08

const OVERCHARGE_PIN_RADIUS: float = 46.0
const OVERCHARGE_DAMAGE_MULT: float = 1.35
const OVERCHARGE_SPEED_MULT: float = 1.20
const OVERCHARGE_EXTRA_PIERCE: int = 1

const WIRE_TICK_INTERVAL: float = 0.30
const WIRE_HIT_WIDTH: float = 24.0
const WIRE_BASE_DAMAGE: int = 10
const WIRE_SLICE_WIDTH: float = 16.0
const WIRE_SLICE_COOLDOWN: float = 0.16
const WIRE_GRAZE_PER_BULLET: float = 0.08

const DOMAIN_SLOW_INTERVAL: float = 0.06
const DOMAIN_SLOW_PADDING: float = 20.0
const DOMAIN_SLOW_DURATION: float = 0.18
const DOMAIN_PULSE_INTERVAL: float = 0.60
const DOMAIN_PULSE_PADDING: float = 24.0
const DOMAIN_BASE_DAMAGE: int = 10
const DOMAIN_FIRE_MULT: float = 1.35
const DOMAIN_THUNDER_STUN: float = 0.20
const DOMAIN_THUNDER_CHAIN_RANGE: float = 260.0
const DOMAIN_THUNDER_CHAIN_DAMAGE: int = 12
const DOMAIN_WIND_PULL_STEP: float = 36.0

const DETONATE_SUCTION_MAX: float = 72.0
const DETONATE_SCORCH_DURATION: float = 2.4
const DETONATE_SCORCH_INTERVAL: float = 0.40
const DETONATE_SCORCH_RADIUS: float = 150.0
const DETONATE_SCORCH_BASE_DAMAGE: int = 12
const DETONATE_CHAIN_RANGE: float = 380.0
const DETONATE_CHAIN_MAX_TARGETS: int = 3
const DETONATE_CHAIN_BASE_DAMAGE: int = 22
const DETONATE_WIND_HASTE_DURATION: float = 2.5

const COLOR_CYAN: Color = Color("#00F0FF")
const COLOR_GOLD: Color = Color("#FFE600")
const COLOR_PURPLE: Color = Color("#B44BFF")
const COLOR_MINT: Color = Color("#3CE8B8")
const COLOR_FIRE: Color = Color("#FF5A1F")
const COLOR_THUNDER: Color = Color("#B44BFF")
const COLOR_WIND: Color = Color("#3CE8B8")
const COLOR_NONE: Color = Color("#FFE600")

## 單枚符釘：{ "pos": Vector2, "node": Node2D, "ring": Line2D, "age": float, "element": int }
var _pins: Array[Dictionary] = []
var _link_line: Line2D
var _zone_poly: Polygon2D
var _pulse_time: float = 0.0

var _owner_player: Node2D = null
var _damage_mult: float = 1.0
var _overclock: bool = false
var _reflect_mult: float = 1.0

var _wire_tick_timer: float = 0.0
var _wire_slice_cd: float = 0.0
var _domain_slow_timer: float = 0.0
var _domain_pulse_timer: float = 0.0
var _domain_pulse_flash: float = 0.0


## 離火收陣後的持續焦土符紋（獨立節點自管理 _process，換層自動釋放）。
class _ScorchZone extends Node2D:
	var radius: float = 150.0
	var damage: int = 12
	var duration: float = 2.4
	var interval: float = 0.40

	var _elapsed: float = 0.0
	var _tick_timer: float = 0.0
	var _fill: Polygon2D = null
	var _ring: Line2D = null

	func _ready() -> void:
		z_index = 35
		var pts: PackedVector2Array = _make_circle(radius, 28)
		_fill = Polygon2D.new()
		_fill.polygon = pts
		_fill.color = Color(1.0, 0.35, 0.12, 0.22)
		add_child(_fill)

		_ring = Line2D.new()
		var closed: PackedVector2Array = pts.duplicate()
		closed.append(pts[0])
		_ring.points = closed
		_ring.width = 4.0
		_ring.default_color = Color(1.0, 0.52, 0.18, 0.85)
		add_child(_ring)

	func _process(delta: float) -> void:
		_elapsed += delta
		_tick_timer += delta
		if _ring != null:
			_ring.rotation += delta * 1.6
		var remain_ratio: float = clampf((duration - _elapsed) / maxf(duration, 0.01), 0.0, 1.0)
		modulate.a = clampf(remain_ratio * 2.0, 0.0, 1.0)

		while _tick_timer >= interval and _elapsed <= duration + 0.01:
			_tick_timer -= interval
			_pulse_damage()

		if _elapsed >= duration:
			queue_free()

	func _pulse_damage() -> void:
		var tree: SceneTree = get_tree()
		if tree == null:
			return
		for node: Node in tree.get_nodes_in_group("enemies"):
			var enemy: Node2D = node as Node2D
			if enemy == null or not is_instance_valid(enemy) or enemy.is_queued_for_deletion():
				continue
			if enemy.global_position.distance_to(global_position) <= radius:
				if enemy.has_method("take_damage"):
					var push: Vector2 = (enemy.global_position - global_position).normalized()
					if push.length() < 0.01:
						push = Vector2.RIGHT
					enemy.call("take_damage", damage, push, 50.0)
		if _fill != null:
			_fill.color.a = 0.36
			var tween: Tween = create_tween()
			tween.tween_property(_fill, "color:a", 0.16, minf(interval * 0.75, 0.28))

	func _make_circle(r: float, segments: int) -> PackedVector2Array:
		var pts: PackedVector2Array = PackedVector2Array()
		for i: int in range(segments):
			var a: float = TAU * float(i) / float(segments)
			pts.append(Vector2(cos(a), sin(a)) * r)
		return pts


func _ready() -> void:
	z_index = 40
	_zone_poly = Polygon2D.new()
	_zone_poly.color = Color(0.0, 0.94, 1.0, 0.12)
	_zone_poly.visible = false
	add_child(_zone_poly)

	_link_line = Line2D.new()
	_link_line.width = 4.0
	_link_line.default_color = COLOR_CYAN
	_link_line.joint_mode = Line2D.LINE_JOINT_ROUND
	_link_line.visible = false
	add_child(_link_line)

func _process(delta: float) -> void:
	_wire_slice_cd = maxf(_wire_slice_cd - delta, 0.0)
	_domain_pulse_flash = maxf(_domain_pulse_flash - delta * 3.8, 0.0)

	if _pins.is_empty():
		_wire_tick_timer = 0.0
		_domain_slow_timer = 0.0
		_domain_pulse_timer = 0.0
		return

	_pulse_time += delta
	var expired: bool = false
	for i: int in range(_pins.size() - 1, -1, -1):
		var pin: Dictionary = _pins[i]
		var age: float = float(pin["age"]) + delta
		pin["age"] = age
		var node: Node2D = pin["node"] as Node2D
		var ring: Line2D = pin["ring"] as Line2D
		if age >= PIN_MAX_AGE:
			if is_instance_valid(node):
				node.queue_free()
			_pins.remove_at(i)
			expired = true
			continue
		if is_instance_valid(ring):
			ring.rotation += delta * 2.4
			var fade: float = 1.0 if age < PIN_MAX_AGE - 2.0 else clampf((PIN_MAX_AGE - age) / 2.0, 0.2, 1.0)
			ring.modulate.a = fade

	if expired:
		_refresh_geometry()
		EventBus.talisman_pins_changed.emit(_pins.size(), MAX_PINS)
		if _pins.is_empty():
			return

	var poly: PackedVector2Array = _ordered_polygon() if _pins.size() >= 3 else PackedVector2Array()

	# 1+ 枚：高壓增幅信標（玩家子彈穿過信標或陣域即強化）
	_update_overcharge_beacons(poly)

	# 2+ 枚：高壓電網絆線（持續電擊 + 截斷敵彈）
	if _pins.size() >= 2:
		_update_tripwires(delta, poly)
	else:
		_wire_tick_timer = 0.0

	# 3–4 枚：主動結界領域（敵彈減速 + 週期脈衝 + 站陣視覺強化）
	if _pins.size() >= 3:
		_update_domain(delta, poly)
		_update_domain_visual(poly)
	else:
		_domain_slow_timer = 0.0
		_domain_pulse_timer = 0.0

## 綁定玩家戰鬥上下文，使飛釘衝擊、電網絆線與領域脈衝即時跟隨玩家傷害／卦象倍率。
func set_combat_context(owner_player: Node2D, damage_mult: float = 1.0,
		overclock: bool = false, reflect_mult: float = 1.0) -> void:
	_owner_player = owner_player
	_damage_mult = maxf(damage_mult, 0.1)
	_overclock = overclock
	_reflect_mult = maxf(reflect_mult, 0.1)

## 目前場上符釘數量。
func pin_count() -> int:
	return _pins.size()

func can_detonate() -> bool:
	return _pins.size() >= 3

## 查詢座標是否位於已成形的 3–4 枚結界領域內（含邊緣容差）。
func is_point_in_domain(point: Vector2) -> bool:
	if _pins.size() < 3:
		return false
	return _is_inside_or_near(point, _ordered_polygon(), DOMAIN_SLOW_PADDING)

## 在世界座標釘下一枚電子符釘；達上限時替換最早的一枚，落地觸發衝擊震盪。
func place_pin(world_pos: Vector2, origin_pos: Vector2 = Vector2.INF, element: int = 0) -> void:
	var pos: Vector2 = world_pos
	for existing: Dictionary in _pins:
		if pos.distance_to(existing["pos"] as Vector2) < MIN_PIN_SEPARATION:
			pos += Vector2(randf_range(-18.0, 18.0), randf_range(-18.0, 18.0))
			break

	if _pins.size() >= MAX_PINS:
		var oldest: Dictionary = _pins[0]
		var old_node: Node2D = oldest["node"] as Node2D
		if is_instance_valid(old_node):
			old_node.queue_free()
		_pins.remove_at(0)

	var elem_color: Color = _element_color(element)
	if origin_pos != Vector2.INF and origin_pos.is_finite() and origin_pos.distance_to(pos) > 24.0:
		_spawn_throw_streak(origin_pos, pos, elem_color)

	var pin_visual: Dictionary = _spawn_pin_visual(pos, element)
	_pins.append({
		"pos": pos,
		"node": pin_visual["node"],
		"ring": pin_visual["ring"],
		"age": 0.0,
		"element": element,
	})
	_refresh_geometry()
	_trigger_landing_burst(pos, element)
	EventBus.talisman_pins_changed.emit(_pins.size(), MAX_PINS)

## 清空場上所有符釘（換層或重置單局時呼叫）。
func clear_pins() -> void:
	for pin: Dictionary in _pins:
		var node: Node2D = pin["node"] as Node2D
		if is_instance_valid(node):
			node.queue_free()
	_pins.clear()
	_wire_tick_timer = 0.0
	_domain_slow_timer = 0.0
	_domain_pulse_timer = 0.0
	_domain_pulse_flash = 0.0
	_refresh_geometry()
	EventBus.talisman_pins_changed.emit(0, MAX_PINS)

## 引爆封閉多邊形法陣；不足 3 枚回傳 false。
func detonate(owner_player: Node2D, damage_mult: float = 1.0, overclock: bool = false,
		reflect_mult: float = 1.0) -> bool:
	if _pins.size() < 3:
		return false

	if owner_player != null and is_instance_valid(owner_player):
		_owner_player = owner_player
	_damage_mult = maxf(damage_mult, 0.1)
	_overclock = overclock
	_reflect_mult = maxf(reflect_mult, 0.1)

	var pin_count_now: int = _pins.size()
	var last_element: int = int(_pins[pin_count_now - 1].get("element", 0))
	var elem_info: Dictionary = _inspect_elements()
	var has_fire: bool = bool(elem_info["has_fire"])
	var has_thunder: bool = bool(elem_info["has_thunder"])
	var has_wind: bool = bool(elem_info["has_wind"])
	var has_five_elements: bool = int(elem_info["distinct_count"]) >= 2

	var poly: PackedVector2Array = _ordered_polygon()
	var centroid: Vector2 = _centroid_of(poly)
	var form: Dictionary = _classify_formation(poly)
	var form_name: String = String(form["name"])
	var form_mult: float = float(form["mult"])
	var form_color: Color = form["color"] as Color
	if has_five_elements:
		form_mult *= 1.25
		form_name += "・五行"

	var tree: SceneTree = get_tree()
	var living_enemies: Array[Node2D] = _collect_living_enemies(tree)

	# Step 1：先將陣內敵彈轉化為友彈，反饋為本次收陣增幅倍率（最多 +100%）
	var bullets_converted: int = 0
	for node: Node in tree.get_nodes_in_group("enemy_bullets"):
		var bullet: Node2D = node as Node2D
		if bullet == null or not is_instance_valid(bullet) or bullet.is_queued_for_deletion():
			continue
		if bool(bullet.get("reflected")):
			continue
		if not _is_inside_or_near(bullet.global_position, poly, EDGE_HIT_PADDING):
			continue
		if bullet.has_method("reflect"):
			var aim_dir: Vector2 = _pick_reflect_direction(bullet.global_position, centroid, living_enemies)
			bullet.call("reflect", aim_dir, reflect_mult)
			bullets_converted += 1

	var bullet_bonus_mult: float = 1.0 + minf(float(bullets_converted) * 0.10, 1.0)

	# Step 2：內爆聚怪與高壓符爆傷害（含過載電池桶連鎖）
	var base: int = BASE_DAMAGE + maxi(pin_count_now - 3, 0) * FOURTH_PIN_BONUS_DAMAGE
	var overclock_mult: float = OVERCLOCK_DAMAGE_MULT if overclock else 1.0
	var final_damage: int = maxi(
		int(round(float(base) * form_mult * bullet_bonus_mult * damage_mult * overclock_mult)),
		1
	)

	var enemies_hit: int = 0
	var hit_enemy_ids: Dictionary = {}
	for enemy: Node2D in living_enemies:
		if not is_instance_valid(enemy) or enemy.is_queued_for_deletion():
			continue
		if not _is_inside_or_near(enemy.global_position, poly, EDGE_HIT_PADDING):
			continue
		enemies_hit += 1
		hit_enemy_ids[enemy.get_instance_id()] = true
		if enemy is CharacterBody2D and not enemy.is_in_group("lobby_dummy"):
			var pull: Vector2 = (centroid - enemy.global_position).limit_length(DETONATE_SUCTION_MAX)
			if pull.length() > 1.0:
				(enemy as CharacterBody2D).move_and_collide(pull)
		var push_dir: Vector2 = (enemy.global_position - centroid).normalized()
		if push_dir.length() < 0.01:
			push_dir = Vector2.RIGHT
		if enemy.has_method("take_damage"):
			enemy.call("take_damage", final_damage, push_dir, KNOCKBACK_FORCE)
		if enemy.has_method("stun"):
			enemy.call("stun", STUN_DURATION)

	for node: Node in tree.get_nodes_in_group("explosives"):
		var barrel: Node2D = node as Node2D
		if barrel == null or not is_instance_valid(barrel) or barrel.is_queued_for_deletion():
			continue
		if _is_inside_or_near(barrel.global_position, poly, EDGE_HIT_PADDING) and barrel.has_method("take_damage"):
			barrel.call("take_damage", 10)

	# Step 3：穩定資源返還引擎（回靈＋擦彈護盾充能）
	var mp_gain: int = bullets_converted * MP_PER_BULLET + enemies_hit * MP_PER_ENEMY
	var graze_gain: float = float(bullets_converted) * GRAZE_PER_BULLET + float(enemies_hit) * GRAZE_PER_ENEMY
	if owner_player != null and is_instance_valid(owner_player):
		if mp_gain > 0 and owner_player.has_method("add_mp"):
			owner_player.call("add_mp", mp_gain)
		if graze_gain > 0.0 and owner_player.has_method("add_graze_charge"):
			owner_player.call("add_graze_charge", graze_gain)

	# Step 4：元素終結技（離火焦土／九霄落雷／巽風迅行）
	if has_fire:
		var scorch: _ScorchZone = _ScorchZone.new()
		scorch.position = centroid
		scorch.radius = DETONATE_SCORCH_RADIUS
		scorch.damage = maxi(int(round(float(DETONATE_SCORCH_BASE_DAMAGE) * damage_mult)), 1)
		scorch.duration = DETONATE_SCORCH_DURATION
		scorch.interval = DETONATE_SCORCH_INTERVAL
		add_child(scorch)

	if has_thunder:
		var chain_candidates: Array[Node2D] = []
		for enemy: Node2D in living_enemies:
			if not is_instance_valid(enemy) or enemy.is_queued_for_deletion():
				continue
			if enemy.global_position.distance_to(centroid) <= DETONATE_CHAIN_RANGE:
				chain_candidates.append(enemy)
		chain_candidates.sort_custom(func(a: Node2D, b: Node2D) -> bool:
			return a.global_position.distance_to(centroid) < b.global_position.distance_to(centroid)
		)
		var chain_dmg: int = maxi(int(round(float(DETONATE_CHAIN_BASE_DAMAGE) * damage_mult)), 1)
		var prev_pt: Vector2 = centroid
		var strike_count: int = mini(chain_candidates.size(), DETONATE_CHAIN_MAX_TARGETS)
		for i: int in range(strike_count):
			var target: Node2D = chain_candidates[i]
			if not is_instance_valid(target) or target.is_queued_for_deletion():
				continue
			var hit_dir: Vector2 = (target.global_position - prev_pt).normalized()
			if hit_dir.length() < 0.01:
				hit_dir = Vector2.RIGHT
			if target.has_method("take_damage"):
				target.call("take_damage", chain_dmg, hit_dir, 140.0)
			_spawn_lightning_bolt(prev_pt, target.global_position, COLOR_THUNDER)
			prev_pt = target.global_position

	if has_wind and owner_player != null and is_instance_valid(owner_player):
		if owner_player.has_method("grant_array_haste"):
			owner_player.call("grant_array_haste", DETONATE_WIND_HASTE_DURATION)

	# Step 5：八卦超頻（陣心天雷轟擊＋清陣後於陣心留種 1 枚免費符釘）
	if overclock:
		var thunder_dmg: int = maxi(int(round(float(OVERCLOCK_THUNDER_DAMAGE) * damage_mult)), 1)
		for enemy: Node2D in living_enemies:
			if not is_instance_valid(enemy) or enemy.is_queued_for_deletion():
				continue
			if enemy.global_position.distance_to(centroid) <= OVERCLOCK_THUNDER_RADIUS:
				var out_dir: Vector2 = (enemy.global_position - centroid).normalized()
				if out_dir.length() < 0.01:
					out_dir = Vector2.RIGHT
				if enemy.has_method("take_damage"):
					enemy.call("take_damage", thunder_dmg, out_dir, 240.0)
				var eid: int = enemy.get_instance_id()
				if not hit_enemy_ids.has(eid):
					hit_enemy_ids[eid] = true
					enemies_hit += 1
		_spawn_overclock_thunder(centroid)

	_spawn_detonate_fx(poly, centroid, form_color)
	EventBus.screen_shake_requested.emit(18.0 if not overclock else 24.0)
	AudioManager.play_sfx("array_detonate", randf_range(0.96, 1.06), -2.0)
	EventBus.talisman_array_triggered.emit(form_name, enemies_hit, bullets_converted)

	clear_pins()
	if overclock:
		_add_seed_pin(centroid, last_element)
	return true

# ---------------------------------------------------------------------------
# 主動即時結界與飛釘效果
# ---------------------------------------------------------------------------
func _add_seed_pin(pos: Vector2, element: int = 0) -> void:
	var pin_visual: Dictionary = _spawn_pin_visual(pos, element)
	_pins.append({
		"pos": pos,
		"node": pin_visual["node"],
		"ring": pin_visual["ring"],
		"age": 0.0,
		"element": element,
	})
	_refresh_geometry()
	EventBus.talisman_pins_changed.emit(_pins.size(), MAX_PINS)

func _trigger_landing_burst(pos: Vector2, element: int) -> void:
	var tree: SceneTree = get_tree()
	if tree == null:
		return

	var mult: float = _damage_mult * (OVERCLOCK_DAMAGE_MULT if _overclock else 1.0)
	var dmg: int = maxi(int(round(float(LANDING_DAMAGE) * mult)), 1)

	for node: Node in tree.get_nodes_in_group("enemies"):
		var enemy: Node2D = node as Node2D
		if enemy == null or not is_instance_valid(enemy) or enemy.is_queued_for_deletion():
			continue
		if enemy.global_position.distance_to(pos) <= LANDING_BLAST_RADIUS:
			var push_dir: Vector2 = (enemy.global_position - pos).normalized()
			if push_dir.length() < 0.01:
				push_dir = Vector2.RIGHT
			if enemy.has_method("take_damage"):
				enemy.call("take_damage", dmg, push_dir, LANDING_KNOCKBACK)
			if enemy.has_method("stun"):
				enemy.call("stun", LANDING_STUN_DURATION)

	for node: Node in tree.get_nodes_in_group("explosives"):
		var barrel: Node2D = node as Node2D
		if barrel == null or not is_instance_valid(barrel) or barrel.is_queued_for_deletion():
			continue
		if barrel.global_position.distance_to(pos) <= LANDING_BLAST_RADIUS and barrel.has_method("take_damage"):
			barrel.call("take_damage", 10)

	var cleared_bullets: int = 0
	for node: Node in tree.get_nodes_in_group("enemy_bullets"):
		var bullet: Node2D = node as Node2D
		if bullet == null or not is_instance_valid(bullet) or bullet.is_queued_for_deletion():
			continue
		if bool(bullet.get("reflected")):
			continue
		if bullet.global_position.distance_to(pos) <= LANDING_BULLET_CLEAR_RADIUS:
			bullet.queue_free()
			cleared_bullets += 1

	if cleared_bullets > 0 and _owner_player != null and is_instance_valid(_owner_player):
		if _owner_player.has_method("add_graze_charge"):
			_owner_player.call("add_graze_charge", float(cleared_bullets) * LANDING_GRAZE_PER_BULLET)

	_spawn_landing_burst_fx(pos, _element_color(element))

func _update_overcharge_beacons(poly: PackedVector2Array) -> void:
	var tree: SceneTree = get_tree()
	if tree == null:
		return
	var has_poly: bool = poly.size() >= 3
	for node: Node in tree.get_nodes_in_group("player_bullets"):
		if not (node is Bullet):
			continue
		var bullet: Bullet = node as Bullet
		if not is_instance_valid(bullet) or bullet.is_queued_for_deletion() or bullet.overcharged:
			continue
		var bpos: Vector2 = bullet.global_position
		var triggered: bool = false
		for pin: Dictionary in _pins:
			if bpos.distance_to(pin["pos"] as Vector2) <= OVERCHARGE_PIN_RADIUS:
				triggered = true
				break
		if not triggered and has_poly and Geometry2D.is_point_in_polygon(bpos, poly):
			triggered = true
		if triggered:
			bullet.apply_overcharge(OVERCHARGE_DAMAGE_MULT, OVERCHARGE_SPEED_MULT, OVERCHARGE_EXTRA_PIERCE)
			_spawn_spark(bpos, COLOR_GOLD, 16.0)

func _update_tripwires(delta: float, poly: PackedVector2Array) -> void:
	var tree: SceneTree = get_tree()
	if tree == null:
		return
	var edges: Array[PackedVector2Array] = _active_edges(poly)
	if edges.is_empty():
		return

	# 1. 高壓絆線電擊（每 0.30s）
	_wire_tick_timer += delta
	if _wire_tick_timer >= WIRE_TICK_INTERVAL:
		_wire_tick_timer = fmod(_wire_tick_timer, WIRE_TICK_INTERVAL)
		var wire_dmg: int = maxi(
			int(round(float(WIRE_BASE_DAMAGE) * _damage_mult * (OVERCLOCK_DAMAGE_MULT if _overclock else 1.0))),
			1
		)
		for node: Node in tree.get_nodes_in_group("enemies"):
			var enemy: Node2D = node as Node2D
			if enemy == null or not is_instance_valid(enemy) or enemy.is_queued_for_deletion():
				continue
			if _distance_to_edges(enemy.global_position, edges) <= WIRE_HIT_WIDTH:
				if enemy.has_method("take_damage"):
					enemy.call("take_damage", wire_dmg, Vector2.ZERO, 40.0)
				_spawn_spark(enemy.global_position, COLOR_CYAN, 18.0)

	# 2. 高壓絆線敵彈截斷（電容冷卻 0.16s）
	if _wire_slice_cd <= 0.0:
		for node: Node in tree.get_nodes_in_group("enemy_bullets"):
			var bullet: Node2D = node as Node2D
			if bullet == null or not is_instance_valid(bullet) or bullet.is_queued_for_deletion():
				continue
			if bool(bullet.get("reflected")):
				continue
			var bpos: Vector2 = bullet.global_position
			if _distance_to_edges(bpos, edges) <= WIRE_SLICE_WIDTH:
				bullet.queue_free()
				_spawn_spark(bpos, COLOR_CYAN, 20.0)
				if _owner_player != null and is_instance_valid(_owner_player):
					if _owner_player.has_method("add_graze_charge"):
						_owner_player.call("add_graze_charge", WIRE_GRAZE_PER_BULLET)
				_wire_slice_cd = WIRE_SLICE_COOLDOWN
				break

func _update_domain(delta: float, poly: PackedVector2Array) -> void:
	var tree: SceneTree = get_tree()
	if tree == null or poly.size() < 3:
		return

	# 1. 領域內敵彈時間減速
	_domain_slow_timer += delta
	if _domain_slow_timer >= DOMAIN_SLOW_INTERVAL:
		_domain_slow_timer = 0.0
		for node: Node in tree.get_nodes_in_group("enemy_bullets"):
			if not (node is EnemyBullet):
				continue
			var eb: EnemyBullet = node as EnemyBullet
			if not is_instance_valid(eb) or eb.is_queued_for_deletion() or eb.reflected:
				continue
			if _is_inside_or_near(eb.global_position, poly, DOMAIN_SLOW_PADDING):
				eb.apply_array_slow(DOMAIN_SLOW_DURATION)

	# 2. 領域週期脈衝（每 0.60s）
	_domain_pulse_timer += delta
	if _domain_pulse_timer >= DOMAIN_PULSE_INTERVAL:
		_domain_pulse_timer = fmod(_domain_pulse_timer, DOMAIN_PULSE_INTERVAL)
		_trigger_domain_pulse(poly)

func _trigger_domain_pulse(poly: PackedVector2Array) -> void:
	var tree: SceneTree = get_tree()
	if tree == null or poly.size() < 3:
		return

	_domain_pulse_flash = 1.0
	var centroid: Vector2 = _centroid_of(poly)
	var form: Dictionary = _classify_formation(poly)
	var form_mult: float = float(form["mult"])
	var elem_info: Dictionary = _inspect_elements()
	var has_fire: bool = bool(elem_info["has_fire"])
	var has_thunder: bool = bool(elem_info["has_thunder"])
	var has_wind: bool = bool(elem_info["has_wind"])
	var has_vortex: bool = has_wind or int(elem_info["distinct_count"]) >= 2

	var pulse_mult: float = form_mult * _damage_mult * (OVERCLOCK_DAMAGE_MULT if _overclock else 1.0)
	if has_fire:
		pulse_mult *= DOMAIN_FIRE_MULT
	var pulse_dmg: int = maxi(int(round(float(DOMAIN_BASE_DAMAGE) * pulse_mult)), 1)

	var living_enemies: Array[Node2D] = _collect_living_enemies(tree)
	var outside_enemies: Array[Node2D] = []

	for enemy: Node2D in living_enemies:
		if not is_instance_valid(enemy) or enemy.is_queued_for_deletion():
			continue
		if _is_inside_or_near(enemy.global_position, poly, DOMAIN_PULSE_PADDING):
			var push_dir: Vector2 = (enemy.global_position - centroid).normalized()
			if push_dir.length() < 0.01:
				push_dir = Vector2.RIGHT
			if enemy.has_method("take_damage"):
				enemy.call("take_damage", pulse_dmg, push_dir, 60.0)
			if has_thunder and enemy.has_method("stun"):
				enemy.call("stun", DOMAIN_THUNDER_STUN)
			if has_vortex and enemy is CharacterBody2D and not enemy.is_in_group("lobby_dummy"):
				var to_center: Vector2 = centroid - enemy.global_position
				if to_center.length() > 8.0:
					(enemy as CharacterBody2D).move_and_collide(to_center.limit_length(DOMAIN_WIND_PULL_STEP))
		else:
			outside_enemies.append(enemy)

	# 雷屬性領域脈衝：向外連鎖 1 名 260 px 內最近的陣外敵人
	if has_thunder and not outside_enemies.is_empty():
		var edges: Array[PackedVector2Array] = _active_edges(poly)
		var best_target: Node2D = null
		var best_dist: float = DOMAIN_THUNDER_CHAIN_RANGE
		var best_from: Vector2 = centroid
		for enemy: Node2D in outside_enemies:
			if not is_instance_valid(enemy) or enemy.is_queued_for_deletion():
				continue
			var anchor: Vector2 = _closest_point_on_edges(enemy.global_position, edges)
			var dist: float = enemy.global_position.distance_to(anchor)
			if dist <= best_dist:
				best_dist = dist
				best_target = enemy
				best_from = anchor
		if best_target != null:
			var chain_dmg: int = maxi(
				int(round(float(DOMAIN_THUNDER_CHAIN_DAMAGE) * _damage_mult * (OVERCLOCK_DAMAGE_MULT if _overclock else 1.0))),
				1
			)
			var hit_dir: Vector2 = (best_target.global_position - best_from).normalized()
			if hit_dir.length() < 0.01:
				hit_dir = Vector2.RIGHT
			if best_target.has_method("take_damage"):
				best_target.call("take_damage", chain_dmg, hit_dir, 90.0)
			_spawn_lightning_bolt(best_from, best_target.global_position, COLOR_THUNDER)

func _update_domain_visual(poly: PackedVector2Array) -> void:
	if not _zone_poly.visible:
		return
	var pulse: float = 0.5 + 0.5 * sin(_pulse_time * 6.0)
	var owner_inside: bool = (
		_owner_player != null
		and is_instance_valid(_owner_player)
		and _is_inside_or_near(_owner_player.global_position, poly, DOMAIN_SLOW_PADDING)
	)
	var fill_alpha: float = 0.09 + 0.07 * pulse + 0.22 * _domain_pulse_flash
	if owner_inside:
		_zone_poly.color = Color(0.95, 0.88, 0.25, minf(fill_alpha + 0.05, 0.45))
		_link_line.width = 6.5
		_link_line.default_color = COLOR_GOLD.lerp(Color(1.0, 0.98, 0.72, 1.0), 0.35 + 0.45 * pulse)
	else:
		_zone_poly.color = Color(0.0, 0.94, 1.0, minf(fill_alpha, 0.42))
		_link_line.width = 5.0
		_link_line.default_color = COLOR_CYAN.lerp(COLOR_GOLD, 0.35 + 0.45 * pulse)

# ---------------------------------------------------------------------------
# 幾何計算與陣法分類
# ---------------------------------------------------------------------------
func _ordered_polygon() -> PackedVector2Array:
	var points: Array[Vector2] = []
	var centroid: Vector2 = Vector2.ZERO
	for pin: Dictionary in _pins:
		var p: Vector2 = pin["pos"] as Vector2
		points.append(p)
		centroid += p
	if points.is_empty():
		return PackedVector2Array()
	centroid /= float(points.size())
	points.sort_custom(func(a: Vector2, b: Vector2) -> bool:
		return (a - centroid).angle() < (b - centroid).angle()
	)
	return PackedVector2Array(points)

func _centroid_of(poly: PackedVector2Array) -> Vector2:
	if poly.is_empty():
		return Vector2.ZERO
	var sum: Vector2 = Vector2.ZERO
	for p: Vector2 in poly:
		sum += p
	return sum / float(poly.size())

func _active_edges(poly: PackedVector2Array) -> Array[PackedVector2Array]:
	var edges: Array[PackedVector2Array] = []
	if _pins.size() == 2:
		edges.append(PackedVector2Array([_pins[0]["pos"] as Vector2, _pins[1]["pos"] as Vector2]))
		return edges
	var count: int = poly.size()
	if count < 3:
		return edges
	for i: int in range(count):
		edges.append(PackedVector2Array([poly[i], poly[(i + 1) % count]]))
	return edges

func _distance_to_edges(point: Vector2, edges: Array[PackedVector2Array]) -> float:
	var best: float = INF
	for edge: PackedVector2Array in edges:
		var closest: Vector2 = Geometry2D.get_closest_point_to_segment(point, edge[0], edge[1])
		var d: float = point.distance_to(closest)
		if d < best:
			best = d
	return best

func _closest_point_on_edges(point: Vector2, edges: Array[PackedVector2Array]) -> Vector2:
	var best_pt: Vector2 = point
	var best_dist: float = INF
	for edge: PackedVector2Array in edges:
		var closest: Vector2 = Geometry2D.get_closest_point_to_segment(point, edge[0], edge[1])
		var d: float = point.distance_to(closest)
		if d < best_dist:
			best_dist = d
			best_pt = closest
	return best_pt

func _is_inside_or_near(point: Vector2, poly: PackedVector2Array, padding: float = EDGE_HIT_PADDING) -> bool:
	if poly.size() < 3:
		return false
	if Geometry2D.is_point_in_polygon(point, poly):
		return true
	for i: int in range(poly.size()):
		var a: Vector2 = poly[i]
		var b: Vector2 = poly[(i + 1) % poly.size()]
		var closest: Vector2 = Geometry2D.get_closest_point_to_segment(point, a, b)
		if point.distance_to(closest) <= padding:
			return true
	return false

func _inspect_elements() -> Dictionary:
	var has_fire: bool = false
	var has_thunder: bool = false
	var has_wind: bool = false
	for pin: Dictionary in _pins:
		var elem: int = int(pin.get("element", 0))
		match elem:
			WeaponData.Element.FIRE:
				has_fire = true
			WeaponData.Element.THUNDER:
				has_thunder = true
			WeaponData.Element.WIND:
				has_wind = true
	var distinct_count: int = int(has_fire) + int(has_thunder) + int(has_wind)
	return {
		"has_fire": has_fire,
		"has_thunder": has_thunder,
		"has_wind": has_wind,
		"distinct_count": distinct_count,
	}

func _element_color(element: int) -> Color:
	match element:
		WeaponData.Element.FIRE:
			return COLOR_FIRE
		WeaponData.Element.THUNDER:
			return COLOR_THUNDER
		WeaponData.Element.WIND:
			return COLOR_WIND
		_:
			return COLOR_NONE

func _classify_formation(poly: PackedVector2Array) -> Dictionary:
	var area: float = 0.0
	var perim: float = 0.0
	var count: int = poly.size()
	for i: int in range(count):
		var a: Vector2 = poly[i]
		var b: Vector2 = poly[(i + 1) % count]
		area += a.x * b.y - b.x * a.y
		perim += a.distance_to(b)
	area = absf(area) * 0.5
	var compactness: float = (4.0 * PI * area / (perim * perim)) if perim > 1.0 else 1.0

	if count >= 4:
		if area >= 75000.0:
			return { "name": "四象鎮嶽陣", "mult": 1.55, "color": COLOR_GOLD }
		return { "name": "八卦鎖妖陣", "mult": 1.40, "color": COLOR_CYAN }
	if compactness < 0.34:
		return { "name": "三才貫雷陣", "mult": 1.30, "color": COLOR_PURPLE }
	return { "name": "三才聚靈陣", "mult": 1.15, "color": COLOR_MINT }

func _collect_living_enemies(tree: SceneTree) -> Array[Node2D]:
	var living: Array[Node2D] = []
	if tree == null:
		return living
	for node: Node in tree.get_nodes_in_group("enemies"):
		var enemy: Node2D = node as Node2D
		if enemy == null or not is_instance_valid(enemy) or enemy.is_queued_for_deletion():
			continue
		living.append(enemy)
	return living

func _pick_reflect_direction(bullet_pos: Vector2, centroid: Vector2, enemies: Array[Node2D]) -> Vector2:
	var best: Node2D = null
	var best_dist: float = 960.0
	for enemy: Node2D in enemies:
		if not is_instance_valid(enemy) or enemy.is_queued_for_deletion():
			continue
		var d: float = bullet_pos.distance_to(enemy.global_position)
		if d < best_dist:
			best_dist = d
			best = enemy
	if best != null:
		return (best.global_position - bullet_pos).normalized()
	var outward: Vector2 = bullet_pos - centroid
	return outward.normalized() if outward.length() > 1.0 else Vector2.RIGHT

# ---------------------------------------------------------------------------
# 視覺生成
# ---------------------------------------------------------------------------
func _refresh_geometry() -> void:
	if _pins.size() < 2:
		_link_line.visible = false
		_zone_poly.visible = false
		return

	if _pins.size() == 2:
		var p0: Vector2 = _pins[0]["pos"] as Vector2
		var p1: Vector2 = _pins[1]["pos"] as Vector2
		_link_line.points = PackedVector2Array([p0, p1])
		_link_line.default_color = COLOR_CYAN
		_link_line.width = 4.0
		_link_line.visible = true
		_zone_poly.visible = false
		return

	var poly: PackedVector2Array = _ordered_polygon()
	var closed: PackedVector2Array = poly.duplicate()
	closed.append(poly[0])
	_link_line.points = closed
	_link_line.width = 5.0
	_link_line.visible = true

	_zone_poly.polygon = poly
	_zone_poly.visible = true

func _spawn_pin_visual(pos: Vector2, element: int) -> Dictionary:
	var elem_color: Color = _element_color(element)
	var holder: Node2D = Node2D.new()
	holder.position = pos
	add_child(holder)

	# 46 px 高壓子彈增幅信標光環
	var halo: Line2D = Line2D.new()
	halo.points = _circle_points(OVERCHARGE_PIN_RADIUS, 24)
	halo.width = 2.0
	halo.default_color = Color(elem_color.r, elem_color.g, elem_color.b, 0.24)
	holder.add_child(halo)

	var core: Polygon2D = Polygon2D.new()
	core.polygon = PackedVector2Array([
		Vector2(0.0, -14.0),
		Vector2(10.0, 0.0),
		Vector2(0.0, 14.0),
		Vector2(-10.0, 0.0),
	])
	core.color = elem_color
	holder.add_child(core)

	var inner: Polygon2D = Polygon2D.new()
	inner.polygon = PackedVector2Array([
		Vector2(0.0, -7.0),
		Vector2(5.0, 0.0),
		Vector2(0.0, 7.0),
		Vector2(-5.0, 0.0),
	])
	inner.color = elem_color.lightened(0.55)
	holder.add_child(inner)

	var ring: Line2D = Line2D.new()
	ring.points = _circle_points(24.0, 8)
	ring.width = 3.0
	ring.default_color = elem_color.lightened(0.2)
	holder.add_child(ring)

	holder.scale = Vector2(0.3, 0.3)
	var pop: Tween = holder.create_tween()
	pop.tween_property(holder, "scale", Vector2.ONE, 0.12).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)

	return { "node": holder, "ring": ring }

func _spawn_throw_streak(origin_pos: Vector2, target_pos: Vector2, accent: Color) -> void:
	var fx: Node2D = Node2D.new()
	fx.z_index = 140
	add_child(fx)

	var outer: Line2D = Line2D.new()
	outer.points = PackedVector2Array([origin_pos, target_pos])
	outer.width = 6.0
	outer.default_color = accent.lightened(0.2)
	fx.add_child(outer)

	var core: Line2D = Line2D.new()
	core.points = PackedVector2Array([origin_pos, target_pos])
	core.width = 2.5
	core.default_color = Color(1.0, 1.0, 1.0, 0.92)
	fx.add_child(core)

	var tween: Tween = fx.create_tween()
	tween.set_parallel(true)
	tween.tween_property(outer, "width", 1.0, 0.11)
	tween.tween_property(fx, "modulate:a", 0.0, 0.11)
	tween.set_parallel(false)
	tween.tween_callback(fx.queue_free)

func _spawn_landing_burst_fx(pos: Vector2, accent: Color) -> void:
	var fx: Node2D = Node2D.new()
	fx.position = pos
	fx.z_index = 135
	add_child(fx)

	var ring: Line2D = Line2D.new()
	ring.points = _circle_points(18.0, 24)
	ring.width = 5.0
	ring.default_color = accent.lightened(0.25)
	fx.add_child(ring)

	var target_scale: float = LANDING_BLAST_RADIUS / 18.0
	var tween: Tween = fx.create_tween()
	tween.set_parallel(true)
	tween.tween_property(ring, "scale", Vector2.ONE * target_scale, 0.20).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tween.tween_property(fx, "modulate:a", 0.0, 0.20)
	tween.set_parallel(false)
	tween.tween_callback(fx.queue_free)

func _spawn_spark(pos: Vector2, accent: Color, size: float = 16.0) -> void:
	var fx: Node2D = Node2D.new()
	fx.position = pos
	fx.z_index = 145
	add_child(fx)

	var h_line: Line2D = Line2D.new()
	h_line.points = PackedVector2Array([Vector2(-size, 0.0), Vector2(size, 0.0)])
	h_line.width = 3.0
	h_line.default_color = accent.lightened(0.35)
	fx.add_child(h_line)

	var v_line: Line2D = Line2D.new()
	v_line.points = PackedVector2Array([Vector2(0.0, -size), Vector2(0.0, size)])
	v_line.width = 3.0
	v_line.default_color = Color(1.0, 1.0, 1.0, 0.9)
	fx.add_child(v_line)

	fx.rotation = randf_range(0.0, PI * 0.5)
	var tween: Tween = fx.create_tween()
	tween.set_parallel(true)
	tween.tween_property(fx, "scale", Vector2.ONE * 1.4, 0.14)
	tween.tween_property(fx, "modulate:a", 0.0, 0.14)
	tween.set_parallel(false)
	tween.tween_callback(fx.queue_free)

func _spawn_lightning_bolt(from_pos: Vector2, to_pos: Vector2, accent: Color) -> void:
	var fx: Node2D = Node2D.new()
	fx.z_index = 152
	add_child(fx)

	var diff: Vector2 = to_pos - from_pos
	var perp: Vector2 = diff.normalized().orthogonal() if diff.length() > 1.0 else Vector2.UP
	var pts: PackedVector2Array = PackedVector2Array([
		from_pos,
		from_pos.lerp(to_pos, 0.33) + perp * randf_range(-18.0, 18.0),
		from_pos.lerp(to_pos, 0.66) + perp * randf_range(-18.0, 18.0),
		to_pos,
	])

	var outer: Line2D = Line2D.new()
	outer.points = pts
	outer.width = 6.0
	outer.default_color = accent.lightened(0.25)
	fx.add_child(outer)

	var inner: Line2D = Line2D.new()
	inner.points = pts
	inner.width = 2.0
	inner.default_color = Color(1.0, 1.0, 1.0, 0.95)
	fx.add_child(inner)

	var tween: Tween = fx.create_tween()
	tween.tween_property(fx, "modulate:a", 0.0, 0.22)
	tween.tween_callback(fx.queue_free)

func _spawn_detonate_fx(poly: PackedVector2Array, centroid: Vector2, accent: Color) -> void:
	var fx: Node2D = Node2D.new()
	fx.z_index = 150
	add_child(fx)

	var fill: Polygon2D = Polygon2D.new()
	fill.polygon = poly
	fill.color = Color(accent.r, accent.g, accent.b, 0.45)
	fx.add_child(fill)

	var rim: Line2D = Line2D.new()
	var closed: PackedVector2Array = poly.duplicate()
	closed.append(poly[0])
	rim.points = closed
	rim.width = 10.0
	rim.default_color = accent.lightened(0.4)
	fx.add_child(rim)

	# 由各頂點向陣心射出高壓符光
	for vertex: Vector2 in poly:
		var spoke: Line2D = Line2D.new()
		spoke.points = PackedVector2Array([vertex, centroid])
		spoke.width = 5.0
		spoke.default_color = COLOR_GOLD
		fx.add_child(spoke)

	var tween: Tween = fx.create_tween()
	tween.tween_property(fx, "modulate:a", 0.0, 0.32)
	tween.tween_callback(fx.queue_free)

func _spawn_overclock_thunder(center: Vector2) -> void:
	var fx: Node2D = Node2D.new()
	fx.position = center
	fx.z_index = 155
	add_child(fx)

	var ring: Line2D = Line2D.new()
	ring.points = _circle_points(OVERCLOCK_THUNDER_RADIUS * 0.35, 28)
	ring.width = 10.0
	ring.default_color = COLOR_PURPLE.lightened(0.3)
	fx.add_child(ring)

	for i: int in range(6):
		var a: float = TAU * float(i) / 6.0 + randf_range(-0.2, 0.2)
		var end_pt: Vector2 = Vector2(cos(a), sin(a)) * OVERCLOCK_THUNDER_RADIUS
		var bolt: Line2D = Line2D.new()
		var mid: Vector2 = end_pt * 0.5 + end_pt.normalized().orthogonal() * randf_range(-28.0, 28.0)
		bolt.points = PackedVector2Array([Vector2.ZERO, mid, end_pt])
		bolt.width = 6.0
		bolt.default_color = COLOR_CYAN
		fx.add_child(bolt)

	var tween: Tween = fx.create_tween()
	tween.set_parallel(true)
	tween.tween_property(ring, "scale", Vector2.ONE * 2.9, 0.28)
	tween.tween_property(fx, "modulate:a", 0.0, 0.30)
	tween.set_parallel(false)
	tween.tween_callback(fx.queue_free)

func _circle_points(radius: float, segments: int) -> PackedVector2Array:
	var pts: PackedVector2Array = PackedVector2Array()
	for i: int in range(segments + 1):
		var a: float = TAU * float(i) / float(segments)
		pts.append(Vector2(cos(a), sin(a)) * radius)
	return pts
