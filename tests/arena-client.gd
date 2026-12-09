extends SceneTree

func _initialize() -> void:
	call_deferred("go")

func wait_for(test: Callable, max_seconds: float) -> bool:
	var until := Time.get_ticks_msec()+int(max_seconds*1000)
	while not test.call():
		if Time.get_ticks_msec()>until:
			return false
		await create_timer(.06).timeout
	return true

func expect(ok: bool, error: String) -> void:
	if not ok:
		printerr("ERRO: ", error)
		quit(1)

func go() -> void:
	change_scene_to_file(str(ProjectSettings.get_setting("application/run/main_scene")))
	await process_frame
	await process_frame
	var a: Node = current_scene
	expect(a.has_method("practice"),"a abertura não é a arena 3D")
	expect(a.actor.skeleton.get_bone_count()>=70,"o humano importado precisa de um esqueleto completo")
	var anim: AnimationPlayer = a.actor.animator
	expect(anim.has_animation("Idle") and anim.has_animation("Walk") and anim.has_animation("Run"),"clipes humanos ausentes")
	var bone := int(a.actor.skeleton.find_bone("Bip01 L Thigh"))
	expect(bone>=0,"osso de referência ausente")
	a.actor.motion(6.8,1)
	anim.advance(.25)
	var pose: Quaternion = a.actor.skeleton.get_bone_pose_rotation(bone)
	anim.advance(.21)
	var next_pose: Quaternion = a.actor.skeleton.get_bone_pose_rotation(bone)
	expect(a.actor.action==&"Run" and absf(pose.dot(next_pose))<.9999,"corrida não move o esqueleto")
	a.practice()
	expect(a.stage=="hide" and a.menu.visible==false,"lobby e modo treino")
	expect(a.walk(Vector2(-17,-10))==false,"galpão não bloqueia")
	expect(a.world.get_child_count()>35,"mapa e iluminação não carregaram")
	a.clock = .001
	if not await wait_for(func():return a.stage=="hunt",3):
		expect(false,"treino não passou à busca")
		return
	a.p = Vector2(0,13)
	a.q = Vector2(0,10)
	a.yaw = 0.0
	a.fire()
	expect(a.stage=="pause" and a.scores[0]>0,"pontuação por marca no treino")
	a.leave()
	var b: Node = load("res://arena3d.tscn").instantiate()
	root.add_child(b)
	a.send("create")
	if not await wait_for(func():return a.stage=="wait",5):
		expect(false,"sala online não abriu.")
		return
	b.join_field.text = a.code
	b.join_room()
	if not await wait_for(func():return a.stage=="hide" and b.stage=="hide",5):
		expect(false,"segundo cliente não entrou.")
		return
	if not await wait_for(func():return a.stage=="hunt" and b.stage=="hunt",9):
		expect(false,"busca online não iniciou.")
		return
	a.yaw = -atan2(2.0,38.0)
	a.fire()
	if not await wait_for(func():return a.charges==6 and b.charges==6,5):
		expect(false,"pulso online não sincronizou.")
		return
	print("OK: rig humano e corrida animada; treino; dois clientes online e pulso sincronizado.")
	quit()
