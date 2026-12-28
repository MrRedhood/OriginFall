extends SceneTree
const World=preload("res://planet_world.gd")
const Ecology=preload("res://game/scripts/animal_ecology.gd")
var checks:=0
var failures:=0
func ck(ok:bool,why:String)->void:
 checks+=1
 if not ok:failures+=1;push_error(why)
func _initialize()->void:
 var w=World.new()
 if not w.load_atlas():quit(1);return
 var e=Ecology.new()
 if not e.initialize(w,null,null,true):quit(1);return
 var origin:Array=[]
 for i in range(w.environment.provinces.size()):
  if w.environment.provinces[i]!=4:continue
  var p:Array=w.center(Vector2i(i%World.WIDTH,i/World.WIDTH))
  if "FAU-000003" in e.native_candidates(p[0],p[1]):origin=p;break
 if origin.is_empty():quit(1);return
 var herd:Array=e.admit_managed("actual-herd","PAN-000026",origin[0],origin[1],2,17)
 ck(herd.size()==2,"Genuine bounded herd admission")
 if herd.size()!=2:quit(1);return
 var original:=e.snapshot();var hash:=e.state_hash()
 ck(e.admit_managed("actual-herd","PAN-000026",origin[0],origin[1],1,17).is_empty(),"Duplicate receipt denied")
 ck(e.admit_managed("negative","PAN-000026",origin[0],origin[1],1,-1).is_empty(),"Negative feed denied")
 ck(e.admit_managed("x".repeat(257),"PAN-000026",origin[0],origin[1],1,1).is_empty(),"Oversize receipt denied")
 ck(e.admit_managed("é".repeat(129),"PAN-000026",origin[0],origin[1],1,1).is_empty(),"UTF8 bound not only character count")
 ck(e.admit_managed("geo","PAN-000026",NAN,origin[1],1,1).is_empty(),"Invalid admission geography denied")
 ck(e.admit_managed("overflow","PAN-000026",origin[0],origin[1],1,Ecology.MAX_MANAGED_VALUE+1).is_empty(),"Non-exact JSON-safe feed denied")
 ck(e.state_hash()==hash,"Rejected admissions have no changes")
 var target=Ecology.new();ck(target.initialize(w,null,null,true) and target.restore(original),"Valid existing receipt restores")
 ck(target.state_hash()==hash,"Exact source and ownership hash")
 # Every invalid snapshot is rejected before changing the live owner.
 var bad:Array=[]
 for v in [-7,0.5,"17",true,NAN,Ecology.MAX_MANAGED_VALUE+1]:
  var x=original.duplicate(true);x.managed_feed["actual-herd"]=v;bad.append(x)
 var missing=original.duplicate(true);missing.managed_feed.erase("actual-herd");bad.append(missing)
 var orphan=original.duplicate(true);orphan.managed_feed["not-admitted"]=10;bad.append(orphan)
 var false_receipt=original.duplicate(true);false_receipt.managed_receipts["actual-herd"]=false;bad.append(false_receipt)
 var wrong_receipt=original.duplicate(true);wrong_receipt.managed_receipts=[];bad.append(wrong_receipt)
 var wrong_stock=original.duplicate(true);wrong_stock.managed_feed=[];bad.append(wrong_stock)
 var missing_counter=original.duplicate(true);missing_counter.erase("managed_counter");bad.append(missing_counter)
 var fake_counter=original.duplicate(true);fake_counter.managed_counter=0;bad.append(fake_counter)
 var wild_owner=original.duplicate(true);wild_owner.entities[herd[0]].owner="not-admitted";bad.append(wild_owner)
 var invalid_home=original.duplicate(true);invalid_home.entities[herd[0]].home_lat=PI;invalid_home.erase("precision");bad.append(invalid_home)
 var invalid_lon=original.duplicate(true);invalid_lon.entities[herd[0]].home_lon="bad";invalid_lon.erase("precision");bad.append(invalid_lon)
 for i in bad.size():
  ck(not target.restore(bad[i]),"Invalid ledger/home case %d refused"%i)
  ck(target.state_hash()==hash,"Atomic receipt rejection %d"%i)
 var legacy=original.duplicate(true);legacy.erase("precision")
 ck(target.restore(legacy),"Legacy receipt without precision remains supported")
 ck(target.managed_feed["actual-herd"]==17,"Legacy ration preserved")
 var cow:Dictionary=target.entities[herd[0]];cow.hunger=800
 ck(target._feed(cow,target.profiles[cow.species_id],[]),"Finite accepted feed works")
 ck(target.managed_feed["actual-herd"]<17 and target.managed_feed["actual-herd"]>=0,"Actual conserved consumption")
 var saved:=target.snapshot();var resumed=Ecology.new()
 ck(resumed.initialize(w,null,null,true) and resumed.restore(saved) and resumed.state_hash()==target.state_hash(),"Exact changed finite-ledger restart")
 print("MANAGED_LEDGER_INTEGRITY checks=",checks," failures=",failures)
 quit(1 if failures else 0)
