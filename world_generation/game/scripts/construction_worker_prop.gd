extends BoneAttachment3D
## Local render-only work pose. A real named construction shift is the sole
## caller. Attach original two-piece low-poly tools to the imported right hand.
## Never changes inventory, assignment, production, animation source or saves.
var action:=""
var payload:Dictionary={}
var _rig:Skeleton3D
var _upper:=-1
var _forearm:=-1
var _upper_start:=Quaternion.IDENTITY
var _forearm_start:=Quaternion.IDENTITY
var _phase:=0.0

func _piece(surface:SurfaceTool,at:Vector3,size:Vector3,tint:Color)->void:
	# Two colored boxes form one low-poly mesh and one material submission
	# per worker, not separate draw calls for head/handle or cargo binding.
	var vertices:Array[Vector3]=[]
	var half:=size*.5
	for z in [-1,1]:
		for y in [-1,1]:
			for x in [-1,1]:vertices.append(at+Vector3(x*half.x,y*half.y,z*half.z))
	for face in [[0,1,3,0,3,2],[4,6,7,4,7,5],[0,2,6,0,6,4],[1,5,7,1,7,3],[0,4,5,0,5,1],[2,3,7,2,7,6]]:
		for index in face:surface.set_color(tint);surface.add_vertex(vertices[index])

func _cargo_color(code:String)->Color:
	if "water" in code:return Color("#6495af")
	if "pebble" in code or "stone" in code or "flint" in code or "gravel" in code or "ore" in code:return Color("#92958d")
	if "branch" in code or "twig" in code or "log" in code or "wood" in code:return Color("#845d39")
	if "forage" in code or "nut" in code or "grain" in code or "food" in code:return Color("#bca47b")
	return Color("#c8b474")

func attach(actor:Node3D,kind:String,actual_payload:Dictionary={})->bool:
	if kind not in ["collect","build","repair"]:return false
	var rigs:=actor.find_children("*","Skeleton3D",true,false)
	if rigs.size()!=1:return false
	var rig:Skeleton3D=rigs[0]
	var hand:=rig.find_bone("hand.R")
	var upper:=rig.find_bone("upper_arm.R")
	var forearm:=rig.find_bone("forearm.R")
	if hand<0 or upper<0 or forearm<0:return false
	_rig=rig;_upper=upper;_forearm=forearm
	_upper_start=rig.get_bone_pose_rotation(upper);_forearm_start=rig.get_bone_pose_rotation(forearm)
	action=kind;payload=actual_payload.duplicate(true);bone_name=rig.get_bone_name(hand);name="ConstructionWorkProp"
	rig.add_child(self)
	var surface:=SurfaceTool.new();surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	if kind=="collect":
		# Color the two-piece symbolic carried load from its actual exact
		# resource group. No item is added to stock by this presentation.
		var resources:Dictionary=payload.get("resources",{})
		var ids:Array=resources.keys()
		ids.sort_custom(func(a,b):return int(resources[a])>int(resources[b]) if resources[a]!=resources[b] else str(a)<str(b))
		var primary:=str(ids[0]) if not ids.is_empty() else ""
		var secondary:=str(ids[1]) if ids.size()>1 else ""
		var wood:bool="branch" in primary or "twig" in primary or "log" in primary or "wood" in primary
		var water:bool="water" in primary
		var size:=Vector3(.30,.12,.115) if wood else Vector3(.18,.22,.18) if water else Vector3(.23,.18,.17)
		_piece(surface,Vector3(0,.075,0),size,_cargo_color(primary) if not primary.is_empty() else Color("#aa8b59"))
		if secondary.is_empty():_piece(surface,Vector3(0,.075,0),Vector3(.04,size.y+.01,size.z+.01),Color("#d6cb9c"))
		else:_piece(surface,Vector3(0,.16,0),Vector3(.13,.10,.12),_cargo_color(secondary))
	else:
		_piece(surface,Vector3(0,.12,0),Vector3(.035,.22,.035),Color("#98794c"))
		_piece(surface,Vector3(0,.225,0),Vector3(.14,.07,.07),Color("#9a9c95"))
		var player:=actor.get_node_or_null("CitizenMotion") as AnimationPlayer
		# Stop the real actor-local idle clip while the verified hammer shift
		# has its own bounded, deterministic upper/forearm pose.
		if player!=null:player.stop(true)
		pose(0.0)
	surface.generate_normals()
	var material:=StandardMaterial3D.new();material.vertex_color_use_as_albedo=true;material.roughness=1.0
	surface.set_material(material)
	var part:=MeshInstance3D.new();part.name="CarriedMaterials" if kind=="collect" else "Hammer"
	part.mesh=surface.commit();part.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(part)
	return true

func pose(delta:float)->void:
	if action not in ["build","repair"] or not is_instance_valid(_rig):return
	_phase=fmod(_phase+maxf(0.0,delta)*TAU*1.35,TAU)
	var swing:=.5-.5*cos(_phase)
	# Both authored arm chains are measured in the actual rig, with positive
	# local Y extending toward the hand. Local X rotation lifts the forearm
	# forward. Rest-relative poses are only overridden for the paid task.
	_rig.set_bone_pose_rotation(_upper,_upper_start*Quaternion(Vector3.RIGHT,-.30-.60*swing))
	_rig.set_bone_pose_rotation(_forearm,_forearm_start*Quaternion(Vector3.RIGHT,-.52-.74*swing))

func detach_pose()->void:
	if action in ["build","repair"] and is_instance_valid(_rig):
		_rig.set_bone_pose_rotation(_upper,_upper_start)
		_rig.set_bone_pose_rotation(_forearm,_forearm_start)
	hide();queue_free()
