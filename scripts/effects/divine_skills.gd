class_name DivineSkills
extends RefCounted
## Phase 11.3：12 種「天尊法相・神威」技能執行器。
##
## `cast(player, skill_id)` 依神威 id 施放對應效果；所有特效掛在 `EffectsRoot.of(player)`
## （換層自動清理），所有傷害／控場／清彈／反彈皆為真實戰鬥邏輯。
## 12 種 id 與 `ArtifactAssembler.resolve_divine_skill()` 完全對應。

const BULLET_SCENE: PackedScene = preload("res://scenes/weapons/Bullet.tscn")

const FIRE_COLOR: Color = Color("#FF5A1F")
const THUNDER_COLOR: Color = Color("#B44BFF")
const WIND_COLOR: Color = Color("#3CE8B8")
const GOLD: Color = Color("#FFE600")

# ---------------------------------------------------------------------------
# 對外入口
# ---------------------------------------------------------------------------
static func cast(player: Node2D, skill_id: String) -> bool:
	if player == null or not is_instance_valid(player) or not player.is_inside_tree():
		return false
	var root: Node = EffectsRoot.of(player)
	if root == null:
		return false
	match skill_id:
		"sancai_sword":
			return _cast_sancai_sword(player, root)
		"sancai_gun":
			return _cast_sancai_gun(player, root)
		"sancai_bagua":
			return _cast_sancai_bagua(player, root)
		"fire_meteor":
			return _cast_fire_meteor(player, root)
		"fire_trail":
			return _cast_fire_trail(player, root)
		"fire_nova":
			return _cast_fire_nova(player, root)
		"thunder_orbit":
			return _cast_thunder_orbit(player, root)
		"thunder_orb":
			return _cast_thunder_orb(player, root)
		"thunder_judgement":
			return _cast_thunder_judgement(player, root)
		"wind_typhoon":
			return _cast_wind_typhoon(player, root)
		"wind_storm":
			return _cast_wind_storm(player, root)
		"wind_blast":
			return _cast_wind_blast(player, root)
		_:
			return false

# ---------------------------------------------------------------------------
# 三才本源
# ---------------------------------------------------------------------------
## 萬劍亂舞：3 波環形劍氣（22 傷＋定身 0.3s＋斬彈）＋ 4.5s 劍舞（攻速 ×0.72）。
static func _cast_sancai_sword(player: Node2D, root: Node) -> bool:
	player.call("apply_divine_buff", "sword_fury", 4.5)
	for wave: int in range(3):
		var wave_index: int = wave
		_after(root, float(wave) * 0.28, func() -> void:
			if not is_instance_valid(player):
				return
			var center: Vector2 = player.global_position
			_ring_visual(root, center, 300.0, THUNDER_COLOR, 12.0, 0.26)
			_clear_bullets_in_radius(center, 300.0, true)
			_damage_enemies_in_radius(center, 300.0, 22, 200.0, 0.3)
			AudioManager.play_sfx("slash", 1.0 + 0.08 * float(wave_index), -3.0)
		)
	EventBus.screen_shake_requested.emit(14.0)
	return true

## 超頻鎖定：6.0s 射速 ×0.5，命中額外 110px / 14 傷穿甲衝擊波（玩家端處理）。
static func _cast_sancai_gun(player: Node2D, _root: Node) -> bool:
	player.call("apply_divine_buff", "overclock", 6.0)
	_ring_visual(_root_of(player), player.global_position, 150.0, GOLD, 8.0, 0.3)
	AudioManager.play_sfx("laser", 1.0, -2.0)
	return true

## 算力解放：6.0s 傷害 ×2、耗靈歸零、補回 40 MP。
static func _cast_sancai_bagua(player: Node2D, _root: Node) -> bool:
	player.call("apply_divine_buff", "liberate", 6.0)
	player.call("add_mp", 40)
	_ring_visual(_root_of(player), player.global_position, 170.0, WIND_COLOR, 10.0, 0.35)
	AudioManager.play_sfx("divine_cast", 1.15, -4.0)
	return true

# ---------------------------------------------------------------------------
# 火
# ---------------------------------------------------------------------------
## 赤焰天隕：3.2s 內 8 枚紅蓮符雨（0.25s 預警 → 145px / 28 傷＋連鎖引爆電池桶）。
static func _cast_fire_meteor(player: Node2D, _root: Node) -> bool:
	for i: int in range(8):
		_after(_root_range(player), float(i) * 0.4, func() -> void:
			if not is_instance_valid(player):
				return
			var target: Vector2 = _random_enemy_position(1280.0, player)
			_meteor_strike(_root_range(player), target)
		)
	AudioManager.play_sfx("divine_cast", 0.95, -3.0)
	return true

static func _meteor_strike(root: Node, target: Vector2) -> void:
	if root == null:
		return
	var marker: Node2D = Node2D.new()
	marker.name = "MeteorWarn"
	root.add_child(marker)
	marker.global_position = target
	var ring: Line2D = Line2D.new()
	ring.points = _circle_points(145.0, 32)
	ring.width = 6.0
	ring.default_color = Color(1.0, 0.32, 0.12, 0.85)
	marker.add_child(ring)
	var core: Polygon2D = Polygon2D.new()
	core.polygon = _circle_points(60.0, 20)
	core.color = Color(1.0, 0.35, 0.1, 0.25)
	marker.add_child(core)
	var tw: Tween = marker.create_tween()
	tw.tween_property(ring, "scale", Vector2(0.25, 0.25), 0.25)
	tw.tween_callback(func() -> void:
		if not is_instance_valid(marker):
			return
		marker.queue_free()
		_explode_at(root, target, 145.0, 28, FIRE_COLOR)
	)
	_after(root, 0.26, func() -> void:
		AudioManager.play_sfx("explosion", 1.15, -6.0)
	)

## 業火蔓延：立即腳下火帶＋ 8.0s 業火狀態（命中生成 3.5s 燃燒圈）。
static func _cast_fire_trail(player: Node2D, root: Node) -> bool:
	player.call("apply_divine_buff", "fire_trail", 8.0)
	var count: int = 0
	for enemy: Node2D in _living_enemies():
		if count >= 8:
			break
		_spawn_burn_zone(root, enemy.global_position, 3.5, 0.35, 8, 130.0, FIRE_COLOR)
		count += 1
	if count == 0:
		_spawn_burn_zone(root, player.global_position + _forward(player) * 200.0,
			3.5, 0.35, 8, 130.0, FIRE_COLOR)
	AudioManager.play_sfx("flame", 0.9, -2.0)
	return true

## 離火新星：2 輪（0.3s 間隔）360° 各 16 枚穿透灼燒友彈。
static func _cast_fire_nova(player: Node2D, root: Node) -> bool:
	for wave: int in range(2):
		var wave_index: int = wave
		_after(root, float(wave) * 0.3, func() -> void:
			if not is_instance_valid(player):
				return
			var origin: Vector2 = player.global_position
			for i: int in range(16):
				var angle: float = TAU * float(i) / 16.0 + 0.1 * float(wave_index)
				_spawn_piercing_orb(root, origin, angle, 22, 980.0, 0.85,
					FIRE_COLOR, 3)
			_ring_visual(root, origin, 90.0, FIRE_COLOR, 10.0, 0.3)
			AudioManager.play_sfx("shotgun", 1.05, -3.0)
		)
	return true

# ---------------------------------------------------------------------------
# 雷
# ---------------------------------------------------------------------------
## 浮游雷陣：6 顆雷珠環繞 7.0s，每 0.35s 對 460px 內最近敵人劈 14 傷，路徑清彈。
static func _cast_thunder_orbit(player: Node2D, _root: Node) -> bool:
	if not is_instance_valid(player):
		return false
	var holder: Node2D = Node2D.new()
	holder.name = "ThunderOrbit"
	player.add_child(holder)
	var beads: Array[Node2D] = []
	for i: int in range(6):
		var bead: Node2D = Node2D.new()
		var poly: Polygon2D = Polygon2D.new()
		poly.polygon = _circle_points(9.0, 12)
		poly.color = THUNDER_COLOR.lightened(0.2)
		bead.add_child(poly)
		var halo: Line2D = Line2D.new()
		halo.points = _circle_points(16.0, 14)
		halo.width = 3.0
		halo.default_color = Color(THUNDER_COLOR.r, THUNDER_COLOR.g, THUNDER_COLOR.b, 0.5)
		bead.add_child(halo)
		holder.add_child(bead)
		beads.append(bead)
	# GDScript 4 的 lambda 對基礎型別採「值捕捉」，若直接捕捉 var t: float 再於 lambda 內
	# t += 0.02，只會改到捕捉副本，導致 6 顆雷珠原地凍結（並觸發 Reassigning lambda capture 警告）。
	# 改用字典狀態共享可變容器，逐幀推進相位讓雷珠持續環繞旋轉。
	var orbit_state: Dictionary = {"t": 0.0}
	_add_interval(player, 0.02, 350, func() -> void:
		if not is_instance_valid(holder):
			return
		orbit_state["t"] = float(orbit_state["t"]) + 0.02
		var t: float = float(orbit_state["t"])
		for i: int in range(beads.size()):
			var angle: float = TAU * float(i) / float(beads.size()) + t * 3.2
			var bead: Node2D = beads[i]
			bead.position = Vector2(cos(angle), sin(angle)) * 96.0
			var world_pos: Vector2 = holder.to_global(bead.position)
			_clear_bullets_in_radius(world_pos, 26.0, true)
	)
	_add_interval(player, 0.35, 20, func() -> void:
		if not is_instance_valid(player):
			return
		var target: Node2D = _nearest_enemy(player.global_position, 460.0)
		if target == null:
			return
		_bolt_visual(_root_of(player), player.global_position, target.global_position, THUNDER_COLOR)
		_hit_enemy(target, 14, 60.0, 0.0)
	)
	_after(player, 7.0, func() -> void:
		if is_instance_valid(holder):
			holder.queue_free()
	)
	AudioManager.play_sfx("divine_cast", 1.1, -3.0)
	return true

## 球形閃電：朝瞄準方向 ±12° 放出 2 顆追蹤球（6s，每 0.3s 185px / 12 傷＋定身 0.2s）。
static func _cast_thunder_orb(player: Node2D, root: Node) -> bool:
	if not is_instance_valid(player):
		return false
	var aim: float = _aim_angle(player)
	for side: int in range(2):
		var sign_value: float = -1.0 if side == 0 else 1.0
		var start_angle: float = aim + deg_to_rad(12.0) * sign_value
		var orb: Node2D = Node2D.new()
		orb.name = "ThunderOrb_%d" % (side + 1)
		var poly: Polygon2D = Polygon2D.new()
		poly.polygon = _circle_points(22.0, 20)
		poly.color = THUNDER_COLOR.lightened(0.35)
		orb.add_child(poly)
		var halo: Line2D = Line2D.new()
		halo.points = _circle_points(34.0, 24)
		halo.width = 6.0
		halo.default_color = Color(THUNDER_COLOR.r, THUNDER_COLOR.g, THUNDER_COLOR.b, 0.45)
		orb.add_child(halo)
		root.add_child(orb)
		orb.global_position = player.global_position
		var direction: Vector2 = Vector2.RIGHT.rotated(start_angle)
		var travel: Tween = orb.create_tween()
		travel.tween_property(orb, "global_position",
			orb.global_position + direction * 230.0, 1.2)
		# 每 0.3s 電擊附近敵人並微調追蹤方向。
		_add_interval(orb, 0.3, 20, func() -> void:
			if not is_instance_valid(orb):
				return
			var nearest: Node2D = _nearest_enemy(orb.global_position, 260.0)
			if nearest != null and is_instance_valid(nearest):
				var step: Vector2 = nearest.global_position - orb.global_position
				if step.length() > 1.0:
					orb.global_position += step.normalized() * 26.0
			_damage_enemies_in_radius(orb.global_position, 185.0, 12, 40.0, 0.2)
			_ring_visual(root, orb.global_position, 60.0, THUNDER_COLOR, 5.0, 0.18)
		)
		_after(orb, 6.0, func() -> void:
			if is_instance_valid(orb):
				orb.queue_free()
		)
	AudioManager.play_sfx("divine_cast", 1.0, -3.0)
	return true

## 天劫毀滅：720px 內最多 10 名敵人各降天雷（48 傷＋定身 0.8s＋4s 雷火區）。
static func _cast_thunder_judgement(player: Node2D, root: Node) -> bool:
	var targets: Array[Vector2] = []
	for enemy: Node2D in _living_enemies():
		if targets.size() >= 10:
			break
		if player.global_position.distance_to(enemy.global_position) <= 720.0:
			targets.append(enemy.global_position)
	if targets.is_empty():
		targets.append(player.global_position + _forward(player) * 280.0)
	# 依序錯落劈下（0.06s 間隔），避免所有天雷疊在同一幀、全數同時落下。
	for i: int in range(targets.size()):
		var point_copy: Vector2 = targets[i]
		_after(root, 0.06 * float(i), func() -> void:
			_judgement_strike(root, point_copy, player)
		)
	AudioManager.play_sfx("divine_cast", 0.9, -2.0)
	EventBus.screen_shake_requested.emit(18.0)
	return true

static func _judgement_strike(root: Node, point: Vector2, player: Node2D) -> void:
	if not is_instance_valid(root):
		return
	var bolt: Line2D = Line2D.new()
	bolt.points = PackedVector2Array([
		point + Vector2(0.0, -900.0),
		point + Vector2(-20.0, -600.0),
		point + Vector2(22.0, -320.0),
		point + Vector2(-12.0, -120.0),
		point,
	])
	bolt.width = 12.0
	bolt.default_color = THUNDER_COLOR.lightened(0.3)
	bolt.z_index = 150
	root.add_child(bolt)
	var tween: Tween = bolt.create_tween()
	tween.tween_property(bolt, "modulate:a", 0.0, 0.32)
	tween.tween_callback(bolt.queue_free)
	_ring_visual(root, point, 120.0, THUNDER_COLOR, 10.0, 0.3)
	_damage_enemies_in_radius(point, 150.0, 48, 120.0, 0.8)
	_spawn_burn_zone(root, point, 4.0, 0.4, 9, 150.0, FIRE_COLOR)
	if player != null and is_instance_valid(player):
		AudioManager.play_sfx("explosion", 1.2, -8.0)

# ---------------------------------------------------------------------------
# 風
# ---------------------------------------------------------------------------
## 太極颶風：瞄準方向 240px 處召喚 5.5s 龍捲風（牽引 340px 敵人＋0.35s / 10 傷＋反彈敵彈）。
static func _cast_wind_typhoon(player: Node2D, root: Node) -> bool:
	if not is_instance_valid(player):
		return false
	var center: Vector2 = player.global_position + _forward(player) * 240.0
	var holder: Node2D = Node2D.new()
	holder.name = "Typhoon"
	root.add_child(holder)
	holder.global_position = center
	for i: int in range(4):
		var ring: Line2D = Line2D.new()
		ring.points = _circle_points(70.0 + float(i) * 34.0, 28)
		ring.width = 5.0
		ring.default_color = Color(WIND_COLOR.r, WIND_COLOR.g, WIND_COLOR.b, 0.7 - 0.12 * float(i))
		holder.add_child(ring)
		var tw: Tween = ring.create_tween()
		tw.set_loops()
		tw.tween_property(ring, "rotation", TAU * (1.0 if i % 2 == 0 else -1.0), 1.2 + 0.2 * float(i))
	_add_interval(holder, 0.35, 16, func() -> void:
		if not is_instance_valid(holder):
			return
		for enemy: Node2D in _living_enemies():
			var offset: Vector2 = enemy.global_position - center
			if offset.length() > 340.0:
				continue
			var inward: Vector2 = -offset.normalized() if offset.length() > 1.0 else Vector2.ZERO
			if enemy.has_method("take_damage"):
				enemy.call("take_damage", 10, inward, 240.0)
		_reflect_bullets_in_radius(center, 340.0, player)
	)
	_after(holder, 5.5, func() -> void:
		if is_instance_valid(holder):
			holder.queue_free()
	)
	AudioManager.play_sfx("divine_cast", 1.05, -3.0)
	return true

## 風雷風暴：4 波（0.35s）360px 旋轉衝擊波（反彈／清彈＋18 傷＋外推）。
static func _cast_wind_storm(player: Node2D, root: Node) -> bool:
	for wave: int in range(4):
		var wave_index: int = wave
		_after(root, float(wave) * 0.35, func() -> void:
			if not is_instance_valid(player):
				return
			var center: Vector2 = player.global_position
			_ring_visual(root, center, 360.0, WIND_COLOR, 14.0, 0.3)
			_clear_bullets_in_radius(center, 360.0, false)
			_reflect_bullets_in_radius(center, 360.0, player)
			for enemy: Node2D in _living_enemies():
				var offset: Vector2 = enemy.global_position - center
				if offset.length() > 360.0:
					continue
				if enemy.has_method("take_damage"):
					enemy.call("take_damage", 18, offset.normalized() if offset.length() > 1.0 else Vector2.RIGHT, 320.0)
			AudioManager.play_sfx("dash", 1.0 + 0.05 * float(wave_index), -4.0)
		)
	return true

## 三昧氣爆：420px 超高速氣爆（清全部敵彈、42 傷、強擊退、stun 1.5）。
static func _cast_wind_blast(player: Node2D, root: Node) -> bool:
	if not is_instance_valid(player):
		return false
	var center: Vector2 = player.global_position
	_clear_bullets_in_radius(center, 9999.0, true)
	_ring_visual(root, center, 420.0, GOLD, 18.0, 0.35)
	for enemy: Node2D in _living_enemies():
		var offset: Vector2 = enemy.global_position - center
		if offset.length() > 420.0:
			continue
		if enemy.has_method("take_damage"):
			enemy.call("take_damage", 42, offset.normalized() if offset.length() > 1.0 else Vector2.RIGHT, 460.0)
		if enemy.has_method("stun"):
			enemy.call("stun", 1.5)
	AudioManager.play_sfx("shield_break", 0.9, 2.0)
	EventBus.screen_shake_requested.emit(20.0)
	return true

# ---------------------------------------------------------------------------
# 共用工具
# ---------------------------------------------------------------------------
static func _root_of(player: Node2D) -> Node:
	return EffectsRoot.of(player)

static func _root_range(player: Node2D) -> Node:
	return EffectsRoot.of(player)

## 在 delay 秒後執行一次 callback（Timer 掛在 host 底下：換層／宿主釋放時一併取消，
## 避免關卡清理後才回呼、對已釋放節點操作）。
static func _after(host: Node, delay: float, callback: Callable) -> void:
	if host == null or not is_instance_valid(host) or not host.is_inside_tree():
		return
	var timer: Timer = Timer.new()
	timer.name = "DivineDelay"
	timer.wait_time = maxf(delay, 0.001)
	timer.one_shot = true
	timer.autostart = false
	host.add_child(timer)
	timer.timeout.connect(func() -> void:
		if not is_instance_valid(timer):
			return
		timer.queue_free()
		callback.call()
	)
	timer.start()

## 以 Timer 節點每 interval 秒重複 repeats 次。
static func _add_interval(host: Node, interval: float, repeats: int, callback: Callable) -> void:
	if host == null or not is_instance_valid(host) or not host.is_inside_tree():
		return
	var timer: Timer = Timer.new()
	timer.name = "DivineTimer"
	timer.wait_time = maxf(interval, 0.02)
	timer.one_shot = false
	timer.autostart = false
	host.add_child(timer)
	var state: Dictionary = {"left": repeats}
	timer.timeout.connect(func() -> void:
		if not is_instance_valid(timer):
			return
		callback.call()
		state["left"] = int(state["left"]) - 1
		if int(state["left"]) <= 0:
			timer.queue_free()
	)
	timer.start()

static func _living_enemies() -> Array[Node2D]:
	var result: Array[Node2D] = []
	var tree: SceneTree = Engine.get_main_loop() as SceneTree
	if tree == null:
		return result
	for node: Node in tree.get_nodes_in_group("enemies"):
		var enemy: Node2D = node as Node2D
		if enemy == null or not is_instance_valid(enemy) or enemy.is_queued_for_deletion():
			continue
		if enemy.has_method("is_dead") and bool(enemy.call("is_dead")):
			continue
		result.append(enemy)
	return result

static func _nearest_enemy(from: Vector2, max_distance: float) -> Node2D:
	var best: Node2D = null
	var best_dist: float = max_distance
	for enemy: Node2D in _living_enemies():
		var dist: float = from.distance_to(enemy.global_position)
		if dist <= best_dist:
			best_dist = dist
			best = enemy
	return best

static func _random_enemy_position(max_distance: float, player: Node2D) -> Vector2:
	var candidates: Array[Node2D] = []
	for enemy: Node2D in _living_enemies():
		if player.global_position.distance_to(enemy.global_position) <= max_distance:
			candidates.append(enemy)
	if candidates.is_empty():
		return player.global_position + _forward(player) * randf_range(180.0, 320.0)
	return candidates[randi_range(0, candidates.size() - 1)].global_position

static func _damage_enemies_in_radius(center: Vector2, radius: float, damage: int,
		knockback: float = 0.0, stun_time: float = 0.0) -> int:
	var hit: int = 0
	for enemy: Node2D in _living_enemies():
		var offset: Vector2 = enemy.global_position - center
		if offset.length() > radius:
			continue
		var direction: Vector2 = offset.normalized() if offset.length() > 1.0 else Vector2.RIGHT
		if enemy.has_method("take_damage"):
			enemy.call("take_damage", damage, direction, knockback)
			hit += 1
		if stun_time > 0.0 and enemy.has_method("stun"):
			enemy.call("stun", stun_time)
	return hit

static func _hit_enemy(enemy: Node2D, damage: int, knockback: float, stun_time: float) -> void:
	if enemy == null or not is_instance_valid(enemy):
		return
	if enemy.has_method("take_damage"):
		enemy.call("take_damage", damage, Vector2.RIGHT, knockback)
	if stun_time > 0.0 and enemy.has_method("stun"):
		enemy.call("stun", stun_time)

## 清除（或反彈）半徑內敵彈；reflect=true 時優先反彈，無 reflect 方法則清除。
static func _clear_bullets_in_radius(center: Vector2, radius: float, reflect: bool) -> int:
	var tree: SceneTree = Engine.get_main_loop() as SceneTree
	if tree == null:
		return 0
	var count: int = 0
	for node: Node in tree.get_nodes_in_group("enemy_bullets"):
		var bullet: Node2D = node as Node2D
		if bullet == null or not is_instance_valid(bullet) or bullet.is_queued_for_deletion():
			continue
		if bullet.global_position.distance_to(center) > radius:
			continue
		if reflect and bullet.has_method("reflect"):
			var away: Vector2 = bullet.global_position - center
			bullet.call("reflect", away.normalized() if away.length() > 1.0 else Vector2.RIGHT, 1.0)
		else:
			bullet.queue_free()
		count += 1
	return count

## 反彈半徑內敵彈（轉為 Layer 4 友彈，朝最近敵人）。
static func _reflect_bullets_in_radius(center: Vector2, radius: float, player: Node2D) -> int:
	var tree: SceneTree = Engine.get_main_loop() as SceneTree
	if tree == null:
		return 0
	var count: int = 0
	for node: Node in tree.get_nodes_in_group("enemy_bullets"):
		var bullet: Node2D = node as Node2D
		if bullet == null or not is_instance_valid(bullet) or bullet.is_queued_for_deletion():
			continue
		if bullet.global_position.distance_to(center) > radius:
			continue
		var target: Node2D = _nearest_enemy(bullet.global_position, 900.0)
		var direction: Vector2 = (target.global_position - bullet.global_position).normalized() \
			if target != null else (bullet.global_position - center).normalized()
		if direction.length() < 0.01:
			direction = Vector2.RIGHT
		if bullet.has_method("reflect"):
			bullet.call("reflect", direction, 1.0)
			count += 1
		else:
			bullet.queue_free()
	return count

## 燃燒火圈：duration 秒內每 tick_time 對 radius 內敵人造成 damage。
static func _spawn_burn_zone(root: Node, center: Vector2, duration: float, tick_time: float,
		damage: int, radius: float, color: Color) -> void:
	if root == null or not is_instance_valid(root):
		return
	var zone: Node2D = Node2D.new()
	zone.name = "BurnZone"
	root.add_child(zone)
	zone.global_position = center
	var disc: Polygon2D = Polygon2D.new()
	disc.polygon = _circle_points(radius, 28)
	disc.color = Color(color.r, color.g, color.b, 0.20)
	zone.add_child(disc)
	var ring: Line2D = Line2D.new()
	ring.points = _circle_points(radius, 28)
	ring.width = 5.0
	ring.default_color = Color(color.r, color.g, color.b, 0.75)
	zone.add_child(ring)
	var ticks: int = maxi(int(ceil(duration / tick_time)), 1)
	_add_interval(zone, tick_time, ticks, func() -> void:
		if not is_instance_valid(zone):
			return
		_damage_enemies_in_radius(zone.global_position, radius, damage, 0.0, 0.0)
	)
	_after(zone, duration, func() -> void:
		if is_instance_valid(zone):
			zone.queue_free()
	)

## 爆炸：145px 內傷害＋清彈＋連鎖引爆電池桶。
static func _explode_at(root: Node, center: Vector2, radius: float, damage: int, color: Color) -> void:
	_ring_visual(root, center, radius, color, 14.0, 0.3)
	_clear_bullets_in_radius(center, radius, true)
	_damage_enemies_in_radius(center, radius, damage, 260.0, 0.0)
	var tree: SceneTree = Engine.get_main_loop() as SceneTree
	if tree == null:
		return
	for node: Node in tree.get_nodes_in_group("explosives"):
		var barrel: Node2D = node as Node2D
		if barrel == null or not is_instance_valid(barrel) or barrel.is_queued_for_deletion():
			continue
		if barrel.global_position.distance_to(center) <= radius + 80.0:
			if barrel.has_method("take_damage"):
				barrel.call("take_damage", 999)

## 穿透友彈（Area2D，可穿複數敵人）。
static func _spawn_piercing_orb(root: Node, origin: Vector2, angle: float, damage: int,
		speed: float, lifetime: float, color: Color, pierce: int) -> void:
	if root == null or not is_instance_valid(root):
		return
	var orb: Area2D = Area2D.new()
	orb.name = "DivinePierceOrb"
	orb.collision_layer = 8
	orb.collision_mask = 5
	var shape: CollisionShape2D = CollisionShape2D.new()
	var circle: CircleShape2D = CircleShape2D.new()
	circle.radius = 18.0
	shape.shape = circle
	orb.add_child(shape)
	var core: Polygon2D = Polygon2D.new()
	core.polygon = _circle_points(16.0, 14)
	core.color = color
	orb.add_child(core)
	var halo: Line2D = Line2D.new()
	halo.points = _circle_points(26.0, 18)
	halo.width = 5.0
	halo.default_color = Color(color.r, color.g, color.b, 0.45)
	orb.add_child(halo)
	var state: Dictionary = {"left": pierce}
	orb.body_entered.connect(func(body: Node2D) -> void:
		if not is_instance_valid(orb):
			return
		if body.has_method("take_damage"):
			body.call("take_damage", damage, Vector2.RIGHT.rotated(angle), 120.0)
			state["left"] = int(state["left"]) - 1
			if int(state["left"]) <= 0:
				orb.queue_free()
		else:
			orb.queue_free()
	)
	root.add_child(orb)
	orb.global_position = origin
	var destination: Vector2 = origin + Vector2.RIGHT.rotated(angle) * speed * lifetime
	var tween: Tween = orb.create_tween()
	tween.tween_property(orb, "global_position", destination, lifetime)
	tween.tween_callback(orb.queue_free)
	orb.create_tween().tween_property(orb, "rotation", TAU, lifetime)

## 環形衝擊波視覺。
static func _ring_visual(root: Node, center: Vector2, radius: float, color: Color,
		width: float, duration: float) -> void:
	if root == null or not is_instance_valid(root):
		return
	var ring: Line2D = Line2D.new()
	ring.points = _circle_points(radius * 0.4, 32)
	ring.width = width
	ring.default_color = color
	ring.z_index = 130
	root.add_child(ring)
	ring.global_position = center
	var tween: Tween = ring.create_tween()
	tween.set_parallel(true)
	tween.tween_property(ring, "scale", Vector2.ONE * 2.5, duration)
	tween.tween_property(ring, "modulate:a", 0.0, duration)
	tween.set_parallel(false)
	tween.tween_callback(ring.queue_free)

## 閃電線視覺。
static func _bolt_visual(root: Node, from_pt: Vector2, to_pt: Vector2, color: Color) -> void:
	if root == null or not is_instance_valid(root):
		return
	var bolt: Line2D = Line2D.new()
	var perp: Vector2 = (to_pt - from_pt).normalized().orthogonal()
	bolt.points = PackedVector2Array([
		from_pt,
		from_pt.lerp(to_pt, 0.35) + perp * randf_range(-22.0, 22.0),
		from_pt.lerp(to_pt, 0.7) + perp * randf_range(-22.0, 22.0),
		to_pt,
	])
	bolt.width = 6.0
	bolt.default_color = color.lightened(0.25)
	bolt.z_index = 140
	root.add_child(bolt)
	var tween: Tween = bolt.create_tween()
	tween.tween_property(bolt, "modulate:a", 0.0, 0.18)
	tween.tween_callback(bolt.queue_free)

static func _forward(player: Node2D) -> Vector2:
	var angle: float = _aim_angle(player)
	return Vector2.RIGHT.rotated(angle)

static func _aim_angle(player: Node2D) -> float:
	if player == null or not is_instance_valid(player):
		return 0.0
	var pivot: Node2D = player.get_node_or_null("WeaponPivot") as Node2D
	if pivot != null:
		return pivot.global_rotation
	return 0.0

static func _circle_points(radius: float, segments: int) -> PackedVector2Array:
	var points: PackedVector2Array = PackedVector2Array()
	for i: int in range(segments + 1):
		var angle: float = TAU * float(i) / float(segments)
		points.append(Vector2(cos(angle), sin(angle)) * radius)
	return points
