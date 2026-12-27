#if flash
import flash.utils.Timer;
import flash.events.TimerEvent;
#end
class P76Delay {
    var callback:Void->Void;
    #if flash
    var timer:Timer;
    function fire(e:TimerEvent):Void {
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
    public function new(){}
    public function after(ms:Int,fn:Void->Void):Void{
        cancel();callback=fn;
        #if flash
        timer=new Timer(ms,1);
        timer.addEventListener(TimerEvent.TIMER,fire);
        timer.start();
        #else
        at=clock+ms;queue.push(this);
        #end
    }
    public function cancel():Void{
        #if flash
        if(timer!=null){timer.stop();timer.removeEventListener(TimerEvent.TIMER,fire);timer=null;}
        #else
        queue.remove(this);
        #end
        callback=null;
    }
}