private typedef ArmorWeight = {required:Int, parts:Int, visible:Int, weight:Float};

// Raw inventory lists the pieces separately. The HUD folds a carried
// chassis into armor and moves the active chassis into the misc tab.
class P76Armor {
    public var power(default,null):Bool;
    public var slots(default,null)=0;
    public var mounted(default,null)=0;
    public var restored(default,null)=0.;
    public var possibleCores(default,null)=0;
    public var miscAdjustment(default,null)=0.;
    public var deployed(default,null)=false;
    public var listedCores=0;
    var normalMask=0;
    var powerMask=0;
    var carried=0;
    var armorGap=0.;
    var miscGap=0.;
    var wornMass=0.;
    var miscFrame=false;
    var onFoot:Bool;
    var equippedPowerItem=false;
    var rawMiscQuests=0.;
    var questFrame=false;

    public function new(inPowerArmor:Null<Bool>){
        power=inPowerArmor==true;
        onFoot=inPowerArmor!=null && !power;
    }
    public function observe(row:Dynamic,hud:Bool):Void{
        if(row==null)return;
        var flag:Int=row.filterFlag==null?0:row.filterFlag;
        var armor=(flag&8)!=0;
        var misc=P76Logic.category(flag,null,null)==8;
        var mass:Float=P76Logic.valid(row) && row.isWeightless!=true?row.weight*row.count:0.;
        if(armor)armorGap+=hud?mass:-mass;
        if(misc)miscGap+=hud?mass:-mass;
        if(hud)return;
        var tags:Array<Dynamic>=row.keywords;
        if(armor && tags!=null && tags.indexOf(P76Cards.CHASSIS)>=0)carried+=row.count;
        if(misc){
            if(row.questItem==true)rawMiscQuests+=mass;
            if(tags!=null && tags.indexOf(P76Cards.CHASSIS)>=0){
                miscFrame=true;
                if(row.questItem==true)questFrame=true;
                if(row.equipState==1)equippedPowerItem=true;
            }
        }
        if(row.equipState!=1)return;
        var piece=tags!=null && tags.indexOf(P76Cards.POWER)>=0;
        if(piece)equippedPowerItem=true;
        if(row.armorSlots==null)return;
        if(power && piece)wornMass+=mass;
        if(row.legendary!=true)return;
        var mask=Std.int(row.armorSlots);
        if(piece)powerMask|=mask;else normalMask|=mask;
    }

    // On recall the HUD may list only the bare chassis. Verify the visible
    // armor by weight and quantity, then count only leftover PA pieces.
    // No saved names, IDs, slot order or assumed full suit are involved.
    function missingPieces(rows:Array<Dynamic>,items:Array<Dynamic>):Float{
        var buckets:Dynamic={},weights:Array<ArmorWeight>=[];
        for(list in [rows,items]){
            var hud=list==rows;
            for(row in list){
                if(!P76Logic.valid(row) || row.filterFlag==null || (row.filterFlag&8)==0 ||
                   row.isWeightless==true || row.weight==0)continue;
                var key="w"+Math.round(row.weight*10000);
                var bucket:ArmorWeight=Reflect.field(buckets,key);
                if(bucket==null){
                    bucket={required:0,parts:0,visible:0,weight:row.weight};
                    Reflect.setField(buckets,key,bucket);
                    weights.push(bucket);
                }
                if(hud){bucket.visible+=row.count;continue;}
                var tags:Array<Dynamic>=row.keywords;
                var piece=tags!=null && tags.indexOf(P76Cards.POWER)>=0;
                if(power && piece && row.equipState==1)continue;
                if(piece && row.equipState!=1)bucket.parts+=row.count;
                else bucket.required+=row.count;
            }
        }
        var missing=0.;
        for(b in weights){
            var shown:Int=b.visible-b.required;
            if(shown<0 || shown>b.parts)return 0.;
            missing+=(b.parts-shown)*b.weight;
        }
        return missing;
    }
    public function finish(rows:Array<Dynamic>,items:Array<Dynamic>):Void{
        // A placed chassis and a recently exited one can look identical.
        // The snapshot establishes location, not the action that put it there.
        deployed=onFoot && miscFrame && !equippedPowerItem;
        // Ignore the inactive suit, including when flags briefly overlap.
        var mask=power?powerMask:normalMask;
        for(i in 11...16)if((mask&(1<<i))!=0)slots++;
        var unit=P76Cards.CORE_WEIGHT;
        // A carried core appears in both the ammo list and its frame.
        // Only discount loose cores, never the one already inside the frame.
        var gap=armorGap+wornMass;
        if(carried>0 && gap< -0.001){
            var parts=missingPieces(rows,items);
            if(parts>0 && Math.abs(gap+parts)<0.001){
                restored=parts;
                possibleCores=carried<listedCores?carried:listedCores;
                gap+=parts;
            }
        }
        var count=Math.round(gap/unit);
        if(count>0 && count<=carried && count<=listedCores && Math.abs(gap-count*unit)<0.001)
            mounted=count;
        // A worn frame moves to Misc. Its HUD weight may still include the
        // installed core and pieces already taken off. Rebuild its contents
        // from the equipped pieces. The active core has already left ammo.
        // During exit the chassis can remain in Misc after its pieces have
        // left the inventory. In that case wornMass is already zero.
        if((wornMass>0 || (miscFrame && (power || deployed))) && Math.abs(gap-mounted*unit)<0.001)
            miscAdjustment=wornMass-miscGap;
    }

    // After the correction, Misc is based on raw inventory. Its quest
    // subtotal must independently agree with the HUD before subtracting it.
    public function canExcludeMiscQuest(hudMass:Float):Bool{
        return deployed && !questFrame && rawMiscQuests>0 && Math.abs(rawMiscQuests-hudMass)<0.00001;
    }

    public function summary():String{
        return '{"worn":'+power+',"onFoot":'+onFoot+',"miscFrame":'+miscFrame+',"deployed":'+deployed+
            ',"carried":'+carried+',"restored":'+restored+',"miscAdjustment":'+miscAdjustment+
            ',"rawMiscQuests":'+rawMiscQuests+'}';
    }
    public function describe():String{
        return "pa="+power+" slots="+slots+" frames="+carried+" cores="+listedCores+
            " mounted="+mounted+" restored="+restored+" miscAdjustment="+miscAdjustment+
            " worn="+wornMass+" armorGap="+armorGap+" miscGap="+miscGap;
    }
}
