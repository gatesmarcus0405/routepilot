import 'dart:async';

import 'package:flutter/material.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';

import '../models/stop.dart';

class MapScreen extends StatefulWidget {
  const MapScreen({
    super.key,
    required this.stops,
  });

  final List<Stop> stops;

  @override
  State<MapScreen> createState() => _MapScreenState();
}

class _MapScreenState extends State<MapScreen> {
  GoogleMapController? _mapController;

  Set<Marker> get _markers {
    final Set<Marker> markers = <Marker>{};

    for (final Stop stop in widget.stops) {
      final double? latitude = stop.latitude;
      final double? longitude = stop.longitude;

      if (latitude == null || longitude == null) {
        continue;
      }

      markers.add(
        Marker(
          markerId: MarkerId('stop_${stop.sequence}'),
          position: LatLng(latitude, longitude),
          infoWindow: InfoWindow(
            title: '${stop.sequence}. ${stop.locationName}',
            snippet:
                'Sheet stop ${stop.originalSequence} • ${stop.address}',
          ),
        ),
      );
    }

    return markers;
  }

  List<Stop> get _validStops {
    return widget.stops.where((Stop stop) {
      return stop.latitude != null && stop.longitude != null;
    }).toList();
  }

  LatLng get _initialPosition {
    final List<Stop> stops = _validStops;

    if (stops.isEmpty) {
      return const LatLng(44.9778, -93.2650);
    }

    return LatLng(
      stops.first.latitude!,
      stops.first.longitude!,
    );
  }

  Future<void> _fitAllMarkers() async {
    final GoogleMapController? controller = _mapController;
    final List<Stop> stops = _validStops;

    if (controller == null || stops.isEmpty) {
      return;
    }

    if (stops.length == 1) {
      await controller.animateCamera(
        CameraUpdate.newLatLngZoom(
          LatLng(
            stops.first.latitude!,
            stops.first.longitude!,
          ),
          15,
        ),
      );

      return;
    }

    double minimumLatitude = stops.first.latitude!;
    double maximumLatitude = stops.first.latitude!;
    double minimumLongitude = stops.first.longitude!;
    double maximumLongitude = stops.first.longitude!;

    for (final Stop stop in stops.skip(1)) {
      final double latitude = stop.latitude!;
      final double longitude = stop.longitude!;

      if (latitude < minimumLatitude) {
        minimumLatitude = latitude;
      }

      if (latitude > maximumLatitude) {
        maximumLatitude = latitude;
      }

      if (longitude < minimumLongitude) {
        minimumLongitude = longitude;
      }

      if (longitude > maximumLongitude) {
        maximumLongitude = longitude;
      }
    }

    final LatLngBounds bounds = LatLngBounds(
      southwest: LatLng(
        minimumLatitude,
        minimumLongitude,
      ),
      northeast: LatLng(
        maximumLatitude,
        maximumLongitude,
      ),
    );

    await controller.animateCamera(
      CameraUpdate.newLatLngBounds(bounds, 70),
    );
  }

  void _openStopList() {
    showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      isScrollControlled: true,
      builder: (BuildContext context) {
        return DraggableScrollableSheet(
          expand: false,
          initialChildSize: 0.55,
          minChildSize: 0.25,
          maxChildSize: 0.9,
          builder: (
            BuildContext context,
            ScrollController scrollController,
          ) {
            return Column(
              children: <Widget>[
                Padding(
                  padding: const EdgeInsets.fromLTRB(
                    20,
                    4,
                    20,
                    12,
                  ),
                  child: Row(
                    children: <Widget>[
                      const Expanded(
                        child: Text(
                          'Route Stops',
                          style: TextStyle(
                            fontSize: 20,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                      Text('${widget.stops.length} total'),
                    ],
                  ),
                ),
                const Divider(height: 1),
                Expanded(
                  child: ListView.separated(
                    controller: scrollController,
                    itemCount: widget.stops.length,
                    separatorBuilder: (
                      BuildContext context,
                      int index,
                    ) {
                      return const Divider(height: 1);
                    },
                    itemBuilder: (
                      BuildContext context,
                      int index,
                    ) {
                      final Stop stop = widget.stops[index];

                      final bool hasCoordinates =
                          stop.latitude != null &&
                          stop.longitude != null;

                      return ListTile(
                        leading: CircleAvatar(
                          child: Text('${stop.sequence}'),
                        ),
                        title: Text(
                          stop.locationName,
                          style: const TextStyle(
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        subtitle: Text(
                          'Sheet stop ${stop.originalSequence}\n'
                          '${stop.address}',
                        ),
                        trailing: Icon(
                          hasCoordinates
                              ? Icons.location_on_outlined
                              : Icons.location_off_outlined,
                        ),
                        onTap: hasCoordinates
                            ? () async {
                                Navigator.of(context).pop();

                                final GoogleMapController? controller =
                                    _mapController;

                                if (controller == null) {
                                  return;
                                }

                                await controller.animateCamera(
                                  CameraUpdate.newLatLngZoom(
                                    LatLng(
                                      stop.latitude!,
                                      stop.longitude!,
                                    ),
                                    16,
                                  ),
                                );

                                await controller.showMarkerInfoWindow(
                                  MarkerId(
                                    'stop_${stop.sequence}',
                                  ),
                                );
                              }
                            : null,
                      );
                    },
                  ),
                ),
              ],
            );
          },
        );
      },
    );
  }

  @override
  void dispose() {
    _mapController?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final int mappedCount = _validStops.length;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Route Map'),
        actions: <Widget>[
          IconButton(
            tooltip: 'Show all stops',
            onPressed: _fitAllMarkers,
            icon: const Icon(
              Icons.center_focus_strong,
            ),
          ),
          IconButton(
            tooltip: 'View stop list',
            onPressed: _openStopList,
            icon: const Icon(Icons.list_alt),
          ),
        ],
      ),
      body: Stack(
        children: <Widget>[
          GoogleMap(
            initialCameraPosition: CameraPosition(
              target: _initialPosition,
              zoom: 11,
            ),
            markers: _markers,
            mapType: MapType.normal,
            compassEnabled: true,
            mapToolbarEnabled: true,
            zoomControlsEnabled: false,
            onMapCreated: (
              GoogleMapController controller,
            ) {
              _mapController = controller;

              WidgetsBinding.instance.addPostFrameCallback(
                (_) {
                  _fitAllMarkers();
                },
              );
            },
          ),
          Positioned(
            left: 16,
            right: 16,
            top: 16,
            child: Card(
              elevation: 4,
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 12,
                ),
                child: Row(
                  children: <Widget>[
                    const Icon(Icons.route_outlined),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Text(
                        '$mappedCount of '
                        '${widget.stops.length} stops mapped',
                        style: const TextStyle(
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _openStopList,
        icon: const Icon(
          Icons.format_list_numbered,
        ),
        label: const Text('Stops'),
      ),
    );
  }
}