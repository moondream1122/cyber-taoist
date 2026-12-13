class_name GlitchPaperDoll
extends EnemyBase
## 故障紙人（Glitch Paper Doll）— Phase 3。
##
## 行為：保持中距離（約 368 px）游走並持續側移（strafe），定期朝玩家方向發射
## 3 發紅色扇形符咒彈（Layer 5: EnemyBullet）——因此可被「高壓雷擊桃木劍」劈碎，
## 也可被「青冥風雷摺扇」反彈（EnemyBullet.reflect() 會轉為 Layer 4 友彈）。
##
## 視覺：紙符本體＋紅印＋兩隻黑眼，並持續播放「故障」抖動（紙片撕裂／訊號錯位感）。
## 所有距離以原生 1080p 邏輯像素為單位（原 480x270 值 ×4）。

const PREFERRED_DISTANCE: float = 368.0
const KEEP_AWAY: float = 264.0
const TOO_FAR: float = 472.0
const STRAFE_SPEED: float = 176.0
const APPROACH_SPEED: float = 208.0
const RETREAT_SPEED: float = 256.0
const FIRE_INTERVAL: float = 1.9
const FIRE_RANGE: float = 720.0
const FAN_COUNT: int = 3
const FAN_SPREAD_DEG: float = 26.0
const BULLET_SPEED: float = 312.0
const BULLET_DAMAGE: int = 1
const BULLET_SCENE: PackedScene = preload("res://scenes/weapons/EnemyBullet.tscn")

const COLOR_PAPER: Color = Color("#CFC9DE")
const COLOR_SEAL: Color = Color("#FF0055")
const COLOR_EYE: Color = Color("#1A0C20")
const COLOR_EDGE: Color = Color("#FF7AA8")
const COLOR_GLITCH: Color = Color("#B44BFF")

var _fire_cd: float = 0.0
var _strafe_sign: float = 1.0
var _strafe_timer: float = 0.0
var _glitch_timer: float = 0.0
var _glitch_offset: Vector2 = Vector2.ZERO
var _bob_time: float = 0.0

var _paper: Polygon2D
var _seal: Polygon2D
var _ghost: Polygon2D

func _configure_stats() -> void:
	max_hp = 20
	move_speed = 176.0
	mp_orb_chance = 0.4
	coin_chance = 0.6
	coin_value = 1

func _build_look() -> void:
	# 故障殘影（半透明紫，往左上錯位）。
	_ghost = _add_polygon(_rect_polygon(24.0, 36.0), Color(0.71, 0.29, 1.0, 0.28))

	_paper = _add_polygon(_rect_polygon(24.0, 36.0), COLOR_PAPER)
	_register_shell(_paper, COLOR_PAPER)
	_add_outline(_rect_polygon(24.0, 36.0), COLOR_EDGE, 4.0)

	# 紙符上緣的兩個撕角。
	_add_polygon(PackedVector2Array([
		Vector2(-24.0, -36.0), Vector2(-6.0, -36.0), Vector2(-24.0, -20.0),
	]), Color("#8E88A0"))
	_add_polygon(PackedVector2Array([
		Vector2(24.0, 36.0), Vector2(6.0, 36.0), Vector2(24.0, 20.0),
	]), Color("#8E88A0"))

	_seal = _add_polygon(_rect_polygon(12.0, 14.0), COLOR_SEAL)
	_seal.position = Vector2(0.0, 12.0)

	for offset_x: float in [-8.0, 8.0]:
		var eye: Polygon2D = _add_polygon(_rect_polygon(3.6, 3.6), COLOR_EYE)
		eye.position = Vector2(offset_x, -16.0)

	# 頭頂的紅線（吊繩感）。
	var cord: Line2D = Line2D.new()
	cord.points = PackedVector2Array([Vector2(0.0, -36.0), Vector2(0.0, -52.0)])
	cord.width = 4.0
	cord.default_color = COLOR_SEAL
	_visual.add_child(cord)

# ---------------------------------------------------------------------------
# AI
# ---------------------------------------------------------------------------
func _ai_process(delta: float) -> void:
	_bob_time += delta
	_update_glitch(delta)

	var target: Node2D = _get_player()
	_fire_cd = maxf(_fire_cd - delta, 0.0)

	_strafe_timer -= delta
	if _strafe_timer <= 0.0:
		_strafe_timer = randf_range(1.2, 2.6)
		_strafe_sign = -_strafe_sign

	if target == null:
		_brake(delta)
		return

	var to_target: Vector2 = target.global_position - global_position
	var dist: float = to_target.length()
	var dir: Vector2 = to_target.normalized()

	var desired: Vector2 = Vector2.ZERO
	if dist < KEEP_AWAY:
		desired = -dir * RETREAT_SPEED
	elif dist > TOO_FAR:
		desired = dir * APPROACH_SPEED
	else:
		# 中距離：繞著玩家側移，形成「游走」節奏。
		desired = dir.orthogonal() * _strafe_sign * STRAFE_SPEED
	_move(desired, delta)

	# 撞牆就換側移方向，避免貼牆卡死。
	if _wall_touch():
		_strafe_sign = -_strafe_sign

	if _fire_cd <= 0.0 and dist <= FIRE_RANGE:
		_fire_cd = FIRE_INTERVAL
		_fire_fan(dir)

func _update_glitch(delta: float) -> void:
	_glitch_timer -= delta
	if _glitch_timer > 0.0:
		return
	_glitch_timer = randf_range(0.28, 0.85)
	if randf() < 0.4:
		_glitch_offset = Vector2(randf_range(-7.2, 7.2), randf_range(-4.8, 4.8))
	else:
		_glitch_offset = Vector2.ZERO

func _fire_fan(dir: Vector2) -> void:
	var root: Node = _effects_root()
	if root == null:
		return
	var base_angle: float = dir.angle()
	var count: int = FAN_COUNT + mini(_theme_extra_bullets, 2)
	var bullet_speed: float = BULLET_SPEED * _theme_bullet_speed_mult
	var step: float = deg_to_rad(FAN_SPREAD_DEG)
	for i: int in range(count):
		var offset: float = 0.0
		if count > 1:
			offset = -step * 0.5 + step * float(i) / float(count - 1)
		var angle: float = base_angle + offset
		var bullet: Node2D = BULLET_SCENE.instantiate() as Node2D
		bullet.call("configure", angle, bullet_speed, BULLET_DAMAGE)
		root.add_child(bullet)
		bullet.global_position = global_position + Vector2.RIGHT.rotated(angle) * 48.0
	_pop_visual()

func _pop_visual() -> void:
	var tween: Tween = create_tween()
	tween.tween_property(_visual, "scale", Vector2(1.22, 0.86), 0.07)
	tween.tween_property(_visual, "scale", Vector2.ONE, 0.1)

# ---------------------------------------------------------------------------
# 外觀更新
# ---------------------------------------------------------------------------
func _refresh_look() -> void:
	if _paper == null:
		return
	_paper.color = _shell_color.lerp(Color("#2A1030"), 1.0 - hp_ratio())
	_ghost.position = Vector2(-10.0, -14.0) + _glitch_offset * 1.6
	_ghost.color = Color(COLOR_GLITCH.r, COLOR_GLITCH.g, COLOR_GLITCH.b, 0.10 + 0.22 * (1.0 - hp_ratio()))
	_visual.position = _glitch_offset + Vector2(0.0, sin(_bob_time * 3.4) * 6.4)
	if _seal != null:
		_seal.color = COLOR_SEAL.lerp(Color("#7A0030"), 1.0 - hp_ratio())

## 供 HUD／測試讀取：下一次扇形彈幕還需幾秒。
func time_until_next_shot() -> float:
	return _fire_cd

# --- Phase 7.2：像素精靈圖 key ---
func _sprite_key() -> String:
	return "enemies/glitch_doll"
