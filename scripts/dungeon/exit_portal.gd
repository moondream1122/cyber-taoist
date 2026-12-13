class_name ExitPortal
extends Area2D
## 傳送門（Phase 4）— 靠近顯示提示，**按 `E`（interact）確認後**才觸發下一層流程
## （由 Main 接手暫停與三選一天賦）。
##
## 契約：`collision_layer = 0`、`collision_mask = 2`（只偵測 Layer 2: Player）。
## 互動：`RADIUS` 保留給視覺與 `CollisionShape2D` 契約；真正的互動判定改用
## `INTERACT_RADIUS`，且當「更靠近玩家的未開寶箱／地面部件／武器」存在時主動讓出
## `E` 鍵優先權（避免在 Boss 房撿紅裝時誤按 E 直接傳送離場）。
## 視覺：地板光暈圓盤 + 三層反向旋轉的霓虹環 + 中央光柱，全部程式生成。
##
## 注意：**不可**設負的 `z_index`。關卡地板與牆是由 `DungeonGenerator._draw()`
## 在同一個 CanvasItem（z = 0）一次畫完的，負 z 會讓整個傳送門被地板蓋住（曾發生）。

signal player_reached

## 生成後 0.2 秒才「上膛」（用 delta 累計，與幀率無關）。
## 觸發採「距離判定」而非 Area2D.body_entered：關卡重生瞬間若玩家剛被傳送離開，
## Area2D 會在下一物理幀回報殘留重疊而誤觸發換層（實測過）。
const ARM_SECONDS: float = 0.2
## 視覺與 `CollisionShape2D` 契約半徑（不可動）。
const RADIUS: float = 60.0
## 互動半徑：只有在此範圍內、且按下 `E` 才會確認傳送。
const INTERACT_RADIUS: float = 136.0
## 一般名稱提示的可見半徑（超過即整組標籤隱藏）。
const LABEL_RADIUS: float = 560.0
## 戰利品讓出 `E` 鍵優先權的判定半徑（與各互動物件自身的提示半徑一致）。
const CHEST_INTERACT_RADIUS: float = 152.0
const ARTIFACT_INTERACT_RADIUS: float = 160.0
const WEAPON_INTERACT_RADIUS: float = 152.0
## 互動提示狀態（0 = 隱藏、1 = 一般名稱、2 = 高亮 [ E ] 確認）。
const PROMPT_HIDDEN: int = 0
const PROMPT_IDLE: int = 1
const PROMPT_ACTIVE: int = 2
const COLOR_RING: Color = Color("#B44BFF")
const COLOR_RING_GOLDEN: Color = Color("#FFD700")
const COLOR_CORE: Color = Color("#00F0FF")
## 高對比金色確認提示（與 AGENTS.md §4.1 色票一致）。
const COLOR_PROMPT: Color = Color("#FFE600")
## Phase 11.4：飛升之門精靈的金色調。
const COLOR_GOLDEN_ART: Color = Color("#FFD966")

var _used: bool = false
var _arm_left: float = ARM_SECONDS
var _rings: Array[Line2D] = []
var _label: Label
var _time: float = 0.0
var _prompt_state: int = PROMPT_HIDDEN
## Phase 11.4：終局「飛升之門」金色主題。
var golden: bool = false

var _theme_ring: Color = COLOR_RING
var _theme_core: Color = COLOR_CORE
var _theme_art_tint: Color = Color.WHITE
var _glow: Polygon2D = null
var _core_disc: Polygon2D = null
var _beam: Line2D = null
var _halo: Line2D = null

var _art_sprite: Sprite2D = null
var _art_tried: bool = false

## 套用大關主題配色（僅於非 golden 飛升之門生效，golden 一律維持輝金色）。
func apply_theme(ring_color: Color, core_color: Color, art_tint: Color = Color.WHITE) -> void:
	_theme_ring = ring_color
	_theme_core = core_color
	_theme_art_tint = art_tint
	_apply_theme_colors()

func _ready() -> void:
	collision_layer = 0
	collision_mask = 2
	monitoring = false
	monitorable = false
	add_to_group("exit_portal")
	_build_shape()
	_build_visual()
	_attach_art()

func _build_shape() -> void:
	var shape: CollisionShape2D = CollisionShape2D.new()
	var circle: CircleShape2D = CircleShape2D.new()
	circle.radius = RADIUS
	shape.shape = circle
	add_child(shape)

func _build_visual() -> void:
	var ring_color: Color = _ring_color()
	var core_color: Color = _core_color()
	# 地板光暈圓盤（讓傳送門在暗色地板上非常顯眼）。
	_glow = Polygon2D.new()
	_glow.polygon = _circle_points(RADIUS + 16.0, 26)
	_glow.color = Color(ring_color.r, ring_color.g, ring_color.b, 0.30)
	add_child(_glow)

	_core_disc = Polygon2D.new()
	_core_disc.polygon = _circle_points(RADIUS * 0.62, 20)
	_core_disc.color = Color(core_color.r, core_color.g, core_color.b, 0.42)
	add_child(_core_disc)

	for i: int in range(3):
		var ring: Line2D = Line2D.new()
		var radius: float = RADIUS + float(i) * 20.0
		ring.points = _circle_points(radius, 28)
		ring.width = 7.2 if i == 0 else 4.8
		ring.default_color = Color(ring_color.r, ring_color.g, ring_color.b, 1.0 - 0.22 * float(i))
		add_child(ring)
		_rings.append(ring)

	# 中央光柱（貫穿的垂直光帶）。
	_beam = Line2D.new()
	_beam.points = PackedVector2Array([Vector2(0.0, -RADIUS - 24.0), Vector2(0.0, RADIUS + 24.0)])
	_beam.width = 16.0
	_beam.default_color = Color(core_color.r, core_color.g, core_color.b, 0.9)
	add_child(_beam)

	_halo = Line2D.new()
	_halo.points = PackedVector2Array([Vector2(0.0, -RADIUS - 32.0), Vector2(0.0, RADIUS + 32.0)])
	_halo.width = 40.0
	_halo.default_color = Color(core_color.r, core_color.g, core_color.b, 0.28)
	add_child(_halo)

	# 名稱提示（靠近才顯示，避免遠處雜訊）；互動時改為高亮 `[ E ]` 確認文字。
	# 寬度 440 確保「[ E ] 確認踏入飛升之門」不換行、不被裁切。
	_label = Label.new()
	_label.text = _idle_text()
	_label.size = Vector2(440.0, 48.0)
	_label.position = Vector2(-220.0, -RADIUS - 96.0)
	_label.pivot_offset = Vector2(220.0, 24.0)
	_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_label.add_theme_font_override("font", CyberUI.heading_font())
	_label.add_theme_font_size_override("font_size", 32)
	_label.add_theme_color_override("font_color", _ring_color().lightened(0.35))
	_label.add_theme_color_override("font_outline_color", Color("#0D0B14"))
	_label.add_theme_constant_override("outline_size", 12)
	_label.z_index = 60
	_label.visible = false
	add_child(_label)

func _process(delta: float) -> void:
	_time += delta
	for i: int in range(_rings.size()):
		var direction: float = 1.0 if i % 2 == 0 else -1.0
		_rings[i].rotation = _time * (1.4 + 0.5 * float(i)) * direction
	modulate.a = 0.8 + 0.2 * sin(_time * 3.0)

	# 「上膛」冷卻保護：避免換層或 Boss 剛死瞬間的殘留重疊誤觸（與幀率無關）。
	if _arm_left > 0.0:
		_arm_left = maxf(_arm_left - delta, 0.0)

	var player: Node2D = _get_player()
	if player == null:
		_apply_prompt_state(PROMPT_HIDDEN)
		return

	var dist: float = global_position.distance_to(player.global_position)
	# 防誤觸：Boss 房紅裝箱／地面部件比傳送門更靠近玩家時，主動讓出 `E` 鍵優先權。
	var loot_takes_priority: bool = dist <= INTERACT_RADIUS \
		and _has_closer_loot_interactable(player, dist)
	var can_confirm: bool = dist <= INTERACT_RADIUS \
		and not loot_takes_priority and not _used and _arm_left <= 0.0
	_update_prompt(dist, can_confirm)

	if not can_confirm:
		return
	# 取消「碰觸即傳送」：只有玩家明確按下 `E`（interact）才確認傳送。
	if Input.is_action_just_pressed("interact"):
		_used = true
		_apply_prompt_state(PROMPT_HIDDEN)
		if AudioManager.has_sfx("buy"):
			AudioManager.play_sfx("buy", 0.9, -6.0)
		player_reached.emit()

## 依距離與互動資格切換三種提示狀態（隱藏／一般名稱／高亮 [ E ] 確認）。
func _update_prompt(dist: float, can_confirm: bool) -> void:
	if _label == null:
		return
	if dist > LABEL_RADIUS:
		_apply_prompt_state(PROMPT_HIDDEN)
		return
	if can_confirm:
		_apply_prompt_state(PROMPT_ACTIVE)
		# 輕微呼吸縮放 + 透明度脈動，讓確認提示在暗色地板上更醒目。
		var pulse: float = 0.5 + 0.5 * sin(_time * 5.2)
		_label.scale = Vector2.ONE * (0.96 + 0.08 * pulse)
		_label.modulate.a = 0.72 + 0.28 * pulse
		return
	_apply_prompt_state(PROMPT_IDLE)

func _apply_prompt_state(state: int) -> void:
	if _label == null or state == _prompt_state:
		return
	_prompt_state = state
	_label.scale = Vector2.ONE
	_label.modulate.a = 1.0
	match state:
		PROMPT_IDLE:
			_label.visible = true
			_label.text = _idle_text()
			_label.add_theme_color_override("font_color", _ring_color().lightened(0.35))
		PROMPT_ACTIVE:
			_label.visible = true
			_label.text = "[ E ] 確認踏入飛升之門" if golden else "[ E ] 確認進入下一層"
			_label.add_theme_color_override("font_color", COLOR_PROMPT)
		_:
			_label.visible = false

func _idle_text() -> String:
	return "飛升之門" if golden else "傳送門"

func _ring_color() -> Color:
	return COLOR_RING_GOLDEN if golden else _theme_ring

func _core_color() -> Color:
	return Color("#FFF2B0") if golden else _theme_core

func _apply_theme_colors() -> void:
	var ring_color: Color = _ring_color()
	var core_color: Color = _core_color()
	if _glow != null:
		_glow.color = Color(ring_color.r, ring_color.g, ring_color.b, 0.30)
	if _core_disc != null:
		_core_disc.color = Color(core_color.r, core_color.g, core_color.b, 0.42)
	for i: int in range(_rings.size()):
		if _rings[i] != null:
			_rings[i].default_color = Color(ring_color.r, ring_color.g, ring_color.b, 1.0 - 0.22 * float(i))
	if _beam != null:
		_beam.default_color = Color(core_color.r, core_color.g, core_color.b, 0.9)
	if _halo != null:
		_halo.default_color = Color(core_color.r, core_color.g, core_color.b, 0.28)
	if _label != null and _prompt_state != PROMPT_ACTIVE:
		_label.add_theme_color_override("font_color", ring_color.lightened(0.35))
	if _art_sprite != null:
		_art_sprite.modulate = COLOR_GOLDEN_ART if golden else _theme_art_tint

## 防誤觸戰利品優先權：若存在「比傳送門更靠近玩家」且尚未開啟／尚未拾取的
## 寶箱、地面法器部件或掉落武器，回傳 true，讓傳送門暫不回應 `E` 鍵。
func _has_closer_loot_interactable(player: Node2D, portal_dist: float) -> bool:
	if player == null:
		return false
	for node: Node in get_tree().get_nodes_in_group("chests"):
		var chest: TreasureChest = node as TreasureChest
		if chest == null or not is_instance_valid(chest) or chest.is_queued_for_deletion():
			continue
		# TreasureChest 的未開啟狀態欄位為 `_opened`（見 scripts/dungeon/treasure_chest.gd）。
		if bool(chest.get("_opened")):
			continue
		if _is_closer_interactable(chest, player, portal_dist, CHEST_INTERACT_RADIUS):
			return true
	if _has_closer_pickup(player, portal_dist, "artifact_pickups", ARTIFACT_INTERACT_RADIUS):
		return true
	return _has_closer_pickup(player, portal_dist, "weapon_pickups", WEAPON_INTERACT_RADIUS)

func _has_closer_pickup(
	player: Node2D, portal_dist: float, group: String, max_dist: float
) -> bool:
	for node: Node in get_tree().get_nodes_in_group(group):
		var pickup: Node2D = node as Node2D
		if pickup == null or not is_instance_valid(pickup) or pickup.is_queued_for_deletion():
			continue
		if _is_closer_interactable(pickup, player, portal_dist, max_dist):
			return true
	return false

func _is_closer_interactable(
	target: Node2D, player: Node2D, portal_dist: float, max_dist: float
) -> bool:
	var target_dist: float = target.global_position.distance_to(player.global_position)
	return target_dist <= max_dist and target_dist < portal_dist

func _get_player() -> Node2D:
	return get_tree().get_first_node_in_group("player") as Node2D

func _circle_points(radius: float, segments: int) -> PackedVector2Array:
	var points: PackedVector2Array = PackedVector2Array()
	for i: int in range(segments + 1):
		var a: float = TAU * float(i) / float(segments)
		points.append(Vector2(cos(a), sin(a)) * radius)
	return points

## Phase 7.2：場景物件精靈（有圖時隱藏幾何，缺圖維持降級）。
## Phase 11.4：飛升之門（`golden`）即使有像素精靈圖，也套上金色調維持飛升光澤。
func _attach_art() -> void:
	if _art_tried:
		return
	_art_tried = true
	_art_sprite = ArtLibrary.attach_sprite(self, "props/portal", 4, Vector2i(64, 64), 2.5, Vector2.ZERO)
	if _art_sprite == null:
		return
	if golden:
		_art_sprite.modulate = COLOR_GOLDEN_ART
	else:
		_art_sprite.modulate = _theme_art_tint
	for child: Node in get_children():
		if child is Polygon2D or child is Line2D:
			(child as CanvasItem).visible = false
