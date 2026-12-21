extends Node3D

const DeformableTerrain = preload("res://scripts/systems/deformable_terrain.gd")
const WORLD_SIZE := 42.0
var truck: Node3D
var terrain
var excavator_arm: Node3D
var excavator_stick: Node3D
var bucket: Node3D
var dig_particles: GPUParticles3D
var camera: Camera3D
var truck_wheels: Array[MeshInstance3D] = []
var cargo_visual: MeshInstance3D
var dump_bed: Node3D
var dumped_soil: MeshInstance3D
var deposited_soil := 0
var unloading := false
var cargo := 0
var credits := 250
var throttle := 0.0
var steering := 0.0
var hud_label: Label
var action_label: Label
var dig_cooldown := 0.0

func _ready() -> void:
	_build_world()
	_build_excavator()
	_build_dig_particles()
	_build_truck()
	_build_camera()
	_build_ui()
	_update_hud()

func _process(delta: float) -> void:
	if truck:
		truck.translate(Vector3(0, 0, -throttle * 7.0 * delta))
		truck.rotate_y(-steering * delta * 1.25)
		for wheel in truck_wheels:
			wheel.rotate_x(-throttle * delta * 3.2)
		truck.position.x = clampf(truck.position.x, -WORLD_SIZE * 0.42, WORLD_SIZE * 0.42)
		truck.position.z = clampf(truck.position.z, -WORLD_SIZE * 0.42, WORLD_SIZE * 0.42)
	if camera and truck:
		var target := truck.global_position + Vector3(0, 6.5, 10.5)
		camera.global_position = camera.global_position.lerp(target, delta * 3.0)
		camera.look_at(truck.global_position + Vector3(0, 1.0, 0))
	if dig_cooldown > 0.0:
		dig_cooldown -= delta

func _mat(color: Color, roughness := 0.9) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = color
	m.roughness = roughness
	return m

func _box(parent: Node3D, size: Vector3, pos: Vector3, color: Color) -> MeshInstance3D:
	var mesh := BoxMesh.new()
	mesh.size = size
	var node := MeshInstance3D.new()
	node.mesh = mesh
	node.position = pos
	node.material_override = _mat(color)
	parent.add_child(node)
	return node

func _cylinder(parent: Node3D, radius: float, height: float, pos: Vector3, color: Color) -> MeshInstance3D:
	var mesh := CylinderMesh.new()
	mesh.top_radius = radius
	mesh.bottom_radius = radius
	mesh.height = height
	var node := MeshInstance3D.new()
	node.mesh = mesh
	node.position = pos
	node.material_override = _mat(color)
	parent.add_child(node)
	return node

func _build_world() -> void:
	terrain = DeformableTerrain.new()
	terrain.name = "MiningTerrain"
	add_child(terrain)
	for i in range(18):
		var x := randf_range(-17, 17)
		var z := randf_range(-16, 14)
		var rock := _cylinder(self, randf_range(0.35, 1.0), randf_range(0.5, 1.5), Vector3(x, 0.25, z), Color("#756b60"))
		rock.rotation.z = randf_range(-0.2, 0.2)
	for x in [-20.0, 20.0]:
		_box(self, Vector3(1.0, 3.0, WORLD_SIZE), Vector3(x, 1.1, 0), Color("#6d5038"))
	_box(self, Vector3(8, 0.3, 6), Vector3(0, -0.02, -10), Color("#c49a61"))
	_box(self, Vector3(7, 0.25, 5), Vector3(11, 0.05, 5), Color("#777b78"))
	# Yellow perimeter makes the unloading target easy to recognize on a phone.
	_box(self, Vector3(6.8, 0.06, 0.12), Vector3(11, 0.20, 2.58), Color("#e4bb48"))
	_box(self, Vector3(6.8, 0.06, 0.12), Vector3(11, 0.20, 7.42), Color("#e4bb48"))
	_box(self, Vector3(0.12, 0.06, 4.7), Vector3(7.62, 0.20, 5), Color("#e4bb48"))
	_box(self, Vector3(0.12, 0.06, 4.7), Vector3(14.38, 0.20, 5), Color("#e4bb48"))
	var pile_mesh := SphereMesh.new()
	pile_mesh.radius = 0.85
	pile_mesh.height = 0.65
	dumped_soil = MeshInstance3D.new()
	dumped_soil.name = "DumpedSoilPile"
	dumped_soil.mesh = pile_mesh
	dumped_soil.position = Vector3(11, 0.48, 5)
	dumped_soil.material_override = _mat(Color("#80552f"))
	dumped_soil.visible = false
	add_child(dumped_soil)
	_add_sun()

func _add_sun() -> void:
	var light := DirectionalLight3D.new()
	light.rotation_degrees = Vector3(-52, -28, 0)
	light.light_energy = 1.25
	add_child(light)
	var env := WorldEnvironment.new()
	var e := Environment.new()
	e.background_mode = Environment.BG_SKY
	var sky := Sky.new()
	var sky_material := ProceduralSkyMaterial.new()
	sky_material.sky_top_color = Color("#4b91c8")
	sky_material.sky_horizon_color = Color("#d9c49b")
	sky_material.ground_bottom_color = Color("#594936")
	sky_material.ground_horizon_color = Color("#b99a72")
	sky_material.sun_angle_max = 18.0
	sky_material.use_debanding = true
	sky.sky_material = sky_material
	e.sky = sky
	e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	e.ambient_light_color = Color("#b9c8d4")
	e.ambient_light_energy = 0.65
	env.environment = e
	add_child(env)

func _build_excavator() -> void:
	var machine := Node3D.new()
	machine.name = "Excavator"
	machine.position = Vector3(-5, 0, -3)
	add_child(machine)
	_box(machine, Vector3(2.5, 0.65, 1.6), Vector3(0, 0.75, 0), Color("#e6a91d"))
	_box(machine, Vector3(1.1, 1.2, 1.0), Vector3(-0.25, 1.55, 0), Color("#f2bd35"))
	_box(machine, Vector3(0.8, 0.9, 0.85), Vector3(-0.25, 1.65, 0), Color("#263c4a"))
	for z in [-0.95, 0.95]:
		_box(machine, Vector3(2.8, 0.38, 0.38), Vector3(0, 0.35, z * 0.65), Color("#303437"))
	# Each section has its own pivot, so the boom, stick and bucket move independently.
	excavator_arm = Node3D.new()
	excavator_arm.name = "BoomPivot"
	excavator_arm.position = Vector3(0.8, 1.45, 0)
	machine.add_child(excavator_arm)
	_box(excavator_arm, Vector3(0.42, 2.0, 0.42), Vector3(0.35, 0.85, 0), Color("#e9ad20")).rotation.z = -0.45
	excavator_stick = Node3D.new()
	excavator_stick.name = "StickPivot"
	excavator_stick.position = Vector3(0.65, 1.55, 0)
	excavator_arm.add_child(excavator_stick)
	_box(excavator_stick, Vector3(0.34, 1.5, 0.34), Vector3(0.12, 0.65, 0), Color("#d99616")).rotation.z = 0.35
	bucket = Node3D.new()
	bucket.name = "BucketPivot"
	bucket.position = Vector3(0.28, 1.25, 0)
	excavator_stick.add_child(bucket)
	_box(bucket, Vector3(0.8, 0.28, 0.7), Vector3(0.22, -0.3, 0), Color("#4a5052"))
	_box(bucket, Vector3(0.12, 0.42, 0.68), Vector3(0.52, -0.48, 0), Color("#62696b"))

func _build_dig_particles() -> void:
	dig_particles = GPUParticles3D.new()
	dig_particles.name = "DiggingSoilBurst"
	dig_particles.amount = 28
	dig_particles.lifetime = 0.75
	dig_particles.one_shot = true
	dig_particles.explosiveness = 0.92
	var process_material := ParticleProcessMaterial.new()
	process_material.direction = Vector3(0, 1, 0)
	process_material.spread = 48.0
	process_material.initial_velocity_min = 1.1
	process_material.initial_velocity_max = 3.4
	process_material.gravity = Vector3(0, -5.5, 0)
	process_material.scale_min = 0.07
	process_material.scale_max = 0.16
	process_material.color = Color("#9a7048")
	dig_particles.process_material = process_material
	var particle_mesh := SphereMesh.new()
	particle_mesh.radius = 0.12
	particle_mesh.height = 0.18
	var particle_material := StandardMaterial3D.new()
	particle_material.albedo_color = Color("#9a7048")
	particle_material.roughness = 1.0
	particle_mesh.material = particle_material
	dig_particles.draw_pass_1 = particle_mesh
	dig_particles.emitting = false
	add_child(dig_particles)

func _build_truck() -> void:
	truck = Node3D.new()
	truck.position = Vector3(5, 0, 5)
	add_child(truck)
	_box(truck, Vector3(2.0, 0.7, 3.0), Vector3(0, 0.85, 0), Color("#d94d2b"))
	_box(truck, Vector3(1.65, 1.25, 1.0), Vector3(0, 1.65, -0.85), Color("#e6a52d"))
	_box(truck, Vector3(1.35, 0.9, 0.1), Vector3(0, 1.8, -1.38), Color("#8fc4d5"))
	dump_bed = Node3D.new()
	dump_bed.name = "TiltingDumpBed"
	dump_bed.position = Vector3(0, 1.48, 0.65)
	truck.add_child(dump_bed)
	_box(dump_bed, Vector3(1.9, 0.2, 1.7), Vector3.ZERO, Color("#a7a7a0"))
	_box(dump_bed, Vector3(0.12, 0.65, 1.7), Vector3(-0.92, 0.3, 0), Color("#777d80"))
	_box(dump_bed, Vector3(0.12, 0.65, 1.7), Vector3(0.92, 0.3, 0), Color("#777d80"))
	_box(dump_bed, Vector3(1.9, 0.65, 0.12), Vector3(0, 0.3, 0.8), Color("#777d80"))
	# The soil mound is attached to the tilting bed.
	var soil_mesh := SphereMesh.new()
	soil_mesh.radius = 0.72
	soil_mesh.height = 0.55
	cargo_visual = MeshInstance3D.new()
	cargo_visual.name = "VisibleCargo"
	cargo_visual.mesh = soil_mesh
	cargo_visual.position = Vector3(0, 0.42, 0)
	cargo_visual.material_override = _mat(Color("#80552f"))
	cargo_visual.visible = false
	dump_bed.add_child(cargo_visual)
	for x in [-1.05, 1.05]:
		for z in [-0.95, 0.95]:
			var wheel := _cylinder(truck, 0.48, 0.28, Vector3(x, 0.48, z), Color("#25282a"))
			wheel.rotation.z = PI / 2
			truck_wheels.append(wheel)

func _build_camera() -> void:
	camera = Camera3D.new()
	camera.position = Vector3(5, 8, 16)
	camera.current = true
	camera.fov = 62
	add_child(camera)
	camera.look_at(Vector3(0, 0, 0))

func _build_ui() -> void:
	var layer := CanvasLayer.new()
	add_child(layer)
	var panel := PanelContainer.new()
	panel.position = Vector2(18, 16)
	panel.custom_minimum_size = Vector2(330, 90)
	layer.add_child(panel)
	var v := VBoxContainer.new()
	panel.add_child(v)
	var title := Label.new()
	title.text = "DIRT WORLD MOBILE"
	title.add_theme_font_size_override("font_size", 22)
	v.add_child(title)
	hud_label = Label.new()
	v.add_child(hud_label)
	action_label = Label.new()
	action_label.text = "Dirija o caminhão e use ESCAVAR perto da máquina."
	action_label.position = Vector2(18, 116)
	layer.add_child(action_label)
	_make_hold_button(layer, "▲ ACELERAR", Vector2(-190, -90), Vector2(170, 66), "gas")
	_make_hold_button(layer, "▼ RÉ", Vector2(-190, -18), Vector2(170, 60), "reverse")
	_make_hold_button(layer, "◀", Vector2(-370, -18), Vector2(76, 76), "left")
	_make_hold_button(layer, "▶", Vector2(-105, -18), Vector2(76, 76), "right")
	_make_joint_button(layer, "LANÇA +", Vector2(-420, -245), excavator_arm, 1.0)
	_make_joint_button(layer, "LANÇA -", Vector2(-315, -245), excavator_arm, -1.0)
	_make_joint_button(layer, "BRAÇO +", Vector2(-420, -198), excavator_stick, 1.0)
	_make_joint_button(layer, "BRAÇO -", Vector2(-315, -198), excavator_stick, -1.0)
	_make_joint_button(layer, "CAÇAMBA +", Vector2(-420, -151), bucket, 1.0)
	_make_joint_button(layer, "CAÇAMBA -", Vector2(-315, -151), bucket, -1.0)
	var dig := Button.new()
	dig.text = "ESCAVAR"
	dig.size = Vector2(160, 72)
	dig.anchor_left = 1
	dig.anchor_right = 1
	dig.anchor_top = 1
	dig.anchor_bottom = 1
	dig.position = Vector2(-185, -245)
	dig.add_theme_font_size_override("font_size", 20)
	dig.pressed.connect(_dig)
	layer.add_child(dig)
	var sell := Button.new()
	sell.text = "DESCARREGAR"
	sell.size = Vector2(160, 62)
	sell.anchor_left = 1
	sell.anchor_right = 1
	sell.anchor_top = 1
	sell.anchor_bottom = 1
	sell.position = Vector2(-185, -165)
	sell.pressed.connect(_unload)
	layer.add_child(sell)

func _make_joint_button(layer: CanvasLayer, caption: String, offset: Vector2, joint: Node3D, direction: float) -> void:
	var b := Button.new()
	b.text = caption
	b.size = Vector2(98, 42)
	b.anchor_left = 1
	b.anchor_right = 1
	b.anchor_top = 1
	b.anchor_bottom = 1
	b.position = offset
	b.add_theme_font_size_override("font_size", 13)
	b.pressed.connect(func(): _move_joint(joint, direction))
	layer.add_child(b)

func _move_joint(joint: Node3D, direction: float) -> void:
	if joint == excavator_arm:
		joint.rotation.z = clampf(joint.rotation.z + direction * 0.12, -1.05, 0.25)
	elif joint == excavator_stick:
		joint.rotation.z = clampf(joint.rotation.z + direction * 0.12, -0.75, 0.95)
	elif joint == bucket:
		joint.rotation.z = clampf(joint.rotation.z + direction * 0.16, -1.2, 1.2)

func _make_hold_button(layer: CanvasLayer, caption: String, offset: Vector2, button_size: Vector2, action: String) -> void:
	var b := Button.new()
	b.text = caption
	b.size = button_size
	b.anchor_left = 1
	b.anchor_right = 1
	b.anchor_top = 1
	b.anchor_bottom = 1
	b.position = offset
	b.add_theme_font_size_override("font_size", 18)
	b.button_down.connect(func(): _set_control(action, true))
	b.button_up.connect(func(): _set_control(action, false))
	layer.add_child(b)

func _set_control(action: String, active: bool) -> void:
	match action:
		"gas": throttle = 1.0 if active else 0.0
		"reverse": throttle = -0.65 if active else 0.0
		"left": steering = 1.0 if active else 0.0
		"right": steering = -1.0 if active else 0.0

func _dig() -> void:
	if dig_cooldown > 0.0:
		return
	dig_cooldown = 0.65
	var dig_position := bucket.global_position + Vector3(0, -0.25, 0)
	var soil_collected: float = terrain.dig(dig_position, 2.35, 0.28)
	if soil_collected <= 0.001:
		action_label.text = "Este ponto já foi escavado. Tente outra área."
		return
	cargo = mini(cargo + clampi(roundi(soil_collected * 6.0), 2, 10), 100)
	dig_particles.global_position = dig_position
	dig_particles.emitting = false
	dig_particles.restart()
	var tween := create_tween()
	tween.tween_property(excavator_stick, "rotation:z", excavator_stick.rotation.z - 0.12, 0.18)
	tween.tween_property(bucket, "rotation:z", bucket.rotation.z - 0.45, 0.18)
	tween.tween_property(bucket, "rotation:z", bucket.rotation.z + 0.45, 0.25)
	_update_hud()
	action_label.text = "Terra coletada! Carga: %d%%" % cargo

func _unload() -> void:
	if unloading:
		return
	if cargo <= 0:
		action_label.text = "O caminhão está vazio. Escave primeiro!"
		return
	if truck.global_position.distance_to(Vector3(11, 0, 5)) > 4.0:
		action_label.text = "Posicione o caminhão dentro da área amarela para descarregar."
		return
	var delivered_load := cargo
	unloading = true
	cargo = 0
	_update_hud()
	action_label.text = "Basculando a caçamba do caminhão..."
	var tween := create_tween()
	tween.tween_property(dump_bed, "rotation:x", -0.62, 0.65).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tween.tween_callback(_finish_unload.bind(delivered_load))
	tween.tween_interval(0.25)
	tween.tween_property(dump_bed, "rotation:x", 0.0, 0.55).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	tween.tween_callback(_end_unload)

func _end_unload() -> void:
	unloading = false

func _finish_unload(delivered_load: int) -> void:
	deposited_soil = mini(deposited_soil + delivered_load, 100)
	var pile_scale := 0.35 + float(deposited_soil) / 100.0 * 1.1
	dumped_soil.visible = true
	dumped_soil.scale = Vector3(pile_scale, pile_scale, pile_scale)
	credits += delivered_load * 4
	_update_hud()
	action_label.text = "Descarga concluída! +$%d créditos." % (delivered_load * 4)

func _update_hud() -> void:
	if hud_label:
		hud_label.text = "Carga: %d%%   |   Créditos: $%d" % [cargo, credits]
	if cargo_visual:
		cargo_visual.visible = cargo > 0
		var load_scale := 0.45 + float(cargo) / 100.0 * 0.9
		cargo_visual.scale = Vector3(load_scale, load_scale, load_scale)
