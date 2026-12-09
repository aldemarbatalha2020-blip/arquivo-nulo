extends Node3D

const Yard = preload("res://drydock.gd")
const ArenaOverlay = preload("res://arena_overlay.gd")
const API := "https://arquivo-nulo-aldemar.onrender.com"
const SEA := Color("#8cefe7")
const SAND := Color("#f0c082")
var world: Node3D
var actor: Node3D
var rival: Node3D
var cam: Camera3D
var p := Vector2(-1,19)
var q := Vector2(1,-19)
var target := Vector2(1,-19)
var vel := Vector2.ZERO
var yaw := 0.0
var pitch := -.11
var rival_yaw := PI
var leap := 0.0
var jump_v := 0.0
var elapsed := 0.0
var fire_time := 0.0
var clock := 0.0
var bot_wait := 0.0
var bot_target := Vector2.ZERO
var charges := 7
var stage := "menu"
var round_idx := 0
var you := 0
var scores := [0,0]
var verdict := ""
var offline := false
var zoom := false
var token := ""
var code := ""
var endpoint := API
var network: HTTPRequest
var busy := false
var op := ""
var poll := 0.0
var pending := false
var aim_packet := Vector2.ZERO
var aim_round := -1
var rival_known := false
var menu: Control
var hud: Control
var status: Label
var points: Label
var info: Label
var overlays: Control
var target_speed := 0.0
var title_label: Label
var join_field: LineEdit
var notice: Label
var fire_button: Button
var zoom_button: Button
var copy_button: Button
var right_id := -1
var left_id := -1
var touch_center := Vector2.ZERO
var analog := Vector2.ZERO
var buzz: AudioStreamPlayer
var beam: MeshInstance3D
var will_capture := false

func _ready() -> void:
	var ep := OS.get_environment("ARQUIVO_NULO_API").strip_edges().trim_suffix("/")
	if ep.begins_with("http://") or ep.begins_with("https://"):
		endpoint = ep
	world = Yard.new()
	add_child(world)
	actor = world.agent(true)
	rival = world.agent(false)
	actor.hide()
	rival.hide()
	place_menu_actor()
	cam = Camera3D.new()
	cam.near = .09
	cam.current = true
	add_child(cam)
	network = HTTPRequest.new()
	network.timeout = 55
	add_child(network)
	network.request_completed.connect(received)
	buzz = AudioStreamPlayer.new()
	add_child(buzz)
	build_ui()

func panel(bg: Color, border: Color) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = bg
	s.border_color = border
	s.set_border_width_all(1)
	s.set_corner_radius_all(12)
	s.content_margin_left = 14
	s.content_margin_right = 14
	s.content_margin_top = 7
	s.content_margin_bottom = 7
	return s

func label(parent: Control, text: String, size_: int, col := Color.WHITE) -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_font_size_override("font_size",size_)
	l.add_theme_color_override("font_color",col)
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(l)
	return l

func button(parent: Control,text: String, cb: Callable) -> Button:
	var b := Button.new()
	b.text = text
	b.custom_minimum_size.y = 46
	b.add_theme_font_size_override("font_size",16)
	b.add_theme_stylebox_override("normal",panel(Color("#142936"),Color("#3a6471")))
	b.add_theme_stylebox_override("hover",panel(Color("#24515b"),SEA))
	b.add_theme_stylebox_override("pressed",panel(Color("#376972"),SEA))
	b.add_theme_stylebox_override("disabled",panel(Color("#1d2831"),Color("#3a4852")))
	b.pressed.connect(cb)
	parent.add_child(b)
	return b

func build_ui() -> void:
	var layer := CanvasLayer.new()
	add_child(layer)
	menu = Control.new()
	layer.add_child(menu)
	menu.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	menu.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var frame := PanelContainer.new()
	menu.add_child(frame)
	frame.set_anchors_and_offsets_preset(Control.PRESET_CENTER_LEFT)
	frame.offset_left = 26
	frame.offset_right = 484
	frame.offset_top = -224
	frame.offset_bottom = 222
	frame.add_theme_stylebox_override("panel",panel(Color(0.036,.073,.107,.95),Color("#42646b")))
	var stack := VBoxContainer.new()
	frame.add_child(stack)
	stack.add_theme_constant_override("separation",10)
	label(stack,"ALDEMAR STUDIOS    /    PROTOCOLO DE ARENA",14,SEA)
	label(stack,"MIRA FANTASMA",41)
	label(stack,"TERMINAL 07    /    OPERADOR 09",20,SAND)
	var subtitle := label(stack,"Duelo 3D em terceira pessoa. Alterne entre evadir e marcar o rival com pulsos de luz.",16,Color("#d1e1e4"))
	subtitle.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	button(stack,"TREINAR COM BOT",practice)
	button(stack,"CRIAR SALA 3D ONLINE",func(): send("create"))
	var row := HBoxContainer.new()
	stack.add_child(row)
	join_field = LineEdit.new()
	join_field.placeholder_text = "Código da sala (7 caracteres)"
	join_field.max_length = 7
	join_field.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(join_field)
	button(row,"ENTRAR",join_room)
	join_field.text_submitted.connect(func(_s):join_room())
	notice = label(stack,"Controle no Android: movimento à esquerda, câmera à direita.",15,SEA)
	notice.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	hud = Control.new()
	layer.add_child(hud)
	hud.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	hud.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hud.hide()
	var top := PanelContainer.new()
	hud.add_child(top)
	top.position = Vector2(14,14)
	top.add_theme_stylebox_override("panel",panel(Color(0.025,.052,.074,.87),Color("#42646b")))
	var info_stack := VBoxContainer.new()
	top.add_child(info_stack)
	title_label = label(info_stack,"TERMINAL 07",14,SEA)
	status = label(info_stack,"",21)
	points = label(info_stack,"",16,SAND)
	info = label(info_stack,"",15,Color("#d2e2e7"))
	copy_button = button(info_stack,"COPIAR CÓDIGO",func():DisplayServer.clipboard_set(code))
	overlays = ArenaOverlay.new()
	hud.add_child(overlays)
	overlays.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var exit_btn := button(hud,"SAIR",leave)
	exit_btn.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
	exit_btn.offset_left = -90
	exit_btn.offset_right = -14
	exit_btn.offset_top = 14
	exit_btn.offset_bottom = 60
	var touch := HBoxContainer.new()
	hud.add_child(touch)
	touch.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_RIGHT)
	touch.offset_top = -78
	touch.offset_bottom = -16
	touch.offset_left = -373
	touch.offset_right = -15
	touch.add_theme_constant_override("separation",8)
	zoom_button = button(touch,"VISOR",func(): zoom = not zoom)
	button(touch,"PULAR",jump)
	fire_button = button(touch,"PULSO",fire)
	var guide := label(hud,"WASD • MOUSE • ESPAÇO • Q: VISOR\nTOQUE: ARRASTE À ESQUERDA E À DIREITA",14,Color("#c0d1d8"))
	guide.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_LEFT)
	guide.offset_left = 18
	guide.offset_top = -70

func practice() -> void:
	if busy:
		return
	offline = true
	you = 0
	scores = [0,0]
	round_idx = 0
	enter()
	training_round()

func enter() -> void:
	menu.hide()
	hud.show()
	actor.show()
	actor.scale = Vector3.ONE
	actor.rotation.y = yaw
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	will_capture = false

func leave() -> void:
	network.cancel_request()
	busy = false
	offline = false
	token = ""
	code = ""
	stage = "menu"
	pending = false
	rival_known = false
	will_capture = false
	zoom = false
	analog = Vector2.ZERO
	right_id = -1
	left_id = -1
	hud.hide()
	actor.hide()
	rival.hide()
	menu.show()
	place_menu_actor()
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE

func place_menu_actor() -> void:
	actor.position = Vector3(2.4,0,20.0)
	actor.rotation.y = -2.94
	actor.show()
	actor.motion(0.0,1.0)

func spawn() -> void:
	p = Vector2(1,-19) if you==1 else Vector2(-1,19)
	q = Vector2(-1,19) if you==1 else Vector2(1,-19)
	target = q
	target_speed = 0.0
	yaw = PI if you==1 else 0.0
	pitch = -.105
	leap = 0
	jump_v = 0
	fire_time = 0
	zoom = false
	vel = Vector2.ZERO
	rival_known = false

func training_round() -> void:
	spawn()
	stage = "hide"
	clock = 6.5
	charges = 7
	bot_target = q
	bot_wait = 0
	verdict = ""

func is_tracker() -> bool:
	return you == round_idx%2

func can_move() -> bool:
	return stage == "hunt" or (stage == "hide" and not is_tracker())

func walk(a: Vector2,padding := .4) -> bool:
	if absf(a.x)>=23.8 or absf(a.y)>=23.8:
		return false
	for item in world.sections:
		if absf(a.x-float(item[0]))<float(item[2])*.5+padding and absf(a.y-float(item[1]))<float(item[3])*.5+padding:
			return false
	return true

func slide(a: Vector2,d: Vector2) -> Vector2:
	if walk(a+Vector2(d.x,0)):
		a.x += d.x
	if walk(a+Vector2(0,d.y)):
		a.y += d.y
	return a

func clear_path(a: Vector2,b: Vector2) -> bool:
	var steps := ceili(a.distance_to(b)/.2)
	for k in range(1,steps):
		if not walk(a.lerp(b,float(k)/steps),.08):
			return false
	return true

func bot(dt: float) -> void:
	if stage == "hunt" or (stage=="hide" and is_tracker()):
		bot_wait -= dt
		var pursuit := not is_tracker()
		if pursuit and clear_path(q,p):
			bot_target = p
		elif bot_wait <= 0 or q.distance_to(bot_target)<.5:
			bot_wait = randf_range(.9,2.8)
			for i in range(16):
				var candidate := q+Vector2(randf_range(-11,11),randf_range(-11,11))
				if walk(candidate) and clear_path(q,candidate):
					bot_target = candidate
					break
		var d := (bot_target-q).limit_length(dt*(5.0 if pursuit else 6.6))
		q = slide(q,d)
		if d.length()>0.01:
			rival_yaw = atan2(-d.x,-d.y)
		if pursuit and q.distance_to(p)<4.2 and clear_path(q,p) and stage=="hunt" and clock < 30:
			end_round(true)
	target = q
	rival_known = true

func end_round(found: bool) -> void:
	var scorer := (round_idx%2) if found else 1-round_idx%2
	scores[scorer] += 80+mini(20,ceili(clock/2.0)) if found else 60
	verdict = "ALVO MARCADO" if found else "O AGENTE ESCAPOU"
	stage = "pause"
	clock = 3.6
	zoom = false

func forward() -> Vector2:
	return Vector2(-sin(yaw),-cos(yaw))

func jump() -> void:
	if can_move() and leap <= .02:
		jump_v = 5.0

func beep() -> void:
	var audio := AudioStreamWAV.new()
	audio.format = AudioStreamWAV.FORMAT_16_BITS
	audio.mix_rate = 22050
	var data := PackedByteArray()
	data.resize(3700)
	for i in range(1850):
		var t := i/22050.0
		var y := sin(TAU*(620.0*t-2300.0*t*t))*pow(1.0-i/1850.0,2.0)
		data.encode_s16(i*2,int(y*8700))
	audio.data = data
	buzz.stream = audio
	buzz.play()

func fire() -> void:
	if stage!="hunt" or not is_tracker() or charges<=0 or fire_time>0:
		return
	fire_time = .48
	var from := actor.position+Vector3(0,1.31,0)
	var dir := Vector3(forward().x,0,forward().y)
	var end := from+dir*19.0
	var result := get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(from,end))
	if result.has("position"):
		end = result["position"]
	var d := end-from
	if beam!=null and is_instance_valid(beam):
		beam.queue_free()
	beam = world.box(world,from+d*.5,Vector3(.034,.034,maxf(d.length(),.05)),"#73f6ed",false,1.2)
	beam.look_at(end,Vector3.UP)
	beep()
	if offline:
		charges -= 1
		var dist := p.distance_to(q)
		if dist<38 and (dist<1.1 or p.direction_to(q).dot(forward())>1.0-minf(.13,.0007+1.1/(dist*dist))) and clear_path(p,q):
			end_round(true)
		elif charges==0:
			end_round(false)
	else:
		pending = true
		aim_packet = forward()
		aim_round = round_idx

func join_room() -> void:
	var c := join_field.text.strip_edges().to_upper()
	if c.length()!=7:
		notice.text = "Digite os 7 caracteres da sala."
		return
	join_field.release_focus()
	send("join",{"id":c})

func send(action: String,data: Dictionary = {}) -> void:
	if busy:
		return
	busy = true
	op = action
	if action != "tick":
		notice.text = "Conectando. Se o servidor estiver dormindo, aguarde."
	var err := network.request(endpoint+"/arena3d/"+action,["Content-Type: application/json"],HTTPClient.METHOD_POST,JSON.stringify(data))
	if err != OK:
		busy = false
		notice.text = "Não consegui conectar ao servidor."

func received(result: int, response: int, _head: PackedStringArray, bytes: PackedByteArray) -> void:
	busy = false
	poll = .24
	var parser := JSON.new()
	var ans: Variant = null
	if result==HTTPRequest.RESULT_SUCCESS and not bytes.is_empty() and parser.parse(bytes.get_string_from_utf8())==OK:
		ans = parser.data
	if response!=200 or not ans is Dictionary:
		var msg := str(ans.get("message","Sem resposta da arena.")) if ans is Dictionary else "Sem resposta da arena."
		if op=="tick":
			verdict = msg
			if response in [403,404]:
				leave()
		notice.text = msg
		return
	var s: Dictionary = ans["state"]
	var init: bool = ans.has("token")
	if init:
		token = str(ans["token"])
		code = str(s["id"])
		you = int(s["i"])
		scores = [0,0]
		enter()
	var next_stage := str(s["stage"])
	var n := int(s["n"])
	if init or n!=round_idx or (next_stage=="hide" and stage!="hide"):
		round_idx = n
		spawn()
	stage = next_stage
	var official := Vector2(float(s["p"][0]),float(s["p"][1]))
	if init or not can_move() or official.distance_to(p)>2.15:
		p = official
	clock = float(s["ms"])/1000
	charges = int(s["charges"])
	scores = s["scores"]
	verdict = str(s["note"])
	rival_known = s["other"]!=null and stage in ["hide","hunt","pause"]
	if rival_known:
		target = Vector2(float(s["other"][0]),float(s["other"][1]))
		rival_yaw = float(s["other"][2])
		if not rival.visible:
			q = target

func _unhandled_input(event: InputEvent) -> void:
	if stage=="menu":
		return
	if event is InputEventKey and event.pressed and not event.echo:
		match event.physical_keycode:
			KEY_ESCAPE:
				if Input.mouse_mode==Input.MOUSE_MODE_CAPTURED:
					Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
					will_capture = false
				else:
					leave()
			KEY_Q: zoom = not zoom
			KEY_SPACE: jump()
			KEY_F: fire()
			KEY_C:
				if not code.is_empty():
					DisplayServer.clipboard_set(code)
	if event is InputEventMouseButton and event.pressed and not OS.has_feature("mobile"):
		if event.button_index==MOUSE_BUTTON_LEFT:
			if not will_capture:
				will_capture = true
				Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
			else:
				fire()
		if event.button_index==MOUSE_BUTTON_RIGHT:
			zoom = not zoom
	if event is InputEventMouseMotion and will_capture:
		look(event.relative,.003)
	if event is InputEventScreenTouch:
		if not event.pressed:
			if event.index==left_id:
				left_id = -1
				analog = Vector2.ZERO
			if event.index==right_id:
				right_id = -1
		elif event.position.x < get_viewport().get_visible_rect().size.x*.52 and left_id==-1:
			left_id = event.index
			touch_center = event.position
		elif right_id==-1:
			right_id = event.index
	if event is InputEventScreenDrag:
		if event.index==left_id:
			analog = ((event.position-touch_center)/70.0).limit_length()
		if event.index==right_id:
			look(event.relative,.006)

func look(delta: Vector2, sensitivity: float) -> void:
	var v := sensitivity*(.6 if zoom else 1.0)
	yaw = wrapf(yaw-delta.x*v,-PI,PI)
	pitch = clampf(pitch-delta.y*v,-.53,.36)

func _physics_process(dt: float) -> void:
	elapsed += dt
	if stage=="menu":
		cam.position = Vector3(.0+sin(elapsed*.22)*.47,1.73,24.05)
		cam.look_at(Vector3(.04,1.0,19.55),Vector3.UP)
		cam.fov = 62.0
		return
	clock = maxf(0,clock-dt)
	fire_time = maxf(0,fire_time-dt)
	if beam!=null and is_instance_valid(beam) and fire_time<.37:
		beam.queue_free()
		beam = null
	if offline:
		if clock<=0:
			match stage:
				"hide":
					stage = "hunt"
					clock = 35.0
				"hunt": end_round(false)
				"pause":
					if round_idx==3: stage = "done"
					else:
						round_idx += 1
						training_round()
		bot(dt)
	else:
		poll -= dt
		if not busy and poll<=0 and not token.is_empty():
			send("tick",{"id":code,"token":token,"n":round_idx,"p":[p.x,p.y],"yaw":yaw,"fire":pending and aim_round==round_idx,"aim":[aim_packet.x,aim_packet.y]})
			pending = false
	var old_p := p
	if can_move():
		var stick := analog+Vector2(float(Input.is_physical_key_pressed(KEY_D))-float(Input.is_physical_key_pressed(KEY_A)),float(Input.is_physical_key_pressed(KEY_S))-float(Input.is_physical_key_pressed(KEY_W)))
		stick = stick.limit_length()
		var step := Vector2(stick.x,stick.y).rotated(-yaw)
		var speed := 8.9 if Input.is_physical_key_pressed(KEY_SHIFT) else (4.2 if zoom else 7.0)
		vel = vel.lerp(step*speed,minf(1.0,dt*13))
		p = slide(p,vel*dt)
		jump_v -= dt*15.0
		leap = maxf(0,leap+jump_v*dt)
	else:
		vel = Vector2.ZERO
	var prior := q
	q = q.lerp(target,minf(1.0,dt*10.0))
	actor.position = Vector3(p.x,leap,p.y)
	var movement := (p-old_p)/maxf(.001,dt)
	var orient := yaw
	if not zoom and movement.length()>.45:
		orient = atan2(-movement.x,-movement.y)
	actor.rotation.y = lerp_angle(actor.rotation.y,orient,minf(1.0,dt*15.0))
	world.animate_agent(actor,dt,movement.length(),leap>.08)
	rival.position = Vector3(q.x,0,q.y)
	rival.rotation.y = lerp_angle(rival.rotation.y,rival_yaw,minf(1.0,dt*12))
	rival.visible = rival_known and stage in ["hide","hunt","pause"]
	target_speed = lerpf(target_speed,clampf(prior.distance_to(q)/maxf(.001,dt),0,9.0),minf(1.0,dt*6.0))
	world.animate_agent(rival,dt,target_speed)
	var front := Vector3(forward().x,0,forward().y)
	var side := Vector3(cos(yaw),0,-sin(yaw))
	var pivot := actor.position+Vector3(0,1.51,0)
	var desired := pivot-front*(2.5 if zoom else 4.45)+side*(.53 if zoom else .83)+Vector3(0,.4-pitch*3.6,0)
	desired.x = clampf(desired.x,-23.65,23.65)
	desired.z = clampf(desired.z,-23.65,23.65)
	var cast := get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(pivot,desired))
	if cast.has("position"):
		var at: Vector3 = cast["position"]
		desired = at+Vector3(cast["normal"])*.14
	cam.position = desired
	cam.look_at(desired+front*15.0+Vector3.UP*tan(pitch)*15.0,Vector3.UP)
	cam.fov = lerpf(cam.fov,49.0 if zoom else 72.0,minf(1,dt*10.0))
	refresh()

func refresh() -> void:
	title_label.text = "TERMINAL 07  /  "+("TREINO" if offline else "SALA "+code)
	points.text = "RODADA %d/4   •   VOCÊ %s  ×  %s RIVAL" % [round_idx+1,scores[you],scores[1-you]]
	overlays.active = stage=="hunt" and is_tracker()
	overlays.zoomed = zoom
	overlays.flash = fire_time
	overlays.stick_active = left_id>=0
	overlays.stick_origin = touch_center
	overlays.stick_axis = analog
	overlays.queue_redraw()
	fire_button.visible = is_tracker()
	fire_button.disabled = stage!="hunt" or charges<1
	fire_button.text = "PULSO  "+str(charges)
	zoom_button.text = "VISOR  ×1,5" if zoom else "VISOR"
	copy_button.visible = stage=="wait"
	var seconds := "   /   %02ds" % ceili(clock)
	match stage:
		"wait":
			status.text = "ESPERANDO O RIVAL"
			info.text = "Envie o código da sala."
		"hide":
			status.text = ("AGUARDE A BUSCA" if is_tracker() else "ENCONTRE UM ABRIGO")+seconds
			info.text = "A missão começa após a contagem."
		"hunt":
			status.text = ("MARQUE O RIVAL" if is_tracker() else "FIQUE FORA DO VISOR")+seconds
			info.text = "Achou? Alinhe o visor e envie o pulso." if is_tracker() else "Corra entre galpões e contêineres."
		"pause":
			status.text = verdict+seconds
			info.text = "Troca de papéis na próxima rodada."
		"done":
			status.text = "EMPATE" if scores[0]==scores[1] else ("VOCÊ VENCEU" if scores[you]>scores[1-you] else "O RIVAL VENCEU")
			info.text = "Toque em SAIR para iniciar outra partida."
