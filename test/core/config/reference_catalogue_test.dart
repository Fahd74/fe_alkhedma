import 'package:fe_alkhedma/core/config/reference_catalogue.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test(
    'loads the canonical service categories and governorates asset',
    () async {
      final catalogue = await ReferenceCatalogue.load();

      expect(catalogue.version, 1);
      expect(catalogue.serviceCategories, hasLength(10));
      expect(catalogue.governorates, hasLength(27));
      expect(
        catalogue.serviceCategories.map((item) => item.id),
        contains('cat-plumbing'),
      );
      expect(
        catalogue.serviceCategories
            .firstWhere((item) => item.id == 'cat-plumbing')
            .localizedName,
        'سباكة',
      );
      expect(
        catalogue.governorates.map((item) => item.id),
        contains('gov-cairo'),
      );
      expect(
        catalogue.governorates
            .firstWhere((item) => item.id == 'gov-cairo')
            .localizedName,
        'القاهرة',
      );
      expect(
        () =>
            catalogue.governorates.add(const ReferenceItem(id: 'x', name: 'x')),
        throwsUnsupportedError,
      );
    },
  );
}
