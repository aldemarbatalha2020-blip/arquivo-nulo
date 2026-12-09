extends Node3D

const Operator := preload("res://operator.gd")

var sections: Array = []
var mats: Dictionary = {}
var trim: Dictionary = {}
var collect := false
var cladding: Shader
var metal_mats: Dictionary = {}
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

func metal(hex: String) -> ShaderMaterial:
	if cladding==null:
		cladding = Shader.new()
		cladding.code = """
shader_type spatial;
uniform vec3 base : source_color;
varying vec3 wp;
void vertex(){ wp=(MODEL_MATRIX*vec4(VERTEX,1.0)).xyz; }
float rnd(vec2 n){return fract(sin(dot(n,vec2(87.1,42.9)))*41251.25);}
void fragment(){
	vec2 p=vec2(wp.x+wp.z*.77,wp.y);
	vec2 f=fract(p*vec2(.38,.68));
	float grout=smoothstep(.014,.038,min(min(f.y,1.0-f.y),min(f.x,1.0-f.x)));
	float patch=rnd(floor(p*vec2(.38,.68)));
	float damp=.16*max(0.0,1.18-wp.y)*( .35+.65*sin(p.x*1.46)*sin(p.x*1.46) );
	float dirt=(.12*rnd(floor(p*vec2(13.0,3.0)))+.12*patch)*.54+damp;
	ALBEDO=mix(base*.61,base*(1.04-dirt),grout);
	ROUGHNESS=.76+.20*patch;
	METALLIC=.16;
}
"""
	if not metal_mats.has(hex):
		var m := ShaderMaterial.new()
		m.shader = cladding
		m.set_shader_parameter("base",Color(hex))
		metal_mats[hex] = m
	return metal_mats[hex]

func support(a: Vector3,b: Vector3,width: float,hex: String) -> void:
	var delta := b-a
	var m := box(self,(a+b)*.5,Vector3(width,width,delta.length()),hex)
	if m!=null and delta.length()>.0001:
		m.look_at(b,Vector3.UP if absf(delta.normalized().dot(Vector3.UP))<.985 else Vector3.RIGHT)

func hangar_detail(x: float,z: float,w: float,d: float,h: float) -> void:
	for n in [-1.0,1.0]:
		var face: float = x+float(n)*(w*.5+.115)
		for j in range(4):
			var zz := z+(float(j)-1.5)*d*.22
			box(self,Vector3(face,.53,zz),Vector3(.18,1.06,.42),"#29333c")
			box(self,Vector3(face+n*.13,.54,zz),Vector3(.09,.08,.3),"#a7956d")
			box(self,Vector3(face+n*.12,3.65,zz),Vector3(.16,.12,.38),"#ffd199",false,.34)
	var sign_z := z+d*.5+.17
	box(self,Vector3(x,h-1.07,sign_z),Vector3(w*.71,.62,.075),"#223442")
	sign_at(Vector3(x,h-1.08,sign_z+.05),"T07   /   "+("OFICINA" if x>0 else "EXPEDIÇÃO"),0,.006)

func light_at(p: Vector3, c: Color, amount: float, reach: float) -> void:
	var l := OmniLight3D.new()
	l.position = p
	l.omni_range = reach
	l.light_color = c
	l.light_energy = amount
	add_child(l)

func sign_at(p: Vector3, text: String, rot := 0.0, px := .009) -> void:
	var l := Label3D.new()
	l.text = text
	l.font_size = 84
	l.pixel_size = px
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
			box(self,Vector3(x,h/2,z),vol,"#485563",true).material_override = metal("#485563")
			hangar_detail(x,z,w,d,h)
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

		elif s[5]=="container":
			box(self,Vector3(x,h/2,z),vol,color,true).material_override = metal(color)
			box(self,Vector3(x,h+.04,z),Vector3(w+.09,.12,d+.09),"#27323b")
			for side in [-1,1]:
				for j in range(1,int(w/.43)):
					box(self,Vector3(x-w/2+j*.43,h/2,z+side*(d/2+.045)),Vector3(.1,h-.22,.12),"#433f3c" if x>0 else "#293e49")
				for j in range(1,int(d/.46)):
					box(self,Vector3(x+side*(w/2+.045),h/2,z-d/2+j*.46),Vector3(.12,h-.22,.09),"#433f3c" if x>0 else "#293e49")
			sign_at(Vector3(x,h*.6,z+d/2+.13),"T07 - "+("01" if x<0 else "02"),0,.007)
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
	# Silhouette of a freighter and equipment outside the playable yard.
	for i in range(3):
		var px := -26.0+i*19.0
		box(self,Vector3(px,-1.24,-31.0),Vector3(19,2.8,5.9),"#273849")
		for j in range(3):
			for k in range(2):
				box(self,Vector3(px+(j-1)*4.4,.93+k*1.36,-31.4),Vector3(4.2,1.30,2.13),"#4d6570" if (i+j+k)%2==0 else "#815746")
	box(self,Vector3(20,2.5,-32.5),Vector3(4.6,5.3,4.3),"#5c7177")
	box(self,Vector3(20,5.25,-32.5),Vector3(5.25,.28,4.64),"#2e414a")
	box(self,Vector3(19.5,6.1,-32.4),Vector3(.6,1.74,.82),"#55443b")
	for i in range(5):
		var crane := Node3D.new()
		crane.position = Vector3(-33+i*16,0,-31-i%2*5)
		add_child(crane)
		box(crane,Vector3(0,7,0),Vector3(.55,14,.55),"#6c5850")
		box(crane,Vector3(3.75,14,0),Vector3(12,.3,.38),"#6c5850")
		box(crane,Vector3(8.4,11.2,0),Vector3(.035,5.3,.035),"#4c5657")
		box(crane,Vector3(8.4,8.5,0),Vector3(.48,.21,.3),"#473e39")
		box(crane,Vector3(-1.5,12.95,0),Vector3(1.6,.6,.95),"#494243")
	collect = false
	for i in range(5):
		var xx := -33.0+i*16.0
		var zz := -31.0-i%2*5.0
		support(Vector3(xx,10.55,zz),Vector3(xx+5.2,14.0,zz),.19,"#534a43")
		support(Vector3(xx-1.9,13.95,zz),Vector3(xx+.4,14.86,zz),.09,"#514243")
		support(Vector3(xx+.4,14.86,zz),Vector3(xx+7.7,14.0,zz),.09,"#514243")
	collect = true

func agent(primary: bool) -> Node3D:
	var operator := Operator.new()
	operator.name = "Agente" if primary else "Rival"
	operator.primary = primary
	add_child(operator)
	return operator

func animate_agent(a: Node3D, delta: float, speed: float, air := false) -> void:
	a.motion(speed,delta,air)
