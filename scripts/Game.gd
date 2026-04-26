extends Node3D

const PLAYER_BULLET := "player_bullet"
const ENEMY_BULLET := "enemy_bullet"
const ENEMY := "enemy"
const PICKUP := "pickup"
const PLAYER_SHIP_SCENE := preload("res://scenes/PlayerShipAsset.tscn")

var player: Area3D
var camera: Camera3D
var ui: CanvasLayer
var score_label: Label
var status_label: Label
var hp_bar: ProgressBar
var title_panel: Control
var game_over_panel: Control
var key_art: TextureRect

var score := 0
var player_hp := 100
var fire_cooldown := 0.0
var enemy_timer := 0.0
var pickup_timer := 8.0
var difficulty_timer := 0.0
var spawn_interval := 1.25
var playing := false
var game_over := false
var rng := RandomNumberGenerator.new()

var world_speed := 13.0
var sea_tiles: Array[MeshInstance3D] = []
var cloud_tiles: Array[Node3D] = []

@onready var enemy_container := Node3D.new()
@onready var bullet_container := Node3D.new()
@onready var fx_container := Node3D.new()


func _ready() -> void:
	rng.randomize()
	add_child(enemy_container)
	add_child(bullet_container)
	add_child(fx_container)
	_setup_world()
	_setup_player()
	_setup_ui()
	_show_title()


func _process(delta: float) -> void:
	_update_background(delta)
	_update_fx(delta)
	if not playing:
		if Input.is_action_just_pressed("fire"):
			_start_game()
		return

	_update_player(delta)
	_update_bullets(delta)
	_update_enemies(delta)
	_update_pickups(delta)
	_spawn_logic(delta)


func _setup_world() -> void:
	camera = Camera3D.new()
	camera.name = "CombatCamera"
	camera.projection = Camera3D.PROJECTION_ORTHOGONAL
	camera.size = 19.0
	camera.position = Vector3(0.0, 18.0, 15.0)
	camera.rotation_degrees = Vector3(-55.0, 0.0, 0.0)
	add_child(camera)

	var world_env := WorldEnvironment.new()
	var env := Environment.new()
	env.background_mode = Environment.BG_SKY
	env.sky = Sky.new()
	var sky_mat := ProceduralSkyMaterial.new()
	sky_mat.sky_top_color = Color(0.01, 0.08, 0.16)
	sky_mat.sky_horizon_color = Color(0.75, 0.42, 0.22)
	sky_mat.ground_bottom_color = Color(0.01, 0.03, 0.08)
	env.sky.sky_material = sky_mat
	env.glow_enabled = true
	env.glow_intensity = 0.55
	env.glow_bloom = 0.2
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	env.adjustment_enabled = true
	env.adjustment_saturation = 1.1
	world_env.environment = env
	add_child(world_env)

	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-45, -25, -10)
	sun.light_energy = 2.2
	sun.light_color = Color(1.0, 0.72, 0.45)
	add_child(sun)

	var fill := OmniLight3D.new()
	fill.position = Vector3(0, 8, 4)
	fill.light_energy = 2.5
	fill.omni_range = 22
	fill.light_color = Color(0.22, 0.58, 1.0)
	add_child(fill)

	for i in range(5):
		var sea := MeshInstance3D.new()
		var sea_mesh := PlaneMesh.new()
		sea_mesh.size = Vector2(26, 16)
		sea.mesh = sea_mesh
		sea.material_override = _mat(Color(0.02, 0.23, 0.35), 0.55, 0.35)
		sea.position = Vector3(0, -0.75, -18 + i * 12)
		sea.rotation_degrees.y = 0
		add_child(sea)
		sea_tiles.append(sea)

	for i in range(22):
		var cloud := _make_cloud()
		cloud.position = Vector3(rng.randf_range(-11, 11), rng.randf_range(0.2, 1.1), rng.randf_range(-18, 18))
		add_child(cloud)
		cloud_tiles.append(cloud)


func _setup_player() -> void:
	player = Area3D.new()
	player.name = "GarudaFighter"
	player.position = Vector3(0, 1.25, 6.5)
	player.collision_layer = 1
	player.collision_mask = 2 | 4 | 8
	player.area_entered.connect(_on_player_area_entered)
	add_child(player)

	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(1.25, 0.6, 1.55)
	shape.shape = box
	player.add_child(shape)

	var ship_model := PLAYER_SHIP_SCENE.instantiate()
	ship_model.name = "GarudaFighterModel"
	player.add_child(ship_model)


func _setup_ui() -> void:
	ui = CanvasLayer.new()
	add_child(ui)

	var hud := Control.new()
	hud.set_anchors_preset(Control.PRESET_FULL_RECT)
	ui.add_child(hud)

	score_label = Label.new()
	score_label.position = Vector2(28, 24)
	score_label.add_theme_font_size_override("font_size", 26)
	score_label.text = "SCORE 0"
	hud.add_child(score_label)

	hp_bar = ProgressBar.new()
	hp_bar.position = Vector2(28, 62)
	hp_bar.size = Vector2(250, 18)
	hp_bar.max_value = 100
	hp_bar.value = player_hp
	hp_bar.show_percentage = false
	hud.add_child(hp_bar)

	status_label = Label.new()
	status_label.position = Vector2(28, 88)
	status_label.add_theme_font_size_override("font_size", 16)
	status_label.text = "WASD move  |  SPACE fire"
	hud.add_child(status_label)

	title_panel = _make_overlay_panel()
	title_panel.visible = false
	ui.add_child(title_panel)

	key_art = TextureRect.new()
	key_art.texture = load("res://assets/garuda_wars_key_art.png")
	key_art.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	key_art.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	key_art.set_anchors_preset(Control.PRESET_FULL_RECT)
	title_panel.add_child(key_art)

	var shade := ColorRect.new()
	shade.color = Color(0.01, 0.02, 0.04, 0.48)
	shade.set_anchors_preset(Control.PRESET_FULL_RECT)
	title_panel.add_child(shade)

	var title := Label.new()
	title.text = "GARUDA WARS"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size", 64)
	title.add_theme_color_override("font_color", Color(1.0, 0.88, 0.48))
	title.anchor_left = 0
	title.anchor_right = 1
	title.offset_top = 175
	title.offset_bottom = 260
	title_panel.add_child(title)

	var prompt := Label.new()
	prompt.text = "PRESS SPACE TO LAUNCH"
	prompt.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	prompt.add_theme_font_size_override("font_size", 24)
	prompt.anchor_left = 0
	prompt.anchor_right = 1
	prompt.offset_top = 290
	prompt.offset_bottom = 340
	title_panel.add_child(prompt)

	game_over_panel = _make_overlay_panel()
	game_over_panel.visible = false
	ui.add_child(game_over_panel)


func _make_overlay_panel() -> Control:
	var panel := Control.new()
	panel.set_anchors_preset(Control.PRESET_FULL_RECT)
	return panel


func _show_title() -> void:
	playing = false
	game_over = false
	title_panel.visible = true
	game_over_panel.visible = false


func _start_game() -> void:
	score = 0
	player_hp = 100
	spawn_interval = 1.25
	fire_cooldown = 0
	enemy_timer = 0
	pickup_timer = 8
	difficulty_timer = 0
	playing = true
	game_over = false
	player.position = Vector3(0, 1.25, 6.5)
	title_panel.visible = false
	game_over_panel.visible = false
	_clear_container(enemy_container)
	_clear_container(bullet_container)
	_clear_container(fx_container)
	_update_hud()


func _end_game() -> void:
	playing = false
	game_over = true
	game_over_panel.visible = true
	_clear_container(game_over_panel)
	var backdrop := ColorRect.new()
	backdrop.color = Color(0.01, 0.01, 0.015, 0.68)
	backdrop.set_anchors_preset(Control.PRESET_FULL_RECT)
	game_over_panel.add_child(backdrop)
	var label := Label.new()
	label.text = "MISSION FAILED\nSCORE %d\nPRESS SPACE TO RETRY" % score
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	label.add_theme_font_size_override("font_size", 38)
	label.set_anchors_preset(Control.PRESET_FULL_RECT)
	game_over_panel.add_child(label)


func _update_player(delta: float) -> void:
	var input := Vector2(
		Input.get_action_strength("move_right") - Input.get_action_strength("move_left"),
		Input.get_action_strength("move_down") - Input.get_action_strength("move_up")
	)
	if input.length() > 1:
		input = input.normalized()
	player.position.x = clamp(player.position.x + input.x * 10.0 * delta, -8.7, 8.7)
	player.position.z = clamp(player.position.z + input.y * 10.0 * delta, -7.0, 7.3)
	player.rotation_degrees.z = lerp(player.rotation_degrees.z, -input.x * 18.0, 9.0 * delta)
	player.rotation_degrees.x = lerp(player.rotation_degrees.x, input.y * 8.0, 7.0 * delta)

	fire_cooldown = maxf(0.0, fire_cooldown - delta)
	if Input.is_action_pressed("fire") and fire_cooldown <= 0.0:
		_spawn_player_shot(Vector3(-0.38, 0.03, -0.85))
		_spawn_player_shot(Vector3(0.38, 0.03, -0.85))
		fire_cooldown = 0.13


func _spawn_logic(delta: float) -> void:
	enemy_timer -= delta
	pickup_timer -= delta
	difficulty_timer += delta
	if difficulty_timer > 8.0:
		spawn_interval = maxf(0.46, spawn_interval - 0.08)
		difficulty_timer = 0
	if enemy_timer <= 0:
		_spawn_enemy()
		enemy_timer = spawn_interval + rng.randf_range(-0.18, 0.22)
	if pickup_timer <= 0:
		_spawn_pickup()
		pickup_timer = rng.randf_range(10.0, 15.0)


func _spawn_player_shot(offset: Vector3) -> void:
	var bullet := _make_projectile(Color(0.2, 0.95, 1.0), PLAYER_BULLET)
	bullet.position = player.position + offset
	bullet.set_meta("velocity", Vector3(0, 0, -27))
	bullet.set_meta("damage", 22)
	bullet_container.add_child(bullet)
	_spawn_flash(bullet.position, Color(0.2, 0.95, 1.0), 0.16)


func _spawn_enemy_shot(enemy: Area3D) -> void:
	var bullet := _make_projectile(Color(1.0, 0.25, 0.12), ENEMY_BULLET)
	bullet.position = enemy.position + Vector3(0, 0, 0.85)
	var dir := (player.position - bullet.position).normalized()
	bullet.set_meta("velocity", dir * 12.5)
	bullet.set_meta("damage", 12)
	bullet_container.add_child(bullet)


func _spawn_enemy() -> void:
	var enemy := Area3D.new()
	enemy.name = "RivalDrone"
	enemy.collision_layer = 2
	enemy.collision_mask = 1 | 16
	enemy.position = Vector3(rng.randf_range(-8.4, 8.4), 1.25, -9.8)
	enemy.set_meta("kind", ENEMY)
	enemy.set_meta("hp", 44 + int(score / 450) * 6)
	enemy.set_meta("speed", rng.randf_range(4.6, 7.1) + score * 0.002)
	enemy.set_meta("sway", rng.randf_range(1.5, 3.2))
	enemy.set_meta("phase", rng.randf_range(0.0, TAU))
	enemy.set_meta("shot_timer", rng.randf_range(1.1, 2.1))
	enemy.area_entered.connect(_on_enemy_area_entered.bind(enemy))
	enemy_container.add_child(enemy)

	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(1.35, 0.65, 1.25)
	shape.shape = box
	enemy.add_child(shape)
	_add_ship_mesh(enemy, false)


func _spawn_pickup() -> void:
	var pickup := Area3D.new()
	pickup.name = "RepairOrb"
	pickup.collision_layer = 8
	pickup.collision_mask = 1
	pickup.position = Vector3(rng.randf_range(-8, 8), 1.25, -9.5)
	pickup.set_meta("kind", PICKUP)
	enemy_container.add_child(pickup)
	var shape := CollisionShape3D.new()
	var sphere := SphereShape3D.new()
	sphere.radius = 0.48
	shape.shape = sphere
	pickup.add_child(shape)
	var mesh := MeshInstance3D.new()
	var orb_mesh := SphereMesh.new()
	orb_mesh.radius = 0.35
	orb_mesh.height = 0.7
	mesh.mesh = orb_mesh
	mesh.material_override = _emissive_mat(Color(0.25, 1.0, 0.45), 1.8)
	pickup.add_child(mesh)


func _update_bullets(delta: float) -> void:
	for bullet in bullet_container.get_children():
		bullet.position += (bullet.get_meta("velocity") as Vector3) * delta
		if bullet.position.z < -12 or bullet.position.z > 12 or absf(bullet.position.x) > 12:
			bullet.queue_free()


func _update_enemies(delta: float) -> void:
	for enemy in enemy_container.get_children():
		if String(enemy.get_meta("kind", "")) == PICKUP:
			enemy.position.z += 4.0 * delta
			enemy.rotation_degrees.y += 150 * delta
			if enemy.position.z > 11:
				enemy.queue_free()
			continue

		var speed: float = float(enemy.get_meta("speed"))
		var phase: float = float(enemy.get_meta("phase"))
		var sway: float = float(enemy.get_meta("sway"))
		enemy.position.z += speed * delta
		enemy.position.x += sin(Time.get_ticks_msec() * 0.0018 + phase) * sway * delta
		enemy.rotation_degrees.z = sin(Time.get_ticks_msec() * 0.002 + phase) * 14
		var shot_timer: float = float(enemy.get_meta("shot_timer")) - delta
		if shot_timer <= 0:
			_spawn_enemy_shot(enemy)
			shot_timer = rng.randf_range(1.25, 2.4)
		enemy.set_meta("shot_timer", shot_timer)
		if enemy.position.z > 10:
			_damage_player(14)
			enemy.queue_free()


func _update_pickups(_delta: float) -> void:
	pass


func _update_background(delta: float) -> void:
	for sea in sea_tiles:
		sea.position.z += world_speed * 0.36 * delta
		if sea.position.z > 24:
			sea.position.z -= 60
	for cloud in cloud_tiles:
		cloud.position.z += world_speed * delta
		cloud.rotation_degrees.y += 4 * delta
		if cloud.position.z > 13:
			cloud.position.z = -22
			cloud.position.x = rng.randf_range(-11, 11)
			cloud.position.y = rng.randf_range(0.1, 1.2)


func _update_fx(delta: float) -> void:
	for fx in fx_container.get_children():
		var ttl: float = float(fx.get_meta("ttl", 0.0)) - delta
		fx.set_meta("ttl", ttl)
		fx.scale *= 1.0 + delta * 2.8
		var mesh: MeshInstance3D = fx as MeshInstance3D
		if mesh and mesh.material_override:
			var mat: StandardMaterial3D = mesh.material_override as StandardMaterial3D
			var color: Color = mat.albedo_color
			color.a = maxf(0.0, ttl * 4.0)
			mat.albedo_color = color
		if ttl <= 0:
			fx.queue_free()


func _on_player_area_entered(area: Area3D) -> void:
	var kind: String = String(area.get_meta("kind", ""))
	if kind == ENEMY_BULLET:
		_damage_player(int(area.get_meta("damage", 10)))
		_spawn_flash(area.position, Color(1, 0.2, 0.05), 0.32)
		area.queue_free()
	elif kind == ENEMY:
		_damage_player(25)
		_explode_enemy(area)
	elif kind == PICKUP:
		player_hp = mini(100, player_hp + 25)
		_update_hud()
		_spawn_flash(area.position, Color(0.25, 1.0, 0.45), 0.4)
		area.queue_free()


func _on_enemy_area_entered(area: Area3D, enemy: Area3D) -> void:
	if String(area.get_meta("kind", "")) != PLAYER_BULLET:
		return
	var hp: int = int(enemy.get_meta("hp")) - int(area.get_meta("damage", 20))
	enemy.set_meta("hp", hp)
	_spawn_flash(area.position, Color(0.25, 0.9, 1.0), 0.2)
	area.queue_free()
	if hp <= 0:
		_explode_enemy(enemy)


func _explode_enemy(enemy: Area3D) -> void:
	score += 100
	_update_hud()
	_spawn_flash(enemy.position, Color(1.0, 0.48, 0.12), 0.7)
	enemy.queue_free()


func _damage_player(amount: int) -> void:
	player_hp -= amount
	_update_hud()
	_spawn_flash(player.position, Color(1.0, 0.18, 0.08), 0.42)
	if player_hp <= 0:
		player_hp = 0
		_update_hud()
		_end_game()


func _update_hud() -> void:
	score_label.text = "SCORE %d" % score
	hp_bar.value = player_hp


func _make_projectile(color: Color, kind: String) -> Area3D:
	var bullet := Area3D.new()
	bullet.collision_layer = 16 if kind == PLAYER_BULLET else 4
	bullet.collision_mask = 2 if kind == PLAYER_BULLET else 1
	bullet.set_meta("kind", kind)
	var shape := CollisionShape3D.new()
	var sphere := SphereShape3D.new()
	sphere.radius = 0.16
	shape.shape = sphere
	bullet.add_child(shape)
	var mesh := MeshInstance3D.new()
	var projectile_mesh := CapsuleMesh.new()
	projectile_mesh.radius = 0.12
	projectile_mesh.height = 0.7
	mesh.mesh = projectile_mesh
	mesh.rotation_degrees.x = 90
	mesh.material_override = _emissive_mat(color, 2.6)
	bullet.add_child(mesh)
	return bullet


func _add_ship_mesh(root: Node3D, is_player_ship: bool) -> void:
	var body := MeshInstance3D.new()
	var body_mesh := PrismMesh.new()
	body_mesh.size = Vector3(0.82, 0.55, 1.75)
	body.mesh = body_mesh
	body.rotation_degrees.x = 90
	body.material_override = _mat(Color(0.86, 0.08, 0.05) if is_player_ship else Color(0.22, 0.26, 0.34), 0.25, 0.6)
	root.add_child(body)

	var nose := MeshInstance3D.new()
	var nose_mesh := CylinderMesh.new()
	nose_mesh.top_radius = 0.0
	nose_mesh.bottom_radius = 0.36
	nose_mesh.height = 0.9
	nose.mesh = nose_mesh
	nose.position.z = -0.72 if is_player_ship else 0.72
	nose.rotation_degrees.x = -90 if is_player_ship else 90
	nose.material_override = _mat(Color(1.0, 0.78, 0.18) if is_player_ship else Color(0.9, 0.18, 0.1), 0.2, 0.55)
	root.add_child(nose)

	for side in [-1, 1]:
		var wing := MeshInstance3D.new()
		var wing_mesh := BoxMesh.new()
		wing_mesh.size = Vector3(1.1, 0.08, 0.42)
		wing.mesh = wing_mesh
		wing.position = Vector3(side * 0.72, -0.02, 0.12)
		wing.rotation_degrees.z = side * 10
		wing.material_override = _mat(Color(0.94, 0.94, 0.88) if is_player_ship else Color(0.12, 0.16, 0.23), 0.18, 0.55)
		root.add_child(wing)

		var engine := MeshInstance3D.new()
		var engine_mesh := CylinderMesh.new()
		engine_mesh.top_radius = 0.12
		engine_mesh.bottom_radius = 0.12
		engine_mesh.height = 0.45
		engine.mesh = engine_mesh
		engine.position = Vector3(side * 0.43, -0.02, 0.78 if is_player_ship else -0.78)
		engine.rotation_degrees.x = 90
		engine.material_override = _emissive_mat(Color(0.1, 0.8, 1.0) if is_player_ship else Color(1.0, 0.15, 0.08), 2.2)
		root.add_child(engine)

	root.rotation_degrees.y = 180 if not is_player_ship else 0


func _make_cloud() -> Node3D:
	var cloud := Node3D.new()
	var count := rng.randi_range(3, 6)
	for i in range(count):
		var puff := MeshInstance3D.new()
		var puff_mesh := SphereMesh.new()
		puff_mesh.radius = rng.randf_range(0.45, 1.2)
		puff_mesh.height = puff_mesh.radius * 1.25
		puff.mesh = puff_mesh
		puff.scale.x = rng.randf_range(1.3, 2.4)
		puff.scale.z = rng.randf_range(0.45, 0.9)
		puff.position = Vector3(rng.randf_range(-1.5, 1.5), rng.randf_range(-0.15, 0.25), rng.randf_range(-0.7, 0.7))
		puff.material_override = _mat(Color(0.88, 0.92, 0.95, 0.62), 0.85, 0.05, true)
		cloud.add_child(puff)
	return cloud


func _spawn_flash(pos: Vector3, color: Color, size: float) -> void:
	var flash := MeshInstance3D.new()
	var flash_mesh := SphereMesh.new()
	flash_mesh.radius = size
	flash_mesh.height = size * 2
	flash.mesh = flash_mesh
	flash.position = pos
	flash.material_override = _emissive_mat(color, 2.8)
	flash.set_meta("ttl", 0.24)
	fx_container.add_child(flash)


func _mat(color: Color, roughness: float = 0.55, metallic: float = 0.0, transparent: bool = false) -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	material.roughness = roughness
	material.metallic = metallic
	if transparent:
		material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		material.blend_mode = BaseMaterial3D.BLEND_MODE_MIX
	return material


func _emissive_mat(color: Color, energy: float) -> StandardMaterial3D:
	var material := _mat(color, 0.25, 0.0)
	material.emission_enabled = true
	material.emission = color
	material.emission_energy_multiplier = energy
	return material


func _clear_container(node: Node) -> void:
	for child in node.get_children():
		child.queue_free()
