// Original beginner Mandarin content written for FluentMe. Word lists are
// common beginner vocabulary; they are not presented as an official HSK list.
import '../models.dart';
import 'english_content.dart';
import 'practice.dart';

const chineseWords = [
  WordCard('你好', 'hello', '', pinyin: 'nǐ hǎo'),
  WordCard('谢谢', 'thank you', '', pinyin: 'xièxie'),
  WordCard('再见', 'goodbye', '', pinyin: 'zàijiàn'),
  WordCard('我', 'I; me', '', pinyin: 'wǒ'),
  WordCard('你', 'you', '', pinyin: 'nǐ'),
  WordCard('他', 'he; him', '', pinyin: 'tā'),
  WordCard('她', 'she; her', '', pinyin: 'tā'),
  WordCard('我们', 'we; us', '', pinyin: 'wǒmen'),
  WordCard('是', 'to be', '', pinyin: 'shì'),
  WordCard('不', 'not; no', '', pinyin: 'bù'),
  WordCard('好', 'good; well', '', pinyin: 'hǎo'),
  WordCard('人', 'person', '', pinyin: 'rén'),
  WordCard('中国', 'China', '', pinyin: 'Zhōngguó'),
  WordCard('学生', 'student', '', pinyin: 'xuésheng'),
  WordCard('老师', 'teacher', '', pinyin: 'lǎoshī'),
  WordCard('朋友', 'friend', '', pinyin: 'péngyou'),
  WordCard('家', 'home; family', '', pinyin: 'jiā'),
  WordCard('爸爸', 'dad', '', pinyin: 'bàba'),
  WordCard('妈妈', 'mum', '', pinyin: 'māma'),
  WordCard('吃', 'to eat', '', pinyin: 'chī'),
  WordCard('喝', 'to drink', '', pinyin: 'hē'),
  WordCard('水', 'water', '', pinyin: 'shuǐ'),
  WordCard('茶', 'tea', '', pinyin: 'chá'),
  WordCard('米饭', 'cooked rice', '', pinyin: 'mǐfàn'),
  WordCard('看', 'to look; to watch', '', pinyin: 'kàn'),
  WordCard('听', 'to listen', '', pinyin: 'tīng'),
  WordCard('说', 'to speak; to say', '', pinyin: 'shuō'),
  WordCard('读', 'to read', '', pinyin: 'dú'),
  WordCard('写', 'to write', '', pinyin: 'xiě'),
  WordCard('学习', 'to study', '', pinyin: 'xuéxí'),
  WordCard('工作', 'work; to work', '', pinyin: 'gōngzuò'),
  WordCard('去', 'to go', '', pinyin: 'qù'),
  WordCard('来', 'to come', '', pinyin: 'lái'),
  WordCard('买', 'to buy', '', pinyin: 'mǎi'),
  WordCard('多少', 'how many; how much', '', pinyin: 'duōshao'),
  WordCard('钱', 'money', '', pinyin: 'qián'),
  WordCard('一', 'one', '', pinyin: 'yī'),
  WordCard('二', 'two', '', pinyin: 'èr'),
  WordCard('三', 'three', '', pinyin: 'sān'),
  WordCard('四', 'four', '', pinyin: 'sì'),
  WordCard('五', 'five', '', pinyin: 'wǔ'),
  WordCard('六', 'six', '', pinyin: 'liù'),
  WordCard('七', 'seven', '', pinyin: 'qī'),
  WordCard('八', 'eight', '', pinyin: 'bā'),
  WordCard('九', 'nine', '', pinyin: 'jiǔ'),
  WordCard('十', 'ten', '', pinyin: 'shí'),
  WordCard('今天', 'today', '', pinyin: 'jīntiān'),
  WordCard('明天', 'tomorrow', '', pinyin: 'míngtiān'),
  WordCard('昨天', 'yesterday', '', pinyin: 'zuótiān'),
  WordCard('大', 'big', '', pinyin: 'dà'),
  WordCard('小', 'small', '', pinyin: 'xiǎo'),
  WordCard('喜欢', 'to like', '', pinyin: 'xǐhuan'),
  WordCard('想', 'to want; to think', '', pinyin: 'xiǎng'),
  WordCard('在', 'at; in; to be (somewhere)', '', pinyin: 'zài'),
  WordCard('有', 'to have; there is', '', pinyin: 'yǒu'),
  WordCard('没有', "not have; there isn't", '', pinyin: 'méiyǒu'),
  WordCard('什么', 'what', '', pinyin: 'shénme'),
  WordCard('哪儿', 'where', '', pinyin: 'nǎr'),
  WordCard('名字', 'name', '', pinyin: 'míngzi'),
  WordCard('叫', 'to be called', '', pinyin: 'jiào'),
  WordCard('医生', 'doctor', '', pinyin: 'yīshēng'),
  WordCard('飞机', 'aeroplane', '', pinyin: 'fēijī'),
  WordCard('出租车', 'taxi', '', pinyin: 'chūzūchē'),
  WordCard('饭店', 'restaurant; hotel', '', pinyin: 'fàndiàn'),
];

/// Characters with bundled stroke data (assets/hanzi/hanzi.json).
const hanziInfo = {
  '人': ('rén', 'person'), '口': ('kǒu', 'mouth'), '大': ('dà', 'big'), '小': ('xiǎo', 'small'),
  '中': ('zhōng', 'middle'), '国': ('guó', 'country'), '我': ('wǒ', 'I; me'), '你': ('nǐ', 'you'),
  '好': ('hǎo', 'good'), '学': ('xué', 'to study'), '生': ('shēng', 'to be born; life'), '水': ('shuǐ', 'water'),
  '火': ('huǒ', 'fire'), '山': ('shān', 'mountain'), '日': ('rì', 'sun; day'), '月': ('yuè', 'moon; month'),
  '一': ('yī', 'one'), '二': ('èr', 'two'), '三': ('sān', 'three'), '天': ('tiān', 'sky; day'),
  '吃': ('chī', 'to eat'), '喝': ('hē', 'to drink'), '家': ('jiā', 'home; family'), '爱': ('ài', 'love'),
  '四': ('sì', 'four'), '五': ('wǔ', 'five'), '六': ('liù', 'six'), '七': ('qī', 'seven'), '八': ('bā', 'eight'),
  '九': ('jiǔ', 'nine'), '十': ('shí', 'ten'), '百': ('bǎi', 'hundred'), '年': ('nián', 'year'), '号': ('hào', 'date; number'),
  '星': ('xīng', 'star'), '期': ('qī', 'period'), '今': ('jīn', 'now; today'), '明': ('míng', 'bright; next'), '点': ('diǎn', "o'clock; dot"),
  '分': ('fēn', 'minute'), '半': ('bàn', 'half'), '岁': ('suì', 'years old'), '是': ('shì', 'to be'), '的': ('de', "possessive 's"),
  '不': ('bù', 'not'), '他': ('tā', 'he'), '她': ('tā', 'she'), '们': ('men', 'plural suffix'), '爸': ('bà', 'dad'),
  '妈': ('mā', 'mum'), '子': ('zǐ', 'child'), '女': ('nǚ', 'woman'), '男': ('nán', 'man'), '很': ('hěn', 'very'),
  '多': ('duō', 'many'), '少': ('shǎo', 'few'), '买': ('mǎi', 'to buy'), '钱': ('qián', 'money'), '块': ('kuài', 'yuan (spoken)'),
  '车': ('chē', 'vehicle'), '饭': ('fàn', 'rice; meal'), '茶': ('chá', 'tea'), '书': ('shū', 'book'), '看': ('kàn', 'to look; read'),
  '听': ('tīng', 'to listen'), '说': ('shuō', 'to speak'), '什': ('shén', 'what (in 什么)'), '么': ('me', 'suffix (in 什么)'), '哪': ('nǎ', 'which'),
  '谁': ('shéi', 'who'), '几': ('jǐ', 'how many'), '在': ('zài', 'at; in'), '有': ('yǒu', 'to have'), '没': ('méi', 'not (have)'),
  '吗': ('ma', 'question particle'), '呢': ('ne', 'particle: and you?'), '了': ('le', 'completed action'), '来': ('lái', 'to come'), '去': ('qù', 'to go'),
  '上': ('shàng', 'up; on'), '下': ('xià', 'down; under'), '叫': ('jiào', 'to be called'), '名': ('míng', 'name'), '字': ('zì', 'character; word'),
  '姓': ('xìng', 'surname'), '王': ('wáng', 'king; Wang'), '会': ('huì', 'can; meeting'), '汉': ('hàn', 'Chinese (Han)'), '语': ('yǔ', 'language'),
  '工': ('gōng', 'work'), '作': ('zuò', 'to do'), '米': ('mǐ', 'rice; metre'), '菜': ('cài', 'dish; vegetable'), '喜': ('xǐ', 'to like'),
  '欢': ('huān', 'happy'), '左': ('zuǒ', 'left'), '右': ('yòu', 'right'), '前': ('qián', 'front'), '后': ('hòu', 'behind'),
};

/// Each set: the same syllable in tones 1–4.
const toneSets = [
  [('妈', 'mā'), ('麻', 'má'), ('马', 'mǎ'), ('骂', 'mà')],
  [('汤', 'tāng'), ('糖', 'táng'), ('躺', 'tǎng'), ('烫', 'tàng')],
  [('八', 'bā'), ('拔', 'bá'), ('把', 'bǎ'), ('爸', 'bà')],
  [('衣', 'yī'), ('姨', 'yí'), ('椅', 'yǐ'), ('意', 'yì')],
  [('书', 'shū'), ('熟', 'shú'), ('鼠', 'shǔ'), ('树', 'shù')],
];

const pinyinInitials = [
  ('b', '八', 'bā'), ('p', '怕', 'pà'), ('m', '妈', 'mā'), ('f', '飞', 'fēi'), ('d', '大', 'dà'),
  ('t', '他', 'tā'), ('n', '你', 'nǐ'), ('l', '来', 'lái'), ('g', '哥', 'gē'), ('k', '看', 'kàn'),
  ('h', '好', 'hǎo'), ('j', '家', 'jiā'), ('q', '七', 'qī'), ('x', '学', 'xué'), ('zh', '中', 'zhōng'),
  ('ch', '吃', 'chī'), ('sh', '是', 'shì'), ('r', '人', 'rén'), ('z', '再', 'zài'), ('c', '菜', 'cài'),
  ('s', '三', 'sān'), ('y', '一', 'yī'), ('w', '我', 'wǒ'),
];

const pinyinFinals = [
  ('a', '八', 'bā'), ('o', '我', 'wǒ'), ('e', '喝', 'hē'), ('i', '一', 'yī'), ('u', '五', 'wǔ'),
  ('ü', '女', 'nǚ'), ('ai', '爱', 'ài'), ('ei', '飞', 'fēi'), ('ao', '好', 'hǎo'), ('ou', '口', 'kǒu'),
  ('an', '三', 'sān'), ('en', '人', 'rén'), ('ang', '忙', 'máng'), ('eng', '冷', 'lěng'), ('ong', '中', 'zhōng'),
  ('ia', '家', 'jiā'), ('ie', '谢', 'xiè'), ('iao', '小', 'xiǎo'), ('iu', '六', 'liù'), ('ian', '天', 'tiān'),
  ('in', '您', 'nín'), ('iang', '想', 'xiǎng'), ('ing', '听', 'tīng'), ('ua', '花', 'huā'), ('uo', '多', 'duō'),
  ('uai', '快', 'kuài'), ('ui', '水', 'shuǐ'), ('uan', '关', 'guān'), ('un', '春', 'chūn'), ('uang', '黄', 'huáng'),
  ('üe', '学', 'xué'), ('üan', '远', 'yuǎn'), ('ün', '云', 'yún'),
];

const chineseReadingSets = [
  PracticeSet(
    lang: Lang.zh,
    skill: 'reading',
    title: 'Introducing myself · 自我介绍',
    lines: [
      DialogueLine('A', '你好！我叫李明。', pinyin: 'Nǐ hǎo! Wǒ jiào Lǐ Míng.', english: 'Hello! My name is Li Ming.'),
      DialogueLine('A', '我是中国人。', pinyin: 'Wǒ shì Zhōngguó rén.', english: 'I am Chinese.'),
      DialogueLine('A', '我是学生。', pinyin: 'Wǒ shì xuésheng.', english: 'I am a student.'),
      DialogueLine('A', '我家有四个人：爸爸、妈妈、姐姐和我。', pinyin: 'Wǒ jiā yǒu sì gè rén: bàba, māma, jiějie hé wǒ.', english: 'There are four people in my family: dad, mum, my older sister and me.'),
      DialogueLine('A', '我喜欢喝茶。', pinyin: 'Wǒ xǐhuan hē chá.', english: 'I like drinking tea.'),
    ],
    questions: [
      Question("What is Li Ming's job?", ['Teacher', 'Student', 'Doctor'], 1, '我是学生 (wǒ shì xuésheng) means "I am a student".'),
      Question('How many people are in his family?', ['Three', 'Four', 'Five'], 1, '四个人 (sì gè rén) means "four people".'),
      Question('What does he like to drink?', ['Water', 'Coffee', 'Tea'], 2, '喝茶 (hē chá) means "drink tea".'),
    ],
  ),
];

const chineseListeningSets = [
  PracticeSet(
    lang: Lang.zh,
    skill: 'listening',
    title: 'Buying fruit · 买水果',
    lines: [
      DialogueLine('A', '你好！苹果多少钱？', pinyin: 'Nǐ hǎo! Píngguǒ duōshao qián?', english: 'Hello! How much are the apples?'),
      DialogueLine('B', '一斤五块。', pinyin: 'Yì jīn wǔ kuài.', english: 'Five yuan per jin.'),
      DialogueLine('A', '我要两斤。', pinyin: 'Wǒ yào liǎng jīn.', english: 'I want two jin.'),
      DialogueLine('B', '好的，十块钱。', pinyin: 'Hǎo de, shí kuài qián.', english: 'OK, that is ten yuan.'),
      DialogueLine('A', '谢谢！', pinyin: 'Xièxie!', english: 'Thank you!'),
      DialogueLine('B', '不客气，再见！', pinyin: 'Bú kèqi, zàijiàn!', english: "You're welcome. Goodbye!"),
    ],
    questions: [
      Question('What does the customer buy?', ['Apples', 'Tea', 'Rice'], 0, '苹果 (píngguǒ) means "apple".'),
      Question('How much do they cost per jin?', ['Two yuan', 'Five yuan', 'Ten yuan'], 1, '一斤五块 (yì jīn wǔ kuài): five yuan per jin.'),
      Question('How much does the customer pay in total?', ['Five yuan', 'Seven yuan', 'Ten yuan'], 2, 'Two jin at five yuan each: 十块钱 (shí kuài qián), ten yuan.'),
    ],
  ),
];

const chineseGrammarSet = PracticeSet(
  lang: Lang.zh,
  skill: 'grammar',
  title: 'Beginner sentence patterns',
  questions: [
    Question('我____学生。(Wǒ ____ xuésheng.) "I am a student."', ['是 (shì)', '有 (yǒu)', '在 (zài)'], 0, '是 links two nouns: A 是 B.'),
    Question('你是中国人____？(Nǐ shì Zhōngguó rén ____?) "Are you Chinese?"', ['吗 (ma)', '的 (de)', '了 (le)'], 0, 'Add 吗 to the end of a statement to make a yes/no question.'),
    Question('我____喜欢喝咖啡。(Wǒ ____ xǐhuan hē kāfēi.) "I don\'t like drinking coffee."', ['不 (bù)', '没 (méi)', '也 (yě)'], 0, '不 negates habits, preferences and the present.'),
    Question('我昨天____去学校。(Wǒ zuótiān ____ qù xuéxiào.) "I didn\'t go to school yesterday."', ['不 (bù)', '没 (méi)', '很 (hěn)'], 1, '没 negates completed past actions.'),
    Question('我有三____朋友。(Wǒ yǒu sān ____ péngyou.) "I have three friends."', ['个 (gè)', '本 (běn)', '杯 (bēi)'], 0, '个 is the general measure word for people and many things.'),
    Question('这是我____书。(Zhè shì wǒ ____ shū.) "This is my book."', ['的 (de)', '吗 (ma)', '和 (hé)'], 0, '的 shows possession: 我的 = my.'),
  ],
);

const chineseScenarios = [
  Scenario('Free conversation', 'Simple chat in beginner Mandarin.'),
  Scenario('Introducing yourself', 'Say your name, where you are from and what you do.'),
  Scenario('Ordering food', 'Order dishes and drinks at a restaurant.'),
  Scenario('Shopping', 'Ask prices and buy things at a market.'),
  Scenario('Taxi and directions', 'Tell a taxi driver where to go and ask for directions.'),
  Scenario('Hotel', 'Check in at a hotel.'),
  Scenario('Family', 'Talk about your family members.'),
  Scenario('Work', 'Meet a new colleague at work.'),
];
