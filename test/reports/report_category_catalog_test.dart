import 'package:flutter_test/flutter_test.dart';
import 'package:zita_conecta/reports/report_category_catalog.dart';

void main() {
  test('sin catálogo guardado usa las categorías predeterminadas', () {
    expect(parseCategoryNames(null), defaultReportCategories);
    expect(parseCategoryNames({'names': <String>[]}), defaultReportCategories);
  });

  test('lee y limpia la lista guardada', () {
    expect(
      parseCategoryNames({
        'names': [' Baches ', '', 3, 'Árboles caídos'],
      }),
      ['Baches', 'Árboles caídos'],
    );
  });

  test('valida longitud y duplicados sin importar mayúsculas', () {
    const current = ['Baches', 'Basura'];
    expect(validateCategoryName('B', current), isNotNull);
    expect(validateCategoryName('basura', current), isNotNull);
    expect(validateCategoryName('Basura', current, editing: 'Basura'), isNull);
    expect(validateCategoryName('Árboles caídos', current), isNull);
  });
}
