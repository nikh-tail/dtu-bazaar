/// Official DTU hostel lists grouped by gender.
abstract final class DtuHostels {
  static const List<String> male = [
    'Type-II Hostel',
    'Aryabhatta',
    'Bhaskaracharya',
    'Sir C. V. Raman',
    'Sir J. C. Bose',
    'Varahmihir',
    'Sir Visvesvaraya',
    'Homi Jehangir Bhabha',
    'Ramanujan',
    'Dr. APJ Abdul Kalam',
  ];

  static const List<String> female = [
    'Sister Nivedita',
    'Kalpana Chawla',
    'Virangana Lakshmibai Block 1',
    'Virangana Lakshmibai Block 2',
  ];

  static List<String> forGender(String? gender) {
    return switch (gender) {
      'male' => male,
      'female' => female,
      _ => const [],
    };
  }

  static bool isValidForGender({
    required String? gender,
    required String? hostel,
  }) {
    if (hostel == null) return false;
    return forGender(gender).contains(hostel);
  }
}
