import '../models/stop.dart';

class RouteSheetParser {
  static final RegExp _streetNumberPattern = RegExp(
    r'^\d{1,6}\s+[A-Z0-9]',
    caseSensitive: false,
  );

  static final RegExp _standaloneNumberPattern = RegExp(r'^\s*(\d{1,3})\s*$');

  static final RegExp _cityStatePattern = RegExp(
    r'^[A-Z][A-Z .-]+,\s*[A-Z]{1,2}(?:\s+\d{5}(?:-\d{4})?)?$',
    caseSensitive: false,
  );

  static const Set<String> _sectionHeaders = <String>{
    'LOCATION NAME',
    'SCHEDULED STOPS',
    'ACTUAL STOPS',
    'ADDRESS',
    'CUSTODIAN',
    'KEYS',
    'CLOSE',
    'CODE',
    'ROUTE',
    'DRIVER',
    'DATE',
    'PAGE',
  };

  List<Stop> extractStops(String recognizedText) {
    final List<String> lines = _prepareLines(recognizedText);

    if (lines.isEmpty) {
      return <Stop>[];
    }

    final List<String> locationNames = _extractLocationNames(lines);
    final List<String> addresses = _extractAddresses(lines);
    final List<int> printedStopNumbers = _extractPrintedStopNumbers(lines);

    final int stopCount = addresses.length;

    return List<Stop>.generate(stopCount, (int index) {
      final String locationName = index < locationNames.length
          ? locationNames[index]
          : 'Unknown Location';

      final int sheetStopNumber = index < printedStopNumbers.length
          ? printedStopNumbers[index]
          : index + 1;

      return Stop(
        sequence: index + 1,
        originalSequence: sheetStopNumber,
        locationName: locationName,
        address: addresses[index],
      );
    });
  }

  List<String> _prepareLines(String text) {
    return text
        .split(RegExp(r'\r?\n'))
        .map(_normalizeWhitespace)
        .where((String line) => line.isNotEmpty)
        .toList();
  }

  List<String> _extractLocationNames(List<String> lines) {
    final int locationHeaderIndex = _findHeaderIndex(lines, 'LOCATION NAME');

    if (locationHeaderIndex == -1) {
      return <String>[];
    }

    final List<String> names = <String>[];

    for (int index = locationHeaderIndex + 1; index < lines.length; index++) {
      final String line = lines[index];

      if (_isSectionHeader(line)) {
        break;
      }

      if (_standaloneNumberPattern.hasMatch(line)) {
        continue;
      }

      if (_looksLikeAddressStart(line)) {
        break;
      }

      final String normalizedName = _normalizeLocationName(line);

      if (normalizedName != 'Unknown Location') {
        names.add(normalizedName);
      }
    }

    return names;
  }

  List<String> _extractAddresses(List<String> lines) {
    final int addressHeaderIndex = _findHeaderIndex(lines, 'ADDRESS');

    final int startIndex = addressHeaderIndex == -1
        ? 0
        : addressHeaderIndex + 1;

    final List<String> addresses = <String>[];

    int index = startIndex;

    while (index < lines.length) {
      final String line = lines[index];

      if (_isSectionHeader(line)) {
        if (addressHeaderIndex != -1) {
          break;
        }

        index++;
        continue;
      }

      if (!_looksLikeAddressStart(line)) {
        index++;
        continue;
      }

      String address = line;
      int continuationIndex = index + 1;

      while (continuationIndex < lines.length) {
        final String continuation = lines[continuationIndex];

        if (_isSectionHeader(continuation) ||
            _looksLikeAddressStart(continuation) ||
            !_isAddressContinuation(continuation)) {
          break;
        }

        address = '$address $continuation';
        continuationIndex++;
      }

      addresses.add(_normalizeAddress(address));
      index = continuationIndex;
    }

    return addresses;
  }

  int _findHeaderIndex(List<String> lines, String header) {
    for (int index = 0; index < lines.length; index++) {
      if (lines[index].toUpperCase() == header) {
        return index;
      }
    }

    return -1;
  }

  List<int> _extractPrintedStopNumbers(List<String> lines) {
    final List<int> candidates = <int>[];

    for (final String line in lines) {
      final Match? match = _standaloneNumberPattern.firstMatch(line);

      if (match == null) {
        continue;
      }

      final int? value = int.tryParse(match.group(1)!);

      if (value == null || value <= 0 || value > 200) {
        continue;
      }

      candidates.add(value);
    }

    if (candidates.isEmpty) {
      return <int>[];
    }

    return _findBestIncreasingSequence(candidates);
  }

  List<int> _findBestIncreasingSequence(List<int> numbers) {
    List<int> bestSequence = <int>[];

    for (int start = 0; start < numbers.length; start++) {
      final List<int> sequence = <int>[numbers[start]];
      int previous = numbers[start];

      for (int index = start + 1; index < numbers.length; index++) {
        final int current = numbers[index];
        final int difference = current - previous;

        if (difference > 0 && difference <= 10) {
          sequence.add(current);
          previous = current;
        }
      }

      if (sequence.length > bestSequence.length) {
        bestSequence = sequence;
      }
    }

    return bestSequence;
  }

  bool _looksLikeAddressStart(String line) {
    return _streetNumberPattern.hasMatch(line);
  }

  bool _isAddressContinuation(String line) {
    final String upper = line.toUpperCase();

    if (_looksLikeAddressStart(upper)) {
      return false;
    }

    if (_standaloneNumberPattern.hasMatch(upper)) {
      return false;
    }

    if (_cityStatePattern.hasMatch(upper)) {
      return true;
    }

    if (RegExp(
      r'^(APT|BLDG|BUILDING|FLOOR|FL|LOT|ROOM|RM|STE|SUITE|UNIT)\b',
    ).hasMatch(upper)) {
      return true;
    }

    if (RegExp(r'^(HEIGHTS|OAK PARK HEIGHTS)\b').hasMatch(upper)) {
      return true;
    }

    return false;
  }

  bool _isSectionHeader(String line) {
    return _sectionHeaders.contains(line.toUpperCase());
  }

  String _normalizeAddress(String address) {
    String result = _normalizeWhitespace(address).toUpperCase();

    result = result.replaceAll(RegExp(r',\s*I$'), ', WI');

    result = result.replaceAll(RegExp(r',\s*W$'), ', WI');

    result = result.replaceAllMapped(
      RegExp(r'\bI\s+(\d{5}(?:-\d{4})?)$'),
      (Match match) => 'WI ${match.group(1)}',
    );

    result = result.replaceAllMapped(
      RegExp(r'\bW\s+(\d{5}(?:-\d{4})?)$'),
      (Match match) => 'WI ${match.group(1)}',
    );

    result = result.replaceAll(RegExp(r'\s+,'), ',');

    result = result.replaceAll(RegExp(r',(?=\S)'), ', ');

    return _normalizeWhitespace(result);
  }

  String _normalizeLocationName(String name) {
    String result = _normalizeWhitespace(name);

    result = result.replaceAll(RegExp(r'^[^A-Za-z0-9]+'), '');

    result = result.replaceAll(RegExp(r'[^A-Za-z0-9)]+$'), '');

    return result.isEmpty ? 'Unknown Location' : result;
  }

  String _normalizeWhitespace(String value) {
    return value.trim().replaceAll(RegExp(r'\s+'), ' ');
  }
}
