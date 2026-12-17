extends SceneTree
## Offline only: sources stay editable in scenes/venevitino and assets/venevitino.
## Rebuild: Godot --headless --path . --script res://art/performance/batch_venevitino.gd
## No runtime script is attached to any generated scene. Never touch shared optimized assets.
const SOURCE = "res://scenes/venevitino/"
const OUTPUT = "res://assets/optimized/venevitino/"
const CELL_SIZE = 12.0
var material_keys = preload("res://art/performance/material_key.gd").new()
var canonical_materials = {}
const STATE = ["layers", "cast_shadow", "gi_mode", "visibility_range_begin", "visibility_range_end", "visibility_range_begin_margin", "visibility_range_end_margin", "visibility_range_fade_mode", "lod_bias", "extra_cull_margin", "ignore_occlusion_culling", "transparency", "material_overlay", "visible"]
func _initialize():
 call_deferred("run")
func relative(node: Node3D, ancestor: Node) -> Transform3D:
 var result = node.transform
 var parent = node.get_parent()
 while parent != ancestor:
  if parent is Node3D: result = parent.transform * result
  parent = parent.get_parent()
 return result
func key_for(node: GeometryInstance3D) -> String:
 var values = []
 for property in STATE: values.append(node.get(property))
 values.append(node.get_groups())
 for meta in node.get_meta_list(): values.append([meta, node.get_meta(meta)])
 return str(values)
func copy_state(source: GeometryInstance3D, target: GeometryInstance3D):
 for property in STATE: target.set(property, source.get(property))
 for group in source.get_groups(): target.add_to_group(group, true)
 for meta in source.get_meta_list(): target.set_meta(meta, source.get_meta(meta))
func eligible(node: MeshInstance3D) -> bool:
 # Do not batch anything whose animation, per-object shader inputs, sorting or skinning
 # could change. Transparent geometry keeps its original instance/sorting center.
 if not node.mesh or node.get_script() or node.skin or node.material_overlay or not node.visible: return false
 if node.mesh is ArrayMesh and node.mesh.get_blend_shape_count() > 0: return false
 for s in node.mesh.get_surface_count():
  if node.mesh is ArrayMesh and node.mesh.surface_get_primitive_type(s) != Mesh.PRIMITIVE_TRIANGLES: return false
  var material = node.get_active_material(s)
  if not material is StandardMaterial3D: return false
  if material.transparency != BaseMaterial3D.TRANSPARENCY_DISABLED or material.billboard_mode != BaseMaterial3D.BILLBOARD_DISABLED or material.next_pass: return false
 var parent = node.get_parent()
 while parent:
  if parent.get_script() or (parent is Node3D and not parent.visible): return false
  parent = parent.get_parent()
 return true
func save_scene(scene: Node3D, name: String):
 scene.scene_file_path = ""
 for node in scene.find_children("*", "Node", true, false):
  node.scene_file_path = ""
  node.owner = scene
 var packed = PackedScene.new()
 assert(packed.pack(scene) == OK)
 assert(ResourceSaver.save(packed, OUTPUT + name + ".tscn") == OK)
func batch_cabin(name: String):
 var scene = load(SOURCE + name + ".tscn").instantiate()
 var groups = {}
 for node in scene.find_children("*", "MeshInstance3D", true, false):
  if not eligible(node): continue
  var key = key_for(node)
  if not groups.has(key): groups[key] = []
  groups[key].append(node)
 var serial := 0
 for key in groups:
  var nodes = groups[key]
  var materials = {}
  for node in nodes:
   for s in node.mesh.get_surface_count():
    var material = node.get_active_material(s)
    var fingerprint = material_keys.key(material)
    if not canonical_materials.has(fingerprint): canonical_materials[fingerprint] = material
    material = canonical_materials[fingerprint]
    if not materials.has(material): materials[material] = []
    materials[material].append([node, s])
  var mesh = ArrayMesh.new()
  var parts = []
  for material in materials:
   var surface = mesh.get_surface_count()
   var st = SurfaceTool.new()
   st.begin(Mesh.PRIMITIVE_TRIANGLES)
   st.set_material(material)
   for part in materials[material]:
    var node = part[0]
    st.append_from(node.mesh, part[1], relative(node, scene))
    parts.append({"path": str(scene.get_path_to(node)), "surface": part[1], "target": surface})
   st.commit(mesh)
  mesh = preload("res://art/performance/mesh_lods.gd").build(mesh)
  var path = OUTPUT + name + "_batch_%d.res" % serial
  assert(ResourceSaver.save(mesh, path) == OK)
  var batch = MeshInstance3D.new()
  batch.name = "StaticBatch%d" % serial
  batch.mesh = load(path)
  copy_state(nodes[0], batch)
  batch.set_meta("batch_parts", parts)
  scene.add_child(batch)
  # Keep every original path, transform, collision, group and metadata. Only remove
  # the replaced render resource; this also prevents accidental double rendering.
  for node in nodes: node.mesh = null
  serial += 1
 save_scene(scene, name)
 print("Built ", name, ": ", serial, " local state-separated batches")
 scene.free()
func batch_paths():
 var scene = load(SOURCE + "paths.tscn").instantiate()
 var groups = {}
 var mesh_cache = {}
 for node in scene.find_children("*", "MeshInstance3D", true, false):
  if not eligible(node): continue
  var trans = relative(node, scene)
  var cell = Vector2i(floori(trans.origin.x / CELL_SIZE), floori(trans.origin.z / CELL_SIZE))
  var key = str(cell) + key_for(node) + str(node.mesh.get_instance_id())
  if not groups.has(key): groups[key] = []
  groups[key].append(node)
 var serial := 0
 for key in groups:
  var nodes = groups[key]
  var original_mesh = nodes[0].mesh
  if not mesh_cache.has(original_mesh):
   var mesh = preload("res://art/performance/mesh_lods.gd").build(original_mesh)
   var path = OUTPUT + "path_mesh_%d.res" % mesh_cache.size()
   assert(ResourceSaver.save(mesh, path) == OK)
   mesh_cache[original_mesh] = load(path)
  var batch = MultiMeshInstance3D.new()
  batch.name = "PathBatch%d" % serial
  copy_state(nodes[0], batch)
  # Local cells, not one level-wide MultiMesh: retain useful frustum/range/light culling.
  var center = Vector3.ZERO
  for node in nodes: center += relative(node, scene).origin
  center /= nodes.size()
  batch.position = center
  var mm = MultiMesh.new()
  mm.transform_format = MultiMesh.TRANSFORM_3D
  mm.mesh = mesh_cache[original_mesh]
  mm.instance_count = nodes.size()
  var paths = []
  var buffer = PackedFloat32Array()
  for i in nodes.size():
   var transform = batch.transform.affine_inverse() * relative(nodes[i], scene)
   buffer.append_array([transform.basis.x.x,transform.basis.y.x,transform.basis.z.x,transform.origin.x,transform.basis.x.y,transform.basis.y.y,transform.basis.z.y,transform.origin.y,transform.basis.x.z,transform.basis.y.z,transform.basis.z.z,transform.origin.z])
   paths.append(str(scene.get_path_to(nodes[i])))
   nodes[i].mesh = null
  # Dummy rendering cannot round-trip GPU MultiMesh transforms. Save the buffer
  # explicitly, just like the auditorium seats, so this also works headlessly.
  var path = OUTPUT + "path_cell_%03d.tres" % serial
  var file = FileAccess.open(path, FileAccess.WRITE)
  assert(file != null)
  file.store_string('[gd_resource type="MultiMesh" load_steps=2 format=3]\n[ext_resource type="ArrayMesh" path="%s" id="mesh"]\n[resource]\ntransform_format = 1\ninstance_count = %d\nmesh = ExtResource("mesh")\nbuffer = %s\n' % [mm.mesh.resource_path, nodes.size(), var_to_str(buffer)])
  file.close()
  batch.multimesh = load(path)
  batch.set_meta("batch_paths", paths)
  scene.add_child(batch)
  serial += 1
 save_scene(scene, "paths")
 print("Built paths: ", serial, " spatial MultiMesh cells")
 scene.free()
func run():
 DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(OUTPUT))
 for name in ["cabin_a", "cabin_b", "cabin_c"]: batch_cabin(name)
 batch_paths()
 quit()
