#if p76_diagnostics
// Independent of Game.GetHUDState notifications. Never request a new native watch.
class P76HudTrace {
    var xs:Dynamic;
    var peek:String->Dynamic;
    var summary:Void->String;
    var sources:Array<Dynamic>=[null,null];
    var listener:Dynamic->Void;
    var after=new P76Delay();
    var running=false;
    var sawPip=false;
    var pendingBoot=false;
    var visits=0;

    public function new(api:Dynamic,lookup:String->Dynamic,state:Void->String){
        xs=api;peek=lookup;summary=state;listener=changed;
    }
    function log(msg:String):Void{
        try{xs.call("Debug.Log","Pocket76 "+P76Debug.label+" route "+visits+" "+msg);}catch(_:Dynamic){}
    }
    function attach():Void{
        for(i in 0...2)try{
            var p=peek(i==0?"HUDModeData":"MenuStackData");
            if(p==null || p==sources[i] || Reflect.field(p,"isTest")==true)continue;
            p.addEventListener("change",listener);
            if(sources[i]!=null)try{sources[i].removeEventListener("change",listener);}catch(_:Dynamic){}
            sources[i]=p;
        }catch(_:Dynamic){log("native listener unavailable "+i);}
    }
    public function start():Void{
        if(running)return;
        running=true;pendingBoot=true;
        attach();
        log("start mode="+(sources[0]!=null)+" menus="+(sources[1]!=null));
        after.after(1500,sample);
        changed(null);
    }
    public function stop():Void{
        if(!running)return;
        running=false;after.cancel();
        for(i in 0...2){
            if(sources[i]!=null)try{sources[i].removeEventListener("change",listener);}catch(_:Dynamic){}
            sources[i]=null;
        }
        log("end "+summary());
        sawPip=false;
    }
    static function inspect(mode:Dynamic,menus:Dynamic):Dynamic{
        var m:String=mode==null || mode.hudMode==null?"-":mode.hudMode;
        var top="-",pip=m.toLowerCase()=="pipboy" || m.toLowerCase()=="pipboyhudmode";
        var stack:Array<Dynamic>=menus==null?null:menus.menuStackA;
        if(stack!=null)for(row in stack){
            if(row==null || row.menuName==null || row.menuName=="CursorMenu")continue;
            top=row.menuName;
            switch(top.toLowerCase()){
                case "pipboymenu","newpipboymenu","pipboy":pip=true;
                default:
            }
        }
        return {pip:pip,text:m+"/"+top};
    }
    function nativeState():Dynamic{
        return inspect(sources[0]==null?null:sources[0].data,sources[1]==null?null:sources[1].data);
    }
    function changed(e:Dynamic):Void{
        if(!running)return;
        try{
            var n=nativeState();
            if(n.pip==sawPip)return;
            sawPip=n.pip;
            if(sawPip){
                visits++;
                log("entry native="+n.text);
                after.after(450,sample);
            }else{
                log("exit "+summary());
                if(!pendingBoot)after.cancel();
            }
        }catch(_:Dynamic){log("native state unavailable");}
    }
    function sample():Void{
        if(!running)return;
        pendingBoot=false;
        attach();
        var nativeInfo="?",direct="?";
        try{nativeInfo=nativeState().text;}catch(_:Dynamic){}
        try{
            var now=xs.callAsObject("Game.GetHUDState");
            if(now!=null)direct=inspect(now.mode,now.menus).text;
        }catch(_:Dynamic){}
        log("sample native="+nativeInfo+" direct="+direct+" "+summary());
    }
}
#end
