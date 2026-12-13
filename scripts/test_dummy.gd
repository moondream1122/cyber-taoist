class_name TestDummy
extends CharacterBody2D
## 測試木樁 — Layer 3（Enemy），加入 "enemies" 群組。
## Phase 2：受擊白閃（modulate 過曝 + Glow）、擊退位移、飄浮傷害數字，
## 並定期朝玩家發射慢速 Layer 5 敵彈（供「桃木劍砍子彈」與「摺扇反彈子彈」驗收）。

const MAX_HP: int = 30
const COLOR_BODY: Color = Color("#3A0A18")
const COLOR_CORE: Color = Color("#FF0055")
const COLOR_EDGE: Color = Color("#FF7AA8")
const COLOR_TOP: Color = Color("#FFE600")
const COLOR_DAMAGE_TEXT: Color = Color("#FFE600")

const ENEMY_BULLET_SCENE: PackedScene = preload("res://scenes/weapons/EnemyBullet.tscn")
const FIRE_INTERVAL: float = 2.2
const BULLET_SPEED: float = 220.0
const BULLET_DAMAGE: int = 1
const KNOCKBACK_FRICTION: float = 1280.0
const FLASH_TIME: float = 0.08
const FLASH_TINT: Color = Color(2.4, 2.4, 2.4)

var hp: int = MAX_HP

var _core: Polygon2D
var _body: Polygon2D
var _fire_timer: float = 0.0
var _flash_left: float = 0.0

func _ready() -> void:
	add_to_group("enemies")
	_build_visual()
	_fire_timer = randf_range(0.8, FIRE_INTERVAL)

func _physics_process(delta: float) -> void:
	_update_knockback(delta)
	_update_flash(delta)
	_update_fire(delta)

# ---------------------------------------------------------------------------
# 擊退
# ---------------------------------------------------------------------------
func _update_knockback(delta: float) -> void:
	if velocity.length() <= 1.0:
		velocity = Vector2.ZERO
		return
	velocity = velocity.move_toward(Vector2.ZERO, KNOCKBACK_FRICTION * delta)
	move_and_slide()

# ---------------------------------------------------------------------------
# 受擊白閃
# ---------------------------------------------------------------------------
func _update_flash(delta: float) -> void:
	if _flash_left <= 0.0:
		return
	_flash_left = maxf(_flash_left - delta, 0.0)
	if _flash_left <= 0.0:
		modulate = Color.WHITE

# ---------------------------------------------------------------------------
# 定期朝玩家發射慢速測試彈
# ---------------------------------------------------------------------------
func _update_fire(delta: float) -> void:
	_fire_timer -= delta
	if _fire_timer > 0.0:
		return
	_fire_timer = FIRE_INTERVAL
	_fire_at_player()

func _fire_at_player() -> void:
	var player: Node2D = get_tree().get_first_node_in_group("player") as Node2D
	if player == null:
		return
	var to_player: Vector2 = player.global_position - global_position
	if to_player.length() < 1.0:
		return

	var bullet: Node2D = ENEMY_BULLET_SCENE.instantiate() as Node2D
	bullet.call("configure", to_player.angle(), BULLET_SPEED, BULLET_DAMAGE)

	var container: Node = get_tree().current_scene
	if container == null:
		container = get_parent()
	container.add_child(bullet)
	bullet.global_position = global_position + to_player.normalized() * 48.0

# ---------------------------------------------------------------------------
# 受擊
# ---------------------------------------------------------------------------
func take_damage(amount: int, knockback_dir: Vector2 = Vector2.ZERO, knockback_force: float = 0.0) -> void:
	if hp <= 0:
		return
	hp = maxi(hp - amount, 0)
	_refresh_damage_look()

	_flash_left = FLASH_TIME
	modulate = FLASH_TINT

	if knockback_force > 0.0 and knockback_dir.length() > 0.01:
		velocity += knockback_dir.normalized() * knockback_force

	DamageNumber.spawn(_effects_root(), global_position, amount, COLOR_DAMAGE_TEXT)
	EventBus.enemy_damaged.emit(self, amount, hp)

	if hp <= 0:
		_die()

func _die() -> void:
	EventBus.enemy_died.emit(self, global_position)
	queue_free()

func _effects_root() -> Node:
	return EffectsRoot.of(self)

# ---------------------------------------------------------------------------
# 程式生成視覺
# ---------------------------------------------------------------------------
func _build_visual() -> void:
	_body = Polygon2D.new()
	_body.polygon = _rect_polygon(72.0, 72.0)
	_body.color = COLOR_BODY
	add_child(_body)

	_core = Polygon2D.new()
	_core.polygon = _rect_polygon(32.0, 32.0)
	_core.color = COLOR_CORE
	add_child(_core)

	var frame: Line2D = Line2D.new()
	frame.points = PackedVector2Array([
		Vector2(-36.0, -36.0),
		Vector2(36.0, -36.0),
		Vector2(36.0, 36.0),
		Vector2(-36.0, 36.0),
		Vector2(-36.0, -36.0),
	])
	frame.width = 4.0
	frame.default_color = COLOR_EDGE
	add_child(frame)

	var top_light: Polygon2D = Polygon2D.new()
	top_light.polygon = PackedVector2Array([
		Vector2(-16.0, -48.0),
		Vector2(16.0, -48.0),
		Vector2(0.0, -32.0),
	])
	top_light.color = COLOR_TOP
	add_child(top_light)

func _refresh_damage_look() -> void:
	var ratio: float = float(hp) / float(MAX_HP)
	if _body != null:
		_body.color = COLOR_BODY.lerp(Color("#0B0308"), 1.0 - ratio)
	if _core != null:
		_core.color = COLOR_CORE.lerp(Color("#5A0A22"), 1.0 - ratio)

func _rect_polygon(half_w: float, half_h: float) -> PackedVector2Array:
	return PackedVector2Array([
		Vector2(-half_w, -half_h),
		Vector2(half_w, -half_h),
		Vector2(half_w, half_h),
		Vector2(-half_w, half_h),
	])
