class LocalFoodItem {
  const LocalFoodItem({
    required this.nameAr,
    required this.nameEn,
    required this.categoryAr,
    required this.categoryEn,
  });

  final String nameAr;
  final String nameEn;
  final String categoryAr;
  final String categoryEn;

  String displayName(bool isArabic) => isArabic ? nameAr : nameEn;
  String displayCategory(bool isArabic) => isArabic ? categoryAr : categoryEn;
}

abstract final class LocalFoodsCatalog {
  static const List<LocalFoodItem> items = [
    LocalFoodItem(
      nameAr: 'شاورما دجاج عربي (مع ثوم وبطاطس)',
      nameEn: 'Arabic Chicken Shawarma Plate',
      categoryAr: 'مطاعم عربية',
      categoryEn: 'Middle Eastern',
    ),
    LocalFoodItem(
      nameAr: 'برجر دجاج مشوي',
      nameEn: 'Grilled Chicken Burger',
      categoryAr: 'وجبات سريعة',
      categoryEn: 'Fast Food',
    ),
    LocalFoodItem(
      nameAr: 'برجر لحم دبل بالجبنة',
      nameEn: 'Double Beef Cheeseburger',
      categoryAr: 'وجبات سريعة',
      categoryEn: 'Fast Food',
    ),
    LocalFoodItem(
      nameAr: 'كبسة دجاج مشوي (طبق متوسط)',
      nameEn: 'Grilled Chicken Kabsa (Medium Plate)',
      categoryAr: 'أطباق رئيسية',
      categoryEn: 'Traditional',
    ),
    LocalFoodItem(
      nameAr: 'شيش طاووق مع خبز وسلطة',
      nameEn: 'Shish Tawook with Pita & Salad',
      categoryAr: 'مشويات',
      categoryEn: 'Grill',
    ),
    LocalFoodItem(
      nameAr: 'سلطة سيزر بالدجاج المشوي',
      nameEn: 'Grilled Chicken Caesar Salad',
      categoryAr: 'سلطات',
      categoryEn: 'Salads',
    ),
    LocalFoodItem(
      nameAr: 'ساندويتش فلافل بالطحينة',
      nameEn: 'Falafel Wrap with Tahini',
      categoryAr: 'مطاعم شعبية',
      categoryEn: 'Street Food',
    ),
    LocalFoodItem(
      nameAr: 'بيك مسحب 7 قطع',
      nameEn: 'Crispy Chicken Nuggets (7 pcs)',
      categoryAr: 'سلاسل محلية',
      categoryEn: 'Local Chains',
    ),
    LocalFoodItem(
      nameAr: 'بوكي بول سلمون وأرز بني',
      nameEn: 'Salmon Poke Bowl with Brown Rice',
      categoryAr: 'صحي',
      categoryEn: 'Healthy Bowls',
    ),
    LocalFoodItem(
      nameAr: 'شوفان بالبروتين والتوت',
      nameEn: 'Protein Oatmeal with Berries',
      categoryAr: 'فطور',
      categoryEn: 'Breakfast',
    ),
  ];
}
