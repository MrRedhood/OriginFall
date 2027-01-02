extends BoneAttachment3D
## Local render-only work pose. A real named construction shift is the sole
## caller. Attach original two-piece low-poly tools to the imported right hand.
## Never changes inventory, assignment, production, animation source or saves.
var action:=""
var _rig:Skeleton3D
var _upper:=-1
var _forearm:=-1
var _upper_start:=Quaternion.IDENTITY
var _forearm_start:=Quaternion.IDENTITY
var _phase:=0.0

func _box(part_name:String,at:Vector3,size:Vector3,tint:Color)->void:
	var part:=MeshInstance3D.new();part.name=part_name
	var shape:=BoxMesh.new();shape.size=size
	var material:=StandardMaterial3D.new();material.albedo_color=tint;material.roughness=1.0
	shape.material=material;part.mesh=shape;part.position=at
	part.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(part)

func attach(actor:Node3D,kind:String)->bool:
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
	action=kind;bone_name=rig.get_bone_name(hand);name="ConstructionWorkProp"
	rig.add_child(self)
	if kind=="collect":
		_box("OwnedMaterialBundle",Vector3(0,.075,0),Vector3(.23,.18,.17),Color("#aa8b59"))
		_box("Binding",Vector3(0,.075,0),Vector3(.04,.19,.18),Color("#d6cb9c"))
	else:
		_box("HammerHandle",Vector3(0,.12,0),Vector3(.035,.22,.035),Color("#98794c"))
		_box("HammerHead",Vector3(0,.225,0),Vector3(.14,.07,.07),Color("#9a9c95"))
		var player:=actor.get_node_or_null("CitizenMotion") as AnimationPlayer
		# Stop the real actor-local idle clip while the verified hammer shift
		# has its own bounded, deterministic upper/forearm pose.
		if player!=null:player.stop(true)
		pose(0.0)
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
