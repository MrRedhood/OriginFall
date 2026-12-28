extends Node3D
## Local-space roof decoration. A shared district report can drive many visible sites.
## No gameplay state or world coordinates are owned by the renderer.
var _halo: MeshInstance3D
var _core: MeshInstance3D
var _roles := []
var _pulse := 0.0
var _clock := 0.0
var _school := 0

func _piece(mesh: Mesh, tint: Color, at: Vector3, lit: bool=false) -> MeshInstance3D:
	var node := MeshInstance3D.new()
	node.mesh = mesh
	var mat := StandardMaterial3D.new()
	mat.albedo_color = tint
	mat.metallic = 0.35
	mat.roughness = 0.42
	mat.emission_enabled = lit
	mat.emission = tint
	node.material_override = mat
	node.position = at
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(node)
	return node

func build(definition: String, roles: Array) -> bool:
	if _halo!=null or not definition.begins_with("BLD-910"):
		return false
	_school = definition.right(3).to_int()
	if _school<1 or _school>15:
		return false
	for role in roles:
		if definition in role.workplaces:
			_roles.append(int(role.id))
	var tint := Color.from_hsv(fmod(_school*0.618,1.0),0.67,1.0)
	var base := CylinderMesh.new()
	base.radial_segments=8
	base.top_radius=0.34
	base.bottom_radius=0.65
	base.height=0.36
	_piece(base,Color("394859"),Vector3.UP*0.18)
	var ring := TorusMesh.new()
	ring.rings=16
	ring.ring_segments=5
	ring.inner_radius=0.63
	ring.outer_radius=0.71
	_halo=_piece(ring,Color("e4af62"),Vector3.UP*1.1,true)
	_halo.rotation.x=PI*0.36
	var gem := PrismMesh.new()
	gem.size=Vector3(0.42,0.86,0.42)
	_core=_piece(gem,tint,Vector3.UP*1.1,true)
	for i in range(3+_school%5):
		var point := BoxMesh.new()
		point.size=Vector3(0.12,0.28,0.12)
		var radial := Vector3.RIGHT.rotated(Vector3.UP,TAU*i/(3+_school%5))
		_piece(point,tint,radial*0.52+Vector3.UP*0.42)
	return true

func present(report: Dictionary, operating: bool) -> void:
	visible=operating
	if not operating or not report.get("ok",false):
		return
	if _school==15:
		_pulse=0.5 if report.magic.technology>0 else 0.0
		return
	for role in _roles:
		var i:int=role-664
		if i>=0 and i<54 and report.spells.casts[floori(i/27.0)][i%27]>0:
			_pulse=1.0
			return

func _process(delta: float) -> void:
	if not is_visible_in_tree() or _halo==null:
		return
	_clock=fmod(_clock+delta,TAU)
	_pulse=maxf(_pulse-delta*0.65,0.0)
	_halo.rotate_y(delta*(0.45+3.0*_pulse))
	_halo.scale=Vector3.ONE*(1.0+_pulse*0.42)
	_core.position.y=1.1+sin(_clock*2.0)*0.1+_pulse*0.25
	_core.rotate_y(-delta*1.4)
	_core.material_override.emission_energy_multiplier=1.0+_pulse*3.0

func pulse() -> void:
	_pulse = 1.0
