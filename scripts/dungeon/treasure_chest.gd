class_name TreasureChest
extends Area2D
## 獎勵寶箱（Phase 4）— Layer 6（Pickup）。
##
## 戰鬥房清空後生成小寶箱（1 武器 + 1 靈珠 + 2 銅錢）；
## 寶箱房生成大寶箱（2 武器 + 3 靈珠 + 4 銅錢）。
## 玩家靠近顯示「按 E 開啟」，開啟後戰利品呈環形散落在箱子周圍。

signal opened(chest_size: int)

enum Size { SMALL, BIG }

const MP_ORB_SCENE: PackedScene = preload("res://scenes/pickups/MpOrb.tscn")
const COIN_SCENE: PackedScene = preload("res://scenes/pickups/CoinPickup.tscn")
const WEAPON_SCENE: PackedScene = preload("res://scenes/pickups/WeaponPickup.tscn")

const PROMPT_RADIUS: float = 152.0
const SCATTER_RADIUS: float = 80.0
const BOB_SPEED: float = 2.4
const LABEL_WIDTH: float = 480.0
const OPEN_HOLD_TIME: float = 0.5
const FADE_TIME: float = 0.2

const COLOR_BODY: Color = Color("#2A1A4A")
const COLOR_LID: Color = Color("#3F2A63")
const COLOR_TRIM: Color = Color("#FFE600")

var chest_size: int = Size.SMALL
## Phase 11：Boss 獎勵箱保底紅色品質法器部件。
var force_red_part: bool = false
## 可選保底最低品質（`ArtifactPartData.Rarity` 0..5；`-1` 表示無保底，供各大關守門 Boss 分階保底）。
var guaranteed_min_rarity: int = -1

var _opened: bool = false
var _art_sprite: Sprite2D = null
var _art_tried: bool = false
var _in_reach: bool = false
var _bob_time: float = 0.0
var _visual: Node2D
var _lid: Polygon2D
var _label: Label

func _ready() -> void:
	collision_layer = 32
	collision_mask = 2
	monitorable = true
	add_to_group("chests")
	_build_shape()
	_build_visual()
	_build_label()

func _build_shape() -> void:
	var shape: CollisionShape2D = CollisionShape2D.new()
	var circle: CircleShape2D = CircleShape2D.new()
	circle.radius = 48.0
	shape.shape = circle
	add_child(shape)

func _process(delta: float) -> void:
	_bob_time += delta
	_attach_art()
	_visual.position.y = sin(_bob_time * BOB_SPEED) * 5.6

	if _opened:
		return
	var player: Node2D = _get_player()
	if player == null:
		return
	var in_reach: bool = global_position.distance_to(player.global_position) <= PROMPT_RADIUS
	if in_reach != _in_reach:
		_in_reach = in_reach
		_label.visible = in_reach
	if _in_reach and Input.is_action_just_pressed("interact"):
		open()

# ---------------------------------------------------------------------------
# 開箱
# ---------------------------------------------------------------------------
## 開箱流程（Phase 7.2.4 收尾）：
##   1. 立刻切斷互動 —— 關閉感應區、隱藏提示、`_opened` 上鎖，避免 0.5 秒停留期間被連按 `E` 開兩次。
##   2. 切到 `opened` 幀並播放掀蓋動畫，停留 `OPEN_HOLD_TIME` 讓玩家看見「打開的寶箱」。
##   3. 淡出 `modulate.a` 後才 `queue_free()`。
## 註：`monitoring` 用 `set_deferred` 設定 —— Godot 建議所有 Area2D 的監測狀態變更都走延遲佇列，
## 對本箱而言效果與直接賦值相同（本箱的互動是 `_process` 內的距離判定，不靠物理訊號）。
func open() -> void:
	if _opened:
		return
	_opened = true
	set_deferred("monitoring", false)
	_label.visible = false
	if _art_sprite != null:
		_art_sprite.frame = 1
	var root: Node = EffectsRoot.of(self)
	if root != null:
		_spawn_loot(root)
	EventBus.screen_shake_requested.emit(8.0)
	AudioManager.play_sfx("chest", 1.0, -3.0)
	opened.emit(chest_size)

	var lid_tween: Tween = create_tween()
	lid_tween.set_parallel(true)
	lid_tween.tween_property(_lid, "position", _lid.position + Vector2(0.0, -28.0), 0.18)
	lid_tween.tween_property(_lid, "rotation", -0.5, 0.18)
	lid_tween.tween_property(_visual, "scale", Vector2(1.12, 1.12), 0.18)

	await get_tree().create_timer(OPEN_HOLD_TIME).timeout
	if not is_inside_tree():
		return

	var fade_tween: Tween = create_tween()
	fade_tween.tween_property(self, "modulate:a", 0.0, FADE_TIME)
	await fade_tween.finished
	if not is_inside_tree():
		return
	queue_free()

func _spawn_loot(root: Node) -> void:
	# Phase 11：煉器模式下「原本掉武器的位置」改掉法器部件。
	if GameManager.is_artifact_mode():
		_spawn_artifact_loot(root)
		return
	var loot: Array[Node2D] = []
	if chest_size == Size.BIG:
		loot.append(_make_weapon(root))
		loot.append(_make_weapon(root))
		for i: int in range(3):
			loot.append(_make_orb(root))
		for i: int in range(4):
			loot.append(_make_coin(root))
	else:
		loot.append(_make_weapon(root))
		loot.append(_make_orb(root))
		for i: int in range(2):
			loot.append(_make_coin(root))

	var count: int = loot.size()
	for i: int in range(count):
		var angle: float = TAU * float(i) / float(count) + randf_range(-0.18, 0.18)
		loot[i].global_position = global_position + Vector2(cos(angle), sin(angle)) * SCATTER_RADIUS

## Phase 11：煉器模式戰利品（部件取代武器；Boss 箱保底紅色品質）。
func _spawn_artifact_loot(root: Node) -> void:
	var archetype: String = GameManager.artifact_archetype
	if archetype == "":
		archetype = ArtifactAssembler.ARCHETYPE_SWORD
	var part_count: int = 2 if chest_size == Size.BIG else 1
	var orb_count: int = 3 if chest_size == Size.BIG else 1
	var coin_count: int = 4 if chest_size == Size.BIG else 2
	var total: int = part_count + orb_count + coin_count
	var scatter: Array[Vector2] = []
	for i: int in range(total):
		var angle: float = TAU * float(i) / float(total) + randf_range(-0.18, 0.18)
		scatter.append(global_position + Vector2(cos(angle), sin(angle)) * SCATTER_RADIUS)

	var floor_num: int = GameManager.current_floor
	var is_big: bool = chest_size == Size.BIG
	var cursor: int = 0
	for i: int in range(part_count):
		var rarity: int
		if i == 0 and force_red_part:
			rarity = ArtifactAffixLibrary.roll_rarity_for_floor(floor_num, is_big, true)
		elif i == 0 and guaranteed_min_rarity >= 0:
			rarity = ArtifactAffixLibrary.roll_rarity_for_floor(
				floor_num, is_big, false, guaranteed_min_rarity)
		else:
			rarity = ArtifactAffixLibrary.roll_rarity_for_floor(floor_num, is_big, false)
		var slot: int = randi_range(0, 2)
		var part: ArtifactPartData = ArtifactAffixLibrary.generate_part(archetype, slot, rarity)
		var node: ArtifactPartPickup = ArtifactPartPickup.new()
		node.name = "ArtifactPart_%d" % i
		node.configure(part)
		# AGENTS.md §6.2-1：物理回呼鏈內一律延遲掛載並延遲設定座標。
		root.call_deferred("add_child", node)
		node.set_deferred("global_position", scatter[cursor])
		cursor += 1

	for i: int in range(orb_count):
		var orb: Node2D = MP_ORB_SCENE.instantiate() as Node2D
		root.add_child(orb)
		orb.global_position = scatter[cursor]
		cursor += 1
	for i: int in range(coin_count):
		var coin: Node2D = COIN_SCENE.instantiate() as Node2D
		root.add_child(coin)
		coin.call("configure_amount", 1)
		coin.global_position = scatter[cursor]
		cursor += 1

func _make_weapon(root: Node) -> Node2D:
	var library: Array[WeaponData] = WeaponLibrary.build_all()
	var data: WeaponData = library[randi_range(0, library.size() - 1)]
	var node: Node2D = WEAPON_SCENE.instantiate() as Node2D
	node.call("configure", data)
	root.add_child(node)
	return node

func _make_orb(root: Node) -> Node2D:
	var node: Node2D = MP_ORB_SCENE.instantiate() as Node2D
	root.add_child(node)
	return node

func _make_coin(root: Node) -> Node2D:
	var node: Node2D = COIN_SCENE.instantiate() as Node2D
	root.add_child(node)
	node.call("configure_amount", 1)
	return node

# ---------------------------------------------------------------------------
# 程式生成外觀
# ---------------------------------------------------------------------------
func _build_visual() -> void:
	_visual = Node2D.new()
	_visual.name = "Visual"
	add_child(_visual)

	var scale_factor: float = 1.3 if chest_size == Size.BIG else 1.0
	var half_w: float = 44.0 * scale_factor
	var half_h: float = 28.0 * scale_factor

	# 箱體
	var body: Polygon2D = Polygon2D.new()
	body.polygon = _rect(half_w, half_h).duplicate()
	body.position = Vector2(0.0, half_h * 0.55)
	body.color = COLOR_BODY
	_visual.add_child(body)

	# 箱蓋
	_lid = Polygon2D.new()
	_lid.polygon = _rect(half_w, half_h * 0.45)
	_lid.position = Vector2(0.0, -half_h * 0.55)
	_lid.color = COLOR_LID
	_visual.add_child(_lid)

	# 金色邊框與鎖頭
	var frame: Line2D = Line2D.new()
	var pts: PackedVector2Array = PackedVector2Array()
	var corners: Array[Vector2] = [
		Vector2(-half_w, -half_h), Vector2(half_w, -half_h),
		Vector2(half_w, half_h), Vector2(-half_w, half_h), Vector2(-half_w, -half_h),
	]
	for c: Vector2 in corners:
		pts.append(c)
	frame.points = pts
	frame.width = 6.0
	frame.default_color = COLOR_TRIM
	_visual.add_child(frame)

	var lock: Polygon2D = Polygon2D.new()
	lock.polygon = _rect(8.0, 8.0)
	lock.color = COLOR_TRIM
	_visual.add_child(lock)

	var halo: Line2D = Line2D.new()
	halo.points = _circle_points(half_w + 24.0, 18)
	halo.width = 4.0
	halo.default_color = Color(COLOR_TRIM.r, COLOR_TRIM.g, COLOR_TRIM.b, 0.35)
	_visual.add_child(halo)

func _build_label() -> void:
	_label = Label.new()
	_label.text = "按 E 開啟"
	_label.size = Vector2(LABEL_WIDTH, 48.0)
	_label.position = Vector2(-LABEL_WIDTH * 0.5, -120.0)
	_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_label.add_theme_font_override("font", CyberUI.heading_font())
	_label.add_theme_font_size_override("font_size", 28)
	_label.add_theme_color_override("font_color", COLOR_TRIM)
	_label.add_theme_color_override("font_outline_color", Color("#0D0B14"))
	_label.add_theme_constant_override("outline_size", 12)
	_label.z_index = 60
	_label.visible = false
	add_child(_label)

# ---------------------------------------------------------------------------
# 工具
# ---------------------------------------------------------------------------
func _rect(half_w: float, half_h: float) -> PackedVector2Array:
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

func _get_player() -> Node2D:
	return get_tree().get_first_node_in_group("player") as Node2D

## Phase 7.2：寶箱精靈（第 0 幀 closed、第 1 幀 opened）。
func _attach_art() -> void:
	if _art_tried:
		return
	_art_tried = true
	_art_sprite = ArtLibrary.attach_sprite(self, "props/cyber_chest", 2, Vector2i(32, 32), 2.0, Vector2(0.0, -6.0))
	if _art_sprite == null:
		return
	if _visual != null:
		_visual.visible = false
	if _opened:
		_art_sprite.frame = 1
