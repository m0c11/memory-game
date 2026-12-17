extends SceneTree
## Offline meshes for a full facade, one distant cabin silhouette and indoor accents.
const OUT := "res://assets/optimized/grove/"
const CREAM := Color("f0d7ae")
const TRIM := Color("c48c58")
const TEAL := Color("366363")
const DARK := Color("3c3031")
const ROOF := Color("374656")
var st: SurfaceTool
var cube := BoxMesh.new().get_mesh_arrays()
var frame := Transform3D.IDENTITY

func begin() -> void:
	st = SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	frame = Transform3D.IDENTITY

func save_mesh(id: String) -> void:
	st.index()
	var mesh := st.commit()
	var mat := StandardMaterial3D.new()
	mat.vertex_color_use_as_albedo = true
	mat.vertex_color_is_srgb = true
	mat.roughness = 0.88
	mesh.surface_set_material(0,mat)
	print(id, " triangles ",mesh.surface_get_array_index_len(0)/3)
	if ResourceSaver.save(mesh,OUT+id+".res",ResourceSaver.FLAG_COMPRESS) != OK:
		push_error("Cannot save " + id)

func box(pos: Vector3,size: Vector3,tint: Color,roll:=0.0) -> void:
	var basis := frame.basis * Basis(Vector3.BACK,roll)
	var origin := frame*pos
	st.set_color(tint)
	for i in cube[Mesh.ARRAY_INDEX]:
		st.set_normal(basis*cube[Mesh.ARRAY_NORMAL][i])
		st.add_vertex(origin+basis*(cube[Mesh.ARRAY_VERTEX][i]*size))

func facade_window(p: Vector3, yaw: float) -> void:
	frame = Transform3D(Basis(Vector3.UP,yaw),p)
	box(Vector3.ZERO,Vector3(1.47,1.31,0.12),DARK)
	box(Vector3(0,0,0.06),Vector3(1.3,1.16,0.08),CREAM)
	for side in [-1,1]:
		box(Vector3(side*0.79,0,0.04),Vector3(0.26,1.22,0.09),TEAL)
		for y in [-0.4,0.4]:
			box(Vector3(side*0.79,y,0.09),Vector3(0.28,0.055,0.035),TRIM)
		box(Vector3(0,side*0.63,0.085),Vector3(1.54,0.09,0.21),TRIM)
	box(Vector3(0,0,0.14),Vector3(1.38,0.052,0.06),DARK)
	box(Vector3(0,0,0.14),Vector3(0.06,1.2,0.06),DARK)

func utility() -> void:
	begin()
	box(Vector3(0,0.16,0),Vector3(7.12,0.32,4.14),DARK)
	box(Vector3(0,0.38,0),Vector3(7.16,0.1,4.16),TRIM)
	box(Vector3(0,3.09,0),Vector3(7.25,0.14,4.24),CREAM)
	for i in [-1,1]:
		for j in [-1,1]:
			box(Vector3(3.47*i,1.72,1.98*j),Vector3(0.18,2.95,0.19),TRIM)
		frame = Transform3D(Basis(Vector3.UP,i*PI/2),Vector3(i*3.51,0,0))
		for k in [-1,1]:
			box(Vector3(k*1.14,3.7,0.31),Vector3(2.63,0.12,0.12),CREAM,-0.445*k)
		box(Vector3(0,3.55,0.05),Vector3(0.5,0.58,0.1),DARK)
		for j in 4:
			box(Vector3(0,3.35+j*0.13,0.13),Vector3(0.52,0.064,0.1),TRIM)
		frame = Transform3D.IDENTITY
		box(Vector3(0,3.14,i*2.29),Vector3(7.7,0.16,0.12),DARK)
		box(Vector3(i*0.55,1.12,2.07),Vector3(0.12,2.24,0.16),CREAM)
	box(Vector3(0,2.29,2.19),Vector3(1.55,0.11,0.55),TRIM)
	box(Vector3(0,0.08,2.17),Vector3(1.36,0.16,0.44),DARK)
	box(Vector3(0.32,1,2.1),Vector3(0.13,0.06,0.06),CREAM)
	box(Vector3(-1.9,4.15,-0.68),Vector3(0.48,1.27,0.43),DARK)
	box(Vector3(-1.9,4.8,-0.68),Vector3(0.6,0.12,0.55),TRIM)
	save_mesh("eaves")
	begin()
	for i in [-1,1]:
		facade_window(Vector3(i*3.51,1.83,0),i*PI/2)
		facade_window(Vector3(i*2.18,1.83,2.02),0)
		facade_window(Vector3(i*1.7,1.83,-2.02),PI)
	save_mesh("frames")
	begin()
	for i in [-1,1]:
		box(Vector3(i*3.63,1.83,0),Vector3(0.035,1.04,1.19),Color.WHITE)
		box(Vector3(i*2.18,1.83,2.14),Vector3(1.19,1.04,0.035),Color.WHITE)
		box(Vector3(i*1.7,1.83,-2.14),Vector3(1.19,1.04,0.035),Color.WHITE)
	save_mesh("panes")

func distant() -> void:
	begin()
	box(Vector3(0,1.85,0),Vector3(4.78,2.82,6.78),Color("c7916a"))
	box(Vector3(0,0.25,0),Vector3(4.83,0.5,6.83),DARK)
	box(Vector3(0,3.49,0),Vector3(3.6,0.64,6.78),Color("af7550"))
	box(Vector3(0,3.95,0),Vector3(1.64,0.48,6.78),TRIM)
	box(Vector3(0,1.49,3.41),Vector3(0.94,2.1,0.045),DARK)
	box(Vector3(0,0.27,4.28),Vector3(2.7,0.5,1.87),TRIM)
	for side in [-1,1]:
		box(Vector3(side*1.42,3.88,0),Vector3(3.15,0.15,7.56),ROOF,-0.411*side)
		box(Vector3(side*1.21,1.68,4.88),Vector3(0.1,2.48,0.1),TRIM)
		box(Vector3(0,3.06,side*3.4),Vector3(4.91,0.17,0.12),CREAM)
		for j in [-1,1]:
			box(Vector3(2.39*side,1.8,3.37*j),Vector3(0.15,2.83,0.15),CREAM)
	box(Vector3(0,2.87,4.24),Vector3(2.88,0.13,1.76),ROOF)
	# Keep window openings at the same positions as the glowing panes.
	for i in [-1,1]:
		for j in [-1,1]:
			box(Vector3(i*(1.52 if j==1 else 1.30),2.05,j*3.41),Vector3(1.27,1.38,0.04),CREAM)
			var z: float = 1.9*j if i==1 else -1.9*j
			if j==-1: z *= 1.15/1.9
			box(Vector3(i*2.41,2.05,z),Vector3(0.04,1.38,1.27),CREAM)
	save_mesh("cabin_far")

func shadow_shell() -> void:
	# Block the torch with the walls while keeping all eight windows and the doorway open.
	begin()
	for side in [-1,1]:
		for face in [true,false]:
			var w := 2.4 if face else 3.4
			var offset := 3.40 if face else 2.40
			var yaw: float = (0.0 if side==1 else PI) if face else side*PI*0.5
			frame = Transform3D(Basis(Vector3.UP,yaw),Vector3.ZERO)
			var openings := [-1.52,1.52] if face and side==1 else ([-1.3,1.3] if face else [-1.90,1.15])
			var door: bool = face and side==1
			for i in 2:
				var x: float = openings[i]
				box(Vector3(x,0.66,offset),Vector3(1.2,1.32,0.045),DARK)
				var edge: float = x+signf(x)*0.6
				box(Vector3((edge+signf(x)*w)*0.5,1.35,offset),Vector3(w-absf(edge),2.7,0.045),DARK)
				var middle: float = x-signf(x)*0.6
				var inner := 0.51*signf(x) if door else 0.0
				box(Vector3((middle+inner)*0.5,1.35,offset),Vector3(absf(middle-inner),2.7,0.045),DARK)
			box(Vector3(0,2.96,offset),Vector3(w*2.0,0.5,0.045),DARK)
	frame = Transform3D.IDENTITY
	box(Vector3(0,3.24,0),Vector3(4.8,0.05,6.8),DARK)
	save_mesh("shadow_shell")

func room() -> void:
	begin()
	box(Vector3(0,0.523,-0.84),Vector3(1.35,0.015,2.63),Color("365c65"))
	for side in [-1,1]:
		for j in 4:
			box(Vector3(0,0.532,-0.84+side*(1.22-0.09*j)),Vector3(1.35,0.003,0.036),CREAM if j%2==0 else Color("be5140"))
	# Framed mountain print between the rear windows.
	box(Vector3(0,2.21,-3.22),Vector3(1.12,0.83,0.08),DARK)
	box(Vector3(0,2.21,-3.17),Vector3(1.01,0.72,0.03),CREAM)
	box(Vector3(0,2.21,-3.15),Vector3(0.93,0.64,0.016),Color("e3985a"))
	box(Vector3(0.2,2.35,-3.136),Vector3(0.16,0.16,0.012),Color("ffe7a3"),PI/4)
	for i in 23:
		var h := 0.11+0.29*absf(sin(i*0.218)) + 0.055*sin(i*1.2)
		box(Vector3(-0.44+i*0.04,1.89+h*0.5,-3.124),Vector3(0.04,h,0.014),TEAL)
	save_mesh("room_accents")

func _initialize() -> void:
	utility()
	distant()
	shadow_shell()
	room()
	quit()
