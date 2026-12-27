// One row per stack. Handles take priority over names, which are not unique.
class P76Stacks {
    public var stacks:Array<Dynamic>=[];
    public var sums=[0.,0.,0.,0.,0.,0.,0.,0.,0.];
    public var total=0.;
    public var invalid=0;
    var ids:Dynamic={};
    var names:Dynamic={};

    public static function label(text:String):String {
        if(text==null)return "";
        return P76Logic.clean(~/\s*\([0-9,. ]+\)$/.replace(text,"")).toLowerCase();
    }

    public function new(rows:Array<Dynamic>,energy:Array<String>,menu:Bool){
        for(i in 0...rows.length){
            var r:Dynamic=rows[i];
            var text:String=r==null?null:(menu && r.text!=null?r.text:r.name);
            var id:Dynamic=r==null?null:(menu?r.serverHandleID:r.handle);
            var slot=P76Logic.category(r==null || r.filterFlag==null?0:r.filterFlag,text,energy);
            var ok=P76Logic.valid(r);
            var free=ok && r.isWeightless==true;
            var count:Float=ok?r.count:0.;
            var unit:Float=ok && !free?r.weight:0.;
            var key=label(text);
            var stack:Dynamic={index:i,slot:slot,count:count,unit:unit,key:key,peer:-1,
                kind:!ok?"invalid":(free?"free":"unpaired"),equipped:r!=null && r.equipState!=null && r.equipState>0,
                idKey:ok && id!=null && id>0 && id<4294967295.0 ? "i"+id : ""};
            stacks.push(stack);
            if(!ok){invalid++;continue;}
            sums[slot]+=unit*count;
            if(stack.idKey!="")index(ids,stack.idKey,stack);
        }
        for(value in sums)total+=value;
    }

    static function index(table:Dynamic,key:String,stack:Dynamic):Void{
        var previous=Reflect.field(table,key);
        if(previous==null)Reflect.setField(table,key,stack);
        else if(previous.index>=0)Reflect.setField(table,key,{index:-1});
    }

    function indexNames():Void{
        for(r in stacks){
            if(r.peer>=0 || r.count<=0 || r.key=="")continue;
            var k="n"+r.key;
            index(names,k,r);
        }
    }

    static function pair(a:Dynamic,b:Dynamic,method:String):Void{
        a.peer=b.index;b.peer=a.index;
        if(a.kind!="free")a.kind=method;
        if(b.kind!="free")b.kind=method;
    }

    public function match(other:P76Stacks):Int{
        var pairs=0;
        for(r in stacks){
            if(r.idKey=="" || Reflect.field(ids,r.idKey)!=r)continue;
            var b:Dynamic=Reflect.field(other.ids,r.idKey);
            if(b==null || b.index<0 || r.count!=b.count)continue;
            pair(r,b,"id");pairs++;
        }
        indexNames();other.indexNames();
        for(r in stacks){
            if(r.peer>=0 || r.count<=0 || r.key=="")continue;
            var k="n"+r.key;
            var b:Dynamic=Reflect.field(other.names,k);
            if(b==null)continue;
            if(b.index<0 || Reflect.field(names,k).index<0){
                if(r.kind!="free")r.kind="ambiguous";
            }else if(r.count!=b.count){
                if(r.kind!="free")r.kind="count";
            }else{
                pair(r,b,"name");pairs++;
            }
        }
        return pairs;
    }

    public function details():String {
        // Omit names, account data and game handles. The peer is a row number in this sample.
        var result=[];
        for(r in stacks)
            result.push('['+r.slot+','+r.count+','+r.unit+','+r.peer+',"'+r.kind+'",'+(r.equipped?1:0)+']');
        return '['+result.join(",")+']';
    }
}
