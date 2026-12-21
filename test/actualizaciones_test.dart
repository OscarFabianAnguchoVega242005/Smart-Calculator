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
          'tag_name': 'smart-calculator-v2.0.1',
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
                    'mis-aplicaciones-apk/releases/download/'
                    'smart-calculator-v1.0.9/SmartCalculator.apk.sha256',
            'digest': 'sha256:ffff',
            'size': 80,
          },
          {
            'name': 'SmartCalculator.apk',
            'browser_download_url':
                'https://github.com/OscarFabianAnguchoVega242005/'
                    'mis-aplicaciones-apk/releases/download/'
                    'smart-calculator-v1.0.9/SmartCalculator.apk',
            'digest': 'sha256:aab350eec0ffee',
            'size': 35103530,
          },
        ],
      })!;
      expect(
        v.urlApk,
        'https://github.com/OscarFabianAnguchoVega242005/'
        'mis-aplicaciones-apk/releases/download/'
        'smart-calculator-v1.0.9/SmartCalculator.apk',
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

      // Ni siquiera el repo propio anterior: solo el central configurado.
      final otroRepo = Actualizaciones.desdeRelease({
        'name': 'Smart Calculator 1.0.9',
        'tag_name': 'smart-calculator-v1.0.9',
        'assets': [
          {
            'name': 'SmartCalculator.apk',
            'browser_download_url':
                'https://github.com/OscarFabianAnguchoVega242005/'
                    'Smart-Calculator/releases/download/v1.0.9/'
                    'SmartCalculator.apk',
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
                    'mis-aplicaciones-apk/releases/download/'
                    'smart-calculator-v1.0.9/SmartCalculator.apk',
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

  group('masReciente (repo central compartido)', () {
    Map<String, dynamic> release(
      String tag, {
      bool draft = false,
      bool prerelease = false,
    }) {
      return <String, dynamic>{
        'name': 'Smart Calculator',
        'tag_name': tag,
        'draft': draft,
        'prerelease': prerelease,
      };
    }

    test('elige la versión más alta solo de esta app', () {
      final mejor = Actualizaciones.masReciente(<dynamic>[
        release('gestor-dinero-v9.9.9'),
        release('smart-calculator-v1.0.9'),
        release('smart-calculator-v1.0.10'),
        release('Rapido-cobro-v3.0.0'),
        'no-es-un-mapa',
      ]);
      expect(mejor!.version, '1.0.10');
    });

    test('ignora borradores y pre-releases', () {
      final mejor = Actualizaciones.masReciente(<dynamic>[
        release('smart-calculator-v9.9.9', draft: true),
        release('smart-calculator-v8.8.8', prerelease: true),
        release('smart-calculator-v1.2.0'),
      ]);
      expect(mejor!.version, '1.2.0');
    });

    test('sin releases de la app devuelve null', () {
      expect(
        Actualizaciones.masReciente(<dynamic>[
          release('gestor-dinero-v1.1.5'),
        ]),
        isNull,
      );
      expect(Actualizaciones.masReciente(<dynamic>[]), isNull);
    });

    test('el prefijo no distingue mayúsculas en la etiqueta', () {
      final mejor = Actualizaciones.masReciente(<dynamic>[
        release('Smart-Calculator-v1.3.0'),
      ]);
      expect(mejor!.version, '1.3.0');
    });
  });
}
