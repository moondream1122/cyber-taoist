class_name Bullet
extends Area2D
## 玩家子彈 — Layer 4（PlayerBullet），遮罩 Layer 1（World）＋ Layer 3（Enemy）。
## 顏色、傷害、速度、擊退力道與壽命皆由 WeaponData 決定。
## 效能：命中或逾時立即 queue_free()。距離以原生 1080p 邏輯像素為單位。

const DEFAULT_LIFETIME: float = 2.5

var speed: float = 1040.0
var damage: int = 3
var direction: Vector2 = Vector2.RIGHT
var lifetime: float = DEFAULT_LIFETIME
var color: Color = Color("#FFE600")
var knockback_force: float = 160.0
var overcharged: bool = false
var pierce_left: int = 0

var _life_remaining: float = DEFAULT_LIFETIME
var _hit_body_ids: Dictionary = {}

var _art_sprite: Node2D = null
var _art_tried: bool = false

func _ready() -> void:
	add_to_group("player_bullets")
	call_deferred("_attach_art")
	body_entered.connect(_on_body_entered)
	_life_remaining = lifetime
	_build_visual()

## 穿過電子符釘／符陣時觸發高壓增幅（每發子彈僅強化一次）。
func apply_overcharge(damage_mult: float = 1.35, speed_mult: float = 1.20, extra_pierce: int = 1) -> void:
	if overcharged:
		return
	overcharged = true
	damage = maxi(int(round(float(damage) * damage_mult)), damage + 1)
	speed *= speed_mult
	pierce_left += maxi(extra_pierce, 0)
	scale *= 1.22
	modulate = Color(1.25, 1.15, 0.72, 1.0)

## 必須在 add_child() 之前呼叫，讓 _ready() 用最終參數建立視覺。
func configure(angle: float, p_speed: float, p_damage: int, p_lifetime: float, p_color: Color, p_knockback: float) -> void:
	direction = Vector2.RIGHT.rotated(angle)
	speed = p_speed
	damage = p_damage
	lifetime = p_lifetime
	color = p_color
	knockback_force = p_knockback
	rotation = angle
	_life_remaining = p_lifetime

func _physics_process(delta: float) -> void:
	global_position += direction * speed * delta
	_life_remaining -= delta
	if _life_remaining <= 0.0:
		queue_free()

func _on_body_entered(body: Node2D) -> void:
	if body == null or not is_instance_valid(body):
		return
	if body is CollisionObject2D and ((body as CollisionObject2D).collision_layer & 1) != 0 and not body.has_method("take_damage"):
		queue_free()
		return
	if body.has_method("take_damage"):
		var id: int = body.get_instance_id()
		if _hit_body_ids.has(id):
			return
		_hit_body_ids[id] = true
		body.call("take_damage", damage, direction, knockback_force)
		if pierce_left > 0:
			pierce_left -= 1
			return
	queue_free()

func _build_visual() -> void:
	var core: Polygon2D = Polygon2D.new()
	core.polygon = PackedVector2Array([
		Vector2(24.0, 0.0),
		Vector2(0.0, 12.0),
		Vector2(-16.0, 0.0),
		Vector2(0.0, -12.0),
	])
	core.color = color
	add_child(core)

	var edge: Line2D = Line2D.new()
	edge.points = PackedVector2Array([
		Vector2(24.0, 0.0),
		Vector2(0.0, 12.0),
		Vector2(-16.0, 0.0),
		Vector2(0.0, -12.0),
		Vector2(24.0, 0.0),
	])
	edge.width = 4.0
	edge.default_color = color.lightened(0.55)
	add_child(edge)


## Phase 7.2：精靈圖（有圖才掛；缺圖保留幾何）。
func _attach_art() -> void:
	if _art_tried:
		return
	_art_tried = true
	var key: String = "projectiles/player_talisman"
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
