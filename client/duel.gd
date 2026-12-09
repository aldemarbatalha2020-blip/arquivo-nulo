extends Control

const DEFAULT := "https://arquivo-nulo-aldemar.onrender.com"
const CYAN := Color("#71efdc")
const AMBER := Color("#ffc077")
const MUTE := Color("#b2c8d7")
const BG := Color("#08121e")
const PAD_NAMES := ["ANTENA", "DOCAS", "OFICINA", "FAROL", "GALPÃO", "TÚNEL", "CENTRAL", "PÁTIO", "SILO", "DECK", "USINA", "TORRE"]
var endpoint := DEFAULT
var state: Dictionary = {}
var token := ""
var error_label: Label
var room_label: Label
var score: Label
var status: Label
var timer_label: Label
var hint: Label
var code_box: LineEdit
var lobby: VBoxContainer
var play: VBoxContainer
var cells: Array[Button] = []
var scope: Control
const Scope := preload("res://duel_scope.gd")
var shoot: Button
var again: Button
var copy: Button
var leave: Button
var create: Button
var enter: Button
var network: HTTPRequest
var busy := false
var next_poll := 0
var received_at := 0
var selected := -1
var request_action := ""
var retry_note := ""
var current_stage := ""
var current_round := 0

func _ready() -> void:
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	var override := OS.get_environment("ARQUIVO_NULO_API").strip_edges().trim_suffix("/")
	if override.begins_with("http://") or override.begins_with("https://"):
		endpoint = override
	network = HTTPRequest.new()
	network.timeout = 70.0
	add_child(network)
	network.request_completed.connect(receive)
	build()

func skin(fill: Color, border: Color) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = fill
	s.border_color = border
	s.set_border_width_all(1)
	s.set_corner_radius_all(9)
	s.content_margin_left = 10
	s.content_margin_right = 10
	s.content_margin_top = 5
	s.content_margin_bottom = 5
	return s

func text_line(value: String, font_size: int, tint := Color.WHITE) -> Label:
	var l := Label.new()
	l.text = value
	l.add_theme_font_size_override("font_size", font_size)
	l.add_theme_color_override("font_color",tint)
	return l

func action(title: String, callback: Callable) -> Button:
	var b := Button.new()
	b.text = title
	b.custom_minimum_size.y = 42
	b.add_theme_font_size_override("font_size",16)
	b.add_theme_color_override("font_color",CYAN)
	b.add_theme_stylebox_override("normal",skin(Color("#152b3c"),Color("#38566b")))
	b.add_theme_stylebox_override("hover",skin(Color("#23465a"),CYAN))
	b.add_theme_stylebox_override("pressed",skin(Color("#286376"),CYAN))
	b.add_theme_stylebox_override("disabled",skin(Color("#101c29"),Color("#2a3a47")))
	b.pressed.connect(callback)
	return b

func build() -> void:
	var backdrop := ColorRect.new()
	backdrop.color = BG
	add_child(backdrop)
	backdrop.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var frame := MarginContainer.new()
	add_child(frame)
	frame.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	for side in ["left","right","top","bottom"]:
		frame.add_theme_constant_override("margin_"+side,20)
	var stack := VBoxContainer.new()
	frame.add_child(stack)
	stack.add_theme_constant_override("separation",7)
	var top := HBoxContainer.new()
	stack.add_child(top)
	var brand := text_line("ALDEMAR STUDIOS    /    ARENA COMPETITIVA",15,CYAN)
	brand.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top.add_child(brand)
	leave = action("SAIR DA ARENA",go_back)
	top.add_child(leave)
	stack.add_child(text_line("MIRA FANTASMA",32))
	error_label = text_line("",15,AMBER)
	error_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	stack.add_child(error_label)
	lobby = VBoxContainer.new()
	lobby.size_flags_vertical = Control.SIZE_EXPAND_FILL
	lobby.alignment = BoxContainer.ALIGNMENT_CENTER
	lobby.add_theme_constant_override("separation",12)
	stack.add_child(lobby)
	lobby.add_child(text_line("DUELO DE MIRA  •  2 JOGADORES  •  4 RODADAS",20,CYAN))
	var expl := text_line("Escolha um abrigo ou procure o rival pelo visor.\nOs papéis se invertem a cada rodada. Vence quem somar mais pontos.",18,MUTE)
	expl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	lobby.add_child(expl)
	create = action("CRIAR ARENA",func(): send("create"))
	lobby.add_child(create)
	var join := HBoxContainer.new()
	lobby.add_child(join)
	code_box = LineEdit.new()
	code_box.placeholder_text = "Código da arena (7 caracteres)"
	code_box.max_length = 7
	code_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	code_box.text_submitted.connect(func(_s): join_room())
	join.add_child(code_box)
	enter = action("ENTRAR NA ARENA",join_room)
	join.add_child(enter)
	play = VBoxContainer.new()
	play.add_theme_constant_override("separation",7)
	play.size_flags_vertical = Control.SIZE_EXPAND_FILL
	stack.add_child(play)
	play.hide()
	var room_row := HBoxContainer.new()
	play.add_child(room_row)
	room_label = text_line("",19,CYAN)
	room_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	room_row.add_child(room_label)
	copy = action("COPIAR CÓDIGO",func(): DisplayServer.clipboard_set(str(state.get("room",""))); error_label.text = "Código copiado.")
	room_row.add_child(copy)
	var score_row := HBoxContainer.new()
	play.add_child(score_row)
	score = text_line("",18)
	score.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	score_row.add_child(score)
	timer_label = text_line("",20,AMBER)
	score_row.add_child(timer_label)
	status = text_line("",20,CYAN)
	play.add_child(status)
	hint = text_line("",16,MUTE)
	hint.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	play.add_child(hint)
	var field := HBoxContainer.new()
	field.size_flags_vertical = Control.SIZE_EXPAND_FILL
	field.add_theme_constant_override("separation",10)
	play.add_child(field)
	var grid := GridContainer.new()
	grid.columns = 4
	grid.size_flags_vertical = Control.SIZE_EXPAND_FILL
	grid.add_theme_constant_override("h_separation",7)
	grid.add_theme_constant_override("v_separation",7)
	grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	field.add_child(grid)
	scope = Scope.new()
	scope.custom_minimum_size.x = 230
	field.add_child(scope)
	for i in range(12):
		var cell := action(PAD_NAMES[i],choose.bind(i))
		cell.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		cell.size_flags_vertical = Control.SIZE_EXPAND_FILL
		cell.custom_minimum_size.y = 40
		grid.add_child(cell)
		cells.append(cell)
	shoot = action("DISPARAR PULSO",fire)
	play.add_child(shoot)
	again = action("PEDIR REVANCHE",func(): perform("rematch",-1))
	play.add_child(again)
	render()

func go_back() -> void:
	if state.is_empty():
		return
	network.cancel_request()
	busy = false
	state.clear()
	token = ""
	selected = -1
	current_stage = ""
	current_round = 0
	pending = ""
	retry_note = ""
	code_box.clear()
	error_label.text = ""
	render()

func join_room() -> void:
	var code := code_box.text.strip_edges().to_upper()
	if code.length() != 7:
		error_label.text = "Digite os sete caracteres do código da arena."
		return
	code_box.release_focus()
	send("join",{"room":code})

func send(mode: String, body: Dictionary = {}) -> void:
	if busy:
		return
	busy = true
	request_action = mode
	if not token.is_empty():
		body["room"] = state.get("room")
		body["token"] = token
	if mode in ["create","join"]:
		error_label.text = "Conectando à arena. O servidor pode levar um pouco para acordar."
		render()
	var sent := network.request(endpoint+"/duel/"+mode,["Content-Type: application/json"],HTTPClient.METHOD_POST,JSON.stringify(body))
	if sent != OK:
		busy = false
		next_poll = Time.get_ticks_msec()+1500
		error_label.text = "Não consegui conectar à arena."
		render()

func receive(result: int, code: int, _headers: PackedStringArray, data: PackedByteArray) -> void:
	busy = false
	received_at = Time.get_ticks_msec() if code == 200 else received_at
	next_poll = Time.get_ticks_msec()+350
	var answer: Variant = null
	var decoded := JSON.new()
	if result == HTTPRequest.RESULT_SUCCESS and not data.is_empty() and decoded.parse(data.get_string_from_utf8()) == OK:
		answer = decoded.data
	if result != HTTPRequest.RESULT_SUCCESS or code != 200 or not answer is Dictionary:
		error_label.text = str(answer.get("message","Servidor indisponível.")) if answer is Dictionary else "Sem resposta da arena. Verifique a conexão."
		if code in [403,404] and request_action == "tick":
			state.clear()
			token = ""
		retry_note = error_label.text if request_action != "tick" and not token.is_empty() else ""
		render()
		return
	var snapshot: Dictionary = answer["state"]
	if snapshot.get("round") != current_round or snapshot.get("stage") != current_stage:
		selected = -1
		retry_note = ""
	current_stage = str(snapshot.get("stage"))
	current_round = int(snapshot.get("round"))
	if answer.has("token"):
		token = str(answer["token"])
	state = snapshot
	error_label.text = retry_note if request_action == "tick" else ""
	if request_action != "tick":
		retry_note = ""
	render()

func hunter() -> bool:
	return state.get("you") == state.get("hunter")

func choose(i: int) -> void:
	if busy and request_action != "tick":
		return
	if hunter():
		selected = i
		render()
	else:
		perform("move",i)

var pending := ""
var pending_pad := -1
var pending_round := -1
func perform(mode: String, i: int) -> void:
	if busy:
		if request_action == "tick":
			pending = mode
			pending_pad = i
			pending_round = current_round
		return
	send(mode,{"pad":i,"round":current_round})

func fire() -> void:
	if selected >= 0 and current_stage == "hunt" and hunter():
		perform("shoot",selected)

func _unhandled_key_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel"):
		go_back()

func _process(_dt: float) -> void:
	var now := Time.get_ticks_msec()
	if not busy and not token.is_empty():
		if not pending.is_empty():
			var mode := pending
			pending = ""
			if pending_round == current_round and (current_stage == "hunt" or (current_stage == "hide" and mode == "move") or (current_stage == "done" and mode == "rematch")):
				perform(mode,pending_pad)
		elif now >= next_poll:
			send("tick")
	if play!=null and play.visible:
		var ms := maxi(0,int(state.get("ms",0))-(now-received_at))
		timer_label.text = ("%02d s" % ceili(ms/1000.0)) if current_stage in ["hide","hunt","break"] else ""

func render() -> void:
	var active := not state.is_empty()
	leave.visible = active
	lobby.visible = not active
	play.visible = active
	create.disabled = busy
	enter.disabled = busy
	if not active:
		return
	var stage := str(state["stage"])
	var scores: Array = state["scores"]
	var you := int(state["you"])
	var your_pad: Variant = state.get("pad")
	var pulses: Array = state.get("shots",[])
	var charges := int(state.get("charges",0))
	var last: Variant = state.get("last")
	room_label.text = "SALA  "+str(state["room"])+"   /   "+("AGENTE A" if you==0 else "AGENTE B")
	score.text = "RODADA %s/%s     •     VOCÊ %s  ×  %s RIVAL" % [state["round"],state["rounds"],scores[you],scores[1-you]]
	copy.visible = stage == "waiting"
	again.visible = stage == "done"
	again.disabled = bool(state["rematch"][you])
	again.text = "AGUARDANDO O RIVAL" if again.disabled else "PEDIR REVANCHE"
	shoot.visible = hunter() and stage == "hunt"
	shoot.disabled = selected < 0 or charges < 1
	shoot.text = "DISPARAR PULSO   •   %s RESTANTES" % charges
	match stage:
		"waiting":
			status.text = "AGUARDANDO O SEGUNDO JOGADOR"
			hint.text = "Envie o código da sala para quem vai jogar com você."
		"hide":
			status.text = "MIRA EM ESPERA" if hunter() else "ESCOLHA SEU ESCONDERIJO"
			hint.text = "O rival está se escondendo. Aguarde a contagem." if hunter() else "Toque em qualquer abrigo. Depois da contagem, mova-se apenas para abrigos vizinhos."
		"hunt":
			status.text = "VOCÊ ESTÁ NA MIRA" if not hunter() else "VOCÊ ESTÁ COM A MIRA"
			hint.text = "Toque em um abrigo vizinho. Sobreviva à rodada para marcar 60 pontos." if not hunter() else "Toque em um abrigo para mirar, depois dispare. Acertos rápidos valem mais."
			if state.get("cue") != null:
				hint.text += "  Sinal: "+str(state["cue"])+"."
		"break":
			status.text = "PULSO CERTEIRO" if last["found"] else "O AGENTE ESCAPOU"
			hint.text = "+%s para %s. " % [last["points"],"você" if int(last["scorer"])==you else "o rival"]
			hint.text += "Os papéis trocam na próxima rodada." if current_round < int(state["rounds"]) else "Placar final em instantes."
		"done":
			status.text = "EMPATE" if scores[you]==scores[1-you] else ("VOCÊ VENCEU" if scores[you]>scores[1-you] else "O RIVAL VENCEU")
			hint.text = "Os dois precisam pedir revanche para jogar outra partida."
	if stage not in ["waiting","done"] and not bool(state.get("peer",false)):
		hint.text += "  Rival sem conexão."
	scope.visible = size.x >= 900
	scope.mode = "" if stage in ["waiting","hide"] and hunter() else ("LENTE DE PULSO" if hunter() else "SINAL DO AGENTE")
	scope.identified = stage in ["break","done"] and last != null and bool(last["found"])
	scope.sector = PAD_NAMES[selected] if hunter() and selected>=0 else (PAD_NAMES[int(your_pad)] if your_pad!=null else "")
	for i in range(cells.size()):
		var cell := cells[i]
		var marked := (your_pad != null and int(your_pad)==i)
		var aim := selected == i and hunter() and stage == "hunt"
		var tried := i in pulses
		var adjacent := your_pad != null and absi(i%4-int(your_pad)%4)+absi(floori(i/4.0)-floori(int(your_pad)/4.0))==1
		cell.disabled = not ((hunter() and stage=="hunt") or (not hunter() and (stage=="hide" or (stage=="hunt" and adjacent))))
		cell.text = "%02d   %s%s" % [i+1,PAD_NAMES[i],"   ◉" if marked or aim else ("   ×" if tried else "")]
		var fill := Color("#103b3f") if marked else (Color("#4b3526") if aim else (Color("#1b2f3e") if tried else Color("#152636")))
		var edge := CYAN if marked else (AMBER if aim else Color("#345266"))
		cell.add_theme_stylebox_override("normal",skin(fill,edge))
		cell.add_theme_stylebox_override("disabled",skin(fill,edge))
		cell.add_theme_color_override("font_disabled_color",CYAN if marked else MUTE)
