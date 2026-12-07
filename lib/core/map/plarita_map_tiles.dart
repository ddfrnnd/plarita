import 'dart:async';

import 'package:fluentui_system_icons/fluentui_system_icons.dart';
import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';

import 'package:plarita/core/theme/plarita_theme.dart';
import 'package:plarita/widgets/run/pre_run_sheets.dart';

/// Describes an individual raster map tile provider endpoint.
@immutable
class PlaritaMapTileSource {
  const PlaritaMapTileSource({
    required this.id,
    required this.name,
    required this.urlTemplate,
    this.maxNativeZoom = 19,
  });

  final String id;
  final String name;
  final String urlTemplate;
  final int maxNativeZoom;
}

/// Shared tile configuration and resilient HTTP tile provider factory.
///
/// Key mobile reliability choices:
/// - Disables `flutter_map` 8.x's built-in disk cache (`DisabledMapCachingProvider`)
///   because its unawaited `getApplicationCacheDirectory()` + isolate startup can
///   silently hang tile requests on Android devices.
/// - Uses standard 256px tiles (~30KB vs ~150KB `@2x`) for fast loading on cellular.
/// - Provides ordered failover sources (MapTiler -> CartoDB Voyager -> OSM for
///   standard; MapTiler Hybrid -> Esri World Imagery for satellite) without using
///   `TileLayer.fallbackUrl` (which disables Flutter's in-memory image cache).
class PlaritaMapTiles {
  PlaritaMapTiles._();

  static const String userAgentPackageName = 'com.plarita.plarita';
  static const String _mapTilerApiKey = 'issJNJ1DA5u5VHGg97CO';

  static const List<PlaritaMapTileSource> standardSources = [
    PlaritaMapTileSource(
      id: 'maptiler-bright',
      name: 'MapTiler Bright',
      urlTemplate:
          'https://api.maptiler.com/maps/bright-v2/256/{z}/{x}/{y}.png?key=$_mapTilerApiKey',
      maxNativeZoom: 19,
    ),
    PlaritaMapTileSource(
      id: 'carto-voyager',
      name: 'Carto Voyager',
      urlTemplate:
          'https://{s}.basemaps.cartocdn.com/rastertiles/voyager/{z}/{x}/{y}.png',
      maxNativeZoom: 19,
    ),
    PlaritaMapTileSource(
      id: 'osm-standard',
      name: 'OpenStreetMap',
      urlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
      maxNativeZoom: 19,
    ),
  ];

  static const List<PlaritaMapTileSource> satelliteSources = [
    PlaritaMapTileSource(
      id: 'maptiler-hybrid',
      name: 'MapTiler Hybrid',
      urlTemplate:
          'https://api.maptiler.com/maps/hybrid/256/{z}/{x}/{y}.jpg?key=$_mapTilerApiKey',
      maxNativeZoom: 19,
    ),
    PlaritaMapTileSource(
      id: 'esri-imagery',
      name: 'Esri World Imagery',
      urlTemplate:
          'https://server.arcgisonline.com/ArcGIS/rest/services/World_Imagery/MapServer/tile/{z}/{y}/{x}',
      maxNativeZoom: 18,
    ),
  ];

  static List<PlaritaMapTileSource> sourcesFor(RunMapStyle style) =>
      switch (style) {
        RunMapStyle.standard => standardSources,
        RunMapStyle.satellite => satelliteSources,
      };

  /// Creates a reusable [NetworkTileProvider] with built-in disk caching
  /// disabled and a mutable headers map (required by `TileLayer`).
  static NetworkTileProvider createTileProvider() {
    return NetworkTileProvider(
      cachingProvider: const DisabledMapCachingProvider(),
      headers: <String, String>{
        'User-Agent': 'Plarita/1.0 ($userAgentPackageName)',
      },
    );
  }
}

/// Coordinates automatic tile-server failover and manual retry state.
class MapTileFailoverController extends ChangeNotifier {
  MapTileFailoverController({
    RunMapStyle initialStyle = RunMapStyle.standard,
    this.errorThreshold = 3,
  }) : _style = initialStyle;

  final int errorThreshold;

  RunMapStyle _style;
  int _sourceIndex = 0;
  int _errorsOnCurrentSource = 0;
  int _reloadVersion = 0;
  bool _allSourcesFailed = false;

  RunMapStyle get style => _style;
  int get sourceIndex => _sourceIndex;
  int get reloadVersion => _reloadVersion;
  bool get allSourcesFailed => _allSourcesFailed;

  List<PlaritaMapTileSource> get sources => PlaritaMapTiles.sourcesFor(_style);

  PlaritaMapTileSource get currentSource =>
      sources[_sourceIndex.clamp(0, sources.length - 1)];

  void setStyle(RunMapStyle nextStyle) {
    if (_style == nextStyle) return;
    _style = nextStyle;
    _sourceIndex = 0;
    _errorsOnCurrentSource = 0;
    _allSourcesFailed = false;
    notifyListeners();
  }

  /// Records a tile load error tagged with the active epoch so stale errors
  /// from a previous source/style/retry cannot cascade across fallbacks.
  void recordTileError({
    required RunMapStyle style,
    required int sourceIndex,
    required int reloadVersion,
  }) {
    if (style != _style ||
        sourceIndex != _sourceIndex ||
        reloadVersion != _reloadVersion ||
        _allSourcesFailed) {
      return;
    }

    _errorsOnCurrentSource += 1;
    if (_errorsOnCurrentSource < errorThreshold) return;

    if (_sourceIndex + 1 < sources.length) {
      _sourceIndex += 1;
      _errorsOnCurrentSource = 0;
      notifyListeners();
    } else {
      _allSourcesFailed = true;
      notifyListeners();
    }
  }

  /// Resets to the primary tile source and forces the [TileLayer] to reload.
  void retry() {
    _sourceIndex = 0;
    _errorsOnCurrentSource = 0;
    _allSourcesFailed = false;
    _reloadVersion += 1;
    notifyListeners();
  }
}

/// Drop-in [FlutterMap] tile layer with persistent [NetworkTileProvider],
/// error-tile eviction, and automatic failover across tile servers.
class PlaritaTileLayer extends StatefulWidget {
  const PlaritaTileLayer({
    super.key,
    required this.controller,
    this.maxZoom = 19,
  });

  final MapTileFailoverController controller;
  final double maxZoom;

  @override
  State<PlaritaTileLayer> createState() => _PlaritaTileLayerState();
}

class _PlaritaTileLayerState extends State<PlaritaTileLayer> {
  late final NetworkTileProvider _tileProvider;
  late final StreamController<void> _resetController;
  late int _lastReloadVersion;

  @override
  void initState() {
    super.initState();
    _tileProvider = PlaritaMapTiles.createTileProvider();
    _resetController = StreamController<void>.broadcast();
    _lastReloadVersion = widget.controller.reloadVersion;
    widget.controller.addListener(_handleControllerChanged);
  }

  @override
  void didUpdateWidget(PlaritaTileLayer oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.controller != widget.controller) {
      oldWidget.controller.removeListener(_handleControllerChanged);
      _lastReloadVersion = widget.controller.reloadVersion;
      widget.controller.addListener(_handleControllerChanged);
    }
  }

  void _handleControllerChanged() {
    if (!mounted) return;
    final nextVersion = widget.controller.reloadVersion;
    if (nextVersion != _lastReloadVersion) {
      _lastReloadVersion = nextVersion;
      if (!_resetController.isClosed) {
        _resetController.add(null);
      }
    }
    setState(() {});
  }

  @override
  void dispose() {
    widget.controller.removeListener(_handleControllerChanged);
    _resetController.close();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final activeStyle = widget.controller.style;
    final activeIndex = widget.controller.sourceIndex;
    final activeVersion = widget.controller.reloadVersion;
    final source = widget.controller.currentSource;

    return TileLayer(
      urlTemplate: source.urlTemplate,
      subdomains: const ['a', 'b', 'c'],
      userAgentPackageName: PlaritaMapTiles.userAgentPackageName,
      tileProvider: _tileProvider,
      maxNativeZoom: source.maxNativeZoom,
      maxZoom: widget.maxZoom,
      evictErrorTileStrategy: EvictErrorTileStrategy.notVisibleRespectMargin,
      reset: _resetController.stream,
      errorTileCallback: (tile, error, stackTrace) {
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (!mounted) return;
          widget.controller.recordTileError(
            style: activeStyle,
            sourceIndex: activeIndex,
            reloadVersion: activeVersion,
          );
        });
      },
    );
  }
}

/// Subtle floating pill shown only when every tile source fails (e.g. offline).
class PlaritaMapRetryBanner extends StatelessWidget {
  const PlaritaMapRetryBanner({
    super.key,
    required this.controller,
  });

  final MapTileFailoverController controller;

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: controller,
      builder: (context, _) {
        if (!controller.allSourcesFailed) {
          return const SizedBox.shrink();
        }
        return Material(
          color: PlaritaDS.bgSurface,
          elevation: 3,
          shadowColor: Colors.black.withValues(alpha: 0.14),
          borderRadius: BorderRadius.circular(999),
          child: InkWell(
            borderRadius: BorderRadius.circular(999),
            onTap: controller.retry,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(999),
                border: Border.all(color: PlaritaDS.borderDefault),
              ),
              child: const Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(
                    FluentIcons.wifi_off_20_regular,
                    size: 16,
                    color: PlaritaDS.warningText,
                  ),
                  SizedBox(width: 8),
                  Flexible(
                    child: Text(
                      'Map unavailable · Tap to retry',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        color: PlaritaDS.textPrimary,
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                  SizedBox(width: 6),
                  Icon(
                    FluentIcons.arrow_clockwise_20_regular,
                    size: 15,
                    color: PlaritaDS.accentText,
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}
