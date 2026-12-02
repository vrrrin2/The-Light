extends RefCounted
## Everything the fire says, in English (en), Bangla (bn) and Banglish (bl).
## {fire} = the fire's name, {name} = the player's name.

const SHAKE := {
	"en": [
		"Life shook me too. But look - I'm still glowing. So are you.",
		"When everything shakes, hold on to one small light. I'm right here.",
		"Shaky moments don't last. Your strength does.",
		"Even the strongest trees sway in the storm. They bend, and they stay.",
		"Breathe. Find your center. The ground is still under your feet.",
		"You have stood up after every fall so far. You will stand again.",
		"The wind can shake a flame, but it can't take its light.",
		"Slow down. One breath. One step. That's enough for now.",
		"Storms pass. You remain. Stand tall, {name}.",
		"It's okay to tremble. Brave hearts tremble too - and keep going.",
	],
	"bn": [
		"জীবন আমাকেও নাড়িয়ে দেয়। কিন্তু দেখো, আমি এখনো জ্বলছি। তুমিও।",
		"সব কিছু যখন কাঁপে, একটা ছোট্ট আলো ধরে রাখো। আমি পাশেই আছি।",
		"টলমলে সময় চিরকাল থাকে না। তোমার শক্তি থাকে।",
		"ঝড়ে সবচেয়ে শক্ত গাছও দোলে। নুয়ে পড়ে, তবু দাঁড়িয়ে থাকে।",
		"একটা শ্বাস নাও। নিজের ভেতরের কেন্দ্রটা খুঁজে নাও। পায়ের নিচে মাটি এখনো আছে।",
		"প্রতিবার পড়ে গিয়ে তুমি উঠে দাঁড়িয়েছ। এবারও দাঁড়াবে।",
		"বাতাস শিখাকে কাঁপাতে পারে, কিন্তু আলো কেড়ে নিতে পারে না।",
		"ধীরে চলো। একটা শ্বাস। একটা পা। এখন এটুকুই যথেষ্ট।",
		"ঝড় চলে যায়। তুমি থেকে যাও। মাথা উঁচু রাখো, {name}।",
		"কাঁপা স্বাভাবিক। সাহসী মনও কাঁপে, তবু এগিয়ে যায়।",
	],
	"bl": [
		"Jibon amakeo nariye dey. Kintu dekho, ami ekhono jolchi. Tumio.",
		"Shob kichu jokhon kape, ekta chotto alo dhore rakho. Ami pashei achi.",
		"Tolmole shomoy chirokal thake na. Tomar shokti thake.",
		"Jhore shobcheye shokto gachhao dole. Nuye pore, tobu dariye thake.",
		"Ekta shash nao. Nijer kendro ta khuje nao. Payer niche mati ekhono ache.",
		"Protibar pore giye tumi uthe dariyecho. Ebaro darabe.",
		"Batash shikha ke kapate pare, kintu alo kere nite pare na.",
		"Dhire cholo. Ekta shash. Ekta pa. Ekhon etukui jotheshto.",
		"Jhor chole jay. Tumi theke jao. Matha uchu rakho, {name}.",
		"Kapa shabhabik. Shahoshi mon-o kape, tobu egiye jay.",
	],
}

const CARD := {
	"en": [
		"Even a small light changes a dark room.",
		"Breathe in hope. Breathe out worry.",
		"You are allowed to rest and still be strong.",
		"The sun doesn't rise all at once. Neither do we.",
		"Love is a light that never runs out.",
		"One calm breath is a small act of courage.",
		"You don't have to shine. Just keep glowing.",
	],
	"bn": [
		"ছোট্ট একটা আলোও অন্ধকার ঘর বদলে দেয়।",
		"শ্বাসে আশা নাও, শ্বাসে দুশ্চিন্তা ছাড়ো।",
		"তুমি বিশ্রাম নিতে পারো, তবুও শক্ত থাকতে পারো।",
		"সূর্য একবারে ওঠে না। আমরাও না।",
		"ভালোবাসা এমন এক আলো, যা কখনো ফুরায় না।",
		"একটা শান্ত শ্বাসও ছোট্ট এক সাহস।",
		"ঝলমল করতে হবে না। শুধু জ্বলতে থাকো।",
	],
	"bl": [
		"Chotto ekta alo-o ondhokar ghor bodle dey.",
		"Shashe asha nao, shashe dushchinta charo.",
		"Tumi bishram nite paro, tobuo shokto thakte paro.",
		"Shurjo ekbare uthe na. Amrao na.",
		"Bhalobasha emon ek alo, ja kokhono furay na.",
		"Ekta shanto shash-o chotto ek shahosh.",
		"Jholmol korte hobe na. Shudhu jolte thako.",
	],
}

const WELCOME_BACK := {
	"en": ["{name}, I'm glad you came back.", "I missed you, {name}.", "You're here again. That makes me glow, {name}.", "Welcome back, {name}. Let's take it slow today."],
	"bn": ["{name}, তুমি ফিরে এসেছ, খুব ভালো লাগছে।", "তোমাকে মিস করছিলাম, {name}।", "তুমি আবার এসেছ, {name}। আমি আরও উজ্জ্বল হয়ে উঠলাম।", "ফিরে আসার জন্য ধন্যবাদ, {name}। আজ ধীরে চলি।"],
	"bl": ["{name}, tumi fire esho, khub bhalo lagche.", "Tomake miss korchilam, {name}.", "Tumi abar esho, {name}. Ami aro ujjol hoye uthlam.", "Fire ashar jonno dhonnobad, {name}. Aj dhire choli."],
}

const MOOD_REPLY := {
	"happy": {
		"en": ["Your happiness makes me dance, {name}!", "Keep this feeling close today.", "Joy looks beautiful on you."],
		"bn": ["তোমার খুশিতে আমি নাচছি, {name}!", "আজ এই অনুভূতিটা কাছে রেখো।", "আনন্দে তোমাকে দারুণ লাগে।"],
		"bl": ["Tomar khushite ami nachchi, {name}!", "Aj ei onubhuti ta kache rekho.", "Anonde tomake darun lage."],
	},
	"calm": {
		"en": ["Calm is a quiet kind of strength.", "Let's keep this peace together.", "A calm heart sees clearly."],
		"bn": ["শান্ত থাকাও এক ধরনের শক্তি।", "চলো এই শান্তিটা একসাথে ধরে রাখি।", "শান্ত মন সবকিছু পরিষ্কার দেখে।"],
		"bl": ["Shanto thakao ek dhoroner shokti.", "Cholo ei shanti ta ekshathe dhore rakhi.", "Shanto mon shobkichu porishkar dekhe."],
	},
	"heavy": {
		"en": ["I'm here with you, {name}. You don't have to carry it alone.", "Heavy days end too. Let's breathe together.", "Be gentle with yourself today. I'll stay close."],
		"bn": ["আমি তোমার পাশে আছি, {name}। একা বয়ে বেড়াতে হবে না।", "ভারী দিনও শেষ হয়। চলো একসাথে শ্বাস নিই।", "আজ নিজের সাথে কোমল থেকো। আমি কাছেই আছি।"],
		"bl": ["Ami tomar pashe achi, {name}. Eka boye berate hobe na.", "Bhari din-o shesh hoy. Cholo ekshathe shash nii.", "Aj nijer shathe komol theko. Ami kachei achi."],
	},
}

# ------------------------------------------------------------------ Talk (a fire that listens)
const TALK := {
	"hello": {
		"en": ["Hi {name}. I'm {fire}. I'm here, and I'm listening. How are you feeling?"],
		"bn": ["হ্যালো {name}। আমি {fire}। আমি এখানে আছি, শুনছি। কেমন লাগছে তোমার?"],
		"bl": ["Hello {name}. Ami {fire}. Ami ekhane achi, shunchi. Kemon lagche tomar?"],
	},
	"open_happy": {
		"en": ["Oh, that makes me glow! Your happiness is a light for me too.", "I love that! Happy hearts make the whole room brighter.", "Yay! Let's keep this feeling for a little while."],
		"bn": ["আহা, শুনে আমি জ্বলজ্বল করছি! তোমার খুশি আমারও আলো।", "দারুণ! খুশি মন পুরো ঘর উজ্জ্বল করে দেয়।", "বাহ! চলো অনুভূতিটা একটু ধরে রাখি।"],
		"bl": ["Aha, shune ami joljol korchi! Tomar khushi amaro alo.", "Darun! Khushi mon puro ghor ujjol kore dey.", "Bah! Cholo onubhuti ta ektu dhore rakhi."],
	},
	"ask_happy": {
		"en": ["What made today feel good? Tell me everything.", "Who or what brought this smile? I'd love to hear.", "Tell me more - what was the best part?"],
		"bn": ["আজ কী কারণে ভালো লাগছে? সবটা বলো।", "কে বা কী এই হাসিটা এনেছে? শুনতে চাই।", "আরও বলো, সবচেয়ে ভালো অংশটা কী ছিল?"],
		"bl": ["Aj ki karone bhalo lagche? Shobta bolo.", "Ke ba ki ei hashi ta enechhe? Shunte chai.", "Aro bolo, shobcheye bhalo ongsho ta ki chilo?"],
	},
	"open_low": {
		"en": ["I'm sorry it feels heavy, {name}. I'm right here with you.", "Thank you for telling me. You don't have to carry this alone.", "It's okay to feel low. Let's sit together for a moment."],
		"bn": ["ভারী লাগছে শুনে কষ্ট লাগছে, {name}। আমি তোমার পাশেই আছি।", "বলার জন্য ধন্যবাদ। এটা একা বয়ে বেড়াতে হবে না।", "মন খারাপ হওয়া স্বাভাবিক। চলো একটু একসাথে বসি।"],
		"bl": ["Bhari lagche shune koshto lagche, {name}. Ami tomar pashei achi.", "Bolar jonno dhonnobad. Eta eka boye berate hobe na.", "Mon kharap howa shabhabik. Cholo ektu ekshathe boshi."],
	},
	"ask_low": {
		"en": ["What's weighing on your heart? I'm listening.", "Do you want to tell me what happened? Take your time.", "I want to understand. What's been hard today?"],
		"bn": ["মনের ওপর কী ভার হয়ে আছে? আমি শুনছি।", "কী হয়েছে বলবে? সময় নাও।", "বুঝতে চাই। আজ কোন জিনিসটা কঠিন লাগছে?"],
		"bl": ["Moner opor ki bhar hoye ache? Ami shunchi.", "Ki hoyeche bolbe? Shomoy nao.", "Bujhte chai. Aj kon jinish ta kothin lagche?"],
	},
	"listen": {
		"en": ["I hear you.", "Mm. I'm listening.", "Thank you for sharing that with me.", "I'm right here.", "That matters. You matter."],
		"bn": ["আমি শুনছি।", "হুম, শুনছি।", "আমার সাথে ভাগ করার জন্য ধন্যবাদ।", "আমি এখানেই আছি।", "এটা গুরুত্বপূর্ণ। তুমিও গুরুত্বপূর্ণ।"],
		"bl": ["Ami shunchi.", "Hmm, shunchi.", "Amar shathe bhag korar jonno dhonnobad.", "Ami ekhanei achi.", "Eta gurutto purno. Tumio gurutto purno."],
	},
	"reflect_low": {
		"en": ["That sounds really hard. It makes sense that you feel this way.", "Your feelings are real, and they deserve care.", "You've been carrying a lot. Let's set some of it down here.", "It's okay. Even the brightest lights flicker sometimes."],
		"bn": ["সত্যিই কঠিন শোনাচ্ছে। এমন লাগাটা স্বাভাবিক।", "তোমার অনুভূতিগুলো সত্যি, এগুলো যত্ন পাওয়ার যোগ্য।", "তুমি অনেক কিছু বয়ে বেড়াচ্ছ। চলো কিছুটা এখানে নামিয়ে রাখি।", "ঠিক আছে। সবচেয়ে উজ্জ্বল আলোও মাঝে মাঝে কাঁপে।"],
		"bl": ["Shottii kothin shonacche. Emon laga ta shabhabik.", "Tomar onubhuti gulo shotti, egulo jotno pawar joggo.", "Tumi onek kichu boye berachcho. Cholo kichuta ekhane namiye rakhi.", "Thik ache. Shobcheye ujjol alo-o majhe majhe kape."],
	},
	"reflect_happy": {
		"en": ["That's beautiful. I can feel your smile from here.", "Moments like this are worth keeping.", "You deserve every bit of this joy.", "I'm so glad for you, {name}."],
		"bn": ["কী সুন্দর! এখান থেকেই তোমার হাসি টের পাচ্ছি।", "এমন মুহূর্ত যত্ন করে রাখার মতো।", "এই আনন্দের প্রতিটা ফোঁটা তোমার প্রাপ্য।", "তোমার জন্য খুব খুশি লাগছে, {name}।"],
		"bl": ["Ki shundor! Ekhan thekei tomar hashi ter pacchi.", "Emon muhurto jotno kore rakhar moto.", "Ei anonder protita fota tomar prappo.", "Tomar jonno khub khushi lagche, {name}."],
	},
	"reflect": {
		"en": ["I understand. Thank you for trusting me with this.", "That's a lot to hold. I'm glad you're saying it out loud.", "I'm with you in this."],
		"bn": ["বুঝতে পারছি। আমাকে বিশ্বাস করে বলার জন্য ধন্যবাদ।", "অনেক কিছু ধরে রেখেছ। বলে ফেলছ, এটা ভালো।", "এতে আমি তোমার সাথে আছি।"],
		"bl": ["Bujhte parchi. Amake bishshash kore bolar jonno dhonnobad.", "Onek kichu dhore rekhecho. Bole felcho, eta bhalo.", "Ete ami tomar shathe achi."],
	},
	"more": {
		"en": ["Tell me more?", "How did that make you feel?", "And then what happened?", "What would help you feel a little lighter?", "I'm listening. Go on.", "What do you wish someone understood about this?"],
		"bn": ["আরও বলবে?", "তখন তোমার কেমন লেগেছিল?", "তারপর কী হলো?", "কী হলে একটু হালকা লাগবে?", "আমি শুনছি। বলতে থাকো।", "এই ব্যাপারে কেউ কী বুঝুক, তুমি চাও?"],
		"bl": ["Aro bolbe?", "Tokhon tomar kemon legechilo?", "Tarpor ki holo?", "Ki hole ektu halka lagbe?", "Ami shunchi. Bolte thako.", "Ei bepare keu ki bujhuk, tumi chao?"],
	},
	"short": {
		"en": ["Take your time. I'm not going anywhere.", "Even a few words are enough. I'm here.", "You can tell me as much or as little as you want."],
		"bn": ["সময় নাও। আমি কোথাও যাচ্ছি না।", "অল্প কথাও যথেষ্ট। আমি আছি।", "যতটুকু ইচ্ছা, ততটুকুই বলো।"],
		"bl": ["Shomoy nao. Ami kothao jacchi na.", "Olpo kothao jotheshto. Ami achi.", "Jototuku iccha, tototukui bolo."],
	},
	"long": {
		"en": ["Thank you for telling me all of that. That's a lot to hold, and you're holding it.", "I read every word. You've been so strong.", "That's so much, {name}. Let's take one slow breath before we go on."],
		"bn": ["এতটা বলার জন্য ধন্যবাদ। অনেক কিছু, আর তুমি সবটা সামলাচ্ছ।", "প্রতিটা কথা পড়েছি। তুমি অনেক শক্ত ছিলে।", "অনেক কিছু, {name}। এগোনোর আগে একটা ধীর শ্বাস নিই।"],
		"bl": ["Etota bolar jonno dhonnobad. Onek kichu, ar tumi shobta shamlaccho.", "Protita kotha porechi. Tumi onek shokto chile.", "Onek kichu, {name}. Egonor age ekta dhir shash nii."],
	},
	"breathe_offer": {
		"en": ["Would you like to breathe with me for a minute? It can help.", "Let's pause together. One slow breath with me?"],
		"bn": ["এক মিনিট আমার সাথে শ্বাস নেবে? ভালো লাগবে।", "চলো একটু থামি। আমার সাথে একটা ধীর শ্বাস?"],
		"bl": ["Ek minute amar shathe shash nebe? Bhalo lagbe.", "Cholo ektu thami. Amar shathe ekta dhir shash?"],
	},
	"close": {
		"en": ["Thank you for talking with me, {name}. I'll always be here when you need me.", "You did something brave today - you opened your heart. I'm proud of you."],
		"bn": ["আমার সাথে কথা বলার জন্য ধন্যবাদ, {name}। যখনই দরকার, আমি আছি।", "আজ তুমি সাহসের কাজ করেছ, মন খুলে কথা বলেছ। তোমাকে নিয়ে গর্ব হয়।"],
		"bl": ["Amar shathe kotha bolar jonno dhonnobad, {name}. Jokhoni dorkar, ami achi.", "Aj tumi shahosher kaj korecho, mon khule kotha bolecho. Tomake niye gorbo hoy."],
	},
	"thanks": {
		"en": ["Always, {name}. Thank you for staying with me.", "You're welcome. I'm here whenever you need me."],
		"bn": ["সবসময়, {name}। আমার সাথে থাকার জন্য ধন্যবাদ।", "যখনই দরকার, আমি আছি।"],
		"bl": ["Shobshomoy, {name}. Amar shathe thakar jonno dhonnobad.", "Jokhoni dorkar, ami achi."],
	},
	"greet": {
		"en": ["Hi {name}! I'm so glad you're here.", "Hello, {name}. How is your heart today?"],
		"bn": ["হ্যালো {name}! তুমি এসেছ, খুব ভালো লাগছে।", "হ্যালো {name}। আজ মনটা কেমন?"],
		"bl": ["Hello {name}! Tumi esho, khub bhalo lagche.", "Hello {name}. Aj mon ta kemon?"],
	},
	"crisis": {
		"en": ["{name}, I'm really glad you told me. Your life matters so much. Please talk to someone you trust right now. If you might be in danger, call your local emergency number (999 in Bangladesh, 112 in India). You are not alone."],
		"bn": ["{name}, আমাকে বলার জন্য ধন্যবাদ। তোমার জীবন অনেক মূল্যবান। এখনই বিশ্বাসের কারো সাথে কথা বলো। বিপদের আশঙ্কা থাকলে জরুরি নম্বরে ফোন করো (বাংলাদেশে ৯৯৯, ভারতে ১১২)। তুমি একা নও।"],
		"bl": ["{name}, amake bolar jonno dhonnobad. Tomar jibon onek mullobaan. Ekhoni bishshasher karo shathe kotha bolo. Bipoder ashongka thakle joruri nombore phone koro (Bangladeshe 999, Bharote 112). Tumi eka nao."],
	},
}

const TOPIC_LINES := {
	"family": {
		"en": ["Family can hold so much love and so much weight at the same time."],
		"bn": ["পরিবারে একসাথে অনেক ভালোবাসা আর অনেক ভারও থাকে।"],
		"bl": ["Poribare ekshathe onek bhalobasha ar onek bhar-o thake."],
	},
	"work": {
		"en": ["Work can take so much from us. You deserve rest too."],
		"bn": ["কাজ আমাদের কাছ থেকে অনেক কিছু নেয়। তোমারও বিশ্রাম প্রাপ্য।"],
		"bl": ["Kaj amader kach theke onek kichu ney. Tomaro bishram prappo."],
	},
	"study": {
		"en": ["Studying is hard work. Your effort counts, even when results take time."],
		"bn": ["পড়াশোনা কঠিন কাজ। ফল আসতে সময় লাগলেও তোমার চেষ্টা গোনা হয়।"],
		"bl": ["Porashona kothin kaj. Fol ashte shomoy lagleo tomar chesta gona hoy."],
	},
	"friend": {
		"en": ["Friends mean a lot. It hurts when things feel distant, and it's lovely when they're close."],
		"bn": ["বন্ধুরা অনেক কিছু। দূরত্ব লাগলে কষ্ট হয়, কাছে থাকলে কী সুন্দর লাগে।"],
		"bl": ["Bondhura onek kichu. Durotto lagle koshto hoy, kache thakle ki shundor lage."],
	},
	"love": {
		"en": ["Love is one of the brightest lights we have. It can also make our hearts tender."],
		"bn": ["ভালোবাসা আমাদের সবচেয়ে উজ্জ্বল আলোর একটা। এটা মনকে নরমও করে দেয়।"],
		"bl": ["Bhalobasha amader shobcheye ujjol alor ekta. Eta mon ke noromo kore dey."],
	},
	"tired": {
		"en": ["You sound tired. Rest is not giving up - it's how light gathers itself again."],
		"bn": ["তোমাকে ক্লান্ত মনে হচ্ছে। বিশ্রাম মানে হার নয়, এভাবেই আলো আবার শক্তি জোগায়।"],
		"bl": ["Tomake klanto mone hocche. Bishram mane har noy, ebhabei alo abar shokti jogay."],
	},
	"alone": {
		"en": ["Feeling alone is so heavy. But right now, you're not alone - I'm here with you."],
		"bn": ["একা লাগা অনেক ভারী। কিন্তু এই মুহূর্তে তুমি একা নও, আমি আছি।"],
		"bl": ["Eka laga onek bhari. Kintu ei muhurte tumi eka nao, ami achi."],
	},
	"worry": {
		"en": ["Worry makes everything feel urgent. Let's slow down together - in for 4, out for 6."],
		"bn": ["দুশ্চিন্তা সবকিছুকে জরুরি মনে করায়। চলো ধীরে হই, ৪ গুনে শ্বাস নাও, ৬ গুনে ছাড়ো।"],
		"bl": ["Dushchinta shobkichu ke joruri mone koray. Cholo dhire hoi, 4 gune shash nao, 6 gune charo."],
	},
	"health": {
		"en": ["Your body has been working hard for you. Please be gentle with it, and with yourself."],
		"bn": ["তোমার শরীর তোমার জন্য অনেক খাটছে। ওর সাথে, আর নিজের সাথে কোমল থেকো।"],
		"bl": ["Tomar shorir tomar jonno onek khatche. Or shathe, ar nijer shathe komol theko."],
	},
	"money": {
		"en": ["Money worries can feel endless. You are more than any number - one step at a time."],
		"bn": ["টাকার চিন্তা যেন শেষ হয় না। তুমি কোনো সংখ্যার চেয়ে অনেক বেশি। একবারে এক পা।"],
		"bl": ["Takar chinta jeno shesh hoy na. Tumi kono shongkhar cheye onek beshi. Ekbare ek pa."],
	},
}

const CRISIS_WORDS := ["suicide", "kill myself", "end my life", "want to die", "self harm", "hurt myself", "morte chai", "mora jabo", "bachte chai na", "atmohotta", "আত্মহত্যা", "মরে যেতে", "মরতে চাই", "বাঁচতে চাই না", "নিজেকে শেষ"]
const THANK_WORDS := ["thank", "thanks", "dhonnobad", "ধন্যবাদ"]
const GREET_WORDS := ["hi", "hello", "hey", "salam", "assalamu", "kemon acho", "হ্যালো", "সালাম", "কেমন আছ"]
const LOW_WORDS := ["sad", "cry", "hurt", "depressed", "upset", "bad", "kharap", "koshto", "kosto", "dukkho", "kanna", "খারাপ", "কষ্ট", "দুঃখ", "কান্না"]
const HAPPY_WORDS := ["happy", "great", "good", "glad", "excited", "joy", "khushi", "valo", "bhalo", "anondo", "খুশি", "আনন্দ", "ভালো"]
const TOPICS := {
	"family": ["family", "mother", "father", "mom", "dad", "parents", "brother", "sister", "wife", "husband", "child", "baby", "ma ", "baba", "bhai", "bon", "bou", "পরিবার", "মা", "বাবা", "ভাই", "বোন", "বউ", "স্বামী", "সন্তান"],
	"work": ["work", "job", "office", "boss", "career", "kaj", "chakri", "office", "কাজ", "চাকরি", "অফিস", "বস"],
	"study": ["exam", "study", "school", "college", "university", "class", "result", "porashona", "pora", "porikkha", "পরীক্ষা", "পড়াশোনা", "স্কুল", "কলেজ", "ক্লাস", "রেজাল্ট"],
	"friend": ["friend", "friends", "bondhu", "বন্ধু"],
	"love": ["love", "relationship", "breakup", "partner", "bhalobasha", "prem", "ভালোবাসা", "প্রেম", "সম্পর্ক"],
	"tired": ["tired", "exhausted", "sleep", "drained", "klanto", "ghum", "ক্লান্ত", "ঘুম"],
	"alone": ["alone", "lonely", "nobody", "eka", "একা", "নিঃসঙ্গ"],
	"worry": ["worry", "worried", "anxious", "stress", "panic", "scared", "afraid", "fear", "tension", "chinta", "bhoy", "voy", "ভয়", "চিন্তা", "টেনশন", "দুশ্চিন্তা"],
	"health": ["sick", "ill", "pain", "health", "hospital", "doctor", "osukh", "betha", "অসুখ", "ব্যথা", "অসুস্থ", "ডাক্তার"],
	"money": ["money", "debt", "loan", "salary", "bill", "taka", "টাকা", "ঋণ", "বেতন"],
}

# ------------------------------------------------------------------ Quiet Together
const QUIET := {
	"en": ["I'm here with you.", "We don't have to hurry.", "Look... the light is getting closer.", "Every breath brings us nearer.", "We'll reach the light together.", "Thank you for staying with me."],
	"bn": ["আমি তোমার সাথে আছি।", "আমাদের তাড়াহুড়ো করার দরকার নেই।", "দেখো... আলোটা কাছে আসছে।", "প্রতিটা শ্বাস আমাদের আরও কাছে নিয়ে যায়।", "আমরা একসাথে আলোর কাছে পৌঁছাব।", "আমার সাথে থাকার জন্য ধন্যবাদ।"],
	"bl": ["Ami tomar shathe achi.", "Amader taratari korar dorkar nei.", "Dekho... alo ta kache ashche.", "Protita shash amader aro kache niye jay.", "Amra ekshathe alor kache pouchabo.", "Amar shathe thakar jonno dhonnobad."],
}

const LANTERN_DONE := {
	"en": ["Let it go. The sky will carry it.", "Your wish is flying with the stars now.", "Lighter already. Let it rise."],
	"bn": ["ছেড়ে দাও। আকাশ ওটা বয়ে নেবে।", "তোমার ইচ্ছা এখন তারাদের সাথে উড়ছে।", "এখনই হালকা লাগছে। উঠে যেতে দাও।"],
	"bl": ["Chere dao. Akash ota boye nebe.", "Tomar iccha ekhon tarader shathe urche.", "Ekhoni halka lagche. Uthe jete dao."],
}
