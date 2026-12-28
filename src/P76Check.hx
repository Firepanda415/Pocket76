// The two APIs can expose different objects and different item handles.
// Apply rates to group masses, never link individual items across the APIs.
class P76Check {
    static inline var WEAPON=0;
    static inline var ORDNANCE=1;
    static inline var BALLISTIC=2;
    static inline var ENERGY=3;
    static inline var FOOD=4;
    static inline var CHEM=5;
    static inline var JUNK=6;
    static inline var ROCKET=7;
    static inline var ARMOR_ONLY=8;
    static inline var PIECE=20;
    var base:Array<Float>;
    var seen:Array<Float>;
    var armor:P76Armor;
    var ledger:Dynamic={};
    var different=[0,0,0,0,0,0,0,0,0];
    var precision=0;
    var inferredCores=0;
    var missingTags=0;
    public var status(default,null)="unresolved";
    public var rates(default,null):Array<Int>;
    public var result(default,null):Array<Float>;
    public var total(default,null):Float;
    public var ambiguous(get,never):Bool;
    inline function get_ambiguous():Bool return status=="ambiguous";

    public function new(rows:Array<Dynamic>,items:Array<Dynamic>,words:Dynamic,inPowerArmor:Bool=false){
        armor=new P76Armor(inPowerArmor);
        seen=collect(rows,words,true);
        base=collect(items,words,false);
        ledger=null;
        // A mismatch in one group leaves its entire HUD contribution in
        // place. Only balanced groups participate in the correction.
        for(g in 0...different.length)if(different[g]!=0){
            status="inventory_changed";
            base[g]=seen[g]=0;
            if(g==WEAPON)base[ORDNANCE]=0;
        }
        armor.finish(rows,items);
        if(different[ENERGY]==0)base[ENERGY]-=armor.mounted*P76Cards.CORE_WEIGHT;
    }

    function group(row:Dynamic,words:Dynamic,hud:Bool):Int {
        var flag:Int=row.filterFlag==null?0:row.filterFlag;
        if((flag&4)!=0){
            // The HUD needs only the whole weapons tab. The base list has the
            // game's ordnance keyword, including the distinction from knives.
            if(hud)return WEAPON;
            var tags:Array<Dynamic>=row.keywords;
            if(tags==null || tags.length==0){
                missingTags++;
                // Only grenades, thrown weapons and mines need that keyword.
                var kind:Dynamic=row.weaponType;
                return kind!=null && (kind==255 || (kind>=0 && kind<=9))?WEAPON:-1;
            }
            return tags.indexOf(P76Cards.ORDNANCE)>=0?ORDNANCE:WEAPON;
        }
        if((flag&(32|256))!=0)return FOOD;
        if((flag&16384)!=0)return JUNK;
        if((flag&(64|65536))==0)return -1;
        var label:String=hud?row.text:row.name;
        if(label==null)return -1;
        var name=P76Logic.stackName(label);
        if((flag&64)!=0)return words.chemNames.indexOf(name)>=0?CHEM:-1;
        if(words.energyNames.indexOf(name)>=0){
            if(!hud && row.weight==P76Cards.CORE_WEIGHT && words.coreNames.indexOf(name)>=0)
                armor.listedCores+=row.count;
            return ENERGY;
        }
        if(words.explosiveNames.indexOf(name)>=0)return ROCKET;
        // Camera film and other ammo without a matching perk still benefit
        // from armor. The remaining ammo tab entries are ballistic rounds.
        return words.armorOnlyNames.indexOf(name)>=0?ARMOR_ONLY:BALLISTIC;
    }

    function collect(rows:Array<Dynamic>,words:Dynamic,hud:Bool):Array<Float>{
        var sums=[0.,0.,0.,0.,0.,0.,0.,0.,0.];
        for(row in rows){
            armor.observe(row,hud);
            if(!P76Logic.valid(row) || row.isWeightless==true || row.weight==0)continue;
            var g=group(row,words,hud);
            if(g<0)continue;
            sums[g]+=row.count*row.weight;
            // Stack sizes must balance within each affected group regardless
            // of row order. Armor is handled separately by P76Armor.
            var bucket=g==ORDNANCE?WEAPON:g;
            var key="g"+bucket+"_"+row.count;
            var prior:Dynamic=Reflect.field(ledger,key);
            var prev:Int=prior==null?0:prior;
            var next=prev+(hud?1:-1);
            if(prev==0)different[bucket]++;
            if(next==0)different[bucket]--;
            Reflect.setField(ledger,key,next);
        }
        return sums;
    }

    inline function rate(g:Int,pieces:Int):Float {
        var percent=(g==ARMOR_ONLY?100:rates[g==ROCKET?ORDNANCE:g])-pieces*PIECE;
        return Math.max(10,percent)/100;
    }
    inline function mass(g:Int,pieces:Int=0):Float return base[g]*rate(g,pieces);

    public function verify(menu:P76Mass,perks:Array<Dynamic>,current:Float):Void {
        if(perks==null || perks.length==0){status="cards_missing";return;}
        rates=P76Cards.read(perks);
        if(menu.invalid!=0){status="invalid_rows";return;}
        // The game does not report the affix on each worn piece. There are
        // at most 21 distinct weapon/ammo allocations across five body slots.
        // Compare group totals only. Never assign the residual to an item.
        var explosives=mass(ORDNANCE)-seen[WEAPON];
        var rockets=mass(ROCKET)-seen[ROCKET];
        var food=mass(FOOD)-seen[FOOD],chem=mass(CHEM)-seen[CHEM],junk=mass(JUNK)-seen[JUNK];
        var slots=armor.slots;
        for(w in 0...(slots+1)){
            var weapon=mass(WEAPON,w)+explosives;
            for(a in 0...(slots-w+1)){
                var ballistic=mass(BALLISTIC,a)-seen[BALLISTIC]+rockets+mass(ARMOR_ONLY,a)-seen[ARMOR_ONLY];
                var energy=mass(ENERGY,a)-seen[ENERGY];
                var sum=menu.total+weapon+ballistic+energy+armor.miscAdjustment+armor.restored;
                // After recall a mounted core moves from discounted ammo to
                // full-weight armor. Without a discount its location cannot
                // be inferred, so keep the game's original ammo classification.
                var unit=P76Cards.CORE_WEIGHT;
                var loose=unit*rate(ENERGY,a);
                var maxCores=different[ENERGY]==0 && loose<unit?armor.possibleCores:0;
                for(n in 0...(maxCores+1)){
                    var projected=sum+n*(unit-loose);
                    var ammo=energy-n*loose;
                    consider(menu,current,projected,weapon,ballistic,ammo,food,chem,junk,n);
                    // Keep any stronger food or chem reduction from a backpack.
                    if(food>0.0001 || chem>0.0001 || junk>0.0001)
                        consider(menu,current,projected,weapon,ballistic,ammo,
                            Math.min(0,food),Math.min(0,chem),Math.min(0,junk),n);
                }
            }
        }
    }
    function consider(menu:P76Mass,current:Float,sum:Float,weapon:Float,ballistic:Float,
                      energy:Float,food:Float,chem:Float,junk:Float,cores:Int):Void {
        sum+=food+chem+junk;
        var error=Math.abs(sum-current);
        if(!P76Logic.finite(sum) || error>=(armor.restored>0?0.01:1.))return;
        // A match within a hundredth outranks a whole-unit coincidence.
        // Two distinct breakdowns in the best tier remain inconclusive.
        var level=error<0.01?2:1;
        if(level<precision || (level==precision && ambiguous))return;
        var candidate=menu.sums.copy();
        candidate[1]+=armor.restored+cores*P76Cards.CORE_WEIGHT;
        candidate[8]+=armor.miscAdjustment;
        candidate[0]+=weapon;candidate[6]+=ballistic;candidate[7]+=energy;
        candidate[3]+=food;candidate[4]+=chem;candidate[5]+=junk;
        for(i in 0...9){
            if(candidate[i]< -0.00001)return;
            if(candidate[i]<0)candidate[i]=0;
            if(level==precision && result!=null && Math.abs(result[i]-candidate[i])>0.00001){
                result=null;status="ambiguous";return;
            }
        }
        result=candidate;total=sum;precision=level;inferredCores=cores;status="verified";
    }
    public function describe():String {
        return "status="+status+" "+armor.describe()+" inferredCores="+(result==null?0:inferredCores)+
            " missing_tags="+missingTags+" differences="+different.join(",")+
            " rates="+(rates==null?"?":rates.join(","))+" base="+base.join(",")+" observed="+seen.join(",");
    }
}
