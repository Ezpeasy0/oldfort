const String _hearingLevel1Dir = 'assets/sounds/hearing/level_1';
const String _hearingLevel2Dir = 'assets/sounds/hearing/level_2';

String _level1Asset(String fileName) => '$_hearingLevel1Dir/$fileName';
String _level2Asset(String fileName) => '$_hearingLevel2Dir/$fileName';

class HearingChoiceSpec {
  const HearingChoiceSpec({required this.label, required this.soundAsset});

  final String label;
  final String soundAsset;
}

class HearingRound {
  const HearingRound({required this.targetIndex, required this.options});

  final int targetIndex;
  final List<HearingChoiceSpec> options;
}

final List<HearingChoiceSpec> hearingLevel1Choices = [
  HearingChoiceSpec(label: 'เสียงนก', soundAsset: _level1Asset('bird.mp3')),
  HearingChoiceSpec(label: 'เสียงสุนัข', soundAsset: _level1Asset('dog.mp3')),
  HearingChoiceSpec(label: 'เสียงแมว', soundAsset: _level1Asset('cat.mp3')),
  HearingChoiceSpec(label: 'เสียงรถ', soundAsset: _level1Asset('car.mp3')),
  HearingChoiceSpec(
    label: 'เสียงหยดน้ำ',
    soundAsset: _level1Asset('water.mp3'),
  ),
  HearingChoiceSpec(
    label: 'เสียงนาฬิกา',
    soundAsset: _level1Asset('clock.mp3'),
  ),
  HearingChoiceSpec(
    label: 'เสียงคลื่นทะเล',
    soundAsset: _level1Asset('waves.mp3'),
  ),
  HearingChoiceSpec(
    label: 'เสียงลำธารไหล',
    soundAsset: _level1Asset('stream.mp3'),
  ),
  HearingChoiceSpec(
    label: 'เสียงลมโชย',
    soundAsset: _level1Asset('breeze.mp3'),
  ),
];

final List<HearingChoiceSpec> hearingLevel2Choices = [
  HearingChoiceSpec(
    label: 'เสียงโทรศัพท์ดัง',
    soundAsset: _level2Asset('phone.mp3'),
  ),
  HearingChoiceSpec(
    label: 'เสียงกริ่งประตู',
    soundAsset: _level2Asset('doorbell.mp3'),
  ),
  HearingChoiceSpec(
    label: 'เสียงเคาะประตู',
    soundAsset: _level2Asset('knock.mp3'),
  ),
  HearingChoiceSpec(
    label: 'เสียงฟ้าร้อง',
    soundAsset: _level2Asset('lightning.mp3'),
  ),
  HearingChoiceSpec(label: 'เสียงฝนตก', soundAsset: _level2Asset('rain.mp3')),
  HearingChoiceSpec(label: 'เสียงลมพัด', soundAsset: _level2Asset('wind.mp3')),
  HearingChoiceSpec(label: 'เสียงนกฮูก', soundAsset: _level2Asset('owl.mp3')),
  HearingChoiceSpec(
    label: 'เสียงจิ้งหรีดกลางคืน',
    soundAsset: _level2Asset('crickets.mp3'),
  ),
  HearingChoiceSpec(
    label: 'เสียงม้าร้อง',
    soundAsset: _level2Asset('horse.mp3'),
  ),
];

List<HearingChoiceSpec> hearingChoicesForLevel(int level) {
  return level == 2 ? hearingLevel2Choices : hearingLevel1Choices;
}
