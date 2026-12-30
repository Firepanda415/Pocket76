// A silent xScal event stream cannot report its own failure. Listen to the
// two providers already used by HUDMenu and coalesce their transitions.
class P76MenuGuard {
    var lookup:String->Dynamic;
    var reconcile:(Bool,Dynamic)->Void;
    var listener:Dynamic->Void;
    var modes:Dynamic;
    var menus:Dynamic;
    var pending:P76Delay;
    var attachRetry=new P76Delay();
    var running=false;
    var wasOpen=false;
    var confirm:Void->Null<Bool>;
    var conflict=false;

    public static function top(data:Dynamic):String{
        var stack:Array<Dynamic>=data==null?null:data.menuStackA;
        if(stack!=null){
            var i=stack.length;
            while(i>0){
                var entry=stack[--i];
                if(entry==null || entry.menuName==null || entry.menuName=="CursorMenu")continue;
                return entry.menuName;
            }
        }
        return "";
    }
    public static function isOpen(menu:String,mode:String):Bool{
        return switch(menu.toLowerCase()){
            case "pipboymenu","newpipboymenu","pipboy":true;
            case "","hudmenu":mode.toLowerCase()=="pipboy" || mode.toLowerCase()=="pipboyhudmode";
            default:false;
        };
    }
    public function new(read:String->Dynamic,notify:(Bool,Dynamic)->Void,check:Void->Null<Bool>,view:P76Panel){
        lookup=read;reconcile=notify;listener=changed;confirm=check;
        pending=new P76Delay(view);
    }
    function listen(key:String,old:Dynamic):Dynamic{
        try{
            var p=lookup(key);
            if(p!=null && Reflect.field(p,"isTest")!=true){
                if(p==old)return old;
                p.addEventListener("change",listener);
                if(old!=null)try{old.removeEventListener("change",listener);}catch(_:Dynamic){}
                return p;
            }
        }catch(_:Dynamic){}
        return old;
    }
    public function start():Void{
        if(running)return;
        running=true;attach();
        // HUD creation can replace a provider after the first registration.
        attachRetry.after(1000,attach);
    }
    function attach():Void{
        if(!running)return;
        menus=listen("MenuStackData",menus);
        modes=listen("HUDModeData",modes);
        changed(null);
    }
    function current():Bool{
        var mode:Dynamic=modes==null?null:modes.data;
        var name:String=mode==null || mode.hudMode==null?"":mode.hudMode;
        return isOpen(top(menus.data),name);
    }
    function changed(e:Dynamic):Void{
        if(!running || menus==null)return;
        if(e!=null && e.currentTarget!=null && e.currentTarget!=menus && e.currentTarget!=modes)return;
        try{
            if(menus.data==null || menus.data.menuStackA==null)return;
            var open=current();
            if(open==wasOpen)return;
            wasOpen=open;
            conflict=false;
            // Close immediately so a rapid reopen always starts a fresh visit.
            // A native-only open gives xScal a short opportunity to catch up.
            if(open)pending.after(60,settle);
            else {pending.cancel();settle();}
        }catch(_:Dynamic){}
    }
    function settle():Void{
        if(!running || menus==null)return;
        var mode:Dynamic=null;
        try{
            if(menus.data==null || menus.data.menuStackA==null)return;
            // The snapshot may advance without delivering another event.
            wasOpen=current();
            if(modes!=null)mode=modes.data;
        }catch(_:Dynamic){return;}
        if(conflict && wasOpen){
            var latest=confirm();
            // A missing snapshot cannot cancel an already accepted opening.
            if(latest==null)return;
            if(!latest){reconcile(false,mode);return;}
        }
        reconcile(wasOpen,mode);
    }
    // A queued idle HUD event may predate a native open. Do not tear down
    // an active visit until we have checked a fresh snapshot. Coalesce
    // repeated meter updates and always honor an explicit covering menu.
    public function primary(menu:String,mode:String):Bool{
        if(wasOpen && (menu=="" || menu.toLowerCase()=="hudmenu") && !isOpen(menu,mode)){
            if(!conflict){
                conflict=true;
                pending.after(60,settle);
            }
            return false;
        }
        conflict=false;
        pending.cancel();
        return true;
    }
    public function stop():Void{
        running=false;wasOpen=false;
        pending.cancel();attachRetry.cancel();
        for(p in [modes,menus])if(p!=null)try{p.removeEventListener("change",listener);}catch(_:Dynamic){}
        menus=null;modes=null;
    }
}
