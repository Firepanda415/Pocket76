import io,struct,zlib,re,os,mmap,json
from pathlib import Path
from build import LEGENDARY,unpack
game=Path(os.environ.get('FALLOUT76_DIR',r'C:\Program Files (x86)\Steam\steamapps\common\Fallout76'))/'Data'
if LEGENDARY:
    source=(Path(os.environ.get('FALLOUT76_PLANNER',r'..\fallout-76-character-planner'))/'web'/'catalog.js').read_text(encoding='utf-8-sig')
    deck=json.loads(source[source.index('{'):].strip().rstrip(';'))
    mods=deck["mods"]
def read4(b,i=0):return int.from_bytes(b[i:i+4],'little')
def group(kind):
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
                result[field]=rec[i:i+n];i+=n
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

if LEGENDARY:
    assert deck['version']=='1.7.28.16'
    aliases={
     '52414f':'25% weapon speed|weapon speed +25%|25% faster fire rate|fire rate +25%|射速加快25%|射速+25%|武器速度+25%|+25%武器速度|25%射速|25%开火速度|攻击速度+25%',
     '1a7bda':'40% faster swing speed|40% weapon speed|40%武器速度|挥击速度+40%|攻击速度+40%',
     '524150':'15% reload speed|15% faster reload|换弹速度+15%|装填速度+15%|15%装填速度|15%换弹速度|15%重新装填速度',
     '524154':'V.A.T.S. action point cost|V.A.T.S. AP cost|35% less Action Point Cost|V.A.T.S.行动点消耗|V.A.T.S.行动点数消耗|V.A.T.S.行动点花费|行动点消耗-35%|行动点数消耗-35%|35%行动点消耗',
     '524153':'V.A.T.S. hit chance|V.A.T.S.命中率|V.A.T.S.命中几率',
     '7aca07':'20% weak point damage|20% weak spot damage|weak point damage+20%|20% damage when targeting|20%弱点伤害|弱点伤害+20%|对弱点造成的伤害增加20%|对弱点的伤害+20%',
     '4f577d':'per Onslaught stack, +9 max stacks|最大叠加层数+9|最大叠加次数+9|猛攻上限+9|最大层数+9|Damage increases after each consecutive hit|连续命中同一目标',
     '4ed02c':'50% limb damage|limb damage +50%|50%肢体伤害|肢体伤害+50%|50%部位伤害|部位伤害+50%',
     '4f6ab1':'300% ammo capacity|ammo capacity +300%|300% magazine|quadruple ammo|300%弹药容量|弹药容量+300%|弹匣容量+300%|300%弹匣容量|弹药容量提升至4倍|弹药容量变为四倍',
     '4f5771':'bullets explode|projectiles explode|子弹爆炸|子弹会爆炸|子弹会造成爆炸|20%爆炸伤害|20% explosive damage',
     '52414c':'critical charge|bonus V.A.T.S. critical charge|暴击充能|暴击条填充|暴击计量条填充|暴击表填充',
     '52414b':'50% critical damage|50%暴击伤害|暴击伤害+50%',
     '4f6aa0':'damage increases as health decreases|damage as health decreases|生命值越低伤害越高|生命值降低时提高伤害|生命值降低时增加伤害|伤害随着生命值的减少',
     '527f84':'restore 2% health|restore 2% of your health|恢复2%生命值|恢复2%的生命值',
     '5281b4':'50% armor penetration|穿透50%|50%护甲穿透|护甲穿透+50%',
     '4f6d76':'1 projectile|1枚投射物|多发射一枚|额外发射一颗',
     '792979':'condition above 100%|weapon condition is above|当武器耐久度高于100%|耐久度超过100%',
     '52414a':'except END|除了耐力|耐力除外|除耐力外',
     '524152':'90% reduced weight|90% weight|重量降低90%|重量-90%|90%重量',
     '37f7d9':'breaks 50% slower|50% slower break|损坏速度减缓50%|损坏速度降低50%',
     '7acb0b':'critical hits restore|暴击时恢复|暴击可恢复'
    }
    shared={
     "Belted":"ammo weight|ammo weighs|弹药重量|弹药减重",
     "Arms Keeper's":"weapon weights|weapons weigh|weapon weight|武器重量|武器减重",
     "Thru-hiker's":"food, drink, and chem|food, drink and chem|食物、饮料和药|食物、饮品和药|食品、饮料和药",
     "Pack Rat's":"junk weight|junk items weigh|垃圾重量|垃圾减重",
     "Limit-Breaking":"cost of critical hits|critical hit cost|暴击消耗|暴击所需|暴击费用",
     "Overeater's":"damage reduction as you fill|伤害减免随着你饥饿|饱食度和水分越高",
     "Powered":"action point regen|action point refresh speed|行动点恢复速度|行动点数恢复速度",
     "Vanguard's":"resistance the higher your health|生命值越高伤害抗性|生命值越高获得的伤害抗性",
     "Bolstering":"resistance the lower your health|生命值越低伤害抗性|生命值越低获得的伤害抗性",
     "Sentinel's":"while standing still|站立不动时|站着不动时",
     "Troubleshooter's":"damage from robots|机器人造成的伤害|来自机器人的伤害|damage to robots|对机器人的伤害",
     "Ranger's":"ranged weapon damage|远程武器伤害",
     "Reflective":"incoming damage back|反射受到伤害|反射受到的伤害",
    }
    mg=dict(group(b'MGEF'));enchant=dict(group(b'ENCH'))
langs=["en","zhhans","zhhant","de","es","esmx","fr","it","ja","ko","pl","ptbr","ru"]
ui=json.loads(Path("src/locale.json").read_text(encoding="utf8"))
assert list(ui)==langs
menuFiles=unpack(game/"SeventySix - Interface.ba2",["interface/translate_"+l+".txt" for l in langs])
if LEGENDARY:
    omod={format(i,'x'):r for i,r in group(b'OMOD')}
energyKeyword=next(i for i,r in group(b'KYWD') if r.get(b'EDID',b'').rstrip(b'\x00')==b'AmmoTypeEnergy')
energyNames={read4(r[b'FULL']) for i,r in group(b'AMMO') if b'FULL' in r and (energyKeyword,) in struct.iter_unpack('<I',r.get(b'KWDA',b''))}
if LEGENDARY:
    shards={i:r for i,r in group(b'MISC') if b'LegendaryShard' in r.get(b'EDID',b'') and b'FULL' in r}
    recipes={}
    links={}
    for i,r in group(b'COBJ'):
        output=read4(r.get(b'CNAM',b''))
        if output in shards and read4(r.get(b'BNAM',b''))==0x12ff2:
            recipes[output]=i
        ingredients=r.get(b'FVPA',b'')
        for off in range(0,len(ingredients)-11,12):
            ingredient=read4(ingredients,off)
            if ingredient in shards:links[output]=ingredient
ammoRows=[]
for i,r in group(b'AMMO'):
    if b'FULL' not in r or len(r.get(b'DATA',b''))<8:continue
    mass=round(struct.unpack_from('<f',r[b'DATA'],4)[0],6)
    if mass<=0:continue
    keywords={kw for kw, in struct.iter_unpack('<I',r.get(b'KWDA',b''))}
    kind=next((n for kw,n in [(0x3896dd,7),(0x3896de,6),(0x3f1220,9),(0x3896df,10)] if kw in keywords),0)
    if kind:ammoRows.append((i,read4(r[b'FULL']),kind,mass))
if LEGENDARY:
    wanted={read4(omod[m['id']][b'FULL']) for m in mods}|energyNames|{read4(r[b'FULL']) for r in shards.values()}
    learned=next(read4(r[b'DATA']) for _,r in group(b'GMST') if r.get(b'EDID')==b'sNewRecipeLearned\0')
    wanted.add(learned)
    wanted.update(r[1] for r in ammoRows)
    wanted.update(read4(v.get(b'DNAM',b'')) for v in mg.values())
    wantedDesc={read4(omod[m['id']][b'DESC']) for m in mods}
else:
    wanted=energyNames|{r[1] for r in ammoRows}
official=[];descriptions=[];probes=[]
locale=['class P76Language {','    public static function words(idx:Int):Dynamic {','        return switch(idx){']
def quote(v):
    return json.dumps(v,ensure_ascii=False).replace('\u2028','\\u2028').replace('\u2029','\\u2029')
def emit(v):
    return quote(v)
for i,lang in enumerate(langs):
    table={k:v for k,v in strings(lang,'strings') if k in wanted}
    official.append(table)
    if LEGENDARY:descriptions.append({k:v for k,v in strings(lang,'dlstrings') if k in wantedDesc})
    menu=dict(z.split('\t',1) for z in menuFiles["interface/translate_"+lang+".txt"][1].decode('utf-16').splitlines() if '\t' in z)
    row=ui[lang].copy()
    assert set(row)==set(ui['en']) and all(row.values())
    row['categories']=[menu["$InventoryCategory"+name] for name in ['Weapons','Armor','Apparel','FoodWater','Aid','Junk']]+[row['ammo'],row['energy'],row['other']]
    row['unit']=menu['$wt']
    row['energyNames']=sorted({table[x].strip().lower() for x in energyNames if table.get(x)})
    row['code']=lang
    if LEGENDARY:row['unlock']=table[learned]
    else:row.pop('learned',None)
    row['native']=['English','简体中文','繁體中文','Deutsch','Español','Español (Latinoamérica)','Français','Italiano','日本語','한국어','Polski','Português (Brasil)','Русский'][i]
    probes.append([menu[k] for k in ['$SCRAP','$INVENTORY','$Settings','$InventoryCategoryArmor']])
    locale.append(f"            case {i}: {emit(row)};")
assert len(set(tuple(p) for p in probes))==len(langs)
locale.extend(['            default: words(0);','        }','    }',
               '    public static function codes():Array<String>{return '+quote(langs)+';}',
               '    public static function probes():Array<Array<String>>{return '+quote(probes)+';}','}'])
Path('work/P76Language.hx').write_text('\n'.join(locale)+'\n',encoding='utf8')
lines=['class P76AmmoData {']
for lang,loc in enumerate(official):
    lines.append(f"    static function part{lang}(map:Dynamic):Void "+'{')
    values={}
    for id,key,kind,mass in sorted(ammoRows,reverse=True):
        name=loc.get(key,'').strip().lower()
        if name:values[name]=(kind,mass)
    for name,(kind,mass) in values.items():
        lines.append(f"        Reflect.setField(map,{quote(name)},"+'{kind:'+str(kind)+',mass:'+str(mass)+'});')
    lines.append('    }')
lines.append("    public static function read(lang:Int):Dynamic {var map:Dynamic={};switch(lang){")
for n in range(len(langs)):lines.append(f"        case {n}:part{n}(map);")
lines.extend(["        default:part0(map);","    } return map;}","}"])
Path('work/P76AmmoData.hx').write_text('\n'.join(lines),encoding='utf8')
if not LEGENDARY:
    print('Built weight data in',len(langs),'languages')
    raise SystemExit(0)
result=[]
for mod in mods:
    mid=mod['id'];r=omod[mid];en,zh=mod['n']
    names=[loc.get(read4(r[b'FULL']),'').strip('"') or en for loc in official]
    effect=[loc.get(read4(r[b'DESC']),'').strip() for loc in descriptions]
    for col in range(len(effect)):
        if not effect[col] or '<' in effect[col]:
            effect[col]=mod['d'][1 if col in (1,2) else 0]
    extra=aliases.get(mid,'').split('|')+shared.get(en,'').split('|')
    a=list(mod['d'])+extra+effect
    if en in ['Endurance','Charisma','Luck','Strength','Intelligence','Perception','Agility']:
        pts="3" if mod['k'] in ('RM','R','M') else "2"
        a.extend([pts+en,pts+zh,zh+pts,en+pts])
    d=r[b'DATA']
    for off in range(len(d)-read4(d,4)*24,len(d),24):
        ench=enchant.get(read4(d,off+12),{})
        magic=mg.get(read4(ench.get(b'EFID',b'')),{})
        desc=read4(magic.get(b'DNAM',b''))
        for loc in official[:3]:
            simple=re.split(r'<[^>]*>',loc.get(desc,''))
            for frag in simple:
                frag=frag.strip(' %.。,，+-')
                if len(frag)>=(13 if frag.isascii() else 7) and '当前不可用' not in frag and 'currently unavailable' not in frag.lower() and 'Onslaught stack' not in frag and '猛攻' not in frag and '远距离目标' not in frag:
                    a.append(frag)
    box=links.get(int(mid,16))
    if box not in recipes:continue
    boxNames=[loc.get(read4(shards[box][b'FULL']),'').strip() for loc in official]
    result.append(dict(number=int(mid,16),box=box,recipe=recipes[box],k=mod['k'],t=mod['t'],names=names,boxes=boxNames,aliases=list(dict.fromkeys(x for x in a if x))))
assert len(result)==len(set(r['number'] for r in result))==237, len(result)
assert all(x['boxes'][0] and x['boxes'][1] for x in result)
# Build the lookup once instead of normalizing every recipe in Scaleform on each menu open.
def lookup(rows):
    result={}
    for key,id in rows:
        if key in result and result[key]!=id:result[key]=0
        else:result[key]=id
    return result
indexes=[]
for lang in range(len(langs)):
    boxes=[];names=[]
    for r in result:
        for key,dst in [('boxes',boxes),('names',names)]:
            s=re.sub(r'[¬★☆✪*]','',r[key][lang]).strip().lower()
            if not s:continue
            for t in (0,r["t"]):dst.append(("t"+str(t)+s,r["box"]))
    index=lookup(names)
    index.update(lookup(boxes))
    indexes.append(index)
numbers=lookup(('i'+str(r[k]),r['box']) for r in result for k in ['number','box','recipe'])
idx=['class P76RecipeData {']
for i,table in enumerate(indexes+[numbers]):
    idx.append(f"    static function part{i}(out:Dynamic):Void "+'{')
    for key,number in table.items():
        if number:idx.append("        Reflect.setField(out,"+quote(key)+","+str(number)+");")
    idx.append("    }")
idx.append("    public static function read(locale:Int):Dynamic {var out:Dynamic={};switch(locale){")
for i in range(len(indexes)):idx.append(f"        case {i}:part{i}(out);")
idx.extend(["        default:part0(out);","    }",f"    part{len(indexes)}(out);return out;","    }","}"])
Path('work/P76RecipeData.hx').write_text('\n'.join(idx),encoding='utf8')
# Match the same localized strings passed to the crafting list, including the game's star glyph.
raw=['class P76BoxNames {']
for lang in range(len(langs)):
    table=lookup((r["boxes"][lang],r["box"]) for r in result if r["boxes"][lang])
    pairs=[(name,box) for name,box in table.items() if box]
    raw.append(f'    static function lang{lang}(s:String):Int '+ '{')
    for name,box in pairs:
        raw.append('        if(s=='+quote(name)+')return '+str(box)+';')
    raw.append('        return 0;\n    }')
raw.append('    public static function exact(lang:Int,s:String):Int {return switch(lang){')
for i in range(len(langs)):raw.append(f'        case {i}:lang{i}(s);')
raw.extend(['        default:0;','    };}','}'])
Path('work/P76BoxNames.hx').write_text('\n'.join(raw),encoding='utf8')
Path('work/rules.json').write_text(json.dumps(result,ensure_ascii=False,separators=(',',':')),encoding='utf-8')
result.sort(key=lambda item:(item["t"],item["names"][0],item['k']))
pieces=[quote(result[i:i+10]) for i in range(0,len(result),10)]
code=["class P76Catalog {"]
for i,chunk in enumerate(pieces):
    code.append(f"    static function part{i}():Array<Dynamic> {{return {chunk};}}")
code.extend(["    public static function read():Array<Dynamic> {","        var data:Array<Dynamic>=[];"])
for i in range(len(pieces)):
    code.append(f"        for(item in part{i}())data.push(item);")
code.extend(["        return data;","    }","}"])
Path('work/P76Catalog.hx').write_text('\n'.join(code)+'\n',encoding='utf8')
print('Built',len(result),'effects,',len(set(r['box'] for r in result)),'craftable legendary boxes in',len(langs),'languages')
