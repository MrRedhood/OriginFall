class_name OriginFallCultivationProjection
extends Node3D
## Render-only local view: maximum 24 active plots, one reused species mesh.
## A label identifies the planted site until germination or when art is absent.
## No stock, simulation, calendar, or growth authority is owned here.
const MAX_VISIBLE:=24
const GERMINATION_DAYS:=21
const MATURITY_DAYS:=730
var visible_plots:Dictionary={}

func clear_view()->void:
	for node in visible_plots.values():
		if is_instance_valid(node):node.queue_free()
	visible_plots.clear()

func refresh(world,rows:Array,day:int,mesh_provider:Callable)->void:
	var expected:Dictionary={}
	var mature_mesh:Mesh=null
	var requested:=false
	for row in rows:
		if expected.size()>=MAX_VISIBLE:break
		if row.get("state") not in ["growing","ready"]:continue
		var id:String=row.id
		expected[id]=true
		var node:Node3D=visible_plots.get(id)
		if not is_instance_valid(node):
			node=Node3D.new()
			add_child(node)
			var xy:Array=world.local_xy(float(row.lat),float(row.lon))
			var sample:Dictionary=world.sample(float(row.lat),float(row.lon),180+day)
			node.position=Vector3(xy[0],float(sample.height)-world.anchor_height,xy[1])
			var art:=MeshInstance3D.new()
			art.name="SpeciesArt";node.add_child(art)
			var label:=Label3D.new();label.name="PlotLabel"
			label.billboard=BaseMaterial3D.BILLBOARD_ENABLED
			label.pixel_size=.065;label.font_size=28
			label.modulate=Color("#ddf2a7");label.outline_size=8
			node.add_child(label)
			visible_plots[id]=node
		var art:=node.get_node("SpeciesArt") as MeshInstance3D
		var label:=node.get_node("PlotLabel") as Label3D
		var age:=clampi(day-int(row.planted_day),0,MATURITY_DAYS)
		if age>=GERMINATION_DAYS:
			if art.mesh==null and mesh_provider.is_valid():
				if not requested:
					requested=true;mature_mesh=mesh_provider.call()
				art.mesh=mature_mesh
			if art.mesh!=null:
				# Actual species geometry, child scale derived from simulated age.
				var factor:=lerpf(.12,1.0,float(age-GERMINATION_DAYS)/float(MATURITY_DAYS-GERMINATION_DAYS))
				art.scale=Vector3.ONE*factor
				label.position.y=maxf(1.0,art.mesh.get_aabb().size.y*factor+.45)
			else:label.position.y=1.0
		else:label.position.y=1.0
		label.text="%s • %s"%[id,"Hazel harvest ready" if row.state=="ready" else "%d days to first crop"%int(row.days_remaining)]
	for id in visible_plots.keys():
		if not expected.has(id):
			visible_plots[id].queue_free();visible_plots.erase(id)
