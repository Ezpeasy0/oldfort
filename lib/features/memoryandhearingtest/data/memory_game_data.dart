import 'package:material_ui/material_ui.dart';

class MemoryQuestionItem {
  const MemoryQuestionItem({
    required this.id,
    required this.label,
    required this.fallbackIcon,
    required this.accentColor,
    this.imageAsset,
    this.fit,
  });

  final String id;
  final String label;
  final IconData fallbackIcon;
  final Color accentColor;
  final String? imageAsset;
  final BoxFit? fit;
}

class MemoryLevelSpec {
  const MemoryLevelSpec({
    required this.level,
    required this.categoryName,
    required this.totalQuestions,
    required this.memorizeSeconds,
    required this.items,
    this.monochromeBlue = false,
  });

  final int level;
  final String categoryName;
  final int totalQuestions;
  final int memorizeSeconds;
  final List<MemoryQuestionItem> items;
  final bool monochromeBlue;
}

const List<MemoryLevelSpec> memoryGameLevels = [
  MemoryLevelSpec(
    level: 1,
    categoryName: 'สิ่งของทั่วไป',
    totalQuestions: 10,
    memorizeSeconds: 4,
    items: [
      MemoryQuestionItem(
        id: 'l1_1',
        label: 'แหวน',
        fallbackIcon: Icons.cake_rounded,
        accentColor: Color(0xFFD96B27),
        imageAsset:
            'assets/images/memoryandhearingtest/memory/level_1/ring.jpg',
      ),
      MemoryQuestionItem(
        id: 'l1_2',
        label: 'ร่ม',
        fallbackIcon: Icons.beach_access_rounded,
        accentColor: Color(0xFF2E6F95),
        imageAsset:
            'assets/images/memoryandhearingtest/memory/level_1/umbrella.jpg',
      ),
      MemoryQuestionItem(
        id: 'l1_3',
        label: 'นาฬิกา',
        fallbackIcon: Icons.access_time_filled_rounded,
        accentColor: Color(0xFF8D5524),
        imageAsset:
            'assets/images/memoryandhearingtest/memory/level_1/watch.png',
      ),
      MemoryQuestionItem(
        id: 'l1_4',
        label: 'แว่นตา',
        fallbackIcon: Icons.pets_rounded,
        accentColor: Color(0xFF2E7D32),
        imageAsset:
            'assets/images/memoryandhearingtest/memory/level_1/glasses.jpg',
      ),
    ],
  ),
  MemoryLevelSpec(
    level: 2,
    categoryName: 'ยานพาหนะ',
    totalQuestions: 10,
    memorizeSeconds: 4,
    items: [
      MemoryQuestionItem(
        id: 'l2_1',
        label: 'รถยนต์',
        fallbackIcon: Icons.directions_car_filled_rounded,
        accentColor: Color(0xFFC0392B),
        imageAsset: 'assets/images/memoryandhearingtest/memory/level_2/car.png',
        fit: BoxFit.contain,
      ),
      MemoryQuestionItem(
        id: 'l2_2',
        label: 'เรือ',
        fallbackIcon: Icons.directions_boat_filled_rounded,
        accentColor: Color(0xFF1F618D),
        imageAsset:
            'assets/images/memoryandhearingtest/memory/level_2/boat.jpg',
      ),
      MemoryQuestionItem(
        id: 'l2_3',
        label: 'เครื่องบิน',
        fallbackIcon: Icons.flight_rounded,
        accentColor: Color(0xFF2E86C1),
        imageAsset:
            'assets/images/memoryandhearingtest/memory/level_2/plane.jpg',
      ),
      MemoryQuestionItem(
        id: 'l2_4',
        label: 'จักรยาน',
        fallbackIcon: Icons.pedal_bike_rounded,
        accentColor: Color(0xFF2E7D32),
        imageAsset:
            'assets/images/memoryandhearingtest/memory/level_2/bicycle.png',
        fit: BoxFit.contain,
      ),
    ],
  ),
  MemoryLevelSpec(
    level: 3,
    categoryName: 'อาหาร',
    totalQuestions: 10,
    memorizeSeconds: 4,
    items: [
      MemoryQuestionItem(
        id: 'l3_1',
        label: 'ก๋วยเตี๋ยว',
        fallbackIcon: Icons.ramen_dining_rounded,
        accentColor: Color(0xFFD35400),
        imageAsset:
            'assets/images/memoryandhearingtest/memory/level_3/noodle.png',
      ),
      MemoryQuestionItem(
        id: 'l3_2',
        label: 'ข้าวสวย',
        fallbackIcon: Icons.rice_bowl_rounded,
        accentColor: Color(0xFF7D6608),
        imageAsset:
            'assets/images/memoryandhearingtest/memory/level_3/rice.jpg',
      ),
      MemoryQuestionItem(
        id: 'l3_3',
        label: 'พิซซ่า',
        fallbackIcon: Icons.local_pizza_rounded,
        accentColor: Color(0xFFC0392B),
        imageAsset:
            'assets/images/memoryandhearingtest/memory/level_3/pizza.jpg',
      ),
      MemoryQuestionItem(
        id: 'l3_4',
        label: 'ขนมเค้ก',
        fallbackIcon: Icons.cake_rounded,
        accentColor: Color(0xFFAD1457),
        imageAsset:
            'assets/images/memoryandhearingtest/memory/level_3/cake.jpg',
      ),
    ],
  ),
  MemoryLevelSpec(
    level: 4,
    categoryName: 'บุคคล',
    totalQuestions: 10,
    memorizeSeconds: 4,
    items: [
      MemoryQuestionItem(
        id: 'l4_1',
        label: 'ตำรวจ',
        fallbackIcon: Icons.person_rounded,
        accentColor: Color(0xFF2C3E50),
        imageAsset:
            'assets/images/memoryandhearingtest/memory/level_4/police.jpg',
      ),
      MemoryQuestionItem(
        id: 'l4_2',
        label: 'พยาบาล',
        fallbackIcon: Icons.face_3_rounded,
        accentColor: Color(0xFF8E44AD),
        imageAsset:
            'assets/images/memoryandhearingtest/memory/level_4/nurse.jpg',
      ),
      MemoryQuestionItem(
        id: 'l4_3',
        label: 'เชฟ',
        fallbackIcon: Icons.face_6_rounded,
        accentColor: Color(0xFF1E8449),
        imageAsset:
            'assets/images/memoryandhearingtest/memory/level_4/chef.png',
      ),
      MemoryQuestionItem(
        id: 'l4_4',
        label: 'ครู',
        fallbackIcon: Icons.elderly_rounded,
        accentColor: Color(0xFFD35400),
        imageAsset:
            'assets/images/memoryandhearingtest/memory/level_4/teacher.jpg',
      ),
    ],
  ),
  MemoryLevelSpec(
    level: 5,
    categoryName: 'ดอกไม้',
    totalQuestions: 10,
    memorizeSeconds: 4,
    items: [
      MemoryQuestionItem(
        id: 'l5_1',
        label: 'ดอกไม้ 1',
        fallbackIcon: Icons.local_florist_rounded,
        accentColor: Color(0xFFD81B60),
        imageAsset:
            'assets/images/memoryandhearingtest/memory/level_5/carnation.png',
      ),
      MemoryQuestionItem(
        id: 'l5_2',
        label: 'ดอกไม้ 2',
        fallbackIcon: Icons.filter_vintage_rounded,
        accentColor: Color(0xFFF39C12),
        imageAsset:
            'assets/images/memoryandhearingtest/memory/level_5/sunflower.png',
      ),
      MemoryQuestionItem(
        id: 'l5_3',
        label: 'ดอกไม้ 3',
        fallbackIcon: Icons.spa_rounded,
        accentColor: Color(0xFFC62828),
        imageAsset:
            'assets/images/memoryandhearingtest/memory/level_5/daisy.jpg',
      ),
      MemoryQuestionItem(
        id: 'l5_4',
        label: 'ดอกไม้ 4',
        fallbackIcon: Icons.eco_rounded,
        accentColor: Color(0xFF558B2F),
        imageAsset:
            'assets/images/memoryandhearingtest/memory/level_5/rose.jpg',
      ),
    ],
  ),
  MemoryLevelSpec(
    level: 6,
    categoryName: 'กราฟิกนามธรรม',
    totalQuestions: 10,
    memorizeSeconds: 5,
    monochromeBlue: true,
    items: [
      MemoryQuestionItem(
        id: 'l6_1',
        label: 'กราฟิก 1',
        fallbackIcon: Icons.hexagon_outlined,
        accentColor: Color(0xFF1B4F9C),
        imageAsset:
            'assets/images/memoryandhearingtest/memory/level_6/graphic1.jpeg',
      ),
      MemoryQuestionItem(
        id: 'l6_2',
        label: 'กราฟิก 2',
        fallbackIcon: Icons.pentagon_outlined,
        accentColor: Color(0xFF1B4F9C),
        imageAsset:
            'assets/images/memoryandhearingtest/memory/level_6/graphic2.jpeg',
      ),
      MemoryQuestionItem(
        id: 'l6_3',
        label: 'กราฟิก 3',
        fallbackIcon: Icons.adjust_rounded,
        accentColor: Color(0xFF1B4F9C),
        imageAsset:
            'assets/images/memoryandhearingtest/memory/level_6/graphic3.jpeg',
      ),
      MemoryQuestionItem(
        id: 'l6_4',
        label: 'กราฟิก 4',
        fallbackIcon: Icons.diamond_outlined,
        accentColor: Color(0xFF1B4F9C),
        imageAsset:
            'assets/images/memoryandhearingtest/memory/level_6/graphic4.jpeg',
      ),
    ],
  ),
];
