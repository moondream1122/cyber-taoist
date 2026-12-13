class_name EnemyBullet
extends Area2D
## 敵方彈幕 — Layer 5（EnemyBullet），遮罩 Layer 1（World）＋ Layer 2（Player）。
## 加入 "enemy_bullets" 群組，供桃木劍刀光清除、摺扇扇風反彈判定。
## 被摺扇反射後：改為 Layer 4（PlayerBullet）、遮罩 World＋Enemy，並轉為玩家傷害。
## 距離／速度以原生 1080p 邏輯像素為單位（原 480x270 值 ×4）。

const DEFAULT_LIFETIME: float = 6.0

var speed: float = 220.0
var direction: Vector2 = Vector2.LEFT
var damage: int = 1
var lifetime: float = DEFAULT_LIFETIME
var color: Color = Color("#FF0055")
var reflected: bool = false
## Phase 8：是否已被玩家擦彈感應消耗（避免同一顆子彈重複充能）。
var grazed: bool = false
## Phase 11.4：撞牆／石柱時原地分裂為上下左右 4 方向高速十字彈。
var split_cross_on_wall: bool = false
## 電子符陣結界減速狀態。
var array_slowed: bool = false

var _array_slow_timer: float = 0.0
var _life_remaining: float = DEFAULT_LIFETIME
var _core: Polygon2D
var _edge: Line2D

var _art_sprite: Node2D = null
var _art_tried: bool = false

func _ready() -> void:
	call_deferred("_attach_art")
	body_entered.connect(_on_body_entered)
	add_to_group("enemy_bullets")
	_life_remaining = lifetime
	_build_visual()

## 必須在 add_child() 之前呼叫。
func configure(angle: float, p_speed: float, p_damage: int) -> void:
	direction = Vector2.RIGHT.rotated(angle)
	speed = p_speed
	damage = p_damage
	rotation = angle

## 摺扇反彈：轉向、提速、改層級與顏色。
## damage_mult > 1.2 時為「太極逆轉」強化反彈（更高傷害／速度與金色視覺）。
func reflect(new_direction: Vector2, damage_mult: float = 1.0) -> void:
	if reflected:
		return
	reflected = true
	grazed = true
	array_slowed = false
	_array_slow_timer = 0.0
	modulate = Color.WHITE
	direction = new_direction.normalized()
	damage = maxi(int(round(3.0 * maxf(damage_mult, 1.0))), 3)
	if damage_mult > 1.2:
		speed = 1120.0
		scale = Vector2(1.25, 1.25)
		color = Color("#FFE600")
	else:
		speed = 920.0
		color = Color("#3CE8B8")
	collision_layer = 8
	collision_mask = 5
	rotation = direction.angle()
	remove_from_group("enemy_bullets")
	add_to_group("player_bullets")
	_apply_visual()
	AudioManager.play_sfx("reflect", 1.0, -3.0)

## 電子符陣結界內減速：持續刷新減速計時並染上寒青濾鏡。
func apply_array_slow(duration: float = 0.16) -> void:
	if reflected:
		return
	_array_slow_timer = maxf(_array_slow_timer, duration)
	if not array_slowed:
		array_slowed = true
		modulate = Color(0.55, 0.95, 1.25, 1.0)

func _physics_process(delta: float) -> void:
	if array_slowed and not reflected:
		_array_slow_timer -= delta
		if _array_slow_timer <= 0.0:
			array_slowed = false
			modulate = Color.WHITE
	var move_mult: float = 0.52 if (array_slowed and not reflected) else 1.0
	global_position += direction * (speed * move_mult) * delta
	_life_remaining -= delta
	if _life_remaining <= 0.0:
		queue_free()

func _on_body_entered(body: Node2D) -> void:
	# Phase 11.4：碰牆爆裂十字彈（World = Layer 1）。
	if split_cross_on_wall and body is CollisionObject2D:
		var collider: CollisionObject2D = body as CollisionObject2D
		if (collider.collision_layer & 1) != 0:
			_split_cross()
			queue_free()
			return
	if body.has_method("take_damage"):
		body.call("take_damage", damage)
	queue_free()

## 分裂為 4 方向高速十字彈（物理查詢沖刷期內一律延遲掛載／設座標）。
func _split_cross() -> void:
	var root: Node = EffectsRoot.of(self)
	if root == null:
		return
	var spawn: Vector2 = global_position
	for i: int in range(4):
		var angle: float = float(i) * PI * 0.5
		var child: EnemyBullet = EnemyBullet.new()
		child.name = "CrossBullet_%d" % i
		child.color = Color("#FFB000")
		child.configure(angle, 520.0, maxi(damage - 1, 1))
		child.scale = Vector2(0.72, 0.72)
		root.call_deferred("add_child", child)
		child.set_deferred("global_position", spawn)
	AudioManager.play_sfx("shotgun", 1.25, -8.0)

func _build_visual() -> void:
	_core = Polygon2D.new()
	_core.polygon = PackedVector2Array([
		Vector2(20.0, 0.0),
		Vector2(0.0, 14.0),
		Vector2(-16.0, 0.0),
		Vector2(0.0, -14.0),
	])
	_core.color = color
	add_child(_core)

	_edge = Line2D.new()
	_edge.points = PackedVector2Array([
		Vector2(20.0, 0.0),
		Vector2(0.0, 14.0),
		Vector2(-16.0, 0.0),
		Vector2(0.0, -14.0),
		Vector2(20.0, 0.0),
	])
	_edge.width = 4.0
	_edge.default_color = color.lightened(0.45)
	add_child(_edge)

func _apply_visual() -> void:
	if _core != null:
		_core.color = color
	if _edge != null:
		_edge.default_color = color.lightened(0.45)


## Phase 7.2：精靈圖（有圖才掛；缺圖保留幾何）。
func _attach_art() -> void:
	if _art_tried:
		return
	_art_tried = true
	var key: String = "projectiles/enemy_glitch"
	if key == "weapons/__WEAPON__":
		var weapon: WeaponData = get("data")
		if weapon == null:
			return
		key = ArtLibrary.weapon_key(weapon.weapon_name)
		if key == "":
			return
	_art_sprite = ArtLibrary.load_sprite(key, Vector2i(16, 16), 1, 0, 2.0)
	if _art_sprite == null:
		return
	_art_sprite.position = Vector2.ZERO
	add_child(_art_sprite)
	_art_sprite.play("idle")
	for child: Node in get_children():
		if child is Polygon2D or child is Line2D:
			(child as CanvasItem).visible = false
