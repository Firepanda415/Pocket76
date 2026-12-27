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
    public static function category(flags:Int, label:String, energy:Array<String>):Int {
        if ((flags & 4)!=0) return 0;
        if ((flags & 8)!=0) return 1;
        if ((flags & 16)!=0) return 2;
        if ((flags & 32)!=0 || (flags & 256)!=0) return 3;
        if ((flags & 64)!=0) return 4;
        if ((flags & 16384)!=0) return 5;
        if ((flags & 65536)!=0) {
            if(label==null || energy==null)return 6;
            var name=clean(~/\s*\([0-9,. ]+\)$/.replace(label,"")).toLowerCase();
            for(k in energy)if(k==name)return 7;
            return 6;
        }
        return 8;
    }
    public static inline function difference(total:Float,current:Float):Int {
        return Math.floor(total+0.000001)-Math.floor(current);
    }
    public static inline function valid(entry:Dynamic):Bool {
        return entry!=null && entry.count!=null && entry.count>0 && entry.count<1e10 &&
            entry.weight!=null && entry.weight>=0 && entry.weight<1e7;
    }
    public static function totals(items:Array<Dynamic>,energy:Array<String>):Array<Float> {
        var sum=[0.,0.,0.,0.,0.,0.,0.,0.,0.];
        for (entry in items){
            if (!valid(entry))continue;
            var n:Float=entry.count, w:Float=entry.isWeightless==true?0.0:entry.weight;
            var f:Int=entry.filterFlag==null?0:entry.filterFlag;
            var name:String=entry.text!=null?entry.text:(entry.name==null?"":entry.name);
            var i=category(f,name,energy);
            sum[i]+=n*w;
        }
        return sum;
    }
    public static function norm(t:String):String {
        if (t==null)return "";
        var s = ~/<[^>]*>/g.replace(t,"");
        return ~/[ \t\n\r.,:;()（），。：!！%％+\-★☆✪¬·’_'\/\[\]【】]/g.replace(s.toLowerCase(),"");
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
