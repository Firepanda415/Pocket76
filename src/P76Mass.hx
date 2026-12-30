// Preserve each source as observed. The HUD can contain stale reductions.
class P76Mass {
    public var sums(default,null)=[0.,0.,0.,0.,0.,0.,0.,0.,0.];
    public var total(default,null)=0.;
    public var invalid(default,null)=0;
    public var length(default,null):Int;
    public var questWeight(default,null)=0.;
    public var quests(default,null):Array<Float>;

    var rows:Array<Dynamic>;
    var energy:Array<String>;
    var hud:Bool;

    public function new(items:Array<Dynamic>,energyNames:Array<String>,isHud:Bool=true){
        rows=items;energy=energyNames;hud=isHud;length=items.length;
        for(row in rows){
            if(!P76Logic.valid(row)){invalid++;continue;}
            if(row.isWeightless==true)continue;
            var count:Float=row.count,unit:Float=row.weight;
            var index=category(row),mass=count*unit;
            sums[index]+=mass;
            // A quest flag is evidence, not a blanket exemption. Keep the
            // full observed mass until the character total confirms it.
            if(mass>0 && (hud?row.isQuestItem==true:row.questItem==true)){
                if(quests==null)quests=[0.,0.,0.,0.,0.,0.,0.,0.,0.];
                quests[index]+=mass;
                questWeight+=mass;
            }
        }
        for(value in sums)total+=value;
    }

    public function matchesWithoutQuests(projected:Float,current:Float):Bool{
        if(quests==null || invalid!=0)return false;
        var gap=projected-current;
        return gap>=0.01 && Math.abs(gap-questWeight)<0.01;
    }
    public function subtractQuests(values:Array<Float>):Void{
        for(i in 0...9)values[i]=Math.max(0,values[i]-quests[i]);
    }

    function category(row:Dynamic):Int {
        var flags:Int=row.filterFlag==null?0:row.filterFlag;
        return P76Logic.category(flags,hud?row.text:row.name,energy);
    }

    // Only used for a persistent mismatch. Record anonymous observations,
    // including skipped rows, without storing handles, names or account data.
    public function details():String{
        var parts=[];
        for(row in rows){
            if(!P76Logic.valid(row)){parts.push("null");continue;}
            parts.push('['+category(row)+','+row.count+','+row.weight+','+
                (row.isWeightless==true?1:0)+','+(row.equipState!=null && row.equipState>0?1:0)+']');
        }
        return '['+parts.join(",")+']';
    }
}
