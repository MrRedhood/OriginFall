extends SceneTree
const Budget=preload("res://game/scripts/citizen_render_budget.gd")
const Resolver=preload("res://game/scripts/citizen_appearance_resolver.gd")
var checks:=0
var failures:=0
func ck(ok:bool,message:String)->void:
	checks+=1
	if not ok:failures+=1;push_error(message)
func _initialize()->void:
	var records:Array=[]
	for i in 100:records.append({"entity_id":"id%03d"%i,"position_m":Vector3(float(i%10),0,float(i/10))})
	for q in 3:
		var selected:=Budget.choose(records,Vector3.ZERO,q,"id099")
		ck(selected.ok and selected.rows.size()==100,"bounded selection retains identities")
		ck(selected.actors<=Budget.MAX_VISIBLE[q] and selected.close<=Budget.MAX_CLOSE[q] and selected.worst_case_triangles<=Budget.TRIANGLE_BUDGET[q],"mobile budgets hard capped")
		ck(selected.rows[0].entity_id=="id099" and selected.rows[0].tier=="R0","close inspected citizen prioritized")
		var reverse:=records.duplicate();reverse.reverse()
		ck(Budget.choose(reverse,Vector3.ZERO,q,"id099")==selected,"selection stable independent of page order")
		var met:=Budget.choose(records,Vector3(0,50,0),q,"id099")
		ck(met.ok and met.close==0 and met.actors==Budget.MAX_VISIBLE[q],"normal strategy camera uses cheap LODs")
		var far:=Budget.choose(records,Vector3(0,500,0),q)
		ck(far.ok and far.actors==0 and far.worst_case_triangles==0,"far view markers only")
		for row in far.rows:ck(row.tier=="marker","far identity retained, no mesh")
	var malformed:=records.duplicate(true);malformed[0].position_m=Vector3(INF,0,0)
	ck(not Budget.choose(malformed,Vector3.ZERO,0).ok,"invalid coordinates")
	malformed=records.duplicate(true);malformed[0].entity_id=malformed[1].entity_id
	ck(not Budget.choose(malformed,Vector3.ZERO,0).ok,"duplicate entities")
	malformed=records.duplicate();malformed.append(records[0])
	ck(not Budget.choose(malformed,Vector3.ZERO,0).ok,"oversized page")
	ck(Resolver.triangle_limit("R0")==10000 and Resolver.triangle_limit("R1")==1000,"high/normal mesh declared caps")
	print("CITIZEN RENDER BUDGET checks=",checks," failures=",failures)
	quit(1 if failures else 0)
