#if flash
import flash.display.Sprite;
import flash.text.TextField;
#else
import TestUI.Sprite;
import TestUI.TextField;
#end

class P76Panel extends Sprite {
    static inline var PIP_TEXT=0xf7f2b8;
    static inline var PIP_BAR=0x303024;
    static inline var WARNING=0xffad70;
    var fields:Array<TextField>=[];
    var hint:TextField;
    var words:Dynamic;
    #if p76_diagnostics
    public var step(default,null)="setup";
    public function inspect():String{
        var populated=0;
        for(f in fields)if(f.visible && f.text!=null && f.text.length>0)populated++;
        return "visible="+visible+" populated="+populated+"/"+fields.length+
            " native="+P76Font.nativeCount+" fallback="+P76Font.fallbackCount;
    }
    #end

    public function new(language:Dynamic){
        super();
        visible=false;
        words=language;
        mouseEnabled=false;
        mouseChildren=false;
        background(44);
        for(i in 0...10){
            var f=P76Font.create();
            f.mouseEnabled=false;
            f.selectable=false;
            f.x=1+(i%5)*88;
            f.y=Std.int(i/5)*21+1;
            f.width=86;f.height=21;f.wordWrap=false;f.multiline=false;
            addChild(f);
            fields.push(f);
        }
    }
    function background(height:Int):Void{
        graphics.clear();
        graphics.beginFill(PIP_BAR,0.94);
        graphics.drawRoundRect(0,0,440,height,4,4);
        graphics.endFill();
    }
    function showHint(needed:Bool,only:Bool=false):Void{
        if(!needed && hint==null)return;
        if(hint==null){
            hint=P76Font.create();
            hint.selectable=false;hint.mouseEnabled=false;
            hint.x=3;hint.width=434;hint.height=22;
            hint.wordWrap=false;hint.multiline=false;
            addChild(hint);
        }
        hint.visible=needed;
        background(only?24:(needed?66:44));
        if(needed){
            hint.y=only?1:43;
            P76Font.write(hint,words.refresh,14,WARNING,"center");
        }
    }
    public function unavailable():Void{
        place();
        for(f in fields)f.visible=false;
        showHint(true,true);
        visible=true;
    }

    public function place():Void{
        // The game HUD's logical stage may differ from the desktop resolution.
        var w=1280.0,h=720.0;
        #if flash
        if(stage!=null && stage.stageWidth>0 && stage.stageHeight>0){
            w=stage.stageWidth;h=stage.stageHeight;
        }
        #end
        var s=Math.min(w/480,h/720);
        scaleX=scaleY=s;
        x=Math.round((w-440*s)/2);
        y=Math.round(h*0.81-22*s);
    }

    public function show(sums:Array<Float>,total:Float,current:Float):Void{
        #if p76_diagnostics step="position"; #end
        place();
        for(f in fields)f.visible=true;
        for(i in 0...9){
            #if p76_diagnostics step="field "+i; #end
            var number=" "+Std.string(Math.floor(sums[i]+0.000001));
            P76Font.write(fields[i],words.display[i]+number,14,PIP_TEXT,"center",words.short[i]+number);
        }
        #if p76_diagnostics step="footer"; #end
        var delta=P76Logic.difference(total,current);
        var warn=Math.abs(delta)>=2;
        var label=warn?words.diff+" "+(delta>0?"+":"")+delta:words.actual+" "+Math.floor(current);
        P76Font.write(fields[9],label,14,warn?WARNING:PIP_TEXT,"center");
        showHint(warn);
        visible=true;
    }
}
