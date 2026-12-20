// FluentMe Chinese beginner course: five stages from zero.
//
// Written for FluentMe learners. Vocabulary is common beginner Mandarin; it is
// not presented as the official HSK word list. Audio comes from the phone's
// Mandarin text-to-speech voice, not from recordings of native speakers.

enum BlockKind { text, items, dialogue, quiz, link, rules }

class ZhItem {
  const ZhItem(this.hanzi, this.pinyin, this.meaning, [this.note = '']);
  final String hanzi;
  final String pinyin;
  final String meaning;
  final String note;
}

class DLine {
  const DLine(this.speaker, this.hanzi, this.pinyin, this.english);
  final String speaker;
  final String hanzi;
  final String pinyin;
  final String english;
}

class CQ {
  const CQ(this.q, this.options, this.answer, [this.explanation = '']);
  final String q;
  final List<String> options;
  final int answer;
  final String explanation;
  Map<String, dynamic> toMap() => {'q': q, 'options': options, 'answer': answer, 'explanation': explanation};
}

class CourseBlock {
  const CourseBlock.text(this.title, this.text)
      : kind = BlockKind.text,
        items = const [],
        lines = const [],
        quiz = const [],
        rules = const [],
        route = '';
  const CourseBlock.items(this.title, this.items, {this.text = ''})
      : kind = BlockKind.items,
        lines = const [],
        quiz = const [],
        rules = const [],
        route = '';
  const CourseBlock.dialogue(this.title, this.lines, {this.text = ''})
      : kind = BlockKind.dialogue,
        items = const [],
        quiz = const [],
        rules = const [],
        route = '';
  const CourseBlock.quiz(this.quiz)
      : kind = BlockKind.quiz,
        title = 'Check yourself',
        text = '',
        items = const [],
        lines = const [],
        rules = const [],
        route = '';
  const CourseBlock.link(this.title, this.route, {this.text = ''})
      : kind = BlockKind.link,
        items = const [],
        lines = const [],
        quiz = const [],
        rules = const [];
  const CourseBlock.rules(this.title, this.rules, {this.text = ''})
      : kind = BlockKind.rules,
        items = const [],
        lines = const [],
        quiz = const [],
        route = '';

  final BlockKind kind;
  final String title;
  final String text;
  final List<ZhItem> items;
  final List<DLine> lines;
  final List<CQ> quiz;

  /// (rule, example) pairs.
  final List<(String, String)> rules;
  final String route;
}

class CourseLesson {
  const CourseLesson(this.id, this.title, this.summary, this.blocks, {this.minutes = 10});
  final String id;
  final String title;
  final String summary;
  final List<CourseBlock> blocks;
  final int minutes;
}

class CourseStage {
  const CourseStage(this.number, this.title, this.level, this.topics, this.lessons);
  final int number;
  final String title;
  final String level;
  final List<String> topics;
  final List<CourseLesson> lessons;
}

CourseLesson? lessonById(String id) {
  for (final s in chineseCourse) {
    for (final l in s.lessons) {
      if (l.id == id) return l;
    }
  }
  return null;
}

const chineseCourse = [
  // =====================================================================
  CourseStage(1, 'Chinese Pronunciation & Pinyin', 'Beginner · Foundation', [
    'Pinyin alphabet and sounds',
    'Four tones and neutral tone',
    'Listening and pronunciation',
    'Basic greetings and introductions',
  ], [
    CourseLesson('s1-pinyin', 'What is Pinyin?', 'How Chinese sounds are written with the Latin alphabet.', [
      CourseBlock.text('Pinyin',
          'Chinese characters do not show how to pronounce a word. Pinyin is the official system for writing Mandarin sounds with Latin letters, '
          'so you can read and say words before you know the characters.\n\n'
          'Every syllable has three parts:\n• an initial (the starting consonant), for example m\n• a final (the vowel part), for example a\n• a tone (the pitch), for example ā\n\n'
          'Together: m + a + first tone = mā (妈, mum).'),
      CourseBlock.items('Easy initials (similar to English)', [
        ZhItem('八', 'bā', 'eight', 'b: like "b" in "boy", but softer'),
        ZhItem('怕', 'pà', 'to fear', 'p: like "p" with a strong puff of air'),
        ZhItem('妈', 'mā', 'mum', 'm: as in "mum"'),
        ZhItem('飞', 'fēi', 'to fly', 'f: as in "fan"'),
        ZhItem('大', 'dà', 'big', 'd: softer than English "d"'),
        ZhItem('他', 'tā', 'he', 't: with a puff of air'),
        ZhItem('你', 'nǐ', 'you', 'n: as in "no"'),
        ZhItem('来', 'lái', 'to come', 'l: as in "love"'),
        ZhItem('哥', 'gē', 'older brother', 'g: like "g" in "go", unaspirated'),
        ZhItem('看', 'kàn', 'to look', 'k: with a puff of air'),
        ZhItem('好', 'hǎo', 'good', 'h: rougher, from the back of the throat'),
      ]),
      CourseBlock.items('Initials that are new for English speakers', [
        ZhItem('家', 'jiā', 'home', 'j: like "j" in "jeep", tongue flat behind the lower teeth'),
        ZhItem('七', 'qī', 'seven', 'q: like "ch" in "cheese", with a smile and a puff of air'),
        ZhItem('学', 'xué', 'to study', 'x: like "sh" in "sheep", but with a smile'),
        ZhItem('中', 'zhōng', 'middle', 'zh: like "j" in "jug", tongue curled back'),
        ZhItem('吃', 'chī', 'to eat', 'ch: like "ch" in "church", tongue curled back'),
        ZhItem('是', 'shì', 'to be', 'sh: like "sh" in "shirt", tongue curled back'),
        ZhItem('人', 'rén', 'person', 'r: between "r" in "run" and "s" in "pleasure"'),
        ZhItem('再', 'zài', 'again', 'z: like "ds" in "beds"'),
        ZhItem('菜', 'cài', 'dish', 'c: like "ts" in "cats", with a puff of air'),
        ZhItem('三', 'sān', 'three', 's: as in "sun"'),
      ]),
      CourseBlock.link('Hear every initial and final', '/chinese/basics', text: 'Open the Pinyin chart and tap each sound.'),
      CourseBlock.quiz([
        CQ('Which part of "mā" shows the tone?', ['m', 'a', 'the mark above a'], 2, 'The tone mark sits on the vowel.'),
        CQ('"q" in pinyin sounds closest to…', ['English "k"', '"ch" in "cheese"', '"q" in "queen"'], 1),
        CQ('Which initial is made with the tongue curled back?', ['j', 'zh', 'z'], 1, 'zh, ch, sh and r are "retroflex": the tongue curls back.'),
      ]),
    ], minutes: 12),
    CourseLesson('s1-finals', 'Pinyin Finals (Vowels)', 'The vowel sounds that end each syllable.', [
      CourseBlock.text('Simple finals',
          'There are six simple vowels: a, o, e, i, u, ü.\n'
          '• a: open, as in "father"\n• o: rounded, as in "or"\n• e: like the "u" in "fur" without the r\n'
          '• i: as in "see"\n• u: as in "food"\n• ü: say "ee" and round your lips (French "u")\n\n'
          'Tip: after j, q, x and y, ü is written as u (ju, qu, xu, yu) but still sounds like ü.'),
      CourseBlock.items('Finals in real words', [
        ZhItem('八', 'bā', 'eight', 'a'),
        ZhItem('我', 'wǒ', 'I', 'o'),
        ZhItem('喝', 'hē', 'to drink', 'e'),
        ZhItem('一', 'yī', 'one', 'i'),
        ZhItem('五', 'wǔ', 'five', 'u'),
        ZhItem('女', 'nǚ', 'woman', 'ü'),
        ZhItem('爱', 'ài', 'love', 'ai: as in "eye"'),
        ZhItem('飞', 'fēi', 'to fly', 'ei: as in "day"'),
        ZhItem('好', 'hǎo', 'good', 'ao: as in "now"'),
        ZhItem('口', 'kǒu', 'mouth', 'ou: as in "go"'),
        ZhItem('三', 'sān', 'three', 'an'),
        ZhItem('人', 'rén', 'person', 'en'),
        ZhItem('忙', 'máng', 'busy', 'ang'),
        ZhItem('冷', 'lěng', 'cold', 'eng'),
        ZhItem('中', 'zhōng', 'middle', 'ong'),
        ZhItem('谢', 'xiè', 'to thank', 'ie: "yeh"'),
        ZhItem('小', 'xiǎo', 'small', 'iao: "yow"'),
        ZhItem('六', 'liù', 'six', 'iu: "yoe"'),
        ZhItem('天', 'tiān', 'sky; day', 'ian: "yen"'),
        ZhItem('听', 'tīng', 'to listen', 'ing'),
        ZhItem('多', 'duō', 'many', 'uo: "wo"'),
        ZhItem('水', 'shuǐ', 'water', 'ui: "way"'),
      ]),
      CourseBlock.quiz([
        CQ('How do you say ü?', ['Like "oo" in "food"', 'Say "ee" with rounded lips', 'Like "u" in "cup"'], 1),
        CQ('In "qu" (去 qù), the u sounds like…', ['u', 'ü', 'o'], 1, 'After j, q, x and y, u is really ü.'),
        CQ('"ao" in 好 hǎo sounds like…', ['"ow" in "now"', '"oo" in "too"', '"a" in "cat"'], 0),
      ]),
    ]),
    CourseLesson('s1-tones', 'The Four Tones and the Neutral Tone', 'Pitch changes meaning in Mandarin.', [
      CourseBlock.rules('The tones', [
        ('1st tone ˉ  high and level, like singing one note', 'mā 妈 mum'),
        ('2nd tone ˊ  rising, like asking "What?"', 'má 麻 hemp'),
        ('3rd tone ˇ  low; dips and rises when said alone', 'mǎ 马 horse'),
        ('4th tone ˋ  sharp fall, like a firm "No!"', 'mà 骂 to scold'),
        ('Neutral tone  short and light, no mark', 'ma 吗 question particle'),
      ], text: 'The same syllable with a different tone is a different word.'),
      CourseBlock.items('Hear the four tones', [
        ZhItem('妈', 'mā', 'mum', 'tone 1'),
        ZhItem('麻', 'má', 'hemp; numb', 'tone 2'),
        ZhItem('马', 'mǎ', 'horse', 'tone 3'),
        ZhItem('骂', 'mà', 'to scold', 'tone 4'),
        ZhItem('吗', 'ma', 'question particle', 'neutral'),
        ZhItem('书', 'shū', 'book', 'tone 1'),
        ZhItem('熟', 'shú', 'ripe; familiar', 'tone 2'),
        ZhItem('鼠', 'shǔ', 'mouse', 'tone 3'),
        ZhItem('树', 'shù', 'tree', 'tone 4'),
      ]),
      CourseBlock.items('Neutral tone in common words', [
        ZhItem('妈妈', 'māma', 'mum'),
        ZhItem('爸爸', 'bàba', 'dad'),
        ZhItem('谢谢', 'xièxie', 'thank you'),
        ZhItem('朋友', 'péngyou', 'friend'),
        ZhItem('什么', 'shénme', 'what'),
        ZhItem('我们', 'wǒmen', 'we'),
      ]),
      CourseBlock.rules('Tone changes you will hear', [
        ('Two 3rd tones together: the first becomes 2nd tone', '你好 nǐ hǎo → said ní hǎo'),
        ('不 bù becomes bú before a 4th tone', '不是 bú shì (not to be)'),
        ('一 yī becomes yí before a 4th tone', '一个 yí gè (one [thing])'),
        ('一 yī becomes yì before tones 1, 2 and 3', '一天 yì tiān (one day)'),
      ], text: 'Pinyin usually shows the original tone, but speakers change it in these cases.'),
      CourseBlock.link('Practise tones: listen, record and compare', '/chinese/pinyin', text: 'The Pinyin Trainer plays a word, records you and lets you compare.'),
      CourseBlock.quiz([
        CQ('Which tone falls sharply?', ['1st', '2nd', '4th'], 2),
        CQ('How is 你好 actually pronounced?', ['nǐ hǎo', 'ní hǎo', 'nì hào'], 1, 'Two 3rd tones: the first becomes a 2nd tone.'),
        CQ('不 before 是 (shì, 4th tone) is said…', ['bù', 'bú', 'bu (neutral)'], 1),
        CQ('马 mǎ means…', ['mum', 'horse', 'to scold'], 1),
      ]),
    ], minutes: 15),
    CourseLesson('s1-listen', 'Listening and Pronunciation Practice', 'Train your ear with similar sounds.', [
      CourseBlock.text('How to practise',
          'Tap a word to hear it, repeat it out loud three times, then tap the microphone to check whether your phone understood you. '
          'Your phone\'s Mandarin voice is a clear model, but it is computer speech, not a native speaker recording. '
          'Speech recognition is a rough guide, not a pronunciation score.'),
      CourseBlock.items('Sounds that are easy to mix up', [
        ZhItem('四', 'sì', 'four', 's'),
        ZhItem('十', 'shí', 'ten', 'sh'),
        ZhItem('七', 'qī', 'seven', 'q'),
        ZhItem('吃', 'chī', 'to eat', 'ch'),
        ZhItem('西', 'xī', 'west', 'x'),
        ZhItem('是', 'shì', 'to be', 'sh'),
        ZhItem('在', 'zài', 'at', 'z'),
        ZhItem('菜', 'cài', 'dish', 'c'),
        ZhItem('女', 'nǚ', 'woman', 'ü'),
        ZhItem('努', 'nǔ', 'to strive', 'u'),
      ]),
      CourseBlock.link('More listening practice', '/practice/zh-listening', text: 'Short dialogues with questions.'),
      CourseBlock.quiz([
        CQ('四 (4) and 十 (10) differ in…', ['tone only', 'the initial s vs sh and the tone', 'the final'], 1, 'sì vs shí: different initial and tone.'),
        CQ('Which pair differs only by ü vs u?', ['女 nǚ / 努 nǔ', '七 qī / 吃 chī', '在 zài / 菜 cài'], 0),
      ]),
    ]),
    CourseLesson('s1-greetings', 'Basic Greetings and Introductions', 'Your first conversation in Chinese.', [
      CourseBlock.items('Greetings', [
        ZhItem('你好', 'nǐ hǎo', 'hello'),
        ZhItem('您好', 'nín hǎo', 'hello (polite)', 'Use 您 nín with older people and officials.'),
        ZhItem('早上好', 'zǎoshang hǎo', 'good morning'),
        ZhItem('晚上好', 'wǎnshang hǎo', 'good evening'),
        ZhItem('谢谢', 'xièxie', 'thank you'),
        ZhItem('不客气', 'bú kèqi', "you're welcome"),
        ZhItem('对不起', 'duìbuqǐ', 'sorry'),
        ZhItem('没关系', 'méi guānxi', "it doesn't matter"),
        ZhItem('再见', 'zàijiàn', 'goodbye'),
      ]),
      CourseBlock.items('Introducing yourself', [
        ZhItem('我叫…', 'wǒ jiào…', 'my name is…'),
        ZhItem('你叫什么名字？', 'nǐ jiào shénme míngzi?', 'what is your name?'),
        ZhItem('很高兴认识你', 'hěn gāoxìng rènshi nǐ', 'nice to meet you'),
        ZhItem('我是柬埔寨人', 'wǒ shì Jiǎnpǔzhài rén', 'I am Cambodian'),
        ZhItem('你是哪国人？', 'nǐ shì nǎ guó rén?', 'which country are you from?'),
      ]),
      CourseBlock.dialogue('First meeting', [
        DLine('A', '你好！', 'Nǐ hǎo!', 'Hello!'),
        DLine('B', '你好！你叫什么名字？', 'Nǐ hǎo! Nǐ jiào shénme míngzi?', 'Hello! What is your name?'),
        DLine('A', '我叫索卡。你呢？', 'Wǒ jiào Suǒkǎ. Nǐ ne?', 'My name is Sokha. And you?'),
        DLine('B', '我叫王明。很高兴认识你。', 'Wǒ jiào Wáng Míng. Hěn gāoxìng rènshi nǐ.', 'I am Wang Ming. Nice to meet you.'),
        DLine('A', '我也很高兴认识你。', 'Wǒ yě hěn gāoxìng rènshi nǐ.', 'Nice to meet you too.'),
      ], text: 'Listen, then tap the microphone on each line and repeat it.'),
      CourseBlock.quiz([
        CQ('How do you say "thank you"?', ['再见', '谢谢', '对不起'], 1),
        CQ('The polite form of 你 is…', ['您', '他', '们'], 0),
        CQ('你呢？ means…', ['Who are you?', 'And you?', 'Where are you?'], 1),
        CQ('A reply to 对不起 is…', ['没关系', '不客气', '你好'], 0),
      ]),
    ], minutes: 12),
  ]),

  // =====================================================================
  CourseStage(2, 'Basic Chinese Characters', 'Beginner', [
    'Simplified Chinese characters',
    'Stroke order and radicals',
    'Numbers, dates, names',
    'Basic vocabulary and sentence building',
  ], [
    CourseLesson('s2-simplified', 'Simplified Chinese Characters', 'What characters are and why we learn simplified ones.', [
      CourseBlock.text('Characters',
          'Each Chinese character is one syllable and usually has a meaning. Words are made of one or more characters: 中 (middle) + 国 (country) = 中国 China.\n\n'
          'Mainland China and Singapore use simplified characters, which have fewer strokes. Taiwan and Hong Kong use traditional characters. '
          'FluentMe and the HSK test use simplified characters.'),
      CourseBlock.items('Simplified (traditional)', [
        ZhItem('学', 'xué', 'to study', 'traditional 學'),
        ZhItem('国', 'guó', 'country', 'traditional 國'),
        ZhItem('爱', 'ài', 'love', 'traditional 愛'),
        ZhItem('车', 'chē', 'vehicle', 'traditional 車'),
        ZhItem('说', 'shuō', 'to speak', 'traditional 說'),
      ]),
      CourseBlock.items('Pictures that became characters', [
        ZhItem('人', 'rén', 'person', 'a person walking'),
        ZhItem('口', 'kǒu', 'mouth', 'an open mouth'),
        ZhItem('日', 'rì', 'sun; day', 'the sun'),
        ZhItem('月', 'yuè', 'moon; month', 'a crescent moon'),
        ZhItem('山', 'shān', 'mountain', 'three peaks'),
        ZhItem('水', 'shuǐ', 'water', 'flowing water'),
        ZhItem('火', 'huǒ', 'fire', 'flames'),
      ]),
      CourseBlock.quiz([
        CQ('Which characters does the HSK use?', ['Traditional', 'Simplified', 'Both equally'], 1),
        CQ('中国 means…', ['Chinese language', 'China', 'Middle school'], 1),
      ]),
    ]),
    CourseLesson('s2-strokes', 'Stroke Order and Radicals', 'Write characters the right way.', [
      CourseBlock.rules('Basic stroke-order rules', [
        ('Top before bottom', '三 sān'),
        ('Left before right', '你 nǐ'),
        ('Horizontal before vertical', '十 shí'),
        ('Left-falling before right-falling', '人 rén, 八 bā'),
        ('Outside before inside', '月 yuè'),
        ('Inside before closing the box', '国 guó, 日 rì'),
        ('Middle before the sides', '小 xiǎo, 水 shuǐ'),
      ], text: 'Correct stroke order makes characters look right and helps you remember them.'),
      CourseBlock.items('Common radicals (meaning parts)', [
        ZhItem('亻', 'rén', 'person', '你 他 们 作'),
        ZhItem('女', 'nǚ', 'woman', '她 妈 好 姓'),
        ZhItem('口', 'kǒu', 'mouth', '吃 喝 叫 吗'),
        ZhItem('氵', 'shuǐ', 'water', '没 汉 河'),
        ZhItem('扌', 'shǒu', 'hand', '打 找 把'),
        ZhItem('讠', 'yán', 'speech', '说 语 谢 谁'),
        ZhItem('饣', 'shí', 'food', '饭 饿'),
        ZhItem('钅', 'jīn', 'metal; money', '钱 钟'),
        ZhItem('木', 'mù', 'tree; wood', '树 林 杯'),
        ZhItem('艹', 'cǎo', 'grass; plants', '茶 菜 花'),
        ZhItem('宀', 'mián', 'roof', '家 字'),
        ZhItem('日', 'rì', 'sun', '明 星 时'),
        ZhItem('心 / 忄', 'xīn', 'heart', '想 快 忙'),
      ], text: 'A radical hints at the meaning. 妈 (mum) has 女 (woman) on the left.'),
      CourseBlock.link('Practise writing with animated stroke order', '/chinese/characters', text: 'Watch each stroke, then trace it with your finger.'),
      CourseBlock.quiz([
        CQ('In 十, which stroke comes first?', ['the vertical', 'the horizontal'], 1),
        CQ('The radical 讠 relates to…', ['water', 'speech', 'food'], 1),
        CQ('In 国, when do you write the bottom closing stroke?', ['first', 'last', 'in the middle'], 1),
      ]),
    ], minutes: 15),
    CourseLesson('s2-numbers', 'Numbers, Dates and Time', 'Count, say the date and tell the time.', [
      CourseBlock.items('0 to 10', [
        ZhItem('零', 'líng', '0'),
        ZhItem('一', 'yī', '1'),
        ZhItem('二', 'èr', '2'),
        ZhItem('三', 'sān', '3'),
        ZhItem('四', 'sì', '4'),
        ZhItem('五', 'wǔ', '5'),
        ZhItem('六', 'liù', '6'),
        ZhItem('七', 'qī', '7'),
        ZhItem('八', 'bā', '8'),
        ZhItem('九', 'jiǔ', '9'),
        ZhItem('十', 'shí', '10'),
      ]),
      CourseBlock.rules('Building bigger numbers', [
        ('10 + number', '十一 shíyī = 11'),
        ('number × 10', '二十 èrshí = 20'),
        ('number × 10 + number', '九十九 jiǔshíjiǔ = 99'),
        ('百 = hundred', '一百 yìbǎi = 100'),
        ('两 liǎng = two of something', '两个人 liǎng gè rén = two people'),
      ]),
      CourseBlock.items('Dates', [
        ZhItem('年', 'nián', 'year'),
        ZhItem('月', 'yuè', 'month', '一月 January … 十二月 December'),
        ZhItem('号', 'hào', 'day of the month (spoken)'),
        ZhItem('星期一', 'xīngqīyī', 'Monday', 'Monday to Saturday: 星期 + 一 to 六'),
        ZhItem('星期天', 'xīngqītiān', 'Sunday'),
        ZhItem('今天', 'jīntiān', 'today'),
        ZhItem('明天', 'míngtiān', 'tomorrow'),
        ZhItem('昨天', 'zuótiān', 'yesterday'),
        ZhItem('今天几月几号？', 'jīntiān jǐ yuè jǐ hào?', "what's the date today?"),
        ZhItem('二〇二六年十二月二十日', 'èr líng èr liù nián shí\'èr yuè èrshí rì', '20 December 2026', 'Big to small: year, month, day.'),
      ]),
      CourseBlock.items('Time', [
        ZhItem('点', 'diǎn', "o'clock"),
        ZhItem('分', 'fēn', 'minute'),
        ZhItem('半', 'bàn', 'half'),
        ZhItem('现在几点？', 'xiànzài jǐ diǎn?', 'what time is it now?'),
        ZhItem('八点半', 'bā diǎn bàn', 'half past eight'),
        ZhItem('两点十分', 'liǎng diǎn shí fēn', 'ten past two', 'Use 两 for 2 o\'clock.'),
      ]),
      CourseBlock.link('Write the numbers', '/chinese/characters?c=四'),
      CourseBlock.quiz([
        CQ('How do you say 25?', ['二五', '二十五', '五十二'], 1),
        CQ('星期三 is…', ['Monday', 'Wednesday', 'Sunday'], 1),
        CQ('In Chinese dates the order is…', ['day, month, year', 'year, month, day', 'month, day, year'], 1),
        CQ('"Two people" is…', ['二个人', '两个人', '二人个'], 1),
      ]),
    ], minutes: 15),
    CourseLesson('s2-names', 'Chinese Names and Countries', 'Surnames, polite questions and nationalities.', [
      CourseBlock.text('Names',
          'Chinese names put the family name first: 王明 Wáng Míng → surname 王, given name 明. '
          'Most surnames are one character. To ask politely for someone\'s surname, say 您贵姓？'),
      CourseBlock.items('Useful phrases', [
        ZhItem('您贵姓？', 'nín guì xìng?', 'what is your surname? (polite)'),
        ZhItem('我姓王', 'wǒ xìng Wáng', 'my surname is Wang'),
        ZhItem('我叫王明', 'wǒ jiào Wáng Míng', 'my name is Wang Ming'),
        ZhItem('柬埔寨', 'Jiǎnpǔzhài', 'Cambodia'),
        ZhItem('金边', 'Jīnbiān', 'Phnom Penh'),
        ZhItem('中国', 'Zhōngguó', 'China'),
        ZhItem('英国', 'Yīngguó', 'United Kingdom'),
        ZhItem('美国', 'Měiguó', 'United States'),
        ZhItem('…人', '…rén', 'person from…', '中国人 = Chinese person'),
      ]),
      CourseBlock.quiz([
        CQ('In 李华, the surname is…', ['李', '华'], 0),
        CQ('"I am Cambodian" is…', ['我是柬埔寨人', '我叫柬埔寨', '我姓柬埔寨'], 0),
      ]),
    ]),
    CourseLesson('s2-sentences', 'Basic Vocabulary and Sentence Building', 'Make your first sentences.', [
      CourseBlock.items('Pronouns', [
        ZhItem('我', 'wǒ', 'I; me'),
        ZhItem('你', 'nǐ', 'you'),
        ZhItem('他 / 她', 'tā', 'he / she'),
        ZhItem('我们', 'wǒmen', 'we'),
        ZhItem('你们', 'nǐmen', 'you (plural)'),
        ZhItem('他们', 'tāmen', 'they'),
        ZhItem('这', 'zhè', 'this'),
        ZhItem('那', 'nà', 'that'),
      ]),
      CourseBlock.rules('Sentence patterns', [
        ('A 是 B  (A is B)', '我是学生。 Wǒ shì xuésheng. I am a student.'),
        ('A 不是 B  (A is not B)', '他不是老师。 Tā bú shì lǎoshī. He is not a teacher.'),
        ('… 吗？  (yes/no question)', '你是学生吗？ Nǐ shì xuésheng ma? Are you a student?'),
        ('A 的 B  (A\'s B)', '我的书 wǒ de shū = my book'),
        ('这是…  (this is…)', '这是我的朋友。 Zhè shì wǒ de péngyou. This is my friend.'),
      ]),
      CourseBlock.items('First nouns', [
        ZhItem('学生', 'xuésheng', 'student'),
        ZhItem('老师', 'lǎoshī', 'teacher'),
        ZhItem('朋友', 'péngyou', 'friend'),
        ZhItem('书', 'shū', 'book'),
        ZhItem('手机', 'shǒujī', 'mobile phone'),
        ZhItem('医生', 'yīshēng', 'doctor'),
        ZhItem('外交官', 'wàijiāoguān', 'diplomat'),
      ]),
      CourseBlock.quiz([
        CQ('"He is not a teacher" is…', ['他是不老师', '他不是老师', '他老师不是'], 1),
        CQ('我的书 means…', ['I am a book', 'my book', 'a book for me'], 1),
        CQ('Add ___ to make a yes/no question.', ['吗', '的', '是'], 0),
      ]),
    ], minutes: 12),
  ]),

  // =====================================================================
  CourseStage(3, 'Everyday Chinese', 'Beginner', [
    'Self-introduction',
    'Family and daily life',
    'Shopping, restaurants, transportation',
    'Basic questions and answers',
  ], [
    CourseLesson('s3-intro', 'Self-introduction', 'Say who you are, where you are from and what you do.', [
      CourseBlock.items('Key sentences', [
        ZhItem('我叫…', 'wǒ jiào…', 'my name is…'),
        ZhItem('我今年二十五岁', 'wǒ jīnnián èrshíwǔ suì', 'I am 25 this year'),
        ZhItem('我是柬埔寨人', 'wǒ shì Jiǎnpǔzhài rén', 'I am Cambodian'),
        ZhItem('我住在金边', 'wǒ zhù zài Jīnbiān', 'I live in Phnom Penh'),
        ZhItem('我在外交部工作', 'wǒ zài wàijiāobù gōngzuò', 'I work at the Ministry of Foreign Affairs'),
        ZhItem('我会说一点儿汉语', 'wǒ huì shuō yìdiǎnr Hànyǔ', 'I can speak a little Chinese'),
        ZhItem('我喜欢看书', 'wǒ xǐhuan kàn shū', 'I like reading'),
      ]),
      CourseBlock.dialogue('Introducing yourself', [
        DLine('A', '大家好！我叫索卡。', 'Dàjiā hǎo! Wǒ jiào Suǒkǎ.', 'Hello everyone! My name is Sokha.'),
        DLine('A', '我是柬埔寨人，住在金边。', 'Wǒ shì Jiǎnpǔzhài rén, zhù zài Jīnbiān.', 'I am Cambodian and live in Phnom Penh.'),
        DLine('A', '我是学生，我学习汉语和英语。', 'Wǒ shì xuésheng, wǒ xuéxí Hànyǔ hé Yīngyǔ.', 'I am a student. I study Chinese and English.'),
        DLine('A', '很高兴认识大家！', 'Hěn gāoxìng rènshi dàjiā!', 'Nice to meet you all!'),
      ]),
      CourseBlock.link('Introduce yourself to the AI teacher', '/chat/zh'),
      CourseBlock.quiz([
        CQ('"I live in Phnom Penh" is…', ['我住在金边', '我在金边叫', '我金边是'], 0),
        CQ('岁 is used for…', ['age', 'money', 'time'], 0),
      ]),
    ]),
    CourseLesson('s3-family', 'Family and Daily Life', 'Talk about your family and your day.', [
      CourseBlock.items('Family', [
        ZhItem('家人', 'jiārén', 'family members'),
        ZhItem('爸爸', 'bàba', 'dad'),
        ZhItem('妈妈', 'māma', 'mum'),
        ZhItem('哥哥', 'gēge', 'older brother'),
        ZhItem('姐姐', 'jiějie', 'older sister'),
        ZhItem('弟弟', 'dìdi', 'younger brother'),
        ZhItem('妹妹', 'mèimei', 'younger sister'),
        ZhItem('你家有几口人？', 'nǐ jiā yǒu jǐ kǒu rén?', 'how many people are in your family?'),
        ZhItem('我家有五口人', 'wǒ jiā yǒu wǔ kǒu rén', 'there are five people in my family'),
        ZhItem('我没有哥哥', 'wǒ méiyǒu gēge', "I don't have an older brother", 'The negative of 有 is 没有, never 不有.'),
      ]),
      CourseBlock.items('Daily routine', [
        ZhItem('起床', 'qǐchuáng', 'to get up'),
        ZhItem('吃早饭', 'chī zǎofàn', 'to eat breakfast'),
        ZhItem('上班', 'shàngbān', 'to go to work'),
        ZhItem('上课', 'shàngkè', 'to attend class'),
        ZhItem('回家', 'huí jiā', 'to go home'),
        ZhItem('睡觉', 'shuìjiào', 'to sleep'),
        ZhItem('我每天七点起床', 'wǒ měitiān qī diǎn qǐchuáng', 'I get up at seven every day', 'Time comes before the verb.'),
      ]),
      CourseBlock.quiz([
        CQ('妹妹 is…', ['older sister', 'younger sister', 'mother'], 1),
        CQ('"I don\'t have…" is…', ['我不有…', '我没有…', '我有不…'], 1),
        CQ('Where does the time go in 我七点起床?', ['before the verb', 'at the end', 'before the subject only'], 0),
      ]),
    ]),
    CourseLesson('s3-shopping', 'Shopping', 'Ask prices and buy things.', [
      CourseBlock.items('Shopping phrases', [
        ZhItem('多少钱？', 'duōshao qián?', 'how much is it?'),
        ZhItem('块', 'kuài', 'yuan (spoken)'),
        ZhItem('太贵了', 'tài guì le', 'too expensive'),
        ZhItem('便宜一点儿', 'piányi yìdiǎnr', 'a bit cheaper'),
        ZhItem('我要这个', 'wǒ yào zhège', 'I want this one'),
        ZhItem('我买两个', 'wǒ mǎi liǎng gè', "I'll buy two"),
        ZhItem('可以刷卡吗？', 'kěyǐ shuā kǎ ma?', 'can I pay by card?'),
      ]),
      CourseBlock.dialogue('At the market', [
        DLine('A', '你好，这个多少钱？', 'Nǐ hǎo, zhège duōshao qián?', 'Hello, how much is this?'),
        DLine('B', '二十块。', 'Èrshí kuài.', 'Twenty yuan.'),
        DLine('A', '太贵了！便宜一点儿吧。', 'Tài guì le! Piányi yìdiǎnr ba.', 'Too expensive! A bit cheaper, please.'),
        DLine('B', '好，十五块。', 'Hǎo, shíwǔ kuài.', 'OK, fifteen yuan.'),
        DLine('A', '好的，我买两个。', 'Hǎo de, wǒ mǎi liǎng gè.', "Fine, I'll buy two."),
      ]),
      CourseBlock.quiz([
        CQ('"How much is it?" is…', ['几点？', '多少钱？', '在哪儿？'], 1),
        CQ('After the dialogue, how much does A pay for two?', ['20 yuan', '30 yuan', '40 yuan'], 1, '15 × 2 = 30.'),
      ]),
    ]),
    CourseLesson('s3-restaurant', 'At a Restaurant', 'Order food and drinks and pay the bill.', [
      CourseBlock.items('Restaurant phrases', [
        ZhItem('服务员', 'fúwùyuán', 'waiter / waitress'),
        ZhItem('菜单', 'càidān', 'menu'),
        ZhItem('我要一碗米饭', 'wǒ yào yì wǎn mǐfàn', 'I want a bowl of rice'),
        ZhItem('一杯茶', 'yì bēi chá', 'a cup of tea'),
        ZhItem('不要辣', 'bú yào là', 'not spicy, please'),
        ZhItem('很好吃', 'hěn hǎochī', 'very tasty'),
        ZhItem('买单', 'mǎidān', 'the bill, please'),
      ]),
      CourseBlock.dialogue('Ordering', [
        DLine('A', '服务员，请给我菜单。', 'Fúwùyuán, qǐng gěi wǒ càidān.', 'Waiter, the menu please.'),
        DLine('B', '好的。您想吃什么？', 'Hǎo de. Nín xiǎng chī shénme?', 'Sure. What would you like to eat?'),
        DLine('A', '我要一个鱼，一碗米饭，不要辣。', 'Wǒ yào yí gè yú, yì wǎn mǐfàn, bú yào là.', 'I would like a fish dish and a bowl of rice, not spicy.'),
        DLine('B', '喝什么？', 'Hē shénme?', 'What to drink?'),
        DLine('A', '一杯茶。谢谢！', 'Yì bēi chá. Xièxie!', 'A cup of tea. Thanks!'),
      ]),
      CourseBlock.quiz([
        CQ('碗 is a measure word for…', ['bowls of food', 'books', 'people'], 0),
        CQ('"Not spicy" is…', ['不要辣', '很辣', '没有辣'], 0),
      ]),
    ]),
    CourseLesson('s3-transport', 'Transport and Directions', 'Get around and ask the way.', [
      CourseBlock.items('Transport', [
        ZhItem('出租车', 'chūzūchē', 'taxi'),
        ZhItem('公共汽车', 'gōnggòng qìchē', 'bus'),
        ZhItem('地铁', 'dìtiě', 'underground / metro'),
        ZhItem('飞机', 'fēijī', 'aeroplane'),
        ZhItem('机场', 'jīchǎng', 'airport'),
        ZhItem('火车站', 'huǒchēzhàn', 'railway station'),
        ZhItem('我坐地铁去', 'wǒ zuò dìtiě qù', 'I go by metro'),
      ]),
      CourseBlock.items('Directions', [
        ZhItem('…在哪儿？', '…zài nǎr?', 'where is…?'),
        ZhItem('左边', 'zuǒbian', 'left side'),
        ZhItem('右边', 'yòubian', 'right side'),
        ZhItem('前面', 'qiánmiàn', 'in front'),
        ZhItem('后面', 'hòumiàn', 'behind'),
        ZhItem('一直走', 'yìzhí zǒu', 'go straight on'),
        ZhItem('远吗？', 'yuǎn ma?', 'is it far?'),
        ZhItem('很近', 'hěn jìn', 'very near'),
      ]),
      CourseBlock.dialogue('In a taxi', [
        DLine('A', '师傅，去机场。', 'Shīfu, qù jīchǎng.', 'Driver, to the airport please.'),
        DLine('B', '好的。', 'Hǎo de.', 'OK.'),
        DLine('A', '远吗？', 'Yuǎn ma?', 'Is it far?'),
        DLine('B', '不远，二十分钟。', 'Bù yuǎn, èrshí fēnzhōng.', 'Not far, twenty minutes.'),
      ]),
      CourseBlock.quiz([
        CQ('"Where is the station?" is…', ['火车站在哪儿？', '哪儿火车站在？', '火车站是哪儿？'], 0),
        CQ('右边 is…', ['left', 'right', 'behind'], 1),
      ]),
    ]),
    CourseLesson('s3-questions', 'Basic Questions and Answers', 'Ask who, what, where, when and how.', [
      CourseBlock.items('Question words', [
        ZhItem('什么', 'shénme', 'what'),
        ZhItem('谁', 'shéi', 'who'),
        ZhItem('哪儿', 'nǎr', 'where'),
        ZhItem('几', 'jǐ', 'how many (small numbers)'),
        ZhItem('多少', 'duōshao', 'how many / how much'),
        ZhItem('什么时候', 'shénme shíhou', 'when'),
        ZhItem('为什么', 'wèishénme', 'why'),
        ZhItem('怎么', 'zěnme', 'how'),
      ]),
      CourseBlock.rules('The question word stays where the answer goes', [
        ('你叫什么名字？ → 我叫索卡。', 'what → Sokha'),
        ('他是谁？ → 他是我的老师。', 'who → my teacher'),
        ('你去哪儿？ → 我去学校。', 'where → school'),
        ('你什么时候来？ → 我明天来。', 'when → tomorrow'),
      ], text: 'Unlike English, you do not move the question word to the front.'),
      CourseBlock.quiz([
        CQ('"Where are you going?" is…', ['哪儿你去？', '你去哪儿？', '你哪儿去吗？'], 1),
        CQ('Can you use 吗 with a question word like 什么?', ['Yes, always', 'No'], 1, 'A question with 什么/谁/哪儿 does not need 吗.'),
      ]),
    ]),
  ]),

  // =====================================================================
  CourseStage(4, 'Basic Grammar & Vocabulary', 'Beginner → HSK 1', [
    'Sentence structure',
    'Verbs, adjectives and pronouns',
    'Asking questions and making sentences',
    'HSK Level 1 vocabulary',
  ], [
    CourseLesson('s4-order', 'Sentence Structure', 'Subject, time, place, verb, object.', [
      CourseBlock.rules('Word order', [
        ('Subject + Verb + Object', '我喝茶。 Wǒ hē chá. I drink tea.'),
        ('Time goes before the verb (often at the start)', '我今天喝茶。 / 今天我喝茶。'),
        ('Place (在 + place) goes before the verb', '我在家喝茶。 I drink tea at home.'),
        ('Subject + Time + Place + Verb + Object', '我今天在学校学习汉语。 Today I study Chinese at school.'),
      ], text: 'Chinese verbs never change: no -s, -ed or -ing.'),
      CourseBlock.quiz([
        CQ('Choose the correct order.', ['我学习汉语在学校。', '我在学校学习汉语。', '学校我学习在汉语。'], 1),
        CQ('"I went yesterday" — does 去 change form?', ['Yes, it becomes 去了去', 'No, verbs never change; time words show the time'], 1),
      ]),
    ]),
    CourseLesson('s4-verbs-adj', 'Verbs, Adjectives and Pronouns', 'Describe people and actions.', [
      CourseBlock.rules('Adjectives', [
        ('Use 很 before adjectives, not 是', '我很忙。 Wǒ hěn máng. I am busy.'),
        ('Negative: 不 + adjective', '今天不冷。 It is not cold today.'),
        ('太…了 = too…', '太贵了！ Too expensive!'),
      ]),
      CourseBlock.items('Common verbs', [
        ZhItem('是', 'shì', 'to be'),
        ZhItem('有', 'yǒu', 'to have; there is'),
        ZhItem('去', 'qù', 'to go'),
        ZhItem('来', 'lái', 'to come'),
        ZhItem('吃', 'chī', 'to eat'),
        ZhItem('喝', 'hē', 'to drink'),
        ZhItem('看', 'kàn', 'to look; watch; read'),
        ZhItem('听', 'tīng', 'to listen'),
        ZhItem('说', 'shuō', 'to speak'),
        ZhItem('学习', 'xuéxí', 'to study'),
        ZhItem('工作', 'gōngzuò', 'to work; job'),
        ZhItem('喜欢', 'xǐhuan', 'to like'),
        ZhItem('想', 'xiǎng', 'to want; to think'),
        ZhItem('会', 'huì', 'can (learned skill)'),
      ]),
      CourseBlock.items('Common adjectives', [
        ZhItem('好', 'hǎo', 'good'),
        ZhItem('大', 'dà', 'big'),
        ZhItem('小', 'xiǎo', 'small'),
        ZhItem('多', 'duō', 'many'),
        ZhItem('少', 'shǎo', 'few'),
        ZhItem('冷', 'lěng', 'cold'),
        ZhItem('热', 'rè', 'hot'),
        ZhItem('高兴', 'gāoxìng', 'happy'),
        ZhItem('忙', 'máng', 'busy'),
        ZhItem('漂亮', 'piàoliang', 'beautiful'),
      ]),
      CourseBlock.quiz([
        CQ('"I am busy" is…', ['我是忙。', '我很忙。', '我忙是。'], 1),
        CQ('"Too hot!" is…', ['太热了！', '很热吗！', '不热了！'], 0),
      ]),
    ]),
    CourseLesson('s4-questions', 'Asking Questions and Negation', 'Four ways to ask, two ways to say no.', [
      CourseBlock.rules('Questions', [
        ('Statement + 吗？', '你忙吗？ Are you busy?'),
        ('Verb/adj + 不 + verb/adj', '你忙不忙？ Are you busy or not?'),
        ('… 呢？ (and…?)', '我很好，你呢？ I am fine, and you?'),
        ('A 还是 B？ (A or B?)', '你喝茶还是咖啡？ Tea or coffee?'),
      ]),
      CourseBlock.rules('不 or 没', [
        ('不 for now, the future, habits and adjectives', '我不喝咖啡。 I don\'t drink coffee.'),
        ('没 for the past (did not) and with 有', '我昨天没去。 I didn\'t go yesterday. 我没有钱。'),
        ('了 after a verb = completed action', '我吃了。 I have eaten.'),
      ]),
      CourseBlock.items('Measure words (number + measure + noun)', [
        ZhItem('个', 'gè', 'general measure word', '三个人 three people'),
        ZhItem('本', 'běn', 'for books', '一本书 a book'),
        ZhItem('杯', 'bēi', 'cup / glass', '两杯茶 two cups of tea'),
        ZhItem('位', 'wèi', 'people (polite)', '一位老师 a teacher'),
        ZhItem('口', 'kǒu', 'family members', '五口人 five people'),
      ]),
      CourseBlock.quiz([
        CQ('"I didn\'t go yesterday" is…', ['我昨天不去。', '我昨天没去。', '我没昨天去。'], 1),
        CQ('"Tea or coffee?" (question) uses…', ['或者', '还是', '和'], 1),
        CQ('"a book" is…', ['一个书', '一本书', '一书'], 1),
        CQ('你忙不忙 is…', ['a statement', 'a yes/no question', 'a command'], 1),
      ]),
    ], minutes: 15),
    CourseLesson('s4-hsk1', 'Core HSK Level 1 Words', 'High-frequency beginner words by topic.', [
      CourseBlock.text('About this list',
          'These are common beginner words found at HSK level 1. In the HSK 3.0 standards, Level 1 covers about 500 words, so check the official list as you progress. '
          'Learn these first, then use Flashcards and the HSK centre for more.'),
      CourseBlock.items('People', [
        ZhItem('人', 'rén', 'person'), ZhItem('先生', 'xiānsheng', 'Mr; sir'), ZhItem('小姐', 'xiǎojiě', 'Miss'),
        ZhItem('儿子', 'érzi', 'son'), ZhItem('女儿', 'nǚ\'ér', 'daughter'), ZhItem('同学', 'tóngxué', 'classmate'),
      ]),
      CourseBlock.items('Places and things', [
        ZhItem('学校', 'xuéxiào', 'school'), ZhItem('医院', 'yīyuàn', 'hospital'), ZhItem('商店', 'shāngdiàn', 'shop'),
        ZhItem('饭店', 'fàndiàn', 'restaurant; hotel'), ZhItem('家', 'jiā', 'home'), ZhItem('桌子', 'zhuōzi', 'table'),
        ZhItem('椅子', 'yǐzi', 'chair'), ZhItem('电脑', 'diànnǎo', 'computer'), ZhItem('电视', 'diànshì', 'television'),
        ZhItem('衣服', 'yīfu', 'clothes'), ZhItem('东西', 'dōngxi', 'thing'),
      ]),
      CourseBlock.items('Food and drink', [
        ZhItem('米饭', 'mǐfàn', 'cooked rice'), ZhItem('菜', 'cài', 'dish; vegetable'), ZhItem('水果', 'shuǐguǒ', 'fruit'),
        ZhItem('苹果', 'píngguǒ', 'apple'), ZhItem('水', 'shuǐ', 'water'), ZhItem('茶', 'chá', 'tea'), ZhItem('咖啡', 'kāfēi', 'coffee'),
      ]),
      CourseBlock.items('Time', [
        ZhItem('现在', 'xiànzài', 'now'), ZhItem('上午', 'shàngwǔ', 'morning'), ZhItem('中午', 'zhōngwǔ', 'noon'),
        ZhItem('下午', 'xiàwǔ', 'afternoon'), ZhItem('年', 'nián', 'year'), ZhItem('时候', 'shíhou', 'time; moment'),
      ]),
      CourseBlock.items('Actions', [
        ZhItem('买', 'mǎi', 'to buy'), ZhItem('开', 'kāi', 'to open; drive'), ZhItem('做', 'zuò', 'to do; make'),
        ZhItem('写', 'xiě', 'to write'), ZhItem('读', 'dú', 'to read aloud'), ZhItem('住', 'zhù', 'to live'),
        ZhItem('认识', 'rènshi', 'to know (a person)'), ZhItem('打电话', 'dǎ diànhuà', 'to make a phone call'),
        ZhItem('看见', 'kànjiàn', 'to see'), ZhItem('睡觉', 'shuìjiào', 'to sleep'),
      ]),
      CourseBlock.link('Practise with flashcards', '/flashcards/zh', text: 'Use "Add these words" below, then review them with spaced repetition.'),
      CourseBlock.link('HSK centre', '/hsk'),
    ], minutes: 15),
  ]),

  // =====================================================================
  CourseStage(5, 'Listening & Speaking Practice', 'Beginner → Elementary', [
    'Native speaker audio',
    'Dialogue repetition',
    'Listening comprehension',
    'Speaking exercises and quizzes',
  ], [
    CourseLesson('s5-listen', 'Listening: Everyday Dialogues', 'Listen first, read later.', [
      CourseBlock.text('How to use this lesson',
          'Play each dialogue without looking at the English. Answer the questions, then read the transcript and play it again. '
          'Audio is your phone\'s Mandarin voice (text-to-speech). It is clear and correct, but it is not a recording of a native speaker; '
          'for authentic accents, also listen to Chinese podcasts or videos.'),
      CourseBlock.dialogue('Dialogue 1: Weekend plans', [
        DLine('A', '你星期六做什么？', 'Nǐ xīngqīliù zuò shénme?', 'What are you doing on Saturday?'),
        DLine('B', '我想去商店买衣服。你呢？', 'Wǒ xiǎng qù shāngdiàn mǎi yīfu. Nǐ ne?', 'I want to go to the shops to buy clothes. And you?'),
        DLine('A', '我在家看书。', 'Wǒ zài jiā kàn shū.', 'I am reading at home.'),
      ]),
      CourseBlock.quiz([
        CQ('What will B do on Saturday?', ['Read at home', 'Buy clothes', 'Go to school'], 1),
        CQ('Where will A be?', ['At home', 'At the shop', 'At work'], 0),
      ]),
      CourseBlock.dialogue('Dialogue 2: The weather', [
        DLine('A', '今天天气怎么样？', 'Jīntiān tiānqì zěnmeyàng?', 'How is the weather today?'),
        DLine('B', '今天很热，三十五度。', 'Jīntiān hěn rè, sānshíwǔ dù.', 'Very hot today, 35 degrees.'),
        DLine('A', '明天呢？', 'Míngtiān ne?', 'And tomorrow?'),
        DLine('B', '明天下雨。', 'Míngtiān xià yǔ.', 'It will rain tomorrow.'),
      ]),
      CourseBlock.quiz([
        CQ('How hot is it today?', ['25 degrees', '35 degrees', '53 degrees'], 1),
        CQ('What happens tomorrow?', ['It is cold', 'It rains', 'It is sunny'], 1),
      ]),
    ]),
    CourseLesson('s5-shadow', 'Dialogue Repetition (Shadowing)', 'Repeat after the voice to build fluency.', [
      CourseBlock.text('Shadowing',
          'Shadowing means repeating straight after the speaker, copying the tones and rhythm. Tap play on a line, then tap the microphone and repeat it. '
          'Your phone shows how much of the line it recognised. Aim for smooth tones rather than speed.'),
      CourseBlock.dialogue('Making plans', [
        DLine('A', '你明天有时间吗？', 'Nǐ míngtiān yǒu shíjiān ma?', 'Do you have time tomorrow?'),
        DLine('B', '有。什么事？', 'Yǒu. Shénme shì?', 'Yes. What is it?'),
        DLine('A', '我们一起去吃饭吧。', 'Wǒmen yìqǐ qù chīfàn ba.', "Let's go and eat together."),
        DLine('B', '好啊！几点？', 'Hǎo a! Jǐ diǎn?', 'Great! What time?'),
        DLine('A', '中午十二点，在学校前面见。', 'Zhōngwǔ shí\'èr diǎn, zài xuéxiào qiánmiàn jiàn.', 'Twelve noon, meet in front of the school.'),
      ]),
      CourseBlock.dialogue('At the office', [
        DLine('A', '早上好！你今天忙吗？', 'Zǎoshang hǎo! Nǐ jīntiān máng ma?', 'Good morning! Are you busy today?'),
        DLine('B', '很忙。下午有会议。', 'Hěn máng. Xiàwǔ yǒu huìyì.', 'Very busy. I have a meeting this afternoon.'),
        DLine('A', '会议几点开始？', 'Huìyì jǐ diǎn kāishǐ?', 'What time does the meeting start?'),
        DLine('B', '两点半。', 'Liǎng diǎn bàn.', 'Half past two.'),
      ]),
    ], minutes: 12),
    CourseLesson('s5-comprehension', 'Listening Comprehension', 'Longer listening with questions.', [
      CourseBlock.text('Practice sets', 'Open the listening practice for short Mandarin dialogues with questions. If you are signed in, the AI can make new ones about topics you choose.'),
      CourseBlock.link('Mandarin listening practice', '/practice/zh-listening'),
      CourseBlock.link('Mandarin reading practice', '/practice/zh-reading'),
    ], minutes: 10),
    CourseLesson('s5-speaking', 'Speaking Exercises', 'Answer out loud, then compare with a model.', [
      CourseBlock.dialogue('Model answers: say each one, then make your own version', [
        DLine('Q', '请介绍一下你自己。', 'Qǐng jièshào yíxià nǐ zìjǐ.', 'Please introduce yourself.'),
        DLine('A', '我叫索卡，我是柬埔寨人，我是学生。', 'Wǒ jiào Suǒkǎ, wǒ shì Jiǎnpǔzhài rén, wǒ shì xuésheng.', 'I am Sokha, I am Cambodian, I am a student.'),
        DLine('Q', '你家有几口人？', 'Nǐ jiā yǒu jǐ kǒu rén?', 'How many people are in your family?'),
        DLine('A', '我家有四口人：爸爸、妈妈、妹妹和我。', 'Wǒ jiā yǒu sì kǒu rén: bàba, māma, mèimei hé wǒ.', 'Four: dad, mum, my younger sister and me.'),
        DLine('Q', '你喜欢吃什么？', 'Nǐ xǐhuan chī shénme?', 'What do you like to eat?'),
        DLine('A', '我喜欢吃米饭和鱼。', 'Wǒ xǐhuan chī mǐfàn hé yú.', 'I like rice and fish.'),
        DLine('Q', '你每天几点起床？', 'Nǐ měitiān jǐ diǎn qǐchuáng?', 'What time do you get up every day?'),
        DLine('A', '我每天六点半起床。', 'Wǒ měitiān liù diǎn bàn qǐchuáng.', 'I get up at half past six every day.'),
      ]),
      CourseBlock.link('Speak with the AI Chinese teacher', '/chat/zh', text: 'Free conversation with corrections at your level.'),
      CourseBlock.quiz([
        CQ('请介绍一下你自己 asks you to…', ['introduce yourself', 'say goodbye', 'count to ten'], 0),
        CQ('"I like rice" is…', ['我喜欢米饭吃。', '我喜欢吃米饭。', '我吃喜欢米饭。'], 1),
        CQ('六点半 is…', ['6:30', '6:15', '7:30'], 0),
      ]),
    ], minutes: 12),
  ]),
];
