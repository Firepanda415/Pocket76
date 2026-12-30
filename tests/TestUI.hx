class TextFormat {
    public var font:String;
    public var size:Int;
    public var color:Int;
    public var leading:Int;
    public var align:String;
    public function new(font:String,size:Int,color:Int){}
}
class TextField {
    public var parent:Dynamic;
    public var visible=true;
    public var name="hint";
    public function new(){}
    public var x:Float=0;
    public var y:Float=0;
    public var width:Float=240;
    public var height:Float=28;
    public var embedFonts=false;
    public var textColor:Int;
    public var wordWrap=false;
    public static var lang=1;
    public var text(default,set):String="";
    function set_text(v:String):String {
        var i=["$SCRAP","$INVENTORY","$Settings","$InventoryCategoryArmor"].indexOf(v);
        text=i<0?v:P76Language.probes()[lang][i];return text;
    }
    public var mouseEnabled:Bool=true;
    public var selectable:Bool=true;
    public var multiline:Bool=false;
    public var defaultTextFormat:TextFormat;
    public var applied:TextFormat;
    public function setTextFormat(fmt:TextFormat):Void{
        if(text=="")throw "style applied before text";
        applied=fmt;
    }
}
class Sprite {
    public var buttonMode=false;
    public var alpha=1.;
    public var mouseEnabled=true;
    public var mouseChildren=true;
    public var visible=true;
    public var name:String="";
    public var parent:Dynamic;
    public var x:Float=0;
    public var y:Float=0;
    public var scaleX=1.;
    public var scaleY=1.;
    public var children:Array<Dynamic>=[];
    public var graphics:Dynamic;
    public var textField=new TextField();
    public var itemIndex:Int=0;
    public function new(){
        graphics={clear:function(){},lineStyle:function(a,b,c){},beginFill:function(a,b){},moveTo:function(a,b){},lineTo:function(a,b){},endFill:function(){},drawRoundRect:function(a,b,c,d,e,f){}};
    }
    public function getChildByName(key:String):Dynamic{
        for(c in children)if(c.name==key)return c;
        return null;
    }
    public function addChild(c:Dynamic){children.push(c);if(Std.isOfType(c,Sprite))c.parent=this;}
}

private class MenuFeed {
    public var data:Dynamic;
    public var listener:Dynamic;
    public var added=0;
    public var removed=0;
    public function new(snapshot:Dynamic){data=snapshot;}
    public function addEventListener(key:String,fn:Dynamic):Void{added++;listener=fn;}
    public function removeEventListener(key:String,fn:Dynamic):Void{
        if(listener==fn){removed++;listener=null;}
    }
    public function hasEventListener(key:String):Bool{return listener!=null;}
    public function send(value:Dynamic):Void{
        data=value;
        if(listener!=null)listener({currentTarget:this,data:data});
    }
}

class TestUI {
    var count=0;
    function check(ok:Bool,msg:String):Void{
        if(!ok)throw msg;
        count++;
    }
    public function new(){
        var subscriber:Dynamic=null;
        var itemFn:Dynamic=null,weightFn:Dynamic=null;
        var perkReads=0,perks:Array<Dynamic>=[];
        var subscriptions=0,removed=0,reads=0,rawReads=0,actions=0;
        var probeReads=#if p76_diagnostics 1 #else 0 #end;
        var current=7.4;
        var rows:Array<Dynamic>=[{text:"武器",weight:5.9,count:1,filterFlag:4},
            {text:"冷冻电池 (500)",weight:0.003,count:500,filterFlag:65536},
            {text:"任务",weight:1.1,count:1,isWeightless:true,filterFlag:8}];
        var raw:Array<Dynamic>=[];
        var notes:Array<String>=[];
        var api:Dynamic={
            call:function(key:String,message:String){
                if(key=="Debug.Log")notes.push(message);else actions++;
            },
            modStorage:{load:function(k:String):String{return "";},save:function(k:String,v:String):Bool{return true;}},
            subscribe:function(key:String,f:Dynamic):Int{
                if(key=="Game.GetHUDInventory"){if(itemFn!=null)throw "duplicate items";itemFn=f;return 38;}
                if(key=="Game.GetCharacter"){if(weightFn!=null)throw "duplicate character";weightFn=f;return 39;}
                check(key=="Game.GetHUDState","no unsupported subscriptions");
                subscriptions++;subscriber=f;return 37;
            },
            unsubscribe:function(id:Int){if(id==37)removed++;if(id==38)itemFn=null;if(id==39)weightFn=null;},
            callAsObject:function(key:String):Dynamic{
                switch(key){
                    case "Game.GetCharacter":return {character:{currWeight:current}};
                    case "Game.GetHUDInventory":reads++;return {inventory:{InventoryList:rows}};
                    case "Game.GetInventory":rawReads++;return {items:raw};
                    case "Game.GetPerks":perkReads++;return {perks:perks};
                    default: actions++;return null;
                }
            }
        };
        var panel=new P76Panel(P76Language.words(1));
        function noProvider(key:String):Dynamic{return null;}
        var app=new P76App(api,panel,1,noProvider);
        function state(menu:String,mode:String="All"){
            subscriber({menus:{menuStackA:menu==""?[]:[{menuName:menu}]},mode:{hudMode:mode}},"Game.GetHUDState");
        }
        function settle(){P76Delay.advance(1000);}
        function reopen(){state("");state("PipboyMenu");settle();}
        app.start();app.start();state("HUDMenu");settle();
        check(subscriptions==1 && reads==0 && !panel.visible,"idle and duplicate add");
        state("PipboyMenu");settle();
        check(panel.visible && reads==1,"opening the Pip-Boy needs no active tab");
        check(panel.visible && panel.x==420 && panel.y>535 && panel.y+44<650,"anchored under list");
        check(panel.children.length==10 && !panel.mouseChildren && !panel.mouseEnabled,"no interception");
        for(field in panel.children)check(field.textColor==0xf7f2b8 && field.applied.color==0xf7f2b8,
            "Pip-Boy text for every category and the actual total");
        check(panel.children[0].text=="武器 5" && panel.children[7].text=="能量 1" &&
              panel.children[9].text=="实重 7" && panel.children[7].applied.size==14,"integer rows");
        for(i in 0...100)state("PipboyMenu");
        settle();
        check(reads==1 && rawReads==probeReads && P76Delay.waiting()==0,"no rescan on unrelated HUD or tab changes");
        check(weightFn!=null && itemFn!=null,"listen while Pip-Boy is open");
        itemFn({},"",null);
        weightFn({character:{currWeight:current,maxWeight:350}},"");
        for(i in 0...50)itemFn({},"",[{filterFlag:4}]);
        settle();check(reads==1 && perkReads==0,"initial data and unrelated updates do not rescan");
        state("MapMenu");settle();
        check(!panel.visible && reads==1 && weightFn==null && itemFn==null,"map hides the panel and detaches loadout");
        state("PipboyMenu");settle();
        check(panel.visible && reads==2,"second open works without a page event");
        state("HUDMenu");state("PipboyMenu");state("MapMenu");settle();
        check(!panel.visible && reads==2,"cancel a pending open on map");
        rows=[{text:"冷冻电池",weight:0.0165,count:1000,filterFlag:65536}];
        raw=[{name:"冷冻电池",weight:0.03,count:1000,filterFlag:65536}];
        current=16;reopen();
        check(rawReads==probeReads && panel.children[7].text=="能量 16" && panel.children[9].text=="实重 16","use adjusted mass once");
        check(rows[0].weight==0.0165 && raw[0].weight==0.03,"shared input unchanged");
        rows=[{text:"frame",filterFlag:8,weight:9.90575,count:1},{text:"meal",filterFlag:32,weight:1.,count:1}];
        // This is a complete, stable loadout with no active reduction.
        perks=[{perkId:P76Cards.ORDNANCE_CARD,rank:2,equipped:false}];
        raw=[{name:"frame",filterFlag:8,weight:1.07,count:1},{name:"meal",filterFlag:32,weight:10.,count:1}];
        for(w in [1.16,1.334,1.334,1.392,1.16,2.45575])raw.push({name:"part",filterFlag:8,weight:w,count:1});
        current=10;reopen();
        check(panel.children[1].text=="护甲 9" && panel.children[3].text=="食饮 1" && rawReads==probeReads,"do not add the chassis twice");
        current=13;reopen();
        check(panel.children[1].text=="护甲 9" && panel.children[9].text=="偏差 -3" && rawReads==probeReads+1,"unexplained gap stays visible");
        check(panel.children[9].textColor==0xffad70 && panel.children[10].textColor==0xffad70,
              "only mismatch and hint use the warning color");
        check(panel.children[10].visible && panel.children[10].text.indexOf("储藏箱或分解箱")>=0 &&
              panel.children[10].text.indexOf("数据")<0,"persistent differences suggest depositing junk");
        check(P76Language.words(0).refresh.indexOf("Stash Box or Scrapbox")>=0,"English deposit hint");
        var cold=perkReads;
        check(cold==1,"missing stack IDs do not block reading cards");
        var staleReads=reads;
        P76Delay.advance(3000);
        check(P76Delay.waiting()==0 && reads==staleReads+1 && perkReads==cold && rawReads==probeReads+1,
            "two bounded lightweight rechecks, no repeat card or base reads");
        var start=reads;
        state("");state("PipboyMenu");P76Delay.advance(10);
        current=10;settle();
        check(reads==start+2 && rawReads==probeReads+1 && perkReads==cold && panel.children[9].text=="实重 10","fresh pair after staggered publication");
        check(!panel.children[10].visible,"no stale refresh hint");
        current=13;state("");state("PipboyMenu");P76Delay.advance(10);state("HUDMenu");settle();
        check(!panel.visible && rawReads==probeReads+1 && P76Delay.waiting()==0,"cancel deferred verification on close");
        current=10;reopen();
        rows=[{text:"test",weight:134.33,count:1,filterFlag:4},{text:"other",weight:220.5,count:1,filterFlag:0}];
        raw=[{name:"test",weight:49.83,count:1,filterFlag:4},{name:"other",weight:220.5,count:1,filterFlag:0}];
        current=270;reopen();
        check(panel.children[0].text=="武器 134" && panel.children[9].text=="偏差 +84","raw match cannot silently replace observed weights");
        for(d in [-2,-1,0,1,2]){
            panel.show([for(i in 0...9)0.],10+d,10.);
            check(panel.children[9].text==(d==2?"偏差 +2":d== -2?"偏差 -2":"实重 10"),"tolerance "+d);
        }
        rows=[];current=365;var before=reads;reopen();
        check(panel.visible && panel.children[10].visible && !panel.children[0].visible && reads==before+3,
              "no stale numbers while the HUD is empty");
        P76Delay.advance(3000);
        check(reads==before+4 && P76Delay.waiting()==0,"one last HUD read then stop");
        reopen();rows=[{filterFlag:4,count:1,weight:365.}];settle();
        check(panel.children[0].visible && panel.children[9].text=="实重 365" && !panel.children[10].visible &&
              P76Delay.waiting()==0,"late HUD arrives without a second open or inventory notification");
        rows=[];
        current=0;reopen();
        check(panel.visible && panel.children[9].text=="实重 0","empty inventory");
        state("OtherMenu");state("","PipBoyHUDMode");settle();
        check(panel.visible,"Pip-Boy HUD mode without stack");
        state("MapMenu","PipBoyHUDMode");settle();
        check(!panel.visible,"map covers Pip-Boy");
        var prior=reads;
        state("CursorMenu","Pipboy");settle();
        check(panel.visible && reads==prior+1,"PC Pipboy mode with cursor on top");
        function withCursor(under:String){
            subscriber({menus:{menuStackA:[{menuName:"HUDMenu"},{menuName:under},{menuName:"CursorMenu"}]},
                mode:{hudMode:"Pipboy"}},"Game.GetHUDState");settle();
        }
        withCursor("PipboyMenu");
        check(panel.visible && reads==prior+1,"cursor hovering over Pip-Boy does not rescan");
        withCursor("MapMenu");check(!panel.visible,"map behind cursor still hides panel");
        withCursor("PipboyMenu");check(panel.visible,"reopen after map");
        prior=reads;
        for(flag in [8,16,8,16])itemFn({},"",[{filterFlag:flag}]);
        weightFn({character:{currWeight:0,maxWeight:250}},"");
        weightFn({character:{currWeight:0,maxWeight:310}},"");
        P76Delay.advance(100);check(reads==prior,"coalesce loadout events");
        settle();check(reads==prior+1,"armor and backpack refresh once");
        itemFn({},"",[{filterFlag:16}]);P76Delay.advance(400);
        check(reads==prior+1,"wait for the character after equipment changes");
        settle();
        check(reads==prior+2,"apparel refresh without weight change");
        itemFn({},"",[{filterFlag:8}]);P76Delay.advance(350);
        current=2;rows=[{filterFlag:8,count:1,weight:2.}];
        weightFn({character:{currWeight:current,maxWeight:420}},"");P76Delay.advance(170);
        check(reads==prior+3 && P76Delay.waiting()==0,"weight update supersedes equipment fallback");
        cold=perkReads;
        rows=[{text:"Grenade",filterFlag:4,weight:1.,count:16}];
        raw=[{name:"Grenade",filterFlag:4,weight:1.,count:16,keywords:[P76Cards.ORDNANCE]}];
        perks=[{perkId:0x391f0d,rank:2,equipped:true}];
        current=1.6;weightFn({character:{currWeight:current,maxWeight:310}},"");settle();
        check(perkReads==cold+1 && panel.children[0].text=="武器 1" && panel.children[9].text=="实重 1" &&
              !panel.children[10].visible,"character event repairs stale grenade weight");
        prior=reads;
        for(i in 0...30)weightFn({character:{currWeight:current,maxWeight:310,caps:i}},"");
        settle();check(reads==prior,"currency notifications ignored");
        for(k in ["SpecialBuildsMenu","PerksMenu"]){
            itemFn({},"",[{filterFlag:8}]);
            withCursor(k);
            check(!panel.visible && reads==prior && itemFn==null && weightFn==null,"no read behind "+k);
            current=16;perks[0].equipped=false;rows[0].weight=0.1;
            withCursor("PipboyMenu");
            check(panel.children[0].text=="武器 16" && reads==prior+2,"card removal on return from "+k);
            prior=reads;
        }
        rows[0].weight=1;
        withCursor("PipboyMenu");
        check(panel.visible && reads==prior && perkReads==cold+3,"unchanged menu keeps panel and skips scans");
        reopen();
        check(panel.visible && reads==prior+1,"closing and reopening refreshes once");
        prior=reads;
        rows=[{count:1,weight:16.,filterFlag:64}];
        for(i in 0...15)itemFn({inventory:{InventoryList:rows}},"",rows);
        settle();
        check(reads==prior+1 && panel.children[4].text=="药品 16" && perkReads==cold+3,
            "late inventory notifications at unchanged total coalesce");
        subscriber({menus:{menuStackA:[{menuName:"PipboyMenu"}]},mode:{hudMode:"Pipboy",inPowerArmor:true}},"");
        settle();check(reads==prior+2,"enter PA with the same HUD mode");
        subscriber({menus:{menuStackA:[{menuName:"PipboyMenu"}]},mode:{hudMode:"Pipboy",inPowerArmor:false}},"");
        settle();check(reads==prior+3,"leave PA with the same HUD mode");
        subscriber({menus:{menuStackA:[{menuName:"PipboyMenu"}]},mode:{hudMode:"Pipboy",inPowerArmor:false}},"");
        check(notes.filter(function(line)return line=="Pocket76 power armor exit").length==1 &&
              P76Delay.waiting()==0,"one observed exit, no extra work for repeated on-foot signals");
        rows=[{filterFlag:4,count:1,weight:50.}];raw=[];perks=[];current=10;
        state("");state("PipboyMenu");P76Delay.advance(250);
        check(panel.children[10].visible,"old weights initially inconsistent");
        var oldRaw=rawReads,oldCards=perkReads;
        rows[0].weight=10.;
        P76Delay.advance(500);
        check(panel.children[0].text=="武器 10" && !panel.children[10].visible &&
              rawReads==oldRaw && perkReads==oldCards && P76Delay.waiting()==0,"late HUD settles without another heavy check");

        // Neither HUD nor character moves while a different provider catches up.
        rows=[{filterFlag:4,count:16,weight:1.}];current=1.6;
        var readyRaw:Array<Dynamic>=[{filterFlag:4,count:16,weight:1.,keywords:[P76Cards.ORDNANCE]}];
        var readyCards:Array<Dynamic>=[{perkId:P76Cards.ORDNANCE_CARD,rank:2,equipped:true}];
        for(missing in ["raw","emptyRaw","cards","emptyCards","stack"]){
            raw=switch(missing){
                case "raw":null;
                case "emptyRaw":[];
                case "stack":[{filterFlag:4,count:15,weight:1.,keywords:[P76Cards.ORDNANCE]}];
                default:readyRaw;
            };
            perks=missing=="cards"?null:missing=="emptyCards"?[]:readyCards;
            oldRaw=rawReads;oldCards=perkReads;prior=reads;
            reopen();
            check(panel.children[10].visible && perkReads==oldCards+1 && reads==prior+3,
                  "first retry only checks HUD for "+missing);
            raw=readyRaw;perks=readyCards;
            P76Delay.advance(700);
            check(panel.visible && panel.children[0].text=="武器 1" && panel.children[9].text=="实重 1" &&
                  !panel.children[10].visible && P76Delay.waiting()==0,"last retry recovers "+missing);
            check(perkReads==oldCards+2 && rawReads==oldRaw+(missing=="cards" || missing=="emptyCards"?1:2) &&
                  reads==prior+4,"one bounded retry for "+missing);
        }
        raw=null;oldRaw=rawReads;oldCards=perkReads;
        reopen();P76Delay.advance(60000);
        check(panel.children[10].visible && rawReads==oldRaw+2 && perkReads==oldCards+2 && P76Delay.waiting()==0,
              "missing inventory does not poll forever");
        reopen();raw=readyRaw;prior=reads;oldRaw=rawReads;
        for(i in 0...6){
            itemFn({inventory:{InventoryList:rows}},"",rows);
            P76Delay.advance(100);
        }
        P76Delay.advance(10);
        check(panel.children[9].text=="实重 1" && rawReads==oldRaw+1 && reads==prior+1 && P76Delay.waiting()==0,
              "inventory notifications cannot postpone or duplicate the final read");
        raw=null;reopen();oldRaw=rawReads;
        current=16;weightFn({character:{currWeight:current,maxWeight:420}},"");
        P76Delay.advance(200);
        check(panel.children[9].text=="实重 16" && rawReads==oldRaw && P76Delay.waiting()==0,
              "updated character supersedes missing inventory without another audit");
        current=1.6;
        raw=readyRaw;perks=[];oldRaw=rawReads;oldCards=perkReads;
        reopen();P76Delay.advance(60000);
        check(panel.children[10].visible && rawReads==oldRaw && perkReads==oldCards+2 && P76Delay.waiting()==0,
              "missing perks do not trigger inventory scans");
        perks=readyCards;raw=null;reopen();oldRaw=rawReads;oldCards=perkReads;
        state("MapMenu");raw=readyRaw;P76Delay.advance(3000);
        check(!panel.visible && rawReads==oldRaw && perkReads==oldCards && P76Delay.waiting()==0,
              "cover cancels the pending audit");
        reopen();P76Delay.advance(3000);
        check(panel.visible && panel.children[9].text=="实重 1" && rawReads==oldRaw+1 && perkReads==oldCards+1 &&
              P76Delay.waiting()==0,"no audit carried over to the next visit");
        current=10;rows=[{filterFlag:4,count:1,weight:10.}];
        state("CursorMenu","All");settle();check(!panel.visible,"cursor alone is not a Pip-Boy");
        state("PipboyMenu");app.stop();app.stop();settle();
        check(removed==1 && weightFn==null && itemFn==null &&
              P76Delay.waiting()==0 && !panel.visible,"unload handlers");
        check(actions==0,"no game actions");
        var noTab=new P76App(api,panel,1,function(k:String):Dynamic{return null;});
        noTab.start();state("PipboyMenu");settle();
        check(panel.visible,"no tab providers required");
        noTab.stop();
        var failed=new P76App({subscribe:function(k:String,f:Dynamic):Int{return 0;},call:api.call},panel,1,null);
        failed.start();
        check(!panel.visible && P76Delay.waiting()==0,"no polling after subscription failure");
        for(i in 0...13){
            var local=new P76Panel(P76Language.words(i));
            local.show([for(k in 0...9)9.9],89.1,89.);
            check(local.children[8].text.indexOf(" 9")>=0 && local.children[9].text.indexOf(" 89")>=0,"language "+i);
        }
        // Changing pages must not affect visibility, subscriptions or reads.
        var ignored=0;
        var simple=new P76App(api,panel,1,function(k:String):Dynamic{
            if(k!="HUDModeData" && k!="MenuStackData" && k!="CharacterInfoData" && k!="PlayerInventoryData")ignored++;
            return null;
        });
        simple.start();simple.observeMenus();prior=reads;
        P76Delay.advance(6*60*60*1000);
        check(reads==prior && P76Delay.waiting()==0,"no inventory reads while idle");
        for(n in 1...5){
            withCursor("NewPipBoyMenu");
            check(panel.visible && reads==prior+n,"repeat open without any page source "+n);
            for(tab in [1,2,3,4,2,1]){
                subscriber({mode:{hudMode:"Pipboy"},menus:{menuStackA:[{menuName:"NewPipBoyMenu"},{menuName:"CursorMenu"}]},PageIndex:tab},"Game.GetHUDState");
                settle();
                check(panel.visible && reads==prior+n && itemFn!=null && weightFn!=null,"all tabs share one subscription");
            }
            state("HUDMenu");settle();
            check(!panel.visible && itemFn==null && weightFn==null,"close clears the panel "+n);
        }
        simple.stop();
        check(ignored==0 && P76Delay.waiting()==0,"no page, selection or button lookups");

        #if p76_diagnostics
        check(notes.join(" ").indexOf("audit self-test expected=2 measured=2 status=verified")>=0,"native audit self-test");
        check(notes.join(" ").indexOf("independent sum=")>=0 && notes.join(" ").indexOf("computed=")>=0,"two separate calculations");
        var faults="";
        var priorCall=api.callAsObject;
        api.callAsObject=function(k:String):Dynamic{
            if(k==faults)throw {errorID:1006,message:"private-id"};
            return priorCall(k);
        };
        var brokenView=new FailOncePanel(P76Language.words(1));
        var diagnostic=new P76App(api,brokenView,1,noProvider);
        notes=[];rows=[{text:"private-label",filterFlag:4,weight:4.,count:5}];
        current=20;
        prior=reads;diagnostic.start();reopen();
        var record=notes.join(" ");
        check(brokenView.visible && reads==prior+1 && record.indexOf("computed=20 game=20")>=0 &&
            record.indexOf("draw setup FAILED")>record.indexOf("computed=20 game=20"),"draw retry reuses approved weights");
        check(record.indexOf("storage check complete")>record.indexOf("draw setup FAILED"),"storage checked after draw failure");
        check(record.indexOf("private-label")<0 && record.indexOf("private-id")<0,"no name in diagnostics");
        faults="Game.GetCharacter";notes=[];reopen();
        check(notes.join(" ").indexOf("Game.GetCharacter FAILED error #1006")>=0 && notes.join(" ").indexOf("independent sum=20")>=0,"character failure doesn't block inventory");
        faults="Game.GetHUDInventory";notes=[];reopen();
        check(notes.join(" ").indexOf("input game=20 rows=missing")>=0 && brokenView.visible &&
              !brokenView.children[0].visible && brokenView.children[10].visible,"missing rows show only a retry hint");
        faults="";notes=[];reopen();
        check(brokenView.visible && notes.join(" ").indexOf("populated=10/10")>=0,"same session recovers");
        diagnostic.stop();
        #end
        // Replay a world change with a valid subscription but no more callbacks.
        var modes=new MenuFeed({hudMode:"All"});
        var menus=new MenuFeed({menuStackA:[]});
        var available=true;
        function source(k:String):Dynamic{
            return switch(k){
                case "HUDModeData":available?modes:null;
                case "MenuStackData":available?menus:null;
                default:null;
            };
        }
        function nativeMenu(name:String){
            menus.send({menuStackA:[{menuName:"HUDMenu"},{menuName:name},{menuName:"CursorMenu"}]});
        }
        var protectedHud=new P76App(api,panel,1,source);
        rows=[{filterFlag:4,count:1,weight:10.}];current=10;
        prior=reads;
        protectedHud.start();protectedHud.observeMenus();protectedHud.observeMenus();
        P76Delay.advance(6*60*60*1000);
        check(menus.added==1 && modes.added==1 && P76Delay.waiting()==0 && reads==prior,"native guard has no idle poll");
        nativeMenu("PipboyMenu");P76Delay.advance(50);nativeMenu("MapMenu");settle();
        check(!panel.visible && reads==prior,"short menu cancelled behind map");
        nativeMenu("NewPipBoyMenu");settle();
        check(panel.visible && reads==prior+1,"silent xScal subscription still opens Pip-Boy");
        for(i in 0...200)modes.send({hudMode:"Pipboy",inPowerArmor:false});
        check(P76Delay.waiting()==0 && reads==prior+1,"meter changes do not trigger work");
        state("NewPipBoyMenu","Pipboy");settle();
        check(reads==prior+1,"late xScal event does not reopen Pip-Boy");
        // Native close while xScal still reports the previous Pip-Boy state,
        // followed by a second opening with no page or selection updates.
        modes.send({hudMode:"All"});nativeMenu("HUDMenu");settle();
        check(!panel.visible && itemFn==null && weightFn==null,"native close without xScal event");
        state("NewPipBoyMenu","Pipboy");settle();
        check(panel.visible && reads==prior+2 && itemFn!=null && weightFn!=null,
            "same xScal open after a native-only close needs no second native signal");
        nativeMenu("NewPipBoyMenu");state("NewPipBoyMenu","Pipboy");settle();
        check(panel.visible && reads==prior+2,"late native open and duplicate xScal state do not rescan");
        nativeMenu("MapMenu");settle();
        check(!panel.visible && itemFn==null && weightFn==null,"cover while xScal remains silent");
        nativeMenu("PipboyMenu");state("PipboyMenu","Pipboy");settle();
        check(panel.visible && reads==prior+3,"one read with two signals");
        nativeMenu("HUDMenu");modes.send({hudMode:"All"});state("HUDMenu");settle();
        check(!panel.visible && P76Delay.waiting()==0,"both signals close cleanly");
        nativeMenu("PipboyMenu");state("MapMenu","Pipboy");settle();
        check(!panel.visible && reads==prior+3,"newer map notification blocks pending recovery");
        nativeMenu("HUDMenu");state("HUDMenu");settle();
        nativeMenu("PipboyMenu");P76Delay.advance(220);
        check(panel.visible && reads==prior+4,"native signal alone opens without a tab delay");
        nativeMenu("MapMenu");settle();
        check(!panel.visible && P76Delay.waiting()==0 && reads==prior+4,"close cancels menu reads");
        var pendingOpen=menus.listener;
        nativeMenu("PipboyMenu");protectedHud.stop();pendingOpen({currentTarget:menus});settle();
        check(!panel.visible && reads==prior+4 && menus.listener==null && modes.listener==null &&
            P76Delay.waiting()==0,"stop cancels delayed open and removes only guard listeners");
        available=false;
        protectedHud.start();protectedHud.observeMenus();available=true;P76Delay.advance(1500);
        check(panel.visible && reads==prior+5,"provider arriving just after HUD starts");
        protectedHud.stop();
        available=false;protectedHud.start();protectedHud.observeMenus();P76Delay.advance(2000);
        check(P76Delay.waiting()==0 && !panel.visible,"missing native sources do not cause polling");
        state("PipboyMenu");settle();
        check(panel.visible && reads==prior+6,"xScal still works without native guard");
        protectedHud.stop();
        check(P76Delay.waiting()==0 && actions==0,"no residual timers or game actions");
        var guardLines=notes.filter(function(line)return line.indexOf("Pocket76 native menu recovery ")==0);
        check(guardLines.length==2,"one recovery report per recovered HUD");
        check(notes.join(" ").indexOf("Pip-Boy open #2")>=0 &&
              notes.join(" ").indexOf("Pip-Boy draw #2 visible=true")>=0,"trace second open and draw");
        var questApp=new P76App(api,panel,1,noProvider);
        rows=[{filterFlag:0,count:1,weight:1.5,isQuestItem:true},{filterFlag:0,count:1,weight:1.5},
              {filterFlag:4,count:1,weight:4.25}];
        current=5.75;raw=[];cold=perkReads;prior=reads;
        questApp.start();reopen();
        check(panel.visible && panel.children[8].text=="其他 1" && panel.children[9].text=="实重 5" &&
            reads==prior+1 && perkReads==cold,"quest-only discrepancy corrected on the first HUD read");
        rows[0].isQuestItem=false;itemFn({inventory:{InventoryList:rows}},"",rows);settle();
        check(panel.children[8].text=="其他 3" && panel.children[9].text=="偏差 +2","flag changes invalidate otherwise equal cached totals");
        rows[0].isQuestItem=true;current=7.25;reopen();
        check(panel.children[8].text=="其他 3" && panel.children[9].text=="实重 7","counted quest item stays in the total");
        check(notes.filter(function(line)return line.indexOf("verified quest exclusion mass=")>=0).length==1,
            "confirmed quest correction reported once per HUD");
        questApp.stop();
        // Worn slots can arrive before the matching weight event. Exercise a
        // stale HUD throughout and make sure the old result never crosses visits.
        var mixed=new P76App(api,panel,1,noProvider);
        rows=[{filterFlag:4,count:1,weight:40.},{filterFlag:4,count:1,weight:10.}];
        raw=[{filterFlag:4,count:1,weight:40.,keywords:[0]},
             {filterFlag:4,count:1,weight:10.,keywords:[0x4a0a4]}];
        for(i in 0...5)raw.push({filterFlag:8,weight:0.,count:1,equipState:1,legendary:true,armorSlots:1<<(11+i)});
        perks=[{perkId:0x3e996d,rank:3,equipped:true}];current=5;
        mixed.start();reopen();
        check(panel.children[0].text=="武器 5","both weapon types hit the floor in a full suit");
        raw[6].equipState=0;itemFn({},"",[raw[6]]);settle();
        check(panel.children[0].text=="武器 5" && !panel.children[10].visible,
              "a slot update alone does not erase a verified result with unchanged HUD and carry weight");
        current=9;weightFn({character:{currWeight:current,maxWeight:400}},"");settle();
        check(panel.children[0].text=="武器 9" && panel.children[9].text=="实重 9",
              "server confirms four pieces and Martial Artist without moving items");
        raw[5].equipState=0;itemFn({},"",[raw[5]]);settle();
        oldRaw=rawReads;oldCards=perkReads;
        P76Delay.advance(3000);
        check(panel.children[10].visible && panel.children[9].text=="偏差 +41" &&
              rawReads==oldRaw && perkReads==oldCards && P76Delay.waiting()==0,
              "a lasting mismatch shows a warning without extra inventory scans");
        current=17;weightFn({character:{currWeight:current,maxWeight:400}},"");settle();
        check(panel.children[0].text=="武器 17","late weight event restores the current split");
        raw[4].equipState=0;itemFn({},"",[raw[4]]);settle();
        reopen();check(panel.children[10].visible,"new visit never inherits previously verified weights");
        mixed.stop();
        Sys.println(count+" HUD checks passed");
    }
}

#if p76_diagnostics
private class FailOncePanel extends P76Panel {
    var once=true;
    override public function show(s:Array<Float>,total:Float,current:Float):Void{
        if(once){once=false;throw {errorID:1006,message:"private-id"};}
        super.show(s,total,current);
    }
}
#end
