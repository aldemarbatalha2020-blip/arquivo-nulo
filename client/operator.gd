extends Node3D

const HUMAN := preload("res://models/operator_09.glb")
const TEAL_UNIFORM := preload("res://models/operador_09.jpg")
const AMBER_UNIFORM := preload("res://models/operador_rival.jpg")
var primary := true
var model: Node3D
var animator: AnimationPlayer
var skeleton: Skeleton3D
var action := &""
var speed_filter := 0.0

func _ready() -> void:
	model = HUMAN.instantiate() as Node3D
	model.name = "Humano"
	model.rotation.y = PI
	add_child(model)
	for child in model.find_children("*","MeshInstance3D",true,false):
		var mesh_node := child as MeshInstance3D
		for i in mesh_node.mesh.get_surface_count():
			var original := mesh_node.mesh.surface_get_material(i) as StandardMaterial3D
			if original != null and original.resource_name.begins_with("m017_body"):
				var outfit := original.duplicate() as StandardMaterial3D
				outfit.albedo_texture = TEAL_UNIFORM if primary else AMBER_UNIFORM
				mesh_node.set_surface_override_material(i,outfit)
	animator = model.find_children("*","AnimationPlayer",true,false)[0] as AnimationPlayer
	skeleton = model.find_children("*","Skeleton3D",true,false)[0] as Skeleton3D
	for name in [&"Idle",&"Walk",&"Run"]:
		animator.get_animation(name).loop_mode = Animation.LOOP_LINEAR
	animator.set_blend_time(&"Idle",&"Walk",.19)
	animator.set_blend_time(&"Walk",&"Run",.15)
	animator.set_blend_time(&"Run",&"Walk",.18)
	animator.set_blend_time(&"Walk",&"Idle",.23)
	animator.set_blend_time(&"Run",&"Idle",.27)
	animator.set_blend_time(&"Idle",&"Run",.18)
	motion(0.0,1.0)

func motion(real_speed: float, dt: float, air := false) -> void:
	speed_filter = lerpf(speed_filter,real_speed,minf(1,dt*12))
	var next := &"Idle"
	if speed_filter>.34:
		next = &"Run" if speed_filter>=5.3 else &"Walk"
	if air:
		next = &"Run" if speed_filter>2.5 else &"Walk"
	if next!=action:
		animator.play(next)
		action = next
	var playback := 1.0
	match action:
		&"Walk": playback = clampf(speed_filter/2.6,.68,1.67)
		&"Run": playback = clampf(speed_filter/6.6,.8,1.43)
	animator.speed_scale = playback*.42 if air else playback
