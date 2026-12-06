import 'package:shared_preferences/shared_preferences.dart';

class MerchantProfile {
  final String name;
  final String businessName;
  final String locale;

  const MerchantProfile({
    required this.name,
    required this.businessName,
    required this.locale,
  });

  static const defaults = MerchantProfile(
    name: 'Abhisek',
    businessName: 'AJ Store',
    locale: 'en_IN',
  );
}

class ProfileService {
  static const _nameKey = 'vaanisetu_merchant_name_v1';
  static const _businessKey = 'vaanisetu_business_name_v1';
  static const _localeKey = 'vaanisetu_preferred_locale_v1';

  Future<MerchantProfile?> load() async {
    final prefs = await SharedPreferences.getInstance();
    final name = prefs.getString(_nameKey);
    final business = prefs.getString(_businessKey);
    if (name == null || business == null) return null;

    // Odia is temporarily disabled for the prototype. Migrate saved profiles.
    final savedLocale = prefs.getString(_localeKey) ?? 'en_IN';
    final locale = savedLocale == 'hi_IN' ? 'hi_IN' : 'en_IN';
    if (savedLocale != locale) {
      await prefs.setString(_localeKey, locale);
    }

    return MerchantProfile(
      name: name,
      businessName: business,
      locale: locale,
    );
  }

  Future<void> save(MerchantProfile profile) async {
    final prefs = await SharedPreferences.getInstance();
    final locale = profile.locale == 'hi_IN' ? 'hi_IN' : 'en_IN';
    await prefs.setString(_nameKey, profile.name);
    await prefs.setString(_businessKey, profile.businessName);
    await prefs.setString(_localeKey, locale);
  }
}
