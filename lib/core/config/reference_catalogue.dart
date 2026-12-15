import 'dart:convert';

import 'package:flutter/services.dart';

class ReferenceItem {
  const ReferenceItem({required this.id, required this.name, this.nameAr});

  final String id;
  final String name;
  final String? nameAr;

  String get localizedName => nameAr ?? name;
}

class ReferenceCatalogue {
  const ReferenceCatalogue({
    required this.version,
    required this.serviceCategories,
    required this.governorates,
  });

  static const assetPath = 'shared/reference_data/catalogue.v1.json';
  static const _expectedCounts = <String, int>{
    'serviceCategories': 10,
    'governorates': 27,
  };

  final int version;
  final List<ReferenceItem> serviceCategories;
  final List<ReferenceItem> governorates;

  static Future<ReferenceCatalogue> load({AssetBundle? bundle}) async {
    final decoded = jsonDecode(
      await (bundle ?? rootBundle).loadString(assetPath),
    );
    if (decoded is! Map<String, dynamic> || decoded['version'] != 1) {
      throw const FormatException('Unsupported or invalid reference catalogue');
    }

    return ReferenceCatalogue(
      version: 1,
      serviceCategories: _parseItems(
        decoded['serviceCategories'],
        'serviceCategories',
      ),
      governorates: _parseItems(decoded['governorates'], 'governorates'),
    );
  }

  static List<ReferenceItem> _parseItems(Object? value, String field) {
    final expectedCount = _expectedCounts[field]!;
    if (value is! List || value.length != expectedCount) {
      throw FormatException(
        'Reference catalogue field "$field" must contain $expectedCount entries',
      );
    }

    final items = <ReferenceItem>[];
    for (final entry in value) {
      if (entry is! Map<String, dynamic>) {
        throw FormatException(
          'Reference catalogue field "$field" has an invalid item',
        );
      }
      final id = entry['id'];
      final name = entry['name'];
      final nameAr = entry['nameAr'];
      if (id is! String ||
          id.trim().isEmpty ||
          name is! String ||
          name.trim().isEmpty ||
          (nameAr != null && (nameAr is! String || nameAr.trim().isEmpty))) {
        throw FormatException(
          'Reference catalogue field "$field" has invalid item values',
        );
      }
      items.add(ReferenceItem(id: id, name: name, nameAr: nameAr as String?));
    }

    if (items.map((item) => item.id).toSet().length != items.length) {
      throw FormatException(
        'Reference catalogue field "$field" contains duplicate ids',
      );
    }
    return List.unmodifiable(items);
  }
}
