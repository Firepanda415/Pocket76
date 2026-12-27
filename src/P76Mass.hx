class P76Mass {
    public var menu:P76Stacks;
    public var inventory:P76Stacks;
    public var hasSnapshot:Bool;
    public var matched:Int;
    public var total:Float;
    public var sums:Array<Float>;
    public var used="menu";
    public var decisions:Array<String>=[];

    public static function reconcile(rows:Array<Dynamic>,items:Array<Dynamic>,lang:Int,current:Float,?cards:Array<Int>):P76Mass {
        return new P76Mass(rows,items,lang,current,cards);
    }

    function new(rows:Array<Dynamic>,items:Array<Dynamic>,lang:Int,current:Float,cards:Array<Int>){
        var energy=P76Language.words(lang).energyNames;
        hasSnapshot=items!=null;
        if(!hasSnapshot)items=[];
        menu=new P76Stacks(rows,energy,true);
        inventory=new P76Stacks(items,energy,false);
        matched=menu.match(inventory);
        sums=menu.sums.copy();
        total=menu.total;
        if(P76Logic.difference(total,current)==0)return;

        // Compare whole observations. A missing stack is never treated as a zero-weight item.
        var paired=sums.copy();
        var complete=inventory.invalid==0 && menu.invalid==0 && items.length>0;
        for(r in menu.stacks){
            if(r.peer<0){
                if(r.unit>0)complete=false;
                continue;
            }
            var b=inventory.stacks[r.peer];
            if(r.kind=="free"){
                if(b.unit>0)complete=false;
                continue;
            }
            paired[r.slot]+=(b.unit-r.unit)*r.count;
        }
        var pairTotal=0.;
        for(value in paired)pairTotal+=value;
        // Raw weights can offset missing armor by coincidence. A matched
        // subset is not a complete raw reading when inventory has extra mass.
        var coversInventory=!complete || Math.abs(pairTotal-inventory.total)<0.0001;
        if(matched>0 && coversInventory && P76Logic.difference(pairTotal,current)==0){
            sums=paired;total=pairTotal;used="paired";return;
        }
        if(complete && P76Logic.difference(inventory.total,current)==0){
            sums=inventory.sums.copy();total=inventory.total;used="inventory";return;
        }
        // A missing set of chassis parts can put the menu below the actual
        // weight even when every visible stack already has the right discount.
        estimate(lang,current,cards,complete);
    }

    // Minimum number of +20% armor pieces consistent with a measured percentage left.
    // Reaching the 90% cap cannot tell us whether there are additional pieces.
    static function pieces(card:Int,left:Int):Int {
        var gap=100-card-left;
        if(gap<0 || (left!=10 && gap%20!=0))return -1;
        return Math.ceil(gap/20);
    }
    static function isAmmo(g:Int):Bool{return g==6 || g==7 || g==9 || g==10;}

    public var weaponPieces=0;
    public var ammoPieces=0;

    // Derive the rates independently of the footer. Some rows are still at the
    // card-only rate or an intermediate rate from equipping a subset of the armor.
    function estimate(lang:Int,current:Float,cards:Array<Int>,complete:Bool):Void{
        var ammo=P76AmmoData.read(lang);
        var samples:Array<Dynamic>=[];
        var rates=[for(i in 0...11)100];
        var equipped=0;
        var exact=cards!=null;
        var equipment=[for(i in 0...11)0];
        var evidence=[for(i in 0...11)0];
        var atCap=[for(i in 0...11)0];
        for(r in menu.stacks){
            if(r.slot==1 && r.equipped)equipped++;
            if(r.unit<=0)continue;
            var g:Int=r.slot;
            var basis:Float=r.peer>=0?inventory.stacks[r.peer].unit:0.;
            var knownAmmo=false;
            if(g==6 || g==7){
                var data=Reflect.field(ammo,r.key);
                if(data!=null){basis=data.mass;g=data.kind;knownAmmo=true;}
            }
            if(basis<=0 || g==1 || g==2 || g==8)continue;
            var ratio:Float=r.unit*100/basis;
            var pct=Math.round(ratio);
            if(pct<10 || pct>100 || Math.abs(pct-ratio)>0.04 || pct%5!=0)continue;
            if(g==0 && [10,20,25,30,40,50,60,80,100].indexOf(pct)<0)continue;
            var pool=isAmmo(g)?6:(g==4?3:g);
            if(exact){
                // A completely unreduced weapon or aid row may be a grenade or
                // a non-chem. The inventory tab alone does not establish eligibility.
                if(pct==100 && !knownAmmo && (g==0 || g==4 || cards[g]==0))continue;
                var n=pieces(cards[g],pct);
                if(n<0 && pct!=100)continue;
                // Grocer's and Chemist's can cap a single group. Do not
                // infer five armor pieces or transfer this rate to its sibling.
                if((g==3 || g==4) && pct==10 && cards[g]<90){
                    atCap[g]++;
                }else if(n>0 && n<=5){
                    if(n>equipment[pool])equipment[pool]=n;
                    evidence[pool]++;
                }
            }else if(isAmmo(g) && pct>10){
                var n=pieces((pct==15 || pct==35 || pct==55)?45:0,pct);
                if(n>equipment[6])equipment[6]=n;
            }
            if(pct<rates[g])rates[g]=pct;
            samples.push({slot:r.slot,g:g,pct:pct,mass:basis*r.count,knownAmmo:knownAmmo});
        }
        if(exact){
            // A lone low-weight weapon can have its own modifier. It cannot
            // establish a global bonus. Never infer more than five equipped pieces.
            for(g in [0,3,5,6])if(evidence[g]<2)equipment[g]=0;
            var required=equipment[0]+equipment[3]+equipment[5]+equipment[6];
            if(required>5 || required>equipped){
                decisions.push("inconsistentArmor="+required+"/"+equipped);
                equipment=[for(i in 0...11)0];
            }
            for(g in [0,3,4,5,6,7,9,10]){
                var pool=isAmmo(g)?6:(g==4?3:g);
                rates[g]=Std.int(Math.max(10,100-cards[g]-20*equipment[pool]));
                if(atCap[g]>=2)rates[g]=10;
            }
        }else{
            for(g in [6,7,9,10]){
                var rate=rates[g];
                var card=rate==55 || rate==35 || rate==15?45:0;
                rates[g]=Std.int(Math.min(rate,Math.max(10,100-card-20*equipment[6])));
            }
        }
        weaponPieces=equipment[0];ammoPieces=equipment[6];
        decisions.push("armorMin="+equipment[0]+","+equipment[6]+","+equipment[3]+","+equipment[5]+" equipped="+equipped);
        var projected=sums.copy();
        var catalog=sums.copy();
        var changes=[for(i in 0...11)0.];
        for(e in samples){
            var target=rates[e.g];
            if(e.pct<=target || (!exact && target>10 && (e.pct-target)%20!=0))continue;
            var delta:Float=e.mass*(e.pct-target)/100;
            projected[e.slot]-=delta;
            if(e.knownAmmo)catalog[e.slot]-=delta;
            changes[e.g]+=delta;
        }
        var projection=0.;
        for(v in projected)projection+=v;
        var label=exact?"perks":"observed";
        for(g in 0...changes.length)if(changes[g]>0.0001)
            label+=" "+g+"@"+rates[g]+"% -"+(Math.round(changes[g]*100)/100);
        decisions.push("projected="+projection);
        // Compare complete views only. The inventory may contain additional
        // stacks. Never select a subset, infer their mass from the gap, or add
        // unidentified stacks to an incomplete set.
        var full=projected.copy();
        var safe=complete && matched==menu.stacks.length && (exact || projection==menu.total);
        var extraWeight=0.;
        var extra=0;
        for(b in inventory.stacks){
            if(b.peer>=0 || b.unit<=0)continue;
            extra++;
            var w:Float=b.unit*b.count;
            extraWeight+=w;
            if(b.kind!="unpaired" || (b.slot!=1 && b.slot!=2 && b.slot!=8))safe=false;
            full[b.slot]+=w;
        }
        decisions.push("extra="+extra+"/"+extraWeight);
        var error=P76Logic.difference(projection,current);
        if(safe && extraWeight>0 && error<0 && P76Logic.difference(projection+extraWeight,current)==0){
            total=projection+extraWeight;sums=full;used=label+" full";return;
        }
        if(Math.abs(error)<Math.abs(P76Logic.difference(total,current))){
            total=projection;sums=projected;used=label;
        }
        // If the projected view is inconsistent, ammo has an independent
        // reference in the game's localized catalog. Keep all other native rows.
        if(exact && Math.abs(error)>=2){
            var catalogTotal=0.;
            for(v in catalog)catalogTotal+=v;
            decisions.push("catalog="+catalogTotal);
            if(Math.abs(P76Logic.difference(catalogTotal,current))<Math.abs(P76Logic.difference(total,current))){
                total=catalogTotal;sums=catalog;used="catalog ammo";
            }
        }
    }
}
