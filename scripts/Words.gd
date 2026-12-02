extends RefCounted
## Offline lines (used when there is no internet or the AI limit is reached). English and Bangla.

const MOOD_EN := {
	"low": [
		"Even a small light changes a dark room. You don't have to be bright today. Just be here.",
		"A seed spends a long time in the dark before it meets the sky. This may be your quiet growing time.",
		"Clouds can hide the sky, but they never remove it. Your brighter days are still there.",
		"A lantern once worried it was too small for the night. Then a traveller found his way home because it stayed lit.",
		"Rest is not giving up. Sometimes it is how a light gathers itself again.",
		"You have survived every hard day so far. That is not small. That is strength.",
		"Feelings are like weather. This one is real, and it will also pass.",
		"One kind thing for yourself right now: a glass of water, a deep breath, or a short walk.",
	],
	"happy": [
		"Keep this moment close. It belongs to you.",
		"Joy doesn't need to be loud to be real.",
		"A small window caught the morning sun and filled an ordinary room with gold. Small joys do that.",
		"Your light is glowing warmer. I can feel it.",
		"Happiness grows when it is shared. Who could you send a kind word to today?",
		"Remember this feeling. On a cloudy day, you can come back to it.",
		"A bird doesn't sing because it has an answer. It sings because it has a song.",
	],
	"energy": [
		"Don't try to finish everything. Just begin one small thing.",
		"One step is enough to change where you are standing.",
		"Stand up, roll your shoulders back and take three slow breaths. Your body is ready to help you.",
		"A candle doesn't wait to feel bright. It is lit first, and then it shines.",
		"Pick the smallest task in front of you and give it five minutes. Momentum will follow.",
		"The sun doesn't rise all at once. It begins with a thin line of gold.",
		"Progress, not perfection. Move one inch today.",
	],
}

const MOOD_BN := {
	"low": [
		"ছোট্ট একটা আলোও অন্ধকার ঘর বদলে দেয়। আজ উজ্জ্বল হতে হবে না, শুধু থাকো।",
		"আকাশ দেখার আগে একটা বীজ অনেকদিন অন্ধকারে থাকে। হয়তো এখন তোমার নীরবে বেড়ে ওঠার সময়।",
		"মেঘ আকাশ ঢেকে দিতে পারে, কিন্তু মুছে দিতে পারে না। তোমার ভালো দিনগুলো এখনো আছে।",
		"বিশ্রাম মানে হার মানা নয়। কখনো কখনো এভাবেই আলো আবার শক্তি জোগায়।",
		"এখন পর্যন্ত প্রতিটা কঠিন দিন তুমি পার করেছ। এটাই শক্তি।",
		"অনুভূতি আবহাওয়ার মতো। এটা সত্যি, আবার এটাও একদিন কেটে যাবে।",
	],
	"happy": [
		"এই মুহূর্তটা যত্ন করে রেখে দাও। এটা তোমারই।",
		"আনন্দ সত্যি হতে জোরে হওয়ার দরকার নেই।",
		"তোমার আলো আরও উষ্ণ হয়ে উঠছে। আমি টের পাচ্ছি।",
		"ভাগ করলে আনন্দ বাড়ে। আজ কাকে একটা সুন্দর কথা পাঠাতে পারো?",
		"পাখি উত্তর জানে বলে গান গায় না, গান আছে বলেই গায়।",
	],
	"energy": [
		"সব একবারে শেষ করতে হবে না। শুধু ছোট্ট একটা কাজ শুরু করো।",
		"একটা পা ফেললেই তুমি যেখানে দাঁড়িয়ে আছ, সেটা বদলে যায়।",
		"মোমবাতি উজ্জ্বল বোধ করার অপেক্ষা করে না। আগে জ্বলে ওঠে, তারপর আলো দেয়।",
		"সূর্য একবারে ওঠে না। শুরু হয় সোনালি একটা সরু রেখা দিয়ে।",
		"নিখুঁত না, শুধু এগিয়ে চলা। আজ এক ইঞ্চি এগোও।",
	],
}

const KEYWORDS := [
	["crisis", ["suicide", "kill myself", "end my life", "want to die", "self harm", "hurt myself", "morte chai", "mora jabo", "bachte chai na", "atmohotta", "আত্মহত্যা", "মরে যেতে", "মরতে চাই", "বাঁচতে চাই না", "নিজেকে শেষ"]],
	["sad", ["sad", "low", "down", "cry", "lonely", "alone", "hurt", "depressed", "upset", "mon kharap", "kharap lagche", "valo lagche na", "bhalo lagche na", "kosto", "koshto", "dukkho", "মন খারাপ", "কষ্ট", "কান্না", "একা", "দুঃখ", "খারাপ লাগছে"]],
	["anxious", ["anxious", "anxiety", "worried", "worry", "stress", "panic", "nervous", "scared", "afraid", "fear", "tension", "chinta", "bhoy", "ভয়", "চিন্তা", "টেনশন"]],
	["tired", ["tired", "exhausted", "sleepy", "drained", "klanto", "ক্লান্ত"]],
	["thanks", ["thank", "thanks", "dhonnobad", "ধন্যবাদ"]],
	["happy", ["happy", "great", "good", "glad", "excited", "joy", "khushi", "valo", "bhalo", "anondo", "খুশি", "আনন্দ", "ভালো"]],
	["greet", ["hi", "hello", "hey", "salam", "kemon acho", "হ্যালো", "সালাম", "কেমন আছ"]],
]

const BANGLISH := ["morte chai", "mora jabo", "bachte chai na", "atmohotta", "mon kharap", "kharap lagche", "valo lagche na", "bhalo lagche na", "kosto", "koshto", "dukkho", "chinta", "bhoy", "klanto", "dhonnobad", "khushi", "valo", "bhalo", "anondo", "salam", "kemon acho"]

const REPLY_EN := {
	"crisis": ["I'm really glad you told me, {name}. Your life matters. Please reach out to someone you trust right now. If you might be in danger, call your local emergency number (999 in Bangladesh, 112 in India). You don't have to face this alone."],
	"sad": ["I'm sorry it feels heavy right now. I'm here with you. Do you want to tell me what happened?", "That sounds hard. You don't have to carry it alone.", "Let's breathe once together, slowly. Then tell me more if you want."],
	"anxious": ["Worry makes everything feel urgent. Let's slow down: breathe in for 4, out for 6.", "You are safe in this moment. Name three things you can see around you.", "One thing at a time. What is the smallest next step?"],
	"tired": ["You've been carrying a lot. Rest is part of the journey.", "Close your eyes for a minute. I'll keep glowing here."],
	"thanks": ["Always. Thank you for staying with me.", "You're welcome, {name}. I'm here whenever you need me."],
	"happy": ["That makes my light dance! Tell me more.", "I love hearing that. Hold on to this feeling for a moment."],
	"greet": ["Hi {name}. I'm glad you're here.", "Hello, {name}. How is your heart today?"],
	"default": ["I'm listening. Tell me a little more?", "Thank you for sharing that with me, {name}.", "I'm here. Take your time."],
}

const REPLY_BN := {
	"crisis": ["{name}, আমাকে বলার জন্য ধন্যবাদ। তোমার জীবন অনেক মূল্যবান। এখনই বিশ্বাসের কারো সাথে কথা বলো। বিপদের আশঙ্কা থাকলে জরুরি নম্বরে ফোন করো (বাংলাদেশে ৯৯৯, ভারতে ১১২)। তুমি একা নও।"],
	"sad": ["এখন ভার লাগছে শুনে খারাপ লাগছে। আমি তোমার সাথে আছি। কী হয়েছে বলবে?", "চলো একবার ধীরে শ্বাস নিই। তারপর চাইলে আরও বলো।"],
	"anxious": ["চলো ধীরে হই: ৪ গুনে শ্বাস নাও, ৬ গুনে ছাড়ো।", "এই মুহূর্তে তুমি নিরাপদ। একবারে একটা কাজ।"],
	"tired": ["তুমি অনেক কিছু বয়ে বেড়াচ্ছ। বিশ্রামও পথেরই অংশ।", "এক মিনিট চোখ বন্ধ করো। আমি এখানে জ্বলে থাকব।"],
	"thanks": ["সবসময়। আমার সাথে থাকার জন্য ধন্যবাদ।"],
	"happy": ["শুনে আমার আলো নাচছে! আরও বলো।", "শুনে খুব ভালো লাগল। অনুভূতিটা একটু ধরে রাখো।"],
	"greet": ["হ্যালো {name}। তুমি এসেছ, ভালো লাগছে।", "কেমন আছ {name}? মনটা আজ কেমন?"],
	"default": ["আমি শুনছি। আরেকটু বলবে?", "আমার সাথে ভাগ করার জন্য ধন্যবাদ, {name}।", "আমি আছি। সময় নাও।"],
}
