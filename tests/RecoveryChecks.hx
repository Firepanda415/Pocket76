private class Feed {
    public var data:Dynamic;
    public var mine:Dynamic=null;
    public var foreign=false;
    public var badRemovals=0;
    public function new(d:Dynamic){data=d;}
    public function addEventListener(k:String,f:Dynamic){if(mine!=null && mine!=f)throw "duplicate listener";mine=f;}
    public function removeEventListener(k:String,f:Dynamic){if(mine==f)mine=null;else if(mine!=null)badRemovals++;}
    public function hasEventListener(k:String):Bool{return mine!=null || foreign;}
    public function send(d:Dynamic){data=d;if(mine!=null)mine({currentTarget:this,data:d});}
}
class RecoveryChecks {
    static var failed=0;
    static function run(kind:String){
        var stack=new Feed({menuStackA:[]});
        var mode=new Feed({hudMode:"All"});
        var native=kind!="absent";
        var reads=0,queries=0,lookups=0,t=0,callback:Dynamic=null,sub=0;
        var items:Dynamic=null,ready=true,weight=6.;
        var records:Array<String>=[];
        function provider(k:String):Dynamic{
            if(k=="MenuStackData")return native?stack:null;
            if(k=="HUDModeData")return native?mode:null;
            #if p76_diagnostics
            if(k=="CharacterInfoData" || k=="PlayerInventoryData")return null;
            #end
            lookups++;
            return null;
        }
        var api:Dynamic={
            subscribe:function(k:String,f:Dynamic):Int{
                if(k=="Game.GetHUDState"){sub++;if(kind=="refused")return 0;callback=f;}
                if(kind=="noLoadoutEvents" && k!="Game.GetHUDState")return 0;
                if(k=="Game.GetHUDInventory")items=f;
                return ++t;
            },
            unsubscribe:function(n:Int){},
            call:function(k:String,s:String){records.push(s);},
            callAsObject:function(k:String):Dynamic{
                if(k=="Game.GetHUDState"){
                    queries++;
                    if(kind=="missingDirect")return null;
                    if(kind=="mapDirect")return {mode:mode.data,menus:{menuStackA:[{menuName:"MapMenu"}]}};
                    return {mode:mode.data,menus:stack.data};
                }
                if(k=="Game.GetCharacter")return {character:{currWeight:weight}};
                if(k=="Game.GetHUDInventory"){
                    reads++;
                    if(!ready)return null;
                    return {inventory:{InventoryList:[{filterFlag:4,count:3,weight:2.}]}};
                }
                return null;
            },
            modStorage:{load:function(k:String):String{return "";},save:function(k:String,v:String):Bool{return true;}}
        };
        var panel=new P76Panel(P76Language.words(1));
        var app=new P76App(api,panel,1,provider);
        function open(which:String,deliver:Bool){
            stack.send({menuStackA:[{menuName:which}]});
            if(deliver && callback!=null)callback({mode:mode.data,menus:stack.data},"Game.GetHUDState");
        }
        function wait(ms:Int=1500)P76Delay.advance(ms);
        app.start();app.observeMenus();
        if(kind=="replaced"){
            var old=stack;stack=new Feed({menuStackA:[]});
            wait();
        }
        if(kind=="reopen"){
            open("PipboyMenu",true);wait();open("HUDMenu",false);wait();
            if(panel.visible || reads!=1)throw "first close";
            reads=0;
        }
        if(kind=="shared"){mode.foreign=true;stack.foreign=true;}
        if(kind=="lateInventory"){
            ready=false;open("NewPipBoyMenu",true);wait(5000);
            if(!panel.visible || panel.children[0].visible)throw "expected pending view";
            ready=true;reads=0;items({},"Game.GetHUDInventory",null);wait();
        }
        else if(kind=="oldSession"){
            open("NewPipBoyMenu",true);wait();
            var late=items,oldState=callback;
            app.stop();wait();reads=0;sub=0;
            app.start();app.observeMenus();open("NewPipBoyMenu",true);wait();
            late({},"Game.GetHUDInventory",[{filterFlag:8}]);wait();
            oldState({mode:{hudMode:"All"},menus:{menuStackA:[{menuName:"MapMenu"}]}},"Game.GetHUDState");wait();
        }
        else if(kind=="interrupted"){
            weight=3.;open("NewPipBoyMenu",true);wait(15);
            callback({mode:{hudMode:"All"},menus:{menuStackA:[{menuName:"HUDMenu"}]}},"Game.GetHUDState");
            weight=6.;wait();
        }
        else if(kind=="rapid"){
            open("PipboyMenu",false);wait(120);
            var oldItems=items;
            open("HUDMenu",false);wait(10);open("NewPipBoyMenu",false);wait(120);
            oldItems({},"Game.GetHUDInventory",[{filterFlag:16}]);wait();
        }
        else if(kind=="missedClose"){
            open("NewPipBoyMenu",true);wait(120);
            callback({mode:{hudMode:"All"},menus:{menuStackA:[{menuName:"HUDMenu"}]}},"Game.GetHUDState");
            stack.data={menuStackA:[{menuName:"HUDMenu"}]};
            wait();
            if(panel.visible)throw "fresh snapshot supersedes a missed close";
            open("NewPipBoyMenu",true);wait();
        }
        else if(kind=="partial"){
            open("NewPipBoyMenu",true);
            callback({mode:null,menus:null},"Game.GetHUDState");wait();
        }
        else if(kind=="repeatIdle"){
            open("HUDMenu",true);open("NewPipBoyMenu",false);wait(210);
            for(i in 0...40){
                callback({mode:{hudMode:"All"},menus:{menuStackA:[{menuName:"HUDMenu"}]}},"Game.GetHUDState");
                wait(20);
            }
            wait();
        }
        else if(kind=="idle"){wait(21600000);}
        else{
            var ambiguous=["stale","mapDirect","missingDirect"].indexOf(kind)>=0;
            open("PipboyMenu",kind!="silent" && kind!="replaced" && kind!="refused" && !ambiguous);
            if(ambiguous){
                wait(50);callback({mode:{hudMode:"All"},menus:{menuStackA:[{menuName:"HUDMenu"}]}},"Game.GetHUDState");
            }
            if(kind=="cancel")open("MapMenu",true);
            if(kind=="late"){wait(250);open("NewPipBoyMenu",true);}
            wait();
        }
        var wanted=["idle","cancel","missingDirect","mapDirect"].indexOf(kind)<0;
        var expected=!wanted?0:["rapid","interrupted","missedClose"].indexOf(kind)>=0?2:1;
        var good=panel.visible==wanted && reads==expected && lookups==0 && sub==1 &&
            (kind!="repeatIdle" || queries<=1) &&
            (!wanted || (panel.children[0].visible && panel.children[9].text=="实重 6" &&
             records.join(" ").indexOf("Pip-Boy read #")>=0));
        var prev=reads;
        var visible=panel.visible;
        open("MapMenu",kind!="silent" && kind!="refused" && kind!="replaced");wait();var closes=!panel.visible;
        app.stop();wait(21600000);
        var clean=reads==prev && stack.mine==null && mode.mine==null && stack.badRemovals==0 && mode.badRemovals==0 &&
            (kind!="shared" || (stack.foreign && mode.foreign)) && P76Delay.waiting()==0;
        var ok=good&&closes&&clean;
        Sys.println(kind+" "+(ok?"PASS":"FAIL")+" visible="+visible+" reads="+reads+" tabChecks="+lookups+" queries="+queries+" closed="+closes+" clean="+clean);
        if(!ok)failed++;
    }
    static function main(){
        for(k in ["normal","reopen","silent","refused","replaced","stale","late","shared","absent","cancel","idle","missingDirect","mapDirect",
                  "interrupted","partial","repeatIdle","oldSession","lateInventory","noLoadoutEvents",
                  "rapid","missedClose"])run(k);
        Sys.println("failed="+failed);
        if(failed!=0)Sys.exit(1);
    }
}
