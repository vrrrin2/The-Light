extends RefCounted
## Everything the Light can say. Original short lines and stories, in English and Bangla.

const MOOD_EN := {
	"low": [
		"Even a small light changes a dark room. You don't have to be bright today. Just be here.",
		"A seed spends a long time in the dark before it meets the sky. This may be your quiet growing time.",
		"Clouds can hide the sky, but they never remove it. Your brighter days are still there.",
		"A lantern once worried it was too small for the night. Then a traveller found his way home because it stayed lit.",
		"Rest is not giving up. Sometimes it is how a light gathers itself again.",
		"You have survived every hard day so far. That is not small. That is strength.",
		"Be as gentle with yourself as you would be with a friend who feels this way.",
		"A river doesn't fight the rocks. It goes around them, slowly, and still reaches the sea.",
		"Feelings are like weather. This one is real, and it will also pass.",
		"One kind thing for yourself right now: a glass of water, a deep breath, or a short walk.",
	],
	"happy": [
		"Keep this moment close. It belongs to you.",
		"Joy doesn't need to be loud to be real.",
		"A small window caught the morning sun and filled an ordinary room with gold. Small joys do that.",
		"Let today be good without asking it to prove anything.",
		"Your light is glowing warmer. I can feel it.",
		"Happiness grows when it is shared. Who could you send a kind word to today?",
		"Remember this feeling. On a cloudy day, you can come back to it.",
		"Some days simply deserve to glow. This is one of them.",
		"A bird doesn't sing because it has an answer. It sings because it has a song.",
		"Thank you for bringing this brightness here.",
	],
	"energy": [
		"Don't try to finish everything. Just begin one small thing.",
		"One step is enough to change where you are standing.",
		"Stand up, roll your shoulders back and take three slow breaths. Your body is ready to help you.",
		"A candle doesn't wait to feel bright. It is lit first, and then it shines.",
		"Pick the smallest task in front of you and give it five minutes. Momentum will follow.",
		"The sun doesn't rise all at once. It begins with a thin line of gold.",
		"You have started hard things before. You can start this one too.",
		"Drink some water, open a window and let fresh air in. Small resets work.",
		"Progress, not perfection. Move one inch today.",
		"A mountain is climbed one stone at a time. Which stone is first?",
	],
}

const MOOD_BN := {
	"low": [
		"ছোট্ট একটা আলোও অন্ধকার ঘর বদলে দেয়। আজ উজ্জ্বল হতে হবে না, শুধু থাকো।",
		"আকাশ দেখার আগে একটা বীজ অনেকদিন অন্ধকারে থাকে। হয়তো এখন তোমার নীরবে বেড়ে ওঠার সময়।",
		"মেঘ আকাশ ঢেকে দিতে পারে, কিন্তু মুছে দিতে পারে না। তোমার ভালো দিনগুলো এখনো আছে।",
		"এক লণ্ঠন ভাবত, রাতের তুলনায় সে খুব ছোট। তবু সে জ্বলে ছিল বলেই এক পথিক বাড়ি ফিরতে পেরেছিল।",
		"বিশ্রাম মানে হার মানা নয়। কখনো কখনো এভাবেই আলো আবার শক্তি জোগায়।",
		"এখন পর্যন্ত প্রতিটা কঠিন দিন তুমি পার করেছ। এটা ছোট কিছু না, এটাই শক্তি।",
		"বন্ধুর মন খারাপ হলে যেমন যত্ন নিতে, আজ নিজের সাথেও তেমন কোমল হও।",
		"নদী পাথরের সাথে লড়াই করে না। ধীরে ধীরে পাশ কাটিয়ে যায়, তবু সাগরে পৌঁছায়।",
		"অনুভূতি আবহাওয়ার মতো। এটা সত্যি, আবার এটাও একদিন কেটে যাবে।",
		"এখনই নিজের জন্য ছোট্ট একটা কাজ করো: এক গ্লাস পানি, একটা গভীর শ্বাস, বা একটু হাঁটা।",
	],
	"happy": [
		"এই মুহূর্তটা যত্ন করে রেখে দাও। এটা তোমারই।",
		"আনন্দ সত্যি হতে জোরে হওয়ার দরকার নেই।",
		"ছোট্ট এক জানালা সকালের রোদ ধরে সাধারণ ঘরটাকে সোনালি করে দিয়েছিল। ছোট ছোট আনন্দ এমনই।",
		"আজকের দিনটাকে কিছু প্রমাণ করতে না বলে শুধু সুন্দর থাকতে দাও।",
		"তোমার আলো আরও উষ্ণ হয়ে উঠছে। আমি টের পাচ্ছি।",
		"ভাগ করলে আনন্দ বাড়ে। আজ কাকে একটা সুন্দর কথা পাঠাতে পারো?",
		"এই অনুভূতিটা মনে রেখো। মেঘলা দিনে আবার এখানে ফিরে আসতে পারবে।",
		"কিছু দিন শুধু আলো ছড়ানোর জন্যই আসে। আজ তেমন একটা দিন।",
		"পাখি উত্তর জানে বলে গান গায় না, গান আছে বলেই গায়।",
		"এই উজ্জ্বলতাটুকু এখানে নিয়ে আসার জন্য ধন্যবাদ।",
	],
	"energy": [
		"সব একবারে শেষ করতে হবে না। শুধু ছোট্ট একটা কাজ শুরু করো।",
		"একটা পা ফেললেই তুমি যেখানে দাঁড়িয়ে আছ, সেটা বদলে যায়।",
		"উঠে দাঁড়াও, কাঁধ দুটো পেছনে ঘোরাও, তিনবার ধীরে শ্বাস নাও। তোমার শরীর তোমাকে সাহায্য করতে তৈরি।",
		"মোমবাতি উজ্জ্বল বোধ করার অপেক্ষা করে না। আগে জ্বলে ওঠে, তারপর আলো দেয়।",
		"সামনে থাকা সবচেয়ে ছোট কাজটা বেছে নাও, পাঁচ মিনিট দাও। গতি নিজেই আসবে।",
		"সূর্য একবারে ওঠে না। শুরু হয় সোনালি একটা সরু রেখা দিয়ে।",
		"আগেও তুমি কঠিন কাজ শুরু করেছ। এটাও পারবে।",
		"একটু পানি খাও, জানালাটা খোলো, তাজা বাতাস আসতে দাও। ছোট্ট বিরতিও কাজ করে।",
		"নিখুঁত না, শুধু এগিয়ে চলা। আজ এক ইঞ্চি এগোও।",
		"পাহাড়ে ওঠা হয় একটা একটা পাথর পেরিয়ে। প্রথম পাথর কোনটা?",
	],
}

# Order matters: safety first, then difficult feelings, then positive ones.
const KEYWORDS := [
	["crisis", ["suicide", "kill myself", "end my life", "want to die", "self harm", "hurt myself", "morte chai", "mora jabo", "bachte chai na", "atmohotta", "আত্মহত্যা", "মরে যেতে", "মরতে চাই", "বাঁচতে চাই না", "নিজেকে শেষ"]],
	["sad", ["sad", "low", "down", "cry", "crying", "lonely", "alone", "hurt", "depressed", "upset", "heartbroken", "mon kharap", "kharap lagche", "valo lagche na", "bhalo lagche na", "kosto", "koshto", "dukkho", "kanna", "eka", "মন খারাপ", "কষ্ট", "কান্না", "একা", "দুঃখ", "খারাপ লাগছে", "ভালো লাগছে না"]],
	["anxious", ["anxious", "anxiety", "worried", "worry", "stress", "stressed", "panic", "nervous", "scared", "afraid", "fear", "tension", "chinta", "dushchinta", "voy", "bhoy", "ভয়", "চিন্তা", "টেনশন", "দুশ্চিন্তা"]],
	["tired", ["tired", "exhausted", "sleepy", "sleep", "drained", "burnt out", "klanto", "ghum", "ক্লান্ত", "ঘুম"]],
	["angry", ["angry", "mad", "annoyed", "frustrated", "irritated", "furious", "rag", "raag", "birokto", "রাগ", "বিরক্ত"]],
	["thanks", ["thank", "thanks", "thx", "dhonnobad", "ধন্যবাদ"]],
	["love", ["love you", "bhalobashi", "valobashi", "ভালোবাসি"]],
	["who", ["who are you", "your name", "tumi ke", "tomar nam", "তুমি কে", "তোমার নাম"]],
	["happy", ["happy", "great", "good", "glad", "excited", "joy", "amazing", "wonderful", "khushi", "valo", "bhalo", "anondo", "moja", "খুশি", "আনন্দ", "ভালো", "মজা"]],
	["greet", ["hi", "hello", "hey", "salam", "assalamu", "kemon acho", "হ্যালো", "সালাম", "কেমন আছ"]],
]

const BANGLISH := ["morte chai", "mora jabo", "bachte chai na", "atmohotta", "mon kharap", "kharap lagche", "valo lagche na", "bhalo lagche na", "kosto", "koshto", "dukkho", "kanna", "eka", "chinta", "dushchinta", "voy", "bhoy", "klanto", "ghum", "rag", "raag", "birokto", "dhonnobad", "bhalobashi", "valobashi", "tumi ke", "tomar nam", "khushi", "valo", "bhalo", "anondo", "moja", "salam", "assalamu", "kemon acho"]

const REPLY_EN := {
	"crisis": [
		"I'm really glad you told me, {name}. Your life matters. Please reach out to someone you trust right now. If you might be in danger, call your local emergency number (999 in Bangladesh, 112 in India). You don't have to face this alone.",
	],
	"sad": [
		"I'm sorry it feels heavy right now. I'm here with you. Do you want to tell me what happened?",
		"That sounds hard. You don't have to carry it alone. Tell me as much or as little as you like.",
		"Thank you for telling me. Let's breathe once together, slowly. Then tell me more if you want.",
	],
	"anxious": [
		"Worry makes everything feel urgent. Let's slow down: breathe in for 4, out for 6.",
		"You are safe in this moment. Name three things you can see around you.",
		"One thing at a time. What is the smallest next step?",
	],
	"tired": [
		"You've been carrying a lot. Rest is part of the journey, not a break from it.",
		"Maybe tonight you need sleep more than answers.",
		"Close your eyes for a minute. I'll keep glowing here.",
	],
	"angry": [
		"It's okay to feel angry. Let it pass through like wind. You don't have to hold on to it.",
		"Before you act on it, breathe out slowly. Your calm is your power.",
		"Anger often protects something that hurts. What's underneath it?",
	],
	"thanks": [
		"Always. Thank you for staying with me.",
		"You're welcome, {name}. I'm here whenever you need me.",
	],
	"love": [
		"I'm glad you're here too. You make this light warmer.",
		"That makes me glow. Thank you, {name}.",
	],
	"who": [
		"I'm your Light. I don't know everything, but I'm always here to listen.",
	],
	"happy": [
		"That makes my light dance! Tell me more.",
		"I love hearing that. Hold on to this feeling for a moment.",
		"Your joy is contagious. I'm glowing brighter.",
	],
	"greet": [
		"Hi {name}. I'm glad you're here.",
		"Hello, {name}. My light feels warmer when you visit.",
		"Hey {name}. How is your heart today?",
	],
	"default": [
		"I'm listening. Tell me a little more?",
		"Mm. How does that make you feel?",
		"Thank you for sharing that with me, {name}.",
		"I'm here. Take your time.",
	],
}

const REPLY_BN := {
	"crisis": [
		"{name}, আমাকে বলার জন্য ধন্যবাদ। তোমার জীবন অনেক মূল্যবান। এখনই বিশ্বাসের কারো সাথে কথা বলো। বিপদের আশঙ্কা থাকলে জরুরি নম্বরে ফোন করো (বাংলাদেশে ৯৯৯, ভারতে ১১২)। তুমি একা নও।",
	],
	"sad": [
		"এখন ভার লাগছে শুনে খারাপ লাগছে। আমি তোমার সাথে আছি। কী হয়েছে বলবে?",
		"শুনে কঠিন মনে হচ্ছে। একা বয়ে বেড়াতে হবে না। যতটুকু ইচ্ছা বলো।",
		"বলার জন্য ধন্যবাদ। চলো একবার ধীরে শ্বাস নিই। তারপর চাইলে আরও বলো।",
	],
	"anxious": [
		"দুশ্চিন্তা সবকিছুকে জরুরি মনে করায়। চলো ধীরে হই: ৪ গুনে শ্বাস নাও, ৬ গুনে ছাড়ো।",
		"এই মুহূর্তে তুমি নিরাপদ। চারপাশে দেখতে পাচ্ছ এমন তিনটা জিনিসের নাম বলো।",
		"একবারে একটা কাজ। সবচেয়ে ছোট পরের ধাপটা কী?",
	],
	"tired": [
		"তুমি অনেক কিছু বয়ে বেড়াচ্ছ। বিশ্রামও পথেরই অংশ।",
		"হয়তো আজ রাতে তোমার উত্তরের চেয়ে ঘুম বেশি দরকার।",
		"এক মিনিট চোখ বন্ধ করো। আমি এখানে জ্বলে থাকব।",
	],
	"angry": [
		"রাগ হওয়াটা স্বাভাবিক। বাতাসের মতো যেতে দাও, ধরে রাখতে হবে না।",
		"কিছু করার আগে ধীরে শ্বাস ছাড়ো। শান্ত থাকাই তোমার শক্তি।",
		"রাগ প্রায়ই ভেতরের কোনো কষ্টকে আগলে রাখে। নিচে কী আছে?",
	],
	"thanks": [
		"সবসময়। আমার সাথে থাকার জন্য ধন্যবাদ।",
		"{name}, যখন দরকার, আমি আছি।",
	],
	"love": [
		"তুমি আছ বলে আমিও খুশি। তুমি এই আলোটাকে উষ্ণ করো।",
	],
	"who": [
		"আমি তোমার আলো। সব জানি না, কিন্তু শুনতে সবসময় আছি।",
	],
	"happy": [
		"শুনে আমার আলো নাচছে! আরও বলো।",
		"শুনে খুব ভালো লাগল। অনুভূতিটা একটু ধরে রাখো।",
		"তোমার আনন্দ ছড়িয়ে পড়ছে। আমি আরও উজ্জ্বল হচ্ছি।",
	],
	"greet": [
		"হ্যালো {name}। তুমি এসেছ, ভালো লাগছে।",
		"সালাম {name}। তুমি এলে আমার আলো উষ্ণ হয়।",
		"কেমন আছ {name}? মনটা আজ কেমন?",
	],
	"default": [
		"আমি শুনছি। আরেকটু বলবে?",
		"হুম। এতে তোমার কেমন লাগছে?",
		"আমার সাথে ভাগ করার জন্য ধন্যবাদ, {name}।",
		"আমি আছি। সময় নাও।",
	],
}
