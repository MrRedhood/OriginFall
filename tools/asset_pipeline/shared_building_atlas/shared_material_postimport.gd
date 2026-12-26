@tool
extends EditorScenePostImport
func _post_import(scene: Node) -> Object:
    var mat = load("res://shared/building_material.tres") as StandardMaterial3D
    assert(mat != null)
    replace_material(scene, mat)
    return scene
func replace_material(node: Node, mat: StandardMaterial3D):
    if node is MeshInstance3D:
        var mesh: Mesh = node.mesh
        for i in range(mesh.get_surface_count()):
            mesh.surface_set_material(i, mat)
    for ch in node.get_children():
        replace_material(ch, mat)

