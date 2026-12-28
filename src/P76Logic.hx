class P76Logic {
    public static inline function code(s:String,i:Int):Int {
        #if flash
        return untyped s["charCodeAt"](i);
        #else
        return s.charCodeAt(i);
        #end
    }
    public static function clean(s:String):String {
        var first=0,last=s.length;
        while(first<last && code(s,first)<=32)first++;
        while(last>first && code(s,last-1)<=32)last--;
        return s.substring(first,last);
    }
    // Strip only a numeric stack suffix. Keep parentheses that are part of a name.
    public static function stackName(s:String):String {
        var text=clean(s);
        if(text.length<3)return text.toLowerCase();
        var last=code(text,text.length-1);
        if(last!=41 && last!=0xff09)return text.toLowerCase();
        var i=text.length-1,digits=false;
        while(i>0){
            var ch=code(text,--i);
            if(ch>=48 && ch<=57){digits=true;continue;}
            if(ch==32 || ch==44 || ch==46 || ch==160 || ch==0x202f)continue;
            if(digits && ch==(last==41?40:0xff08))text=clean(text.substring(0,i));
            break;
        }
        return text.toLowerCase();
    }
    public static function category(flags:Int, label:String, energy:Array<String>):Int {
        if ((flags & 4)!=0) return 0;
        if ((flags & 8)!=0) return 1;
        if ((flags & 16)!=0) return 2;
        if ((flags & 32)!=0 || (flags & 256)!=0) return 3;
        if ((flags & 64)!=0) return 4;
        if ((flags & 16384)!=0) return 5;
        if ((flags & 65536)!=0) {
            if(label==null || energy==null)return 6;
            var name=stackName(label);
            for(k in energy)if(k==name)return 7;
            return 6;
        }
        return 8;
    }
    public static inline function difference(total:Float,current:Float):Int {
        return Math.floor(total+0.000001)-Math.floor(current);
    }
    // Our SWF uses its own root, so Haxe Boot never installs Math.isFinite.
    // Only finite values have a zero difference from themselves.
    public static inline function finite(n:Float):Bool {
        return n-n==0;
    }
    public static inline function valid(entry:Dynamic):Bool {
        return entry!=null && entry.count!=null && entry.count>0 &&
            entry.weight!=null && entry.weight>=0 && finite(entry.weight*entry.count);
    }
    public static function detect(parts:Array<String>):Int {
        var probes=P76Language.probes();
        var best=0,high=0,tie=false;
        for(i in 0...probes.length){
            var n=0;
            for(j in 0...parts.length)if(parts[j]==probes[i][j])n++;
            if(n>high){best=i;high=n;tie=false;}else if(n==high && n>0)tie=true;
        }
        return tie?0:best;
    }
}
