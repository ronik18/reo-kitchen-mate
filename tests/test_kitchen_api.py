import os
import asyncio
import unittest
from datetime import datetime, timedelta, timezone
from unittest.mock import patch
from fastapi import FastAPI
from fastapi.testclient import TestClient
from mongomock_motor import AsyncMongoMockClient
import jwt
from backend.kitchen_mate.api import build_router

class ApiTests(unittest.TestCase):
    def setUp(self):
        self.secret='kitchen-test-secret-'+'x'*40
        self.env=patch.dict(os.environ,{'KITCHEN_MATE_SESSION_SECRET':self.secret})
        self.env.start()
        self.mongo=AsyncMongoMockClient()
        app=FastAPI()
        app.include_router(build_router(self.mongo))
        self.client=TestClient(app)

    def tearDown(self): self.env.stop()

    def test_private_routes_require_auth(self):
        for path in ['/profile','/catalogue','/inventory','/recommendations']:
            self.assertEqual(self.client.get('/api/kitchen-mate/v1'+path).status_code,401)

    def test_wrong_audience_rejected(self):
        token=jwt.encode({'sub':'u1','sid':'s1','aud':'earnalism','iss':'earnalism-kitchen-api','exp':datetime.now(timezone.utc)+timedelta(hours=1)},self.secret,algorithm='HS256')
        r=self.client.get('/api/kitchen-mate/v1/profile',headers={'Authorization':'Bearer '+token})
        self.assertEqual(r.status_code,401)

    def test_profile_isolation(self):
        async def seed():
            now=datetime.now(timezone.utc)+timedelta(hours=1)
            for user in ('u1','u2'):
                await self.mongo.kitchen_mate.sessions.insert_one({'id':'s'+user,'user_id':user,'expires_at':now,'revoked':False})
        asyncio.run(seed())
        def headers(user):
            token=jwt.encode({'sub':user,'sid':'s'+user,'aud':'kitchen-mate','iss':'earnalism-kitchen-api','exp':datetime.now(timezone.utc)+timedelta(hours=1)},self.secret,algorithm='HS256')
            return {'Authorization':'Bearer '+token}
        base='/api/kitchen-mate/v1/profile'
        self.assertEqual(self.client.put(base,json={'name':'Rakhi','age':33},headers=headers('u1')).status_code,200)
        self.assertEqual(self.client.get(base,headers=headers('u1')).json()['profile']['name'],'Rakhi')
        self.assertIsNone(self.client.get(base,headers=headers('u2')).json()['profile'])

    def test_auth_config_fails_closed(self):
        with patch.dict(os.environ,{'KITCHEN_MATE_SESSION_SECRET':''}):
            with self.assertRaises(RuntimeError): build_router(self.mongo)
