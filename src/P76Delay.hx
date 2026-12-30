#if flash
import flash.utils.Timer;
import flash.events.TimerEvent;
import flash.events.Event;
#end
class P76Delay {
    var callback:Void->Void;
    #if flash
    var timer:Timer;
    var view:P76Panel;
    var started:Int;
    var duration:Int;
    function fire(e:TimerEvent):Void {
        if(e.currentTarget!=timer)return;
        finish();
    }
    // Scaleform can skip a timer while rebuilding the HUD. A frame only
    // checks the deadline of an existing job. Both paths consume it once.
    function frame(e:Event):Void {
        if(callback!=null && flash.Lib.getTimer()-started>=duration)finish();
    }
    function finish():Void {
        var f=callback;
        cancel();
        if(f!=null)f();
    }
    #else
    static var queue:Array<P76Delay>=[];
    static var clock=0;
    var at:Int=0;
    public static function advance(ms:Int):Void {
        var end=clock+ms;
        while(queue.length>0){
            queue.sort(function(a,b)return a.at-b.at);
            var a=queue[0];
            if(a.at>end)break;
            clock=a.at;
            var fn=a.callback;
            a.cancel();
            if(fn!=null)fn();
        }
        clock=end;
    }
    public static function waiting():Int{return queue.length;}
    #end
    public function new(?target:P76Panel){
        #if flash
        view=target;
        #end
    }
    public function after(ms:Int,fn:Void->Void):Void{
        cancel();callback=fn;
        #if flash
        var armed=false;
        if(view!=null)try{
            started=flash.Lib.getTimer();
            duration=ms;
            view.addEventListener(Event.ENTER_FRAME,frame);
            armed=true;
        }catch(_:Dynamic){}
        try{
            timer=new Timer(ms,1);
            timer.addEventListener(TimerEvent.TIMER,fire);
            timer.start();
        }catch(e:Dynamic){if(!armed)throw e;}
        #else
        at=clock+ms;queue.push(this);
        #end
    }
    public function cancel():Void{
        #if flash
        if(view!=null && callback!=null)try{view.removeEventListener(Event.ENTER_FRAME,frame);}catch(_:Dynamic){}
        var old=timer;timer=null;
        if(old!=null)try{old.stop();old.removeEventListener(TimerEvent.TIMER,fire);}catch(_:Dynamic){}
        #else
        queue.remove(this);
        #end
        callback=null;
    }
}
