import bpy,math,json,os
from mathutils import Vector
from pathlib import Path
root=Path(bpy.data.filepath).parent
meta=json.loads((root/"facility_metadata.json").read_text())
scene=bpy.context.scene
scene.render.engine="CYCLES";scene.cycles.samples=64;scene.cycles.use_denoising=False
scene.view_settings.view_transform="AgX";scene.render.image_settings.file_format="PNG";scene.render.resolution_percentage=100
scene.world.use_nodes=True;bg=scene.world.node_tree.nodes["Background"];bg.inputs[0].default_value=(.44,.51,.61,1);bg.inputs[1].default_value=.45
def aim(obj,point):obj.rotation_euler=(Vector(point)-obj.location).to_track_quat('-Z','Y').to_euler()
def area(name,loc,target,power,size,color=(1,.95,.85)):
 bpy.ops.object.light_add(type='AREA',location=loc);o=bpy.context.object;o.name=name;o.data.energy=power;o.data.size=size;o.data.color=color;aim(o,target)
bpy.ops.mesh.primitive_plane_add(size=200,location=(0,0,-.025));ground=bpy.context.object
m=bpy.data.materials.new("Exterior preview ground");m.use_nodes=True;m.node_tree.nodes.get("Principled BSDF").inputs["Base Color"].default_value=(.14,.20,.14,1);m.node_tree.nodes.get("Principled BSDF").inputs["Roughness"].default_value=.92;ground.data.materials.append(m)
bpy.ops.object.light_add(type="SUN",location=(10,-18,30));sun=bpy.context.object;sun.data.energy=2.2;sun.data.angle=.14;aim(sun,(0,0,0))
small=meta["parent_visual_id"]=="BLD-000049"
area("Soft exterior fill",(0,-6,6) if small else (0,-14,15),(0,0,1.4 if small else 2.5),160 if small else 1200,4 if small else 8)
for name,pt in meta["rooms"].items():area("Interior preview fill "+name,(pt[0],pt[1],1.60 if small else 2.91),(pt[0],pt[1],0),20 if small else 120,.60 if small else 1.4,(.96,.98,1))
for y in (() if small else (-2.0,0,2.0)):area("Corridor preview light",(0,y,2.91),(0,y,0),50,.6,(.86,.94,1))
bpy.ops.object.camera_add();cam=bpy.context.object;scene.camera=cam
scene.render.resolution_x=960;scene.render.resolution_y=720
# Representative functional walkthrough plus full cutaway. Every room has a
# stored camera and verified route; renders keep the batch bounded.
highlights={"BLD-006756":["Exterior","OutpatientExam","ResearchLab","Cutaway"],"BLD-003026":["Exterior","Classroom","DormitoryWest","Cutaway"],"PBL-000024":["Exterior","ProcessHall","WashRoom","Cutaway"],"PBL-000110":["Exterior","Seedlings","PottingBench","Cutaway"]}
highlights.update({"BLD-000820":["Exterior","Reception","Observation","Cutaway"],"BLD-003031":["Exterior","PracticeClassroom","LearningLibrary","Cutaway"],"BLD-000923":["Exterior","PlantTrialRoom","SeedArchive","Cutaway"]})
highlights.update({"BLD-000027":["Exterior","StorageAisle","Loading","Cutaway"],"PBL-000046":["Exterior","AppliedClassroom","MechanicalWorkshop","Cutaway"],"PBL-000062":["Exterior","AnimalExam","EcologySampleRoom","Cutaway"]})
highlights.update({"BLD-000811":["Exterior","Consultation","HerbPreparation","Cutaway"],"BLD-000881":["Exterior","ReadingClassroom","LibraryReadingRoom","Cutaway"],"PBL-000109":["Exterior","CropBeds","Staging","Cutaway"]})
highlights.update({"BLD-000049":["Exterior","Sorting","Packing","Cutaway"],"BLD-000818":["Exterior","Waiting","Exam","Cutaway"],"BLD-000884":["Exterior","Workshop","Classroom","Cutaway"]})
selected=[c for c in meta["camera_presets"] if c["name"] in highlights[meta["parent_visual_id"]]]
only=os.environ.get("FACILITY_RENDER_ONLY")
if only:selected=[c for c in selected if c["name"]==only]
assert selected
for c in selected:
 cam.location=c["position"];aim(cam,c["target"]);cam.data.type="PERSP";cam.data.lens=42 if c["name"]=="Exterior" else 26
 if c.get("cutaway"):
  for o in bpy.data.objects:
   if o.get("zone") in ("Roof","UpperEnvelope") or "fixture" in o.name.lower() or "ceiling light" in o.name.lower() or "ceiling air vent" in o.name.lower():o.hide_render=True
  cam.data.type="ORTHO";cam.data.ortho_scale=max(meta["existing_nominal_footprint_m"])*1.16
 scene.render.filepath=str(root/(c["name"]+".png"));bpy.ops.render.render(write_still=True)
print("FACILITY_RENDERS",meta["first_person_variant_id"],len(selected),flush=True)
