extends SceneTree

func _initialize() -> void:
	call_deferred("check")

func check() -> void:
	var scene: PackedScene=load("res://main.tscn")
	var a: Node=scene.instantiate()
	root.add_child(a)
	a.host_field.text=OS.get_environment("ARQUIVO_NULO_SERVER")
	a.create_room()
	await a.network.request_completed
	await process_frame
	if a.room.length()!=7:
		printerr("Falha ao criar: ",a.last_error)
		quit(1)
		return
	var b: Node=scene.instantiate()
	root.add_child(b)
	b.host_field.text=a.host_field.text
	b.join_field.text=a.room
	b.join_room()
	await b.network.request_completed
	for i in range(24):
		if a.phase==1 and b.phase==1 and not a.busy: break
		await create_timer(.25).timeout
	if a.phase!=1 or b.phase!=1 or a.role!=0 or b.role!=1:
		printerr("Falha na entrada de B: ",a.last_error," | ",b.last_error)
		quit(2)
		return
	a.radio(0)
	var events: Array=[]
	for i in range(24):
		events=b.saved_status.get("log",[])
		if events.any(func(e):return e["type"]=="radio"): break
		await create_timer(.25).timeout
	if not events.any(func(e):return e["type"]=="radio"):
		printerr("Rádio não sincronizou")
		quit(3)
		return
	print("GODOT: clientes A/B criaram sala, entraram e sincronizaram rádio.")
	quit()
