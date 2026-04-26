@tool
extends Node3D

@export var accent_color := Color(0.92, 0.06, 0.04)
@export var gold_color := Color(1.0, 0.72, 0.18)
@export var hull_color := Color(0.92, 0.9, 0.82)
@export var underside_color := Color(0.07, 0.09, 0.13)
@export var engine_color := Color(0.1, 0.85, 1.0)


func _ready() -> void:
	if get_child_count() == 0:
		build()


func build() -> void:
	_clear_children()
	_add_fuselage()
	_add_beak_nose()
	_add_canopy()
	_add_wings()
	_add_tail()
	_add_engines()
	_add_detail_stripes()


func _add_fuselage() -> void:
	var body := _mesh("Hull", PrismMesh.new(), hull_color, 0.28, 0.55)
	var body_mesh: PrismMesh = body.mesh as PrismMesh
	body_mesh.size = Vector3(0.9, 0.55, 2.25)
	body.rotation_degrees.x = 90
	add_child(body)

	var belly := _mesh("GraphiteBelly", BoxMesh.new(), underside_color, 0.38, 0.45)
	var belly_mesh: BoxMesh = belly.mesh as BoxMesh
	belly_mesh.size = Vector3(0.72, 0.12, 1.55)
	belly.position = Vector3(0, -0.29, 0.18)
	add_child(belly)


func _add_beak_nose() -> void:
	var nose := _mesh("GoldenBeakNose", CylinderMesh.new(), gold_color, 0.22, 0.65)
	var nose_mesh: CylinderMesh = nose.mesh as CylinderMesh
	nose_mesh.top_radius = 0.0
	nose_mesh.bottom_radius = 0.34
	nose_mesh.height = 0.95
	nose.position.z = -1.18
	nose.rotation_degrees.x = -90
	add_child(nose)


func _add_canopy() -> void:
	var canopy := _mesh("Canopy", SphereMesh.new(), Color(0.015, 0.08, 0.12), 0.08, 0.1)
	var canopy_mesh: SphereMesh = canopy.mesh as SphereMesh
	canopy_mesh.radius = 0.34
	canopy_mesh.height = 0.45
	canopy.scale = Vector3(0.75, 0.32, 1.15)
	canopy.position = Vector3(0, 0.24, -0.33)
	var mat: StandardMaterial3D = canopy.material_override as StandardMaterial3D
	mat.emission_enabled = true
	mat.emission = Color(0.02, 0.35, 0.48)
	mat.emission_energy_multiplier = 0.45
	add_child(canopy)


func _add_wings() -> void:
	for side in [-1, 1]:
		var main := _mesh("SweptWing%s" % side, BoxMesh.new(), hull_color, 0.26, 0.45)
		var main_mesh: BoxMesh = main.mesh as BoxMesh
		main_mesh.size = Vector3(1.55, 0.08, 0.5)
		main.position = Vector3(side * 0.88, -0.03, 0.07)
		main.rotation_degrees = Vector3(0, side * -7, side * 9)
		add_child(main)

		var outer := _mesh("RedFeatherWing%s" % side, BoxMesh.new(), accent_color, 0.32, 0.4)
		var outer_mesh: BoxMesh = outer.mesh as BoxMesh
		outer_mesh.size = Vector3(1.05, 0.07, 0.34)
		outer.position = Vector3(side * 1.58, -0.07, 0.2)
		outer.rotation_degrees = Vector3(0, side * -18, side * 15)
		add_child(outer)

		var feather := _mesh("GoldFeatherTip%s" % side, BoxMesh.new(), gold_color, 0.24, 0.55)
		var feather_mesh: BoxMesh = feather.mesh as BoxMesh
		feather_mesh.size = Vector3(0.72, 0.06, 0.18)
		feather.position = Vector3(side * 2.04, -0.05, -0.03)
		feather.rotation_degrees = Vector3(0, side * -25, side * 21)
		add_child(feather)


func _add_tail() -> void:
	var spine := _mesh("RedTailSpine", BoxMesh.new(), accent_color, 0.3, 0.35)
	var spine_mesh: BoxMesh = spine.mesh as BoxMesh
	spine_mesh.size = Vector3(0.16, 0.62, 0.5)
	spine.position = Vector3(0, 0.28, 0.93)
	spine.rotation_degrees.x = -18
	add_child(spine)

	for side in [-1, 1]:
		var fin := _mesh("GoldTailFin%s" % side, BoxMesh.new(), gold_color, 0.24, 0.5)
		var fin_mesh: BoxMesh = fin.mesh as BoxMesh
		fin_mesh.size = Vector3(0.18, 0.48, 0.58)
		fin.position = Vector3(side * 0.42, 0.12, 0.95)
		fin.rotation_degrees = Vector3(-18, 0, side * 28)
		add_child(fin)


func _add_engines() -> void:
	for side in [-1, 1]:
		var pod := _mesh("EnginePod%s" % side, CylinderMesh.new(), underside_color, 0.2, 0.7)
		var pod_mesh: CylinderMesh = pod.mesh as CylinderMesh
		pod_mesh.top_radius = 0.16
		pod_mesh.bottom_radius = 0.19
		pod_mesh.height = 0.58
		pod.position = Vector3(side * 0.43, -0.09, 1.03)
		pod.rotation_degrees.x = 90
		add_child(pod)

		var glow := _mesh("EngineGlow%s" % side, CylinderMesh.new(), engine_color, 0.1, 0.0)
		var glow_mesh: CylinderMesh = glow.mesh as CylinderMesh
		glow_mesh.top_radius = 0.13
		glow_mesh.bottom_radius = 0.13
		glow_mesh.height = 0.12
		glow.position = Vector3(side * 0.43, -0.09, 1.34)
		glow.rotation_degrees.x = 90
		glow.material_override = _emissive_mat(engine_color, 3.2)
		add_child(glow)


func _add_detail_stripes() -> void:
	for side in [-1, 1]:
		var stripe := _mesh("RedHullStripe%s" % side, BoxMesh.new(), accent_color, 0.35, 0.2)
		var stripe_mesh: BoxMesh = stripe.mesh as BoxMesh
		stripe_mesh.size = Vector3(0.08, 0.03, 1.28)
		stripe.position = Vector3(side * 0.27, 0.28, 0.06)
		stripe.rotation_degrees.y = side * 3
		add_child(stripe)

	var crest := _mesh("GoldCrest", BoxMesh.new(), gold_color, 0.22, 0.55)
	var crest_mesh: BoxMesh = crest.mesh as BoxMesh
	crest_mesh.size = Vector3(0.16, 0.06, 0.7)
	crest.position = Vector3(0, 0.33, -0.52)
	add_child(crest)


func _mesh(node_name: String, mesh: Mesh, color: Color, roughness: float, metallic: float) -> MeshInstance3D:
	var instance := MeshInstance3D.new()
	instance.name = node_name
	instance.mesh = mesh
	instance.material_override = _mat(color, roughness, metallic)
	return instance


func _mat(color: Color, roughness: float, metallic: float) -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	material.roughness = roughness
	material.metallic = metallic
	return material


func _emissive_mat(color: Color, energy: float) -> StandardMaterial3D:
	var material := _mat(color, 0.18, 0.0)
	material.emission_enabled = true
	material.emission = color
	material.emission_energy_multiplier = energy
	return material


func _clear_children() -> void:
	for child in get_children():
		child.queue_free()
