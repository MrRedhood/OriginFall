extends SceneTree
## Synthetic capacity/latency test only. This graph is not a gameplay
## catalog, is never attached to a session or save, and grants no knowledge.
const Research=preload("res://game/scripts/settlement_research.gd")
class EmptyEducation:
	func list_instances()->Array:return []
var checks:=0
var failures:=0
func ck(ok:bool,why:String)->void:
	checks+=1
	if not ok:failures+=1;printerr("FAIL "+why)
func _initialize()->void:call_deferred("run")
func forked_paths(owner)->void:
	# A shared short prefix, nonuniform ranks/costs, and same-rank names
	# intentionally ordered before their parents. This catches accidental
	# shared mutable preview arrays and incorrect era aggregation.
	var r:=Research.new();r.ages=["Stone Age","Neolithic","Copper Age"]
	var rows:Array=[
		["a_origin","Zulu origin",0,2,"","playable"],
		["a_common","Yankee shared",0,3,"a_origin","playable"],
		["b_leaf","Alpha branch",0,1,"a_common","playable"],
		["c_leaf","Beta branch",1,4,"a_common","playable"],
		["d_leaf","Gamma branch",2,5,"c_leaf","playable"],
		["z_reference","Reference artwork",2,2,"a_common","reference_only"]]
	for info in rows:
		var node:Dictionary=r._node(info[0],info[1],info[2],1,info[4]);node.cost=info[3];node.playability=info[5];r._tag(node,"Shared")
	r._reindex();r.earned=6
	var query:Dictionary=r.query(owner,0,1,"Shared",0,20)
	var mapped:Dictionary={}
	for row in query.nodes:mapped[row.id]=row
	var a:Dictionary=mapped.b_leaf.remaining_path;var b:Dictionary=mapped.d_leaf.remaining_path
	ck(a.total_cost==6 and a.remaining_steps==3 and a.shortfall==0 and a.era=="" and a.next_steps.map(func(n):return n.id)==["a_origin","a_common","b_leaf"],"Same-rank descendant before parent still reconstructs exact shared prefix")
	ck(b.total_cost==14 and b.remaining_steps==4 and b.shortfall==8 and b.era=="Copper Age" and b.next_steps.map(func(n):return n.id)==["a_origin","a_common","c_leaf","d_leaf"],"Later-era fork retains distinct costs and maximum required era")
	ck(mapped.a_common.remaining_path.next_steps.map(func(n):return n.id)==["a_origin","a_common"] and mapped.z_reference.remaining_path.is_empty(),"Other fork cannot mutate prefix preview; reference has no purchase path")
	var direct:=r.query(owner,0,1,"Shared",0,1,"id:d_leaf")
	ck(direct.nodes[0].remaining_path==b,"Single-row exact projection and shared memo agree on nonuniform graph")
	r.purchased["a_common"]=1
	var paid:=r.query(owner,1,1,"Shared",0,20)
	mapped.clear()
	for row in paid.nodes:mapped[row.id]=row
	ck(mapped.b_leaf.remaining_path.total_cost==1 and mapped.d_leaf.remaining_path.total_cost==9 and mapped.d_leaf.remaining_path.next_steps.map(func(n):return n.id)==["c_leaf","d_leaf"] and mapped.a_common.remaining_path.remaining_steps==0,"Owned historical predecessor clips both forks without retroactive ancestor costs")

func run()->void:
	var r:=Research.new();r.ages=["Stone Age"]
	var ids:Array[String]=[]
	for i in Research.MAX_NODES:
		var id:="b%03d_step%05d"%[i%Research.MAX_BRANCHES,i]
		var row:Dictionary=r._node(id,"Ordered %05d"%i,0,1,ids.back() if i>0 else "")
		row.playability="playable"
		r._tag(row,"All synthetic")
		r._tag(row,"Even" if i%2==0 else "Odd")
		ids.append(id)
	r._reindex();r.earned=123
	var state:=r.snapshot()
	var owner:=EmptyEducation.new()
	var before:=OS.get_static_memory_usage()
	var peak_before:=OS.get_static_memory_peak_usage()
	var started:=Time.get_ticks_usec()
	var deepest:Dictionary=r.query(owner,0,1,"All",19800,200)
	var deep_usec:=Time.get_ticks_usec()-started
	var after:=OS.get_static_memory_usage()
	var peak_after:=OS.get_static_memory_peak_usage()
	ck(deepest.catalog_valid and deepest.node_count==20000 and deepest.branch_count==500 and deepest.playable_node_count==20000 and deepest.reference_node_count==0,"Exact synthetic graph size")
	ck(deepest.nodes.size()==200 and deepest.next_offset==-1 and deepest.total==20000 and deepest.status_counts=={"all":20000,"ready":1,"locked":19999,"researched":0,"reference":0},"Exact bounded deep page and status counts")
	for i in deepest.nodes.size():
		var row:Dictionary=deepest.nodes[i];var path:Dictionary=row.remaining_path;var count:int=19801+int(i)
		ck(row.id==ids[count-1] and path.remaining_steps==count and path.total_cost==count and path.shortfall==count-123 and path.era=="" and path.omitted_steps==count-8 and path.next_steps.map(func(n):return n.id)==ids.slice(0,8),"Exact deep prerequisite path "+str(count))
		ck(row.status=="locked" and not row.ready and row.missing_prerequisite_id==ids[count-2],"Exact immediate prerequisite/locked status "+str(count))
	started=Time.get_ticks_usec()
	var exact:Dictionary=r.query(owner,0,1,"Odd",0,3,"id:"+ids.back(),"b499")
	var exact_usec:=Time.get_ticks_usec()-started
	ck(exact.total==1 and exact.nodes[0].remaining_path.total_cost==20000,"Exact ID within matching branch/category returns whole path")
	ck(r.query(owner,0,1,"Even",0,3,"id:"+ids.back(),"b499").total==0,"Exact ID cannot cross category filter")
	ck(r.query(owner,0,1,"Odd",0,3,"id:"+ids.back(),"b498").total==0,"Exact ID cannot cross branch filter")
	ck(r.query(owner,0,1,"All",0,3,"id:b499_step1999").total==0 and r.query(owner,0,1,"All",0,3,"id:").total==0,"ID search does not expose prefixes or blank IDs")
	started=Time.get_ticks_usec()
	var branch:Dictionary=r.query(owner,0,1,"Odd",20,15,"","b499",[],"locked")
	var branch_usec:=Time.get_ticks_usec()-started
	ck(branch.total==40 and branch.nodes.size()==15 and branch.next_offset==35 and branch.status_counts.locked==40 and branch.nodes[0].id==ids[10499] and branch.nodes.back().id==ids[17499],"Indexed branch/category/status intersection preserves sorted pagination")
	ck(r.query(owner,0,1,"Even",0,200,"","b499").total==0 and r.query(owner,0,1,"Unknown",0,200,"","b499").total==0 and r.query(owner,0,1,"Odd",0,200,"","not_a_branch").total==0,"Empty and unknown intersections are exact")
	var searched:Dictionary=r.query(owner,0,1,"Odd",0,200,"ordered 199")
	ck(searched.total==50 and searched.nodes[0].id==ids[19901] and searched.nodes.back().id==ids[19999],"General search and category retain natural order")
	ck(r.query(owner,0,1,"All",0,200,"","",[],"ready").nodes[0].id==ids[0],"Only immediate affordable prerequisite-free node currently ready")
	# Simulated historical purchased predecessor in this non-game fixture.
	# A fresh query must never reuse any path from the earlier paid state.
	r.purchased[ids[19990]]=1
	var current:Dictionary=r.query(owner,0,1,"All",0,1,"id:"+ids.back())
	var remaining:Dictionary=current.nodes[0].remaining_path
	ck(current.purchased_playable_count==1 and remaining.remaining_steps==9 and remaining.total_cost==9 and remaining.shortfall==0 and remaining.next_steps.map(func(n):return n.id)==ids.slice(19991,19999) and remaining.omitted_steps==1,"New owner state shortens the chain to the real first unpaid prerequisite")
	r.purchased.clear()
	ck(r.query(owner,0,1,"All",0,1,"id:"+ids.back()).nodes[0].remaining_path.remaining_steps==20000 and r.snapshot()==state,"No stale path after ownership changes; all queries read-only")
	var fingerprint:=JSON.stringify([deepest,exact,branch,searched],"",true,true).sha256_text()
	forked_paths(owner)
	print("RESEARCH_QUERY_SCALE_BENCH deep_page_usec=",deep_usec," exact_id_usec=",exact_usec," branch_page_usec=",branch_usec," static_before=",before," static_after=",after," peak_before=",peak_before," peak_after=",peak_after," view_sha256=",fingerprint)
	print("RESEARCH_QUERY_SCALE_QA checks=",checks," failures=",failures," synthetic_families=20000 branches=500 page=200 longest_path=20000")
	quit(int(failures>0))
