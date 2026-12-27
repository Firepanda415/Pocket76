#if flash
import flash.text.TextField;
import flash.text.TextFormat;
#else
import TestUI.TextField;
import TestUI.TextFormat;
#end
class P76Font {
    public static var nativeCount:Int=0;
    public static var fallbackCount:Int=0;
    public static function create():TextField {
        #if flash
        try{
            var holder=new P76Glyph();
            if(holder.numChildren>0){
                var f:TextField=cast holder.getChildAt(0);
                if(f!=null){nativeCount++;return f;}
            }
        }catch(err:Dynamic){}
        #end
        fallbackCount++;
        return new TextField();
    }
    public static function write(f:TextField,text:String,size:Int,color:Int,alignment:String="left",?compact:String):Void {
        f.embedFonts=true;
        f.text=text;
        #if flash
        var fmt=f.defaultTextFormat;
        if(fmt.font==null || fmt.font=="" || fmt.font=="_sans")fmt.font="$MAIN_Font";
        #else
        var fmt=new TextFormat("$MAIN_Font",size,color);
        fmt.font="$MAIN_Font";
        #end
        fmt.size=size;fmt.color=color;fmt.align=cast alignment;fmt.leading=1;
        f.defaultTextFormat=fmt;
        f.textColor=color;
        if(text=="")return;
        // Scaleform can return the original 28px timeline format after the default was assigned.
        f.setTextFormat(fmt);
        #if flash
        var maxWidth=f.width-5;
        var maxHeight=f.height-3;
        if(compact!=null && compact!=text && (f.textWidth>maxWidth || f.textHeight>maxHeight)){
            f.text=compact;
            f.setTextFormat(fmt);
        }
        if(f.textWidth>maxWidth || f.textHeight>maxHeight){
            var ratio=Math.min(maxWidth/Math.max(1,f.textWidth),maxHeight/Math.max(1,f.textHeight));
            fmt.size=Std.int(Math.max(10,Math.min(size,size*ratio)));
            f.setTextFormat(fmt);
        }
        #end
    }
}