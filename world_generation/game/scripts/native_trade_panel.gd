extends VBoxContainer
## Optional native logistics. No cash/market, remote transfer, free gifts,
## automatic sharing or forced carrier/receiver consent.
const Adapter=preload("res://game/scripts/originai_citizen_page_adapter.gd")
const UI=preload("res://game/scripts/native_management_panel.gd")
const RAW=["Food","Water","Wood","Stone","Fiber","Medicine"]
const GOODS=["Hand tool","Split timber","Wood offcut","Dressed stone","Stone rubble","Cordage","Fiber residue","Tool scrap","Fuel","Aggregate","Organic waste","Compost","Crop seed","Treated water","Ash"]
const BARTER=["Unknown","Pending","Accepted","Maker refused","Receiver refused","Unavailable","Cancelled","Expired","Separated","Participant ended"]
const CARGO=["Unknown","Carrier refused","Outbound","Delivered","Receiver refused","Destination full","Abandoned","Participant ended"]
var _context:Callable
var _outcome:Callable
var _world:=""
var _signature:=""
var _last_ms:=-1000
var _peer:="0"
var _record_id:=""
var _record_kind:=0
var receipt:Dictionary={}
var record:Dictionary={}
var toggle:Button
var body:VBoxContainer
var policy:Array[CheckButton]=[]
var status:Label
var peer_id:LineEdit
var check_peer:Button
var own:Label
var offer_asset:OptionButton
var request_asset:OptionButton
var offer_amount:SpinBox
var request_amount:SpinBox
var barter_button:Button
var cargo_asset:OptionButton
var cargo_amount:SpinBox
var cargo_button:Button
var lookup_kind:OptionButton
var lookup_id:LineEdit
var lookup_button:Button
var records:OptionButton
var details:Label
var cancel_button:Button
var notice:Label

func configure(context:Callable,outcome:Callable)->void:
	_context=context;_outcome=outcome
	UI.heading(self,"Trade & logistics")
	toggle=_button(self,"Open trade desk",func():
		body.visible=not body.visible;toggle.text="Hide trade desk" if body.visible else "Open trade desk"
		if body.visible:refresh())
	body=VBoxContainer.new();add_child(body);body.hide();body.add_theme_constant_override("separation",6)
	UI.hint(body,"Personal barter is a reciprocal local offer, not a market. Intercamp cargo is a personal nonperishable gift; both participants may refuse. No instant transfer or currency.")
	status=UI.hint(body,"")
	for title in ["Autonomous local barter","Autonomous intercamp gifts","Observed supply-demand cargo"]:
		var b:=UI.toggle(body,title);var kind:=policy.size();policy.append(b)
		b.toggled.connect(_policy.bind(kind))
	UI.heading(body,"Propose to an actual resident")
	UI.hint(body,"Select maker/carrier in Residents. Enter actual counterpart ID from Population & history. Both must be living adults; native confirms location, health, ownership and willingness.")
	peer_id=LineEdit.new();peer_id.placeholder_text="Counterpart resident ID";peer_id.custom_minimum_size.y=48;body.add_child(peer_id)
	check_peer=_button(body,"Check counterpart",func():
		var id:=peer_id.text.strip_edges()
		if not Adapter._uint64_string(id):
			notice.text="Enter a valid resident ID.";return
		_peer=id;refresh(true))
	own=UI.hint(body,"")
	UI.heading(body,"Local reciprocal barter")
	UI.hint(body,"Select personal offered and requested goods. Both adults independently evaluate and must be co-located; no payment, price or communal stock transfer.")
	offer_asset=_assets("Offer");offer_amount=_amount(100)
	request_asset=_assets("Request");request_amount=_amount(100)
	offer_asset.select(3);request_asset.select(2)
	barter_button=_button(body,"Propose reciprocal barter",_barter)
	UI.heading(body,"Intercamp gift delivery")
	cargo_asset=UI.option(body)
	for title in [RAW[2],RAW[3],RAW[4]]:cargo_asset.add_item(title)
	cargo_asset.item_selected.connect(func(_i):_controls())
	cargo_amount=_amount(20)
	UI.hint(body,"Two occupied camps, carrier's own wood/stone/fiber, personal food and water for travel, eligible adults at their respective camps, reachable route within 1–32 native cells. Exact route and autonomous consent checked by native engine.")
	cargo_button=_button(body,"Propose physical cargo gift",_cargo)
	UI.heading(body,"Recent actual transactions")
	records=UI.option(body);records.clip_text=true
	records.item_selected.connect(func(i):
		var meta:Array=records.get_item_metadata(i);_record_kind=meta[0];_record_id=meta[1];_show_record())
	lookup_kind=UI.option(body);lookup_kind.add_item("Barter");lookup_kind.add_item("Cargo")
	lookup_id=LineEdit.new();lookup_id.placeholder_text="Older transaction ID";lookup_id.custom_minimum_size.y=48;body.add_child(lookup_id)
	lookup_button=_button(body,"Find transaction",func():
		_record_kind=lookup_kind.selected;_record_id=lookup_id.text.strip_edges();_show_record())
	details=UI.hint(body,"")
	cancel_button=_button(body,"Cancel selected pending transaction",_cancel)
	notice=UI.hint(body,"")
	visibility_changed.connect(func():
		if is_visible_in_tree() and body.visible:refresh())
	for b in [barter_button,cargo_button,cancel_button,lookup_button,check_peer]:b.disabled=true

func _button(parent:Container,caption:String,callback:Callable)->Button:
	var b:=Button.new();b.text=caption;b.custom_minimum_size.y=48;b.pressed.connect(callback);parent.add_child(b);return b

func _assets(caption:String)->OptionButton:
	UI.hint(body,caption)
	var b:=UI.option(body)
	for i in 6:b.add_item(RAW[i]);b.set_item_metadata(b.item_count-1,[0,i])
	for i in range(1,15):b.add_item(GOODS[i]);b.set_item_metadata(b.item_count-1,[1,i])
	b.item_selected.connect(func(_i):_controls())
	return b

func _amount(cap:int)->SpinBox:
	var n:=UI.spin(body);n.min_value=1;n.max_value=cap;n.value=1;n.step=1
	n.value_changed.connect(func(_v):_controls());return n

func _current()->Dictionary:
	var c:Variant=_context.call() if _context.is_valid() else {}
	return c if c is Dictionary else {}

func _process(_delta:float)->void:
	if not is_visible_in_tree() or not body.visible:return
	var now:=Time.get_ticks_msec()
	if now-_last_ms<250:return
	_last_ms=now;refresh()

func _terms(asset:OptionButton,amount:SpinBox)->Array:
	var v:Array=asset.get_item_metadata(asset.selected)
	return [v[0],v[1],int(amount.value)]

func _owned(e:Dictionary,leg:Array)->int:
	return int(e.raw[int(leg[1])]) if leg[0]==0 else int(e.goods[int(leg[1])])

func _caption(term:Array)->String:
	return "%d %s"%[int(term[2]),RAW[int(term[1])] if term[0]==0 else GOODS[int(term[1])]]

func _controls()->void:
	if barter_button==null:return
	var c:=_current()
	var ready:bool=receipt.get("ok",false) and not c.get("busy",true) and not c.get("game_over",false)
	var a:Variant=receipt.get("actor");var b:Variant=receipt.get("peer")
	check_peer.disabled=not ready
	lookup_button.disabled=not ready
	var local:=false
	var pair:bool=ready and a!=null and b!=null and a.id!=b.id and a.id==str(c.get("actor_id",""))
	if pair:local=a.x==b.x and a.y==b.y
	var offer_term:=_terms(offer_asset,offer_amount);var request_term:=_terms(request_asset,request_amount)
	barter_button.disabled=not pair or not local or (offer_term[0]==request_term[0] and offer_term[1]==request_term[1]) or _owned(a,offer_term)<int(offer_term[2])
	cargo_button.disabled=not pair or local or int(receipt.get("occupied",0))<2 or (a!=null and int(a.raw[cargo_asset.selected+2])<int(cargo_amount.value))
	var k:=_record_kind;var owner:Variant=record.get("maker") if k==0 else record.get("actor")
	cancel_button.disabled=not ready or record.is_empty() or str(owner)!=str(c.get("actor_id","")) or int(record.get("status",0))!=(1 if k==0 else 2)
	for i in policy.size():policy[i].disabled=not ready or (i>0 and int(receipt.get("occupied",0))<2 and not policy[i].button_pressed)
	own.text="No verified living adult selected." if a==null else "Selected #%s • cell (%d,%d) • own offered good available %d; food %d / water %d."%[a.id,int(a.x),int(a.y),_owned(a,offer_term),int(a.raw[0]),int(a.raw[1])]
	if b!=null:own.text+="\nCounterpart #%s • cell (%d,%d) • requested good available %d. %s"%[b.id,int(b.x),int(b.y),_owned(b,request_term),"Co-located." if local else "Different cell."]
	else:own.text+="\nCounterpart not checked or not an eligible adult."

func refresh(force:bool=false)->void:
	if not is_visible_in_tree() or body==null or not body.visible:return
	var c:=_current();var world:=str(c.get("world",""));var actor:=str(c.get("actor_id",""))
	if world!=_world:
		_world=world;_peer="0";_record_id="";receipt={};record={};peer_id.clear();notice.text=""
	var sig:="%s|%s|%s|%s|%s"%[world,c.get("hash",""),c.get("busy",true),actor,_peer]
	if not force and sig==_signature:return
	_signature=sig
	if world.is_empty() or c.get("busy",true):
		receipt={};record={};records.clear();details.text="";status.text="Wait for completed native day.";_controls();return
	receipt=c.session.trade_status(actor if not actor.is_empty() else "0",_peer)
	if not receipt.get("ok",false):
		record={};records.clear();details.text="";status.text="Native transaction ledger unavailable.";_controls();return
	status.text="Occupied camps: %d • local barter records: %d • gift records: %d."%[int(receipt.occupied),int(receipt.barter_count),int(receipt.cargo_count)]
	if int(receipt.occupied)<2:status.text+="\nIntercamp cargo unavailable: two occupied camps required. No intercamp market."
	status.text+="\nWorldwide delivered gift units: wood %s, stone %s, fiber %s. Observed demand deliveries: %d."%[receipt.delivered[2],receipt.delivered[3],receipt.delivered[4],int(receipt.demand_delivered)]
	status.text+="\nCredited to matching open supply tasks: wood %s, stone %s, fiber %s."%[receipt.credited[2],receipt.credited[3],receipt.credited[4]]
	for i in policy.size():policy[i].set_pressed_no_signal(receipt[["auto_barter","auto_cargo","demand_cargo"][i]])
	records.clear()
	for k in 2:
		var rows:Array=receipt[["barter","cargo"][k]]
		for row in rows:
			var label:="Barter" if k==0 else "Cargo";var state:String=(BARTER if k==0 else CARGO)[int(row.status)]
			records.add_item("%s #%s • %s"%[label,row.id,state]);records.set_item_metadata(records.item_count-1,[k,row.id])
	if _record_id.is_empty() and records.item_count>0:
		var meta:Array=records.get_item_metadata(0);_record_kind=meta[0];_record_id=meta[1]
	for i in records.item_count:
		if records.get_item_metadata(i)==[_record_kind,_record_id]:records.select(i);break
	_show_record()

func _show_record()->void:
	var c:=_current();record={};details.text="No selected transaction. Latest eight worldwide per type, older exact ID lookup."
	if c.get("busy",true) or not receipt.get("ok",false) or _record_id.is_empty():_controls();return
	for r in receipt[["barter","cargo"][_record_kind]]:
		if r.id==_record_id:record=r;break
	if record.is_empty():
		var lookup:Dictionary=c.session.trade_lookup(_record_kind,_record_id)
		if lookup.ok:record=lookup.record
	if record.is_empty():details.text="No readable transaction for that ID.";_controls();return
	var r:=record
	if _record_kind==0:
		details.text="Barter #%s • %s\n#%s offers %s to #%s for %s. Day %d, expires %d."%[r.id,BARTER[int(r.status)],r.maker,_caption(r.offered),r.receiver,_caption(r.requested),int(r.posted),int(r.expires)]
		if r.status==1:details.text+="\nOffered personal stock reserved; not transferred."
		elif r.status==2:details.text+="\nBoth legs exchanged atomically."
		else:details.text+="\nNo exchange."
	else:
		details.text="Cargo #%s • %s\n#%s carries %d %s from camp #%s to camp #%s for recipient #%s. Route %d steps, posted Day %d."%[r.id,CARGO[int(r.status)],r.actor,int(r.amount),RAW[int(r.resource)],r.source,r.destination,r.receiver,int(r.route_steps),int(r.posted)]
		if r.status==2:details.text+="\nPersonal cargo reserved; actual arrival/receipt pending."
		elif r.status==3:details.text+="\nDelivered into destination communal stock."
		else:details.text+="\nNo delivered communal stock."
	_controls()

func _policy(on:bool,kind:int)->void:
	var c:=_current()
	if c.get("busy",true):refresh(true);return
	var r:Dictionary=c.session.set_trade_policy(kind,on)
	notice.text="Native policy updated. Existing transactions remain native-owned." if r.ok else "Native policy refused."
	if r.ok:_outcome.call(notice.text)
	refresh(true)

func _barter()->void:
	refresh()
	if barter_button.disabled:return
	var c:=_current()
	var r:Dictionary=c.session.offer_barter(c.actor_id,_peer,_terms(offer_asset,offer_amount),_terms(request_asset,request_amount))
	notice.text="Native offer recorded; inspect actual status below." if r.ok else "Native barter rejected."
	if r.ok:_record_kind=0;_record_id=r.id;_outcome.call(notice.text)
	refresh(true)

func _cargo()->void:
	refresh()
	if cargo_button.disabled:return
	var c:=_current()
	var r:Dictionary=c.session.offer_cargo(c.actor_id,_peer,cargo_asset.selected+2,int(cargo_amount.value))
	notice.text="Native cargo offer recorded; carrier may have refused. Inspect actual receipt." if r.ok else "Native cargo rejected: check membership, supplies and route."
	if r.ok:_record_kind=1;_record_id=r.id;_outcome.call(notice.text)
	refresh(true)

func _cancel()->void:
	refresh()
	if cancel_button.disabled:return
	var c:=_current()
	var r:Dictionary=c.session.cancel_trade(_record_kind,c.actor_id,_record_id)
	notice.text="Native cancellation recorded; reserved goods restored to owner." if r.ok else "Native cancellation refused."
	if r.ok:_outcome.call(notice.text)
	refresh(true)
