extends SceneTree

func _initialize() -> void:
	call_deferred("test")

func wait_for(check: Callable, seconds: float, description: String) -> bool:
	var until := Time.get_ticks_msec()+int(seconds*1000)
	while not check.call():
		if Time.get_ticks_msec()>=until:
			printerr("Falha: "+description)
			quit(1)
			return false
		await create_timer(0.08).timeout
	return true

func test() -> void:
	change_scene_to_file("res://main.tscn")
	await process_frame
	await process_frame
	var scene: Node = current_scene
	var stack: Node = scene.shell.get_child(0)
	var found := false
	for item in stack.get_children():
		if item is Button and "MIRA FANTASMA" in item.text:
			item.pressed.emit()
			found = true
			break
	if not found:
		printerr("Botão do modo não encontrado")
		quit(1)
		return
	await process_frame
	await process_frame
	var a: Control = current_scene
	var b: Control = load("res://duel.tscn").instantiate()
	root.add_child(b)
	b.hide()
	a.create.pressed.emit()
	if not await wait_for(func(): return a.state.get("stage")=="waiting",70,"criar sala A"): return
	b.code_box.text = str(a.state["room"])
	b.enter.pressed.emit()
	if not await wait_for(func(): return b.state.get("stage")=="hide",8,"entrar na sala B"): return
	b.cells[6].pressed.emit()
	if not await wait_for(func(): return b.state.get("pad")==6,4,"escolher abrigo B"): return
	if not await wait_for(func(): return a.state.get("stage")=="hunt",8,"começar busca A"): return
	if a.state.get("pad")!=null:
		printerr("O visor do caçador revelou o abrigo.")
		quit(1)
		return
	a.cells[6].pressed.emit()
	a.shoot.pressed.emit()
	if not await wait_for(func(): return a.state.get("stage")=="break",4,"pulso A"): return
	if not await wait_for(func(): return b.state.get("stage")=="break",4,"placar B"): return
	if int(b.state["scores"][0])<=0:
		printerr("Placar não sincronizou")
		quit(1)
		return
	if not await wait_for(func(): return b.state.get("round")==2 and b.hunter(),8,"trocar papéis"): return
	print("OK: menu, dois clientes Godot, sala por código, pulso, placar e inversão.")
	quit()
