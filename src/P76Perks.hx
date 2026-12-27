// PCRD IDs and rank effects for the current game. Values are percentage points removed.
class P76Perks {
    static var cards=[
        {id:0x6d51e7,group:0,one:50,two:75},
        {id:0x25a7e0,group:3,one:45,two:90},
        {id:0x10bcce,group:4,one:45,two:90},
        {id:0x38ab9b,group:5,one:50,two:75},
        {id:0x3896e6,group:6,one:45,two:90},
        {id:0x3896e2,group:7,one:45,two:90},
        {id:0x391f0d,group:10,one:45,two:90}
    ];
    public static function read(s:String):Array<Int>{
        if(s==null || s.indexOf('"perks":[')<0 || s.indexOf(']')<0)return null;
        var reduction=[for(i in 0...11)0];
        // xScal emits compact card headers. Avoid decoding all the localized text in Flash.
        var rank=~/"rank":([0-9]+)/;
        for(c in cards){
            var key='"perkId":'+c.id+',';
            var pos=s.indexOf(key);
            while(pos>=0){
                var end=s.indexOf('"description":',pos);
                if(end<0 || end-pos>1024)return null;
                var head=s.substring(pos,end);
                if(head.indexOf('"perkId":',1)>=0)return null;
                if(head.indexOf('"equipped":true')>=0){
                    if(!rank.match(head))return null;
                    var level=rank.matched(1);
                    if(level!="1" && level!="2")return null;
                    var pct=level=="1"?c.one:c.two;
                    if(pct>reduction[c.group])reduction[c.group]=pct;
                }
                pos=s.indexOf(key,end);
            }
        }
        return reduction;
    }
}
