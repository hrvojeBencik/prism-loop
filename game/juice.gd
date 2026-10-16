class_name Juice
extends Node
## Screen shake, slow motion and pooled spark bursts. All timing is real time.

const SPARK_POOL := 12

var _camera: Camera2D
var _sparks: Array[CPUParticles2D] = []
var _next := 0
var _shake_pixels := 0.0
var _shake_end_usec := 0
var _shake_duration_usec := 1
var _slow_generation := 0


func setup(camera: Camera2D, effects_parent: Node2D) -> void:
	_camera = camera
	var texture := _spark_texture()
	for i in SPARK_POOL:
		var particles := CPUParticles2D.new()
		particles.emitting = false
		particles.one_shot = true
		particles.amount = 18
		particles.lifetime = 0.45
		particles.explosiveness = 1.0
		particles.spread = 180.0
		particles.direction = Vector2.UP
		particles.initial_velocity_min = 260.0
		particles.initial_velocity_max = 420.0
		particles.gravity = Vector2(0, 600)
		particles.scale_amount_min = 0.35
		particles.scale_amount_max = 0.7
		particles.texture = texture
		var fade := Gradient.new()
		fade.set_color(0, Color(1, 1, 1, 1))
		fade.set_color(1, Color(1, 1, 1, 0))
		particles.color_ramp = fade
		effects_parent.add_child(particles)
		_sparks.append(particles)


func sparks(at: Vector2, color: int) -> void:
	var particles := _sparks[_next]
	_next = (_next + 1) % _sparks.size()
	particles.position = at
	particles.color = Palette.glow(color, 1.8)
	particles.restart()


func shake(pixels: float, duration_s: float) -> void:
	_shake_pixels = maxf(_shake_pixels, pixels)
	_shake_duration_usec = int(duration_s * 1_000_000)
	_shake_end_usec = Time.get_ticks_usec() + _shake_duration_usec


func slow_motion(time_scale: float, duration_s: float) -> void:
	_slow_generation += 1
	var generation := _slow_generation
	Engine.time_scale = time_scale
	await get_tree().create_timer(duration_s, true, false, true).timeout
	if generation == _slow_generation:
		Engine.time_scale = 1.0


func reset() -> void:
	_slow_generation += 1
	Engine.time_scale = 1.0
	_shake_pixels = 0.0
	if _camera:
		_camera.offset = Vector2.ZERO


func _process(_delta: float) -> void:
	if _camera == null or _shake_pixels <= 0.0:
		return
	var remaining := _shake_end_usec - Time.get_ticks_usec()
	if remaining <= 0:
		_shake_pixels = 0.0
		_camera.offset = Vector2.ZERO
		return
	var strength := _shake_pixels * float(remaining) / _shake_duration_usec
	_camera.offset = Vector2(randf_range(-1.0, 1.0), randf_range(-1.0, 1.0)) * strength


static func _spark_texture() -> GradientTexture2D:
	var gradient := Gradient.new()
	gradient.set_color(0, Color(1, 1, 1, 1))
	gradient.set_color(1, Color(1, 1, 1, 0))
	var texture := GradientTexture2D.new()
	texture.gradient = gradient
	texture.fill = GradientTexture2D.FILL_RADIAL
	texture.fill_from = Vector2(0.5, 0.5)
	texture.fill_to = Vector2(1.0, 0.5)
	texture.width = 32
	texture.height = 32
	return texture


func set_spark_amount(amount: int) -> void:
	for particles in _sparks:
		particles.amount = amount
