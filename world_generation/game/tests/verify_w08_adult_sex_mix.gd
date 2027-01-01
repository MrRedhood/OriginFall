extends SceneTree
const Managed=preload("res://game/scripts/managed_livestock.gd")
class Life:
	var entities:Dictionary={}
func expect(condition:bool,label:String)->void:
	if not condition:
		push_error(label)
		quit(1)
		assert(condition)
func _initialize()->void:
	var owner=Managed.new()
	var record:Dictionary={"id":"pen","definition_id":"PBL-000104","plot_width":20,"plot_depth":10,"status":"complete","condition":10000}
	var life=Life.new()
	for row in [["c1","cattle","male","adult","live_birth",true],["c2","cattle","female","adult","live_birth",true],["c3","cattle","female","juvenile","live_birth",true],["c4","cattle","female","elder","live_birth",true],["c5","cattle","male","adult","live_birth",false],["s1","sheep","male","adult","live_birth",true],["s2","sheep","female","juvenile","live_birth",true],["e1","emu","female","juvenile","egg_incubation",true],["m1","mule","female","adult","sterile",true]]:
		var receipt:String="stray:SEED:"+row[0]
		expect(owner.assign(record,row[1],receipt),"actual owner admits each compatible fixture")
		var actor={"id":row[0],"owner":receipt,"species_key":row[1],"sex":row[2],"life_stage":row[3],"alive":row[5],"lifecycle":{"mode":row[4],"gestation":{},"pending_birth":{}},"hunger":0,"thirst":0,"health":1000}
		life.entities[row[0]]=actor
		owner.add_actor(actor)
	var before:Dictionary=owner.snapshot()
	var views:Dictionary=owner.view(record,life)
	expect(views.adult_sex_mix=={"cattle":{"male":1,"female":1},"sheep":{"male":1,"female":0},"emu":{"male":0,"female":0}},"adult sex composition exact by species; juvenile, old, dead and sterile excluded")
	views.adult_sex_mix.cattle.male=777
	expect(owner.view(record,life).adult_sex_mix.cattle.male==1,"returned census is detached")
	expect(owner.snapshot()==before,"no save schema or receipt change")
	var empty:Dictionary=record.duplicate()
	empty.id="empty"
	expect(owner.view(empty,life).adult_sex_mix.is_empty(),"empty pen truthful")
	print("W08_ADULT_SEX_MIX checks=13 failures=0")
	quit()
