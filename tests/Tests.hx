class Tests {
    static var n=0;
    static function check(x:Bool,msg:String){
        if(!x)throw msg;
        n++;
    }
    static function main(){
        var a:Array<Dynamic>=[
            {name:"Same",filterFlag:4+3,count:1,weight:5.75},
            {name:"Same",filterFlag:4+3,count:1,weight:0.25},
            {name:"Extra",filterFlag:16384,count:12,weight:0.125},
            {name:"冷冻电池",filterFlag:65536,count:400,weight:0.01},
            {name:"Fusion Cell",filterFlag:65536,count:60,weight:0.01},
            {name:".50",filterFlag:65536,count:100,weight:0.03},
            {name:"Stim",filterFlag:64,count:4,weight:0.05},
            {name:"Unknown",filterFlag:0,count:4,weight:0.1},
            {name:"Spoiled",filterFlag:32,count:4,weight:0.1},
            {name:"Broken",filterFlag:32,count:-1,weight:10}
        ];
        var t=P76Logic.totals(a,["冷冻电池","fusion cell"]);
        var correct=[6.,0.,0.,0.4,0.2,1.5,3.,4.6,0.4];
        for(i in 0...9)check(Math.abs(t[i]-correct[i])<0.0001,"weight category "+i);
        for(i in 0...13){
            var w=P76Language.words(i);
            check(P76Logic.detect(P76Language.probes()[i])==i && w.short.length==10,"localized labels "+i);
            #if pocket76_legendary
            var b=new P76Book(i,[]);
            var row:Dynamic=null;
            for(r in P76Catalog.read())if(r.number==0x52414a)row=r;
            check(b.notification(w.unlock.split("%s").join(row.boxes[i])),"game notification "+i);
            check(b.learned({omodID:0x52414a},"test") && b.count==1,"known effect "+i);
            #end
        }
    #if pocket76_legendary
        var chinese=new P76Book(1,[]);
        check(chinese.recipe({text:"¬¬¬敏捷"}) && chinese.learned({omodID:5413371},"敏捷") && !chinese.learned({omodID:5390672},"敏捷"),"prefer exact box over translated effect");
        check(chinese.recipe({text:"¬¬¬快手"}) && chinese.learned({omodID:5390672},"敏捷"),"Swift and Agility have distinct recipes");
        var book=new P76Book(1,[]);
        check(!book.notification("获得了 ¬不屈不挠") && !book.notification("已解锁的物品制作：耐力"),"ignore regular pickups and ambiguous tiers");
        check(!book.recipe({text:"¬不屈不挠",isLearnedRecipe:false}),"locked recipe");
        check(!book.recipe({text:"¬不屈不挠"},true),"no implicit knowledge from scrap");
        check(book.recipe({text:"¬不屈不挠",hasRequired:false}),"materials do not determine knowledge");
        check(!book.recipe({text:"¬不屈不挠"}) && book.count==1,"dedupe");
        var lines:Array<Dynamic>=[{text:"Description",value:"生命值过低时所有 S.P.E.C.I.A.L. 数值+3（除了耐力）。当前效果为+3 ¬"},{text:"Description",value:"毒素抗性 +25 ¬¬"}];
        var copy=book.decorate(lines);
        check(copy!=lines && copy[0].value.indexOf("[已学]")==0 && copy[1]==lines[1] && lines[0].value.indexOf("[已学]")<0,"only decorate learned effect in copy");
        check(book.decorate(copy)==copy,"avoid duplicate marks");
        check(book.recipe({text:"¬¬耐力"}) && book.learned({},"+2 耐力 ¬¬") && !book.learned({},"+3 耐力 ¬¬¬"),"same name different stars");
        check(book.recipe({recipeID:0x795607}) && book.learned({},"武器重量降低20% ¬¬¬"),"shared armor recipe");
    #end
        check(P76Logic.totals([{text:"药",weight:0.003,count:1500,filterFlag:64}],[])[4]==4.5,"sum before rounding");
        var ammoRows:Array<Dynamic>=[{text:"冷冻电池",weight:0.0165,count:5067,filterFlag:65536},{text:"核融合电池",weight:0.00075,count:10034,filterFlag:65536},{text:"聚变核心",weight:0.3,count:8,filterFlag:65536},{text:"相机胶片",weight:0.002,count:141,filterFlag:65536},{text:".50口径球形弹",weight:0.015,count:4,filterFlag:65536}];
        var r=P76Mass.reconcile(ammoRows,[],1,22);
        check(Math.abs(r.sums[7]-22.618)<0.0001 && Math.abs(r.sums[6]-0.322)<0.0001,"ammo card and armor, no double reduction on film");
        check(P76Mass.reconcile(ammoRows,[],1,94).total>93.87,"reject unsupported reductions");
        var fixture:Array<Dynamic>=[{text:"A",weight:6,count:1,filterFlag:4},{text:"B",weight:2,count:1,filterFlag:4}];
        var raw:Array<Dynamic>=[{name:"A",count:1,weight:20},{name:"B",count:1,weight:20}];
        check(P76Mass.reconcile(fixture,raw,0,4).total==4,"weapon armor weight when list is inconsistent");
        var fired:Array<Dynamic>=[{text:"Custom A",weight:134.33,count:1,filterFlag:4,serverHandleID:81},
            {text:"Other",weight:220.50278,count:1,filterFlag:0}];
        var source:Array<Dynamic>=[{name:"Original A",weight:49.83,count:1,filterFlag:4,handle:81},
            {name:"Other",weight:220.50278,count:1,filterFlag:0}];
        var sample=P76Mass.reconcile(fired,source,1,270);
        check(P76Logic.difference(sample.menu.total,270)==84 && sample.used=="paired" && sample.matched==2 &&
            Math.abs(sample.sums[0]-49.83)<0.0001,"+84 with independent weapon weight, same handle and changed name");
        var unverified=P76Mass.reconcile(fired,[],1,270);
        check(P76Logic.difference(unverified.total,270)==84 && unverified.matched==0,"no forced correction without evidence");
        var categories:Array<Dynamic>=[];
        var data:Array<Dynamic>=[];
        for(i in 0...9){
            var key=i==7?"冷冻电池":"Private"+i;
            var flag=[4,8,16,32,64,16384,65536,65536,0][i];
            categories.push({text:key,filterFlag:flag,weight:1.,count:1});
            data.push({name:key,filterFlag:flag,weight:2.,count:1});
        }
        var negative=P76Mass.reconcile(categories,data,1,18);
        check(negative.matched==9 && negative.sums.join(",")=="2,2,2,2,2,2,2,2,2","all nine groups and negative discrepancy");
        var names:Array<Dynamic>=[{text:"Same",filterFlag:4,count:1,weight:10.,serverHandleID:7},
            {text:"Same",filterFlag:4,count:1,weight:11.},{text:"Unmatched",count:2,weight:3.,filterFlag:8}];
        var duplicates:Array<Dynamic>=[{name:"Same",count:1,weight:3.,handle:8},{name:"Same",count:1,weight:2.,handle:7},
            {name:"Inventory only",weight:9.,count:1}];
        var mixed=P76Mass.reconcile(names,duplicates,1,11);
        check(mixed.matched==2 && mixed.sums[1]==6 && mixed.total==11 && mixed.inventory.stacks[2].peer==-1,"pair ID first, preserve unpaired stacks without double counting");
        names[0].serverHandleID=null;
        var ambiguous=P76Mass.reconcile(names,duplicates,1,11);
        check(ambiguous.matched==0 && ambiguous.menu.stacks[0].kind=="ambiguous" && ambiguous.total==27,"ambiguous names cannot donate a weight");
        names.push(null);names.push({text:"Zero",weight:10.,count:1,isWeightless:true});
        var incomplete=P76Mass.reconcile(names,[{name:"Unmatched",count:3,weight:3.}],0,11);
        check(incomplete.menu.stacks.length==5 && incomplete.menu.stacks[2].kind=="count" &&
              incomplete.menu.invalid==1 && incomplete.menu.stacks[4].kind=="free" && incomplete.total==27,"cover zero weight, invalid and count mismatches");
        var live=P76Perks.read('{"perks":[{"perkId":7164391,"rank":1,"equipped":true,"description":"a"},{"perkId":7164391,"rank":2,"equipped":false,"description":"b"},{"perkId":3708642,"rank":1,"equipped":true,"description":"c"},{"perkId":3708646,"rank":1,"equipped":true,"description":"d"},{"perkId":1096910,"rank":2,"equipped":true,"description":"e"},{"perkId":2467808,"rank":2,"equipped":true,"description":"f"},{"perkId":3713947,"rank":1,"equipped":true,"description":"g"}]}');
        check(live.join(",")=="50,0,0,90,90,50,45,45,0,0,0","equipped card ranks only");
        check(P76Perks.read('{"status":"pending"}')==null && P76Perks.read(null)==null,"unavailable card data");
        var gear:Array<Dynamic>=[];
        for(i in 0...5)gear.push({text:"armor"+i,filterFlag:8,weight:1.,count:1,equipState:1});
        for(v in [5.,3.,1.,1.])gear.push({text:"gun",filterFlag:4,weight:v,count:1});
        gear.push({text:"Cryo Cell",filterFlag:65536,weight:0.0165,count:1000});
        gear.push({text:"Plasma Core",filterFlag:65536,weight:0.1,count:10});
        gear.push({text:"Fusion Core",filterFlag:65536,weight:0.3,count:10});
        gear.push({text:"Camera Film",filterFlag:65536,weight:0.002,count:500});
        gear.push({text:"grenade",filterFlag:4,weight:1.,count:20});
        gear.push({text:"not a chem",filterFlag:64,weight:0.25,count:4});
        var bases=[1.,1.,1.,1.,1.,10.,10.,10.,10.,0.03,1.,3.,0.005,1.,0.25];
        var independent:Array<Dynamic>=[];
        for(i in 0...gear.length){
            gear[i].serverHandleID=i+1;
            independent.push({handle:i+1,name:gear[i].text,count:gear[i].count,filterFlag:gear[i].filterFlag,weight:bases[i]});
        }
        var inferred=P76Mass.reconcile(gear,independent,0,38,live);
        check(inferred.weaponPieces==2 && inferred.ammoPieces==3 && Math.abs(inferred.total-38)<0.001,"derive 2+3 from inventory, cap at 90 percent");
        check(inferred.sums[0]==24 && inferred.sums[4]==1 && inferred.sums[6]==1 && Math.abs(inferred.sums[7]-7)<0.001,"do not double reduce film, throwables or other aid");
        independent.push({handle:777,name:"extra",count:1,filterFlag:8,weight:4.});
        var alt=P76Mass.reconcile(gear,independent,0,42,live);
        check(alt.sums[1]==9 && Math.abs(alt.total-42)<0.001,"all independent stacks account for exact weight");
        independent.push({handle:778,name:"other",count:1,filterFlag:8,weight:7.});
        check(P76Mass.reconcile(gear,independent,0,42,live).sums[1]==5,"never cherry-pick extra items");
        for(i in 0...5)gear[i].equipState=0;
        var unequipped=P76Mass.reconcile(gear,independent,0,38,live);
        check(unequipped.ammoPieces==0 && unequipped.weaponPieces==0,"reject stale evidence after unequipping armor");
        var different=P76Perks.read('{"perks":[{"perkId":3708642,"rank":2,"equipped":true,"description":"x"}]}');
        var onePart=P76Mass.reconcile([{text:"Cryo Cell",weight:0.03,count:1000,filterFlag:65536}],null,0,3,different);
        check(onePart.ammoPieces==0 && Math.abs(onePart.sums[7]-3)<0.0001,"rank two already reaches cap");
        var noPerks=P76Perks.read('{"perks":[]}');
        var consumables:Array<Dynamic>=[for(i in 0...4){filterFlag:i==3?64:32,count:1,weight:[1.,1.,8.,10.][i],serverHandleID:i+1}];
        var supply:Array<Dynamic>=[for(i in 0...4){filterFlag:i==3?64:32,count:1,weight:10.,handle:i+1}];
        var capped=P76Mass.reconcile(consumables,supply,0,13,noPerks);
        check(capped.sums[3]==3 && capped.sums[4]==10,"a capped food group does not imply a chem reduction");
        var now=1800000000000.;
        var stored:String="";
        var store:Dynamic={load:function(key:String){return stored;},save:function(key:String,s:String){stored=s;return true;}};
        P76Log.update(store,now,incomplete,11);
        var report:Dynamic=haxe.Json.parse(stored)[0];
        check(stored.indexOf("Unmatched")<0 && report.menuRows.length==5 && report.inventoryRows.length==1,"all rows logged without names");
        P76Log.update(store,now+42,incomplete,11);
        P76Log.update(store,now+P76Log.week);
        check(haxe.Json.parse(stored).length==1,"prune only expired entries on a clean open");
        P76Log.update(store,now+P76Log.week+43);
        check(stored=="[]","expire after seven days");
        var large='{"at":'+now+',"data":"'+StringTools.lpad("","x",Std.int(P76Log.limit*0.6))+'"}';
        var trimmed=P76Log.trim("["+large+"]",now,large);
        check(trimmed.length<=P76Log.limit && haxe.Json.parse(trimmed).length==1,"size limit keeps newest complete sample");
        for(i in 0...13){
            var words=P76Language.words(i);
            check(words.display.length==10 && words.short.length==10,"short forms "+i);
        }
        Sys.println(n+" checks passed");
        new TestUI();
    }
}
