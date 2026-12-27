class Tests {
    static var n=0;
    static function check(x:Bool,msg:String){
        if(!x)throw msg;
        n++;
    }
    static function main(){
        var a:Array<Dynamic>=[
            {name:"Same",filterFlag:4+3,count:1,weight:5.75},
            {name:"Same",filterFlag:4+3,count:1,weight:0.25},
            {name:"Extra",filterFlag:16384,count:12,weight:0.125},
            {name:"冷冻电池",filterFlag:65536,count:400,weight:0.01},
            {name:"Fusion Cell",filterFlag:65536,count:60,weight:0.01},
            {name:".50",filterFlag:65536,count:100,weight:0.03},
            {name:"Stim",filterFlag:64,count:4,weight:0.05},
            {name:"Unknown",filterFlag:0,count:4,weight:0.1},
            {name:"Spoiled",filterFlag:32,count:4,weight:0.1},
            {name:"Broken",filterFlag:32,count:-1,weight:10}
        ];
        var t=P76Logic.totals(a,["冷冻电池","fusion cell"]);
        var correct=[6.,0.,0.,0.4,0.2,1.5,3.,4.6,0.4];
        for(i in 0...9)check(Math.abs(t[i]-correct[i])<0.0001,"weight category "+i);
        for(i in 0...13){
            var w=P76Language.words(i);
            check(P76Logic.detect(P76Language.probes()[i])==i && w.short.length==10,"localized labels "+i);
            #if pocket76_legendary
            var b=new P76Book(i,[]);
            var row:Dynamic=null;
            for(r in P76Catalog.read())if(r.number==0x52414a)row=r;
            check(b.notification(w.unlock.split("%s").join(row.boxes[i])),"game notification "+i);
            check(b.learned({omodID:0x52414a},"test") && b.count==1,"known effect "+i);
            #end
        }
    #if pocket76_legendary
        var chinese=new P76Book(1,[]);
        check(chinese.recipe({text:"¬¬¬敏捷"}) && chinese.learned({omodID:5413371},"敏捷") && !chinese.learned({omodID:5390672},"敏捷"),"prefer exact box over translated effect");
        check(chinese.recipe({text:"¬¬¬快手"}) && chinese.learned({omodID:5390672},"敏捷"),"Swift and Agility have distinct recipes");
        var book=new P76Book(1,[]);
        check(!book.notification("获得了 ¬不屈不挠") && !book.notification("已解锁的物品制作：耐力"),"ignore regular pickups and ambiguous tiers");
        check(!book.recipe({text:"¬不屈不挠",isLearnedRecipe:false}),"locked recipe");
        check(!book.recipe({text:"¬不屈不挠"},true),"no implicit knowledge from scrap");
        check(book.recipe({text:"¬不屈不挠",hasRequired:false}),"materials do not determine knowledge");
        check(!book.recipe({text:"¬不屈不挠"}) && book.count==1,"dedupe");
        var lines:Array<Dynamic>=[{text:"Description",value:"生命值过低时所有 S.P.E.C.I.A.L. 数值+3（除了耐力）。当前效果为+3 ¬"},{text:"Description",value:"毒素抗性 +25 ¬¬"}];
        var copy=book.decorate(lines);
        check(copy!=lines && copy[0].value.indexOf("[已学]")==0 && copy[1]==lines[1] && lines[0].value.indexOf("[已学]")<0,"only decorate learned effect in copy");
        check(book.decorate(copy)==copy,"avoid duplicate marks");
        check(book.recipe({text:"¬¬耐力"}) && book.learned({},"+2 耐力 ¬¬") && !book.learned({},"+3 耐力 ¬¬¬"),"same name different stars");
        check(book.recipe({recipeID:0x795607}) && book.learned({},"武器重量降低20% ¬¬¬"),"shared armor recipe");
    #end
        check(P76Logic.totals([{text:"药",weight:0.003,count:1500,filterFlag:64}],[])[4]==4.5,"sum before rounding");
        var ammoRows:Array<Dynamic>=[{text:"冷冻电池",weight:0.0165,count:5067,filterFlag:65536},{text:"核融合电池",weight:0.00075,count:10034,filterFlag:65536},{text:"聚变核心",weight:0.3,count:8,filterFlag:65536},{text:"相机胶片",weight:0.002,count:141,filterFlag:65536},{text:".50口径球形弹",weight:0.015,count:4,filterFlag:65536}];
        var r=P76Mass.reconcile(ammoRows,[],1,22);
        check(Math.abs(r.sums[7]-22.618)<0.0001 && Math.abs(r.sums[6]-0.322)<0.0001,"ammo card and armor, no double reduction on film");
        check(P76Mass.reconcile(ammoRows,[],1,94).total>93.87,"reject unsupported reductions");
        var fixture:Array<Dynamic>=[{text:"A",weight:6,count:1,filterFlag:4},{text:"B",weight:2,count:1,filterFlag:4}];
        var raw=new P76BaseWeights('{"items":[{"name":"A","count":1,"weight":20},{"name":"B","count":1,"weight":20}]}');
        while(!raw.batch()){}
        check(P76Mass.reconcile(fixture,raw.items,0,4).total==4,"weapon armor weight when list is inconsistent");
        for(i in 0...13){
            var words=P76Language.words(i);
            check(words.display.length==10 && words.short.length==10,"short forms "+i);
        }
        Sys.println(n+" checks passed");
        new TestUI();
    }
}