import 'package:flutter_test/flutter_test.dart';
import 'package:routepilot/services/route_sheet_parser.dart';

void main() {
  group('RouteSheetParser', () {
    test('extracts names and addresses from a route sheet', () {
      const String rawText = '''
Location Name
BLAZE CU STILLWATER
TA HUDSON SAFE1
TRUCK SHOP HUDSON SAFE 3
Scheduled Stops
Actual Stops
Address
1801 MARKET DR, STILLWATER, MN
713 HIGHWAY 12, HUDSON, WI
713 HIGHWAY 12, HUDSON, WI
Custodian
''';

      final stops = RouteSheetParser().extractStops(rawText);

      expect(stops.length, 3);

      expect(stops[0].locationName, 'BLAZE CU STILLWATER');
      expect(stops[0].address, '1801 MARKET DR, STILLWATER, MN');

      expect(stops[1].locationName, 'TA HUDSON SAFE1');
      expect(stops[1].address, '713 HIGHWAY 12, HUDSON, WI');

      expect(stops[2].locationName, 'TRUCK SHOP HUDSON SAFE 3');
      expect(stops[2].address, '713 HIGHWAY 12, HUDSON, WI');
    });

    test('keeps separate stops that share an address', () {
      const String rawText = '''
Location Name
TA HUDSON SAFE1
TRUCK SHOP HUDSON SAFE 3
Address
713 HIGHWAY 12, HUDSON, WI
713 HIGHWAY 12, HUDSON, WI
Custodian
''';

      final stops = RouteSheetParser().extractStops(rawText);

      expect(stops.length, 2);
      expect(stops[0].address, stops[1].address);
      expect(stops[0].locationName, isNot(stops[1].locationName));
    });

    test('joins wrapped address lines', () {
      const String rawText = '''
Location Name
WALMART SC 1861
Address
5815 NORELL AVE N, OAK PARK
HEIGHTS, MN
Custodian
''';

      final stops = RouteSheetParser().extractStops(rawText);

      expect(stops.length, 1);
      expect(stops.first.address, '5815 NORELL AVE N, OAK PARK HEIGHTS, MN');
    });

    test('repairs common Wisconsin OCR mistakes', () {
      const String rawText = '''
Location Name
CHIPOTLE 5682
Address
125 QUARRY RD, RIVER FALLS, I
Custodian
''';

      final stops = RouteSheetParser().extractStops(rawText);

      expect(stops.length, 1);
      expect(stops.first.address, '125 QUARRY RD, RIVER FALLS, WI');
    });
  });
}
