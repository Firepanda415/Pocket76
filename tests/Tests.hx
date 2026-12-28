class Tests {
    static var n=0;
    static function check(ok:Bool,msg:String){
        if(!ok)throw msg;
        n++;
    }
    static function close(a:Float,b:Float):Bool{return Math.abs(a-b)<1e-6;}
    static function main(){
        for(i in 0...13){
            var words=P76Language.words(i);
            check(P76Logic.detect(P76Language.probes()[i])==i,"language "+i);
            check(words.short.length==10 && words.display.length==10,"labels "+i);
            var names:Array<String>=words.energyNames;
            check(names.length>0 && P76Logic.category(65536,names[0]+" (1,234)",names)==7,"localized ammo "+i);
        }
        var energy:Array<String>=P76Language.words(0).energyNames;
        var flags=[4,8,16,32,64,16384,65536,65536,0];
        var rows:Array<Dynamic>=[];
        for(i in 0...9)rows.push({text:i==7?"Fusion Cell":"duplicate",filterFlag:flags[i],weight:i+0.125,count:2});
        var first=new P76Mass(rows,energy);
        for(i in 0...9)check(close(first.sums[i],2*(i+0.125)),"category "+i);
        rows.reverse();
        check(close(first.total,74.25) && first.sums.join(",")==new P76Mass(rows,energy).sums.join(","),"order-independent, same names");
        check(new P76Mass([],energy).total==0,"empty");
        check(new P76Mass([{count:25,weight:2.5,isWeightless:true}],energy).total==0,"weightless");
        var broken:Array<Dynamic>=[null,{count:-1,weight:2},{weight:Math.NaN,count:1},{count:2,weight:Math.POSITIVE_INFINITY},{weight:0.5,count:3}];
        var valid=new P76Mass(broken,energy);
        check(valid.invalid==4 && valid.total==1.5 && valid.sums[8]==1.5,"bad rows do not poison valid sums");
        check(new P76Mass([{text:"Fuel",weight:0.003,count:1500,filterFlag:65536}],energy).total==4.5,"round only at display");
        check(P76Logic.category(256,"Drink",energy)==3 && P76Logic.category(0,"",energy)==8,"drink and other");
        check(P76Logic.category(65536,"聚变核心（12）",P76Language.words(1).energyNames)==7,"wide count punctuation");
        check(P76Logic.category(65536,"Cell (Special)",["cell (special)"])==7,"name parentheses");
        check(P76Logic.category(65536,"Cell (2 050)",["cell"])==7,"space grouping");
        check(!P76Logic.finite(Math.NaN) && !P76Logic.finite(Math.POSITIVE_INFINITY) &&
            !P76Logic.finite(Math.NEGATIVE_INFINITY) && P76Logic.finite(0.),"finite without Boot");

        // Same collection across arbitrary equipment choices. No ratio, player
        // level, cap or number of equipped pieces should change the given mass.
        for(equipped in 0...7){
            for(rate in [0.,0.1,0.18,0.25,0.48,0.55,0.66,0.8,1.]){
                var load:Array<Dynamic>=[{text:"sidearm",filterFlag:4,count:2,weight:rate*4},
                    {text:"heavy",filterFlag:4,count:1,weight:9.75},
                    {text:"soup",filterFlag:32,count:7,weight:0.1},
                    {text:"meds",filterFlag:64,count:2,weight:1.5},
                    {text:"junk",filterFlag:16384,count:15,weight:rate}];
                for(a in 0...equipped)load.push({text:"armor",filterFlag:8,count:1,weight:0.25,equipState:1});
                var result=new P76Mass(load,energy);
                check(close(result.sums[0],9.75+8*rate) && close(result.sums[1],0.25*equipped) &&
                    close(result.sums[3],0.7) && result.sums[4]==3 && close(result.sums[5],15*rate),
                    "independent unit weights "+equipped+" "+rate);
            }
        }
        var now=1800000000000.;
        var words=P76Language.words(0);
        var cards:Array<Dynamic>=[{perkId:0x6d51e7,rank:1,equipped:true},
            {perkId:0x3896e6,rank:1,equipped:true},{perkId:0x3896e2,rank:1,equipped:true},
            {perkId:0x391f0d,rank:2,equipped:true},{perkId:0x10bcce,rank:2,equipped:true}];
        check(P76Cards.read(cards).join(",")=="50,10,55,55,100,10,100","cumulative perk ranks from installed game");
        var hud:Array<Dynamic>=[],raw:Array<Dynamic>=[];
        function add(flag:Int,name:String,mass:Float,display:Float,count:Int,?tags:Array<Int>){
            var id=hud.length+10;
            hud.push({serverHandleID:id,filterFlag:flag,text:name,weight:display,count:count});
            raw.push({handle:id,filterFlag:flag,name:name,weight:mass,count:count,keywords:tags});
        }
        function audit(current:Float):P76Check{
            var info=new P76Check(hud,raw,words);
            info.verify(new P76Mass(hud,energy),cards,current);
            return info;
        }
        add(4,"same",1,1,30,[P76Cards.ORDNANCE]);
        add(4,"same",1,0.5,8,[0x4a0a6]);
        add(64,"Stimpak",0.38,0.38,100);
        add(64,"other",1,1,5);
        add(65536,"Missile",2,2,10);
        add(65536,"Camera Film",0.005,0.002,100);
        raw.reverse();
        var rebuilt=audit(18.3);
        check(rebuilt.result!=null && close(rebuilt.total,18.3) && close(rebuilt.result[0],7) &&
              close(rebuilt.result[4],8.8) && close(rebuilt.result[6],2.5),"stack classes, film without armor and non-chem aid");
        check(hud[0].weight==1 && raw[0].weight==0.005,"grouping does not alter either input");
        check(audit(44).result==null,"no unexplained redistribution");
        raw.push(raw[raw.length-1]);
        check(audit(18).status=="inventory_changed","extra base stack");
        raw.pop();hud.push(hud[0]);
        check(audit(18).status=="inventory_changed","extra HUD stack");
        hud.pop();hud[0].count=3;
        check(audit(15.3).status=="inventory_changed","unmatched count");
        hud[0].count=29;hud[1].count=9;
        check(audit(18).status=="inventory_changed","same counts in total but different stack sizes");
        hud=[];raw=[];
        add(4,"grenade",1,1,12,[P76Cards.ORDNANCE]);
        add(64,"Stimpak",0.38,0.38,10);
        hud[1].text="renamed";
        var isolated=audit(5.);
        check(isolated.result!=null && close(isolated.result[0],1.2) && close(isolated.result[4],3.8),
            "unrecognized HUD aid leaves aid unchanged and allows ordnance correction");
        raw[0].keywords=null;
        raw[0].weaponType=10;
        hud[1].text="Stimpak";
        isolated=audit(12.38);
        check(isolated.result!=null && close(isolated.result[0],12) && close(isolated.result[4],0.38) &&
              isolated.describe().indexOf("missing_tags=1")>=0,"untagged throwable leaves weapons alone");
        raw[0].weaponType=8;
        check(audit(6.38).result!=null,"ordinary firearm needs no thrown weapon keyword");
        hud=[];raw=[];
        add(4,"gun",20,10,1,[0xf4aea]);
        add(4,"other gun",10,1,1,[0xf4aea]);
        add(65536,".308 Round",0.01,0.0055,3000);
        add(65536,"Fusion Cell",0.01,0.001,12000);
        add(16384,"junk",0.5,0.5,12);
        for(i in 0...5)raw.push({equipState:1,legendary:true,armorSlots:1<<(i+11)});
        var mixed=audit(24.3);
        check(mixed.result!=null && close(mixed.result[0],3) && close(mixed.result[6],3) &&
            close(mixed.result[7],12) && close(mixed.result[5],6),"mixed weapon and ammo rows over unchanged junk");
        for(x in hud)Reflect.deleteField(x,"serverHandleID");
        for(x in raw)Reflect.deleteField(x,"handle");
        hud[1].weight=5;hud[3].weight=0.0055;
        raw.reverse();
        var stale=audit(24.3);
        check(stale.result!=null && close(stale.total,24) && close(stale.result[0],3) &&
              close(stale.result[7],12),"fully stale rows without server IDs");
        raw.reverse();
        var absent=new P76Check(hud,raw,words);
        absent.verify(new P76Mass(hud,energy),null,24.3);
        check(absent.status=="cards_missing" && absent.result==null,"missing cards are not an empty loadout");
        raw.pop();
        check(audit(24.3).result==null,"do not exceed equipped slot count");
        check(audit(30.3).result!=null,"equipment removal can raise a group");
        hud=[];raw=[];
        add(4,"gun",10,1,1,[0xf4aea]);
        add(65536,"Fusion Cell",0.01,0.0015,1000);
        for(i in 0...2)raw.push({equipState:1,legendary:true,armorSlots:1<<(i+11)});
        var tie=audit(8.5);
        check(tie.ambiguous && tie.result==null,"equal totals with different category weights remain unresolved");
        // Equal-width steps in two different groups can almost cancel. The
        // close alternative has one fewer weapon and one more ammo piece.
        hud=[];raw=[];
        add(4,"heavy",25,2.5,4,[0xf4aea]);
        add(65536,"10mm Round",0.005,0.005,8000);
        add(65536,"Camera Film",0.005,0.005,200);
        add(65536,"Fusion Core",3,0.3,22);
        add(8,"frame",10,13,1,[P76Cards.CHASSIS]);
        cards=[{perkId:0x3896e6,rank:2,equipped:false}];
        for(i in 0...5)raw.push({equipState:1,legendary:true,armorSlots:1<<(i+11)});
        for(bandolier in [false,true]){
            cards[0].equipped=bandolier;
            for(w in [2,1,0]){
                var rounds=(bandolier?4.:16.)+0.4;
                var weapon=100-20*w;
                var expected=13+25.2+rounds+weapon;
                var t=audit(expected+0.002);
                check(t.result!=null && close(t.result[0],weapon) && close(t.result[1],13) &&
                      close(t.result[6],rounds) && close(t.result[7],25.2),"armor and core accounting "+w+" "+bandolier);
            }
        }
        for(i in 0...5)raw.pop();
        check(close(audit(181).total,181),"no armor pieces, bandolier only");
        cards[0].equipped=false;
        check(close(audit(217).total,217),"no armor pieces and no perks");
        raw[4].keywords=[];
        check(close(audit(220).total,220),"no chassis keyword means no core subtraction");
        raw[4].keywords=[P76Cards.CHASSIS];
        hud[4].weight=16;
        check(close(audit(223).total,223),"one frame cannot contain two cores");
        hud[4].weight=11;
        check(close(audit(218).total,218),"unrelated armor gap cannot consume part of a core");
        hud[4].weight=10;
        check(close(audit(217).total,217),"loose cores still counted when no installed core is present");
        // Entering power armor moves the chassis to Misc. Normal armor may
        // still have equip flags briefly, but only active suit pieces count.
        hud=[];raw=[];
        add(4,"heavy",100,10,1,[0xf4aea]);
        add(65536,"Fusion Core",3,0.3,2);
        add(0,"frame",1,8,1,[P76Cards.CHASSIS]);
        raw.push({filterFlag:8,count:1,weight:4.,equipState:1,keywords:[P76Cards.POWER],legendary:true,armorSlots:1<<12});
        raw.push({filterFlag:8,count:1,weight:2.,equipState:1,keywords:[],legendary:true,armorSlots:1<<13});
        hud.push({filterFlag:8,count:1,weight:2.});
        function suit(current:Float):P76Check {
            var t=new P76Check(hud,raw,words,true);
            t.verify(new P76Mass(hud,energy),cards,current);
            return t;
        }
        var pa=suit(93);
        check(pa.result!=null && close(pa.result[0],80) && close(pa.result[7],6) &&
              close(pa.result[8],5),"worn frame and loose cores are charged once");
        check(suit(73).result==null,"normal armor cannot grant a second reduction inside PA");
        check(audit(76).result==null,"power armor cannot contribute when walking");
        raw[3].weight=2;add(8,"removed piece",2,2,1,[P76Cards.POWER]);
        pa=suit(93);
        check(pa.result!=null && close(pa.result[1],4) && close(pa.result[8],3),"stale misc weight after removing a PA piece");
        hud[1].weight=0;raw[1].weight=0;
        check(close(suit(87).total,87),"active core is excluded even with no spare");
        raw.splice(3,1);
        var exiting=audit(85.);
        check(exiting.result!=null && close(exiting.result[8],1),"chassis preview cannot keep the unloaded parts after exit");
        // Recalled frame. HUD still shows the bare chassis, raw inventory
        // has separate pieces. Exercise a partial suit and a loose part of
        // identical weight, without any account-specific fixture.
        hud=[];raw=[];
        add(8,"chassis",2,2,1,[P76Cards.CHASSIS]);
        add(8,"ordinary armor",1.5,1.5,1,[]);
        add(8,"loose PA",2.25,2.25,1,[P76Cards.POWER]);
        add(65536,"Fusion Core",3,3,4);
        var hidden1:Dynamic={filterFlag:8,weight:1.5,count:1,keywords:[P76Cards.POWER]};
        var hidden2:Dynamic={filterFlag:8,weight:2.25,count:1,keywords:[P76Cards.POWER]};
        raw.unshift(hidden1);raw.push(hidden2);
        cards=[{perkId:0x3896e2,rank:2,equipped:true}];
        var recalled=audit(13.4);
        check(recalled.result!=null && close(recalled.result[1],12.5) && close(recalled.result[7],0.9),
            "restore only hidden pieces and move one installed core");
        raw.reverse();
        check(close(audit(13.4).total,13.4),"matching is independent of inventory order");
        check(close(audit(10.7).total,10.7),"no core required for a recalled frame");
        check(audit(12.95).result==null,"no loose tolerance on a reconstructed chassis");
        check(audit(16.1).result==null,"one chassis cannot use two installed cores");
        hidden1.keywords=[];
        check(audit(13.4).result==null,"missing regular armor is not a hidden PA piece");
        hidden1.keywords=[P76Cards.POWER];
        cards[0].equipped=false;
        var plain=audit(21.5);
        check(plain.result!=null && close(plain.result[1],9.5) && close(plain.result[7],12),
            "without ammo reduction preserve the location of cores");
        cards[0].equipped=true;
        hud[0].weight=8.75;
        var updated=audit(13.4);
        check(updated.result!=null && close(updated.result[1],12.5) && close(updated.result[7],0.9),
            "no second addition when the preview catches up");
        hud[0].weight=2;
        raw.push({filterFlag:8,weight:1.,count:1,keywords:[P76Cards.POWER],equipState:1});
        check(audit(14.4).result==null,"equipped part cannot be treated as hidden cargo");
        for(i in 0...13){
            var lang=P76Language.words(i);
            check(lang.refresh.length>0 && lang.armorOnlyNames.length>0 && lang.coreNames.length>0 && lang.explosiveNames.length>0 &&
                lang.chemNames.length>0,"refresh and localized item names "+i);
        }
        var saved="";
        var storage:Dynamic={load:function(key:String):String{return saved;},save:function(key:String,s:String):Bool{saved=s;return true;}};
        var privateRows:Array<Dynamic>=[{text:"Personal",filterFlag:4,count:2,weight:9.,serverHandleID:123456789},null];
        var menu=new P76Mass(privateRows,energy);
        var other=new P76Mass([{name:"Private",filterFlag:8,count:2,weight:2.}],energy,false);
        P76Log.update(storage,now,menu,17,other);
        check(saved=="","no diagnostic for tolerated difference");
        P76Log.update(storage,now,menu,4,other);
        var record:Dynamic=haxe.Json.parse(saved)[0];
        check(record.game==4 && record.menu==18 && record.raw==4 && record.groups[0]==18 && record.groups[1]==0,"base totals never replace HUD totals");
        check(saved.indexOf("Personal")<0 && saved.indexOf("123456789")<0 && saved.indexOf("Private")<0 && record.invalid==1,"anonymous diagnostic rows");
        P76Log.update(storage,now+42,menu,3);
        P76Log.update(storage,now+P76Log.week,menu,18);
        check(haxe.Json.parse(saved).length==1,"expire only old observations");
        P76Log.update(storage,now+P76Log.week+43,menu,18);
        check(saved=="[]","prune on clean inventory");
        var large='{"at":'+now+',"data":"'+StringTools.lpad("","x",Std.int(P76Log.limit*0.6))+'"}';
        var trimmed=P76Log.trim("["+large+"]",now,large);
        check(trimmed.length<=P76Log.limit && haxe.Json.parse(trimmed).length==1,"bounded by size");
        Sys.println(n+" weight checks passed");
        new TestUI();
    }
}
