class P76Book {
    public var count(default,null)=0;
    public var dirty=false;
    public var lang:Int;
    public var words:Dynamic;
    var ids:Array<Int>=[];
    var direct:Dynamic;
    public var step="new";
    public var confirmed(default,null)=0;
    var rules:Array<Dynamic>=[];
    var ready=false;
    public function new(locale:Int,saved:Array<Dynamic>){
        lang=locale;
        words=P76Language.words(lang);
        if(saved!=null)for(id in saved){
            if(id==null || !Std.isOfType(id,Float) || id<=0 || id>0xffffff || Std.int(id)!=id)continue;
            var number=Std.int(id);
            if(ids.indexOf(number)<0)ids.push(number);
        }
        count=ids.length;
    }
    public function entries():Array<Int>{return ids.copy();}
    static function plain(s:String):String{
        return P76Logic.clean(s.indexOf("<")<0?s:~/<[^>]*>/g.replace(s,""));
    }
    static function label(s:String):String{
        var v=plain(s);
        for(c in ["¬","★","☆","✪","*"])if(v.indexOf(c)>=0)v=v.split(c).join("");
        return P76Logic.clean(v).toLowerCase();
    }
    static function stars(s:String):Int{
        var n=0;
        for(i in 0...s.length){
            var c=P76Logic.code(s,i);
            if(c==172 || c==9733 || c==9734 || c==10026 || c==42)n++;
        }
        return n;
    }
    function build():Void{
        if(direct!=null)return;
        step="lookup";
        direct=P76RecipeData.read(lang);
    }
    function remember(id:Dynamic):Bool{
        if(id==null)return false;
        return addBox(Std.int(id));
    }
    public function addBox(number:Int):Bool{
        if(number<=0)return false;
        step="box";
        confirmed++;
        if(ids.length>0 && ids.indexOf(number)>=0)return false;
        ids.push(number);count=ids.length;dirty=true;ready=false;
        return true;
    }
    public function byName(s:String,requireStar:Bool):Bool{
        if(s==null || s=="")return false;
        step="literal";
        if(!requireStar || s.indexOf("¬")>=0 || s.indexOf("★")>=0){
            var found=P76BoxNames.exact(lang,s);
            if(found>0)return remember(found);
        }
        step="stars";
        var n=stars(s);
        if(n>4 || (requireStar && n==0))return false;
        build();
        step="label";
        return remember(Reflect.field(direct,"t"+n+label(s)));
    }
    public function recipe(r:Dynamic,explicit:Bool=false):Bool{
        step="recipe";
        if(r==null)return false;
        var known:Dynamic=Reflect.field(r,"isKnown");
        var learned:Dynamic=Reflect.field(r,"isLearned");
        var recipeFlag:Dynamic=Reflect.field(r,"isLearnedRecipe");
        if(recipeFlag==false || known==false || learned==false || Reflect.field(r,"isLocked")==true || Reflect.field(r,"hidden")==true || Reflect.field(r,"betcText")==true)return false;
        if(explicit && recipeFlag!=true && known!=true && learned!=true)return false;
        build();
        step="id";
        for(k in ["recipeFormID","recipeID","createdObjectFormID","formID","formId","itemFormID"]){
            var n:Dynamic=Reflect.field(r,k);
            if(n==null)continue;
            var id=Reflect.field(direct,"i"+Std.string(n));
            if(id!=null)return remember(id);
        }
        var s:String=Reflect.field(r,"text");
        if(s==null)s=Reflect.field(r,"name");
        return byName(s,true);
    }
    public function notification(s:String):Bool{
        if(s==null || s=="")return false;
        var fmt:String=words.unlock;
        var at=fmt.indexOf("%s");
        if(at<=0)return false;
        var prefix=fmt.substring(0,at),suffix=fmt.substr(at+2);
        s=plain(s);
        if(s.indexOf(prefix)!=0 || (suffix!="" && s.substr(s.length-suffix.length)!=suffix))return false;
        return byName(s.substring(prefix.length,s.length-suffix.length),false);
    }
    function prepare():Void{
        if(ready)return;
        build();
        step="effect";
        rules=[];
        for(r in P76Catalog.read()){
            var box:Int=r.box;
            if(ids.indexOf(box)<0)continue;
            rules.push(r);
            var keys:Array<String>=[];
            var aliases:Array<String>=r.aliases;
            for(a in aliases){
                var key=P76Logic.norm(a);
                if(key.length>=2 && keys.indexOf(key)<0)keys.push(key);
            }
            r.keys=keys;
            r.localName=P76Logic.norm(r.names[lang]);
            r.uniqueName=Reflect.field(direct,"t0"+label(r.names[lang]))==r.box;
        }
        ready=true;
    }
    public function learned(line:Dynamic,s:String):Bool{
        if(count==0 || line==null || s==null || s=="")return false;
        prepare();
        for(field in ["modFormID","omodID","modID","formID"]){
            var n:Dynamic=Reflect.field(line,field);
            if(n==null)continue;
            var id=Reflect.field(direct,"i"+n);
            if(id!=null)return ids.indexOf(id)>=0;
        }
        var t=stars(s);
        var modName:String=Reflect.field(line,"modName");
        var name:String=modName==null?"":P76Logic.norm(modName);
        var text=P76Logic.norm(s);
        for(r in rules){
            if(t>0 && t<=4 && r.t!=t)continue;
            if((t>0 || r.uniqueName) && (name==r.localName || text==r.localName))return true;
            var keys:Array<String>=r.keys;
            for(k in keys){
                if(text==k)return true;
                var need=P76Logic.code(k,0)>255?4:9;
                if(k.length>=need && text.indexOf(k)>=0)return true;
            }
        }
        return false;
    }
    public function decorate(lines:Array<Dynamic>):Array<Dynamic>{
        if(lines==null || count==0)return lines;
        var changed:Array<Dynamic>=null;
        var prefix="["+words.learned+"] ";
        for(i in 0...lines.length){
            var row=lines[i];
            if(row==null)continue;
            var field=row.text=="Description"?"value":"text";
            var s:Dynamic=Reflect.field(row,field);
            if(!Std.isOfType(s,String) || s.indexOf(prefix)==0 || !learned(row,s))continue;
            var copy:Dynamic={};
            for(k in Reflect.fields(row))Reflect.setField(copy,k,Reflect.field(row,k));
            Reflect.setField(copy,field,prefix+s);
            if(changed==null)changed=lines.copy();
            changed[i]=copy;
        }
        return changed==null?lines:changed;
    }
}