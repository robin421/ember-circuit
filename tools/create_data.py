"""Versioned authored combat definitions. Run from any directory."""
import json
from pathlib import Path
root=Path(__file__).resolve().parents[1]
profiles={
 'cinder': dict(role='BALANCED',health=1000,speed=310,jump=-1050,width=38,height=88,throw_range=62,rows=[(4,3,10,35,48),(6,4,14,48,64),(9,4,21,78,66),(17,5,24,92,83),(9,6,20,115,115),(7,9,32,230,150)]),
 'vale': dict(role='RUSHDOWN',health=920,speed=365,jump=-1120,width=34,height=84,throw_range=58,rows=[(3,2,9,28,42),(5,3,12,39,56),(7,3,18,64,62),(15,4,21,76,74),(7,5,24,98,90),(6,7,34,205,120)]),
 'atlas': dict(role='GRAPPLER',health=1150,speed=235,jump=-970,width=48,height=98,throw_range=78,rows=[(6,3,13,48,54),(9,4,18,62,67),(12,5,27,105,74),(22,6,30,120,92),(6,2,36,175,80),(5,2,44,310,90)]),
 'nox': dict(role='ZONER',health=950,speed=280,jump=-1000,width=36,height=90,throw_range=58,rows=[(5,3,12,32,59),(8,4,17,45,84),(13,4,28,82,120),(21,5,29,88,105),(17,5,32,110,190),(12,7,42,240,250)])}
for ident,p in profiles.items():
    moves={}
    for key,row in zip(['a','b','c','d','special','super'],p.pop('rows')):
        start,active,recovery,damage,reach=row
        level='low' if key=='b' else ('overhead' if key=='d' else 'mid')
        moves[key]=dict(startup=start,active=active,recovery=recovery,damage=damage,hitstun=22 if key in ['a','b'] else 30,blockstun=12,hitstop=7 if key in ['a','b'] else 11,push=900 if key in ['a','b'] else 1600,hitbox=[12,-30,reach,28] if level=='low' else [12,-75,reach,48],cancel_window=[start+1,start+active+9],cancels=['special','super'] if key in ['a','b','c'] else (['super'] if key=='special' else []),cost=1000 if key=='super' else 0,level=level,kind='strike',travel=0)
    if ident=='vale':
        moves['a']['cancels']=['b','c','special','super']
        moves['special']['travel']=520
    if ident=='atlas':
        for key in ['special','super']: moves[key]['kind']='command_throw'
    moves['throw']=dict(startup=3,active=2,recovery=27,damage=145 if ident=='atlas' else 110,hitstun=32,blockstun=0,hitstop=9,push=2600,hitbox=[0,-80,p['throw_range'],80],cancel_window=[0,0],cancels=[],cost=0,level='throw',kind='throw',travel=0)
    p.update(id=ident,name=ident.upper(),moves=moves)
    (root/'characters'/f'{ident}.json').write_text(json.dumps(p,indent=2)+'\n')
