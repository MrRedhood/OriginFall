extends SceneTree
## Exact historical geography and additive source identity regression.
## Timings report host-only bounded source discovery sweeps, not Android frame rate.
const W=preload("res://game/scripts/virtual_world.gd")
const L=preload("res://game/scripts/loose_sources.gd")
const O=L.MineralOutcrop.Ore
const WorkerQA=preload("res://game/tests/verify_ore_weathering_workers.gd")
var checks:=0
var failures:=0
func ck(ok:bool,label:String):
 checks+=1
 if not ok:failures+=1;printerr("FAIL ",label)
func _initialize():call_deferred("run")
func run():
 var w=W.new();w.configure_virtual(20261230,1500000,7,15)
 var cells:Dictionary={}
 for i in 5:
  for z in range(120000,1400000,60000):
   var mid:float=(float(i)+.5)*float(w.side_length_m)/5.0
   var bank:float=mid+sin(float(z)*.000047+w.terrain.phase+i)*14500.0+sin(float(z)*.00011+w.terrain.phase*.7+i*2.0)*2500.0
   for dz in [-64,0,64]:
    for dx in range(-160,161,16):
     var p:Array=w.from_global_meters(bank+dx,float(z+dz));var ij:=L.source_indices(w,p[0],p[1])
     cells[str(ij)]=ij
 # Also verify the actual source-worker cells and surrounding bounded local
 # neighborhoods for every supported ore, not just river transect.
 for id in WorkerQA.ORE_SITES:
  var co:Array=WorkerQA.ORE_SITES[id]
  ck(O.RESOURCES.has(id),"Only admitted exact resource "+id)
  for dz in range(-4,5):
   for dx in range(-4,5):
    var ij:=[co[0]+dz,co[1]+dx];cells[str(ij)]=ij
 var prior:Dictionary={};var new_rows:Dictionary={};var by_id:Dictionary={}
 var prior_us:=0
 var new_us:=0
 for key in cells:
  var co:Array=cells[key]
  var start:=Time.get_ticks_usec()
  var d:=L.geographic_source(w,co[0],co[1],true,true,false,false)
  prior_us+=Time.get_ticks_usec()-start
  if not d.is_empty():prior[key]=d
 for key in cells:
  var co:Array=cells[key]
  var start:=Time.get_ticks_usec()
  var actual:=L.geographic_source(w,co[0],co[1],true,true,true,false)
  new_us+=Time.get_ticks_usec()-start
  if prior.has(key):
   ck(actual==prior[key],"Every previous physical identity and capacity unchanged "+key);continue
  if actual.is_empty():continue
  ck(O.is_ore(actual) and actual.interval==0 and int(actual.capacity) in range(8,13),"Only distinct finite additive ore "+key)
  ck(L.earlier_ore_witness(w,co[0],co[1],actual.lat,actual.lon,O.PRECURSOR[actual.resource_id]),"Actual previous physical geography witness "+key)
  new_rows[key]=actual
  by_id[actual.resource_id]=int(by_id.get(actual.resource_id,0))+1
 ck(WorkerQA.ORE_SITES.size()==O.RESOURCES.size() and O.RESOURCES.all(func(id):return by_id.has(id)),"Every source exact previously empty geography identity witnessed")
 var prior_hash:=JSON.stringify(prior,"",true,true).sha256_text()
 var ore_hash:=JSON.stringify(new_rows,"",true,true).sha256_text()
 ck(cells.size()==4272 and prior.size()==2344 and new_rows.size()==52 and prior_hash=="06a64cc352982881b28a80f4b1d360b2ba0f8df967ac12a97d9f7ab230497f46" and ore_hash=="754f3d743908470a0212db9414df19ad56ac7c195f671311158cf7a381dea424","Pinned exact historic and independently additive ore geography hashes")
 print("ORE_GEOGRAPHY_QA checks=",checks," failures=",failures," cells=",cells.size()," prior=",prior.size()," added=",new_rows.size()," by_id=",by_id," prior_sha=",prior_hash," ore_sha=",ore_hash," host_prior_ms=",prior_us/1000.0," host_new_ms=",new_us/1000.0)
 quit(int(failures>0))
