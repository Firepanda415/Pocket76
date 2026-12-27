#if flash
@:native("com.adobe.serialization.json.JSONDecoder")
extern class P76Decoder {
    public function new(data:String,strict:Bool);
    public function getValue():Dynamic;
}
#end
class P76Json {
    public static function parse(s:String):Dynamic {
        #if flash
        return new P76Decoder(s,true).getValue();
        #else
        return haxe.Json.parse(s);
        #end
    }
    static function quote(s:String):String {
        var result='"';
        for(i in 0...s.length){
            var n=P76Logic.code(s,i);
            if(n==34 || n==92)result+="\\";
            result+=n<32?"\\u"+StringTools.hex(n,4):s.charAt(i);
        }
        return result+'"';
    }
    public static function stringify(o:Dynamic):String {
        if(o==null)return "null";
        if(Std.isOfType(o,String))return quote(o);
        if(Std.isOfType(o,Bool))return o?"true":"false";
        if(Std.isOfType(o,Float) || Std.isOfType(o,Int))return Std.string(o);
        var parts:Array<String>=[];
        if(Std.isOfType(o,Array)){
            var items:Array<Dynamic>=o;
            for(v in items)parts.push(stringify(v));
            return "["+parts.join(",")+"]";
        }
        for(key in Reflect.fields(o))parts.push(quote(key)+":"+stringify(Reflect.field(o,key)));
        return "{"+parts.join(",")+"}";
    }
}
