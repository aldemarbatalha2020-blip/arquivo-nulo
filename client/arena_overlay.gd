extends Control

var active := false
var zoomed := false
var flash := 0.0
var stick_active := false
var stick_origin := Vector2.ZERO
var stick_axis := Vector2.ZERO
const TEAL := Color("#92fff1")
const GOLD := Color("#ffc981")

func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE

func _draw() -> void:
	if stick_active:
		draw_circle(stick_origin,55.0,Color(0.03,.08,.12,.25),true,-1.0,true)
		draw_arc(stick_origin,55.0,0,TAU,48,Color(.51,.87,.85,.42),2.0,true)
		draw_circle(stick_origin+stick_axis*34.0,18.0,Color(.39,.83,.79,.43),true,-1.0,true)
	if not active:
		return
	var c := size*.5
	var tint := GOLD if flash>.17 else TEAL
	var gap := 5.0 if zoomed else (9.0+flash*16.0)
	for i in range(4):
		var axis := Vector2.RIGHT.rotated(i*PI*.5)
		draw_line(c+axis*gap,c+axis*(gap+8),Color(.035,.105,.13,.83),3.6,true)
		draw_line(c+axis*gap,c+axis*(gap+8),tint,1.7,true)
	draw_circle(c,1.6,tint,true,-1.0,true)
	if zoomed:
		for j in range(4):
			var angle := PI*.25+j*PI*.5
			draw_arc(c,41.0,angle-.25,angle+.25,12,Color(.5,.9,.91,.52),1.35,true)
