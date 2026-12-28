#if p76_diagnostics
#if flash
import flash.display.Sprite;
import flash.text.TextField;
#end

// This class is excluded from normal builds. Each check has its own error
// boundary so a font failure cannot suppress a weight reading, or vice versa.
class P76Debug {
    public static inline var label=P76DebugLabel.value;
    var xs:Dynamic;
    var panel:P76Panel;
    var ticket=0;
    var lines=0;
    var first=true;
    var checkedBase=false;
    var provider:String->Dynamic;
    var once=new P76Delay();
    var baseline:String="-";
    var actual:String="-";
    var sum:String="-";
    #if flash
    var marker:Sprite;
    var caption:TextField;
    #end

    public function new(api:Dynamic,view:P76Panel,readProvider:String->Dynamic){
        xs=api;panel=view;provider=readProvider;
    }
    public function note(s:String):Void{
        if(lines>=160)return;
        try{xs.call("Debug.Log","Pocket76 "+label+" #"+ticket+" "+s);lines++;}catch(_:Dynamic){}
    }
    public static function error(e:Dynamic):String{
        // Never serialize error messages or the caller's input objects.
        var kind="error";
        #if flash
        try{kind=untyped __global__["flash.utils.getQualifiedClassName"](e);}catch(_:Dynamic){}
        #end
        try{if(e!=null && e.errorID!=null)kind+=" #"+e.errorID;}catch(_:Dynamic){}
        return kind;
    }
    public function failed(step:String,e:Dynamic):Void{
        note(step+" FAILED "+error(e));
    }
    public function boot():Void{
        note("self-test begin");
        #if flash
        // Read only, do not install any functions on shared built-in classes.
        try{
            var math:Dynamic=untyped __global__["Math"];
            var date:Dynamic=untyped __global__["Date"];
            note("runtime Math.isFinite="+Reflect.hasField(math,"isFinite")+" Date.now="+Reflect.hasField(date,"now"));
        }catch(e:Dynamic){failed("runtime",e);}
        #end
        try{note("clock="+(P76Log.timestamp()>0));}catch(e:Dynamic){failed("clock",e);}
        try{
            var a:Array<Dynamic>=[{text:"sample",count:2,weight:1.25,filterFlag:4},
                {text:"cell (10)",count:10,weight:0.05,filterFlag:65536},
                {count:5,weight:8.,isWeightless:true}];
            var m=new P76Mass(a,["cell"]);
            note("self-test expected=3 measured="+m.total+" groups="+m.sums.join(","));
        }catch(e:Dynamic){failed("self-test math",e);}
        try{
            // Exercise the actual Scaleform group ledger, keyword lookup and
            // rank table even if the first live inventory needs no correction.
            var hud:Array<Dynamic>=[{count:10,weight:2.,filterFlag:4}];
            var items:Array<Dynamic>=[{count:10,weight:2.,filterFlag:4,keywords:[P76Cards.ORDNANCE]}];
            var trial=new P76Check(hud,items,null);
            trial.verify(new P76Mass(hud,[]),[{perkId:P76Cards.ORDNANCE_CARD,equipped:true,rank:2}],2.);
            note("audit self-test expected=2 measured="+trial.total+" "+trial.describe());
        }catch(e:Dynamic){failed("self-test audit",e);}
        try{
            var f=P76Font.create();
            P76Font.write(f,label+" 123",14,0xffffff);
            note("font test="+(f.text==label+" 123")+" native="+P76Font.nativeCount+" fallback="+P76Font.fallbackCount);
        }catch(e:Dynamic){failed("font",e);}
        try{
            var existing:String=xs.modStorage.load(P76Log.key);
            note("storage read length="+(existing==null?0:existing.length));
        }catch(e:Dynamic){failed("storage read",e);}
        note("self-test end");
    }
    public function page(inPip:Bool,index:Int):Void{
        once.cancel();
        if(!inPip || (index!=0 && index!=2)){hide();return;}
        actual="-";baseline="-";sum="-";
        ticket++;
        mark(index==2?"ITEM":"PAGE ?",false);
        // If a loaded inventory was the first visible tab, a page transition
        // can be missing. Probe each read path once even in that case.
        if(index==0 && first)once.after(400,unknown);
    }
    function unknown():Void{
        if(!first)return;
        first=false;
        note("no initial page notification");
        var cur:Dynamic=null;
        var rows:Array<Dynamic>=null;
        try{cur=xs.callAsObject("Game.GetCharacter").character.currWeight;}catch(e:Dynamic){failed("character",e);}
        try{rows=xs.callAsObject("Game.GetHUDInventory").inventory.InventoryList;}catch(e:Dynamic){failed("HUD",e);}
        inputs(cur,rows);
        mark("PAGE ?",false);
    }
    public function inputs(cur:Dynamic,rows:Array<Dynamic>):Void{
        first=false;
        actual=cur==null?"-":""+cur;
        baseline="-";sum="-";
        note("input game="+actual+" rows="+(rows==null?"missing":""+rows.length));
        if(rows!=null)try{
            // Deliberately independent of P76Mass, filtering and categorization.
            var plain=0.,free=0.,invalid=0;
            for(row in rows){
                if(row==null || row.weight==null || row.count==null){invalid++;continue;}
                var weight:Float=row.weight;
                var count:Float=row.count;
                if(!(weight>=0 && count>0 && weight-weight==0 && count-count==0)){invalid++;continue;}
                if(row.isWeightless==true)free+=weight*count;
                else plain+=weight*count;
            }
            baseline=""+Math.floor(plain+0.000001);
            note("independent sum="+plain+" exempt="+free+" invalid="+invalid);
        }catch(e:Dynamic){failed("independent sum",e);}
        mark("READ",false);
    }
    public function result(m:P76Mass):Void{
        sum=""+Math.floor(m.total+0.000001);
        note("computed="+m.total+" game="+actual+" groups="+m.sums.join(",")+" invalid="+m.invalid);
        mark("SUM",false);
    }
    public function checked(total:Float):Void{
        sum=""+Math.floor(total+0.000001);
    }
    public function extra(raw:Dynamic):Void{
        if(checkedBase)return;
        checkedBase=true;
        try{
            var c:Dynamic=provider("CharacterInfoData");
            if(c!=null && c.data!=null)note("native HUD weight="+c.data.currWeight);
            else note("native character provider absent");
        }catch(e:Dynamic){failed("native character",e);}
        try{
            var inventory:Dynamic=provider("PlayerInventoryData");
            var list:Array<Dynamic>=inventory==null || inventory.data==null?null:inventory.data.InventoryList;
            if(list==null)note("native inventory provider absent");
            else{
                var nativeMass=new P76Mass(list,[]);
                note("native HUD rows="+nativeMass.length+" total="+nativeMass.total);
            }
        }catch(e:Dynamic){failed("native inventory",e);}
        try{
            if(raw==null)raw=xs.callAsObject("Game.GetInventory");
            var items:Array<Dynamic>=raw==null?null:raw.items;
            if(items==null){note("base inventory unavailable");return;}
            var total=0.;
            for(r in items)if(r!=null && r.count!=null && r.weight!=null)total+=r.count*r.weight;
            note("base inventory diagnostic rows="+items.length+" weight="+total);
        }catch(e:Dynamic){failed("base inventory",e);}
    }
    public function mark(step:String,ok:Bool):Void{
        #if flash
        try{
            if(panel==null || panel.parent==null || panel.stage==null)return;
            var stage=panel.stage;
            if(marker==null){
                marker=new Sprite();marker.mouseChildren=false;marker.mouseEnabled=false;
                panel.parent.addChild(marker);
            }
            marker.visible=true;
            var scale=stage.stageHeight>0?stage.stageHeight/720:1.;
            marker.scaleX=marker.scaleY=scale;
            marker.x=Math.round((stage.stageWidth-384*scale)/2);
            marker.y=Math.round(34*scale);
            marker.graphics.clear();
            marker.graphics.beginFill(0x111510,0.94);
            marker.graphics.drawRect(0,0,384,23);
            marker.graphics.endFill();
            marker.graphics.beginFill(ok?0x82ee93:0xffad55,1);
            marker.graphics.drawRect(0,0,5,23);
            marker.graphics.endFill();
            if(caption==null){
                caption=P76Font.create();caption.width=372;caption.height=22;caption.x=8;
                caption.selectable=false;caption.mouseEnabled=false;
                marker.addChild(caption);
            }
            P76Font.write(caption,label+"  "+step+"   GAME "+actual+"   SUM "+sum+"   HUD "+baseline,14,0xffeda5,"center");
        }catch(e:Dynamic){failed("marker",e);}
        #end
    }
    public function drawn():Void{
        mark("DRAW",true);
        try{
            note("panel "+panel.inspect());
        }catch(e:Dynamic){failed("panel inspection",e);}
        #if flash
        once.after(120,geometry);
        #end
    }
    #if flash
    function geometry():Void{
        try{
            if(panel.stage==null){note("panel off stage");return;}
            var st=panel.stage,b=panel.getBounds(st);
            var node:flash.display.DisplayObject=panel,chain=[];
            var i=0;
            while(node!=null && i++<10){
                chain.push((node.visible?"v":"h")+"/"+node.alpha+(node.mask==null?"":"/mask"));
                node=node.parent;
            }
            note("stage="+st.stageWidth+"x"+st.stageHeight+" rect="+b.x+","+b.y+","+b.width+","+b.height+
                " ancestry="+chain.join(">"));
        }catch(e:Dynamic){failed("geometry",e);}
    }
    #end
    function hide():Void{
        #if flash
        if(marker!=null)marker.visible=false;
        #end
    }
    public function close():Void{
        once.cancel();
        hide();
        #if flash
        if(marker!=null && marker.parent!=null)marker.parent.removeChild(marker);
        marker=null;caption=null;
        #end
    }
}
#end
