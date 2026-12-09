import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';
import 'package:provider/provider.dart';

import '../../core/constants/app_config.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_theme.dart';
import '../../core/widgets/app_button.dart';
import '../../data/repositories/geocoding_repository.dart';
import '../../models/picked_location.dart';
import '../../viewmodels/location_picker_viewmodel.dart';

/// Full screen map. Pops with a [PickedLocation], or null if cancelled.
class LocationPickerView extends StatelessWidget {
  const LocationPickerView({super.key, this.initial});

  final PickedLocation? initial;

  @override
  Widget build(BuildContext context) {
    return ChangeNotifierProvider<LocationPickerViewModel>(
      create: (ctx) => LocationPickerViewModel(
        ctx.read<GeocodingRepository>(),
        initial: initial,
      ),
      child: const _PickerBody(),
    );
  }
}

class _PickerBody extends StatefulWidget {
  const _PickerBody();

  @override
  State<_PickerBody> createState() => _PickerBodyState();
}

class _PickerBodyState extends State<_PickerBody> {
  final MapController _map = MapController();

  @override
  void dispose() {
    _map.dispose();
    super.dispose();
  }

  void _zoom(double delta) {
    final camera = _map.camera;
    _map.move(camera.center, (camera.zoom + delta).clamp(3, 19).toDouble());
  }

  @override
  Widget build(BuildContext context) {
    final vm = context.watch<LocationPickerViewModel>();
    final center = vm.hasPoint
        ? LatLng(vm.latitude!, vm.longitude!)
        : const LatLng(AppConfig.campusLatitude, AppConfig.campusLongitude);

    return Scaffold(
      appBar: AppBar(title: const Text('Pin location')),
      body: Column(
        children: [
          Expanded(
            child: Stack(
              children: [
                FlutterMap(
                  mapController: _map,
                  options: MapOptions(
                    initialCenter: center,
                    initialZoom: AppConfig.defaultMapZoom,
                    minZoom: 3,
                    maxZoom: 19,
                    interactionOptions: InteractionOptions(
                      flags: InteractiveFlag.all & ~InteractiveFlag.rotate,
                    ),
                    onTap: (tapPosition, point) =>
                        vm.selectPoint(point.latitude, point.longitude),
                  ),
                  children: [
                    TileLayer(
                      urlTemplate:
                          'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
                      userAgentPackageName: AppConfig.appPackageName,
                    ),
                    if (vm.hasPoint)
                      MarkerLayer(
                        markers: [
                          Marker(
                            point: LatLng(vm.latitude!, vm.longitude!),
                            width: 44,
                            height: 44,
                            alignment: Alignment.topCenter,
                            child: const Icon(Icons.location_on,
                                size: 44, color: AppColors.accent),
                          ),
                        ],
                      ),
                    RichAttributionWidget(
                      attributions: [
                        TextSourceAttribution('OpenStreetMap contributors'),
                      ],
                    ),
                  ],
                ),
                Positioned(
                  top: 12,
                  right: 12,
                  child: Container(
                    decoration: BoxDecoration(
                      color: AppColors.surface,
                      borderRadius: AppTheme.borderRadius,
                      border: Border.all(color: AppColors.border),
                      boxShadow: const [
                        BoxShadow(
                          color: AppColors.shadow,
                          blurRadius: 10,
                          offset: Offset(0, 3),
                        ),
                      ],
                    ),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        IconButton(
                          tooltip: 'Zoom in',
                          icon: const Icon(Icons.add),
                          onPressed: () => _zoom(1),
                        ),
                        const Divider(),
                        IconButton(
                          tooltip: 'Zoom out',
                          icon: const Icon(Icons.remove),
                          onPressed: () => _zoom(-1),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
          _InfoPanel(vm: vm),
        ],
      ),
    );
  }
}

class _InfoPanel extends StatelessWidget {
  const _InfoPanel({required this.vm});

  final LocationPickerViewModel vm;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Container(
      width: double.infinity,
      decoration: const BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
        boxShadow: [
          BoxShadow(
            color: AppColors.shadow,
            blurRadius: 16,
            offset: Offset(0, -4),
          ),
        ],
      ),
      child: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (!vm.hasPoint)
                Text('Tap the map to drop a pin on the issue location.',
                    style: theme.textTheme.bodyMedium)
              else ...[
                _AddressLine(vm: vm),
                const SizedBox(height: 4),
                Text(
                  '${vm.latitude!.toStringAsFixed(5)}, '
                  '${vm.longitude!.toStringAsFixed(5)}',
                  style: theme.textTheme.bodyMedium,
                ),
              ],
              const SizedBox(height: 16),
              AppButton(
                label: 'Use this location',
                onPressed: vm.hasPoint
                    ? () => Navigator.of(context).pop(vm.result)
                    : null,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _AddressLine extends StatelessWidget {
  const _AddressLine({required this.vm});

  final LocationPickerViewModel vm;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    switch (vm.addressStatus) {
      case AddressStatus.loading:
        return Row(
          children: [
            const SizedBox(
              width: 16,
              height: 16,
              child: CircularProgressIndicator(strokeWidth: 2),
            ),
            const SizedBox(width: 12),
            Text('Finding address', style: theme.textTheme.bodyMedium),
          ],
        );
      case AddressStatus.found:
        return Text(
          vm.address ?? '',
          style: theme.textTheme.bodyLarge,
          maxLines: 3,
          overflow: TextOverflow.ellipsis,
        );
      case AddressStatus.unavailable:
      case AddressStatus.idle:
        return Text(
          'Address unavailable. The pin position is still saved with your complaint.',
          style: theme.textTheme.bodyMedium,
        );
    }
  }
}
