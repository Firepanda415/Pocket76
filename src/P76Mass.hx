class P76Mass {
    static function name(s:String):String{
        if(s==null)return "";
        return P76Logic.clean(~/\s*\([0-9,. ]+\)$/.replace(s,"")).toLowerCase();
    }
    public static function reconcile(rows:Array<Dynamic>,base:Array<Dynamic>,lang:Int,current:Float):Dynamic{
        var w=P76Language.words(lang);
        var ammo=P76AmmoData.read(lang);
        var totals=P76Logic.totals(rows,w.energyNames);
        var total=0.0;for(v in totals)total+=v;
        var byID:Dynamic={},byName:Dynamic={};
        for(item in base){
            if(item.handle!=null)Reflect.setField(byID,"i"+item.handle,item);
            if(item.name!=null && item.weight>0){
                var key="n"+name(item.name);
                var prior=Reflect.field(byName,key);
                if(prior==null)Reflect.setField(byName,key,item);
                else if(prior.weight!=item.weight)Reflect.setField(byName,key,{weight:0});
            }
        }
        var groups=[for(i in 0...11)new Array<Dynamic>()];
        var floor=[for(i in 0...11)100];
        var matched=0,armor=0;
        var audit="";
        for(r in rows){
            if(r==null || r.weight==null || r.weight<=0 || r.count==null || r.count<=0 || r.isWeightless==true)continue;
            var title:String=r.text==null?r.name:r.text;
            var group=P76Logic.category(r.filterFlag,title,w.energyNames);
            if(group!=0 && group!=3 && group!=4 && group!=5 && group!=6 && group!=7)continue;
            var mass:Float=0;
            var n=name(title);
            var kinds:Dynamic=group>=6?Reflect.field(ammo,n):null;
            if(kinds!=null){
                mass=kinds.mass;group=kinds.kind;
            }else{
                var item:Dynamic=Reflect.field(byID,"i"+r.serverHandleID);
                if(item==null || name(item.name)!=n)item=Reflect.field(byName,"n"+n);
                if(item==null || item.weight<=0)continue;
                mass=item.weight;
            }
            var actual:Float=r.weight;
            var ratio=actual*100/mass;
            var pct=Math.round(ratio);
            if(pct<10 || pct>100 || Math.abs(pct-ratio)>0.04 || pct%5!=0)continue;
            if(group==0 && pct!=10 && pct!=20 && pct!=25 && pct!=30 && pct!=40 && pct!=50 && pct!=60 && pct!=80 && pct!=100)continue;
            matched++;
            if(pct<floor[group])floor[group]=pct;
            // The three ammo categories can share armor reductions, but not their individual cards.
            if(group>=6 && group!=8 && pct>10){
                var basePct=(pct==15 || pct==35 || pct==55)?55:100;
                if((basePct-pct)%20==0 && basePct-pct>armor)armor=basePct-pct;
            }
            groups[group].push({pct:pct,grams:mass*r.count});
            if((group==0 || group>=6) && audit.length<510)audit+=group+":"+r.count+"x"+Math.round(mass*10000)+"/"+pct+" ";
        }
        var accepted="";
        for(g in [7,6,10,9,0,3,4,5]){
            var rate=floor[g];
            if(g>=6 && armor>0){
                var card=rate==55 || rate==35 || rate==15?45:0;
                rate=Std.int(Math.min(rate,Math.max(10,100-card-armor)));
            }
            if(groups[g].length==0 || rate>=100)continue;
            var delta=0.0;
            for(e in groups[g]){
                if(e.pct<=rate)continue;
                if(rate>10 && (e.pct-rate)%20!=0)continue;
                delta+=e.grams*(e.pct-rate)/100;
            }
            if(delta<0.0001 || total-delta+0.001<current)continue;
            var slot=g>8?6:g;
            totals[slot]-=delta;total-=delta;
            accepted+=g+"@"+rate+"% -"+(Math.round(delta*100)/100)+" ";
        }
        return {sums:totals,total:total,matched:matched,used:accepted,detail:audit};
    }
}