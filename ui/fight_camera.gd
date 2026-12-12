extends RefCounted
## Fight camera: frames both fighters, pushes in on supers (1.15x), throws
## (1.1x) and decisive KOs (1.2x), and applies the decaying screen shake.

const Combat = preload("res://core/combat.gd")

func update(host, instant: bool = false) -> void:
	var target_zoom := 1.0
	var target_focus := Vector2(640.0, 290.0)
	if host.screen in ["fight", "tutorial"] and not host.game.state.fighters.is_empty():
		var f0: Dictionary = host.game.state.fighters[0]
		var f1: Dictionary = host.game.state.fighters[1]
		var x0: float = float(f0.x) / 100.0
		var x1: float = float(f1.x) / 100.0
		var mid_x := (x0 + x1) * 0.5
		var air := minf(float(f0.y), float(f1.y)) / 100.0
		var dist := absf(x0 - x1)
		target_focus = Vector2(mid_x, 292.0 + air * 0.3)
		if host.reduce_fx:
			target_zoom = 1.0
		elif host.super_freeze > 0 and host.cam_target_side in [0, 1]:
			var caster: Dictionary = host.game.state.fighters[host.cam_target_side]
			target_zoom = 1.15
			target_focus = Vector2(float(caster.x) / 100.0, 300.0 + float(caster.y) / 100.0 * 0.4)
		elif host.finisher_slowmo > 0:
			target_zoom = 1.2
		elif f0.state in ["thrown", "throw_hold"] or f1.state in ["thrown", "throw_hold"]:
			target_zoom = 1.1
		else:
			target_zoom = lerpf(1.08, 1.0, clampf((dist - 240.0) / 280.0, 0.0, 1.0))
	var rate := 1.0 if instant else (0.3 if host.super_freeze > 0 else 0.14)
	host.cam_zoom = lerpf(host.cam_zoom, target_zoom, rate)
	host.cam_focus = host.cam_focus.lerp(target_focus, rate)
	var half_w: float = host.VIEW_W * 0.5 / host.cam_zoom
	var half_h: float = host.VIEW_H * 0.5 / host.cam_zoom
	var clamped: Vector2 = Vector2(clampf(host.cam_focus.x, half_w, float(Combat.WORLD_WIDTH) - half_w), clampf(host.cam_focus.y, half_h, host.VIEW_H - half_h))
	host.cam_left = clamped.x - half_w
	var shake: Vector2 = Vector2.ZERO if host.reduce_fx else host.fx.offset()
	host.world.scale = Vector2(host.cam_zoom, host.cam_zoom)
	host.world.position = Vector2(host.VIEW_W * 0.5, host.VIEW_H * 0.5) - clamped * host.cam_zoom + shake
