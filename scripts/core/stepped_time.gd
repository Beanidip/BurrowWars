class_name SteppedTime
## Stop-motion time for hand-made effects ("animating on twos and threes",
## docs/STYLE_GUIDE.md section 4b). Gameplay, the camera, rats, cheese and
## anything you aim with stay smooth; the effects listed there read their
## animation time through here so they move in chunky 12 fps steps, like a
## living diorama. Config.VFX_STEP_FPS = 0 turns it off everywhere.


static func rate(fps := -1.0) -> float:
	## The step rate in frames a second (0: not stepped).
	return maxf(Config.VFX_STEP_FPS if fps < 0.0 else fps, 0.0)


static func snap(t: float, fps := -1.0) -> float:
	## `t` (seconds) snapped down to the last step: hold each pose for 1/fps.
	var f := rate(fps)
	if f <= 0.0:
		return t
	return floorf(t * f + 1e-4) / f


static func now(fps := -1.0) -> float:
	## The engine clock, stepped.
	return snap(Time.get_ticks_msec() / 1000.0, fps)


static func particles(p: CPUParticles3D, fps := -1.0) -> void:
	## A particle effect simulated and drawn at the step rate (no in-between frames).
	var f := rate(fps)
	p.fixed_fps = roundi(f)
	p.fract_delta = f <= 0.0
