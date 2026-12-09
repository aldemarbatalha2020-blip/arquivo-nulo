extends Node3D

var sections: Array = []
var mats: Dictionary = {}
var trim: Dictionary = {}
var collect := false
var rng := RandomNumberGenerator.new()

func _ready() -> void:
	rng.seed = 9140
	sections = JSON.parse_string(FileAccess.get_file_as_string("res://yard.json"))
	collect = true
	build()
	collect = false
	flush_trim()

func paint(hex: String, glow := 0.0) -> StandardMaterial3D:
	var key := hex+str(glow)
	if not mats.has(key):
		var mat := StandardMaterial3D.new()
		mat.albedo_color = Color(hex)
		mat.roughness = .77
		if glow > 0:
			mat.emission_enabled = true
			mat.emission = Color(hex)
			mat.emission_energy_multiplier = glow
		mats[key] = mat
	return mats[key]

func mesh(parent: Node3D, shape: Mesh, pos: Vector3, hex: String, glow := 0.0) -> MeshInstance3D:
	var m := MeshInstance3D.new()
	m.mesh = shape
	m.material_override = paint(hex,glow)
	m.position = pos
	parent.add_child(m)
	return m

func box(parent: Node3D, pos: Vector3, s: Vector3, hex: String, block := false, glow := 0.0) -> MeshInstance3D:
	if collect and parent==self and not block and pos.y>-.4:
		var m: Material = paint(hex,glow)
		if not trim.has(m):
			trim[m] = []
		trim[m].append(Transform3D(Basis.from_scale(s),pos))
		return null
	var shape := BoxMesh.new()
	shape.size = s
	var m := mesh(parent,shape,pos,hex,glow)
	if block:
		var wall := StaticBody3D.new()
		wall.position = pos
		parent.add_child(wall)
		var collider := CollisionShape3D.new()
		var hit := BoxShape3D.new()
		hit.size = s
		collider.shape = hit
		wall.add_child(collider)
	return m

func flush_trim() -> void:
	for mat in trim:
		var batch := MultiMesh.new()
		batch.transform_format = MultiMesh.TRANSFORM_3D
		var unit := BoxMesh.new()
		unit.material = mat
		batch.mesh = unit
		var transforms: Array = trim[mat]
		batch.instance_count = transforms.size()
		for i in transforms.size():
			batch.set_instance_transform(i,transforms[i])
		var visual := MultiMeshInstance3D.new()
		visual.multimesh = batch
		add_child(visual)
	trim.clear()

func tube(parent: Node3D, pos: Vector3, up: float, down: float, length: float, hex: String) -> MeshInstance3D:
	var s := CylinderMesh.new()
	s.top_radius = up
	s.bottom_radius = down
	s.height = length
	s.radial_segments = 12
	return mesh(parent,s,pos,hex)

func light_at(p: Vector3, c: Color, amount: float, reach: float) -> void:
	var l := OmniLight3D.new()
	l.position = p
	l.omni_range = reach
	l.light_color = c
	l.light_energy = amount
	add_child(l)

func sign_at(p: Vector3, text: String, rot := 0.0) -> void:
	var l := Label3D.new()
	l.text = text
	l.font_size = 84
	l.pixel_size = .009
	l.outline_size = 0
	l.modulate = Color("#eccf9b")
	l.position = p
	l.rotation.y = rot
	add_child(l)

func build() -> void:
	var world := WorldEnvironment.new()
	world.environment = Environment.new()
	var env := world.environment
	env.background_mode = Environment.BG_SKY
	var sky := Sky.new()
	var sk := ProceduralSkyMaterial.new()
	sk.sky_top_color = Color("#17324d")
	sk.sky_horizon_color = Color("#aa857c")
	sk.ground_bottom_color = Color("#293947")
	sk.ground_horizon_color = Color("#aa857c")
	sk.sun_angle_max = 17
	sky.sky_material = sk
	env.sky = sky
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color("#9eb8d5")
	env.ambient_light_energy = .51
	env.fog_enabled = true
	env.fog_light_color = Color("#bda58c")
	env.fog_density = .0045
	env.fog_sky_affect = .18
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	add_child(world)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-29,-54,0)
	sun.light_color = Color("#ffd2a6")
	sun.light_energy = .86
	sun.shadow_enabled = true
	sun.directional_shadow_max_distance = 62.0
	add_child(sun)
	var floor_mesh := box(self,Vector3(0,-.51,0),Vector3(84,1,84),"#545658",true)
	var shader := Shader.new()
	shader.code = """
shader_type spatial;
varying vec3 world_p;
void vertex() { world_p = (MODEL_MATRIX * vec4(VERTEX,1.0)).xyz; }
float hash(vec2 p){return fract(sin(dot(p,vec2(53.73,149.211)))*43758.545);}
void fragment() {
  vec2 p = world_p.xz;
  vec2 f = fract(p / 3.3);
  float seam = smoothstep(.0,.012,min(min(f.x,1.0-f.x),min(f.y,1.0-f.y)));
  float grain = .048*hash(floor(p*28.0))+.10*hash(floor(p/3.3));
  ALBEDO = mix(vec3(.115,.118,.114),vec3(.28,.285,.265)+grain,seam);
  ROUGHNESS = .92;
}
"""
	var surf := ShaderMaterial.new()
	surf.shader = shader
	floor_mesh.material_override = surf
	for s in sections:
		var x := float(s[0])
		var z := float(s[1])
		var w := float(s[2])
		var d := float(s[3])
		var h := float(s[4])
		var vol := Vector3(w,h,d)
		var color := "#7c4e40" if x>0 else "#345762"
		if s[5]=="hall":
			box(self,Vector3(x,h/2,z),vol,"#485563",true)
			box(self,Vector3(x,h+.16,z),Vector3(w+.58,.32,d+.6),"#27323b")
			for j in range(-2,3):
				var zz := z+j*d*.19
				for side in [-1,1]:
					box(self,Vector3(x+side*(w/2+.1),h/2,zz),Vector3(.24,h,.24),"#293d47")
					box(self,Vector3(x+side*(w/2+.04),h*.73,zz+d*.09),Vector3(.12,.8,d*.12),"#75bcc0",false,.29)
			for side in [-1,1]:
				box(self,Vector3(x,h*.28,z+side*(d/2+.03)),Vector3(w*.56,h*.55,.1),"#293740")
				for j in range(9):
					box(self,Vector3(x,.26+j*h*.052,z+side*(d/2+.09)),Vector3(w*.54,.04,.055),"#68727c")
			sign_at(Vector3(x,h*.76,z+d/2+.12),"TERMINAL / "+("02" if x>0 else "01"))
		elif s[5]=="container":
			box(self,Vector3(x,h/2,z),vol,color,true)
			box(self,Vector3(x,h+.04,z),Vector3(w+.09,.12,d+.09),"#27323b")
			for side in [-1,1]:
				for j in range(1,int(w/.43)):
					box(self,Vector3(x-w/2+j*.43,h/2,z+side*(d/2+.045)),Vector3(.1,h-.22,.12),"#433f3c" if x>0 else "#293e49")
				for j in range(1,int(d/.46)):
					box(self,Vector3(x+side*(w/2+.045),h/2,z-d/2+j*.46),Vector3(.12,h-.22,.09),"#433f3c" if x>0 else "#293e49")
			sign_at(Vector3(x,h*.6,z+d/2+.13),"DRY DOCK")
		elif s[5]=="crate":
			box(self,Vector3(x,h/2,z),vol,"#424e52",true)
			for side in [-1,1]:
				for j in [-1,1]:
					box(self,Vector3(x+j*w*.45,h/2,z+side*(d/2+.06)),Vector3(.18,h,.14),"#bb8954")
				box(self,Vector3(x,h*.78,z+side*(d/2+.045)),Vector3(w*.96,.12,.11),"#252f31")
			box(self,Vector3(x,h+.035,z),Vector3(w*.96,.11,d*.96),"#313d41")
		else:
			box(self,Vector3(x,h/2,z),vol,"#696765",true)
			for j in range(int(w/.5)):
				box(self,Vector3(x-w/2+.24+j*.5,h*.77,z+d/2+.014),Vector3(.24,.17,.035),"#d1a85d")
	for side in [-1,1]:
		for i in range(15):
			box(self,Vector3(side*24.4,1.38,-23+i*3.25),Vector3(.15,2.8,.12),"#59747a")
			box(self,Vector3(-23+i*3.25,1.38,side*24.4),Vector3(.12,2.8,.15),"#59747a")
		for h in [.4,1.4,2.7]:
			box(self,Vector3(side*24.4,h,0),Vector3(.06,.04,49),"#51636a")
			box(self,Vector3(0,h,side*24.4),Vector3(49,.04,.06),"#51636a")
		var lamppos := Vector3(side*20,0,side*18)
		tube(self,lamppos+Vector3(0,3.45,0),.08,.15,6.9,"#30424a")
		box(self,lamppos+Vector3(.5,6.8,0),Vector3(1.25,.18,.42),"#efbc80",false,.83)
		light_at(lamppos+Vector3(.5,6.5,0),Color("#ffcb86"),1.38,12.0)
	for i in range(18):
		box(self,Vector3(-1.4,.008,-22+i*2.55),Vector3(.085,.012,1.4),"#d1ac66")
		box(self,Vector3(1.4,.008,-22+i*2.55),Vector3(.085,.012,1.4),"#d1ac66")
	for i in range(25):
		var xx := -57.0 + i*4.7
		var z := -49.0-rng.randf_range(0,7)
		var height := rng.randf_range(3.0,8.0)
		var pine := CylinderMesh.new()
		pine.height = height
		pine.top_radius = .04
		pine.bottom_radius = height*.24
		pine.radial_segments = 6
		mesh(self,pine,Vector3(xx,height*.5,z),"#253943")
	for i in range(12):
		var x := -21.0 + (i%6)*8.4
		var z := -23.0 if i < 6 else 23.0
		box(self,Vector3(x,.25,z),Vector3(.29,.5,.29),"#8d744f")
		box(self,Vector3(x,.46,z),Vector3(.33,.1,.33),"#c49b5f")
	for i in range(20):
		var xx := -56.0+i*5.9
		var hz := -35.0-rng.randf_range(0,12)
		var ht := rng.randf_range(2.0,12.0)
		box(self,Vector3(xx,ht/2,hz),Vector3(rng.randf_range(3,5),ht,4),"#414957")
	for i in range(5):
		var crane := Node3D.new()
		crane.position = Vector3(-33+i*16,0,-31-i%2*5)
		add_child(crane)
		box(crane,Vector3(0,7,0),Vector3(.55,14,.55),"#6c5850")
		box(crane,Vector3(3.75,14,0),Vector3(12,.3,.38),"#6c5850")
		box(crane,Vector3(8.4,11.2,0),Vector3(.035,5.3,.035),"#4c5657")

func agent(primary: bool) -> Node3D:
	var root := Node3D.new()
	add_child(root)
	var outfit := "#277c80" if primary else "#8f5339"
	var glow := "#60f2e3" if primary else "#ffb26e"
	var dark := "#252f3c"
	var torso := CapsuleMesh.new()
	torso.radius = .27
	torso.height = .74
	torso.radial_segments = 12
	torso.rings = 5
	mesh(root,torso,Vector3(0,1.16,0),outfit)
	box(root,Vector3(0,1.21,.21),Vector3(.34,.47,.21),dark)
	box(root,Vector3(0,1.34,.326),Vector3(.14,.035,.025),glow,false,1.1)
	box(root,Vector3(0,1.14,.334),Vector3(.255,.17,.055),"#304a51")
	for j in [-1,1]:
		box(root,Vector3(j*.15,1.22,.34),Vector3(.033,.32,.025),"#9eafa9")
		box(root,Vector3(j*.125,.92,.193),Vector3(.094,.086,.064),"#6e726a")
	box(root,Vector3(0,.89,0),Vector3(.42,.19,.33),dark)
	var helmet := SphereMesh.new()
	helmet.radius = .195
	helmet.height = .39
	helmet.radial_segments = 16
	helmet.rings = 8
	mesh(root,helmet,Vector3(0,1.67,0),"#364751")
	box(root,Vector3(0,1.68,-.163),Vector3(.27,.105,.066),glow,false,.65)
	box(root,Vector3(0,1.75,-.13),Vector3(.235,.037,.12),dark)
	for side in [-1,1]:
		var leg := Node3D.new()
		leg.name = "Left" if side<0 else "Right"
		leg.position = Vector3(side*.132,.87,0)
		root.add_child(leg)
		tube(leg,Vector3(0,-.17,0),.123,.096,.34,outfit)
		box(leg,Vector3(0,-.47,0),Vector3(.17,.35,.177),dark)
		box(leg,Vector3(0,-.34,-.091),Vector3(.135,.123,.068),outfit)
		box(leg,Vector3(0,-.765,-.054),Vector3(.185,.16,.29),dark)
		var arm := Node3D.new()
		arm.name = "ArmL" if side<0 else "ArmR"
		arm.position = Vector3(side*.33,1.42,0)
		root.add_child(arm)
		var shoulder := SphereMesh.new()
		shoulder.radius = .113
		shoulder.height = .21
		shoulder.radial_segments = 12
		shoulder.rings = 6
		mesh(arm,shoulder,Vector3(0,-.015,0),outfit)
		tube(arm,Vector3(0,-.17,0),.092,.081,.28,dark)
		box(arm,Vector3(0,-.34,-.03),Vector3(.15,.23,.15),outfit)
		box(arm,Vector3(0,-.44,-.05),Vector3(.13,.08,.13),glow,false,.5)
	return root

func animate_agent(a: Node3D, now: float, speed: float) -> void:
	var stride := sin(now*10.4)*clampf(speed/7.0,0.0,1.0)*.64
	a.get_node("Left").rotation.x = stride
	a.get_node("Right").rotation.x = -stride
	a.get_node("ArmL").rotation.x = -stride*.65
	a.get_node("ArmR").rotation.x = stride*.62
