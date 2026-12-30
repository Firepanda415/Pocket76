// The catalog comes from the local ESM. It never enters the HUD archive.
@:access(P76Check)
class AmmoTests {
    static var checks=0;
    static function check(ok:Bool,message:String):Void {
        if(!ok)throw message;
        checks++;
    }
    static inline function close(a:Float,b:Float):Bool return Math.abs(a-b)<0.00001;

    static function catalog():Void {
        var fixture:Dynamic=haxe.Json.parse(sys.io.File.getContent("work/ammo-cases.json"));
        var ammo:Array<Dynamic>=fixture.ammo;
        var locales:Array<Array<String>>=fixture.names;
        var weapons:Array<Dynamic>=fixture.weapons;
        var languages=P76Language.codes();
        check(ammo.length>0 && locales.length==languages.length,"missing ammo catalog");
        for(i in 0...languages.length){
            var words=P76Language.words(i);
            check(locales[i].length==ammo.length,"incomplete ammo labels "+languages[i]);
            for(j in 0...ammo.length){
                var item=ammo[j],name=locales[i][j];
                var expected=switch(item.kind){
                    case "AmmoTypeBallistic":P76Check.BALLISTIC;
                    case "AmmoTypeEnergy":P76Check.ENERGY;
                    case "AmmoTypeExplosive":P76Check.EXPLOSIVE_AMMO;
                    case "armorOnly":P76Check.ARMOR_ONLY;
                    default:throw "unknown perk group "+item.kind;
                };
                var label=name+(j%2==0?" (1,234)":"（1,234）");
                var hud:Array<Dynamic>=[{filterFlag:65536,text:label,count:1234,weight:item.weight*0.4}];
                var raw:Array<Dynamic>=[{filterFlag:65536,name:name,count:1234,weight:item.weight}];
                var audit=new P76Check(hud,raw,words);
                var mass:Float=item.weight*1234;
                check(close(audit.base[expected],mass) && close(audit.seen[expected],mass*0.4) &&
                    audit.armor.listedCores==(item.core?1234:0) &&
                    P76Logic.category(65536,label,words.energyNames)==(expected==P76Check.ENERGY?7:6),
                    "ammo classification "+languages[i]+" "+item.form);
            }
        }
        var ordnance=0,melee=0;
        for(w in weapons){
            // Identical labels on purpose. Only the weapon keyword is decisive.
            var hud:Array<Dynamic>=[{filterFlag:4,text:"grenade",weight:1,count:2}];
            var raw:Array<Dynamic>=[{filterFlag:4,name:"grenade",weight:1,count:2,keywords:w.keywords}];
            var audit=new P76Check(hud,raw,null);
            if(w.ordnance)ordnance++;
            if(w.melee)melee++;
            var expected=w.ordnance?P76Check.ORDNANCE:w.melee?P76Check.MELEE:P76Check.WEAPON;
            check(audit.base[expected]==2 &&
                audit.different[P76Check.WEAPON]==0,"weapon classification "+w.form);
        }
        check(ordnance>0 && melee>0 && ordnance+melee<weapons.length,"need ordnance, melee and controls");
        Sys.println(ammo.length+" ammo records x "+languages.length+" languages, "+ordnance+
            " ordnance weapons, "+melee+" melee weapons and "+(weapons.length-ordnance-melee)+" controls");
    }

    static function reductions():Void {
        var words=P76Language.words(0);
        // Use the same mass for each item so the perk choice cannot depend on weight.
        for(item in [
            {name:"Explosive Arrow",perk:0x3896e6,tab:6},
            {name:"Fusion Cell",perk:0x3896e2,tab:7},
            {name:"40mm Grenade Round",perk:P76Cards.ORDNANCE_CARD,tab:6},
            {name:"Weaponized Nuka-Cola Quantum Ammo",perk:P76Cards.ORDNANCE_CARD,tab:6},
            {name:"Nuka-Nuke",perk:0,tab:6},
            {name:"Camera Film",perk:0,tab:6}
        ]){
            for(rank in 0...3)for(pieces in 0...6){
                var hud:Array<Dynamic>=[{filterFlag:65536,text:item.name,weight:0.1,count:100}];
                var raw:Array<Dynamic>=[{filterFlag:65536,name:item.name,weight:1.,count:100}];
                for(i in 0...pieces)raw.push({equipState:1,legendary:true,armorSlots:1<<(11+i)});
                var cards:Array<Dynamic>=[{perkId:item.perk==0?0x3896e6:item.perk,rank:rank,equipped:rank>0}];
                var target=Math.max(10,100-20*pieces-(item.perk==0?0:45*rank));
                var audit=new P76Check(hud,raw,words);
                audit.verify(new P76Mass(hud,words.energyNames),cards,target);
                check(audit.result!=null && close(audit.result[item.tab],target),
                    item.name+" rank="+rank+" ammo armor="+pieces);
            }
        }
    }

    static function diagnostic():Void {
        var words=P76Language.words(0);
        var hud:Array<Dynamic>=[
            {filterFlag:65536,text:"Unrecognized private label",count:3,weight:2.},
            {filterFlag:65536,text:"Missile",count:2,weight:2.},
            {filterFlag:65536,text:"10mm Round",count:1000,weight:0.005},
            {filterFlag:4,text:"mine",count:2,weight:1.}
        ];
        var raw:Array<Dynamic>=[
            {filterFlag:4,name:"mine",count:2,weight:1.,keywords:[P76Cards.ORDNANCE]},
            {filterFlag:65536,name:"Missile",count:1,weight:2.},
            {filterFlag:65536,name:null,count:3,weight:9.},
            {filterFlag:65536,name:"10mm Round",count:1000,weight:0.005}
        ];
        var audit=new P76Check(hud,raw,words);
        var menu=new P76Mass(hud,words.energyNames);
        audit.verify(menu,[{perkId:0x3896e6,rank:2,equipped:true}],12.5);
        check(audit.result!=null && close(audit.result[6],10.5) && close(audit.result[0],2),
            "only verified ballistic ammo should change");
        var saved="";
        var store:Dynamic={load:function(k:String)return "",save:function(k:String,v:String){saved=v;return true;}};
        P76Log.update(store,1000,menu,12.5,new P76Mass(raw,words.energyNames,false),audit);
        var info:Dynamic=haxe.Json.parse(saved)[0].ammo;
        check(info.explosive.join(",")=="4,2,2" && info.ballistic.join(",")=="5,5,0" &&
            info.unknownStacks.join(",")=="1,1" && info.ordnanceRaw==2 &&
            saved.indexOf("Unrecognized")==-1,"anonymous ammo evidence before excluding unbalanced stacks");
    }

    static function meleeReductions():Void {
        var words=P76Language.words(0);
        // Mixed weapons share a tab. Melee and ranged reductions cap separately.
        for(martial in 0...4)for(keeper in 0...3)for(pieces in 0...6)for(explosives in [false,true]){
            var hud:Array<Dynamic>=[],raw:Array<Dynamic>=[];
            function weapon(weight:Float,tags:Array<Int>){
                hud.push({filterFlag:4,text:"same",count:1,weight:weight});
                raw.push({filterFlag:4,name:"same",count:1,weight:weight,keywords:tags});
            }
            weapon(40.,[0]); // ranged
            weapon(10.,[0x4a0a4]);
            weapon(20.,[0x4a0a5]);
            weapon(5.,[0x5240e,0x4a0a4]); // multiple qualifying tags only count once
            weapon(15.,[0x5240e]);
            weapon(6.,[P76Cards.ORDNANCE]);
            for(i in 0...pieces)raw.push({equipState:1,legendary:true,armorSlots:1<<(11+i)});
            raw.reverse();
            var cards:Array<Dynamic>=[
                {perkId:0x3e996d,rank:martial,equipped:martial>0},
                {perkId:0x6d51e7,rank:keeper,equipped:keeper>0},
                {perkId:P76Cards.ORDNANCE_CARD,rank:2,equipped:explosives}
            ];
            var common=[100.,50.,25.][keeper]-20*pieces;
            var expected=40*Math.max(10,common)/100+50*Math.max(10,common-20*martial)/100+
                         (explosives?0.6:6.);
            var checkWeights=new P76Check(hud,raw,words);
            checkWeights.verify(new P76Mass(hud,words.energyNames),cards,expected);
            check(checkWeights.result!=null && close(checkWeights.result[0],expected),
                "mixed melee rank="+martial+" arms="+keeper+" armor="+pieces+" throwables="+explosives);
        }
    }

    static function switchCards():Void {
        var words=P76Language.words(0);
        for(on in [false,true]){
            var previous=on?1.:0.1,now=on?0.1:1.;
            var hud:Array<Dynamic>=[],raw:Array<Dynamic>=[];
            function add(flag:Int,label:String,weight:Float,count:Int,old:Float,?tags:Array<Int>){
                hud.push({filterFlag:flag,text:label,weight:weight*old,count:count});
                raw.push({filterFlag:flag,name:label,weight:weight,count:count,keywords:tags});
            }
            add(65536,"10mm Round",0.05,200,previous);
            add(65536,"Fusion Cell",0.02,300,previous);
            add(65536,"unlisted",0.25,12,previous);
            add(4,"grenade",1.,7,previous,[P76Cards.ORDNANCE]);
            add(32,"rations",1.,50,on?0.1:1.);
            add(0,"keepsake",2.,1,1.);
            hud[5].isQuestItem=true;raw[5].questItem=true;
            var cards:Array<Dynamic>=[for(id in [0x3896e6,0x3896e2,P76Cards.ORDNANCE_CARD])
                {perkId:id,equipped:on,rank:2}];
            var expected=5.+26.*now;
            function run(target:Float){
                var c=new P76Check(hud,raw,words);
                c.verify(new P76Mass(hud,words.energyNames),cards,target);
                return c;
            }
            var result=run(expected);
            check(result.result!=null && result.excludedQuest && close(result.result[3],5.) &&
                close(result.result[0],7.*now) && close(result.result[6],13.*now) && close(result.result[7],6.*now),
                "independent food and ammunition updates in both directions "+on);
            check(run(expected+0.03).result==null,"no rounding to validate an unrecognized stack");
            raw[2].name="different";
            check(run(expected).result==null,"unrelated unrecognized stacks stay untouched");
            raw[2].name="unlisted";cards[2].equipped=!on;
            check(run(expected-7.*now+7.*previous).result==null,"different perk rates cannot identify ammunition");
        }
    }
    public static function run():Void {
        catalog();
        reductions();
        meleeReductions();
        diagnostic();
        switchCards();
        Sys.println(checks+" ammo checks passed");
    }
}
