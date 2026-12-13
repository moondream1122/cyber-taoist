class_name DamageNumber
extends Label
## 飄浮傷害數字（Phase 2 打擊感）。純 Label 節點，使用引擎內建字型，不引用外部字型檔。
## 尺寸以原生 1080p 邏輯像素為單位（原 480x270 值 ×4）。

const LIFETIME: float = 0.55
const RISE: float = 56.0

static func spawn(parent: Node, world_pos: Vector2, amount: int, tint: Color) -> void:
	# Phase 10：系統設定可關閉飄浮傷害數字。
	if not SettingsManager.get_show_damage_numbers():
		return
	var label: DamageNumber = DamageNumber.new()
	label.text = str(amount)
	label.z_index = 200
	label.add_theme_font_override("font", CyberUI.mono_font())
	label.add_theme_font_size_override("font_size", 44)
	label.add_theme_color_override("font_color", tint)
	label.add_theme_color_override("font_outline_color", Color("#0D0B14"))
	label.add_theme_constant_override("outline_size", 12)
	parent.add_child(label)
	label.global_position = world_pos + Vector2(-20.0, -64.0)

	var tween: Tween = label.create_tween()
	tween.set_parallel(true)
	tween.tween_property(label, "global_position", label.global_position + Vector2(0.0, -RISE), LIFETIME)
	tween.tween_property(label, "modulate:a", 0.0, LIFETIME)
	tween.set_parallel(false)
	tween.tween_callback(label.queue_free)
