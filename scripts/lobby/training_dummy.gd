class_name TrainingDummy
extends CharacterBody2D
## 賽博練功木樁（Phase 7.1）— 大廳專用靶樁。
##
## 契約：`Layer 3 (Enemy)`、`mask = 3`、群組 `"enemies"`（讓玩家自動瞄準可鎖定）。
## 特性：高血量、**永不死亡**（打完自動回滿）、脫離受擊 1.2 秒後每秒回復 15 點，
##       不會攻擊、不掉落戰利品。

const MAX_HP: int = 80
const REGEN_DELAY: float = 1.2
const REGEN_PER_SECOND: float = 15.0
const FLASH_TIME: float = 0.08
const FLASH_TINT: Color = Color(2.4, 2.4, 2.4)

const COLOR_BODY: Color = Color("#2A0A16")
const COLOR_RING: Color = Color("#FF0055")
const COLOR_POST: Color = Color("#1E243B")

var hp: int = MAX_HP
var max_hp: int = MAX_HP

var _flash_left: float = 0.0
var _regen_delay_left: float = 0.0
var _regen_accum: float = 0.0

var _art_sprite: Node2D = null
var _art_tried: bool = false

func _ready() -> void:
	call_deferred("_attach_art")
	add_to_group("enemies")
	collision_layer = 4
	collision_mask = 3
	motion_mode = CharacterBody2D.MOTION_MODE_FLOATING
	_build_shape()
	_build_visual()

func _physics_process(delta: float) -> void:
	if _flash_left > 0.0:
		_flash_left = maxf(_flash_left - delta, 0.0)
		if _flash_left <= 0.0:
			modulate = Color.WHITE
	_update_regen(delta)

func _update_regen(delta: float) -> void:
	if hp >= max_hp:
		return
	if _regen_delay_left > 0.0:
		_regen_delay_left = maxf(_regen_delay_left - delta, 0.0)
		return
	_regen_accum += delta
	if _regen_accum < 1.0:
		return
	_regen_accum = 0.0
	hp = mini(hp + int(REGEN_PER_SECOND), max_hp)

func take_damage(amount: int, knockback_dir: Vector2 = Vector2.ZERO, knockback_force: float = 0.0) -> void:
	if amount <= 0:
		return
	hp = maxi(hp - amount, 1)
	if hp <= 1:
		hp = max_hp  # 永不死：打完自動滿血
	_regen_delay_left = REGEN_DELAY
	_regen_accum = 0.0
	_flash_left = FLASH_TIME
	modulate = FLASH_TINT
	if knockback_dir.length() > 0.01 and knockback_force > 0.0:
		velocity += knockback_dir.normalized() * minf(knockback_force, 120.0)
		move_and_slide()
	DamageNumber.spawn(_effects_root(), global_position, amount, Color("#FFE600"))
	EventBus.enemy_damaged.emit(self, amount, hp)

func _effects_root() -> Node:
	return EffectsRoot.of(self)

# ---------------------------------------------------------------------------
# 視覺
# ---------------------------------------------------------------------------
func _build_shape() -> void:
	var shape: CollisionShape2D = CollisionShape2D.new()
	var rect: RectangleShape2D = RectangleShape2D.new()
	rect.size = Vector2(72.0, 72.0)
	shape.shape = rect
	add_child(shape)

func _build_visual() -> void:
	var post: Polygon2D = Polygon2D.new()
	post.polygon = PackedVector2Array([
		Vector2(-16.0, -8.0), Vector2(16.0, -8.0),
		Vector2(16.0, 40.0), Vector2(-16.0, 40.0),
	])
	post.color = COLOR_POST
	add_child(post)

	for i: int in range(3):
		var ring: Line2D = Line2D.new()
		ring.points = PackedVector2Array()
		var radius: float = 34.0 - float(i) * 10.0
		for j: int in range(25):
			var a: float = TAU * float(j) / 24.0
			ring.points.append(Vector2(cos(a), sin(a)) * radius)
		ring.width = 4.0
		ring.default_color = COLOR_RING.lerp(COLOR_POST, float(i) * 0.25)
		add_child(ring)

	var core: Polygon2D = Polygon2D.new()
	core.polygon = PackedVector2Array([
		Vector2(0.0, -12.0), Vector2(12.0, 0.0),
		Vector2(0.0, 12.0), Vector2(-12.0, 0.0),
	])
	core.color = Color("#FFE600")
	add_child(core)

	var label: Label = Label.new()
	label.text = "練功木樁"
	label.size = Vector2(240.0, 40.0)
	label.position = Vector2(-120.0, -86.0)
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.add_theme_font_override("font", CyberUI.heading_font())
	label.add_theme_font_size_override("font_size", 26)
	label.add_theme_color_override("font_color", Color(1.0, 0.4, 0.55, 0.95))
	label.add_theme_color_override("font_outline_color", Color("#0D0B14"))
	label.add_theme_constant_override("outline_size", 10)
	add_child(label)


## Phase 7.2：精靈圖（有圖才掛；缺圖保留幾何）。
func _attach_art() -> void:
	if _art_tried:
		return
	_art_tried = true
	var key: String = "props/test_dummy"
	if key == "weapons/__WEAPON__":
		var weapon: WeaponData = get("data")
		if weapon == null:
			return
		key = ArtLibrary.weapon_key(weapon.weapon_name)
		if key == "":
			return
	_art_sprite = ArtLibrary.load_sprite(key, Vector2i(32, 32), 1, 0, 2.0)
	if _art_sprite == null:
		return
	_art_sprite.position = Vector2(0.0, -6.0)
	add_child(_art_sprite)
	_art_sprite.play("idle")
	for child: Node in get_children():
		if child is Polygon2D or child is Line2D:
			(child as CanvasItem).visible = false
