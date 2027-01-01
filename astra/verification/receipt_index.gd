extends RefCounted
## Derived, rebuildable index of settled consumption. Original receipts stay
## authoritative. A checkpoint is never accepted independently of the ledger.
const LIMIT:=100000
var _rows:Array=[]
var _by_id:Dictionary={}
var _bills:Array=[]
var _bill_index:Dictionary={}

func append(id:String,receipt:Dictionary)->bool:
	if id.is_empty() or _by_id.has(id) or _rows.size()>=LIMIT:return false
	if receipt.size()!=3 or receipt.get("status")!="consumed" or not receipt.get("hour") is int or receipt.hour<0:return false
	if not receipt.get("requirements") is Dictionary or receipt.requirements.is_empty():return false
	var bill:Dictionary=receipt.requirements
	for k in bill:
		if not k is String or k.is_empty() or not bill[k] is int or bill[k]<=0:return false
	var key:=JSON.stringify(bill,"",true)
	if not _bill_index.has(key):
		_bill_index[key]=_bills.size()
		_bills.append(bill.duplicate())
	_by_id[id]=_rows.size()
	_rows.append([id,receipt.hour,_bill_index[key]])
	return true

func lookup(id:String)->Dictionary:
	if not _by_id.has(id):return {}
	var row:Array=_rows[_by_id[id]]
	return {"hour":row[1],"status":"consumed","requirements":_bills[row[2]].duplicate()}

func snapshot()->Dictionary:
	return {"version":1,"bills":_bills.duplicate(true),"entries":_rows.duplicate(true)}

static func _same(v:Variant,n:int)->bool:
	return (v is int or v is float) and is_finite(float(v)) and v==n

func restore(raw:Variant,stock)->bool:
	if not _rows.is_empty() or not raw is Dictionary or raw.size()!=3 or raw.get("version")!=1:return false
	if not raw.get("entries") is Array or raw.entries.size()>LIMIT or not raw.get("bills") is Array or raw.bills.size()>raw.entries.size():return false
	# Inspect one detached receipt at a time. Keep the submitted order for
	# round-tripping. Only the stock owner can prove consumption.
	if stock==null or not stock.has_method("validation_reservation_ids") or not stock.has_method("reservation"):return false
	var candidate=get_script().new()
	for row in raw.entries:
		if not row is Array or row.size()!=3 or not row[0] is String:return false
		if not candidate.append(row[0],stock.reservation(row[0])) or not _same(row[1],candidate._rows.back()[1]) or not _same(row[2],candidate._rows.back()[2]):return false
	# Candidate rows were unique and consumed. Missing IDs may only be
	# unspent holds or releases. Do not duplicate the history to count them.
	for id in stock.validation_reservation_ids():
		if not candidate._by_id.has(id) and stock.reservation(id).status=="consumed":return false
	if raw.bills.size()!=candidate._bills.size():return false
	for i in raw.bills.size():
		var bill:Dictionary=candidate._bills[i]
		if not raw.bills[i] is Dictionary or raw.bills[i].size()!=bill.size():return false
		for key in bill:
			if not _same(raw.bills[i].get(key),bill[key]):return false
	_rows=candidate._rows
	_bills=candidate._bills
	_by_id=candidate._by_id
	_bill_index=candidate._bill_index
	return true
