extends Node3D

const CYAN := Color("#72ebe5")
const GOLD := Color("#ffbf72")
const INK := Color("#101b25")
const API_DEFAULT := "https://arquivo-nulo-aldemar.onrender.com"
const LEGACY_API_DEFAULT := "https://arquivo-nulo.workspace-230549.chatgpt.site"
var endpoint := API_DEFAULT
var network: HTTPRequest
var busy := false
var room := ""
var token := ""
var role := 0
var phase := -1
var local_mode := false
var started := false
var timer := 0.0
var position_local := Vector3(-5, 0, 5)
var camera: Camera3D
var avatar: MeshInstance3D
var partner_target := Vector3.ZERO
var doors: Array[MeshInstance3D] = []
var gate: MeshInstance3D
var yaw := 0.0
var pitch := 0.0
var aim := Vector2.ZERO
var move_touch := Vector2.ZERO
var move_id := -1
var look_id := -1
var origin_touch := Vector2.ZERO
var overlay: Control
var hud: Control
var header: Label
var objective: Label
var notice: Label
var radio_feed: Label
var action_hint: Label
var dialog: ConfirmationDialog
var response: LineEdit
var join_field: LineEdit
var host_field: LineEdit
var saved_status: Dictionary = {}
var last_error := ""
var shell: PanelContainer
var preview_clues := [[3, 6], [7, 4]]
var sound: AudioStreamPlayer

func _ready() -> void:
	var override := OS.get_environment("ARQUIVO_NULO_SERVER").strip_edges()
	var config := ConfigFile.new()
	if config.load("user://arquivo-nulo.cfg") == OK:
		var saved := str(config.get_value("network","server","")).strip_edges().trim_suffix("/")
		if saved != LEGACY_API_DEFAULT and (saved.begins_with("https://") or saved.begins_with("http://")):
			endpoint = saved
	if not override.is_empty():
		endpoint = override.trim_suffix("/")
	network = HTTPRequest.new()
	add_child(network)
	network.timeout = 8
	var proxy := OS.get_environment("ARQUIVO_NULO_HTTPS_PROXY").trim_prefix("http://").trim_suffix("/")
	if not proxy.is_empty() and proxy.contains(":"):
		network.set_https_proxy(proxy.get_slice(":",0),int(proxy.get_slice(":",1)))
	build_scene()
	build_ui()

func material(color: Color, emissive := 0.0) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = color
	m.roughness = 0.72
	if emissive > 0:
		m.emission_enabled = true
		m.emission = color
		m.emission_energy_multiplier = emissive
	return m

func box(p: Vector3, s: Vector3, color: Color, emissive := 0.0) -> MeshInstance3D:
	var node := MeshInstance3D.new()
	var mesh := BoxMesh.new()
	mesh.size = s
	node.mesh = mesh
	node.material_override = material(color, emissive)
	add_child(node)
	node.position = p
	return node

func sign3(text: String, p: Vector3, color: Color, size := 60) -> Label3D:
	var tag := Label3D.new()
	tag.text = text
	tag.font_size = size
	tag.pixel_size = 0.009
	tag.modulate = color
	tag.outline_size = 4
	tag.no_depth_test = false
	add_child(tag)
	tag.position = p
	return tag

func lum(p: Vector3, color: Color, reach: float, power: float) -> void:
	var l := OmniLight3D.new()
	l.light_color = color
	l.light_energy = power
	l.omni_range = reach
	add_child(l)
	l.position = p

func build_scene() -> void:
	var world := WorldEnvironment.new()
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color("#0a111a")
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color("#a0bdd0")
	env.ambient_light_energy = 0.68
	env.fog_enabled = true
	env.fog_light_color = Color("#172532")
	env.fog_density = 0.015
	world.environment = env
	add_child(world)
	box(Vector3(0,-0.16,-5.1),Vector3(20,0.3,24),Color("#253542"))
	box(Vector3(0,3.3,-5.1),Vector3(20,0.25,24),Color("#17222c"))
	for x in [-9.8,9.8]:
		box(Vector3(x,1.6,-5.1),Vector3(0.35,3.2,24),Color("#283a48"))
	for z in [7.1,-17.2]:
		box(Vector3(0,1.6,z),Vector3(20,3.2,0.35),Color("#263746"))
	box(Vector3(0,1.6,0),Vector3(0.45,3.2,14),Color("#282f3e"))
	for s in [-1,1]:
		var accent := CYAN if s<0 else GOLD
		box(Vector3(s*2.1,1.55,-6.8),Vector3(3.65,3.1,0.38),Color("#293842"))
		box(Vector3(s*7.85,1.55,-6.8),Vector3(3.9,3.1,0.38),Color("#293842"))
		box(Vector3(s*4.9,2.85,-6.8),Vector3(2.25,0.55,0.42),INK)
		box(Vector3(s*4.9,2.70,-6.57),Vector3(1.75,0.05,0.035),accent,0.75)
		doors.push_back(box(Vector3(s*4.9,1.35,-6.8),Vector3(2.25,2.7,0.28),Color("#536978")))
		lum(Vector3(s*5,2.8,2),accent,10,0.98)
		lum(Vector3(s*4.8,2.9,-5),accent,8,0.82)
		for z in [-4.7,-1.4,2.2,5.6]:
			box(Vector3(s*5,3.06,z),Vector3(3,0.07,0.11),accent,0.65)
		for z in [-2.3,0.3,2.9]:
			box(Vector3(s*8.86,1.15,z),Vector3(0.7,2.3,1.70),Color("#465662"))
			for n in range(5):
				box(Vector3(s*8.49,0.30+0.39*n,z),Vector3(.045,.22,1.43),Color("#24353e"))
				box(Vector3(s*8.44,0.31+0.39*n,z),Vector3(.04,.035,.30),accent,0.15)
		for j in range(4):
			box(Vector3(s*(1.0+j*.38),0.005,4.5),Vector3(.10,.012,2.1),accent,0.18)
		box(Vector3(s*8.6,0.55,-5.25),Vector3(1.35,1.1,.92),INK)
		box(Vector3(s*8.6,1.42,-5.52),Vector3(1.28,.71,.15),Color("#253843"))
		box(Vector3(s*8.6,1.48,-5.431),Vector3(1.05,.49,.025),accent,.24)
		sign3("TERMINAL "+("A" if s<0 else "B"),Vector3(s*8.6,1.48,-5.40),INK,24)
		sign3("SETOR "+("A / ESCUTA" if s<0 else "B / ARQUIVO"),Vector3(s*4.9,2.31,-6.55),accent,37)
		box(Vector3(s*4,.55,-11.2),Vector3(.65,1.1,.56),Color("#304653"))
		box(Vector3(s*4,1.09,-11.13),Vector3(.18,.28,.15),accent,.65)
		sign3("RELÉ "+("A" if s<0 else "B"),Vector3(s*4,1.62,-11.2),accent,32)
		for z in range(-15,7):
			box(Vector3(s*9.1,.009,z),Vector3(.045,.015,.34),accent,.13)
	for z in [-8.4,-12.0,-15.3]:
		box(Vector3(0,3.05,z),Vector3(5.5,.06,.16),CYAN,.72)
		lum(Vector3(0,2.9,z),CYAN,7,.75)
	for s in [-1,1]:
		box(Vector3(s*6.23,1.55,-15.4),Vector3(7.1,3.1,.4),INK)
		for j in range(8):
			box(Vector3(s*(2.9+j*.82),.24,-15.16),Vector3(.4,.15,.06),GOLD,.14)
	gate=box(Vector3(0,1.55,-15.4),Vector3(5.2,3.1,.35),Color("#577784"))
	sign3("ELEVADOR  //  03",Vector3(0,2.8,-15.12),CYAN,36)
	avatar=box(Vector3(0,1,0),Vector3(.45,1.25,.38),Color("#71ffe2"),.32)
	avatar.visible=false
	camera=Camera3D.new()
	camera.fov=81
	camera.current=true
	add_child(camera)

func label(text: String, size: int, color := Color.WHITE) -> Label:
	var node := Label.new()
	node.text=text
	node.add_theme_font_size_override("font_size",size)
	node.add_theme_color_override("font_color",color)
	return node

func button(text: String, callback: Callable) -> Button:
	var b := Button.new()
	b.text=text
	b.custom_minimum_size=Vector2(0,42)
	b.pressed.connect(callback)
	return b

func panel_style(bg: Color, border: Color) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color=bg
	s.border_color=border
	s.set_border_width_all(1)
	s.set_corner_radius_all(12)
	s.content_margin_left=22
	s.content_margin_right=22
	s.content_margin_top=18
	s.content_margin_bottom=18
	return s

func build_ui() -> void:
	var layer := CanvasLayer.new()
	add_child(layer)
	overlay=Control.new()
	layer.add_child(overlay)
	overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	overlay.mouse_filter=Control.MOUSE_FILTER_IGNORE
	var bg:=ColorRect.new()
	bg.color=Color(0.025,0.043,0.064,.73)
	overlay.add_child(bg)
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	bg.mouse_filter=Control.MOUSE_FILTER_IGNORE
	shell=PanelContainer.new()
	shell.add_theme_stylebox_override("panel",panel_style(Color("#0b1823"),Color("#365461")))
	overlay.add_child(shell)
	shell.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	shell.offset_left=-264
	shell.offset_top=-234
	shell.offset_right=264
	shell.offset_bottom=234
	var stack:=VBoxContainer.new()
	shell.add_child(stack)
	stack.add_theme_constant_override("separation",8)
	stack.add_child(label("ALDEMAR STUDIOS    /    JOGO COOPERATIVO",14,CYAN))
	stack.add_child(label("ARQUIVO NULO",47))
	stack.add_child(label("01   •   O SINAL INTERROMPIDO",17,GOLD))
	var story:=label("Dois agentes. Duas salas. Um arquivo que só abre se vocês conversarem.",16,Color("#b2c5d1"))
	story.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	stack.add_child(story)
	stack.add_child(button("CRIAR SALA ONLINE",create_room))
	var joinrow:=HBoxContainer.new()
	stack.add_child(joinrow)
	join_field=LineEdit.new()
	join_field.placeholder_text="Código de 7 caracteres"
	join_field.max_length=7
	join_field.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	joinrow.add_child(join_field)
	joinrow.add_child(button("  ENTRAR  ",join_room))
	stack.add_child(button("MIRA FANTASMA • DUELO ONLINE", func(): get_tree().change_scene_to_file("res://duel.tscn")))
	stack.add_child(button("EXPLORAR CENÁRIO • TREINO OFFLINE",training))
	host_field=LineEdit.new()
	host_field.placeholder_text="Endereço do servidor"
	host_field.text=endpoint
	stack.add_child(host_field)
	notice=label("Use a mesma sala no Windows e no Android.",15,Color("#b2c5d1"))
	notice.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	stack.add_child(notice)
	hud=Control.new()
	layer.add_child(hud)
	hud.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	hud.mouse_filter=Control.MOUSE_FILTER_IGNORE
	hud.hide()
	var hud_p:=PanelContainer.new()
	hud_p.add_theme_stylebox_override("panel",panel_style(Color(0.03,.08,.12,.92),Color("#415e68")))
	hud_p.position=Vector2(18,17)
	hud.add_child(hud_p)
	var v:=VBoxContainer.new()
	hud_p.add_child(v)
	header=label("ARQUIVO NULO",16,CYAN)
	v.add_child(header)
	objective=label("",19)
	v.add_child(objective)
	var ret:=label("+",24,CYAN)
	hud.add_child(ret)
	ret.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	ret.position-=Vector2(6,13)
	ret.mouse_filter=Control.MOUSE_FILTER_IGNORE
	action_hint=label("",17,GOLD)
	hud.add_child(action_hint)
	action_hint.position=Vector2(25,111)
	radio_feed=label("",16,Color("#bcede9"))
	hud.add_child(radio_feed)
	radio_feed.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_LEFT)
	radio_feed.position+=Vector2(20,-196)
	var controls:=HBoxContainer.new()
	hud.add_child(controls)
	controls.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_RIGHT)
	controls.position+=Vector2(-650,-60)
	controls.add_child(button("  USAR  ",use_near))
	controls.add_child(button("  ENVIAR PISTA  ",func(): radio(0)))
	controls.add_child(button("  SINCRONIZAR  ",func(): radio(2)))
	controls.add_child(button("  COPIAR CÓDIGO  ",copy_code))
	controls.add_child(button("  MENU  ",menu_or_mouse))
	var guide:=label("PC: WASD • mouse • E para usar • R para enviar pista   |   Toque: arraste à esquerda para andar e à direita para olhar",13,Color("#c4d7da"))
	hud.add_child(guide)
	guide.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_LEFT)
	guide.position+=Vector2(20,-27)
	dialog=ConfirmationDialog.new()
	dialog.title="Terminal de acesso"
	dialog.ok_button_text="Testar código"
	dialog.cancel_button_text="Voltar"
	layer.add_child(dialog)
	var body:=VBoxContainer.new()
	dialog.add_child(body)
	body.add_child(label("Seu 1º dígito, o 1º do parceiro, seu 2º, o 2º do parceiro.",17))
	response=LineEdit.new()
	response.placeholder_text="Quatro dígitos"
	response.max_length=4
	body.add_child(response)
	dialog.confirmed.connect(func(): submit("terminal",response.text))
	dialog.visibility_changed.connect(_dialog_visibility)

func _dialog_visibility() -> void:
	if dialog.visible: Input.mouse_mode=Input.MOUSE_MODE_VISIBLE
	elif started and not OS.has_feature("mobile"): Input.mouse_mode=Input.MOUSE_MODE_CAPTURED

func create_room() -> void:
	if not set_endpoint(): return
	call_api("create",{})

func join_room() -> void:
	if not set_endpoint(): return
	var code:=join_field.text.strip_edges().to_upper()
	if code.length()!=7:
		notice.text="Digite os 7 caracteres do código da sala."
		return
	call_api("join",{"room":code})

func set_endpoint() -> bool:
	var url:=host_field.text.strip_edges().trim_suffix("/")
	if not (url.begins_with("https://") or url.begins_with("http://")):
		notice.text="Informe um endereço começando por https:// ou http://."
		return false
	endpoint=url
	var c:=ConfigFile.new()
	c.set_value("network","server",endpoint)
	c.save("user://arquivo-nulo.cfg")
	return true

func training() -> void:
	local_mode=true
	room="TREINO"
	role=0
	begin(1)
	saved_status={"clues":preview_clues[0],"peer":false,"ready":[false,false],"lever":[0,0],"escaped":[false,false],"log":[]}
	last_error="Treino: envie a pista pelo rádio para receber a resposta simulada."

func copy_code() -> void:
	if room.length()==7:
		DisplayServer.clipboard_set(room)
		last_error="Código copiado: "+room

func menu_or_mouse() -> void:
	if not OS.has_feature("mobile") and Input.mouse_mode==Input.MOUSE_MODE_CAPTURED and phase<4:
		Input.mouse_mode=Input.MOUSE_MODE_VISIBLE
		last_error="Mouse livre. Clique no mapa para voltar a olhar."
		return
	Input.mouse_mode=Input.MOUSE_MODE_VISIBLE
	started=false
	local_mode=false
	token=""
	room=""
	phase=-1
	hud.hide()
	overlay.show()
	avatar.hide()
	notice.text="Crie ou entre em uma sala para começar."

func begin(stage: int) -> void:
	position_local=Vector3(-5 if role==0 else 5,0,5)
	yaw=0
	pitch=0
	phase=stage
	started=true
	overlay.hide()
	hud.show()
	if stage>0 and not OS.has_feature("mobile"):
		Input.mouse_mode=Input.MOUSE_MODE_CAPTURED

func call_api(action: String, data: Dictionary) -> void:
	if busy: return
	busy=true
	if not token.is_empty():
		data["room"]=room
		data["token"]=token
	var err:=network.request(endpoint+"/v1/"+action,["Content-Type: application/json"],HTTPClient.METHOD_POST,JSON.stringify(data))
	if err!=OK:
		busy=false
		last_error="Não consegui acessar o servidor."
		notice.text=last_error
		return
	network.request_completed.connect(_received.bind(action),CONNECT_ONE_SHOT)

func _received(result: int, code: int, _h: PackedStringArray, bytes: PackedByteArray, action: String) -> void:
	busy=false
	var answer: Variant=null
	if result==HTTPRequest.RESULT_SUCCESS and not bytes.is_empty():
		var decoded:=JSON.new()
		if decoded.parse(bytes.get_string_from_utf8())==OK: answer=decoded.data
	if result!=HTTPRequest.RESULT_SUCCESS or not answer is Dictionary or code!=200:
		last_error=str(answer.get("message","Servidor indisponível.")) if answer is Dictionary else "Não consegui acessar o servidor."
		notice.text=last_error
		return
	if answer.has("token"):
		local_mode=false
		token=str(answer["token"])
	var state: Dictionary=answer["state"]
	if not started:
		if not answer.has("token"): return
		room=str(state["room"])
		role=int(state["role"])
		begin(int(state["phase"]))
	elif phase==0 and int(state["phase"])==1 and not OS.has_feature("mobile"):
		Input.mouse_mode=Input.MOUSE_MODE_CAPTURED
	if action!="tick" or last_error=="Não consegui acessar o servidor.": last_error=""
	saved_status=state
	phase=int(state["phase"])
	if action!="tick" and state.get("pos") is Array:
		position_local=Vector3(float(state["pos"][0]),0,float(state["pos"][1]))
	avatar.visible=state.get("peer",false) and state.get("peerPos") is Array and phase>=2
	if avatar.visible:
		partner_target=Vector3(float(state["peerPos"][0]),.68,float(state["peerPos"][1]))
	if phase==4:
		Input.mouse_mode=Input.MOUSE_MODE_VISIBLE

func radio(entry: int) -> void:
	if not started or phase<1 or phase>=4: return
	if local_mode:
		last_error="Resposta de B: 7 e 4." if entry==0 else "O parceiro de treino está pronto."
		return
	if not busy: call_api("radio",{"entry":entry})

func allowed(p: Vector3) -> bool:
	var s:= -1 if role==0 else 1
	if p.z>-6.55 and p.z<6.85 and p.x*s>.53 and absf(p.x)<9.46: return true
	if phase<2: return false
	if p.z>-7.12 and p.z<=-6.55: return absf(p.x-4.9*s)<.89 or (absf(p.x+4.9*s)<.89)
	if p.z>-15.15 and p.z<=-7.12 and absf(p.x)<9.46: return true
	return phase>=3 and absf(p.x)<2.42 and p.z>-16.92 and p.z<=-15.15

func nearby() -> String:
	var s:= -1 if role==0 else 1
	if phase==1 and position_local.distance_to(Vector3(s*8.6,0,-4.6))<1.9: return "terminal"
	if phase==2 and position_local.distance_to(Vector3(s*4,0,-11))<1.9: return "lever"
	if phase==3 and position_local.distance_to(Vector3(s*1.2,0,-16.1))<2.05: return "escape"
	return ""

func use_near() -> void:
	if not started or phase<=0 or phase>=4: return
	var target:=nearby()
	if target=="terminal":
		response.clear()
		dialog.popup_centered(Vector2i(550,190))
		response.grab_focus()
	elif not target.is_empty(): submit(target,"")
	else: last_error="Aproxime-se do mecanismo indicado."

func submit(target: String, code: String) -> void:
	if local_mode:
		if target=="terminal" and code!="3764":
			last_error="Código incorreto. Alterne os dígitos A, B, A, B."
			return
		phase+=1
		last_error=""
		if phase==4: Input.mouse_mode=Input.MOUSE_MODE_VISIBLE
		return
	if busy: return
	var pos:=position_local
	call_api("tick",{"pos":[pos.x,pos.z]})
	await network.request_completed
	if started and not busy: call_api("use",{"target":target,"answer":code})

func _input(event: InputEvent) -> void:
	if not started or phase<=0 or phase>=4 or dialog.visible: return
	if event is InputEventMouseMotion and Input.mouse_mode==Input.MOUSE_MODE_CAPTURED:
		yaw-=event.relative.x*.0028
		pitch=clampf(pitch-event.relative.y*.0028,-1.12,1.15)
	if event is InputEventMouseButton and event.pressed and event.button_index==MOUSE_BUTTON_LEFT and not OS.has_feature("mobile") and event.position.y<get_viewport().get_visible_rect().size.y-100:
		Input.mouse_mode=Input.MOUSE_MODE_CAPTURED
	if event is InputEventKey and event.pressed and not event.echo:
		if event.physical_keycode==KEY_E: use_near()
		if event.physical_keycode==KEY_R: radio(0)
		if event.physical_keycode==KEY_ESCAPE: menu_or_mouse()

func _unhandled_input(event: InputEvent) -> void:
	if not started or phase<=0 or phase>=4 or dialog.visible: return
	if event is InputEventScreenTouch:
		if event.pressed:
			if move_id==-1 and event.position.x<get_viewport().get_visible_rect().size.x*.46:
				move_id=event.index
				origin_touch=event.position
			elif look_id==-1:
				look_id=event.index
		else:
			if event.index==move_id:
				move_id=-1
				move_touch=Vector2.ZERO
			if event.index==look_id: look_id=-1
	elif event is InputEventScreenDrag:
		if event.index==move_id: move_touch=((event.position-origin_touch)/60.0).limit_length()
		if event.index==look_id:
			yaw-=event.relative.x*.006
			pitch=clampf(pitch-event.relative.y*.006,-1.12,1.15)

func _process(delta: float) -> void:
	if not started:
		camera.position=Vector3(-4.3,2.05,5.1)
		camera.rotation=Vector3(-.06,sin(Time.get_ticks_msec()*.00023)*.26,0)
		return
	timer-=delta
	if not local_mode and not busy and timer<=0 and phase<4:
		timer=.30
		call_api("tick",{"pos":[position_local.x,position_local.z]})
	var motion:=move_touch
	if phase>0 and phase<4 and not dialog.visible:
		motion+=Vector2(float(Input.is_physical_key_pressed(KEY_D))-float(Input.is_physical_key_pressed(KEY_A)),float(Input.is_physical_key_pressed(KEY_S))-float(Input.is_physical_key_pressed(KEY_W)))
		var t:=Vector3(motion.x,0,motion.y).limit_length().rotated(Vector3.UP,yaw)*minf(delta,.05)*3.7
		var tx:=position_local+Vector3(t.x,0,0)
		if allowed(tx): position_local=tx
		var tz:=position_local+Vector3(0,0,t.z)
		if allowed(tz): position_local=tz
	camera.position=position_local+Vector3(0,1.61,0)
	camera.rotation=Vector3(pitch,yaw,0)
	for d in doors: d.position.y=lerpf(d.position.y,4.3 if phase>=2 else 1.35,minf(delta*5,1))
	gate.position.y=lerpf(gate.position.y,4.4 if phase>=3 else 1.55,minf(delta*5,1))
	if avatar.visible: avatar.position=avatar.position.lerp(partner_target,minf(delta*10,1))
	var c: Variant=saved_status.get("clues")
	header.text="ARQUIVO NULO   /   "+room+"   /   AGENTE "+("A" if role==0 else "B")+(("   •   PAR CONECTADO") if saved_status.get("peer",false) else "")
	var stage:=["À espera do segundo agente. Compartilhe o código.","Troquem as pistas pelo rádio e ativem os terminais.","Cada agente aciona seu relé num intervalo de 5,5 s.","Encontrem-se no elevador e embarquem.","MISSÃO CONCLUÍDA  /  NENHUM AGENTE FICOU PARA TRÁS."]
	objective.text=stage[clampi(phase,0,4)]
	var n:=nearby()
	var near_text:= "   ·   USE: "+n.to_upper() if not n.is_empty() else ""
	var clue: String="Sua pista: "+str(c[0])+"  •  "+str(c[1]) if c is Array else ""
	action_hint.text=last_error if not last_error.is_empty() else clue+near_text
	var events: Array=saved_status.get("log",[])
	var lines:=PackedStringArray()
	for i in range(maxi(0,events.size()-3),events.size()):
		var e: Dictionary=events[i]
		lines.append(("RÁDIO "+("A" if int(e["i"])==0 else "B")+"  |  " if e["type"]=="radio" else "BASE  |  ")+str(e["text"]))
	radio_feed.text="\n".join(lines)
