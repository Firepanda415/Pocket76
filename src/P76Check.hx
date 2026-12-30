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
    static inline var EXPLOSIVE_AMMO=7;
    static inline var ARMOR_ONLY=8;
    static inline var UNCLASSIFIED=9;
    static inline var MELEE=10;
    static inline var PIECE=20;
    var base:Array<Float>;
    var seen:Array<Float>;
    var armor:P76Armor;
    var ledger:Dynamic={};
    var different=[0,0,0,0,0,0,0,0,0,0,0];
    var precision=0;
    var inferredCores=0;
    var missingTags=0;
    var unknownAmmo=[0,0];
    public var ammoSummary(default,null):String;
    public var status(default,null)="unresolved";
    public var rates(default,null):Array<Int>;
    public var result(default,null):Array<Float>;
    public var total(default,null):Float;
    public var excludedQuest(default,null)=false;
    public var ambiguous(get,never):Bool;
    inline function get_ambiguous():Bool return status=="ambiguous";

    public function new(rows:Array<Dynamic>,items:Array<Dynamic>,words:Dynamic,?inPowerArmor:Bool){
        armor=new P76Armor(inPowerArmor);
        seen=collect(rows,words,true);
        base=collect(items,words,false);
        ledger=null;
        // Preserve the original masses before balancing stacks or moving cores.
        // The HUD does not distinguish thrown ordnance from other weapons.
        ammoSummary='{"ballistic":'+bucketSummary(BALLISTIC)+',"energy":'+bucketSummary(ENERGY)+
            ',"explosive":'+bucketSummary(EXPLOSIVE_AMMO)+',"armorOnly":'+bucketSummary(ARMOR_ONLY)+
            ',"ordnanceRaw":'+base[ORDNANCE]+',"meleeRaw":'+base[MELEE]+',"weaponGaps":'+different[WEAPON]+
            ',"missingWeaponTags":'+missingTags+',"unknownStacks":['+unknownAmmo.join(",")+']}';
        // A mismatch in one group leaves its entire HUD contribution in
        // place. Only balanced groups participate in the correction.
        for(g in 0...different.length)if(different[g]!=0){
            status="inventory_changed";
            base[g]=seen[g]=0;
            if(g==WEAPON)base[ORDNANCE]=base[MELEE]=0;
        }
        armor.finish(rows,items);
        if(different[ENERGY]==0)base[ENERGY]-=armor.mounted*P76Cards.CORE_WEIGHT;
    }

    inline function bucketSummary(g:Int):String {
        return '['+seen[g]+','+base[g]+','+different[g]+']';
    }

    function group(row:Dynamic,words:Dynamic,hud:Bool):Int {
        var flag:Int=row.filterFlag==null?0:row.filterFlag;
        if((flag&4)!=0){
            // The HUD reports one weapons tab. Only the base list exposes
            // the keywords used by Ordnance Express and Martial Artist.
            if(hud)return WEAPON;
            var tags:Array<Dynamic>=row.keywords;
            if(tags==null || tags.length==0){
                missingTags++;
                // Only grenades, thrown weapons and mines need that keyword.
                var kind:Dynamic=row.weaponType;
                return kind!=null && (kind==255 || (kind>=0 && kind<=9))?WEAPON:-1;
            }
            if(tags.indexOf(P76Cards.ORDNANCE)>=0)return ORDNANCE;
            return P76Cards.isMelee(tags)?MELEE:WEAPON;
        }
        if((flag&(32|256))!=0)return FOOD;
        if((flag&16384)!=0)return JUNK;
        if((flag&(64|65536))==0)return -1;
        var label:String=hud?row.text:row.name;
        var name=label==null?"":P76Logic.stackName(label);
        if((flag&64)!=0)return words.chemNames.indexOf(name)>=0?CHEM:-1;
        if(words.energyNames.indexOf(name)>=0){
            if(!hud && row.weight==P76Cards.CORE_WEIGHT && words.coreNames.indexOf(name)>=0)
                armor.listedCores+=row.count;
            return ENERGY;
        }
        if(words.explosiveNames.indexOf(name)>=0)return EXPLOSIVE_AMMO;
        if(words.armorOnlyNames.indexOf(name)>=0)return ARMOR_ONLY;
        if(words.ballisticNames.indexOf(name)>=0)return BALLISTIC;
        // Unknown labels never identify a specific ammunition perk.
        unknownAmmo[hud?0:1]++;
        return name==""?-1:UNCLASSIFIED;
    }

    function collect(rows:Array<Dynamic>,words:Dynamic,hud:Bool):Array<Float>{
        var sums=[0.,0.,0.,0.,0.,0.,0.,0.,0.,0.,0.];
        for(row in rows){
            armor.observe(row,hud);
            if(!P76Logic.valid(row) || row.isWeightless==true || row.weight==0)continue;
            var g=group(row,words,hud);
            if(g<0)continue;
            sums[g]+=row.count*row.weight;
            // Stack sizes must balance within each affected group regardless
            // of row order. Armor is handled separately by P76Armor.
            var bucket=g==ORDNANCE || g==MELEE?WEAPON:g;
            var key="g"+bucket+"_"+row.count;
            if(g==UNCLASSIFIED)key+="_"+P76Logic.stackName(hud?row.text:row.name);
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
        var percent=switch(g){
            case ARMOR_ONLY:100;
            case EXPLOSIVE_AMMO:rates[ORDNANCE];
            case MELEE:rates[WEAPON]-(100-rates[P76Cards.MARTIAL_RATE]);
            default:rates[g];
        };
        percent-=pieces*PIECE;
        return Math.max(10,percent)/100;
    }
    inline function mass(g:Int,pieces:Int=0):Float return base[g]*rate(g,pieces);

    public static inline function hasCards(perks:Array<Dynamic>):Bool {
        return perks!=null && perks.length>0;
    }
    public function verify(menu:P76Mass,perks:Array<Dynamic>,current:Float):Void {
        if(!hasCards(perks)){status="cards_missing";return;}
        rates=P76Cards.read(perks);
        if(menu.invalid!=0){status="invalid_rows";return;}
        // The game does not report the affix on each worn piece. There are
        // at most 21 distinct weapon/ammo allocations across five body slots.
        // Compare group totals only. Never assign the residual to an item.
        var explosives=mass(ORDNANCE)-seen[WEAPON];
        var food=mass(FOOD)-seen[FOOD],chem=mass(CHEM)-seen[CHEM],junk=mass(JUNK)-seen[JUNK];
        // Carrying a tagged frame and wearing power armor are independent.
        // Every projection includes the same verified frame contents.
        var equipped=menu.total+armor.miscAdjustment+armor.restored;
        var balanced=status!="inventory_changed";
        var reduced=base[FOOD]*0.1;
        var tryFood=balanced && !armor.power && seen[FOOD]>reduced+0.0001 && seen[FOOD]<=base[FOOD]+0.0001;
        if(tryFood)consider(menu,current,equipped,0,0,0,reduced-seen[FOOD],0,0,0,true);
        // Only consider a shared ammo rate when all three cards agree, both
        // lists match, and known ammunition also needs updating. Keep the HUD
        // alternative for rounds unaffected by those cards.
        var commonAmmo=balanced && base[UNCLASSIFIED]>0 && rates[BALLISTIC]==rates[ENERGY] &&
            rates[BALLISTIC]==rates[ORDNANCE];
        var slots=armor.slots;
        for(w in 0...(slots+1)){
            // Apply the floor separately before combining melee and ranged.
            var weapon=mass(WEAPON,w)+mass(MELEE,w)+explosives;
            for(a in 0...(slots-w+1)){
                // Explosive rounds share the ordnance perk with throwables,
                // but only rounds also benefit from ammo-weight armor.
                var ballistic=mass(BALLISTIC,a)-seen[BALLISTIC]
                    +mass(EXPLOSIVE_AMMO,a)-seen[EXPLOSIVE_AMMO]+mass(ARMOR_ONLY,a)-seen[ARMOR_ONLY];
                var energy=mass(ENERGY,a)-seen[ENERGY];
                var sum=equipped+weapon+ballistic+energy;
                var extra=commonAmmo && (Math.abs(ballistic)>0.0001 || Math.abs(energy)>0.0001)
                    ?base[UNCLASSIFIED]*rate(BALLISTIC,a)-seen[UNCLASSIFIED]:0.;
                // After recall a mounted core moves from discounted ammo to
                // full-weight armor. Without a discount its location cannot
                // be inferred, so keep the game's original ammo classification.
                var unit=P76Cards.CORE_WEIGHT;
                var loose=unit*rate(ENERGY,a);
                var maxCores=different[ENERGY]==0 && loose<unit?armor.possibleCores:0;
                for(n in 0...(maxCores+1)){
                    var projected=sum+n*(unit-loose);
                    var ammo=energy-n*loose;
                    // The alternative changes only the ammo subtotal. Require
                    // exact agreement for any change to an unclassified stack.
                    var variants=Math.abs(extra)>0.0001?2:1;
                    for(i in 0...variants){
                        var change=i==0?0.:extra;
                        var value=projected+change,rounds=ballistic+change;
                        consider(menu,current,value,weapon,rounds,ammo,food,chem,junk,n,i!=0);
                        if(food>0.0001 || chem>0.0001 || junk>0.0001)
                            consider(menu,current,value,weapon,rounds,ammo,
                                Math.min(0,food),Math.min(0,chem),Math.min(0,junk),n,i!=0);
                        if(tryFood && (weapon!=0 || rounds!=0 || ammo!=0 || n!=0))
                            consider(menu,current,value,weapon,rounds,ammo,reduced-seen[FOOD],0,0,n,true);
                    }
                }
            }
        }
    }
    function consider(menu:P76Mass,current:Float,sum:Float,weapon:Float,ballistic:Float,
                      energy:Float,food:Float,chem:Float,junk:Float,cores:Int,exact:Bool=false):Void {
        sum+=food+chem+junk;
        var exclude=menu.matchesWithoutQuests(sum,current);
        if(exclude)sum-=menu.questWeight;
        var error=Math.abs(sum-current);
        if(!P76Logic.finite(sum) || error>=(exact || armor.restored>0?0.01:1.))return;
        // A match within a hundredth outranks a whole-unit coincidence.
        // Two distinct breakdowns in the best tier remain inconclusive.
        var level=error<0.01?2:1;
        if(level<precision || (level==precision && ambiguous))return;
        var candidate=menu.sums.copy();
        candidate[1]+=armor.restored+cores*P76Cards.CORE_WEIGHT;
        candidate[8]+=armor.miscAdjustment;
        candidate[0]+=weapon;candidate[6]+=ballistic;candidate[7]+=energy;
        candidate[3]+=food;candidate[4]+=chem;candidate[5]+=junk;
        if(exclude){
            // Do not subtract a pre-discount weight from a repriced group.
            // A deployed frame replaces only the non-quest contents of Misc.
            for(i in 0...9){
                if(menu.quests[i]<=0)continue;
                if(i==8 && armor.deployed){
                    if(!armor.canExcludeMiscQuest(menu.quests[i]))return;
                }else if(Math.abs(candidate[i]-menu.sums[i])>0.00001)return;
            }
            menu.subtractQuests(candidate);
        }
        for(i in 0...9){
            if(candidate[i]< -0.00001)return;
            if(candidate[i]<0)candidate[i]=0;
            if(level==precision && result!=null && Math.abs(result[i]-candidate[i])>0.00001){
                result=null;excludedQuest=false;status="ambiguous";return;
            }
        }
        result=candidate;total=sum;precision=level;inferredCores=cores;excludedQuest=exclude;status="verified";
    }
    public function armorSummary():String return armor.summary();
    public function describe():String {
        return "status="+status+" "+armor.describe()+" inferredCores="+(result==null?0:inferredCores)+
            " missing_tags="+missingTags+" differences="+different.join(",")+
            " rates="+(rates==null?"?":rates.join(","))+" base="+base.join(",")+" observed="+seen.join(",");
    }
}
