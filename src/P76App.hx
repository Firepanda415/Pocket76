#if flash
import flash.display.Sprite;
import flash.events.Event;
import flash.text.TextField;
#else
import TestUI.Sprite;
import TestUI.Event;
import TestUI.TextField;
#end

@:keep
class P76App {
    static var bag:P76App;
    #if pocket76_legendary
    static var bench:P76App;
    static var scrapSession:P76App;
    #end
    var root:Dynamic;
    var ui:Dynamic;
    var api:Dynamic;
    var mode:String;
    var lang=0;
    var words:Dynamic;
    #if pocket76_legendary
    var book:P76Book;
    var key:String;
    #end
    var timer=new P76Delay();
    var visible=false;
    var stopped=false;
    var attempt=0;
    var panel:Sprite;
    var fields:Array<TextField>=[];
    var started=0;
    #if pocket76_legendary
    var exited=false;
    var messages:Dynamic;
    var recipesList:Dynamic;
    var recorded=false;
    var pending:Array<String>=[];
    var reported=false;
    var reportedMark=false;
    var lastList:Dynamic;
    var lastSize=-1;
    var lastMask=0;
    #end
    var cached:Array<Dynamic>;
    var snapshot:P76Snapshot;
    var currentMass:Float;
    var rawTotal:Float;
    var noted=false;
    #if pocket76_legendary
    var sampled=0;
    #end
    function new(menu:Dynamic,manager:Dynamic,kind:String){
        root=menu;ui=manager;mode=kind;
        root.addEventListener(Event.REMOVED_FROM_STAGE,removed);
    }
    function removed(e:Event):Void{if(e.target==root)close();}
    function close():Void{
        if(stopped)return;
        timer.cancel();stopped=true;cached=null;snapshot=null;
        #if pocket76_legendary
        if(mode=="scrap")try{finishScrap();}catch(e:Dynamic){log("scrap close "+Std.string(e));}
        if(mode=="recipes")try{rememberRecipes();save();}catch(e:Dynamic){log("recipe close "+Std.string(e));}
        if(messages!=null)try{messages.removeEventListener("change",collect);}catch(e:Dynamic){}
        if(recipesList!=null)try{recipesList.removeEventListener("ListInfoObject::entryListChange",changed);}catch(e:Dynamic){}
        #end
        root.removeEventListener(Event.REMOVED_FROM_STAGE,removed);
        if(panel!=null && panel.parent!=null)panel.parent.removeChild(panel);
        if(bag==this)bag=null;
        #if pocket76_legendary
        if(bench==this)bench=null;
        if(scrapSession==this)scrapSession=null;
        #end
    }
    static function keys(o:Dynamic):String{
        try{if(o!=null)return Reflect.fields(o).slice(0,32).join(",");}catch(e:Dynamic){}
        return "-";
    }
    function log(s:String):Void{
        try{if(api!=null)api.call("Debug.Log","Pocket76 "+s);}catch(e:Dynamic){}
    }
    function data(name:String):Dynamic{
        try{
            var p=ui.GetDataFromClient(name,true);
            if(p!=null && p.data!=null)return p.data;
        }catch(e:Dynamic){}
        return null;
    }
    function connect():Void{
        if(api!=null)return;
        var st:Dynamic=root.stage;
        var owners:Array<Dynamic>=[root];
        try{if(root.parent!=null)owners.push(root.parent);}catch(e:Dynamic){}
        try{if(st!=null && st.numChildren>0)owners.push(st.getChildAt(0));}catch(e:Dynamic){}
        if(st!=null)owners.push(st);
        for(holder in owners){
            try{
                var code:Dynamic=holder.__SFCodeObj;
                if(code!=null && code.modStorage!=null){api=code;break;}
            }catch(e:Dynamic){}
        }
        var t=new TextField(),parts=[];
        for(k in ["$SCRAP","$INVENTORY","$Settings","$InventoryCategoryArmor"]){t.text=k;parts.push(t.text);}
        lang=P76Logic.detect(parts);
        words=P76Language.words(lang);
        log("1.1 "+mode+" lang="+words.code);
    }
    #if pocket76_legendary
    static function characterName(o:Dynamic):String{
        if(o==null)return null;
        for(k in ["characterName","CharacterName","name"]){
            var v:Dynamic=Reflect.field(o,k);
            if(Std.isOfType(v,String) && v!="" && v.indexOf("\x00")<0)return v;
        }
        return null;
    }
    function load():Void{
        if(book!=null || api==null)return;
        var info:Dynamic=data("CharacterInfoData");
        var name=characterName(info);
        var extra:Dynamic=null;
        if(name==null){
            try{
                extra=api.call("Game.GetPlayerInfo");
                if(Std.isOfType(extra,String))extra=P76Json.parse(extra);
                name=characterName(extra);
                if(name==null && extra!=null)name=characterName(extra.character);
            }catch(e:Dynamic){}
        }
        if(name==null){
            log("no character fields="+keys(info)+" player="+keys(extra));
            return;
        }
        // Character names stay out of diagnostic logs and modStorage file paths.
        var n=7;
        for(i in 0...name.length)n=(n*31+P76Logic.code(name,i))&0x7fffffff;
        key="pocket76known"+n;
        var saved:Array<Dynamic>=[];
        try{
            var raw:Dynamic=api.modStorage.load(key);
            if(Std.isOfType(raw,String) && raw!=""){
                var doc:Dynamic=P76Json.parse(raw);
                if(doc!=null && doc.boxes!=null)saved=doc.boxes;
            }
        }catch(err:Dynamic){log("known data unreadable");return;}
        book=new P76Book(lang,saved);
        log(mode+" known="+book.count);
    }
    function save():Void{
        if(key==null || book==null || !book.dirty)return;
        var payload='{"boxes":['+book.entries().join(",")+']}';
        var ok=api.modStorage.save(key,payload);
        var identical=false;
        try{identical=api.modStorage.load(key)==payload;}catch(ignore:Dynamic){}
        if(ok==true && identical)book.dirty=false;
        log(mode+" stored="+ok+" verified="+identical+" known="+book.count);
    }
    #end
    public static function attach(menu:Dynamic,manager:Dynamic):Void{
        try{
            if(bag!=null && bag.root==menu)return;
            if(bag!=null)bag.close();
            bag=new P76App(menu,manager,"inventory");
        }catch(e:Dynamic){}
    }
    public static function showBag(menu:Dynamic,value:Bool):Void{
        var a=bag;
        if(a==null || a.root!=menu || a.visible==value || a.stopped)return;
        try{
            a.visible=value;
            a.timer.cancel();a.cached=null;a.snapshot=null;
            if(a.panel!=null)a.panel.visible=false;
            #if pocket76_legendary
            if(!value){a.book=null;a.key=null;}
            a.reported=false;a.reportedMark=false;
            #end
            if(!value)return;
            a.attempt=0;
            a.noted=false;
            a.started=now();
            a.timer.after(1,a.readWeights);
        }catch(e:Dynamic){a.log("visibility "+Std.string(e));}
    }
    public static function bagMode(menu:Dynamic):Void{
        var a=bag;
        if(a!=null && a.root==menu && a.panel!=null)try{a.panel.visible=a.allowed();}catch(e:Dynamic){}
    }
    function allowed():Bool{return visible && root.List_mc.visible && !root.ModalFadeRect_mc.visible;}
    static function now():Int{
        #if flash
        return flash.Lib.getTimer();
        #else
        return 0;
        #end
    }
    function readWeights():Void{
        if(stopped || !visible)return;
        attempt++;
        try{
            connect();
            #if pocket76_legendary
            try{load();}catch(e:Dynamic){log("known load "+Std.string(e));}
            #end
            var footer:Dynamic=root.SharedData;
            if(footer==null || footer.CurrentWeight==null)footer=data("PipBoyINVFooterProvider");
            var current:Float=footer!=null && footer.CurrentWeight!=null?footer.CurrentWeight:-1.0;
            var src:Dynamic=data("PlayerInventoryData");
            var rows:Array<Dynamic>=src==null?null:src.InventoryList;
            if(rows!=null && (rows.length>0 || current==0)){
                var sums=P76Logic.totals(rows,words.energyNames);
                var total=0.;for(w in sums)total+=w;
                if(total>0 || current==0 || (current>0 && rows.length>0)){
                    log("menu rows="+rows.length+" total="+total+" game="+current+" ms="+(now()-started));
                    var checking=current>=0 && api!=null && P76Logic.difference(total,current)!=0;
                    paint(sums,total,current,checking);
                    if(checking){
                        rawTotal=total;currentMass=current;cached=rows;
                        timer.after(1,compare);
                    }else maintainLog();
                    return;
                }
            }
            if(attempt<3){timer.after(100,readWeights);return;}
            log("no menu weights fields="+keys(src)+" first="+(rows!=null && rows.length>0?keys(rows[0]):"-")+" game="+current);
            paint(null,0);
        }catch(e:Dynamic){log("weights failed "+Std.string(e));}
    }
    function maintainLog(?fix:P76Mass):Void{
        if(api==null)return;
        try{P76Log.update(api.modStorage,Date.now().getTime(),fix,currentMass);}
        catch(e:Dynamic){log("weight log "+Std.string(e));}
    }
    function compare():Void{
        if(!visible || stopped || cached==null)return;
        var items:Array<Dynamic>=null;
        try{
            if(snapshot==null){
                var response:Dynamic=api.call("Game.GetInventory");
                if(!Std.isOfType(response,String))throw "inventory unavailable";
                snapshot=new P76Snapshot(response);
            }
            if(!snapshot.batch()){timer.after(1,compare);return;}
            if(snapshot.items.length==0 && currentMass>0)throw "empty snapshot";
            items=snapshot.items;
        }catch(e:Dynamic){
            log("inventory unavailable: "+Std.string(e));
        }
        snapshot=null;
        try{
            var cards:Array<Int>=null;
            try{cards=P76Perks.read(api.call("Game.GetPerks"));}catch(e:Dynamic){}
            var fix=P76Mass.reconcile(cached,items,lang,currentMass,cards);
            log("rates cards="+(cards==null?"unavailable":cards.join(","))+" "+fix.decisions.join(" "));
            log("mass rows="+cached.length+"/"+(items==null?"n/a":Std.string(items.length))+" pairs="+fix.matched+" menu="+fix.menu.total+
                " inventory="+(items==null?"n/a":Std.string(fix.inventory.total))+" total="+fix.total+" game="+currentMass+" ms="+(now()-started)+" "+fix.used);
            if(!noted && Math.floor(fix.total)!=Math.floor(currentMass)){
                var grouped:Array<Float>=fix.sums;
                var quest=0.,equipped=0.,zeroed=0.;
                for(row in cached){
                    if(row==null || row.weight==null || row.count==null)continue;
                    var mass:Float=row.weight*row.count;
                    if(row.isWeightless==true){zeroed+=mass;continue;}
                    if(row.isQuestItem==true)quest+=mass;
                    if(row.equipState!=null && row.equipState>0)equipped+=mass;
                }
                log("weight residual="+(fix.total-currentMass)+" quest="+quest+" equipped="+equipped+" weightless="+zeroed+" groups="+grouped.join(","));
                noted=true;
            }
            paint(fix.sums,fix.total,currentMass);
            maintainLog(fix);
        }catch(e:Dynamic){log("weight comparison "+Std.string(e));drawReading(rawTotal,currentMass);maintainLog();}
        cached=null;
    }
    #if pocket76_legendary
    public static function selection(menu:Dynamic,input:Dynamic,kind:Int):Void{
        var a=bag;
        if(kind!=1 || a==null || a.root!=menu || !a.visible || a.sampled>=6)return;
        try{
            var row=menu.List_mc.selectedEntry;
            var card:Array<Dynamic>=input.ItemDetails.InfoCardData;
            if(row==null || card==null)return;
            for(line in card)if(line.text=="$wt"){
                a.log("selection weight="+line.value+" row="+row.Weight+" count="+row.Count+(a.sampled==0?" keys="+keys(row):""));
                a.sampled++;break;
            }
        }catch(e:Dynamic){}
    }
    #end
    function drawReading(total:Float,current:Float):Void{
        var actual=Math.floor(current);
        var delta=P76Logic.difference(total,current);
        var warn=Math.abs(delta)>=2;
        var text=warn?words.diff+" "+(delta>0?"+":"")+delta:words.actual+" "+actual;
        P76Font.write(fields[9],text,14,warn?0xff9f61:0xffdc83,"center",null);
    }
    function paint(sums:Array<Float>,total:Float,current:Float=-1,checking:Bool=false):Void{
        if(panel==null){
            panel=new Sprite();panel.name="Pocket76Weights";
            panel.mouseEnabled=false;panel.mouseChildren=false;
            panel.x=103;panel.y=572;
            panel.graphics.beginFill(0x0b1612,0.80);
            panel.graphics.drawRoundRect(0,0,440,44,4,4);
            panel.graphics.endFill();
            for(i in 0...10){
                var f=P76Font.create();f.mouseEnabled=false;f.selectable=false;
                f.x=1+(i%5)*88;f.y=Std.int(i/5)*21+1;
                f.width=86;f.height=21;f.wordWrap=false;f.multiline=false;
                panel.addChild(f);fields.push(f);
            }
            root.addChild(panel);
        }
        var labels:Array<String>=words.short;
        for(i in 0...10){
            var f=fields[i];
            f.visible=sums!=null || i==0;
            if(!f.visible)continue;
            f.width=sums==null?438:86;
            if(i==9 && current>=0 && sums!=null){
                // Base weights can be much higher until reductions have been reconciled.
                drawReading(checking?current:total,current);
                continue;
            }
            var number=sums==null?"":" "+Std.string(Math.floor((i==9?total:sums[i])+0.000001));
            var line=sums==null?words.noWeight:words.display[i]+number;
            var compact:String=sums==null?null:labels[i]+number;
            P76Font.write(f,line,14,i==9?0xffdc83:0xe1f5ce,"center",compact);
        }
        panel.visible=allowed();
    }
    #if pocket76_legendary
    public static function decorate(lines:Array<Dynamic>):Array<Dynamic>{
        var a=bag;
        if(a==null || !a.visible || lines==null || lines.length==0)return lines;
        try{
            if(!a.reported){
                a.reported=true;
                a.log("descriptions="+lines.length+" fields="+keys(lines[0]));
                var sample:Dynamic=lines[0];
                if(sample.text=="Description" && Std.isOfType(sample.value,String))
                    a.log("description example="+sample.value.substring(0,100));
            }
            if(a.book!=null){
                var updated=a.book.decorate(lines);
                if(updated!=lines && !a.reportedMark){a.log("learned mark sent to card");a.reportedMark=true;}
                return updated;
            }
        }catch(err:Dynamic){a.log("card skipped "+Std.string(err));}
        return lines;
    }

    public static function recipes(menu:Dynamic,manager:Dynamic):Void{
        try{
            if(bench!=null && bench.root!=menu)bench.close();
            if(bench==null)bench=new P76App(menu,manager,"recipes");
            if(bench.recipesList==null){
                bench.recipesList=menu.ModListObject;
                bench.recipesList.addEventListener("ListInfoObject::entryListChange",bench.changed);
            }
            bench.lastList=null;bench.timer.after(90,bench.rememberRecipes);
        }catch(e:Dynamic){if(bench!=null)bench.log("recipe setup "+Std.string(e));}
    }
    function changed(e:Event):Void{
        if(!stopped && root.isCrafting==true)timer.after(50,rememberRecipes);
    }
    function rememberRecipes():Void{
        if(root.isCrafting!=true)return;
        try{
            connect();load();
            var list:Array<Dynamic>=root.ModListObject.entryList;
            if(book==null || list==null || list.length==0)return;
            var filter:Dynamic=null;
            try{filter=root.ModSlotBase_mc.ModSlotList_mc.filterer;}catch(ignore:Dynamic){}
            var mask:Int=filter!=null && filter.itemFilter!=null?filter.itemFilter:-1;
            if(list==lastList && list.length==lastSize && mask==lastMask)return;
            lastList=list;lastSize=list.length;lastMask=mask;
            if(!recorded)log("source rows="+list.length+" fields="+keys(list[0]));
            var before=book.count;
            var starred=0;
            var shown=0;
            var mapped=book.confirmed;
            var errors=0;
            var flags:Array<String>=[];
            var activeFlags=0;
            for(item in list){
                if(item==null)continue;
                try{
                    var text:String=Reflect.field(item,"text");
                    if(text!=null && (text.indexOf("¬")>=0 || text.indexOf("★")>=0)){
                        starred++;
                        var flag:Dynamic=Reflect.field(item,"filterFlag");
                        if((Std.int(flag)&mask)!=0)activeFlags++;
                        var code=Std.string(flag);
                        if(flags.length<6 && flags.indexOf(code)<0)flags.push(code);
                        // Use the same predicate as the recipe list. Missing knowledge fields are not Boolean flags.
                        if(filter==null || flag==null)continue;
                        var active:Bool;
                        try{active=filter.EntryMatchesFilter(item);}
                        catch(err:Dynamic){active=(Std.int(flag)&mask)!=0;}
                        if(!active)continue;
                        shown++;
                        var box=P76BoxNames.exact(lang,text);
                        if(box>0)book.addBox(box);
                        else book.byName(text,true);
                        if(shown==1)log("recipe first="+text.substring(0,42)+" box="+box+" match="+(book.confirmed>mapped)+" step="+book.step);
                    }
                }catch(err:Dynamic){
                    if(errors++==0)log("recipe row "+book.step+" "+Std.string(err));
                    if(errors>=3)break;
                }
            }
            if(!recorded || starred>0 || book.count>before){
                log("recipes rows="+list.length+" starred="+starred+" visible="+shown+" matched="+(book.confirmed-mapped)+" added="+(book.count-before)+" mask="+mask+" maskHits="+activeFlags+" flags="+flags.join(","));
                recorded=true;
            }
            save();
        }catch(e:Dynamic){log("recipes failed "+(book==null?"start":book.step)+" "+Std.string(e));}
    }
    public static function scrap(menu:Dynamic,manager:Dynamic):Void{
        try{
            if(scrapSession!=null && scrapSession.root!=menu)scrapSession.close();
            var opts:Dynamic=menu.isOpen?manager.GetDataFromClient("ContainerOptionsData",true).data:null;
            if(opts==null || opts.isWorkbench!=true){
                if(scrapSession!=null)scrapSession.close();
                return;
            }
            if(scrapSession!=null)return;
            var a=new P76App(menu,manager,"scrap");
            scrapSession=a;
            a.connect();
            a.messages=manager.GetDataFromClient("HUDMessageProvider",true);
            if(a.messages!=null)a.messages.addEventListener("change",a.collect);
        }catch(e:Dynamic){if(scrapSession!=null)scrapSession.log("scrap setup "+Std.string(e));}
    }
    function collect(e:Event):Void{
        try{
            if(messages==null || messages.data==null)return;
            var items:Array<Dynamic>=messages.data.messages;
            if(items==null)return;
            var fmt:String=words.unlock;
            var start=fmt.substring(0,fmt.indexOf("%s"));
            for(m in items){
                var s:String=m.messageText;
                if(s!=null && s.indexOf(start)>=0 && pending.indexOf(s)<0)pending.push(s);
            }
        }catch(e:Dynamic){}
    }
    public static function beforeExit(menu:Dynamic):Void{
        var s=scrapSession;
        if(s==null || s.root!=menu)return;
        try{if(menu.modalActive!=true)s.finishScrap();}catch(e:Dynamic){s.log("exit "+Std.string(e));}
    }
    function finishScrap():Void{
        if(exited)return;
        exited=true;
        connect();collect(null);
        var craft:Dynamic=data("CraftingMenuData");
        var list:Array<Dynamic>=null;
        if(craft!=null)for(k in ["recipes","recipeList","RecipeList","recipesA","knownRecipes"]){
            var field:Dynamic=Reflect.field(craft,k);
            if(Std.isOfType(field,Array)){list=field;break;}
        }
        log("scrap close unlocks="+pending.length+" recipeFields="+keys(craft)+" recipes="+(list==null?0:list.length));
        if(pending.length==0 && list==null)return;
        load();
        if(book==null)return;
        if(list!=null)for(item in list)book.recipe(item,true);
        for(s in pending)book.notification(s);
        save();
    }
    #end
}
