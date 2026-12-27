class Event {
    public static inline var REMOVED_FROM_STAGE="removed";
    public var target:Dynamic;
    public var params:Dynamic;
    public var type:String;
    public function new(name:String,p:Dynamic){params=p;type=name;}
}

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

class TestUI {
    var checks=0;
    function check(ok:Bool,detail:String){if(!ok)throw detail;checks++;}
    public function new(){
        var logs=[];
        var reads=0,writes=0,actions=0;
        var saves:Dynamic={};
        var comparePayload:String=null;
        var snapshots=0;
        var perkReads=0;
        var perks:String=null;
        var api:Dynamic={call:function(k:String,?arg:Dynamic):Dynamic{
            if(k=="Debug.Log"){logs.push(arg);return null;}
            if(k=="Game.GetInventory" && arg==null){snapshots++;return comparePayload;}
            if(k=="Game.GetPerks" && arg==null){perkReads++;return perks;}
            actions++;return null;
        },modStorage:{
            load:function(k:String):String{return Reflect.field(saves,k);},
            save:function(k:String,v:String):Bool{Reflect.setField(saves,k,v);writes++;return true;}
        }};
        var rows:Array<Dynamic>=[{text:"武器",weight:5.9,count:1,filterFlag:4},{text:"冷冻电池 (500)",weight:0.003,count:500,filterFlag:65536},{text:"任务",weight:1.1,count:1,isWeightless:true,filterFlag:8}];
        var name="A";
        var tick:Dynamic=null;
        var work=true;
        var message={data:{messages:new Array<Dynamic>()},addEventListener:function(k:String,f:Dynamic){tick=f;},removeEventListener:function(k:String,f:Dynamic){tick=null;}};
        var ui:Dynamic={GetDataFromClient:function(k:String,watch:Bool):Dynamic{
            if(k=="CharacterInfoData")return {data:{name:name}};
            if(k=="HUDMessageProvider")return message;
            if(k=="PlayerInventoryData"){reads++;return {data:{InventoryList:watch?rows:null}};}
            if(k=="ContainerOptionsData")return {data:{isWorkbench:work}};
            return {data:{}};
        },dispatchEvent:function(e:Dynamic){actions++;}};
        var screen=new Sprite();
        var bookRows:Array<Dynamic>=[{text:"普通物品"},{text:"¬不屈不挠",filterFlag:1,hasRequired:false},{text:"¬¬速射",filterFlag:2,hasRequired:true},{text:"¬¬¬快手",filterFlag:0},{text:"¬¬¬V.A.T.S.优化",filterFlag:1}];
        var filterCalls=0;
        var recipeFilter:Dynamic={itemFilter:1};
        recipeFilter.EntryMatchesFilter=function(r:Dynamic):Bool{filterCalls++;return (r.filterFlag&recipeFilter.itemFilter)!=0;};
        var menu:Dynamic={isOpen:true,isCrafting:true,ModSlotBase_mc:{ModSlotList_mc:{filterer:recipeFilter}},ModListObject:{entryList:bookRows,addEventListener:function(k:String,f:Dynamic){},removeEventListener:function(k:String,f:Dynamic){}},
            stage:{__SFCodeObj:api},List_mc:{visible:true},ModalFadeRect_mc:{visible:false},SharedData:{CurrentWeight:7.4},
            addChild:function(c:Dynamic){screen.addChild(c);},
            addEventListener:function(k:String,f:Dynamic){if(k=="enter")throw "idle refresh";},
            removeEventListener:function(k:String,f:Dynamic){}};
        P76App.attach(menu,ui);P76App.showBag(menu,true);P76Delay.advance(110);
        var p=screen.getChildByName("Pocket76Weights");
        check(p!=null && p.visible && p.x+440<=550 && p.y+44<629 && p.y>=570,"below list and left of model "+logs.join(" "));
        check(p.children[0].applied.size==14 && p.children[0].text=="武器 5" && p.children[7].text=="能量 1" && p.children[9].text=="实重 7","effective mass, integer display");
        check(!p.mouseEnabled && !p.mouseChildren && screen.children.length==1,"no buttons or interception");
        P76App.showBag(menu,true);P76Delay.advance(2000);
        check(reads==1 && P76Delay.waiting()==0 && perkReads==0,"only once per open");
        menu.ModalFadeRect_mc.visible=true;P76App.bagMode(menu);check(!p.visible,"hide during confirmation");menu.ModalFadeRect_mc.visible=false;
        P76App.showBag(menu,false);
    #if pocket76_legendary
        P76App.recipes(menu,ui);P76Delay.advance(200);
        check(writes==1 && filterCalls==4,"automatic recipe capture "+logs.join(" "));
        check(logs.join(" ").indexOf("verified=true known=2")>=0,"storage readback");
        recipeFilter.itemFilter=0;
        P76App.recipes(menu,ui);P76Delay.advance(200);
        check(writes==1 && logs.join(" ").indexOf("visible=0 matched=0")>=0,"zero-mask crafting view keeps prior records");
        recipeFilter.itemFilter=1;
        var doc:Dynamic=haxe.Json.parse(Reflect.field(saves,Reflect.fields(saves)[0]));
        check(doc.boxes.length==2 && doc.boxes.indexOf(7883734)>=0 && doc.boxes.indexOf(7892872)>=0,"raw labels with native filter");
        check(P76BoxNames.exact(1,"¬不屈不挠")==7883734 && P76BoxNames.exact(1,"¬¬¬V.A.T.S.优化")==7892872,"direct game names before normalization");
        P76App.showBag(menu,true);P76Delay.advance(200);
        var lines:Array<Dynamic>=[{text:"Description",value:"生命值过低时所有S.P.E.C.I.A.L.数值+3（除了耐力）。当前效果为+3 ¬",entryType:6}];
        check(P76App.decorate(lines)!=lines,"known on natural selection");
        var unknown:Array<Dynamic>=[{text:"Description",value:"射速 +25% ¬¬"}];
        check(P76App.decorate(unknown)==unknown,"hidden recipe stays unmarked");
        P76App.showBag(menu,false);
        P76App.scrap(menu,ui);
        message.data.messages.push({messageText:"已解锁的物品制作：¬¬速射"});
        tick(null);
        message.data.messages=[];
        check(writes==1 && reads==2 && actions==0,"no preview or scan on scrap entry");
        menu.isOpen=false;P76App.scrap(menu,ui);
        check(writes==2 && tick==null && actions==0,"merge unlock at exit");
        P76App.showBag(menu,true);P76Delay.advance(200);
        var rapid:Array<Dynamic>=[{text:"Description",value:"射速 +25% ¬¬"}];
        check(P76App.decorate(rapid)!=rapid,"unlocked in same session");
        P76App.showBag(menu,false);name="B";
        P76App.showBag(menu,true);P76Delay.advance(200);
        check(P76App.decorate(lines)==lines && P76App.decorate(rapid)==rapid,"separate characters");
        P76App.showBag(menu,false);
        #else
        check(writes==0 && reads==1 && actions==0 && tick==null,"no recipe or scrap activity");
        check(logs.join(" ").indexOf("known=")<0 && Reflect.fields(saves).length==0,"no recipe storage");
        check(!p.visible && P76Delay.waiting()==0,"stop on inventory close");
        #end
        menu.SharedData.CurrentWeight=258;
        rows=[{weight:259.02828486,count:1,filterFlag:4,text:"test"}];
        P76App.showBag(menu,true);P76Delay.advance(1);
        check(p.children[9].text=="实重 258" && p.children[0].text=="武器 259","native weight remains independent from estimated categories");
        comparePayload='{"items":[{"name":"test","count":1,"weight":259.02828486,"filterFlag":4}]}';
        P76Delay.advance(100);
        check(p.children[9].text=="实重 258" && logs.join(" ").indexOf("weight residual=")>=0,"one point is logged without a warning");
        for(delta in [-3,-2,-1,0,1,2,3]){
            P76App.showBag(menu,false);
            var before=snapshots,previousWrites=writes;
            rows[0].weight=258.75+delta;
            comparePayload=haxe.Json.stringify({items:rows});
            P76App.showBag(menu,true);P76Delay.advance(1);
            if(delta>=2)check(p.children[9].text=="实重 258","no warning before reduction check");
            P76Delay.advance(100);
            var want=delta<=-2?"偏差 "+delta:delta>=2?"偏差 +"+delta:"实重 258";
            check(p.children[9].text==want,"signed weight difference "+delta);
            check(snapshots-before==(delta==0?0:1) && writes-previousWrites==(Math.abs(delta)>=2?1:0),"one passive check on mismatch, threshold for detailed log");
        }
        P76App.showBag(menu,false);
        var priorReads=snapshots;
        P76App.showBag(menu,true);P76Delay.advance(1);P76App.showBag(menu,false);P76Delay.advance(100);
        check(priorReads==snapshots && P76Delay.waiting()==0,"cancel comparison on close");
        P76App.showBag(menu,false);
        rows=[{text:"冷冻电池",weight:0.0165,count:5067,filterFlag:65536},{text:"聚变核心",weight:0.3,count:8,filterFlag:65536}];
        comparePayload='{"items":[{"name":"冷冻电池","count":5067,"weight":0.03,"filterFlag":65536},{"name":"聚变核心","count":8,"weight":3,"filterFlag":65536}]}';
        menu.SharedData.CurrentWeight=17;
        P76App.showBag(menu,true);P76Delay.advance(1);
        check(p.children[9].text=="实重 17","provisional totals stay quiet");
        P76Delay.advance(100);
        check(p.children[9].text=="实重 17" && p.children[7].text=="能量 17","reconciled weights have no stale warning");
        P76App.showBag(menu,false);
        var all:Array<Dynamic>=[];
        rows=[];
        for(i in 0...374){
            var label=i<2?"同名武器":'Item "{'+i+'}"';
            var category=[4,8,16,32,64,16384,65536,65536,0][i%9];
            if(i<358)rows.push({text:label,count:1,weight:i==0?134.33:(i==1?220.50278:0.),serverHandleID:100+i,filterFlag:category});
            all.push({name:label,count:1,weight:i==0?49.83:(i==1?220.50278:0.),handle:100+i,filterFlag:category,
                equipState:i==0?1:0,damage:[{type:2,value:50}],keywords:[123,456]});
        }
        all.reverse();
        comparePayload=haxe.Json.stringify({items:all});
        menu.SharedData.CurrentWeight=270;
        var start=snapshots;
        P76App.showBag(menu,true);P76Delay.advance(2);
        check(snapshots==start+1 && P76Delay.waiting()==1,"large response is parsed in batches");
        P76App.showBag(menu,false);P76Delay.advance(1000);
        check(P76Delay.waiting()==0 && !p.visible,"close cancels a partially parsed response");
        P76App.showBag(menu,true);P76Delay.advance(1000);
        check(snapshots==start+2 && logs.join(" ").indexOf("rows=358/374 pairs=358")>=0,"one inventory call per open with all rows matched");
        check(p.children[9].text=="实重 270" && p.children[0].text=="武器 49","use the independent measurement for the simulated +84 case");
        P76App.showBag(menu,false);
        rows=[{text:"Other",weight:265.34778,count:1,filterFlag:0},{text:"A",weight:0.25,count:25,filterFlag:64},
              {text:"B",weight:0.01,count:3,filterFlag:64},{text:"C",weight:0.025,count:51,filterFlag:64},
              {text:"D",weight:0.038,count:106,filterFlag:64}];
        comparePayload='{"status":"pending","reason":"inventory"}';
        P76App.showBag(menu,true);P76Delay.advance(1000);
        var hist:Array<Dynamic>=haxe.Json.parse(Reflect.field(saves,P76Log.key));
        check(hist[hist.length-1].inventory==null && p.children[9].text=="偏差 +6","missing response is not an empty inventory or a fabricated correction");
        P76App.showBag(menu,false);
        comparePayload=haxe.Json.stringify({items:[for(i in 0...rows.length)
            {name:rows[i].text,count:rows[i].count,filterFlag:rows[i].filterFlag,weight:[265.34778,0.25,0.01,0.25,0.38][i]}]});
        P76App.showBag(menu,true);P76Delay.advance(1000);
        check(p.children[4].text=="药品 5" && p.children[9].text=="实重 270" &&
              logs.join(" ").indexOf("4@10% -5.65")>=0,"independent aid weights bring simulated +6 into tolerance");
        P76App.showBag(menu,false);
        var prevCards=perkReads;
        perks='{"perks":[{"perkId":3708642,"rank":1,"equipped":true,"description":"Energy"}]}';
        rows=[{text:"冷冻电池",weight:0.03,count:1000,filterFlag:65536}];
        menu.SharedData.CurrentWeight=16;
        P76App.showBag(menu,true);P76Delay.advance(1000);
        check(perkReads==prevCards+1 && p.children[7].text=="能量 16" && p.children[9].text=="实重 16","one current perk read, no armor required");
        P76App.showBag(menu,false);
        perks='{"perks":[{"perkId":2467808,"rank":2,"equipped":true,"description":"Food"}]}';
        rows=[{text:"frame",serverHandleID:1,filterFlag:8,weight:1.07,count:1},{text:"meal",serverHandleID:2,filterFlag:32,weight:1.,count:1}];
        var chassis:Array<Dynamic>=[{name:"frame",handle:1,filterFlag:8,weight:1.07,count:1},{name:"meal",handle:2,filterFlag:32,weight:10.,count:1}];
        for(w in [1.16,1.334,1.334,1.392,1.16,2.45575])chassis.push({name:"part",handle:10+chassis.length,filterFlag:8,weight:w,count:1});
        comparePayload=haxe.Json.stringify({items:chassis});
        menu.SharedData.CurrentWeight=10;
        P76App.showBag(menu,true);P76Delay.advance(1000);
        check(p.children[1].text=="护甲 9" && p.children[3].text=="食饮 1" && p.children[9].text=="实重 10","chassis parts included once with discounted food: "+p.children[1].text+" "+p.children[3].text+" "+p.children[9].text);
        P76App.showBag(menu,false);
        rows[0].weight=9.90575;
        rows[1].weight=10.;
        P76App.showBag(menu,true);P76Delay.advance(1000);
        check(p.children[1].text=="护甲 9" && p.children[3].text=="食饮 1" && p.children[9].text=="实重 10","do not add parts again to a loaded frame");
        P76App.showBag(menu,false);
        rows[0].weight=1.07;
        rows[1].weight=0.97;
        chassis[1].weight=9.7;
        comparePayload=haxe.Json.stringify({items:chassis});
        P76App.showBag(menu,true);P76Delay.advance(1000);
        check(p.children[1].text=="护甲 9" && p.children[3].text=="食饮 0","undiscounted food must not mask missing armor when both totals round to 10");
        P76App.showBag(menu,false);rows=[];P76App.showBag(menu,true);P76Delay.advance(1000);
        check(actions==0 && P76Delay.waiting()==0 && p.children[0].text=="无法读取负重","never replace with raw item weights");
        Sys.println(checks+" menu checks passed");
    }
}
