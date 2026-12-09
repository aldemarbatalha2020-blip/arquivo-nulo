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
	var entry := str(ProjectSettings.get_setting("application/run/main_scene"))
	if entry != "res://duel.tscn":
		printerr("O aplicativo não abre direto no duelo: ",entry)
		quit(1)
		return
	change_scene_to_file(entry)
	await process_frame
	await process_frame
	var a: Control = current_scene
	if not a.lobby.visible or a.leave.visible:
		printerr("A tela inicial da arena não abriu.")
		quit(1)
		return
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
	a.leave.pressed.emit()
	if not a.lobby.visible or a.play.visible or not a.token.is_empty():
		printerr("Sair da arena não voltou à tela inicial.")
		quit(1)
		return
	print("OK: abertura direta, dois clientes, placar, inversão e saída ao lobby.")
	quit()
