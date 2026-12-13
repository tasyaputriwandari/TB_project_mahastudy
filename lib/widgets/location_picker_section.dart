import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';
import 'package:url_launcher/url_launcher.dart';
import '../theme/app_theme.dart';

class LocationPickerSection extends StatefulWidget {
  final String initialLocationDetail;
  final ValueChanged<String> onLocationChanged;
  final String label;

  const LocationPickerSection({
    super.key,
    required this.initialLocationDetail,
    required this.onLocationChanged,
    this.label = 'Lokasi',
  });

  @override
  State<LocationPickerSection> createState() => _LocationPickerSectionState();
}

class _LocationPickerSectionState extends State<LocationPickerSection> {
  late bool _isMapSelected;
  late String _selectedMapPoint;
  LatLng _pickedLatLng = const LatLng(-0.91444, 100.45889);
  bool _hasCustomPin = false;
  late final TextEditingController _linkController;

  @override
  void initState() {
    super.initState();
    final initial = widget.initialLocationDetail.trim();
    if (initial.startsWith('http://') || initial.startsWith('https://')) {
      _isMapSelected = false;
      _selectedMapPoint = 'Gedung A - Kampus Utama';
      _linkController = TextEditingController(text: initial);
    } else {
      _isMapSelected = true;
      final cleanPoint = initial
          .replaceFirst('Titik Peta:', '')
          .replaceAll(RegExp(r'\([^)]*\)'), '')
          .trim();
      _selectedMapPoint =
          cleanPoint.isNotEmpty ? cleanPoint : 'Gedung A - Kampus Utama';
      _linkController = TextEditingController(
        text: 'https://maps.app.goo.gl/kampusA',
      );
      final coordMatch = RegExp(r'\((-?\d+\.\d+),\s*(-?\d+\.\d+)\)')
          .firstMatch(initial);
      if (coordMatch != null) {
        final lat = double.tryParse(coordMatch.group(1)!);
        final lng = double.tryParse(coordMatch.group(2)!);
        if (lat != null && lng != null) {
          _pickedLatLng = LatLng(lat, lng);
          _hasCustomPin = true;
        }
      }
    }
  }

  @override
  void dispose() {
    _linkController.dispose();
    super.dispose();
  }

  void _emitLocation() {
    if (_isMapSelected) {
      final coordSuffix = _hasCustomPin
          ? ' (${_pickedLatLng.latitude.toStringAsFixed(5)}, ${_pickedLatLng.longitude.toStringAsFixed(5)})'
          : '';
      widget.onLocationChanged('Titik Peta: $_selectedMapPoint$coordSuffix');
    } else {
      widget.onLocationChanged(_linkController.text.trim());
    }
  }

  bool get _isLinkValid {
    final link = _linkController.text.trim();
    return link.startsWith('http://') || link.startsWith('https://');
  }

  Future<void> _launchGoogleMapsSearch(String place) async {
    final queryText = place.trim().isEmpty
        ? 'Universitas Andalas'
        : 'Universitas Andalas ${place.trim()}';
    final encoded = Uri.encodeComponent(queryText);
    final googleMapsAppUrl = Uri.parse('geo:-0.91444,100.45889?q=$encoded');
    final webUrl =
        Uri.parse('https://www.google.com/maps/search/?api=1&query=$encoded');

    try {
      if (await canLaunchUrl(googleMapsAppUrl)) {
        await launchUrl(googleMapsAppUrl, mode: LaunchMode.externalApplication);
      } else {
        await launchUrl(webUrl, mode: LaunchMode.externalApplication);
      }
    } catch (_) {
      try {
        await launchUrl(webUrl, mode: LaunchMode.platformDefault);
      } catch (err) {
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Tidak dapat membuka Google Maps: $err'),
            backgroundColor: AppTheme.danger,
          ),
        );
      }
    }
  }

  void _showMapPointPicker() {
    final controller = TextEditingController(text: _selectedMapPoint);
    LatLng tempLatLng = _pickedLatLng;
    bool tempCustomPin = _hasCustomPin;
    final mapController = MapController();
    const buildings = [
      'Gedung A',
      'Gedung B',
      'Gedung C',
      'Gedung D',
      'Gedung E',
      'Gedung F',
      'Gedung G',
      'Gedung H',
      'Gedung I / FTI',
      'Lab Komputer',
    ];

    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setSheetState) => Padding(
          padding: EdgeInsets.fromLTRB(
            20,
            16,
            20,
            MediaQuery.of(ctx).viewInsets.bottom + 24,
          ),
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Pilih Titik / Gedung Kampus',
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                    color: AppTheme.textPrimary,
                  ),
                ),
                const SizedBox(height: 6),
                const Text(
                  'Ketuk peta untuk menandai titik koordinat sendiri, atau pilih shortcut gedung di bawah.',
                  style: TextStyle(fontSize: 12, color: AppTheme.textSecondary),
                ),
                const SizedBox(height: 12),
                ClipRRect(
                  borderRadius: BorderRadius.circular(14),
                  child: SizedBox(
                    height: 210,
                    width: double.infinity,
                    child: FlutterMap(
                      mapController: mapController,
                      options: MapOptions(
                        initialCenter: tempLatLng,
                        initialZoom: 16.5,
                        onTap: (_, point) {
                          setSheetState(() {
                            tempLatLng = point;
                            tempCustomPin = true;
                          });
                        },
                      ),
                      children: [
                        TileLayer(
                          urlTemplate:
                              'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
                          userAgentPackageName: 'com.example.mahastudy',
                        ),
                        MarkerLayer(
                          markers: [
                            Marker(
                              point: tempLatLng,
                              width: 40,
                              height: 40,
                              child: const Icon(
                                Icons.location_pin,
                                color: Color(0xFFDC2626),
                                size: 38,
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  'Pin: ${tempLatLng.latitude.toStringAsFixed(5)}, ${tempLatLng.longitude.toStringAsFixed(5)} (ketuk peta untuk pindah pin)',
                  style: const TextStyle(
                    fontSize: 11,
                    color: AppTheme.primary,
                    fontWeight: FontWeight.w500,
                  ),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: controller,
                  decoration: InputDecoration(
                    labelText: 'Nama Gedung / Lokasi',
                    hintText: 'Contoh: Gedung H',
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                    prefixIcon: const Icon(Icons.search_rounded),
                  ),
                  onChanged: (_) => setSheetState(() {}),
                ),
                const SizedBox(height: 12),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: buildings.map((b) {
                    final selected =
                        controller.text.trim().toLowerCase() == b.toLowerCase();
                    return ChoiceChip(
                      label: Text(b, style: const TextStyle(fontSize: 12)),
                      selected: selected,
                      selectedColor: AppTheme.primaryLight,
                      onSelected: (_) {
                        setSheetState(() => controller.text = b);
                      },
                    );
                  }).toList(),
                ),
                const SizedBox(height: 16),
                Row(
                  children: [
                    Expanded(
                      child: OutlinedButton.icon(
                        onPressed: () => _launchGoogleMapsSearch(controller.text),
                        icon: const Icon(Icons.map_outlined, size: 18),
                        label: const Text('Cari di Maps'),
                        style: OutlinedButton.styleFrom(
                          padding: const EdgeInsets.symmetric(vertical: 12),
                        ),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: ElevatedButton(
                        onPressed: () {
                          final value = controller.text.trim();
                          if (value.isEmpty) return;
                          setState(() {
                            _selectedMapPoint = value;
                            _pickedLatLng = tempLatLng;
                            _hasCustomPin = tempCustomPin;
                            _isMapSelected = true;
                          });
                          _emitLocation();
                          Navigator.pop(ctx);
                        },
                        style: ElevatedButton.styleFrom(
                          backgroundColor: AppTheme.primary,
                          foregroundColor: Colors.white,
                          padding: const EdgeInsets.symmetric(vertical: 12),
                        ),
                        child: const Text('Pilih Titik Ini'),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          widget.label,
          style: const TextStyle(
            fontSize: 13,
            fontWeight: FontWeight.w600,
            color: AppTheme.textPrimary,
          ),
        ),
        const SizedBox(height: 8),
        Container(
          padding: const EdgeInsets.all(4),
          decoration: BoxDecoration(
            color: const Color(0xFFF1F5F9),
            borderRadius: BorderRadius.circular(100),
          ),
          child: Row(
            children: [
              Expanded(
                child: InkWell(
                  onTap: () {
                    setState(() => _isMapSelected = true);
                    _emitLocation();
                    _showMapPointPicker();
                  },
                  borderRadius: BorderRadius.circular(100),
                  child: Container(
                    padding: const EdgeInsets.symmetric(vertical: 8),
                    decoration: BoxDecoration(
                      color:
                          _isMapSelected ? AppTheme.surface : Colors.transparent,
                      borderRadius: BorderRadius.circular(100),
                    ),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(
                          Icons.location_on_outlined,
                          size: 16,
                          color: _isMapSelected
                              ? AppTheme.primary
                              : AppTheme.textSecondary,
                        ),
                        const SizedBox(width: 6),
                        Text(
                          'Pilih titik di peta',
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: _isMapSelected
                                ? FontWeight.w600
                                : FontWeight.normal,
                            color: _isMapSelected
                                ? AppTheme.primary
                                : AppTheme.textSecondary,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
              Expanded(
                child: InkWell(
                  onTap: () {
                    setState(() => _isMapSelected = false);
                    _emitLocation();
                  },
                  borderRadius: BorderRadius.circular(100),
                  child: Container(
                    padding: const EdgeInsets.symmetric(vertical: 8),
                    decoration: BoxDecoration(
                      color: !_isMapSelected
                          ? AppTheme.surface
                          : Colors.transparent,
                      borderRadius: BorderRadius.circular(100),
                    ),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(
                          Icons.link_rounded,
                          size: 16,
                          color: !_isMapSelected
                              ? AppTheme.primary
                              : AppTheme.textSecondary,
                        ),
                        const SizedBox(width: 6),
                        Text(
                          'Tempel link',
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: !_isMapSelected
                                ? FontWeight.w600
                                : FontWeight.normal,
                            color: !_isMapSelected
                                ? AppTheme.primary
                                : AppTheme.textSecondary,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 10),
        if (!_isMapSelected)
          TextFormField(
            controller: _linkController,
            style: const TextStyle(fontSize: 14),
            decoration: InputDecoration(
              labelText: 'Link Google Maps',
              hintText: 'https://maps.app.goo.gl/...',
              suffixIcon: const Icon(
                Icons.link_rounded,
                size: 20,
                color: AppTheme.textSecondary,
              ),
              contentPadding:
                  const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
              filled: true,
              fillColor: AppTheme.surface,
              enabledBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide: const BorderSide(color: AppTheme.cardBorder),
              ),
              focusedBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide:
                    const BorderSide(color: AppTheme.primary, width: 1.5),
              ),
            ),
            onChanged: (_) {
              setState(() {});
              _emitLocation();
            },
          )
        else
          InkWell(
            onTap: _showMapPointPicker,
            borderRadius: BorderRadius.circular(12),
            child: Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: AppTheme.primaryLight,
                borderRadius: BorderRadius.circular(12),
                border:
                    Border.all(color: AppTheme.primary.withValues(alpha: 0.5)),
              ),
              child: Row(
                children: [
                  const Icon(Icons.map_rounded,
                      color: AppTheme.primary, size: 22),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Titik terpilih: $_selectedMapPoint',
                          style: const TextStyle(
                            fontSize: 12,
                            color: AppTheme.primaryDark,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        const SizedBox(height: 2),
                        const Text(
                          'Ketuk untuk tandai di peta atau pilih gedung',
                          style:
                              TextStyle(fontSize: 11, color: AppTheme.primary),
                        ),
                      ],
                    ),
                  ),
                  TextButton(
                    onPressed: () => _launchGoogleMapsSearch(_selectedMapPoint),
                    style: TextButton.styleFrom(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 8, vertical: 4),
                      minimumSize: Size.zero,
                      tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                    ),
                    child: const Text(
                      'Cari Maps',
                      style:
                          TextStyle(fontSize: 11, fontWeight: FontWeight.bold),
                    ),
                  ),
                ],
              ),
            ),
          ),
        if (!_isMapSelected &&
            _linkController.text.trim().isNotEmpty &&
            !_isLinkValid) ...[
          const SizedBox(height: 6),
          const Text(
            'Format link tidak valid. Harus diawali http:// atau https://',
            style: TextStyle(fontSize: 11, color: AppTheme.danger),
          ),
        ],
      ],
    );
  }
}
