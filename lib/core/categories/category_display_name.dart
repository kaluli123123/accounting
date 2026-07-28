import '../../l10n/app_localizations.dart';
import 'domain/category.dart';

/// 返回默认分类的本地化名称；用户自建分类保留其原始名称。
String categoryDisplayName(AppLocalizations l10n, Category category) {
  return switch (category.id) {
    'food' => l10n.seedCategoryFood,
    'transport' => l10n.seedCategoryTransport,
    'housing' => l10n.seedCategoryHousing,
    'communication' => l10n.seedCategoryCommunication,
    'clothing' => l10n.seedCategoryClothing,
    'entertainment' => l10n.seedCategoryEntertainment,
    'health' => l10n.seedCategoryHealth,
    'education' => l10n.seedCategoryEducation,
    _ => category.name,
  };
}

/// 返回默认二级分类的本地化名称；用户自建分类保留其原始名称。
String subcategoryDisplayName(AppLocalizations l10n, Subcategory subcategory) {
  return switch (subcategory.id) {
    'food_meal' => l10n.seedSubcategoryFoodMeal,
    'food_drink' => l10n.seedSubcategoryFoodDrink,
    'food_snack' => l10n.seedSubcategoryFoodSnack,
    'food_other' => l10n.seedSubcategoryFoodOther,
    'transport_bus' => l10n.seedSubcategoryTransportBus,
    'transport_taxi' => l10n.seedSubcategoryTransportTaxi,
    'transport_fuel' => l10n.seedSubcategoryTransportFuel,
    'transport_parking' => l10n.seedSubcategoryTransportParking,
    'housing_rent' => l10n.seedSubcategoryHousingRent,
    'housing_utility' => l10n.seedSubcategoryHousingUtility,
    'housing_daily' => l10n.seedSubcategoryHousingDaily,
    'housing_repair' => l10n.seedSubcategoryHousingRepair,
    'comm_phone' => l10n.seedSubcategoryCommunicationPhone,
    'comm_internet' => l10n.seedSubcategoryCommunicationInternet,
    'comm_social' => l10n.seedSubcategoryCommunicationSocial,
    'comm_gift' => l10n.seedSubcategoryCommunicationGift,
    'clothing_wear' => l10n.seedSubcategoryClothingWear,
    'clothing_beauty' => l10n.seedSubcategoryClothingBeauty,
    'clothing_accessory' => l10n.seedSubcategoryClothingAccessory,
    'clothing_care' => l10n.seedSubcategoryClothingCare,
    'ent_movie' => l10n.seedSubcategoryEntertainmentMovie,
    'ent_game' => l10n.seedSubcategoryEntertainmentGame,
    'ent_travel' => l10n.seedSubcategoryEntertainmentTravel,
    'ent_sport' => l10n.seedSubcategoryEntertainmentSport,
    'health_medicine' => l10n.seedSubcategoryHealthMedicine,
    'health_clinic' => l10n.seedSubcategoryHealthClinic,
    'health_insurance' => l10n.seedSubcategoryHealthInsurance,
    'health_care' => l10n.seedSubcategoryHealthCare,
    'edu_book' => l10n.seedSubcategoryEducationBook,
    'edu_course' => l10n.seedSubcategoryEducationCourse,
    'edu_training' => l10n.seedSubcategoryEducationTraining,
    'edu_exam' => l10n.seedSubcategoryEducationExam,
    _ => subcategory.name,
  };
}
