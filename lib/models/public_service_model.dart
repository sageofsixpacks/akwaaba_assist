import 'app_language.dart';

/// Represents one of the 6 bounded Ghanaian public services (AGENTS.md Rule 3 & 4).
///
/// All localized fields use `Map<String, String>` keyed by ISO 639-3 codes
/// (`eng`, `twi`, and extensible to `gaa`, `ewe`, `hau` without schema changes).
class PublicServiceModel {
  final String id;
  final String code;
  final String icon;
  final String colorHex;
  final Map<String, String> name;
  final Map<String, String> agency;
  final Map<String, String> shortDescription;
  final String officialSourceUrl;
  final String lastVerifiedDate;
  final String? ussdCode;

  const PublicServiceModel({
    required this.id,
    required this.code,
    required this.icon,
    required this.colorHex,
    required this.name,
    required this.agency,
    required this.shortDescription,
    required this.officialSourceUrl,
    required this.lastVerifiedDate,
    this.ussdCode,
  });

  String localizedName(String lang) => AppLanguage.resolve(name, lang);
  String localizedAgency(String lang) => AppLanguage.resolve(agency, lang);
  String localizedDescription(String lang) =>
      AppLanguage.resolve(shortDescription, lang);

  factory PublicServiceModel.fromJson(Map<String, dynamic> json) {
    return PublicServiceModel(
      id: json['id'] as String,
      code: json['code'] as String,
      icon: json['icon'] as String? ?? 'info_outline',
      colorHex: json['color_hex'] as String? ?? '#006B3F',
      name: _toStringMap(json['name']),
      agency: _toStringMap(json['agency']),
      shortDescription: _toStringMap(json['short_description']),
      officialSourceUrl: json['official_source_url'] as String,
      lastVerifiedDate: json['last_verified_date'] as String,
      ussdCode: json['ussd_code'] as String?,
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'code': code,
        'icon': icon,
        'color_hex': colorHex,
        'name': name,
        'agency': agency,
        'short_description': shortDescription,
        'official_source_url': officialSourceUrl,
        'last_verified_date': lastVerifiedDate,
        'ussd_code': ussdCode,
      };

  static Map<String, String> _toStringMap(dynamic raw) {
    if (raw is Map) {
      return raw.map(
        (key, value) => MapEntry(key.toString(), value?.toString() ?? ''),
      );
    }
    return const {};
  }
}
