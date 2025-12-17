import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'dart:async';

/// Performance monitoring and optimization utilities
class PerformanceOptimizer {
  static final PerformanceOptimizer _instance = PerformanceOptimizer._internal();
  factory PerformanceOptimizer() => _instance;
  PerformanceOptimizer._internal();

  final Map<String, Timer> _debounceTimers = {};
  final Map<String, DateTime> _lastExecutionTimes = {};

  /// Initialize performance monitoring
  static void init() {
    if (kDebugMode) {
      // Add performance monitoring in debug mode
      debugPrint('Performance monitoring initialized');
    }
  }

  /// Debounce function calls to prevent excessive executions
  void debounce({
    required String key,
    required VoidCallback callback,
    Duration delay = const Duration(milliseconds: 300),
  }) {
    _debounceTimers[key]?.cancel();
    _debounceTimers[key] = Timer(delay, callback);
  }

  /// Throttle function calls to limit execution frequency
  void throttle({
    required String key,
    required VoidCallback callback,
    Duration interval = const Duration(milliseconds: 1000),
  }) {
    final lastExecution = _lastExecutionTimes[key];
    final now = DateTime.now();
    
    if (lastExecution == null || 
        now.difference(lastExecution) >= interval) {
      _lastExecutionTimes[key] = now;
      callback();
    }
  }

  /// Measure and log operation performance
  static Future<T> measurePerformance<T>({
    required String operationName,
    required Future<T> Function() operation,
    bool logResults = true,
  }) async {
    final stopwatch = Stopwatch()..start();
    
    try {
      final result = await operation();
      stopwatch.stop();
      
      if (logResults && kDebugMode) {
        debugPrint('$operationName completed in ${stopwatch.elapsedMilliseconds}ms');
      }
      
      return result;
    } catch (error) {
      stopwatch.stop();
      
      if (logResults && kDebugMode) {
        debugPrint('$operationName failed after ${stopwatch.elapsedMilliseconds}ms: $error');
      }
      
      rethrow;
    }
  }

  /// Clean up timers
  void dispose() {
    for (final timer in _debounceTimers.values) {
      timer.cancel();
    }
    _debounceTimers.clear();
    _lastExecutionTimes.clear();
  }
}

/// Lazy loading widget for improved performance
class LazyLoadingWidget extends StatefulWidget {
  final Widget Function() builder;
  final Widget? placeholder;
  final Duration delay;

  const LazyLoadingWidget({
    super.key,
    required this.builder,
    this.placeholder,
    this.delay = const Duration(milliseconds: 100),
  });

  @override
  State<LazyLoadingWidget> createState() => _LazyLoadingWidgetState();
}

class _LazyLoadingWidgetState extends State<LazyLoadingWidget> {
  Widget? _child;
  bool _isLoaded = false;

  @override
  void initState() {
    super.initState();
    _loadWidget();
  }

  void _loadWidget() {
    Timer(widget.delay, () {
      if (mounted) {
        setState(() {
          _child = widget.builder();
          _isLoaded = true;
        });
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoaded && _child != null) {
      return _child!;
    }

    return widget.placeholder ?? 
           const Center(child: CircularProgressIndicator());
  }
}

/// Optimized list view with lazy loading and caching
class OptimizedListView extends StatefulWidget {
  final int itemCount;
  final Widget Function(BuildContext context, int index) itemBuilder;
  final ScrollController? controller;
  final EdgeInsetsGeometry? padding;
  final bool shrinkWrap;
  final ScrollPhysics? physics;
  final bool enableLazyLoading;
  final int initialItemsToRender;

  const OptimizedListView({
    super.key,
    required this.itemCount,
    required this.itemBuilder,
    this.controller,
    this.padding,
    this.shrinkWrap = false,
    this.physics,
    this.enableLazyLoading = true,
    this.initialItemsToRender = 20,
  });

  @override
  State<OptimizedListView> createState() => _OptimizedListViewState();
}

class _OptimizedListViewState extends State<OptimizedListView> {
  late ScrollController _controller;
  final Map<int, Widget> _cachedWidgets = {};
  int _renderedItemCount = 0;

  @override
  void initState() {
    super.initState();
    _controller = widget.controller ?? ScrollController();
    _renderedItemCount = widget.enableLazyLoading 
        ? widget.initialItemsToRender 
        : widget.itemCount;
    
    if (widget.enableLazyLoading) {
      _controller.addListener(_onScroll);
    }
  }

  void _onScroll() {
    if (_controller.position.pixels >= 
        _controller.position.maxScrollExtent * 0.8) {
      _loadMoreItems();
    }
  }

  void _loadMoreItems() {
    setState(() {
      _renderedItemCount = (_renderedItemCount + 20)
          .clamp(0, widget.itemCount);
    });
  }

  Widget _buildCachedItem(int index) {
    return _cachedWidgets.putIfAbsent(
      index, 
      () => widget.itemBuilder(context, index),
    );
  }

  @override
  Widget build(BuildContext context) {
    return ListView.builder(
      controller: _controller,
      padding: widget.padding,
      shrinkWrap: widget.shrinkWrap,
      physics: widget.physics,
      itemCount: _renderedItemCount,
      itemBuilder: (context, index) {
        if (widget.enableLazyLoading && index >= _renderedItemCount - 5) {
          return LazyLoadingWidget(
            builder: () => _buildCachedItem(index),
          );
        }
        return _buildCachedItem(index);
      },
    );
  }

  @override
  void dispose() {
    if (widget.controller == null) {
      _controller.dispose();
    }
    _cachedWidgets.clear();
    super.dispose();
  }
}

/// Memory-efficient image widget
class MemoryEfficientImage extends StatefulWidget {
  final String imagePath;
  final double? width;
  final double? height;
  final BoxFit fit;
  final Widget? placeholder;
  final Widget? errorWidget;
  final bool enableCaching;

  const MemoryEfficientImage({
    super.key,
    required this.imagePath,
    this.width,
    this.height,
    this.fit = BoxFit.cover,
    this.placeholder,
    this.errorWidget,
    this.enableCaching = true,
  });

  @override
  State<MemoryEfficientImage> createState() => _MemoryEfficientImageState();
}

class _MemoryEfficientImageState extends State<MemoryEfficientImage>
    with AutomaticKeepAliveClientMixin {
  
  @override
  bool get wantKeepAlive => widget.enableCaching;

  @override
  Widget build(BuildContext context) {
    super.build(context);
    
    return Image.network(
      widget.imagePath,
      width: widget.width,
      height: widget.height,
      fit: widget.fit,
      cacheWidth: widget.width?.round(),
      cacheHeight: widget.height?.round(),
      loadingBuilder: (context, child, loadingProgress) {
        if (loadingProgress == null) return child;
        
        return widget.placeholder ?? 
               const Center(child: CircularProgressIndicator());
      },
      errorBuilder: (context, error, stackTrace) {
        return widget.errorWidget ?? 
               const Icon(Icons.error);
      },
    );
  }
}

/// Performance monitoring widget
class PerformanceMonitor extends StatefulWidget {
  final Widget child;
  final String? operationName;
  final bool enableFPSMonitoring;

  const PerformanceMonitor({
    super.key,
    required this.child,
    this.operationName,
    this.enableFPSMonitoring = false,
  });

  @override
  State<PerformanceMonitor> createState() => _PerformanceMonitorState();
}

class _PerformanceMonitorState extends State<PerformanceMonitor>
    with TickerProviderStateMixin {
  
  late AnimationController _fpsController;
  int _frameCount = 0;
  DateTime? _lastSecond;

  @override
  void initState() {
    super.initState();
    
    if (widget.enableFPSMonitoring && kDebugMode) {
      _fpsController = AnimationController(
        duration: const Duration(seconds: 1),
        vsync: this,
      )..addListener(_updateFPS);
      
      _fpsController.repeat();
    }
  }

  void _updateFPS() {
    final now = DateTime.now();
    
    if (_lastSecond == null) {
      _lastSecond = now;
      return;
    }
    
    if (now.difference(_lastSecond!).inMilliseconds >= 1000) {
      if (kDebugMode) {
        debugPrint('${widget.operationName ?? 'Widget'} FPS: $_frameCount');
      }
      _frameCount = 0;
      _lastSecond = now;
    } else {
      _frameCount++;
    }
  }

  @override
  Widget build(BuildContext context) {
    return RepaintBoundary(
      child: widget.child,
    );
  }

  @override
  void dispose() {
    if (widget.enableFPSMonitoring && kDebugMode) {
      _fpsController.dispose();
    }
    super.dispose();
  }
}

/// Batch operations for improved performance
class BatchOperations {
  static final Map<String, List<VoidCallback>> _batchedOperations = {};
  static final Map<String, Timer?> _batchTimers = {};

  /// Add operation to batch
  static void addToBatch({
    required String batchKey,
    required VoidCallback operation,
    Duration batchDelay = const Duration(milliseconds: 100),
  }) {
    _batchedOperations.putIfAbsent(batchKey, () => []);
    _batchedOperations[batchKey]!.add(operation);

    _batchTimers[batchKey]?.cancel();
    _batchTimers[batchKey] = Timer(batchDelay, () {
      _executeBatch(batchKey);
    });
  }

  /// Execute all operations in a batch
  static void _executeBatch(String batchKey) {
    final operations = _batchedOperations[batchKey];
    if (operations != null && operations.isNotEmpty) {
      for (final operation in operations) {
        operation();
      }
      _batchedOperations[batchKey]?.clear();
    }
    _batchTimers[batchKey] = null;
  }

  /// Clear all batched operations
  static void clearBatch(String batchKey) {
    _batchTimers[batchKey]?.cancel();
    _batchedOperations[batchKey]?.clear();
    _batchTimers.remove(batchKey);
  }

  /// Clear all batches
  static void clearAllBatches() {
    for (final timer in _batchTimers.values) {
      timer?.cancel();
    }
    _batchedOperations.clear();
    _batchTimers.clear();
  }
}

/// Widget recycling pool for better memory management
class WidgetPool<T extends Widget> {
  final List<T> _pool = [];
  final T Function() _factory;
  final int maxPoolSize;

  WidgetPool({
    required T Function() factory,
    this.maxPoolSize = 50,
  }) : _factory = factory;

  /// Get widget from pool or create new one
  T acquire() {
    if (_pool.isNotEmpty) {
      return _pool.removeLast();
    }
    return _factory();
  }

  /// Return widget to pool
  void release(T widget) {
    if (_pool.length < maxPoolSize) {
      _pool.add(widget);
    }
  }

  /// Clear the pool
  void clear() {
    _pool.clear();
  }

  /// Get pool stats
  PoolStats get stats => PoolStats(
        currentSize: _pool.length,
        maxSize: maxPoolSize,
      );
}

class PoolStats {
  final int currentSize;
  final int maxSize;

  PoolStats({
    required this.currentSize,
    required this.maxSize,
  });

  double get utilizationPercentage => 
      maxSize > 0 ? (currentSize / maxSize) * 100 : 0;
}