from pathlib import Path
import argparse, io, zlib, struct, os, subprocess

ROOT=Path(__file__).resolve().parent
os.chdir(ROOT)
HAXE=Path(os.environ.get("HAXE_EXE",r".tools\haxe\haxe_20250509143529_e0b355c\haxe.exe"))
OUT=ROOT/"dist"
OUT.mkdir(exist_ok=True)
Path("work").mkdir(exist_ok=True)
def read4(b,i=0):return int.from_bytes(b[i:i+4],"little")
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

HUD_PATH = 'interface/Pocket76.swfxl'

def hud_movie(swf, diagnostics=False):
    # Use our MovieClip as the document class. xScal binds the code object on
    # the root, before ADDED_TO_STAGE. No shared Boot instance or game SWF.
    parts=list(split_tags(swf))
    assert sum(t==82 for t,_ in parts)==1 and sum(t==76 for t,_ in parts)==1
    symbols=struct.pack('<HH',2,0)+b'P76Hud\0'+struct.pack('<H',484)+b'P76Glyph\0'
    body=bytearray()
    for t,data in parts:
        if t==-1:
            body.extend(data)
            continue
        if t==76:
            assert data[:4]==b'\x01\x00\x00\x00'
            for kind,payload in field_tags():
                body.extend(tag(kind,payload))
            data=symbols
        body.extend(tag(t,data))
    result=b'CWS'+swf[3:4]+struct.pack('<I',8+len(body))+zlib.compress(body,9)
    tags=list(split_tags(result))
    assert (76,symbols) in tags and all(item in tags for item in field_tags())
    abc,=[data for t,data in tags if t==82]
    assert (b'P76Debug' in abc)==diagnostics
    for marker in (b'audit self-test', b'independent sum=', b'weight rows=', b' missing_tags=', b'draw x='):
        assert (marker in abc)==diagnostics,marker
    for key in (b'P76Hud',b'__SFCodeObj',b'callAsObject',b'subscribe',b'unsubscribe',
                b'Game.GetHUDState',b'Game.GetHUDInventory',b'Game.GetCharacter',
                b'Game.GetInventory',b'Game.GetPerks',b'P76Check',b'MenuStackData',b'HUDModeData',
                b'Pip-Boy read #',b'Pip-Boy close #',b'ENTER_FRAME',b'getTimer'):
        assert key in abc,key
    for key in (b'PageTabData',b'PipBoyChangesProvider',b'ButtonBarData',b'P76PageSignal',
                b'NewPipBoyMenu',b'NewPipboy_InvPage',b'__SFCodeObj.call',
                b'Game.GetAS3Object',b'Input.BeginInput',b'CSL.swf',b'P76Snapshot',b'P76AmmoData',b'P76Book'):
        assert key not in abc,key
    return result

def archive(data):
    def crc(text):
        return zlib.crc32(text.lower().encode(),0xffffffff)^0xffffffff
    folder,leaf=HUD_PATH.split('/')
    stem,ext=leaf.split('.')
    # BA2's extension field is only four bytes. xScal discovers HUD mods
    # by the complete name in the string table.
    meta=(crc(stem),ext.encode()[:4],crc(folder),0x100100)
    return pack([(HUD_PATH,meta,data)])

def main():
    parser=argparse.ArgumentParser()
    parser.add_argument('--diagnostics',action='store_true')
    parser.add_argument('--debug-label',default='DEV')
    args=parser.parse_args()
    diagnostics=args.diagnostics
    base=[str(HAXE),'-cp','src','-cp','work']
    if diagnostics:
        label=args.debug_label
        if not (label.isascii() and label.isalnum() and len(label)<=12):
            parser.error('debug label must be 1-12 ASCII letters or digits')
        Path('work/P76DebugLabel.hx').write_text(
            f'class P76DebugLabel {{ public static inline var value="{label}"; }}\n', encoding='ascii')
        base.extend(['-D','p76_diagnostics'])
    subprocess.run([*base,'-cp','tests','--main','Tests','--interp'],check=True)
    subprocess.run([*base,'-cp','tests','--main','RecoveryChecks','--interp'],check=True)
    temp=Path('work/pocket-debug.swf' if diagnostics else 'work/pocket.swf')
    subprocess.run([*base,'P76Hud','-swf',str(temp),'-D','swf-header=1280:720:30',
                    '-swf-version','11.1','-D','swf-use-doabc','-D','no-swf-compress',
                    '-D','no-flash-override','-dce','full'],check=True)
    movie=hud_movie(temp.read_bytes(),diagnostics)
    path=OUT/('Pocket76InventoryTest.ba2' if diagnostics else 'Pocket76.ba2')
    path.write_bytes(archive(movie))
    key=HUD_PATH.lower()
    assert read4(path.read_bytes(),12)==1 and unpack(path,[key])[key][1]==movie
    print('Verified one standalone asset:',HUD_PATH)

if __name__=='__main__':main()
