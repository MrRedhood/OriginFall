"""Apply verified CC0 photogrammetry PBR surfaces to the isolated facility masters."""
import bpy,math,json,hashlib
from pathlib import Path
from PIL import Image
import numpy as np
ROOT=Path(__file__).resolve().parent
source=ROOT/"pbr_source"
manifest=json.loads((ROOT/"selective_pbr_source_manifest.json").read_text())
records={(x["asset_id"],x["role"]):x for x in manifest["records"]}
OUT=Path(bpy.data.filepath).parent/"pbr_materials";OUT.mkdir(exist_ok=True)
# source dimensions from Poly Haven asset metadata (meters for a seamless tile).
# Palette tint preserves building identity. Maps remain original photographic detail.
MAPPING={
 "Desert adobe plaster":("white_plaster_rough_01",2.0,(178,122,77),.76),
 "Weathered lime roof render":("white_plaster_rough_01",2.0,(191,179,151),.62),
 "Granite exterior masonry":("granite_wall",2.1,(120,120,113),.90),
 "Bamboo woven green exterior":("bamboo_wall_02",1.5,(91,117,60),.68),
 "Weathered bamboo culm":("bamboo_wall_02",1.0,(130,129,67),.42),
 "Ancient earthen brick and mortar":("sandstone_brick_wall_01",2.0,(163,116,81),.82),
 "Ancient fired clay roof tile":("clay_roof_tiles",4.0,(131,76,50),.80),
 "Granary rough sandstone plinth":("sandstone_brick_wall_01",2.0,(131,112,86),.68),
 "Technical institute warm brick":("sandstone_brick_wall_01",2.0,(148,83,65),.80),
 "Soil":("farm_soil",2.0,(114,92,58),.80),

 "Warm gypsum painted wall":("white_plaster_rough_01",1.0,(211,218,213),.48),
 "Exterior mineral stucco":("white_plaster_rough_01",1.0,(184,190,188),.80),
 "Hospital terrazzo tile":("concrete_tiles",1.85,(159,173,170),.65),
 "Warm chalk-painted classroom walls":("white_plaster_rough_01",1.0,(217,204,175),.55),
 "School weathered cream plaster":("white_plaster_rough_01",1.0,(201,168,125),.75),
 "Off-white university plaster":("white_plaster_rough_01",1.0,(211,209,198),.48),
 "Warm campus brick":("sandstone_brick_wall_01",2.0,(145,85,66),.82),
 "Oak laminate":("oak_wood_planks",1.2,(146,113,76),.55),
 "Natural structural timber":("wood_plank_wall",1.0,(118,83,54),.76),
 "Weathered barn boards":("wood_plank_wall",1.0,(123,81,52),.90),
 "Sealed concrete":("smooth_concrete_floor",2.0,(132,138,138),.66),
 "Red clay school roof":("clay_roof_tiles",4.0,(132,72,48),.80),
}
def exact(asset,role):
 r=records[(asset,role)];p=source/r["file"]
 assert p.is_file() and hashlib.sha256(p.read_bytes()).hexdigest()==r["sha256"],(asset,role)
 return p
used=[]
for m in bpy.data.materials:
 if m.name not in MAPPING or m.users==0:continue
 asset,meters,palette,strength=MAPPING[m.name]
 if m.get("pbr_applied"):continue
 nt=m.node_tree;bsdf=nt.nodes.get("Principled BSDF")
 tag=m.name.lower().replace(" ","_").replace("-","_")
 src=Image.open(exact(asset,"diffuse")).convert("RGB");arr=np.asarray(src,dtype=np.float32)
 lum=np.mean(arr,axis=2);med=max(1,float(np.median(lum)))
 # Preserve photographic chroma/texture with calibrated material-specific tint.
 ratio=np.clip(np.asarray(palette,dtype=np.float32)/np.maximum(np.median(arr,axis=(0,1)),1),.35,2.8)
 tinted=np.clip(arr*ratio[None,None,:],0,255)
 # Interior paint is clean maintained, not the weathered raw plaster scan.
 # Keep its photographic micro-normal/roughness, but attenuate visible stains.
 if m.name in ("Warm gypsum painted wall","Warm chalk-painted classroom walls","Hospital terrazzo tile","Exterior mineral stucco","Off-white university plaster"):
  strength_color=.26 if "wall" in m.name.lower() else .38 if m.name in ("Exterior mineral stucco","Off-white university plaster") else .66
  tinted=tinted*strength_color+np.asarray(palette,dtype=np.float32)[None,None,:]*(1-strength_color)
 if m.name=="Ancient earthen brick and mortar":
  # Warm the source's bright mineral courses into plausible earth/mortar;
  # retain photographic brick-grain detail, avoid modern stark white bands.
  chroma=arr.max(2)-arr.min(2);luma=arr.mean(2)
  wmask=np.clip((luma-138)/83,0,1)*np.clip((52-chroma)/32,0,1)*.64
  tinted=tinted*(1-wmask[:,:,None])+np.array([157,137,108],np.float32)[None,None,:]*wmask[:,:,None]
 rgb=tinted.astype(np.uint8)
 dest=OUT/(tag+"_PBR_diffuse.jpg");Image.fromarray(rgb).save(dest,quality=95,subsampling=0)
 for sock in ("Base Color","Normal","Roughness"):
  for link in list(bsdf.inputs[sock].links):nt.links.remove(link)
 def image_node(p,role,colorspace):
  n=nt.nodes.new("ShaderNodeTexImage");n.name="Verified PBR "+role;n.label=n.name;n.image=bpy.data.images.load(str(p),check_existing=True);n.image.colorspace_settings.name=colorspace;n.extension="REPEAT";return n
 n=image_node(dest,"albedo","sRGB");nt.links.new(n.outputs["Color"],bsdf.inputs["Base Color"])
 nm=image_node(exact(asset,"normal"),"normal","Non-Color");normal=nt.nodes.new("ShaderNodeNormalMap");normal.inputs["Strength"].default_value=strength*.50 if "painted wall" in m.name.lower() or "classroom walls" in m.name.lower() or m.name=="Exterior mineral stucco" else strength;nt.links.new(nm.outputs["Color"],normal.inputs["Color"]);nt.links.new(normal.outputs["Normal"],bsdf.inputs["Normal"])
 rough=image_node(exact(asset,"roughness"),"roughness","Non-Color");nt.links.new(rough.outputs["Color"],bsdf.inputs["Roughness"])
 # Geometry builders assign 0.85 UV repeats per meter. Apply actual tile size.
 scale=(1/meters)/.85
 for ob in bpy.context.scene.objects:
  if ob.type!="MESH" or not ob.data.uv_layers.active:continue
  for poly in ob.data.polygons:
   if poly.material_index>=len(ob.data.materials) or ob.data.materials[poly.material_index]!=m:continue
   for i in poly.loop_indices:ob.data.uv_layers.active.data[i].uv*=scale
 m["pbr_applied"]=True;m["pbr_source"]="https://polyhaven.com/a/"+asset;m["tile_size_m"]=meters
 used.append({"material":m.name,"source":asset,"tile_m":meters})
# Drop any disconnected old procedural diffusion image nodes to keep packed sources lean.
for m in bpy.data.materials:
 if not m.get("pbr_applied"):continue
 for n in list(m.node_tree.nodes):
  if n.type=="TEX_IMAGE" and not n.name.startswith("Verified PBR "):m.node_tree.nodes.remove(n)
for img in list(bpy.data.images):
 if img.users==0 and img.name!="Render Result":bpy.data.images.remove(img)
bpy.context.preferences.filepaths.save_version=0;bpy.ops.file.pack_all();bpy.ops.wm.save_as_mainfile(filepath=bpy.data.filepath,compress=True)
(OUT.parent/"facility_pbr_receipt.json").write_text(json.dumps({"id":Path(bpy.data.filepath).stem,"license":"CC0-1.0","provider":"Poly Haven","materials":used},indent=2)+"\n")
print("FACILITY_PBR",Path(bpy.data.filepath).stem,len(used),flush=True)
