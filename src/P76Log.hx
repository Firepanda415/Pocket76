class P76Log {
    public static inline var key="pocket76weights";
    public static inline var limit=256*1024;
    public static inline var week=604800000;

    public static function timestamp():Float {
        #if flash
        // Date.now is also installed by Haxe Boot. Use the native AS3 constructor.
        var clock:Dynamic=untyped __new__(Date);
        return clock.getTime();
        #else
        return Date.now().getTime();
        #end
    }

    // One ASCII JSON object per line. Trimming history never decodes old inventory arrays.
    public static function trim(raw:String,now:Float,record:String):String {
        var keep:Array<String>=[];
        var bytes=2;
        if(record!=null && record.length+2<=limit){
            keep.push(record);
            bytes+=record.length;
        }
        if(raw!=null && raw.length>2 && raw.charAt(0)=="[" && raw.charAt(raw.length-1)=="]"){
            var entries=raw.substring(1,raw.length-1).split(",\n");
            for(i in 0...entries.length){
                var line=entries[entries.length-1-i];
                if(line.substr(0,6)!='{"at":')continue;
                var stamp=Std.parseFloat(line.substring(6,line.indexOf(",")));
                if(!(stamp>now-week && stamp<=now))continue;
                bytes+=line.length+(keep.length>0?2:0);
                if(bytes>limit)break;
                keep.push(line);
            }
        }
        keep.reverse();
        return "["+keep.join(",\n")+"]";
    }

    public static function update(storage:Dynamic,now:Float,menu:P76Mass,current:Float,?rawInventory:P76Mass,?check:P76Check,questMatch:Bool=false,?missing:String):Void{
        var raw:String=storage.load(key);
        if(raw==null)raw="";
        var entry:String=null;
        if(!questMatch && menu!=null && Math.abs(P76Logic.difference(menu.total,current))>=2){
            var summary='{"at":'+now+',"game":'+current+',"menu":'+menu.total+
                ',"groups":['+menu.sums.join(",")+'],"count":'+menu.length+',"invalid":'+menu.invalid;
            if(menu.quests!=null)summary+=',"questGroups":['+menu.quests.join(",")+']';
            if(rawInventory!=null)
                summary+=',"rawQuestWeight":'+rawInventory.questWeight+',"raw":'+rawInventory.total+',"rawCount":'+rawInventory.length+
                    ',"rawGroups":['+rawInventory.sums.join(",")+']';
            if(missing!=null)summary+=',"audit":"'+missing+'"';
            else if(check!=null){
                summary+=',"audit":"'+check.status+'","ammo":'+check.ammoSummary+',"armor":'+check.armorSummary();
                if(check.rates!=null)summary+=',"cardRates":['+check.rates.join(",")+']';
                if(check.result!=null)summary+=',"verified":'+check.total+',"verifiedGroups":['+check.result.join(",")+']';
            }
            entry=summary+',"columns":"category,count,unit,weightless,equipped","menuRows":'+menu.details()+
                (rawInventory==null?"":',"rawRows":'+rawInventory.details())+'}';
            if(entry.length+2>limit)entry=summary+',"summaryOnly":true}';
        }
        if(entry==null && raw=="")return;
        var next=trim(raw,now,entry);
        if(next!=raw)storage.save(key,next);
    }
}
