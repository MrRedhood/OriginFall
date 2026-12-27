"""Reapply explicitly approved visual phenology tags after rebuilding binding JSON."""
import json
from pathlib import Path
PATH=Path(__file__).resolve().parents[1]/'data/vegetation_motion_bindings.json'
# IDs intentionally explicit: a broad tree form can represent either deciduous
# temperate apple or evergreen/tropical guava and fig. No wildcard form match.
GOLD={1,2,3,10,15,28,29,30,32,33,55,116,117,118,119,120,121,147,150,151,154,159,197,198,200}
COPPER={26,199}
RED={149}
def apply(data):
    checked={}
    for palette,numbers in [('gold',GOLD),('copper',COPPER),('red',RED)]:
        for i in numbers:checked[f'PLT-{i:06d}']=palette
    checked.update({'CRP-000175':'gold','CRP-000176':'gold'})
    assert len(checked)==30
    for id,palette in checked.items():
        row=data[id]
        assert row['kind']=='tree', (id,row)
        row['phenology']='temperate_deciduous'
        row['autumn_palette']=palette
    return data
if __name__=='__main__':
    data=json.loads(PATH.read_text())
    PATH.write_text(json.dumps(apply(data),indent=2)+'\n')
