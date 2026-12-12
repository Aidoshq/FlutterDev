"""Local educational mock API. Demo identities only; not a production service."""
from http.server import BaseHTTPRequestHandler, HTTPServer
from pathlib import Path
import json, time, secrets, hashlib
from urllib.parse import urlsplit, unquote

DB = Path(__file__).with_name('.kitap_mock_data.json')

def seed():
    return {'sessions': {}, 'accounts': {}, 'listings': [
        {'id':'demo-book','ownerId':'demo-reader','ownerName':'Demo Reader','title':'Jane Eyre','author':'Charlotte Brontë','condition':'Good','city':'Almaty','wanted':'Alice in Wonderland','createdAt':0}], 'chats': [], 'messages': {}}

def read():
    return json.loads(DB.read_text()) if DB.exists() else seed()

def save(data):
    tmp = DB.with_suffix('.tmp'); tmp.write_text(json.dumps(data, ensure_ascii=False)); tmp.replace(DB)

def now(): return int(time.time()*1000)

class HTTPError(Exception):
    def __init__(self, status): self.status=status

def find(rows, id):
    for row in rows:
        if row['id']==id: return row
    raise HTTPError(404)

def member(chat, uid):
    if uid not in (chat['ownerId'],chat['requesterId']): raise HTTPError(403)

class Handler(BaseHTTPRequestHandler):
    def reply(self,status,data):
        raw=json.dumps(data,ensure_ascii=False).encode(); self.send_response(status)
        self.send_header('Content-Type','application/json; charset=utf-8'); self.send_header('Content-Length',str(len(raw))); self.end_headers(); self.wfile.write(raw)
    def route(self):
        method=self.command; parts=[unquote(x) for x in urlsplit(self.path).path.split('/') if x]; db=read(); body={}
        if method in ('POST','PUT'):
            length=int(self.headers.get('Content-Length','0'))
            if length>2_000_000: raise HTTPError(413)
            body=json.loads(self.rfile.read(length) or b'{}')
            if not isinstance(body,dict): raise HTTPError(400)
        if parts==['session'] and method=='POST':
            email=body.get('email','')
            if not isinstance(email,str) or '@' not in email or len(email)>200: raise HTTPError(400)
            uid=hashlib.sha256(email.lower().encode()).hexdigest()[:32]; token=secrets.token_urlsafe(32)
            db['sessions'][token]=uid; save(db); return 200,{'uid':uid,'email':email,'token':token}
        uid=db['sessions'].get(self.headers.get('Authorization','').removeprefix('Bearer '))
        if not uid: raise HTTPError(401)
        if parts==['session'] and method=='DELETE':
            db['sessions'].pop(self.headers.get('Authorization','').removeprefix('Bearer '),None); save(db); return 200,{}
        if parts==['account'] and method=='GET': return 200,db['accounts'].get(uid,{})
        if len(parts)==2 and parts[0]=='account' and method=='PUT':
            value=body.get('value')
            if not isinstance(value,str) or len(value.encode())>800000: raise HTTPError(400)
            db['accounts'].setdefault(uid,{})[parts[1]]=value; save(db); return 200,{}
        if parts==['listings'] and method=='GET': return 200,db['listings']
        if parts and parts[0]=='listings':
            if method=='DELETE' and len(parts)==2:
                row=find(db['listings'],parts[1]);
                if row['ownerId']!=uid: raise HTTPError(403)
                db['listings'].remove(row); save(db); return 200,{}
            if method in ('POST','PUT'):
                fields=['ownerName','title','author','condition','city','wanted']; data={k:body.get(k) for k in fields}
                if any(not isinstance(v,str) or not v.strip() or len(v)>120 for v in data.values()) or data['condition'] not in ('Good','Used','Like new'): raise HTTPError(400)
                if method=='POST' and len(parts)==1:
                    row={**data,'id':secrets.token_hex(12),'ownerId':uid,'createdAt':now()}; db['listings'].insert(0,row); save(db); return 201,row
                if method=='PUT' and len(parts)==2:
                    row=find(db['listings'],parts[1]);
                    if row['ownerId']!=uid: raise HTTPError(403)
                    row.update(data); save(db); return 200,row
        if parts==['chats'] and method=='GET': return 200,[r for r in db['chats'] if uid in (r['ownerId'],r['requesterId'])]
        if parts==['chats'] and method=='POST':
            listing=find(db['listings'],body.get('listingId')); name=body.get('requesterName')
            if listing['ownerId']==uid or not isinstance(name,str) or not name.strip() or len(name)>60: raise HTTPError(400)
            id=listing['id']+'_'+uid
            if not any(r['id']==id for r in db['chats']):
                db['chats'].append({'id':id,'bookTitle':listing['title'],'ownerId':listing['ownerId'],'ownerName':listing['ownerName'],'requesterId':uid,'requesterName':name,'updatedAt':now(),'lastMessage':''}); save(db)
            return 200,{'id':id}
        if len(parts)==3 and parts[0]=='chats' and parts[2]=='messages':
            chat=find(db['chats'],parts[1]); member(chat,uid); rows=db['messages'].setdefault(chat['id'],[])
            if method=='GET': return 200,rows[:100]
            if method=='POST':
                text=body.get('text')
                if not isinstance(text,str) or not text.strip() or len(text)>1000: raise HTTPError(400)
                rows.insert(0,{'id':secrets.token_hex(12),'senderId':uid,'text':text,'createdAt':now()}); chat['lastMessage']=text; chat['updatedAt']=now(); save(db); return 201,{}
        raise HTTPError(404)
    def dispatch(self):
        try: status,data=self.route()
        except HTTPError as e: status,data=e.status,{'error':e.status}
        except (ValueError,TypeError,KeyError): status,data=400,{'error':400}
        self.reply(status,data)
    do_GET=do_POST=do_PUT=do_DELETE=dispatch

if __name__=='__main__':
    print('Kitap educational mock API: http://127.0.0.1:8765',flush=True)
    HTTPServer(('127.0.0.1',8765),Handler).serve_forever()
