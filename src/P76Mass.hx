// Preserve each source as observed. The HUD can contain stale reductions.
class P76Mass {
    public var sums(default,null)=[0.,0.,0.,0.,0.,0.,0.,0.,0.];
    public var total(default,null)=0.;
    public var invalid(default,null)=0;
    public var length(default,null):Int;

    var rows:Array<Dynamic>;
    var energy:Array<String>;
    var hud:Bool;

    public function new(items:Array<Dynamic>,energyNames:Array<String>,isHud:Bool=true){
        rows=items;energy=energyNames;hud=isHud;length=items.length;
        for(row in rows){
            if(!P76Logic.valid(row)){invalid++;continue;}
            if(row.isWeightless==true)continue;
            var count:Float=row.count,unit:Float=row.weight;
            sums[category(row)]+=count*unit;
        }
        for(value in sums)total+=value;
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
