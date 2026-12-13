class_name ShopStand
extends Area2D
## 賽博黑市・販賣台（Phase 5.4）— Layer 6（Pickup）。
##
## 契約：`collision_layer = 32`、`collision_mask = 2`，採距離判定（與其他拾取物一致）。
## 玩家靠近顯示「商品名／效果／價格」，按 `E` 花費賽博銅錢購買；銅錢不足時價格閃紅。

signal purchased(item_id: String)

enum Item { HEAL, MP, MYSTERY }

const PROMPT_RADIUS: float = 150.0
const WEAPON_SCENE: PackedScene = preload("res://scenes/pickups/WeaponPickup.tscn")
const COLOR_COUNTER: Color = Color("#2A1A4A")
const COLOR_GOLD: Color = Color("#FFD700")
const COLOR_DENY: Color = Color("#FF0033")
const LABEL_WIDTH: float = 480.0

var item: int = Item.HEAL
var price: int = 5

var _title: String = ""
var _desc: String = ""
var _accent: Color = COLOR_GOLD
var _sold: bool = false
var _in_reach: bool = false
var _bob: float = 0.0
var _icon_root: Node2D
var _name_label: Label
var _desc_label: Label
var _price_label: Label

var _art_sprite: Node2D = null
var _art_tried: bool = false

func _ready() -> void:
	call_deferred("_attach_art")
	collision_layer = 32
	collision_mask = 2
	monitorable = true
	add_to_group("shop_stands")
	_setup_item()
	_build_shape()
	_build_visual()
	_build_labels()

func _setup_item() -> void:
	match item:
		Item.HEAL:
			_title = "陽壽修復丹"
			_desc = "回復 2 點陽壽"
			_accent = Color("#FF3B6B")
			price = 4
		Item.MP:
			_title = "超頻靈力電池"
			_desc = "靈力全部回滿"
			_accent = Color("#00F0FF")
			price = 3
		_:
			if GameManager.is_artifact_mode():
				# Phase 11：煉器模式下盲盒改為「太古部件匣」。
				_title = "太古部件匣"
				_desc = "必得藍～紫法器部件"
				_accent = CyberUI.PURPLE
				price = 6
			else:
				_title = "黑市道法盲盒"
				_desc = "隨機武器或道術天賦"
				_accent = COLOR_GOLD
				price = 8

func _build_shape() -> void:
	var shape: CollisionShape2D = CollisionShape2D.new()
	var circle: CircleShape2D = CircleShape2D.new()
	circle.radius = 44.0
	shape.shape = circle
	add_child(shape)

# ---------------------------------------------------------------------------
# 每幀：懸浮、靠近顯示、E 購買
# ---------------------------------------------------------------------------
func _process(delta: float) -> void:
	if _sold:
		return
	_bob += delta
	_icon_root.position.y = sin(_bob * 2.6) * 8.0

	var player: Node2D = _get_player()
	if player == null:
		return
	var in_reach: bool = global_position.distance_to(player.global_position) <= PROMPT_RADIUS
	if in_reach != _in_reach:
		_in_reach = in_reach
		_name_label.visible = in_reach
		_desc_label.visible = in_reach
		_price_label.visible = in_reach
	if _in_reach and Input.is_action_just_pressed("interact"):
		_try_purchase(player)

func _try_purchase(player: Node2D) -> void:
	if _sold or player == null:
		return
	var currency: int = int(player.get("currency"))
	if currency < price:
		_flash_insufficient()
		return
	if not bool(player.call("spend_currency", price)):
		_flash_insufficient()
		return
	_apply_purchase(player)

func _apply_purchase(player: Node2D) -> void:
	match item:
		Item.HEAL:
			player.call("heal", 2)
		Item.MP:
			player.call("refill_mp")
		_:
			if GameManager.is_artifact_mode():
				_grant_artifact_box(player)
			else:
				_grant_mystery(player)
	AudioManager.play_sfx("buy", 1.0, -3.0)
	EventBus.shop_purchased.emit(_item_id(), price)
	_sold = true
	_play_sold_flash()

## Phase 11：煉器模式的「太古部件匣」——必得藍或紫品質部件。
func _grant_artifact_box(_player: Node2D) -> void:
	var archetype: String = GameManager.artifact_archetype
	if archetype == "":
		archetype = ArtifactAssembler.ARCHETYPE_SWORD
	var rarity: int = ArtifactPartData.Rarity.BLUE if randf() < 0.55 else ArtifactPartData.Rarity.PURPLE
	var slot: int = randi_range(0, 2)
	var part: ArtifactPartData = ArtifactAffixLibrary.generate_part(archetype, slot, rarity)
	var root: Node = EffectsRoot.of(self)
	if root == null:
		return
	var node: ArtifactPartPickup = ArtifactPartPickup.new()
	node.name = "ArtifactPartCrate"
	node.configure(part)
	# AGENTS.md §6.2-1：一律延遲掛載並延遲設定座標。
	root.call_deferred("add_child", node)
	node.set_deferred("global_position", global_position + Vector2(0.0, 112.0))

func _item_id() -> String:
	match item:
		Item.HEAL:
			return "heal"
		Item.MP:
			return "mp"
		_:
			return "mystery"

## 盲盒：50% 掉一把隨機武器在攤位旁，50% 直接賦予一個尚未滿層的道術天賦。
func _grant_mystery(player: Node2D) -> void:
	var stacks: Dictionary = player.get("perk_stacks") as Dictionary
	var candidates: Array[PerkData] = []
	for perk: PerkData in PerkLibrary.build_all():
		if not perk.is_maxed(int(stacks.get(perk.id, 0))):
			candidates.append(perk)

	if candidates.is_empty() or randf() < 0.5:
		var library: Array[WeaponData] = WeaponLibrary.build_all()
		var data: WeaponData = library[randi_range(0, library.size() - 1)]
		var node: Node2D = WEAPON_SCENE.instantiate() as Node2D
		node.call("configure", data)
		var root: Node = EffectsRoot.of(self)
		if root != null:
			root.add_child(node)
			node.global_position = global_position + Vector2(0.0, 96.0)
	else:
		var pick: PerkData = candidates[randi_range(0, candidates.size() - 1)]
		player.call("apply_perk", pick)

func _flash_insufficient() -> void:
	_price_label.add_theme_color_override("font_color", COLOR_DENY)
	_price_label.scale = Vector2(1.15, 1.15)
	var tween: Tween = create_tween()
	tween.tween_property(_price_label, "scale", Vector2.ONE, 0.18)
	tween.tween_callback(_restore_price_color)

func _restore_price_color() -> void:
	if _price_label != null:
		_price_label.add_theme_color_override("font_color", COLOR_GOLD)

func _play_sold_flash() -> void:
	_name_label.visible = false
	_desc_label.visible = false
	_price_label.visible = false

	var ring: Line2D = Line2D.new()
	ring.points = PackedVector2Array()
	for i: int in range(25):
		var a: float = TAU * float(i) / 24.0
		ring.points.append(Vector2(cos(a), sin(a)) * 40.0)
	ring.width = 6.0
	ring.default_color = COLOR_GOLD
	ring.z_index = 120
	add_child(ring)

	var flash: Polygon2D = Polygon2D.new()
	var points: PackedVector2Array = PackedVector2Array()
	for i: int in range(12):
		var a: float = TAU * float(i) / 12.0
		points.append(Vector2(cos(a), sin(a)) * 26.0)
	flash.polygon = points
	flash.color = Color(1.0, 0.9, 0.4, 0.6)
	ring.add_child(flash)

	var tween: Tween = create_tween()
	tween.set_parallel(true)
	tween.tween_property(ring, "scale", Vector2.ONE * 3.0, 0.35)
	tween.tween_property(ring, "modulate:a", 0.0, 0.35)
	tween.tween_property(_visual, "modulate:a", 0.0, 0.35)
	tween.set_parallel(false)
	tween.tween_callback(queue_free)

# ---------------------------------------------------------------------------
# 程式生成視覺
# ---------------------------------------------------------------------------
var _visual: Node2D

func _build_visual() -> void:
	_visual = Node2D.new()
	_visual.name = "Visual"
	add_child(_visual)

	# 櫃台底座。
	var counter: Polygon2D = Polygon2D.new()
	counter.polygon = PackedVector2Array([
		Vector2(-60.0, 10.0),
		Vector2(60.0, 10.0),
		Vector2(60.0, 46.0),
		Vector2(-60.0, 46.0),
	])
	counter.color = COLOR_COUNTER
	_visual.add_child(counter)

	var counter_frame: Line2D = Line2D.new()
	counter_frame.points = PackedVector2Array([
		Vector2(-60.0, 10.0),
		Vector2(60.0, 10.0),
		Vector2(60.0, 46.0),
		Vector2(-60.0, 46.0),
		Vector2(-60.0, 10.0),
	])
	counter_frame.width = 4.0
	counter_frame.default_color = _accent
	_visual.add_child(counter_frame)

	# 櫃台上方的商品圖示（會上下懸浮）。
	_icon_root = Node2D.new()
	_icon_root.name = "Icon"
	_icon_root.position = Vector2(0.0, -26.0)
	_visual.add_child(_icon_root)

	var glow: Line2D = Line2D.new()
	var glow_points: PackedVector2Array = PackedVector2Array()
	for i: int in range(17):
		var a: float = TAU * float(i) / 16.0
		glow_points.append(Vector2(cos(a), sin(a)) * 34.0)
	glow.points = glow_points
	glow.width = 3.0
	glow.default_color = Color(_accent.r, _accent.g, _accent.b, 0.5)
	_icon_root.add_child(glow)

	match item:
		Item.HEAL:
			_build_pill_icon()
		Item.MP:
			_build_battery_icon()
		_:
			_build_box_icon()

func _build_pill_icon() -> void:
	var capsule: Polygon2D = Polygon2D.new()
	capsule.polygon = PackedVector2Array([
		Vector2(-22.0, -10.0),
		Vector2(0.0, -10.0),
		Vector2(0.0, 10.0),
		Vector2(-22.0, 10.0),
	])
	capsule.color = _accent
	_icon_root.add_child(capsule)

	var capsule2: Polygon2D = Polygon2D.new()
	capsule2.polygon = PackedVector2Array([
		Vector2(0.0, -10.0),
		Vector2(22.0, -10.0),
		Vector2(22.0, 10.0),
		Vector2(0.0, 10.0),
	])
	capsule2.color = Color("#E8E3F0")
	_icon_root.add_child(capsule2)

func _build_battery_icon() -> void:
	var body: Polygon2D = Polygon2D.new()
	body.polygon = PackedVector2Array([
		Vector2(-16.0, -22.0),
		Vector2(16.0, -22.0),
		Vector2(16.0, 18.0),
		Vector2(-16.0, 18.0),
	])
	body.color = Color(0.06, 0.11, 0.16, 1.0)
	_icon_root.add_child(body)

	var cell: Polygon2D = Polygon2D.new()
	cell.polygon = PackedVector2Array([
		Vector2(-11.0, -17.0),
		Vector2(11.0, -17.0),
		Vector2(11.0, 13.0),
		Vector2(-11.0, 13.0),
	])
	cell.color = _accent
	_icon_root.add_child(cell)

	var bolt: Polygon2D = Polygon2D.new()
	bolt.polygon = PackedVector2Array([
		Vector2(2.0, -14.0),
		Vector2(-8.0, 2.0),
		Vector2(0.0, 2.0),
		Vector2(-2.0, 14.0),
		Vector2(8.0, -2.0),
		Vector2(0.0, -2.0),
	])
	bolt.color = Color("#071A1F")
	_icon_root.add_child(bolt)

func _build_box_icon() -> void:
	var box: Polygon2D = Polygon2D.new()
	box.polygon = PackedVector2Array([
		Vector2(-24.0, -20.0),
		Vector2(24.0, -20.0),
		Vector2(24.0, 20.0),
		Vector2(-24.0, 20.0),
	])
	box.color = Color("#3A2A10")
	_icon_root.add_child(box)

	var frame: Line2D = Line2D.new()
	frame.points = PackedVector2Array([
		Vector2(-24.0, -20.0),
		Vector2(24.0, -20.0),
		Vector2(24.0, 20.0),
		Vector2(-24.0, 20.0),
		Vector2(-24.0, -20.0),
	])
	frame.width = 4.0
	frame.default_color = COLOR_GOLD
	_icon_root.add_child(frame)

	var diamond: Polygon2D = Polygon2D.new()
	diamond.polygon = PackedVector2Array([
		Vector2(0.0, -12.0),
		Vector2(12.0, 0.0),
		Vector2(0.0, 12.0),
		Vector2(-12.0, 0.0),
	])
	diamond.color = COLOR_GOLD
	_icon_root.add_child(diamond)

func _build_labels() -> void:
	_name_label = _make_label(_title, 32, _accent, -174.0)
	_desc_label = _make_label(_desc, 28, Color(0.78, 0.86, 0.95, 1.0), -140.0)
	_price_label = _make_label("售價 %d 銅錢" % price, 30, COLOR_GOLD, 62.0)
	_price_label.pivot_offset = Vector2(LABEL_WIDTH * 0.5, 20.0)

func _make_label(text: String, font_size: int, color: Color, y: float) -> Label:
	var label: Label = Label.new()
	label.text = text
	label.size = Vector2(LABEL_WIDTH, 40.0)
	label.position = Vector2(-LABEL_WIDTH * 0.5, y)
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.add_theme_font_override("font", CyberUI.heading_font())
	label.add_theme_font_size_override("font_size", font_size)
	label.add_theme_color_override("font_color", color)
	label.add_theme_color_override("font_outline_color", Color("#0D0B14"))
	label.add_theme_constant_override("outline_size", 12)
	label.z_index = 60
	label.visible = false
	add_child(label)
	return label

func _get_player() -> Node2D:
	return get_tree().get_first_node_in_group("player") as Node2D


## Phase 7.2：底座精靈（不隱藏原幾何，僅墊在下方）。
func _attach_art() -> void:
	if _art_tried:
		return
	_art_tried = true
	_art_sprite = ArtLibrary.attach_sprite(self, "props/shop_pedestal", 1, Vector2i(32, 32), 2.0, Vector2(0.0, 30.0))
	if _art_sprite == null:
		return
	_art_sprite.z_index = -1
