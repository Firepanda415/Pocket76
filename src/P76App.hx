// xScal 0.7.45+. Listen for loadout changes only while ITEM is visible.
// Always defer reads until the event has returned.
class P76App {
    static inline var ITEM_PAGE=2;
    var xs:Dynamic;
    var panel:P76Panel;
    var lang:Int;
    var words:Dynamic;
    var provider:String->Dynamic;
    var pages:Dynamic;
    var changes:Dynamic;
    var id=0;
    var inventoryId=0;
    var characterId=0;
    var lastWeight:Dynamic;
    var lastLimit:Dynamic;
    var firstList=true;
    var waiting=false;
    var unresolved=false;
    var lastSums:Array<Float>;
    var lastTotal:Float;
    var lastRows=0;
    var lightCheck=false;
    var retries=0;
    var running=false;
    var inPip=false;
    var inPowerArmor=false;
    var page=0;
    var active=false;
    var attempt=0;
    var delay=new P76Delay();
    var pageListener:Dynamic->Void;
    var changeListener:Dynamic->Void;
    var watchAttempted=false;
    var lastMode="";
    var lastMenu="";
    #if p76_diagnostics
    var diagnostics=0;
    var probe:P76Debug;
    var lastShown=0.;
    #end

    public function new(api:Dynamic,view:P76Panel,language:Int,readProvider:String->Dynamic){
        xs=api;panel=view;lang=language;provider=readProvider;
        words=P76Language.words(language);
        #if p76_diagnostics probe=new P76Debug(xs,panel,provider); #end
        pageListener=onPage;
        changeListener=onChanges;
    }
    function log(s:String):Void{
        try{xs.call("Debug.Log","Pocket76 "+s);}catch(_:Dynamic){}
    }
    public function start():Void{
        if(running)return;
        running=true;
        try{id=xs.subscribe("Game.GetHUDState",onState);}
        catch(_:Dynamic){id=0;}
        log("2.0 HUD "+(#if p76_diagnostics P76Debug.label #else "release" #end)+" subscription="+id+" lang="+P76Language.codes()[lang]);
        #if p76_diagnostics probe.boot(); #end
        if(id<=0){stop();return;}
    }
    public function stop():Void{
        running=false;
        delay.cancel();
        unwatchLoadout();
        #if p76_diagnostics probe.close(); #end
        active=false;inPip=false;if(panel!=null)panel.visible=false;
        if(id>0)try{xs.unsubscribe(id);}catch(_:Dynamic){}
        id=0;
        if(pages!=null)try{pages.removeEventListener("change",pageListener);}catch(_:Dynamic){}
        if(changes!=null)try{changes.removeEventListener("change",changeListener);}catch(_:Dynamic){}
        pages=null;changes=null;watchAttempted=false;page=0;
        lastMode="";lastMenu="";
    }
    function watch(key:String,callback:Dynamic->Void):Dynamic{
        try{
            var p:Dynamic=provider(key);
            if(p!=null){p.addEventListener("change",callback);return p;}
        }catch(e:Dynamic){log("provider unavailable "+key);}
        return null;
    }
    function bindPages():Void{
        if(watchAttempted)return;
        watchAttempted=true;
        pages=watch("PageTabData",pageListener);
        changes=watch("PipBoyChangesProvider",changeListener);
        #if p76_diagnostics log("tabs="+(pages!=null)+" changes="+(changes!=null)); #end
    }
    function setPage(value:Dynamic):Void{
        if(value==null)return;
        var index=Std.int(value);
        if(index<0 || index>4 || index==page)return;
        page=index;
        #if p76_diagnostics
        if(inPip){
            log("page="+index);
            probe.page(true,index);
        }
        #end
        update();
    }
    function onPage(e:Dynamic):Void{
        if(running && e!=null && e.data!=null)setPage(e.data.PageIndex);
    }
    function onChanges(e:Dynamic):Void{
        if(!running || e==null || e.data==null)return;
        readChanges(e.data);
    }
    function readChanges(data:Dynamic):Void{
        var list:Array<Dynamic>=data==null?null:data.changes;
        if(list!=null)for(v in list)if(v!=null && v.type==1){setPage(v.primaryValue);return;}
    }
    function onState(data:Dynamic,name:String):Void{
        if(!running || data==null)return;
        var stack:Array<Dynamic>=data.menus==null?null:data.menus.menuStackA;
        var mode:String=data.mode==null || data.mode.hudMode==null?"":data.mode.hudMode;
        var top="";
        if(stack!=null){
            // On PC the active menu sits underneath the cursor layer.
            var i=stack.length;
            while(i>0){
                var entry=stack[--i];
                if(entry==null || entry.menuName==null || entry.menuName=="CursorMenu")continue;
                top=entry.menuName;break;
            }
        }
        var armorChanged=data.mode!=null && data.mode.inPowerArmor!=null && inPowerArmor!=data.mode.inPowerArmor;
        if(armorChanged)inPowerArmor=data.mode.inPowerArmor;
        if(mode==lastMode && top==lastMenu && !armorChanged)return;
        lastMode=mode;lastMenu=top;
        #if p76_diagnostics
        if(diagnostics<24){
            diagnostics++;
            log("HUD mode="+mode+" top="+top);
        }
        #end
        var key=top.toLowerCase();
        var pipMode=mode.toLowerCase()=="pipboy" || mode.toLowerCase()=="pipboyhudmode";
        var open=switch(key){
            case "pipboymenu","newpipboymenu","pipboy":true;
            case "","hudmenu":pipMode;
            default:false;
        };
        if(open==inPip){
            if(armorChanged && active)changed("equipment");
            return;
        }
        if(open){
            bindPages();
            // The first page change may already have fired before the HUD saw
            // the menu open. Read the current snapshot before scheduling work.
            if(changes!=null)try{readChanges(changes.data);}catch(_:Dynamic){}
            if(pages!=null)try{if(pages.data!=null)setPage(pages.data.PageIndex);}catch(_:Dynamic){}
            #if p76_diagnostics log("open page="+page); #end
        }else if(pages==null && changes==null)watchAttempted=false;
        inPip=open;
        #if p76_diagnostics probe.page(open,page); #end
        update();
    }
    function update():Void{
        var want=running && inPip && page==ITEM_PAGE;
        if(want==active)return;
        active=want;
        delay.cancel();
        if(panel!=null)panel.visible=false;
        if(!want){unwatchLoadout();return;}
        // Returning from either card screen also enters here. There is no
        // Game.GetPerks event and no reason to read cards in a closed menu.
        firstList=true;unresolved=false;lastSums=null;lightCheck=false;retries=0;
        lastWeight=null;lastLimit=null;waiting=true;
        try{inventoryId=xs.subscribe("Game.GetHUDInventory",onItems);}catch(_:Dynamic){inventoryId=0;}
        try{characterId=xs.subscribe("Game.GetCharacter",onWeight);}catch(_:Dynamic){characterId=0;}
        #if p76_diagnostics
        probe.note("events items="+inventoryId+" weight="+characterId);
        #end
        attempt=0;delay.after(1,read);
    }
    function unwatchLoadout():Void{
        if(inventoryId>0)try{xs.unsubscribe(inventoryId);}catch(_:Dynamic){}
        if(characterId>0)try{xs.unsubscribe(characterId);}catch(_:Dynamic){}
        inventoryId=0;characterId=0;waiting=false;
    }
    function changed(reason:String):Void{
        if(!active || !running || waiting)return;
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
        if(!active || data==null || data.character==null)return;
        var player:Dynamic=data.character;
        if(player.currWeight!=null && (lastWeight==null || Math.abs(player.currWeight-lastWeight)>0.0001 ||
            (lastLimit!=null && player.maxWeight!=lastLimit)))changed("weight");
        lastWeight=player.currWeight;lastLimit=player.maxWeight;
    }
    function onItems(data:Dynamic,name:String,items:Array<Dynamic>):Void{
        if(!active)return;
        // The subscription sends the full snapshot once. The opening read
        // already covers that snapshot. Later delivery gaps use null too.
        if(items==null){
            if(!firstList)changed("snapshot");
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
    // Retry only while a disagreement remains. A real change or tab switch
    // cancels the timer. Identical input never repeats the expensive audit.
    function retryIfStale():Void{
        if(!unresolved || retries>=2)return;
        retries++;
        delay.after(retries==1?450:1000,function(){
            lightCheck=true;attempt=0;read();
        });
    }
    function unchanged(menu:P76Mass,current:Float):Bool{
        if(lastSums==null || lastRows!=menu.length || current!=lastTotal)return false;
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
            waiting=false;unresolved=true;lastSums=null;log("weight data pending");
            if(panel!=null)try{panel.unavailable();}catch(e:Dynamic){failure("refresh hint",e);}
        }
    }
    function read():Void{
        if(!active)return;
        waiting=true;
        attempt++;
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
            waiting=false;
            failure("category sum",e);
            #if p76_diagnostics
            probe.mark("SUM ?",false);probe.extra(null);
            #end
            return;
        }
        if(lightCheck && unchanged(menu,current)){
            waiting=false;
            #if p76_diagnostics probe.checked(lastShown);probe.drawn(); #end
            retryIfStale();return;
        }
        lightCheck=false;
        var delta=P76Logic.difference(menu.total,current);
        var mismatch=Math.abs(delta)>=2;
        #if p76_diagnostics
        log("weight rows="+menu.length+" total="+menu.total+" game="+current+" delta="+delta);
        try{probe.result(menu);}catch(e:Dynamic){failure("result summary",e);}
        #end
        if(mismatch && attempt==1){delay.after(150,read);return;}
        if(!active)return;
        waiting=false;
        var diagnostic:P76Mass=null;
        var raw:Dynamic=null;
        var check:P76Check=null;
        var sums=menu.sums,total=menu.total;
        if(mismatch)try{
            var cards=get("Game.GetPerks");
            raw=get("Game.GetInventory");
            if(raw!=null && raw.items!=null){
                diagnostic=new P76Mass(raw.items,energy,false);
                check=new P76Check(rows,raw.items,words,inPowerArmor);
                check.verify(menu,cards==null?null:cards.perks,current);
                if(check.result!=null){
                    sums=check.result;total=check.total;
                }
                #if p76_diagnostics
                log("audit "+check.describe()+" total="+total+" groups="+sums.join(","));
                probe.checked(total);
                #end
            }else log("audit status=inventory_missing");
        }catch(e:Dynamic){failure("weight audit",e);}
        unresolved=Math.abs(P76Logic.difference(total,current))>=2;
        lastSums=menu.sums;lastRows=menu.length;lastTotal=current;
        #if p76_diagnostics lastShown=total; #end
        if(!active)return;
        if(panel!=null)try{
            panel.show(sums,total,current);
            #if p76_diagnostics
            log("draw x="+panel.x+" y="+panel.y+" scale="+panel.scaleX);
            probe.drawn();
            #end
        }catch(e:Dynamic){
            panel.visible=false;
            #if p76_diagnostics
            failure("draw "+panel.step,e);probe.mark("DRAW ?",false);
            #else
            failure("draw",e);
            #end
        }else log("panel not initialized, calculation retained");
        #if p76_diagnostics
        probe.extra(raw);
        #end
        try{
            P76Log.update(xs.modStorage,P76Log.timestamp(),menu,current,diagnostic,check);
            #if p76_diagnostics probe.note("storage check complete"); #end
        }catch(e:Dynamic){failure("storage",e);}
        retryIfStale();
    }
}
