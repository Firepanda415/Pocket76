// Watch the Pip-Boy menu as a whole. Inventory reads run after events return.
class P76App {
    public static inline var VERSION="2.0.3";
    var xs:Dynamic;
    var panel:P76Panel;
    var lang:Int;
    var words:Dynamic;
    var provider:String->Dynamic;
    var id=0;
    var inventoryId=0;
    var characterId=0;
    var lastWeight:Dynamic;
    var lastLimit:Dynamic;
    var firstList=true;
    var waiting=false;
    var unresolved=false;
    var lastSums:Array<Float>;
    var lastQuests:Array<Float>;
    var lastTotal:Float;
    var lastRows=0;
    var lightCheck=false;
    static inline var MAX_RETRIES=2;
    var retries=0;
    var retryAudit=false;
    var holdingVerified=false;
    var running=false;
    var inPip=false;
    var inPowerArmor:Null<Bool>;
    var attempt=0;
    var delay:P76Delay;
    var redraw:P76Delay;
    var session=0;
    var generation=0;
    var startedRead=false;
    var lastMode="";
    var lastMenu="";
    var guard:P76MenuGuard;
    var reportedGuard=false;
    var visit=0;
    var reportedDraw=false;
    var reportedQuest=false;
    var receivedHud=false;
    #if p76_diagnostics
    var diagnostics=0;
    var hudEvents=0;
    public function hudSummary():String{
        return "events="+hudEvents+" last="+lastMode+"/"+lastMenu+" open="+inPip+
            " visit="+visit+" attempt="+attempt+" visible="+(panel!=null && panel.visible);
    }
    var probe:P76Debug;
    var lastShown=0.;
    #end

    public function new(api:Dynamic,view:P76Panel,language:Int,readProvider:String->Dynamic){
        xs=api;panel=view;lang=language;provider=readProvider;
        delay=new P76Delay(view);
        redraw=new P76Delay(view);
        words=P76Language.words(language);
        #if p76_diagnostics probe=new P76Debug(xs,panel,provider); #end
    }
    function log(s:String):Void{
        try{xs.call("Debug.Log","Pocket76 "+s);}catch(_:Dynamic){}
    }
    public function start():Void{
        if(running)return;
        running=true;
        inPowerArmor=null;
        reportedGuard=false;reportedQuest=false;receivedHud=false;visit=0;
        var owner=++session;
        try{id=xs.subscribe("Game.GetHUDState",function(data:Dynamic,name:String){
            if(owner==session)onState(data,name);
        });}
        catch(_:Dynamic){id=0;}
        log(VERSION+" HUD "+(#if p76_diagnostics P76Debug.label #else "release" #end)+" subscription="+id+" lang="+P76Language.codes()[lang]);
        #if p76_diagnostics probe.boot(); #end
        // A failed xScal subscription must not prevent the independent HUD
        // watchers in observeMenus() from starting.
        if(id<=0)log("HUD events unavailable, waiting for native menu");
    }
    public function stop():Void{
        running=false;
        session++;generation++;
        if(guard!=null){guard.stop();guard=null;}
        redraw.cancel();
        delay.cancel();
        unwatchLoadout();
        #if p76_diagnostics probe.close(); #end
        inPip=false;
        if(panel!=null)panel.visible=false;
        if(id>0)try{xs.unsubscribe(id);}catch(_:Dynamic){}
        id=0;lastMode="";lastMenu="";
    }
    public function observeMenus():Void{
        if(!running || guard!=null)return;
        guard=new P76MenuGuard(provider,reconcile,confirmMenu,panel);
        guard.start();
    }
    function confirmMenu():Null<Bool>{
        if(!running)return null;
        try{
            var hud=xs.callAsObject("Game.GetHUDState");
            if(hud==null || hud.menus==null || hud.menus.menuStackA==null)return null;
            var mode:String=hud.mode==null || hud.mode.hudMode==null?"":hud.mode.hudMode;
            return P76MenuGuard.isOpen(P76MenuGuard.top(hud.menus),mode);
        }catch(_:Dynamic){return null;}
    }
    function observeArmor(mode:Dynamic):Bool{
        if(mode==null || mode.inPowerArmor==null || inPowerArmor==mode.inPowerArmor)return false;
        var previous=inPowerArmor;
        inPowerArmor=mode.inPowerArmor;
        if(previous!=null)log(inPowerArmor==true?"power armor enter":"power armor exit");
        return previous!=null || inPowerArmor==true || unresolved;
    }
    function reconcile(open:Bool,mode:Dynamic):Void{
        if(!running || open==inPip)return;
        observeArmor(mode);
        if(!reportedGuard){
            reportedGuard=true;
            log("native menu recovery open="+open+" last="+lastMode+"/"+lastMenu);
        }
        setOpen(open,"native");
    }
    function onState(data:Dynamic,name:String):Void{
        if(!running || data==null)return;
        if(!receivedHud){
            receivedHud=true;
            log("first HUD event");
        }
        #if p76_diagnostics hudEvents++; #end
        var top=P76MenuGuard.top(data.menus);
        var mode:String=data.mode==null || data.mode.hudMode==null?"":data.mode.hudMode;
        var armorChanged=observeArmor(data.mode);
        // A native close can occur between two identical xScal opens.
        // Compare visibility to the accepted state across both sources.
        var open=P76MenuGuard.isOpen(top,mode);
        // A partial event (e.g. only meters) says nothing about menu closure.
        if(!open && (data.menus==null || data.menus.menuStackA==null)){
            if(armorChanged && inPip)changed("equipment");
            return;
        }
        var accept=guard==null || (open==inPip && mode==lastMode && top==lastMenu) || guard.primary(top,mode);
        lastMode=mode;lastMenu=top;
        #if p76_diagnostics
        if(diagnostics<24){
            diagnostics++;
            log("HUD mode="+mode+" top="+top);
        }
        #end
        if(!accept || open==inPip){
            if(armorChanged && inPip)changed("equipment");
            return;
        }
        setOpen(open,"xScal");
    }
    function setOpen(open:Bool,source:String):Void{
        if(!running || open==inPip)return;
        inPip=open;
        var token=++generation;
        holdingVerified=false;
        redraw.cancel();
        delay.cancel();
        if(panel!=null)panel.visible=false;
        #if p76_diagnostics probe.menu(open); #end
        if(!open){
            unwatchLoadout();
            log("Pip-Boy close #"+visit+" via="+source+" last="+lastMode+"/"+lastMenu+
                " read="+startedRead+" drawn="+reportedDraw);
            return;
        }
        visit++;reportedDraw=false;startedRead=false;
        log("Pip-Boy open #"+visit+" via="+source);
        // Returning from either card screen also enters here. There is no
        // Game.GetPerks event and no reason to read cards in a closed menu.
        firstList=true;unresolved=false;lastSums=null;lightCheck=false;retries=0;retryAudit=false;
        lastWeight=null;lastLimit=null;waiting=true;
        // Start the fresh read independently of both optional subscriptions.
        // Old callbacks can arrive after a world change or rapid close/reopen.
        attempt=0;delay.after(1,read);
        try{inventoryId=xs.subscribe("Game.GetHUDInventory",function(data:Dynamic,name:String,items:Array<Dynamic>){
            if(token==generation)onItems(data,name,items);
        });}catch(_:Dynamic){inventoryId=0;}
        try{characterId=xs.subscribe("Game.GetCharacter",function(data:Dynamic,name:String){
            if(token==generation)onWeight(data,name);
        });}catch(_:Dynamic){characterId=0;}
        if(inventoryId<=0 || characterId<=0)log("partial notifications #"+visit);
        #if p76_diagnostics
        probe.note("events items="+inventoryId+" weight="+characterId);
        #end
    }
    function unwatchLoadout():Void{
        if(inventoryId>0)try{xs.unsubscribe(inventoryId);}catch(_:Dynamic){}
        if(characterId>0)try{xs.unsubscribe(characterId);}catch(_:Dynamic){}
        inventoryId=0;characterId=0;waiting=false;
    }
    function changed(reason:String):Void{
        if(!inPip || !running || waiting)return;
        // The scheduled read includes the latest rows. Repeated inventory
        // notifications must not keep pushing a pending audit into the future.
        if(reason=="inventory" && (retryAudit || holdingVerified))return;
        retryAudit=false;
        #if p76_diagnostics probe.note("refresh "+reason); #end
        // Worn slots can update before carry weight. A weight notification
        // replaces this one-shot fallback, including during a rapid swap.
        var equipment=reason=="equipment";
        waiting=!equipment;
        lightCheck=reason=="inventory";
        retries=0;
        attempt=0;delay.after(equipment?750:150,read);
    }
    function onWeight(data:Dynamic,name:String):Void{
        if(!inPip || data==null || data.character==null)return;
        var player:Dynamic=data.character;
        if(player.currWeight!=null && (lastWeight==null || Math.abs(player.currWeight-lastWeight)>0.0001 ||
            (lastLimit!=null && player.maxWeight!=lastLimit)))changed("weight");
        lastWeight=player.currWeight;lastLimit=player.maxWeight;
    }
    function onItems(data:Dynamic,name:String,items:Array<Dynamic>):Void{
        if(!inPip)return;
        // The subscription sends the full snapshot once. The opening read
        // already covers that snapshot. Later delivery gaps use null too.
        if(items==null){
            if(!firstList || !reportedDraw || lastSums==null)changed("snapshot");
            firstList=false;return;
        }
        firstList=false;
        var list:Array<Dynamic>=data==null || data.inventory==null?null:data.inventory.InventoryList;
        var refresh=list!=null && list.length!=lastRows;
        for(item in items){
            if(item==null || item.filterFlag==null)continue;
            var flag:Int=item.filterFlag;
            if((flag&(8|16))!=0){changed("equipment");return;}
            if(P76Logic.valid(item))refresh=true;
        }
        if(refresh || (unresolved && items.length>0))changed("inventory");
    }
    // Retry only while a disagreement remains. A real change or menu close
    // cancels the timer. Only incomplete inputs need the final audit.
    function retryIfStale():Void{
        if(!unresolved || retries>=MAX_RETRIES)return;
        retries++;
        delay.after(retries==1?450:1000,function(){
            lightCheck=true;attempt=0;read();
        });
    }
    function unchanged(menu:P76Mass,current:Float):Bool{
        if(lastSums==null || lastRows!=menu.length || current!=lastTotal)return false;
        if((lastQuests==null)!=(menu.quests==null))return false;
        if(lastQuests!=null)for(i in 0...9)if(menu.quests[i]!=lastQuests[i])return false;
        for(i in 0...9)if(menu.sums[i]!=lastSums[i])return false;
        return true;
    }
    function failure(step:String,e:Dynamic):Void{
        #if p76_diagnostics
        probe.failed(step,e);
        #else
        log(step+" failed");
        #end
    }
    function get(key:String):Dynamic{
        try{return xs.callAsObject(key);}catch(e:Dynamic){failure(key,e);return null;}
    }
    function pending():Void{
        if(attempt<3)delay.after(100*attempt,read);
        else {
            redraw.cancel();
            waiting=false;unresolved=true;lastSums=null;retryAudit=false;
            holdingVerified=false;
            if(attempt!=3)return;
            // Keep the early hint, then give late HUD data one more chance.
            delay.after(1000,read);
            log("weight data pending");
            if(panel!=null)try{panel.unavailable();}catch(e:Dynamic){failure("refresh hint",e);}
        }
    }
    function read():Void{
        if(!running || !inPip)return;
        waiting=true;
        attempt++;
        var token=generation;
        if(!startedRead){
            startedRead=true;
            log("Pip-Boy read #"+visit);
        }
        try{readCurrent(token);}catch(e:Dynamic){
            if(token!=generation)return;
            failure("weight read #"+visit,e);
            pending();
        }
    }
    function readCurrent(token:Int):Void{
        var cur:Dynamic=null;
        var rows:Array<Dynamic>=null;
        try{
            var player:Dynamic=get("Game.GetCharacter");
            if(player!=null && player.character!=null){
                cur=player.character.currWeight;
                lastWeight=cur;lastLimit=player.character.maxWeight;
            }
        }catch(e:Dynamic){failure("character weight",e);}
        try{
            var hud:Dynamic=get("Game.GetHUDInventory");
            if(hud!=null && hud.inventory!=null)rows=hud.inventory.InventoryList;
        }catch(e:Dynamic){failure("HUD inventory",e);}
        if(token!=generation)return;
        #if p76_diagnostics
        try{probe.inputs(cur,rows);}catch(e:Dynamic){failure("input summary",e);}
        #end
        if(cur==null || !P76Logic.finite(cur) || cur<0 || rows==null || (cur>0 && rows.length==0)){
            #if p76_diagnostics
            if(attempt>=3){
                probe.mark(cur==null?"CHAR ?":"ROWS ?",false);
                probe.extra(null);
            }
            #end
            pending();return;
        }
        var current:Float=cur;
        var menu:P76Mass;
        var energy:Array<String>;
        try{
            energy=words.energyNames;
            menu=new P76Mass(rows,energy);
        }catch(e:Dynamic){
            failure("category sum",e);
            #if p76_diagnostics
            probe.mark("SUM ?",false);probe.extra(null);
            #end
            pending();return;
        }
        var same=lightCheck && unchanged(menu,current);
        if(same && !(retryAudit && retries==MAX_RETRIES)){
            waiting=false;
            if(holdingVerified && retries==MAX_RETRIES){
                holdingVerified=false;
                render(token,menu.sums,menu.total,current,true);
            }
            #if p76_diagnostics probe.checked(lastShown);probe.drawn(); #end
            retryIfStale();return;
        }
        retryAudit=false;
        lightCheck=false;
        var delta=P76Logic.difference(menu.total,current);
        var questMatch=menu.matchesWithoutQuests(menu.total,current);
        var mismatch=!questMatch && Math.abs(delta)>=2;
        #if p76_diagnostics
        log("weight rows="+menu.length+" total="+menu.total+" game="+current+" delta="+delta);
        try{probe.result(menu);}catch(e:Dynamic){failure("result summary",e);}
        #end
        if(mismatch && attempt==1 && !same){delay.after(150,read);return;}
        if(!inPip)return;
        waiting=false;
        var diagnostic:P76Mass=null;
        var raw:Dynamic=null;
        var check:P76Check=null;
        var missing:String=null;
        var sums=menu.sums,total=menu.total;
        if(questMatch){
            sums=menu.sums.copy();
            menu.subtractQuests(sums);
            total-=menu.questWeight;
            #if p76_diagnostics probe.checked(total); #end
        }
        if(mismatch)try{
            var cards=get("Game.GetPerks");
            var perks:Array<Dynamic>=cards==null?null:cards.perks;
            if(!P76Check.hasCards(perks))missing="cards_missing";
            else {
                raw=get("Game.GetInventory");
                if(raw==null || raw.items==null || (raw.items.length==0 && rows.length>0))
                    missing="inventory_missing";
            }
            if(missing==null){
                diagnostic=new P76Mass(raw.items,energy,false);
                check=new P76Check(rows,raw.items,words,inPowerArmor);
                check.verify(menu,perks,current);
                if(check.result!=null){
                    sums=check.result;total=check.total;
                }
                #if p76_diagnostics
                log("audit "+check.describe()+" total="+total+" groups="+sums.join(","));
                probe.checked(total);
                #end
            }else log("audit status="+missing);
        }catch(e:Dynamic){failure("weight audit",e);}
        if(token!=generation)return;
        if(!reportedQuest && (questMatch || (check!=null && check.result!=null && check.excludedQuest))){
            reportedQuest=true;
            log("verified quest exclusion mass="+menu.questWeight+" via="+(questMatch?"HUD":"audit"));
        }
        // Gear can lead the character's weight update. If the visible result
        // still matches both inputs, keep it only during the existing retries.
        holdingVerified=check!=null && check.status=="unresolved" && retries<MAX_RETRIES &&
            !unresolved && reportedDraw && panel!=null && panel.visible && unchanged(menu,current);
        unresolved=Math.abs(P76Logic.difference(total,current))>=2;
        // Character weight and HUD sums can stay fixed while the independent
        // inventory and perk providers finish updating.
        retryAudit=unresolved && retries<MAX_RETRIES && (missing!=null ||
            (check!=null && (check.status=="inventory_changed" || check.status=="invalid_rows")));
        if(same)log("audit retry status="+(missing!=null?missing:check==null?"failed":check.status));
        lastSums=menu.sums;lastQuests=menu.quests;lastRows=menu.length;lastTotal=current;
        #if p76_diagnostics lastShown=total; #end
        if(!inPip)return;
        redraw.cancel();
        if(!holdingVerified)render(token,sums,total,current,true);
        #if p76_diagnostics
        probe.extra(raw);
        #end
        try{
            P76Log.update(xs.modStorage,P76Log.timestamp(),menu,current,diagnostic,check,questMatch,missing);
            #if p76_diagnostics probe.note("storage check complete"); #end
        }catch(e:Dynamic){failure("storage",e);}
        retryIfStale();
    }
    function render(token:Int,sums:Array<Float>,total:Float,current:Float,canRetry:Bool):Void{
        if(token!=generation || !running || !inPip)return;
        if(panel!=null)try{
            panel.show(sums,total,current);
            if(!reportedDraw){
                reportedDraw=true;
                log("Pip-Boy draw #"+visit+" visible="+panel.visible);
            }
            #if p76_diagnostics
            log("draw x="+panel.x+" y="+panel.y+" scale="+panel.scaleX);
            probe.drawn();
            #end
        }catch(e:Dynamic){
            panel.visible=false;
            #if p76_diagnostics
            failure("draw "+panel.step,e);probe.mark("DRAW ?",false);
            #else
            failure("draw #"+visit,e);
            #end
            // Retry the same values once after a transient text-field error.
            // Never request the inventory again because a draw failed.
            if(canRetry)redraw.after(100,function(){render(token,sums,total,current,false);});
        }else log("panel not initialized, calculation retained");
    }
}
