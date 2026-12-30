extends RefCounted
## Compact representative tree silhouettes. These are generated canopy
## proxies for the exact authored fruit species, not archived model loads.
## This renderer owns no growth, stock, crop or lifecycle state.
const Orchards=preload("res://game/scripts/city_orchards.gd")
const FORMS={
 "PLT-000118":[4.0,1.9,Color("#72864b")],"PLT-000119":[5.0,2.0,Color("#5e7848")],
 "PLT-000120":[4.2,1.8,Color("#828449")],"PLT-000121":[6.0,2.4,Color("#537547")],
 "PLT-000125":[4.2,1.9,Color("#416b3c")],"PLT-000126":[4.0,1.6,Color("#5a7b3f")],
 "PLT-000127":[3.4,1.5,Color("#65854b")],"PLT-000129":[3.2,1.5,Color("#708546")],
 "PLT-000130":[7.0,3.2,Color("#456c3c")],
 "PLT-000116":[5.0,2.3,Color("#72934a")],"PLT-000117":[5.8,2.0,Color("#71834c")],
 "PLT-000122":[4.6,2.3,Color("#8c9a79")],"PLT-000206":[6.1,2.6,Color("#486a3c")],
 "CRP-000175":[4.7,2.2,Color("#69894c")],"CRP-000176":[4.2,1.9,Color("#7e904a")],
 "CRP-000183":[7.5,2.8,Color("#3f7b42")],"PLT-000132":[4.1,1.9,Color("#526d35")],"PLT-000133":[2.4,1.0,Color("#5c783e")]
}
static var _cache:Dictionary={}
static func _triangle(st:SurfaceTool,a:Vector3,b:Vector3,c:Vector3,color:Color)->void:
 st.set_color(color);st.add_vertex(a);st.add_vertex(b);st.add_vertex(c)
static func _trunk(st:SurfaceTool,height:float,radius:float)->void:
 var color:=Color("#775737")
 for i in 8:
  var a:=float(i)*TAU/8;var b:=float(i+1)*TAU/8
  var p:=Vector3(cos(a)*radius,0,sin(a)*radius);var q:=Vector3(cos(b)*radius,0,sin(b)*radius)
  var r:=Vector3(cos(b)*radius*.6,height,sin(b)*radius*.6);var t:=Vector3(cos(a)*radius*.6,height,sin(a)*radius*.6)
  _triangle(st,p,q,r,color);_triangle(st,p,r,t,color)
  _triangle(st,Vector3.ZERO,q,p,color);_triangle(st,Vector3.UP*height,t,r,color)
static func _canopy(st:SurfaceTool,center:Vector3,radius:float,height:float,color:Color)->void:
 var rings:Array=[]
 for j in 3:
  var y:=(-.55+.55*float(j))*height
  var scale:=1.0 if j==1 else .73
  var verts:Array[Vector3]=[]
  for i in 8:
   var a:=float(i)*TAU/8+float(j)*.16
   verts.append(center+Vector3(cos(a)*radius*scale,y,sin(a)*radius*scale))
  rings.append(verts)
 for i in 8:
  var n:=(i+1)%8
  _triangle(st,center-Vector3.UP*height,rings[0][n],rings[0][i],color.darkened(.09))
  _triangle(st,center+Vector3.UP*height,rings[2][i],rings[2][n],color.lightened(.06))
  for j in 2:
   _triangle(st,rings[j][i],rings[j][n],rings[j+1][n],color)
   _triangle(st,rings[j][i],rings[j+1][n],rings[j+1][i],color)
static func mesh(asset:String)->ArrayMesh:
 if not Orchards.is_orchard_asset(asset) or not FORMS.has(asset):return null
 if _cache.has(asset):return _cache[asset]
 var d:Array=FORMS[asset];var h:float=d[0];var r:float=d[1];var c:Color=d[2]
 var st:=SurfaceTool.new();st.begin(Mesh.PRIMITIVE_TRIANGLES)
 _trunk(st,h*.69,maxf(.08,h*.035))
 if asset=="CRP-000183":
  for i in 10:
   var a:=float(i)*TAU/10.0;var axis:=Vector3(cos(a),0,sin(a));var side:=Vector3(-sin(a),0,cos(a))
   var origin:=Vector3.UP*h*.69;var mid:=origin+axis*r*.52+Vector3.UP*h*.13;var tip:=origin+axis*r-Vector3.UP*h*.08
   _triangle(st,origin,mid+side*r*.14,mid-side*r*.14,c)
   _triangle(st,tip,mid-side*r*.14,mid+side*r*.14,c.lightened(.05))
 else:
  _canopy(st,Vector3(0,h*.66,0),r*.82,h*.28,c)
  _canopy(st,Vector3(-r*.46,h*.56,r*.22),r*.55,h*.21,c.darkened(.045))
  _canopy(st,Vector3(r*.46,h*.61,-r*.17),r*.60,h*.22,c.lightened(.03))
 st.generate_normals()
 var mat:=StandardMaterial3D.new();mat.vertex_color_use_as_albedo=true;mat.roughness=1.0;mat.cull_mode=BaseMaterial3D.CULL_DISABLED
 st.set_material(mat);var result:=st.commit();_cache[asset]=result;return result
