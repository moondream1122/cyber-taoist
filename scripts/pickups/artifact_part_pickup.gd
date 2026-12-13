class_name ArtifactPartPickup
extends Area2D
## Phase 11：地面「太古法器部件」掉落物。
##
## 契約：`collision_layer = 32`（Layer 6: Pickup）、`collision_mask = 2`（Layer 2: Player）、
## 群組 `"artifact_pickups"`（只讓離玩家最近的一件回應 `E`）。
## 靠近時顯示 CyberUI 風格對比卡：新部件 vs 目前同槽位部件的詞條差異，
## 並即時呼叫 `ArtifactAssembler.resolve_divine_skill()` 預覽「換上後神威會變成哪一招」。
## 交換後舊部件以 `call_deferred("add_child", ...)` ＋ `set_deferred("global_position", ...)` 掉在玩家腳邊。

const PROMPT_RADIUS: float = 160.0
const BOB_SPEED: float = 2.6
const CARD_SIZE: Vector2 = Vector2(880.0, 476.0)

var part: ArtifactPartData = null

var _taken: bool = false
var _in_reach: bool = false
var _bob_time: float = 0.0
var _visual: Node2D
var _card_root: Control
var _card_title: Label
var _card_body: RichTextLabel

## 必須在 add_child() 之前呼叫。
func configure(data: ArtifactPartData) -> void:
	part = data

func _ready() -> void:
	collision_layer = 32
	collision_mask = 2
	monitoring = false
	monitorable = true
	add_to_group("artifact_pickups")
	_build_visual()
	_build_card()
	call_deferred("_attach_art")

func _process(delta: float) -> void:
	if _taken:
		return
	_bob_time += delta
	if _visual != null:
		_visual.position.y = sin(_bob_time * BOB_SPEED) * 7.0
		_visual.rotation += delta * 0.35

	var target: Node2D = _get_player()
	if target == null:
		return
	var in_reach: bool = global_position.distance_to(target.global_position) <= PROMPT_RADIUS
	if in_reach != _in_reach:
		_in_reach = in_reach
		_card_root.visible = in_reach
		if in_reach:
			_refresh_card()
	if not _in_reach:
		return
	if Input.is_action_just_pressed("interact") and _is_nearest_pickup(target):
		_swap_with_player(target)

# ---------------------------------------------------------------------------
# 交換
# ---------------------------------------------------------------------------
func _swap_with_player(target: Node2D) -> void:
	if _taken or part == null:
		return
	if not target.has_method("equip_artifact_part"):
		return
	var dropped: ArtifactPartData = target.call("equip_artifact_part", part) as ArtifactPartData
	_taken = true
	if dropped != null:
		_spawn_dropped_part(dropped, target)
	EventBus.pickup_collected.emit("artifact_part", 0)
	AudioManager.play_sfx("forge_upgrade", 0.85, -8.0)
	queue_free()

## 舊部件掉在玩家腳邊（物理／互動回呼鏈內一律延遲掛載）。
func _spawn_dropped_part(dropped: ArtifactPartData, target: Node2D) -> void:
	var root: Node = EffectsRoot.of(self)
	if root == null:
		return
	var node: ArtifactPartPickup = ArtifactPartPickup.new()
	node.name = "ArtifactPartDrop"
	node.configure(dropped)
	root.call_deferred("add_child", node)
	node.set_deferred("global_position",
		target.global_position + Vector2(randf_range(-56.0, 56.0), 56.0))

## 一次只讓「離玩家最近的部件」回應 E 鍵。
func _is_nearest_pickup(target: Node2D) -> bool:
	var my_dist: float = global_position.distance_to(target.global_position)
	for node: Node in get_tree().get_nodes_in_group("artifact_pickups"):
		var other: Node2D = node as Node2D
		if other == null or other == self or not is_instance_valid(other):
			continue
		if other.global_position.distance_to(target.global_position) < my_dist - 0.01:
			return false
	return true

# ---------------------------------------------------------------------------
# 外觀（元素色地面光環＋品質色菱形）
# ---------------------------------------------------------------------------
func _build_visual() -> void:
	_visual = Node2D.new()
	_visual.name = "Visual"
	add_child(_visual)
	if part == null:
		return
	var rarity_color: Color = part.rarity_color()
	var element_color: Color = part.element_color()

	var ring: Line2D = Line2D.new()
	ring.points = _circle_points(40.0, 20)
	ring.width = 4.0
	ring.default_color = Color(rarity_color.r, rarity_color.g, rarity_color.b, 0.62)
	_visual.add_child(ring)

	var outer: Line2D = Line2D.new()
	outer.points = _circle_points(56.0, 24)
	outer.width = 3.0
	outer.default_color = Color(element_color.r, element_color.g, element_color.b, 0.3)
	_visual.add_child(outer)

	var diamond: Polygon2D = Polygon2D.new()
	diamond.polygon = PackedVector2Array([
		Vector2(0.0, -26.0), Vector2(18.0, 0.0), Vector2(0.0, 26.0), Vector2(-18.0, 0.0),
	])
	diamond.color = rarity_color
	_visual.add_child(diamond)

	var core: Polygon2D = Polygon2D.new()
	core.polygon = PackedVector2Array([
		Vector2(0.0, -12.0), Vector2(8.0, 0.0), Vector2(0.0, 12.0), Vector2(-8.0, 0.0),
	])
	core.color = element_color
	_visual.add_child(core)

# ---------------------------------------------------------------------------
# 對比資訊卡
# ---------------------------------------------------------------------------
func _build_card() -> void:
	_card_root = Control.new()
	_card_root.name = "CompareCard"
	_card_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_card_root.position = Vector2(-CARD_SIZE.x * 0.5, -CARD_SIZE.y - 150.0)
	_card_root.size = CARD_SIZE
	_card_root.z_index = 80
	_card_root.visible = false
	_card_root.theme = CyberUI.build_theme()
	add_child(_card_root)

	var accent: Color = part.rarity_color() if part != null else CyberUI.CYAN
	var panel: Panel = CyberUI.add_panel(_card_root, Rect2(Vector2.ZERO, CARD_SIZE),
		accent, Color(0.04, 0.05, 0.1, 0.96), 18.0, 10, true)

	_card_title = CyberUI.make_label(panel, "◈ 太古法器部件", 30, accent,
		Vector2(28.0, 16.0), Vector2(CARD_SIZE.x - 56.0, 40.0), HORIZONTAL_ALIGNMENT_LEFT, 6,
		CyberUI.heading_font())

	_card_body = RichTextLabel.new()
	_card_body.position = Vector2(28.0, 62.0)
	_card_body.size = Vector2(CARD_SIZE.x - 56.0, CARD_SIZE.y - 132.0)
	_card_body.bbcode_enabled = true
	_card_body.scroll_active = false
	_card_body.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_card_body.add_theme_font_override("normal_font", CyberUI.body_font())
	_card_body.add_theme_font_size_override("normal_font_size", 20)
	panel.add_child(_card_body)

	CyberUI.make_pill(panel, "按 E 交換同槽位部件", CyberUI.GOLD,
		Vector2(28.0, CARD_SIZE.y - 56.0), Vector2(300.0, 36.0), 20, true, CyberUI.heading_font())

func _refresh_card() -> void:
	if _card_body == null or part == null:
		return
	var rarity_color: Color = part.rarity_color()
	var element_color: Color = part.element_color()
	_card_title.text = "◈ %s ・%s・%s" % [part.part_name, part.slot_name(), part.rarity_name()]
	_card_title.add_theme_color_override("font_color", rarity_color)

	var player_node: Node = _get_player()
	var current_part: ArtifactPartData = null
	var preview_from: Dictionary = {}
	var preview_to: Dictionary = {}
	if player_node != null and bool(player_node.get("artifact_mode")):
		current_part = player_node.call("get_artifact_part", part.slot) as ArtifactPartData
		var actual: Array = player_node.get("artifact_parts") as Array
		var hypothetical: Array = []
		for i: int in range(actual.size()):
			hypothetical.append(actual[i])
		while hypothetical.size() < 3:
			hypothetical.append(null)
		hypothetical[clampi(part.slot, 0, 2)] = part
		preview_to = ArtifactAssembler.resolve_divine_skill(
			String(player_node.get("artifact_archetype")), hypothetical)
		preview_from = ArtifactAssembler.resolve_divine_skill(
			String(player_node.get("artifact_archetype")), actual)

	var text: String = ""
	text += "[color=#%s][b]▸ 新部件[/b][/color]\n" % rarity_color.to_html(false)
	text += "[color=#C9D6E6]槽位：%s　品質：%s　元素：%s[/color]\n" % [
		part.slot_name(), part.rarity_name(), element_color.to_html(false)]
	text += "[color=#%s]元素：%s[/color]\n" % [element_color.to_html(false), part.element_label()]
	text += "%s\n" % _base_stat_text(part)
	text += _affix_text(part)

	text += "\n[color=#FFE600][b]▸ 目前裝備（%s）[/b][/color]\n" % part.slot_name()
	if current_part != null:
		text += "[color=#C9D6E6]%s・%s・%s[/color]\n" % [
			current_part.part_name, current_part.rarity_name(), current_part.element_label()]
		text += _affix_text(current_part)
	else:
		text += "[color=#7F8FA8]此槽位目前為空[/color]\n"

	text += "\n[color=#B44BFF][b]▸ 神威預覽[/b][/color]　"
	var from_name: String = String(preview_from.get("name", "—")) if not preview_from.is_empty() else "—"
	var to_name: String = String(preview_to.get("name", "—")) if not preview_to.is_empty() else "—"
	var to_accent: Color = preview_to.get("accent", Color("#00F0FF")) as Color
	text += "[color=#AFC4DC]%s[/color] → [color=#%s][b]%s[/b][/color]" % [
		from_name, to_accent.to_html(false), to_name]
	if not preview_to.is_empty():
		text += "\n[color=#AFC4DC]%s[/color]" % String(preview_to.get("desc", ""))
	_card_body.text = text

func _base_stat_text(data: ArtifactPartData) -> String:
	var parts: PackedStringArray = PackedStringArray()
	if data.base_damage != 0:
		parts.append("基礎傷害 %+d" % data.base_damage)
	if not is_zero_approx(data.base_fire_interval_delta):
		parts.append("攻速間隔 %+.3fs" % data.base_fire_interval_delta)
	if data.base_mp_cost_delta != 0:
		parts.append("耗靈 %+d" % data.base_mp_cost_delta)
	if data.base_extra_projectiles != 0:
		parts.append("額外彈道 %+d" % data.base_extra_projectiles)
	if not is_zero_approx(data.base_melee_range_delta):
		parts.append("近戰範圍 %+d" % int(data.base_melee_range_delta))
	if parts.is_empty():
		return "[color=#7F8FA8]（無基礎數值修正）[/color]"
	return "[color=#AFC4DC]%s[/color]" % "　·　".join(parts)

func _affix_text(data: ArtifactPartData) -> String:
	var text: String = ""
	if data.affixes.is_empty():
		text += "[color=#7F8FA8]（無詞條）[/color]\n"
	for affix: Dictionary in data.affixes:
		text += "　[color=#8BF7D0]· %s[/color]\n" % ArtifactAffixLibrary.describe_affix(affix)
	if data.red_effect_id != "":
		text += "　[color=#FF2244][b]【紅】%s[/b][/color]：%s\n" % [
			ArtifactAffixLibrary.red_effect_name(data.red_effect_id),
			ArtifactAffixLibrary.describe_red_effect(data.red_effect_id)]
	return text

# ---------------------------------------------------------------------------
# 工具
# ---------------------------------------------------------------------------
## Phase 11.4：分層部件精靈（有圖時隱藏幾何；缺圖保留原幾何視覺）。
func _attach_art() -> void:
	if part == null:
		return
	var key: String = ArtLibrary.artifact_part_key(part.archetype, part.slot, part.variant_index)
	var sprite: Sprite2D = ArtLibrary.attach_sprite(self, key, 1, Vector2i(32, 32), 2.0, Vector2.ZERO)
	if sprite == null:
		return
	sprite.z_index = 6
	sprite.modulate = Color(1.0, 1.0, 1.0, 1.0).lerp(part.element_color(), 0.35)
	if _visual != null:
		_visual.visible = false

func _circle_points(radius: float, segments: int) -> PackedVector2Array:
	var points: PackedVector2Array = PackedVector2Array()
	for i: int in range(segments + 1):
		var a: float = TAU * float(i) / float(segments)
		points.append(Vector2(cos(a), sin(a)) * radius)
	return points

func _get_player() -> Node2D:
	return get_tree().get_first_node_in_group("player") as Node2D
