import 'package:flutter/material.dart';

import '../models/stop.dart';
import '../services/geocoding_service.dart';
import '../services/route_sheet_parser.dart';
import 'map_screen.dart';

class OCRResultScreen extends StatefulWidget {
  const OCRResultScreen({
    super.key,
    required this.recognizedText,
  });

  final String recognizedText;

  @override
  State<OCRResultScreen> createState() => _OCRResultScreenState();
}

class _OCRResultScreenState extends State<OCRResultScreen> {
  late final List<Stop> _stops;

  bool _isGeocoding = false;

  @override
  void initState() {
    super.initState();

    _stops = RouteSheetParser().extractStops(
      widget.recognizedText,
    );
  }

  void _removeStop(int index) {
    setState(() {
      _stops.removeAt(index);

      for (int i = 0; i < _stops.length; i++) {
        _stops[i].sequence = i + 1;
      }
    });
  }

  Future<void> _editStop(int index) async {
    final Stop stop = _stops[index];

    final TextEditingController nameController =
        TextEditingController(text: stop.locationName);

    final TextEditingController addressController =
        TextEditingController(text: stop.address);

    final bool? saveChanges = await showDialog<bool>(
      context: context,
      builder: (BuildContext context) {
        return AlertDialog(
          title: Text(
            'Edit Sheet Stop ${stop.originalSequence}',
          ),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: <Widget>[
                TextField(
                  controller: nameController,
                  decoration: const InputDecoration(
                    labelText: 'Location name',
                    border: OutlineInputBorder(),
                  ),
                ),
                const SizedBox(height: 16),
                TextField(
                  controller: addressController,
                  maxLines: 3,
                  decoration: const InputDecoration(
                    labelText: 'Address',
                    border: OutlineInputBorder(),
                  ),
                ),
              ],
            ),
          ),
          actions: <Widget>[
            TextButton(
              onPressed: () {
                Navigator.of(context).pop(false);
              },
              child: const Text('Cancel'),
            ),
            FilledButton(
              onPressed: () {
                Navigator.of(context).pop(true);
              },
              child: const Text('Save'),
            ),
          ],
        );
      },
    );

    if (saveChanges == true) {
      final String updatedName = nameController.text.trim();
      final String updatedAddress = addressController.text.trim();

      setState(() {
        _stops[index] = stop.copyWith(
          locationName:
              updatedName.isEmpty ? stop.locationName : updatedName,
          address:
              updatedAddress.isEmpty ? stop.address : updatedAddress,
        );
      });
    }

    nameController.dispose();
    addressController.dispose();
  }

  Future<void> _continueToMap() async {
    if (_stops.isEmpty || _isGeocoding) {
      return;
    }

    setState(() {
      _isGeocoding = true;
    });

    final GeocodingService service = GeocodingService();

    try {
      final List<Stop> geocodedStops =
          await service.geocodeStops(_stops);

      if (!mounted) {
        return;
      }

      setState(() {
        _stops
          ..clear()
          ..addAll(geocodedStops);
      });

      await Navigator.of(context).push(
        MaterialPageRoute<void>(
          builder: (BuildContext context) {
            return MapScreen(
              stops: geocodedStops,
            );
          },
        ),
      );
    } on GeocodingException catch (error) {
      if (!mounted) {
        return;
      }

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(error.message),
        ),
      );
    } catch (error) {
      if (!mounted) {
        return;
      }

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Geocoding failed: $error'),
        ),
      );
    } finally {
      service.dispose();

      if (mounted) {
        setState(() {
          _isGeocoding = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text('${_stops.length} Stops Found'),
      ),
      body: SafeArea(
        child: Column(
          children: <Widget>[
            Expanded(
              child: _stops.isEmpty
                  ? const _EmptyResultsView()
                  : ListView.separated(
                      padding: const EdgeInsets.all(16),
                      itemCount: _stops.length,
                      separatorBuilder: (
                        BuildContext context,
                        int index,
                      ) {
                        return const SizedBox(height: 12);
                      },
                      itemBuilder: (
                        BuildContext context,
                        int index,
                      ) {
                        final Stop stop = _stops[index];

                        return Card(
                          elevation: 2,
                          clipBehavior: Clip.antiAlias,
                          child: Padding(
                            padding: const EdgeInsets.all(16),
                            child: Column(
                              crossAxisAlignment:
                                  CrossAxisAlignment.start,
                              children: <Widget>[
                                Row(
                                  children: <Widget>[
                                    _StopBadge(
                                      icon: Icons.route_outlined,
                                      label:
                                          'Route ${stop.sequence}',
                                      backgroundColor:
                                          Theme.of(context)
                                              .colorScheme
                                              .primaryContainer,
                                      foregroundColor:
                                          Theme.of(context)
                                              .colorScheme
                                              .onPrimaryContainer,
                                    ),
                                    const SizedBox(width: 8),
                                    _StopBadge(
                                      icon:
                                          Icons.description_outlined,
                                      label:
                                          'Sheet ${stop.originalSequence}',
                                      backgroundColor:
                                          Theme.of(context)
                                              .colorScheme
                                              .surfaceContainerHighest,
                                      foregroundColor:
                                          Theme.of(context)
                                              .colorScheme
                                              .onSurfaceVariant,
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 16),
                                Text(
                                  stop.locationName,
                                  style: Theme.of(context)
                                      .textTheme
                                      .titleMedium
                                      ?.copyWith(
                                        fontWeight:
                                            FontWeight.w700,
                                      ),
                                ),
                                const SizedBox(height: 8),
                                Row(
                                  crossAxisAlignment:
                                      CrossAxisAlignment.start,
                                  children: <Widget>[
                                    const Padding(
                                      padding:
                                          EdgeInsets.only(top: 2),
                                      child: Icon(
                                        Icons.location_on_outlined,
                                        size: 20,
                                      ),
                                    ),
                                    const SizedBox(width: 8),
                                    Expanded(
                                      child: Text(
                                        stop.address,
                                        style: Theme.of(context)
                                            .textTheme
                                            .bodyMedium,
                                      ),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 12),
                                const Divider(),
                                Row(
                                  mainAxisAlignment:
                                      MainAxisAlignment.end,
                                  children: <Widget>[
                                    TextButton.icon(
                                      onPressed: _isGeocoding
                                          ? null
                                          : () => _editStop(index),
                                      icon: const Icon(
                                        Icons.edit_outlined,
                                      ),
                                      label: const Text('Edit'),
                                    ),
                                    const SizedBox(width: 4),
                                    TextButton.icon(
                                      onPressed: _isGeocoding
                                          ? null
                                          : () => _removeStop(index),
                                      icon: const Icon(
                                        Icons.delete_outline,
                                      ),
                                      label: const Text('Delete'),
                                    ),
                                  ],
                                ),
                              ],
                            ),
                          ),
                        );
                      },
                    ),
            ),
            SafeArea(
              top: false,
              child: Padding(
                padding: const EdgeInsets.fromLTRB(
                  16,
                  8,
                  16,
                  16,
                ),
                child: SizedBox(
                  width: double.infinity,
                  child: FilledButton.icon(
                    onPressed:
                        _isGeocoding || _stops.isEmpty
                            ? null
                            : _continueToMap,
                    icon: _isGeocoding
                        ? const SizedBox(
                            width: 20,
                            height: 20,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                            ),
                          )
                        : const Icon(Icons.map_outlined),
                    label: Text(
                      _isGeocoding
                          ? 'Finding Stops...'
                          : 'Continue to Map',
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _StopBadge extends StatelessWidget {
  const _StopBadge({
    required this.icon,
    required this.label,
    required this.backgroundColor,
    required this.foregroundColor,
  });

  final IconData icon;
  final String label;
  final Color backgroundColor;
  final Color foregroundColor;

  @override
  Widget build(BuildContext context) {
    return Flexible(
      child: Container(
        padding: const EdgeInsets.symmetric(
          horizontal: 10,
          vertical: 7,
        ),
        decoration: BoxDecoration(
          color: backgroundColor,
          borderRadius: BorderRadius.circular(999),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            Icon(
              icon,
              size: 17,
              color: foregroundColor,
            ),
            const SizedBox(width: 6),
            Flexible(
              child: Text(
                label,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  color: foregroundColor,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _EmptyResultsView extends StatelessWidget {
  const _EmptyResultsView();

  @override
  Widget build(BuildContext context) {
    return const Center(
      child: Padding(
        padding: EdgeInsets.all(24),
        child: Text(
          'No stops were found.\n'
          'Try taking a clearer and closer photo.',
          textAlign: TextAlign.center,
          style: TextStyle(fontSize: 17),
        ),
      ),
    );
  }
}