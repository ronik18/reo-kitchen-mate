import os, uuid
from datetime import datetime,timedelta,timezone
from fastapi import FastAPI
from fastapi.testclient import TestClient
from motor.motor_asyncio import AsyncIOMotorClient
from pymongo import MongoClient
import jwt
from backend.kitchen_mate.api import build_router

os.environ['KITCHEN_MATE_SESSION_SECRET']='test-secret-'+'x'*40
uri='mongodb://127.0.0.1:27029/?replicaSet=kitchenrs'
s=MongoClient(uri,serverSelectionTimeoutMS=5000)
s.admin.command('ping')
db=s.kitchen_mate
cat_id=str(uuid.uuid4())
db.catalogue.insert_one({'id':cat_id,'name':'Milk','category':'Dairy','unit':'L'})
for u in ('u1','u2'):db.sessions.insert_one({'id':'s'+u,'user_id':u,'expires_at':datetime.now(timezone.utc)+timedelta(hours=1),'revoked':False})
app=FastAPI();app.include_router(build_router(AsyncIOMotorClient(uri)))
def h(u):return {'Authorization':'Bearer '+jwt.encode({'sub':u,'sid':'s'+u,'aud':'kitchen-mate','iss':'earnalism-kitchen-api','exp':datetime.now(timezone.utc)+timedelta(hours=1)},os.environ['KITCHEN_MATE_SESSION_SECRET'],algorithm='HS256')}
with TestClient(app) as c:
 r=c.put('/api/kitchen-mate/v1/inventory',headers=h('u1'),json={'catalogue_id':cat_id,'quantity':1,'action':'add'});print('add',r.status_code,r.text[:300]);assert r.status_code==200
 r=c.get('/api/kitchen-mate/v1/inventory',headers=h('u2'));print('isolated',r.status_code,r.json());assert r.json()['items']==[]
 r=c.put('/api/kitchen-mate/v1/inventory',headers=h('u1'),json={'catalogue_id':cat_id,'quantity':0,'action':'adjust'});print('deplete',r.status_code,r.text[:300]);assert r.status_code==200
 r=c.get('/api/kitchen-mate/v1/recommendations',headers=h('u1'));print('recommendations',r.status_code,r.json());assert len(r.json()['items'])==1
 rid=r.json()['items'][0]['id']
 r=c.post(f'/api/kitchen-mate/v1/recommendations/{rid}/respond',headers=h('u1'),json={'action':'reject'});print('reject',r.status_code,r.json());assert r.status_code==200
 r=c.get('/api/kitchen-mate/v1/inventory',headers=h('u1'));assert r.json()['items'][0]['status']=='dismissed'
 r=c.put('/api/kitchen-mate/v1/inventory',headers=h('u1'),json={'catalogue_id':cat_id,'quantity':0,'action':'queue_back'});print('queue back',r.status_code,r.text[:300]);assert r.status_code==200
assert db.inventory_events.count_documents({'user_id':'u1'})==3
print('SMOKE PASS')
