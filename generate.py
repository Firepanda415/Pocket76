import struct,zlib,os,mmap,json
from pathlib import Path
from build import unpack
game=Path(os.environ.get('FALLOUT76_DIR',r'C:\Program Files (x86)\Steam\steamapps\common\Fallout76'))/'Data'
def read4(b,i=0):return int.from_bytes(b[i:i+4],'little')
def group(kind,repeat=None):
    with open(game/'SeventySix.esm','rb') as f,mmap.mmap(f.fileno(),0,access=mmap.ACCESS_READ) as raw:
        p=24+read4(raw,4)
        while p<len(raw) and raw[p+8:p+12]!=kind:
            if raw[p:p+4]!=b'GRUP' or read4(raw,p+4)<24:raise ValueError('bad header')
            p+=read4(raw,p+4)
        if p>=len(raw):return
        stop=p+read4(raw,p+4);p+=24
        while p<stop:
            sig,length,flags,id=struct.unpack_from('<4sIII',raw,p)
            if sig==b'GRUP':p+=24;continue
            rec=raw[p+24:p+24+length];p+=24+length
            if sig!=kind:continue
            if flags&0x40000:rec=zlib.decompress(rec[4:])
            i=0;result={}
            while i<len(rec):
                field,n=struct.unpack_from('<4sH',rec,i);i+=6
                if field==b"XXXX":n=read4(rec,i);field=rec[i+4:i+8];i+=10
                if field==repeat:result.setdefault(field,[]).append(rec[i:i+n])
                else:result[field]=rec[i:i+n]
                i+=n
            yield id,result

def strings(lang,ext):
    with open(game/'SeventySix - Localization.ba2','rb') as f:
        _,v,_,count,nt=struct.unpack('<4sI4sIQ',f.read(24))
        ents=[struct.unpack('<I4sIIQIII',f.read(36)) for i in range(count)]
        f.seek(nt)
        names=[f.read(int.from_bytes(f.read(2),'little')).decode().lower() for e in ents]
        off,pk,sz=ents[names.index('strings/seventysix_'+lang+'.'+ext)][4:7]
        f.seek(off)
        b=zlib.decompress(f.read(pk)) if pk else f.read(sz)
        n=read4(b)
        for i,p in struct.iter_unpack('<II',b[8:8+n*8]):
            j=p+8+n*8+(0 if ext=='strings' else 4)
            yield i,b[j:b.index(b'\0',j)].decode('utf8','replace')

langs=["en","zhhans","zhhant","de","es","esmx","fr","it","ja","ko","pl","ptbr","ru"]
ui=json.loads(Path("src/locale.json").read_text(encoding="utf8"))
assert list(ui)==langs
menuFiles=unpack(game/"SeventySix - Interface.ba2",["interface/translate_"+l+".txt" for l in langs])
def editor(r):return r.get(b'EDID',b'').rstrip(b'\0').decode('ascii','replace')
keywords={editor(r):i for i,r in group(b'KYWD')}
# The base item API supplies keyword IDs on weapons, but not on ammo or aid.
# Resolve those two sets against the installed language at build time.
def labels(kind,allowed):
    ids={keywords[k] for k in allowed}
    return {read4(r[b'FULL']) for i,r in group(kind) if b'FULL' in r and
            any(k in ids for k, in struct.iter_unpack('<I',r.get(b'KWDA',b'')))}
energyNames=labels(b'AMMO',['AmmoTypeEnergy'])
ballistic=labels(b'AMMO',['AmmoTypeBallistic'])
explosive=labels(b'AMMO',['AmmoTypeExplosive'])
cores=labels(b'AMMO',['AmmoTypeFusionCore'])
coreWeight,={struct.unpack_from('<f',r[b'DATA'],4)[0] for _,r in group(b'AMMO')
             if b'FULL' in r and read4(r[b'FULL']) in cores and b'DATA' in r}
assert coreWeight>0
ammo={read4(r[b'FULL']) for _,r in group(b'AMMO') if b'FULL' in r and b'DATA' in r
      and struct.unpack_from('<f',r[b'DATA'],4)[0]>0}
armorOnly=ammo-energyNames-ballistic-explosive
meds=labels(b'ALCH',['ObjectTypeChem','ObjectTypeStimpak'])
lookup=energyNames|armorOnly|explosive|meds
assert cores and cores<=energyNames and armorOnly
def emit(v):
    return json.dumps(v,ensure_ascii=False).replace('\u2028','\\u2028').replace('\u2029','\\u2029')

# PCRD points to incremental PERK rank records. Extract the actual card IDs
# and cumulative percentage points once, without loading any player's build.
cards=['ArmsKeeper','OrdnanceExpress','Bandolier','BatteriesIncluded','ThruHiker','TravelingPharmacy','PackRat']
byName={editor(r):(i,r[b'MNAM'][-2:]) for i,r in group(b'PCRD',b'MNAM') if editor(r) in {c+'Card' for c in cards}}
refs={read4(v) for _,rank in byName.values() for v in rank}
steps={i:round(-100*struct.unpack('<f',r[b'EPFD'])[0]) for i,r in group(b'PERK') if i in refs}
rules=['class P76Cards {',f'    public static inline var ORDNANCE={keywords["ObjectTypeOrdnance"]};',
       f'    public static inline var CHASSIS={keywords["ArmorPowerArmorChassis"]};',
       f'    public static inline var POWER={keywords["ArmorTypePower"]};',
       f'    public static inline var CORE_WEIGHT:Float={coreWeight};',
       f'    public static inline var ORDNANCE_CARD={byName["OrdnanceExpressCard"][0]};',
       '    public static function read(perks:Array<Dynamic>):Array<Int> {',
       '        var rates=[100,100,100,100,100,100,100];',
       '        for(p in perks){',
       '            if(p==null || p.equipped!=true || p.perkId==null)continue;',
       '            var id:Int=p.perkId;',
       '            switch(id){']
for idx,card in enumerate(cards):
    fid,rank=byName[card+'Card']
    a,b=[steps[read4(r)] for r in rank]
    assert 0<a<a+b<=90
    rules.append(f'                case {fid}: if(p.rank==2)rates[{idx}]={100-a-b}; else if(p.rank==1 && rates[{idx}]==100)rates[{idx}]={100-a};')
rules+=['                default:','            }','        }','        return rates;','    }','}']
Path('work/P76Cards.hx').write_text('\n'.join(rules)+'\n',encoding='utf8')

probes=[]
locale=['class P76Language {','    public static function words(idx:Int):Dynamic {','        return switch(idx){']
for i,lang in enumerate(langs):
    table={key:text.strip().lower() for key,text in strings(lang,'strings') if key in lookup and text.strip()}
    text=menuFiles['interface/translate_'+lang+'.txt'][1].decode('utf-16')
    menu=dict(line.split('\t',1) for line in text.splitlines() if '\t' in line)
    row=ui[lang].copy()
    assert set(row)==set(ui['en']) and all(row.values())
    def names(ids):return sorted({table[k] for k in ids if k in table})
    row['energyNames']=names(energyNames)
    row['armorOnlyNames']=names(armorOnly)
    row['coreNames']=names(cores)
    row['explosiveNames']=names(explosive)
    row['chemNames']=names(meds)
    assert row['energyNames']
    probes.append([menu[k] for k in ['$SCRAP','$INVENTORY','$Settings','$InventoryCategoryArmor']])
    locale.append(f"            case {i}: {emit(row)};")
assert len(set(tuple(p) for p in probes))==len(langs)
locale.extend(['            default: words(0);','        }','    }',
               '    public static function codes():Array<String>{return '+emit(langs)+';}',
               '    public static function probes():Array<Array<String>>{return '+emit(probes)+';}','}'])
Path('work/P76Language.hx').write_text('\n'.join(locale)+'\n',encoding='utf8')
print('Built category labels in',len(langs),'languages')
