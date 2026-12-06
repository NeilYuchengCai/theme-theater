import Foundation

private func gt(_ id: String, _ title: String, _ instruction: String,
                _ kind: TaskKind, _ loc: SceneLocation, _ hold: Int,
                _ depth: Int, _ rank: Int, _ photos: Int, _ rep: Bool = false) -> GameTask {
    GameTask(id: id, title: title, instruction: instruction, kind: kind,
             location: loc, holdSeconds: hold, minDepth: depth, minRank: rank,
             photoCount: photos, repeatable: rep)
}

enum ThemeCatalog {

    static let all: [ThemeDefinition] = [
        ThemeDefinition(id:"palace",family:.hierarchy,name:"宫廷",subtitle:"宫墙录 · 位份晋升",icon:"crown",isFlagship:true,maxDepth:5,signature:"位份",
            upRanks:["宫女","才人","美人","宝林","婕妤","婉仪","充容","昭仪","修仪","淑妃","德妃","贤妃","贵妃","皇贵妃","侧皇后","皇后"],
            downRanks:["粗使宫女","浣衣婢","洒扫奴","杖下奴","官奴","贱籍","肉奴"],
            secretLines:["女官线｜典仪 → 尚仪 → 尚宫 → 女相","密探线｜眼线 → 暗桩 → 密探 → 影卫","废黜线｜失宠 → 冷宫 → 废后 → 复辟"],
            tasks:[
                gt("pa1","宫规背诵","系统指令：站立殿前，完整背诵宫规三条，声量清晰，错一字重来。",.command,.bedroom,90,1,0,1),
                gt("pa2","仪态定格","系统指令：站姿定格，顶书靠墙，保持二十次呼吸。",.pose,.bedroom,120,1,0,2),
                gt("pa3","请安礼","系统指令：行跪安礼，额头触地停留十息。",.pose,.bedroom,90,2,2,2),
                gt("pa4","才艺展示","系统指令：灯下完成一段才艺，镜头记录全身与手部。",.service,.bedroom,180,2,3,3),
                gt("pa5","觐见请安","系统指令：觐见不得抬眼，跪姿等待传召。",.pose,.bedroom,240,3,5,2),
                gt("pa6","罚跪计时","系统指令：罚跪冷砖，双膝并拢，计时未满不得起身。",.place,.bedroom,300,3,4,2),
                gt("pa7","侍寝侍奉","系统指令：侍奉全程听从指令，不得主动。",.mood,.bedroom,300,4,8,2),
                gt("pa8","巷陌密探","系统指令：楼道拐角蹲守，记录声响，不见人、不接触任何人。",.duty,.corridor,180,3,5,2,true),
                gt("pa9","脱履候召","系统指令：楼道内脱下鞋袜，赤足站定候召，无人方可进行。",.wear,.corridor,120,2,3,2,true)],
            eventPool:["赏赐晋位","同僚构陷","圣宠骤衰","选秀入宫","宫政变起","女官查账","密探传信","冷宫召见","册封大典","赐死诏下"],
            endings:["皇后登顶","摄政称制","女相摄政","冷宫终老","赐死","出宫隐居"],
            intro:"三层宫墙，一步一位。你是从宫女起步的人，往上走到皇后，往下沦为肉奴，全在每一次选择。",accentHex:"#C9A227"),

        ThemeDefinition(id:"spy",family:.field,name:"特工",subtitle:"无声档案 · 情报潜伏",icon:"scope",isFlagship:true,maxDepth:5,signature:"信任",
            upRanks:["见习","外勤","三级特工","二级特工","一级特工","高级特工","资深特工","行动组长","科室主管","处长","副局长","局长","总监","情报局长"],
            downRanks:["失联外勤","被俘者","驯化对象","工具","犬","忠犬","情报局的犬"],
            secretLines:["双面线｜被策反 → 双面间谍 → 反间 → 情报局长","休眠线｜深潜 → 休眠者 → 唤醒 → 孤狼"],
            tasks:[
                gt("sp1","招募考核","系统指令：完成基础服从测试，口令响应不得迟疑。",.command,.bedroom,90,1,0,1),
                gt("sp2","裸体体检","系统指令：全身裸露站立，供系统记录体态特征，不得遮挡。",.pose,.bedroom,180,2,2,3),
                gt("sp3","裸臀记录","系统指令：背身开腿跪姿，臀部朝向镜头，保持十五次呼吸。",.pose,.bedroom,240,3,4,4),
                gt("sp4","审讯问答","系统指令：接受连环追问，迟疑或改口记为破绽。",.command,.bedroom,180,3,5,1),
                gt("sp5","潜伏卧躺","系统指令：俯卧待命，裸臀朝上，计时期间不得移动或发声。",.place,.bedroom,300,4,7,2),
                gt("sp6","反间测试","系统指令：两套口令间切换应答，错一次触发审讯分支。",.command,.bedroom,150,4,8,1),
                gt("sp7","楼道蹲守","系统指令：楼道拐角蹲守，记录声响，不见人、不接触任何人。",.duty,.corridor,240,3,5,2,true),
                gt("sp8","暗号接头","系统指令：楼道内完成暗号应答，口令正确方可交件。",.duty,.corridor,120,3,6,1,true),
                gt("sp9","脱履潜行","系统指令：楼道内脱去鞋袜，赤足往返潜行，避开人流时段。",.wear,.corridor,150,2,3,2,true)],
            eventPool:["身份暴露","同僚叛变","被俘审讯","双面策反","暗号失效","休眠唤醒","任务加码","上级猜忌","反间成功","撤离命令"],
            endings:["情报局长","双面掌控","孤狼","情报局的犬","牺牲","叛逃"],
            intro:"签下保密契约那一刻，名字就被收走了。上到情报局长，下到局里的犬，中间隔无数次忠诚测试。",accentHex:"#4F8CFF"),

        ThemeDefinition(id:"idol",family:.appraisal,name:"练习生",subtitle:"出道之路 · 镜头复现",icon:"star",isFlagship:true,maxDepth:3,signature:"人气",
            upRanks:["练习生","预备组","出道组","门面","领舞","主唱","rapper","中心位","队长","人气王","国民C位","顶流","殿堂级","传奇"],
            downRanks:["替补","伴舞","边缘人","冷板凳","弃子","黑历史","消失的人"],
            secretLines:["资本线｜签约 → 资源位 → 傀儡 → 提线木偶","独立线｜解约 → 独立 → 制作人 → 老板"],
            tasks:[
                gt("id1","形体测评","系统指令：面向镜头完成八拍形体动作，幅度到位。",.pose,.bedroom,120,1,0,3),
                gt("id2","发声练习","系统指令：按节拍完成发声练习，音准与气息需稳定。",.command,.bedroom,120,1,1,1),
                gt("id3","定格镜头","系统指令：摆定姿势保持二十次呼吸，目光不得离开镜头。",.pose,.bedroom,120,2,3,3),
                gt("id4","舞台复现","系统指令：完成整段编舞，逐帧回放比对。",.service,.bedroom,240,2,4,4),
                gt("id5","镜头特写","系统指令：近景展示表情管理，任何失态都会被记录。",.pose,.bedroom,150,3,6,3),
                gt("id6","楼道走位","系统指令：楼道完成走位定点，无人时段，不接触任何人。",.duty,.corridor,150,2,4,2,true)],
            eventPool:["主题曲选拔","舞台失误","人气投票","淘汰预警","镜头特写","公司冷藏","综艺邀约","粉丝暴涨","对家打压","出道战"],
            endings:["C位出道","淘汰","转型","老板"],
            intro:"练习室的镜子不会说谎。每一帧回放都决定你是站上 C 位，还是消失在名单里。",accentHex:"#F472B6"),

        ThemeDefinition(id:"shelter",family:.appraisal,name:"避难所",subtitle:"配给与权力 · 门禁许可",icon:"shield",isFlagship:true,maxDepth:4,signature:"配给",
            upRanks:["新入所","登记居民","正式居民","值勤员","班组副手","班组长","区段管事","配给官","卫队长","总管事","副所长","所长","区督","避难所总管"],
            downRanks:["欠费者","配给削减","边缘户","劳役者","禁闭者","配给奴","无籍者"],
            secretLines:["黑市线｜交易 → 掮客 → 黑市头目","暴动线｜不满 → 组织者 → 暴动领袖 → 新秩序"],
            tasks:[
                gt("sh1","入所登记","系统指令：完成身份登记与编号，逐项清晰。",.command,.bedroom,120,1,0,2),
                gt("sh2","配给清点","系统指令：清点当日配给，数量与账目一致。",.service,.bedroom,150,1,1,2),
                gt("sh3","值勤定格","系统指令：值勤岗位站定，计时期间不得离岗。",.place,.bedroom,240,2,3,2),
                gt("sh4","门禁核验","系统指令：完成门禁核验流程，逐一确认许可。",.command,.bedroom,120,2,4,1),
                gt("sh5","配额削减","系统指令：配额削减期间接受复检，须配合记录。",.pose,.bedroom,180,3,6,2),
                gt("sh6","楼道巡行","系统指令：楼道内完成值勤巡行，无人时段，不接触任何人。",.duty,.corridor,180,2,4,2,true)],
            eventPool:["配额削减","派系倾轧","门禁收紧","黑市交易","暴动预警","管事竞逐","物资短缺","外部求援","巡逻加码","新秩序"],
            endings:["管理者","流放","暴动成功","新秩序"],
            intro:"避难所的门牌就是身份。配给券决定你能吃什么、住哪里，也决定你在这个夜里值多少。",accentHex:"#34D399"),

        ThemeDefinition(id:"sparta",family:.discipline,name:"斯巴达训练营",subtitle:"军团之路 · 极限体能",icon:"figure.strengthtraining.traditional",isFlagship:true,maxDepth:3,signature:"体能",
            upRanks:["新兵","列兵","持盾兵","重装兵","百夫长","十夫长","副队长","队长","卫队长","军团副官","军团长","将军","执政官","统帅"],
            downRanks:["掉队者","罚役兵","苦役","戴镣者","战俘","奴隶兵","角斗奴"],
            secretLines:["叛军线｜逃亡 → 流寇 → 叛军 → 新统帅","间谍线｜被俘 → 双面 → 反间 → 情报官"],
            tasks:[
                gt("sa1","晨训列队","系统指令：列队站立，军令报数，声响须整齐。",.command,.bedroom,120,1,0,1),
                gt("sa2","负重深蹲","系统指令：完成负重深蹲二十次，动作不到位重做。",.pose,.bedroom,180,1,1,2),
                gt("sa3","裸体列阵","系统指令：全身裸露列阵，按口令转向，躯干完整入镜。",.pose,.bedroom,180,2,3,3),
                gt("sa4","裸臀演武","系统指令：背身开腿跪姿，臀部抬高保持演武定格。",.pose,.bedroom,240,3,5,3),
                gt("sa5","极限放置","系统指令：指定姿势放置计时，力竭亦须维持到确认。",.place,.bedroom,300,3,6,2),
                gt("sa6","楼道负重","系统指令：楼道往返负重巡行，无人时段，不接触任何人。",.duty,.corridor,180,2,4,2,true)],
            eventPool:["极限体能","集体排名","军令加练","首战集结","升迁考核","政变预警","掉队惩罚","角斗抽签","统帅点名","军团远征"],
            endings:["统帅","执政官","叛军领袖","角斗奴"],
            intro:"营地的钟声不等人。这里只认体能和服从，上到统帅，下到角斗奴。",accentHex:"#F59E0B"),

        ThemeDefinition(id:"blood",family:.creed,name:"吸血鬼血仆",subtitle:"永生契约 · 血族礼仪",icon:"drop.fill",isFlagship:true,maxDepth:5,signature:"血契",
            upRanks:["候选人","血仆","近侍","宠仆","血裔","子嗣","血族贵族","子爵","伯爵","侯爵","公爵","大公","血王","血族亲王"],
            downRanks:["饲奴","血袋","玩物","无籍血奴","永生奴","永恒猎犬"],
            secretLines:["猎网线｜伪装 → 猎人 → 猎魔人 → 弑亲者","叛逃线｜逃亡 → 流浪血族 → 血族叛军 → 新血族"],
            tasks:[
                gt("bl1","契约复签","系统指令：复签血契条款，逐条确认，不得含糊。",.command,.bedroom,120,1,0,1),
                gt("bl2","效忠宣誓","系统指令：宣誓效忠，措辞完整，声量清晰。",.command,.bedroom,120,2,2,1),
                gt("bl3","血族礼仪","系统指令：按血族礼制行礼，全身裸露表示无藏匿。",.pose,.bedroom,180,2,4,3),
                gt("bl4","烙印侍奉","系统指令：完成烙印侍奉，全程听从指令。",.mood,.bedroom,300,4,7,2),
                gt("bl5","永生放置","系统指令：于指定位置放置计时，直至血族确认。",.place,.bedroom,300,4,8,2),
                gt("bl6","楼道暗号","系统指令：楼道内完成血族暗号应答，无人时段，不接触任何人。",.duty,.corridor,150,3,5,1,true)],
            eventPool:["初拥仪式","血族政治","契约烙印","叛乱预警","猎人追踪","血契加深","永生时限","弑亲契机","血族议会","新血族"],
            endings:["血族亲王","弑亲者","永恒猎犬","新血族"],
            intro:"血契一旦签下，命就不再属于你。上到血族亲王，下到永恒猎犬。",accentHex:"#EF4444"),

        ThemeDefinition(id:"gamble",family:.hierarchy,name:"今夜赌身",subtitle:"灯下账簿 · 以身作筹",icon:"dice",isFlagship:true,maxDepth:5,signature:"筹码",
            upRanks:["侍者","记分","跑堂","骰童","副荷官","荷官","主荷官","管账","楼层领班","二楼管事","账房总管","场子掌柜","分号东家","灯下庄家"],
            downRanks:["欠账","押物","褪衣","记名筹码","台上筹码","庄家私物","灯下典身"],
            secretLines:["老千线｜记牌 → 做局 → 反庄 → 庄家","赎身线｜典身 → 立契 → 赎回 → 东家"],
            tasks:[
                gt("ga1","入厅核验","系统指令：确认年龄与自愿声明，逐项勾选。",.command,.bedroom,90,1,0,1),
                gt("ga2","押注定衣","系统指令：按自定义衣着清单确认今夜身上有哪些，每层筹码值由你设定。",.wear,.bedroom,120,1,1,2),
                gt("ga3","骰盅开局","系统指令：完成一轮骰盅，报点清晰，输赢当场记账。",.command,.bedroom,120,2,3,1,true),
                gt("ga4","褪衣赔付","系统指令：输局按衣着层序褪下指定层，放入一侧，不得穿回。",.wear,.bedroom,120,3,4,2,true),
                gt("ga5","台上筹码","系统指令：全身裸露站于灯下，作为活筹码接受估价记录。",.pose,.bedroom,180,4,6,3),
                gt("ga6","楼道候局","系统指令：楼道内脱去鞋袜候局，无人时段，不接触任何人。",.wear,.corridor,120,2,3,2,true),
                gt("ga7","暗号识庄","系统指令：楼道内完成识庄暗号，无人时段，不接触任何人。",.duty,.corridor,120,3,5,1,true)],
            eventPool:["庄闲开局","骰盅连败","梭哈逆转","高低决战","赏赐赎回","典身危机","老千做局","钟声收账","顶楼开门","全身而退"],
            endings:["全身而退","顶层庄家","典身灯下","老千东家","赎身离开"],
            intro:"三层灯笼厅，今夜以身作筹。身上有什么、每层值多少，都由你在开局前定好。",accentHex:"#E8B86D"),
    ]

    static func themes(in family: ThemeFamily) -> [ThemeDefinition] { all.filter { $0.family == family } }
    static func theme(id: String) -> ThemeDefinition? { all.first { $0.id == id } }
    static var flagships: [ThemeDefinition] { all.filter { $0.isFlagship } }
}
