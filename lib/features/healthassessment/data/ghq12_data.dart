class HealthAssessmentQuestion {
  const HealthAssessmentQuestion({
    required this.number,
    required this.question,
    required this.options,
  });

  final int number;
  final String question;
  final List<String> options;
}

class HealthAssessmentResultSummary {
  const HealthAssessmentResultSummary({
    required this.score,
    required this.statusText,
    required this.adviceText,
    required this.isAbnormal,
  });

  final int score;
  final String statusText;
  final String adviceText;
  final bool isAbnormal;
}

class Ghq12Data {
  Ghq12Data._();

  static const List<HealthAssessmentQuestion> items = [
    HealthAssessmentQuestion(
      number: 1,
      question: 'สามารถมีสมาธิจดจ่อกับสิ่งที่กำลังทำอยู่ได้',
      options: [
        'ดีกว่าปกติ',
        'เหมือนปกติ',
        'ดีไม่เท่าปกติ',
        'ดีไม่เท่าปกติมาก',
      ],
    ),
    HealthAssessmentQuestion(
      number: 2,
      question: 'นอนไม่หลับเพราะกังวลใจ',
      options: [
        'ไม่เลย',
        'ไม่มากกว่าปกติ',
        'ค่อนข้างมากกว่าปกติ',
        'มากกว่าปกติมาก',
      ],
    ),
    HealthAssessmentQuestion(
      number: 3,
      question: 'รู้สึกว่าได้ทำตัวให้เป็นประโยชน์ในเรื่องต่างๆ',
      options: [
        'มากกว่าปกติ',
        'เหมือนปกติ',
        'ค่อนข้างน้อยกว่าปกติ',
        'น้อยกว่าปกติมาก',
      ],
    ),
    HealthAssessmentQuestion(
      number: 4,
      question: 'รู้สึกว่าสามารถตัดสินใจในเรื่องต่างๆได้',
      options: [
        'มากกว่าปกติ',
        'เหมือนปกติ',
        'ค่อนข้างน้อยกว่าปกติ',
        'น้อยกว่าปกติมาก',
      ],
    ),
    HealthAssessmentQuestion(
      number: 5,
      question: 'รู้สึกตึงเครียดอยู่ตลอดเวลา',
      options: [
        'ไม่เลย',
        'ไม่มากกว่าปกติ',
        'ค่อนข้างมากกว่าปกติ',
        'มากกว่าปกติมาก',
      ],
    ),
    HealthAssessmentQuestion(
      number: 6,
      question: 'รู้สึกว่าไม่สามารถที่จะเอาชนะความยากลำบากต่างๆได้',
      options: [
        'ไม่เลย',
        'ไม่มากกว่าปกติ',
        'ค่อนข้างมากกว่าปกติ',
        'มากกว่าปกติมาก',
      ],
    ),
    HealthAssessmentQuestion(
      number: 7,
      question: 'สามารถมีความสุขกับกิจกรรมในชีวิตประจำวันตามปกติได้',
      options: [
        'มากกว่าปกติ',
        'เหมือนปกติ',
        'ค่อนข้างน้อยกว่าปกติ',
        'น้อยกว่าปกติมาก',
      ],
    ),
    HealthAssessmentQuestion(
      number: 8,
      question: 'สามารถที่จะเผชิญหน้ากับปัญหาต่างๆของตัวเองได้',
      options: [
        'ดีกว่าปกติ',
        'เหมือนปกติ',
        'ดีไม่เท่าปกติ',
        'ดีไม่เท่าปกติมาก',
      ],
    ),
    HealthAssessmentQuestion(
      number: 9,
      question: 'รู้สึกไม่มีความสุขและเศร้าหมอง',
      options: [
        'ไม่เลย',
        'ไม่มากกว่าปกติ',
        'ค่อนข้างมากกว่าปกติ',
        'มากกว่าปกติมาก',
      ],
    ),
    HealthAssessmentQuestion(
      number: 10,
      question: 'รู้สึกเสียความมั่นใจในตัวเองไป',
      options: [
        'ไม่เลย',
        'ไม่มากกว่าปกติ',
        'ค่อนข้างมากกว่าปกติ',
        'มากกว่าปกติมาก',
      ],
    ),
    HealthAssessmentQuestion(
      number: 11,
      question: 'คิดว่าตัวเองเป็นคนไร้ค่า',
      options: [
        'ไม่เลย',
        'ไม่มากกว่าปกติ',
        'ค่อนข้างมากกว่าปกติ',
        'มากกว่าปกติมาก',
      ],
    ),
    HealthAssessmentQuestion(
      number: 12,
      question: 'รู้สึกมีความสุขดี ตามสมควร เมื่อดูโดยรวมๆ',
      options: [
        'มากกว่าปกติ',
        'เหมือนปกติ',
        'ค่อนข้างน้อยกว่าปกติ',
        'น้อยกว่าปกติมาก',
      ],
    ),
  ];

  /// เกณฑ์คะแนน GHQ-12 แบบ 0-0-1-1 (ตัวเลือกที่ 0,1 = 0 คะแนน / ตัวเลือกที่ 2,3 = 1 คะแนน)
  static int calculateScore(Map<int, int> answers) {
    var total = 0;
    for (final selectedIndex in answers.values) {
      if (selectedIndex >= 2) {
        total += 1;
      }
    }
    return total;
  }

  static HealthAssessmentResultSummary evaluate(int score) {
    if (score >= 2) {
      return HealthAssessmentResultSummary(
        score: score,
        statusText: 'คุณเริ่มมีภาวะสุขภาพที่ผิดปกติ',
        adviceText: 'ควรดูแลสุขภาพ การกินอาหารมีประโยชน์\nหลีกเลี่ยงของมึนเมาหรือสารเสพติด\nนอนให้เพียงพอ 6-8 ชั่วโมง\nและผ่อนคลายความเครียดอย่างเหมาะสม\nปรึกษาพูดคุยกับคนที่ไว้วางใจ\nถ้าไม่ดีขึ้นในหนึ่งอาทิตย์ควรปรึกษาแพทย์ผู้เชี่ยวชาญ',
        isAbnormal: true,
      );
    }

    return HealthAssessmentResultSummary(
      score: score,
      statusText: 'ภาวะสุขภาพทั่วไปปกติ',
      adviceText: 'ดูแลสุขภาพกายและใจต่อเนื่อง\nพักผ่อนให้เพียงพอ ออกกำลังกายเบาๆ\nและพูดคุยกับคนใกล้ชิดเมื่อมีความกังวล',
      isAbnormal: false,
    );
  }
}
