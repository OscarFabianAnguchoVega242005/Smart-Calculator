import 'package:flutter_test/flutter_test.dart';
import 'package:smart_calculator/services/actualizaciones.dart';

void main() {
  group('comparar', () {
    test('compara versiones por número, no por texto', () {
      expect(Actualizaciones.comparar('1.0.10', '1.0.9'), greaterThan(0));
      expect(Actualizaciones.comparar('1.0.6', '1.0.6'), 0);
      expect(Actualizaciones.comparar('v1.1', '1.0.9'), greaterThan(0));
      expect(Actualizaciones.comparar('1.0.5', '1.0.6'), lessThan(0));
    });
  });

  group('desdeRelease', () {
    test('lee la versión del título de la release', () {
      final v = Actualizaciones.desdeRelease({
        'name': 'Smart Calculator 1.0.6',
        'tag_name': 'v1.0.6',
        'body': 'Notas',
      });
      expect(v!.version, '1.0.6');
      expect(v.notas, 'Notas');
    });

    test('si el título no trae versión usa la etiqueta', () {
      expect(
        Actualizaciones.desdeRelease({
          'name': 'Smart Calculator',
          'tag_name': 'v2.0.1',
        })!
            .version,
        '2.0.1',
      );
      expect(
        Actualizaciones.desdeRelease({'name': 'x', 'tag_name': 'beta'}),
        isNull,
      );
    });

    test('toma la URL directa y el SHA-256 del APK de la release', () {
      final v = Actualizaciones.desdeRelease({
        'name': 'Smart Calculator 1.0.9',
        'tag_name': 'v1.0.9',
        'assets': [
          {
            'name': 'SmartCalculator.apk.sha256',
            'browser_download_url':
                'https://github.com/OscarFabianAnguchoVega242005/'
                    'Smart-Calculator/releases/download/v1.0.9/'
                    'SmartCalculator.apk.sha256',
            'digest': 'sha256:ffff',
            'size': 80,
          },
          {
            'name': 'SmartCalculator.apk',
            'browser_download_url':
                'https://github.com/OscarFabianAnguchoVega242005/'
                    'Smart-Calculator/releases/download/v1.0.9/'
                    'SmartCalculator.apk',
            'digest': 'sha256:aab350eec0ffee',
            'size': 35103530,
          },
        ],
      })!;
      expect(
        v.urlApk,
        'https://github.com/OscarFabianAnguchoVega242005/'
        'Smart-Calculator/releases/download/v1.0.9/SmartCalculator.apk',
      );
      expect(v.sha256, 'aab350eec0ffee');
      expect(v.tamano, 35103530);
      expect(Actualizaciones.descargaDirectaDisponible(v), isTrue);
    });

    test('rechaza URLs fuera de las releases de este repo', () {
      final v = Actualizaciones.desdeRelease({
        'name': 'Smart Calculator 1.0.9',
        'tag_name': 'v1.0.9',
        'assets': [
          {
            'name': 'SmartCalculator.apk',
            'browser_download_url': 'https://evil.example/SmartCalculator.apk',
            'digest': 'sha256:aab350ee',
            'size': 100,
          },
        ],
      })!;
      expect(v.urlApk, isNull);
      expect(Actualizaciones.descargaDirectaDisponible(v), isFalse);

      final otroRepo = Actualizaciones.desdeRelease({
        'name': 'Smart Calculator 1.0.9',
        'tag_name': 'v1.0.9',
        'assets': [
          {
            'name': 'SmartCalculator.apk',
            'browser_download_url':
                'https://github.com/alguien/otro-repo/releases/download/'
                    'v1.0.9/SmartCalculator.apk',
            'digest': 'sha256:aab350ee',
            'size': 100,
          },
        ],
      })!;
      expect(otroRepo.urlApk, isNull);
    });

    test('sin SHA-256 no hay instalación directa', () {
      final v = Actualizaciones.desdeRelease({
        'name': 'Smart Calculator 1.0.9',
        'tag_name': 'v1.0.9',
        'assets': [
          {
            'name': 'SmartCalculator.apk',
            'browser_download_url':
                'https://github.com/OscarFabianAnguchoVega242005/'
                    'Smart-Calculator/releases/download/v1.0.9/'
                    'SmartCalculator.apk',
            'size': 100,
          },
        ],
      })!;
      expect(v.urlApk, isNotNull);
      expect(v.sha256, isNull);
      expect(Actualizaciones.descargaDirectaDisponible(v), isFalse);
    });

    test('sin APK en la release no hay descarga directa', () {
      final v = Actualizaciones.desdeRelease({
        'name': 'Smart Calculator 1.0.9',
      })!;
      expect(v.urlApk, isNull);
      expect(v.sha256, isNull);
      expect(Actualizaciones.descargaDirectaDisponible(v), isFalse);
    });
  });
}
