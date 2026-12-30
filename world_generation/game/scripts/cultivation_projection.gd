class_name OriginFallCultivationProjection
extends Node3D
## Render-only local view: maximum 24 active plots, shared exact species meshes.
## A label identifies the planted site until germination or when art is absent.
## No stock, simulation, calendar, or growth authority is owned here.
const OrchardVisuals=preload("res://game/scripts/city_orchard_visuals.gd")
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
	var requested:Dictionary={}
	for row in rows:
		if expected.size()>=MAX_VISIBLE:break
		if row.get("state") not in (["growing","ready","season_wait","orchard_rest"] if row.get("orchard",false) else ["growing","ready"]):continue
		var id:String=row.id
		expected[id]=true
		var node:Node3D=visible_plots.get(id)
		if not is_instance_valid(node):
			node=Node3D.new()
			add_child(node)
			var xy:Array=world.local_xy(float(row.lat),float(row.lon))
			var sample:Dictionary=world.sample(float(row.lat),float(row.lon),180+day)
			node.position=Vector3(xy[0],float(sample.height)-world.anchor_height,xy[1])
			node.set_meta("ground_height",float(sample.height))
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
		var asset:String=row.get("asset","PLT-000027")
		var required:=int(row.get("required_days",MATURITY_DAYS));var germ:=int(row.get("germination_days",GERMINATION_DAYS))
		var age:=clampi(int(row.get("growth_days",day-int(row.planted_day))),0,required)
		if age>=germ:
			var progress:=float(age-germ)/float(required-germ)
			if row.get("orchard",false):
				art.mesh=OrchardVisuals.mesh(asset)
				art.scale=Vector3.ONE*lerpf(.07,1.0,progress)
				var local:Array=world.local_xy(float(row.lat),float(row.lon))
				node.position=Vector3(local[0],float(node.get_meta("ground_height",world.anchor_height))-world.anchor_height,local[1])
			elif asset=="PLT-000027":
				if art.mesh==null and mesh_provider.is_valid():
					if not requested.has(asset):requested[asset]=mesh_provider.call()
					art.mesh=requested[asset]
				if art.mesh!=null:art.scale=Vector3.ONE*lerpf(.12,1.0,progress)
			else:
				var stage:="seedling" if progress<.45 else "R1"
				var key:=asset+"_"+stage
				if mesh_provider.is_valid():
					if not requested.has(key):requested[key]=mesh_provider.call(asset,stage)
					if requested[key]!=null:
						art.mesh=requested[key]
						if stage=="seedling":art.scale=Vector3.ONE*lerpf(.45,1.0,progress/.45)
						else:
							var seed_key:=asset+"_seedling"
							if not requested.has(seed_key):requested[seed_key]=mesh_provider.call(asset,"seedling")
							var seed_mesh:Mesh=requested[seed_key]
							var start:=clampf(seed_mesh.get_aabb().size.y/maxf(.01,art.mesh.get_aabb().size.y),.03,1.0) if seed_mesh!=null else .4
							art.scale=Vector3.ONE*lerpf(start,1.0,(progress-.45)/.55)
			if art.mesh!=null:label.position.y=maxf(1.0,art.mesh.get_aabb().size.y*art.scale.y+.45)
			else:label.position.y=1.0
		else:
			art.mesh=null;label.position.y=1.0
		label.text="%s • %s"%[id,str(row.get("name","Hazel"))+" harvest ready" if row.state=="ready" else "%d %sdays to first crop"%[int(row.days_remaining),"suitable " if row.has("asset") else ""]]
		if row.get("orchard",false) and int(row.mature_day)>=0:
			label.text="%s • %s"%[str(row.name),"fruit ready" if row.state=="ready" else "season harvested" if row.state=="orchard_rest" else "%d/%d fruit days"%[int(row.fruit_days),int(row.fruit_required)]]
	for id in visible_plots.keys():
		if not expected.has(id):
			visible_plots[id].queue_free();visible_plots.erase(id)
