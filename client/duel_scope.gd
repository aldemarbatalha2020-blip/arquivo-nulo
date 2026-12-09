extends Control

var sector := ""
var mode := ""
var identified := false
var time := 0.0
const CYAN := Color("#71efdc")
const AMBER := Color("#ffc077")

func _process(dt: float) -> void:
	time += dt
	queue_redraw()

func _draw() -> void:
	var c := size*0.5+Vector2(0,-12)
	var r := minf(size.x,size.y)*0.40
	if r<20.0:
		return
	draw_style_box(box(),Rect2(Vector2.ZERO,size))
	draw_circle(c,r,Color("#0c282f"),true,-1,true)
	for j in range(-5,6):
		var v := float(j)*r/6.0
		var w := sqrt(r*r-v*v)
		var tint := Color(0.3,0.84,0.78,0.14)
		draw_line(c+Vector2(-w,v),c+Vector2(w,v),tint,1.0)
		draw_line(c+Vector2(v,-w),c+Vector2(v,w),tint,1.0)
	var glow := AMBER if identified else CYAN
	draw_arc(c,r,0,TAU,100,Color("#3e857f"),1.0,true)
	draw_arc(c,r+8,time*0.65,time*0.65+1.45,32,glow,2.0,true)
	draw_arc(c,r*0.49,0,TAU,60,Color("#2b605e"),1.0,true)
	if mode != "":
		for i in range(4):
			var axis := Vector2.RIGHT.rotated(i*PI*0.5)
			draw_line(c+axis*r*0.13,c+axis*r*0.81,glow,1.5,true)
		draw_circle(c,3.5,glow,true,-1,true)
		if identified:
			draw_arc(c,17,0,TAU,26,glow,2.0,true)
	var scan_y := sin(time*2)*r*0.65
	var scan_w := sqrt(r*r-scan_y*scan_y)
	draw_line(c+Vector2(-scan_w,scan_y),c+Vector2(scan_w,scan_y),Color(0.5,1.0,0.86,0.25),1.0,true)
	var font := ThemeDB.fallback_font
	var title := "VISOR INATIVO" if mode.is_empty() else mode
	draw_string(font,Vector2(0,22),title,HORIZONTAL_ALIGNMENT_CENTER,size.x,14,glow)
	draw_string(font,Vector2(0,size.y-15),sector if not sector.is_empty() else "•   SEM ALVO   •",HORIZONTAL_ALIGNMENT_CENTER,size.x,15,Color("#c2dce2"))

func box() -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = Color("#101c29")
	s.border_color = Color("#2c515d")
	s.set_corner_radius_all(9)
	s.set_border_width_all(1)
	return s
