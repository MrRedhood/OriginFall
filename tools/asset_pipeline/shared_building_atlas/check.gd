extends SceneTree
var rows = {}
var texture_ids = {}
var mat_ids = {}
var first_material: StandardMaterial3D
func _initialize():
    var args = OS.get_cmdline_user_args()
    var ext = "glb" if args.has("baseline") else "gltf"
    for n in ["Applied_Research_Laboratories_093","Research_Archives_095"]:
        var scene = load("res://" + n + "." + ext) as PackedScene
        if scene == null:
            printerr("missing scene ", n)
            quit(2)
            return
        var instance = scene.instantiate()
        visit(instance, n)
        instance.free()
    if rows.size() != 120:
        printerr("unexpected node count ", rows.size())
        quit(3)
        return
    if args.has("save_material"):
        if first_material == null:
            quit(4)
            return
        if ResourceSaver.save(first_material.duplicate(false), "res://shared/building_material.tres") != OK:
            quit(5)
            return
    print("AUDIT_JSON " + JSON.stringify({"rows":rows, "texture_ids":texture_ids, "material_ids":mat_ids}))
    quit()
func digest(value: Variant) -> String:
    var h = HashingContext.new()
    h.start(HashingContext.HASH_SHA256)
    h.update(var_to_bytes(value))
    return h.finish().hex_encode()
func visit(node: Node, pack: String):
    if node is MeshInstance3D:
        var mesh: Mesh = node.mesh
        var surfaces = []
        for i in range(mesh.get_surface_count()):
            var arrays = mesh.surface_get_arrays(i)
            var mat = mesh.surface_get_material(i) as StandardMaterial3D
            var coords: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
            var indices: PackedInt32Array = arrays[Mesh.ARRAY_INDEX]
            var entry = {"triangles":(indices.size() if indices.size() else coords.size())/3, "array_hash":digest(arrays)}
            if mat != null:
                if first_material == null:
                    first_material = mat
                mat_ids[str(mat.get_instance_id())] = mat.resource_path
                var tex = {}
                for role in ["albedo_texture","normal_texture"]:
                    var t = mat.get(role) as Texture2D
                    if t != null:
                        texture_ids[str(t.get_instance_id())] = t.resource_path
                        tex[role] = {"path":t.resource_path, "width":t.get_width(), "height":t.get_height()}
                entry["material"] = {"roughness":mat.roughness, "metallic":mat.metallic, "normal_enabled":mat.normal_enabled, "normal_scale":mat.normal_scale, "cull_mode":mat.cull_mode, "texture_filter":mat.texture_filter, "textures":tex}
            surfaces.append(entry)
        rows[pack+"/"+str(node.name)] = surfaces
    for ch in node.get_children():
        visit(ch, pack)

