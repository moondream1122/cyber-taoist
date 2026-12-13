class_name EnemyBase
extends CharacterBody2D
## Phase 3 所有賽博妖魔的統一基底（賽博殭屍 / 故障紙人 / 怨靈伺服器）。
##
## 契約（AGENTS.md 第 3 節）：
##   - `collision_layer = 4`（Layer 3: Enemy）、`collision_mask = 3`（Layer 1: World ＋ Layer 2: Player）
##   - 加入 `"enemies"` 群組
##
## 統一提供：血量、受擊白閃、擊退位移、飄浮傷害數字、死亡掉落（數據靈珠／賽博銅錢）、
## 狀態機共用工具（`_move` / `_brake` / `_wall_touch`）與外觀註冊。
##
## 子類別只需覆寫：
##   - `_configure_stats()`：設定血量／移速／掉落率（在 `_ready()` 最早期呼叫）
##   - `_build_look()`：以 Polygon2D / Line2D 生成外觀（掛在 `_visual` 底下）
##   - `_ai_process(delta)`：狀態機主體
##   - `_refresh_look()`：依血量或狀態調整顏色（每幀呼叫）
##   - `_on_death_extra()`：死亡瞬間的額外行為（例如怨靈伺服器的環形彈幕）

const MP_ORB_SCENE: PackedScene = preload("res://scenes/pickups/MpOrb.tscn")
const COIN_PICKUP_SCENE: PackedScene = preload("res://scenes/pickups/CoinPickup.tscn")

const FLASH_TIME: float = 0.08
const FLASH_TINT: Color = Color(2.4, 2.4, 2.4)
const KNOCKBACK_FRICTION: float = 1360.0
const WALL_LAYER_BIT: int = 1
const LOOT_SCATTER: float = 40.0
const DAMAGE_TEXT_COLOR: Color = Color("#FFE600")

# --- 可由子類別的 _configure_stats() 覆寫 ---
var max_hp: int = 30
var move_speed: float = 40.0
var mp_orb_chance: float = 0.45
var coin_chance: float = 0.7
var coin_value: int = 1

# --- 執行期狀態 ---
var hp: int = 1
var player: Node2D = null

var _visual: Node2D
var _sprite: AnimatedSprite2D = null
var _flash_left: float = 0.0
var _knockback: Vector2 = Vector2.ZERO
var _stun_left: float = 0.0
var _shell: Polygon2D = null
var _shell_color: Color = Color("#FF0055")
var _dead: bool = false

# --- 大關主題詞綴狀態（預設皆為中性值，100% 向後相容）---
var _theme_speed_mult: float = 1.0
var _theme_bullet_speed_mult: float = 1.0
var _theme_extra_bullets: int = 0
var _theme_tint: Color = Color.WHITE

func _ready() -> void:
	add_to_group("enemies")
	collision_layer = 4
	collision_mask = 3
	motion_mode = CharacterBody2D.MOTION_MODE_FLOATING
	_configure_stats()
	hp = max_hp
	_visual = Node2D.new()
	_visual.name = "Visual"
	add_child(_visual)
	player = _get_player()
	_build_look()
	_setup_enemy_sprite()

## Phase 7.2：子類別回傳 "enemies/cyber_zombie" 這類 key；空字串＝不啟用精靈圖。
func _sprite_key() -> String:
	return ""

## Boss 會覆寫成 64×64 / 2.5；普通敵人維持 32×32 / 2.0。
func _sprite_frame_size() -> Vector2i:
	return ArtLibrary.FRAME_32

func _sprite_scale() -> float:
	return ArtLibrary.SCALE_CHARACTER

## 有圖才掛 AnimatedSprite2D 並隱藏幾何多邊形；無圖則完全保留原幾何視覺。
func _setup_enemy_sprite() -> void:
	var key: String = _sprite_key()
	if key == "" or _visual == null:
		return
	var sprite: AnimatedSprite2D = ArtLibrary.load_sprite(key, _sprite_frame_size(), 2, 2, _sprite_scale())
	if sprite == null:
		return

	for child: Node in _visual.get_children():
		if child is Polygon2D:
			(child as Polygon2D).visible = false
	_visual.add_child(sprite)
	_sprite = sprite
	_sprite.modulate = _theme_tint
	sprite.play("idle")

## 依移動狀態與方向更新動畫與翻轉（Phase 7.2）。
func _update_sprite() -> void:
	if _sprite == null:
		return
	var moving: bool = velocity.length() > 12.0
	var target_anim: String = "run" if moving else "idle"
	if _sprite.animation != target_anim and _sprite.sprite_frames != null \
			and _sprite.sprite_frames.has_animation(target_anim):
		_sprite.play(target_anim)
	if absf(velocity.x) > 1.0:
		_sprite.flip_h = velocity.x < 0.0

func _physics_process(delta: float) -> void:
	_update_flash(delta)
	# 定身（Phase 7.1 雷法劍修的電磁斬）：期間不行動、只受擊退。
	if _stun_left > 0.0:
		_stun_left = maxf(_stun_left - delta, 0.0)
		_brake(delta)
	else:
		_ai_process(delta)
	_refresh_look()
	_update_sprite()

## 定身 `duration` 秒（取較長者，可被多次延長）。
func stun(duration: float) -> void:
	if _dead or duration <= 0.0:
		return
	_stun_left = maxf(_stun_left, duration)

func is_stunned() -> bool:
	return _stun_left > 0.0

# ---------------------------------------------------------------------------
# 子類別掛鉤（預設為空實作）
# ---------------------------------------------------------------------------
func _configure_stats() -> void:
	pass

func _build_look() -> void:
	pass

func _ai_process(_delta: float) -> void:
	pass

func _refresh_look() -> void:
	if _shell != null:
		_shell.color = _shell_color.lerp(Color("#0A0409"), 1.0 - hp_ratio())

func _on_death_extra() -> void:
	pass

# ---------------------------------------------------------------------------
# 受擊
# ---------------------------------------------------------------------------
func take_damage(amount: int, knockback_dir: Vector2 = Vector2.ZERO, knockback_force: float = 0.0) -> void:
	if _dead or amount <= 0:
		return
	hp = maxi(hp - amount, 0)
	_flash_left = FLASH_TIME
	modulate = FLASH_TINT
	if knockback_force > 0.0 and knockback_dir.length() > 0.01:
		_knockback += knockback_dir.normalized() * knockback_force
	DamageNumber.spawn(_effects_root(), global_position, amount, DAMAGE_TEXT_COLOR)
	EventBus.enemy_damaged.emit(self, amount, hp)
	if hp <= 0:
		_die()

func _update_flash(delta: float) -> void:
	if _flash_left <= 0.0:
		return
	_flash_left = maxf(_flash_left - delta, 0.0)
	if _flash_left <= 0.0:
		modulate = Color.WHITE

func _die() -> void:
	if _dead:
		return
	_dead = true
	set_physics_process(false)
	_on_death_extra()
	var p: Node2D = _get_player()
	if p != null and bool(p.get("li_fire_active")):
		_trigger_li_fire_blast()
	_drop_loot()
	EventBus.enemy_died.emit(self, global_position)
	AudioManager.play_sfx("enemy_down", randf_range(0.9, 1.1), -6.0)
	queue_free()

## Phase 8「離火劫」：妖魔死亡時引爆離火餘燼，清除周圍敵彈並傷敵。
func _trigger_li_fire_blast() -> void:
	const LI_FIRE_RADIUS: float = 136.0
	const LI_FIRE_DAMAGE: int = 10
	var tree: SceneTree = get_tree()
	var center: Vector2 = global_position

	for node: Node in tree.get_nodes_in_group("enemy_bullets"):
		var bullet: Node2D = node as Node2D
		if bullet == null or not is_instance_valid(bullet):
			continue
		if bullet.global_position.distance_to(center) <= LI_FIRE_RADIUS:
			bullet.queue_free()

	for node: Node in tree.get_nodes_in_group("enemies"):
		var enemy: Node2D = node as Node2D
		if enemy == null or not is_instance_valid(enemy) or enemy == self:
			continue
		var offset: Vector2 = enemy.global_position - center
		if offset.length() > LI_FIRE_RADIUS:
			continue
		if enemy.has_method("take_damage"):
			enemy.call("take_damage", LI_FIRE_DAMAGE, offset.normalized(), 220.0)

	var root: Node = _effects_root()
	if root == null:
		return
	var ring: Line2D = Line2D.new()
	ring.points = _circle_points(LI_FIRE_RADIUS * 0.35, 24)
	ring.width = 10.0
	ring.default_color = Color("#FF5500")
	ring.z_index = 140
	root.add_child(ring)
	ring.global_position = center
	var tween: Tween = ring.create_tween()
	tween.set_parallel(true)
	tween.tween_property(ring, "scale", Vector2.ONE * 2.9, 0.25)
	tween.tween_property(ring, "modulate:a", 0.0, 0.25)
	tween.set_parallel(false)
	tween.tween_callback(ring.queue_free)

func hp_ratio() -> float:
	if max_hp <= 0:
		return 0.0
	return clampf(float(hp) / float(max_hp), 0.0, 1.0)

## Phase 4：依層數倍率強化（由 DungeonGenerator 生成波次後呼叫）。
func scale_stats(multiplier: float) -> void:
	if multiplier <= 1.0:
		return
	max_hp = maxi(int(round(float(max_hp) * multiplier)), 1)
	hp = max_hp

## 大關主題變體詞綴：放大血量／移速／彈速／額外彈數／銅錢與精靈色調。
## 注意：色調只套於 `_sprite.modulate` 或降級時的 `_shell.modulate`，絕不設於根節點 `modulate`，
## 避免受擊閃白 `_update_flash()` 回復 `Color.WHITE` 時被洗掉。
func apply_theme_modifiers(mods: Dictionary) -> void:
	if mods.is_empty():
		return
	if mods.has("hp_mult"):
		var hp_mult: float = float(mods["hp_mult"])
		if hp_mult > 0.0:
			max_hp = maxi(int(round(float(max_hp) * hp_mult)), 1)
			hp = maxi(int(round(float(hp) * hp_mult)), 1)
	if mods.has("speed_mult"):
		var speed_mult: float = float(mods["speed_mult"])
		if speed_mult > 0.0:
			_theme_speed_mult = speed_mult
			move_speed *= speed_mult
	if mods.has("bullet_speed_mult"):
		var bullet_speed_mult: float = float(mods["bullet_speed_mult"])
		if bullet_speed_mult > 0.0:
			_theme_bullet_speed_mult = bullet_speed_mult
	if mods.has("extra_bullets"):
		_theme_extra_bullets = maxi(int(mods["extra_bullets"]), 0)
	if mods.has("coin_bonus") and coin_value > 0:
		coin_value = maxi(coin_value + int(mods["coin_bonus"]), 1)
	if mods.has("sprite_tint") and mods["sprite_tint"] is Color:
		_theme_tint = mods["sprite_tint"] as Color
		_apply_theme_tint()

func _apply_theme_tint() -> void:
	if _sprite != null:
		_sprite.modulate = _theme_tint
	elif _shell != null:
		_shell.modulate = _theme_tint

func is_dead() -> bool:
	return _dead

# ---------------------------------------------------------------------------
# 掉落（Phase 3）
# ---------------------------------------------------------------------------
func _drop_loot() -> void:
	var root: Node = _effects_root()
	if root == null:
		return
	if randf() <= mp_orb_chance:
		_spawn_loot(root, MP_ORB_SCENE)
	if randf() <= coin_chance:
		var coin: Node2D = _spawn_loot(root, COIN_PICKUP_SCENE)
		if coin != null:
			var p: Node2D = _get_player()
			var coin_mult: int = maxi(int(p.get("coin_drop_mult")), 1) if p != null else 1
			coin.call("configure_amount", coin_value * coin_mult)

## 延後掛載：敵人被子彈打死時，`_die()` 是在子彈 `body_entered` 的物理查詢沖刷期內被呼叫的。
## 此刻同步 `add_child()` 一個 Area2D 會噴「flushing queries / Function blocked during in/out signal」。
## 因此把掛載與座標都排進延遲佇列；Godot 訊息佇列為 FIFO，
## 「先 add_child、後設 global_position」的順序仍然成立。
func _spawn_loot(root: Node, scene: PackedScene) -> Node2D:
	var node: Node2D = scene.instantiate() as Node2D
	var spawn_pos: Vector2 = global_position + Vector2(
		randf_range(-LOOT_SCATTER, LOOT_SCATTER),
		randf_range(-LOOT_SCATTER, LOOT_SCATTER)
	)
	root.call_deferred("add_child", node)
	node.set_deferred("global_position", spawn_pos)
	return node

# ---------------------------------------------------------------------------
# 狀態機共用工具
# ---------------------------------------------------------------------------
## 移動：把「期望速度」與「擊退殘量」相加後呼叫 move_and_slide()。
func _move(desired: Vector2, delta: float) -> void:
	_knockback = _knockback.move_toward(Vector2.ZERO, KNOCKBACK_FRICTION * delta)
	velocity = desired + _knockback
	move_and_slide()

## 靜止（僅保留擊退衰減）。
func _brake(delta: float) -> void:
	_move(Vector2.ZERO, delta)

## 是否撞上 Layer 1（World）的牆。俯視角無法用 is_on_wall()（上下牆在 2D 會被判為地板／天花板），
## 因此改為檢查最後一次滑動碰撞的 collider 是否帶有 Layer 1 位元。
func _wall_touch() -> bool:
	for i: int in range(get_slide_collision_count()):
		var collision: KinematicCollision2D = get_slide_collision(i)
		var collider: Object = collision.get_collider()
		if collider is CollisionObject2D:
			var body: CollisionObject2D = collider as CollisionObject2D
			if (body.collision_layer & WALL_LAYER_BIT) != 0:
				return true
	return false

func _get_player() -> Node2D:
	if player != null and is_instance_valid(player):
		return player
	player = get_tree().get_first_node_in_group("player") as Node2D
	return player

func _distance_to_player() -> float:
	var target: Node2D = _get_player()
	if target == null:
		return INF
	return global_position.distance_to(target.global_position)

func _effects_root() -> Node:
	return EffectsRoot.of(self)

# ---------------------------------------------------------------------------
# 程式生成視覺工具
# ---------------------------------------------------------------------------
## 註冊主體色塊，讓基底的自動「受擊變暗」生效。
func _register_shell(shell: Polygon2D, color: Color) -> void:
	_shell = shell
	_shell_color = color

func _add_polygon(points: PackedVector2Array, color: Color) -> Polygon2D:
	var poly: Polygon2D = Polygon2D.new()
	poly.polygon = points
	poly.color = color
	_visual.add_child(poly)
	return poly

func _add_outline(points: PackedVector2Array, color: Color, width: float = 1.0) -> Line2D:
	var line: Line2D = Line2D.new()
	var closed: PackedVector2Array = points.duplicate()
	if points.size() > 0:
		closed.append(points[0])
	line.points = closed
	line.width = width
	line.default_color = color
	_visual.add_child(line)
	return line

func _rect_polygon(half_w: float, half_h: float) -> PackedVector2Array:
	return PackedVector2Array([
		Vector2(-half_w, -half_h),
		Vector2(half_w, -half_h),
		Vector2(half_w, half_h),
		Vector2(-half_w, half_h),
	])

func _circle_points(radius: float, segments: int) -> PackedVector2Array:
	var points: PackedVector2Array = PackedVector2Array()
	for i: int in range(segments + 1):
		var a: float = TAU * float(i) / float(segments)
		points.append(Vector2(cos(a), sin(a)) * radius)
	return points
