import flash.display.MovieClip;
import flash.events.Event;
import flash.system.ApplicationDomain;
import flash.text.TextField;

// The root class of interface/Pocket76.swfxl. xScal fills this slot before
// ADDED_TO_STAGE. We never write to stage, the HUD, or the Pip-Boy.
@:keep
class P76Hud extends MovieClip {
    public var __SFCodeObj:Dynamic = null;
    var app:P76App;
    #if p76_diagnostics var inspector:P76HudTrace; #end
    var panel:P76Panel;

    public function new(){
        super();
        mouseEnabled=false;
        mouseChildren=false;
        tabEnabled=false;
        tabChildren=false;
        addEventListener(Event.ADDED_TO_STAGE,added);
        addEventListener(Event.REMOVED_FROM_STAGE,removed);
    }

    function added(e:Event):Void{
        if(e.target!=this || app!=null || __SFCodeObj==null)return;
        try{
            var probes=[];
            var text=new TextField();
            for(key in ["$SCRAP","$INVENTORY","$Settings","$InventoryCategoryArmor"]){
                text.text=key;
                probes.push(text.text);
            }
            var lang=P76Logic.detect(probes);
            #if p76_diagnostics
            try{
                panel=new P76Panel(P76Language.words(lang));
                addChild(panel);
            }catch(e:Dynamic){
                panel=null;
                __SFCodeObj.call("Debug.Log","Pocket76 "+P76Debug.label+" panel init FAILED "+P76Debug.error(e));
            }
            #else
            panel=new P76Panel(P76Language.words(lang));
            addChild(panel);
            #end
            app=new P76App(__SFCodeObj,panel,lang,provider);
            app.start();
            app.observeMenus();
            #if p76_diagnostics
            try{
                inspector=new P76HudTrace(__SFCodeObj,provider,app.hudSummary);
                inspector.start();
            }catch(_:Dynamic){__SFCodeObj.call("Debug.Log","Pocket76 "+P76Debug.label+" trace unavailable");}
            #end
        }catch(error:Dynamic){
            try{__SFCodeObj.call("Debug.Log","Pocket76 "+P76App.VERSION+" setup failed "+Std.string(error));}catch(_:Dynamic){}
        }
    }

    // Use the game's existing data manager. Never embed a second copy of it.
    function provider(key:String):Dynamic{
        // Read existing HUD providers only. Never create or remove shared watches.
        var name="Shared.AS3.Data.BSUIDataManager";
        var manager:Dynamic=null;
        try{manager=ApplicationDomain.currentDomain.getDefinition(name);}catch(_:Dynamic){}
        if(manager==null && stage!=null && stage.numChildren>0)
            try{manager=stage.getChildAt(0).loaderInfo.applicationDomain.getDefinition(name);}catch(_:Dynamic){}
        if(manager==null){
            __SFCodeObj.call("Debug.Log","Pocket76 HUD data manager unavailable");
            return null;
        }
        var value:Dynamic=manager.GetDataFromClient(key,false);
        return value!=null && Reflect.field(value,"isTest")!=true ? value : null;
    }

    function removed(e:Event):Void{
        if(e.target!=this)return;
        #if p76_diagnostics
        if(inspector!=null)inspector.stop();
        inspector=null;
        #end
        if(app!=null)app.stop();
        app=null;
        if(panel!=null && panel.parent==this)removeChild(panel);
        panel=null;
    }
}
