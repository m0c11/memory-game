extends SceneTree
## Offline structural/geometry regression. No rendering device or gameplay startup.
## Run before rebuilding too: a missing optimization falls back to source and FAILs budget.
const SOURCE = "res://scenes/venevitino/"
const OUTPUT = "res://assets/optimized/venevitino/"
const STATE = ["layers", "cast_shadow", "gi_mode", "visibility_range_begin", "visibility_range_end", "visibility_range_begin_margin", "visibility_range_end_margin", "visibility_range_fade_mode", "lod_bias", "extra_cull_margin", "ignore_occlusion_culling", "transparency", "material_overlay", "visible"]
var failures: Array[String] = []
var checks := 0
var material_keys = preload("res://art/performance/material_key.gd").new()
func saved_transform(mesh: MultiMesh, index: int) -> Transform3D:
 # Dummy/headless cannot read GPU buffers. Verify the serialized transforms.
 var text = FileAccess.get_file_as_string(mesh.resource_path)
 var numbers = text.get_slice("buffer = PackedFloat32Array(",1).get_slice(")",0).split(",")
 assert(numbers.size() == mesh.instance_count * 12)
 var i = index * 12
 return Transform3D(Basis(Vector3(float(numbers[i]),float(numbers[i+4]),float(numbers[i+8])),Vector3(float(numbers[i+1]),float(numbers[i+5]),float(numbers[i+9])),Vector3(float(numbers[i+2]),float(numbers[i+6]),float(numbers[i+10]))),Vector3(float(numbers[i+3]),float(numbers[i+7]),float(numbers[i+11])))
func _initialize():
 call_deferred("run")
func check(label, condition):
 checks += 1
 print("PASS " if condition else "FAIL ", label)
 if not condition: failures.append(label)
func relative(node: Node3D, ancestor: Node) -> Transform3D:
 var result = node.transform
 var parent = node.get_parent()
 while parent != ancestor:
  if parent is Node3D: result = parent.transform * result
  parent = parent.get_parent()
 return result
func state_equal(a: GeometryInstance3D, b: GeometryInstance3D) -> bool:
 for key in STATE:
  if a.get(key) != b.get(key): return false
 if a.get_groups() != b.get_groups(): return false
 for key in a.get_meta_list():
  if not b.has_meta(key) or a.get_meta(key) != b.get_meta(key): return false
 return true
func count_surfaces(scene: Node) -> int:
 var total := 0
 for n in scene.find_children("*", "MeshInstance3D", true, false):
  if n.mesh: total += n.mesh.get_surface_count()
 for n in scene.find_children("*", "MultiMeshInstance3D", true, false):
  if n.multimesh: total += n.multimesh.mesh.get_surface_count()
 return total
func triangle_count(mesh: Mesh) -> int:
 var total := 0
 for s in mesh.get_surface_count():
  var a = mesh.surface_get_arrays(s)
  total += (a[Mesh.ARRAY_INDEX].size() if a[Mesh.ARRAY_INDEX] != null and not a[Mesh.ARRAY_INDEX].is_empty() else a[Mesh.ARRAY_VERTEX].size()) / 3
 return total
func compare_nodes(source: Node, output: Node) -> bool:
 for a in source.find_children("*", "Node", true, false):
  var b = output.get_node_or_null(source.get_path_to(a))
  if b == null or a.get_class() != b.get_class(): return false
  if a is Node3D and not a.transform.is_equal_approx(b.transform): return false
  if a.get_groups() != b.get_groups(): return false
  for key in a.get_meta_list():
   if not b.has_meta(key) or a.get_meta(key) != b.get_meta(key): return false
  if a is GeometryInstance3D and not state_equal(a, b): return false
  if a is CollisionObject3D:
   if a.collision_layer != b.collision_layer or a.collision_mask != b.collision_mask: return false
  if a is CollisionShape3D:
   if a.disabled != b.disabled or a.shape.get_class() != b.shape.get_class(): return false
   for p in a.shape.get_property_list():
    if p.usage & PROPERTY_USAGE_STORAGE and p.name not in ["resource_path", "resource_name", "resource_local_to_scene", "script"]:
     if a.shape.get(p.name) != b.shape.get(p.name): return false
 return true
func verify_batches(source: Node3D, output: Node3D) -> Dictionary:
 var result = {"geometry": true, "state": true, "lods": 0, "batches": 0, "triangles": 0, "position_errors": 0, "normal_errors": 0, "channel_errors": 0, "material_errors": 0, "transform_errors": 0, "max_normal_error": 0.0}
 var covered = {}
 for batch in output.find_children("*", "MeshInstance3D", true, false):
  if not batch.has_meta("batch_parts"): continue
  result.batches += 1
  var offsets = {}
  for part in batch.get_meta("batch_parts"):
   var original = source.get_node(NodePath(part.path))
   covered[part.path] = true
   result.state = result.state and state_equal(original, batch)
   var src = original.mesh.surface_get_arrays(part.surface)
   var dst = batch.mesh.surface_get_arrays(part.target)
   var offset: int = offsets.get(part.target, 0)
   var indices = src[Mesh.ARRAY_INDEX]
   var vertex_count: int = indices.size() if indices != null and not indices.is_empty() else src[Mesh.ARRAY_VERTEX].size()
   var trans = relative(original, source)
   var batch_trans = relative(batch, output)
   var normal_basis = trans.basis.inverse().transposed()
   for i in vertex_count:
    var si: int = indices[i] if indices != null and not indices.is_empty() else i
    var di: int = dst[Mesh.ARRAY_INDEX][offset + i]
    if not (trans * src[Mesh.ARRAY_VERTEX][si]).is_equal_approx(batch_trans * dst[Mesh.ARRAY_VERTEX][di]):
     result.geometry = false
     result.position_errors += 1
    # Saved ArrayMesh normals use octahedral compression (observed error < 0.00024).
    if src[Mesh.ARRAY_NORMAL] != null and (normal_basis * src[Mesh.ARRAY_NORMAL][si]).normalized().distance_to((batch_trans.basis * dst[Mesh.ARRAY_NORMAL][di]).normalized()) > 0.001:
     result.geometry = false
     result.normal_errors += 1
     result.max_normal_error = maxf(result.max_normal_error, (normal_basis * src[Mesh.ARRAY_NORMAL][si]).normalized().distance_to((batch_trans.basis * dst[Mesh.ARRAY_NORMAL][di]).normalized()))
    for channel in [Mesh.ARRAY_TEX_UV, Mesh.ARRAY_TEX_UV2, Mesh.ARRAY_COLOR]:
     if src[channel] != null and not src[channel].is_empty():
      if dst[channel] == null or not src[channel][si].is_equal_approx(dst[channel][di]):
       result.geometry = false
       result.channel_errors += 1
   if material_keys.key(original.get_active_material(part.surface)) != material_keys.key(batch.mesh.surface_get_material(part.target)):
    result.geometry = false
    result.material_errors += 1
   offsets[part.target] = offset + vertex_count
  result.triangles += triangle_count(batch.mesh)
  for surface in batch.mesh.get("_surfaces"):
   result.lods += surface.get("lods", []).size()
 for batch in output.find_children("*", "MultiMeshInstance3D", true, false):
  if not batch.has_meta("batch_paths"): continue
  result.batches += 1
  var paths = batch.get_meta("batch_paths")
  if paths.size() != batch.multimesh.instance_count: result.geometry = false
  for i in paths.size():
   covered[paths[i]] = true
   var original = source.get_node(NodePath(paths[i]))
   result.state = result.state and state_equal(original, batch)
   if not relative(original, source).is_equal_approx(relative(batch, output) * saved_transform(batch.multimesh, i)):
    result.geometry = false
    result.transform_errors += 1
   if triangle_count(original.mesh) != triangle_count(batch.multimesh.mesh): result.geometry = false
  result.triangles += triangle_count(batch.multimesh.mesh) * paths.size()
  for surface in batch.multimesh.mesh.get("_surfaces"):
   result.lods += surface.get("lods", []).size()
 var expected_triangles := 0
 for n in source.find_children("*", "MeshInstance3D", true, false):
  if n.mesh: expected_triangles += triangle_count(n.mesh)
  var path = str(source.get_path_to(n))
  var retained = output.get_node(NodePath(path))
  if covered.has(path):
   if retained.mesh != null: result.geometry = false
  elif retained.mesh:
   result.triangles += triangle_count(retained.mesh)
 if result.triangles != expected_triangles: result.geometry = false
 return result
func verify_gameplay_scene():
 var level = load("res://scenes/levels/venevitino.tscn").instantiate()
 var before := 0
 var after := 0
 var connected := true
 var preserved := true
 for wing in ["WestCabins", "EastCabins"]:
  for cabin in level.get_node(wing).get_children():
   var name = cabin.scene_file_path.get_file()
   var source = load(SOURCE + name).instantiate()
   before += count_surfaces(source)
   after += count_surfaces(cabin)
   connected = connected and cabin.scene_file_path == OUTPUT + name
   preserved = preserved and compare_nodes(source, cabin)
   source.free()
 var paths = level.get_node("Paths")
 var source_paths = load(SOURCE + "paths.tscn").instantiate()
 before += count_surfaces(source_paths)
 after += count_surfaces(paths)
 preserved = preserved and compare_nodes(source_paths, paths)
 connected = connected and paths.scene_file_path == OUTPUT + "paths.tscn"
 print("GAMEPLAY TARGET SURFACES ", before, " -> ", after)
 print("GAMEPLAY TOTAL SURFACES ", count_surfaces(level) - after + before, " -> ", count_surfaces(level))
 check("real gameplay scene uses optimized cabins and paths", connected)
 check("real gameplay cabins/paths surface budget (-35% or better)", after <= before * 0.65)
 check("real gameplay preserves source paths/transforms/collisions/groups/metadata", preserved)
 source_paths.free()
 level.free()
func run():
 verify_gameplay_scene()
 for name in ["cabin_a", "cabin_b", "cabin_c", "paths"]:
  var source = load(SOURCE + name + ".tscn").instantiate()
  var path = OUTPUT + name + ".tscn"
  var output = load(path if ResourceLoader.exists(path) else SOURCE + name + ".tscn").instantiate()
  var before = count_surfaces(source)
  var after = count_surfaces(output)
  print("SURFACES ", name, " ", before, " -> ", after)
  check(name + " surface submission budget (-35% or better)", after <= before * 0.65)
  check(name + " original paths, transforms, collision shapes, groups and metadata retained", compare_nodes(source, output))
  var result = verify_batches(source, output)
  print("BATCHES ", name, " ", result)
  check(name + " near triangles/materials/UVs/normals/transforms preserved", result.geometry)
  check(name + " batch culling/shadow/layer/group/meta state preserved", result.state)
  check(name + " saved batches and LOD index buffers exist", result.batches > 0 and result.lods > 0)
  source.free(); output.free()
 print("VENEVITINO BATCH RESULT ", checks, " checks; failures=", failures)
 quit(0 if failures.is_empty() else 1)
