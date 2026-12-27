from pathlib import Path
import io, zlib, struct, hashlib, os, sys, subprocess

# Keep the workbench hooks and item card formatter out of releases while the latter raises Scaleform error 1014.
LEGENDARY = False
ROOT=Path(__file__).resolve().parent
os.chdir(ROOT)
GAME=Path(os.environ.get("FALLOUT76_DIR",r"C:\Program Files (x86)\Steam\steamapps\common\Fallout76"))
HAXE=Path(os.environ.get("HAXE_EXE",r".tools\haxe\haxe_20250509143529_e0b355c\haxe.exe"))
OUT=ROOT/"dist"
OUT.mkdir(exist_ok=True)
Path("work").mkdir(exist_ok=True)
def read4(b,i=0):return int.from_bytes(b[i:i+4],"little")
def enc(n):
    if n<128:return bytes([n])
    return bytes([128+(n&127)])+enc(n>>7)
def tag(k,b):
    return struct.pack('<HI',(k<<6)|63,len(b))+b if len(b)>=63 or k==82 else struct.pack('<H',(k<<6)|len(b))+b
def split_tags(b):
    r=zlib.decompress(b[8:]) if b.startswith(b'CWS') else b[8:]
    assert len(r)+8==read4(b,4)
    pos=(5+4*(r[0]>>3)+7)//8+4
    g=io.BytesIO(r);g.seek(pos)
    yield -1,r[:pos]
    while g.tell()<len(r):
        tag=int.from_bytes(g.read(2),'little');n=tag&63
        if n==63:n=int.from_bytes(g.read(4),'little')
        yield tag>>6,g.read(n)
def u():
    n=0
    for i in range(5):
        c=q.read(1)[0];n|=(c&127)<<(7*i)
        if c<128:break
    return n
def byte():return q.read(1)[0]
def sym():
    global s,m,sp,ep,ns,mp,me,qualified
    q.read(4)
    for _ in range(2):
        for i in range(u()-1):u()
    q.read(8*max(0,u()-1))
    sp=q.tell()
    s=['']+[q.read(u()).decode('utf-8','replace') for i in range(u()-1)]
    ep=q.tell()
    ns=[None]+[(byte(),s[u()]) for i in range(u()-1)]
    for i in range(u()-1):
        for j in range(u()):u()
    mp=q.tell();qualified={}
    m=['']
    for i in range(u()-1):
        t=byte();nm=''
        if t in (7,13):
            n=ns[u()];nm=s[u()];qualified[(n,nm)]=len(m)
        elif t in (9,14):nm=s[u()];u()
        elif t in (15,16):nm=s[u()]
        elif t in (27,28):u()
        elif t==29:
            nm=m[u()]
            for j in range(u()):u()
        elif t not in (17,18):raise ValueError(t)
        m.append(nm)
    me=q.tell()

def traits(owner,instance=False):
    marker=q.tell()
    num=u()
    for _ in range(num):
        name=m[u()]
        k=byte();kind=k&15
        if kind in (0,6):
            u();u()
            if u():byte()
        elif kind in (1,2,3,4,5):
            u();ix=u()
            if kind!=4:labels[ix]=owner+'.'+name
        else:raise ValueError(k)
        if k&64:
            for j in range(u()):u()
    if instance:regions[owner]=(marker,num,q.tell())
def methods():
    global labels,regions
    regions={}
    labels={}
    for i in range(u()):
        length=u();u()
        for j in range(length):u()
        labels[i]=s[u()]
        flags=byte()
        if flags&8:
            for j in range(u()):u();byte()
        if flags&128:
            for j in range(length):u()
    for i in range(u()):
        u()
        for j in range(u()*2):u()
    classes=[]
    for i in range(u()):
        cl=m[u()];classes.append(cl);u()
        if byte()&8:u()
        for j in range(u()):u()
        labels[u()]=cl+'.init'
        traits(cl,True)
    for cl in classes:
        labels[u()]=cl+'.cinit';traits(cl)
    for i in range(u()):
        u();traits('script')
    for i in range(u()):
        ix=u()
        start=q.tell();stack=u()
        middle=q.tell()
        for j in range(3):u()
        length=q.tell();code=q.read(u());end=q.tell();exc=u()
        for j in range(exc*5):u()
        traits('inline')
        yield labels[ix],code,(start,stack,middle,length,end,exc)

def add_bridge(raw,owner):
    global q
    q=io.BytesIO(raw);sym()
    key='__SFCodeObj'
    if ((22,''),key) in qualified:raise ValueError('Bridge already defined')
    slot=enc(len(m));obj=enc(qualified[((22,''),'Object')])
    edits=[(sp,ep,enc(len(s)+1)+raw[sp+len(enc(len(s))):ep]+enc(len(key))+key.encode()),
           (mp,me,enc(len(m)+1)+raw[mp+len(enc(len(m))):me]+b'\x07'+enc(ns.index((22,'')))+enc(len(s)))]
    for label,code,(start,stack,middle,length,end,exc) in methods():
        if label!=owner+'.init':continue
        assert not exc and code[:2]==b'\xd0\x30'
        code=code[:2]+b'\xd0\x5d'+obj+b'\x4a'+obj+b'\x00\x61'+slot+code[2:]
        edits.append((start,end,enc(max(stack,2))+raw[middle:length]+enc(len(code))+code))
    assert len(edits)==3
    pos,num,end=regions[owner]
    edits.append((pos,end,enc(num+1)+raw[pos+len(enc(num)):end]+slot+b'\x00\x00'+obj+b'\x00'))
    for a,b,replacement in sorted(edits,reverse=True):raw=raw[:a]+replacement+raw[b:]
    q=io.BytesIO(raw);sym()
    assert list(methods()) and q.tell()==len(raw) and regions[owner][1]==num+1
    return raw

def patch(raw,craft,scrap):
    global q
    q=io.BytesIO(raw);sym()
    root='ExamineMenu.' if craft else 'NewPipboy_InvPage.'
    targets={root+'EnterCrafting'} if craft else {root+n for n in
        ['onAddedToStage','OnEntry','SetVisibility','showQuantity','hideQuantity','toggleComponentViewMode']}
    if scrap:targets={'SecureTrade.onContainerOptionsDataUpdate','SecureTrade.isOpen','SecureTrade.onBackButton'}
    elif LEGENDARY and not craft:targets.update(['ItemCard_DescriptionEntry.PopulateEntries',root+'processProvider'])
    names=['P76App','attach','showBag','bagMode']
    if LEGENDARY:names.extend(['decorate','recipes','scrap','beforeExit','selection'])
    public=ns.index((22,''))
    added=b''.join(enc(len(k))+k.encode() for k in names)
    newq=b''.join(b'\x07'+enc(public)+enc(len(s)+i) for i in range(len(names)))
    changes=[(sp,ep,enc(len(s)+len(names))+raw[sp+len(enc(len(s))):ep]+added),
             (mp,me,enc(len(m)+len(names))+raw[mp+len(enc(len(m))):me]+newq)]
    app=b'\x60'+enc(len(m))
    manager=b'\x60'+enc(qualified[((22,'Shared.AS3.Data'),'BSUIDataManager')])
    def invoke(fn,args=b'',argc=1):
        return app+b'\xd0'+args+b'\x4f'+enc(len(m)+names.index(fn))+enc(argc)
    done=set()
    for label,code,(start,stack,middle,length,end,exc) in methods():
        if label not in targets:continue
        name=label.split('.')[-1]
        if name=='isOpen' and code[-1]==0x48:continue
        if label in done or exc or not code.startswith(b'\xd0\x30') or code[-1]!=0x47:raise ValueError(label)
        done.add(label)
        if name=='processProvider':
            code=code[:2]+invoke('selection',b'\xd1\xd2',3)+code[2:]
        elif name=='onBackButton':
            code=code[:2]+invoke('beforeExit')+code[2:]
        elif name=='PopulateEntries':
            # Pass a display-only copy to the existing item card. The original provider array stays untouched.
            call=app+b'\xd1\x46'+enc(len(m)+names.index('decorate'))+b'\x01\xd5'
            code=code[:2]+call+code[2:]
        else:
            if scrap:call=invoke('scrap',manager,2)
            elif name=='EnterCrafting':call=invoke('recipes',manager,2)
            elif name=='onAddedToStage':call=invoke('attach',manager,2)
            elif name in ('OnEntry','SetVisibility'):
                call=invoke('attach',manager,2)+invoke('showBag',b'\x26' if name=='OnEntry' else b'\xd1',2)
            else:call=invoke('bagMode')
            code=code[:-1]+call+code[-1:]
        changes.append((start,end,enc(max(stack,3))+raw[middle:length]+enc(len(code))+code))
    if done!=targets:raise ValueError('Menu code has changed')
    for i,j,rep in sorted(changes,reverse=True):raw=raw[:i]+rep+raw[j:]
    q=io.BytesIO(raw);sym()
    assert q.getvalue()[0:4]==b'\x10\x00\x2e\x00'
    assert len(list(methods()))>50 and q.tell()==len(raw)
    return raw

def field_tags():
    def rect(bounds):
        n=max(abs(x).bit_length() for x in bounds)+1
        bits=f"{n:05b}"+''.join(format(x&((1<<n)-1),f"0{n}b") for x in bounds)
        bits+="0"*((-len(bits))%8)
        return int(bits,2).to_bytes(len(bits)//8,'big')
    # Resolve the font at movie load, like the native inventory's outlined text fields.
    edit=struct.pack("<H",483)+rect((-40,10240,-40,2000))+b'\x8c\xb3$MAIN_Font\x00'
    edit+=struct.pack("<HIBHHHh",560,0xffffffff,0,0,0,0,20)
    edit+=b'\x00<p align="left"><font size="28" color="#ffffff"> </font></p>\x00'
    place=tag(26,struct.pack("<BHHB",6,1,483,0))
    clip=struct.pack("<HH",484,1)+place+tag(1,b'')+tag(0,b'')
    return [(37,edit),(39,clip)]

def movie(src,extra,key):
    scrap=key.endswith("/securetrade.swf")
    craft=key.endswith("/examinemenu.swf")
    parent=key.endswith("/newpipboymenu.swf")
    raw=bytearray();n=0
    add_field=not (parent or craft or scrap)
    originals=list(split_tags(src))
    symbols=None
    for k,data in originals:
        if k==-1:raw.extend(data);continue
        if k==76 and add_field:
            symbols=data
            data=struct.pack("<H",int.from_bytes(data[:2],"little")+1)+data[2:]+struct.pack("<H",484)+b"P76Glyph\x00"
        if k==82:
            n+=1
            if add_field:
                for typ,content in field_tags():raw.extend(tag(typ,content))
            if not parent:raw.extend(tag(82,extra))
            cut=data.index(b'\x00',4)+1
            script=data[cut:]
            if craft or parent or scrap:script=add_bridge(script,'SecureTrade' if scrap else ('ExamineMenu' if craft else 'NewPipBoyMenu'))
            data=data[:cut]+(script if parent else patch(script,craft,scrap))
        raw.extend(tag(k,data))
    assert n==1
    result=src[:4]+struct.pack('<I',len(raw)+8)+zlib.compress(raw,9)
    output=list(split_tags(result))
    if add_field:
        assert symbols is not None
        for item in field_tags():output.remove(item)
        i=next(i for i,t in enumerate(output) if t[0]==76)
        assert output[i][1][2:].startswith(symbols[2:]) and b'P76Glyph\0' in output[i][1]
        output[i]=(76,symbols)
    assert [t for t in output if t[0]!=82]==[t for t in originals if t[0]!=82]
    return result

def pack(entries):
    header=24+36*len(entries)
    index,body,files=b'',b'',b''
    for key,meta,data in entries:
        name=key.encode()
        files+=struct.pack('<H',len(name))+name
        index+=struct.pack('<I4sIIQIII',*meta[:4],header+len(body),0,len(data),0xbaadf00d)
        body+=data
    return struct.pack('<4sI4sIQ',b'BTDX',1,b'GNRL',len(entries),header+len(body))+index+body+files

def unpack(archive,menus):
    with archive.open("rb") as f:
        magic,v,kind,num,off=struct.unpack('<4sI4sIQ',f.read(24))
        assert (magic,v,kind)==(b'BTDX',1,b'GNRL')
        entries=[struct.unpack('<I4sIIQIII',f.read(36)) for i in range(num)]
        f.seek(off)
        names=[f.read(int.from_bytes(f.read(2),'little')).decode().lower().replace('\\','/') for e in entries]
        result={}
        for key in menus:
            meta=entries[names.index(key)]
            f.seek(meta[4])
            data=zlib.decompress(f.read(meta[5])) if meta[5] else f.read(meta[6])
            assert len(data)==meta[6]
            result[key]=(meta,data)
        return result

def main():
    flags=['-D','pocket76_legendary'] if LEGENDARY else []
    subprocess.run([str(HAXE),*flags,'-cp','src','-cp','work','-cp','tests','--main','Tests','--interp'],check=True)
    subprocess.run([str(HAXE),*flags,'-cp','src','-cp','work','-swf','work/pocket.swf','-swf-version','11.1','-D','swf-use-doabc','-D','no-swf-compress','-D','no-flash-override','-dce','full','P76App'],check=True)
    abc,=[v for k,v in split_tags(Path('work/pocket.swf').read_bytes()) if k==82]
    assert b'Game.GetInventory' in abc and b'Game.GetAS3Object' not in abc
    assert b'Game.GetPerks' in abc
    for key in [b'SecureTrade::OnItemSelected', b'Input.BeginInput', b'P76Menu', b'P76Inventory']:
        assert key not in abc
    if not LEGENDARY:
        assert set(HASHES)=={'interface/newpipboymenu.swf','interface/newpipboy_invpage.swf'}
        for name in (b'P76Book',b'P76BoxNames',b'P76Catalog',b'P76RecipeData',b'Game.GetPlayerInfo',
                     b'CharacterInfoData',b'HUDMessageProvider',b'pocket76known',b'CraftingMenuData',
                     b'card skipped',b'learned mark',b'ListInfoObject::entryListChange'):
            assert name not in abc, name
    files=unpack(GAME/'Data'/'SeventySix - Interface.ba2',list(HASHES))
    parts=[]
    for key,(meta,data) in files.items():
        if hashlib.sha256(data).hexdigest()!=HASHES[key]:
            raise ValueError('Unverified menu revision: '+key)
        patched=movie(data,abc,key)
        (Path('work')/('mod-'+Path(key).name)).write_bytes(patched)
        parts.append((key,meta,patched))
    path=OUT/'Pocket76.ba2'
    path.write_bytes(pack(parts))
    restored=unpack(path,files.keys())
    for key,meta,data in parts:
        assert restored[key][1]==data
    print('Verified',len(parts),'embedded menus, unchanged artwork, script tables and archive entries')

HASHES={'interface/newpipboymenu.swf':'d416146dfa0258f95c8e818273ccf66e7fc9cc0f63bd4195d87841ca13b9b2b1','interface/newpipboy_invpage.swf':'54a6d3cf4fe8efaade6a3e0a7707667e5d440efaa5bd3ade7b15e92bfc022c8b'}
if LEGENDARY:
    HASHES.update({'interface/securetrade.swf':'49d9da85d6a1c1a775bb16d3327e4c0f27f96ba187e583e5937eea873976a6fd','interface/examinemenu.swf':'6aa2b09646239861b4edaa952e0ddaee3fca0795bd2b2a199c68309ea334d987'})
if __name__=='__main__':main()
