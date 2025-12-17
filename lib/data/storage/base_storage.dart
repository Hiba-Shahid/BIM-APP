/// Base interface for all storage operations
abstract class BaseStorage<T> {
  /// Initialize the storage
  Future<void> initialize();
  
  /// Save an item
  Future<void> save(String key, T item);
  
  /// Get an item by key
  Future<T?> get(String key);
  
  /// Delete an item by key
  Future<void> delete(String key);
  
  /// Check if key exists
  Future<bool> exists(String key);
  
  /// Clear all data
  Future<void> clear();
  
  /// Get all keys
  Future<List<String>> getAllKeys();
  
  /// Close the storage
  Future<void> close();
}

/// Abstract repository for data management
abstract class BaseRepository<T> {
  BaseStorage<T> get storage;
  
  Future<void> initialize();
  Future<T?> findById(String id);
  Future<List<T>> findAll();
  Future<void> save(T item);
  Future<void> saveAll(List<T> items);
  Future<void> deleteById(String id);
  Future<void> clear();
}

/// Storage operation results
class StorageResult<T> {
  final bool success;
  final T? data;
  final String? error;
  final DateTime timestamp;
  
  StorageResult({
    required this.success,
    this.data,
    this.error,
    DateTime? timestamp,
  }) : timestamp = timestamp ?? DateTime.now();
  
  // Add isSuccess getter for compatibility
  bool get isSuccess => success;
  
  factory StorageResult.success([T? data]) => StorageResult(
    success: true,
    data: data,
  );
  
  factory StorageResult.failure(String error) => StorageResult(
    success: false,
    error: error,
  );
}

/// Sync status for offline-first approach
enum SyncStatus {
  synced,
  pending,
  failed,
  conflict,
}

/// Base sync item with metadata
abstract class SyncableItem {
  String get id;
  DateTime get updatedAt;
  SyncStatus get syncStatus;
  
  /// Convert to JSON for storage
  Map<String, dynamic> toJson();
  
  /// Create from JSON
  static SyncableItem fromJson(Map<String, dynamic> json) {
    throw UnimplementedError('fromJson must be implemented by subclasses');
  }
  
  /// Update sync status
  SyncableItem updateSyncStatus(SyncStatus status);
}

/// Cache item with expiration
class CacheItem<T> {
  final T data;
  final DateTime createdAt;
  final DateTime expiresAt;
  final String version;
  
  CacheItem({
    required this.data,
    DateTime? createdAt,
    Duration? ttl,
    this.version = '1.0',
  }) : createdAt = createdAt ?? DateTime.now(),
       expiresAt = (createdAt ?? DateTime.now()).add(ttl ?? const Duration(hours: 1));
  
  bool get isExpired => DateTime.now().isAfter(expiresAt);
  bool get isValid => !isExpired;
  
  Map<String, dynamic> toJson() => {
    'data': data is Map ? data : (data as dynamic).toJson(),
    'createdAt': createdAt.toIso8601String(),
    'expiresAt': expiresAt.toIso8601String(),
    'version': version,
  };
  
  factory CacheItem.fromJson(Map<String, dynamic> json, T Function(dynamic) fromData) {
    return CacheItem<T>(
      data: fromData(json['data']),
      createdAt: DateTime.parse(json['createdAt']),
      ttl: DateTime.parse(json['expiresAt']).difference(DateTime.parse(json['createdAt'])),
      version: json['version'] ?? '1.0',
    );
  }
}

/// Pagination parameters
class PaginationParams {
  final int page;
  final int limit;
  final String? sortBy;
  final SortOrder sortOrder;
  
  const PaginationParams({
    this.page = 0,
    this.limit = 20,
    this.sortBy,
    this.sortOrder = SortOrder.desc,
  });
  
  int get offset => page * limit;
}

enum SortOrder { asc, desc }

/// Paginated result
class PaginatedResult<T> {
  final List<T> items;
  final int totalCount;
  final int page;
  final int limit;
  final bool hasNext;
  final bool hasPrevious;
  
  PaginatedResult({
    required this.items,
    required this.totalCount,
    required this.page,
    required this.limit,
  }) : hasNext = (page + 1) * limit < totalCount,
       hasPrevious = page > 0;
}

/// Date range filter
class DateRange {
  final DateTime start;
  final DateTime end;
  
  DateRange({
    required this.start,
    required this.end,
  });
  
  factory DateRange.today() {
    final now = DateTime.now();
    final start = DateTime(now.year, now.month, now.day);
    final end = start.add(const Duration(days: 1));
    return DateRange(start: start, end: end);
  }
  
  factory DateRange.thisWeek() {
    final now = DateTime.now();
    final start = now.subtract(Duration(days: now.weekday - 1));
    final startOfWeek = DateTime(start.year, start.month, start.day);
    final end = startOfWeek.add(const Duration(days: 7));
    return DateRange(start: startOfWeek, end: end);
  }
  
  factory DateRange.thisMonth() {
    final now = DateTime.now();
    final start = DateTime(now.year, now.month, 1);
    final end = DateTime(now.year, now.month + 1, 1);
    return DateRange(start: start, end: end);
  }
  
  factory DateRange.last7Days() {
    final now = DateTime.now();
    final end = DateTime(now.year, now.month, now.day + 1);
    final start = end.subtract(const Duration(days: 7));
    return DateRange(start: start, end: end);
  }
  
  bool contains(DateTime date) {
    return date.isAfter(start) && date.isBefore(end);
  }
}

/// Migration interface
abstract class Migration {
  int get version;
  String get description;
  
  Future<void> up();
  Future<void> down();
}

/// Storage configuration
class StorageConfig {
  final String databaseName;
  final int version;
  final bool enableEncryption;
  final String? encryptionKey;
  final Duration cacheExpiration;
  final int maxCacheSize;
  final bool enableCompression;
  
  const StorageConfig({
    this.databaseName = 'bim_app.db',
    this.version = 1,
    this.enableEncryption = true,
    this.encryptionKey,
    this.cacheExpiration = const Duration(hours: 1),
    this.maxCacheSize = 100,
    this.enableCompression = false,
  });
}