import json,re,sys
from pathlib import Path
ROOT=Path(__file__).resolve().parents[2]
def validate(tag=None):
    d=json.loads((ROOT/'data/version.json').read_text())
    p=d['version_name'].split('.')
    assert len(p)==3 and all(re.fullmatch('0|[1-9][0-9]*',i) for i in p)
    a,b,c=map(int,p)
    assert b<=99 and c<=99 and 0<d['version_code']==a*10000+b*100+c<=2100000000
    assert d['repository']=='Catfish872/Turn_the_Tide' and d['release_asset']=='universal.apk'
    e=(ROOT/'export_presets.cfg').read_text()
    assert re.findall(r'^version/code=(\d+)$',e,re.M)==[str(d['version_code'])]*2
    assert re.findall(r'^version/name="([^"]+)"$',e,re.M)==[d['version_name']]*2
    if tag: assert tag=='android-v'+d['version_name']
    return d
if __name__=='__main__':print(validate(sys.argv[1] if len(sys.argv)>1 else None)['version_name'])
