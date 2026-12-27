class P76BaseWeights {
    var raw:String;
    var source:String;
    var start:Int;
    var offset=0;
    var end=0;
    public var windows(default,null)=0;
    public var retryReason(default,null):String;
    var cursor:Int=0;
    var depth=0;
    var entry:Dynamic;
    var token = ~/"(name|filterFlag|weight|count|handle)"\s*:\s*("(?:[^"\\]|\\.)*"|\[[0-9,\s]*\]|-?[0-9]+(?:\.[0-9]+)?(?:[eE][+-]?[0-9]+)?)|[{}\]]/g;
    public var items:Array<Dynamic>=[];
    public var complete=false;
    public function new(value:String){
        source=value;
        var key=value.indexOf('"items"');
        start=key<0?0:value.indexOf("[",key)+1;
        if(start<=0)throw "inventory pending";
        end=start;
        try{nextBlock();}catch(err:Dynamic){retry(Std.string(err));}
    }
    function nextBlock():Void{
        offset=end;
        if(offset>=source.length)throw "missing end of items";
        // Cut between JSON objects without splitting escaped item names or rebuilding the delimiters.
        var cut=offset+4096<source.length?source.indexOf('},{"',offset+4096):-1;
        end=cut<0?source.length:cut+1;
        if(end<=offset)throw "invalid inventory boundary";
        raw=source.substring(offset,end);
        if(raw.length!=end-offset)throw "invalid window length";
        cursor=0;
        windows++;
    }
    function retry(reason:String):Void {
        retryReason=reason+" window="+windows+" cursor="+cursor+" rows="+items.length;
        raw=source;
        end=source.length;
        offset=0;
        cursor=start;
        items=[];depth=0;entry=null;complete=false;
    }
    public static function now():Int {
        #if flash
        return flash.Lib.getTimer();
        #else
        return 0;
        #end
    }
    public function batch():Bool {
        if(retryReason!=null)return readTokens();
        try{
            return readTokens();
        }catch(err:Dynamic){
            retry(Std.string(err));
            return false;
        }
    }
    function readTokens():Bool {
        var begin=now(),steps=0;
        while(!complete){
            if(cursor==raw.length && end<source.length)nextBlock();
            // Some runtimes mix UTF-8 byte and character offsets in RegExp.lastIndex.
            var absolute=retryReason!=null && token.matchSub(raw,cursor) && token.matchedPos().pos>=cursor;
            if(!absolute && !token.match(raw.substring(cursor,raw.length)))throw "incomplete inventory";
            var pos=token.matchedPos();
            if(!absolute)pos.pos+=cursor;
            pos.len=token.matched(0).length;
            if(pos.len<=0 || pos.pos<cursor)throw "invalid inventory offset "+cursor+" hit "+pos.pos+" len "+pos.len+" window "+windows+" rows "+items.length;
            cursor=pos.pos+pos.len;
            var v=token.matched(0);
            if(v=="{"){
                if(depth==0)entry={};
                depth++;
            }else if(v=="}"){
                depth--;
                if(depth==0){
                    if(entry.weight!=null && entry.count!=null)items.push(entry);
                    entry=null;
                }
            }else if(v=="]"){
                if(depth==0){
                    if(items.length==0 && retryReason==null && source.indexOf('"weight"',start)>=0)throw "missing weights";
                    complete=true;return true;
                }
            }else if(depth==1){
                var key=token.matched(1);
                var val=token.matched(2);
                if(key=="name"){
                    entry.name=val.indexOf("\\")<0?val.substring(1,val.length-1):P76Json.parse(val);
                }else if(key=="filterFlag"){
                    Reflect.setField(entry,key,Std.int(Std.parseFloat(val)));
                }else Reflect.setField(entry,key,Std.parseFloat(val));
            }
            steps++;
            if(steps>=512 || (steps%16==0 && now()-begin>=3))break;
        }
        return complete;
    }
}