import 'dart:convert';
import 'package:sqflite/sqflite.dart';
import 'package:path/path.dart';
import '../models/daily_log_models.dart';
import '../storage/base_storage.dart';

/// SQLite storage for daily logs with complex queries and relationships
class DailyLogsStore {
  static const String _databaseName = 'daily_logs.db';
  static const int _databaseVersion = 1;
  
  // Table names
  static const String _dailyLogsTable = 'daily_logs';
  static const String _foodEntriesTable = 'food_entries';
  static const String _waterEntriesTable = 'water_entries';
  static const String _exerciseEntriesTable = 'exercise_entries';
  static const String _weightEntriesTable = 'weight_entries';
  static const String _moodEntriesTable = 'mood_entries';
  static const String _symptomEntriesTable = 'symptom_entries';
  
  Database? _database;

  Future<void> initialize() async {
    final databasePath = await getDatabasesPath();
    final path = join(databasePath, _databaseName);
    
    _database = await openDatabase(
      path,
      version: _databaseVersion,
      onCreate: _createTables,
      onUpgrade: _upgradeTables,
    );
  }

  Future<void> _createTables(Database db, int version) async {
    // Daily logs main table
    await db.execute('''
      CREATE TABLE $_dailyLogsTable (
        id TEXT PRIMARY KEY,
        user_id TEXT NOT NULL,
        date TEXT NOT NULL,
        total_calories REAL DEFAULT 0,
        total_protein REAL DEFAULT 0,
        total_carbs REAL DEFAULT 0,
        total_fat REAL DEFAULT 0,
        total_fiber REAL DEFAULT 0,
        total_sugar REAL DEFAULT 0,
        total_sodium REAL DEFAULT 0,
        total_water REAL DEFAULT 0,
        total_exercise_minutes INTEGER DEFAULT 0,
        total_calories_burned REAL,
        updated_at TEXT NOT NULL,
        created_at TEXT NOT NULL,
        sync_status TEXT DEFAULT 'synced',
        metadata TEXT
      )
    ''');

    // Food entries table
    await db.execute('''
      CREATE TABLE $_foodEntriesTable (
        id TEXT PRIMARY KEY,
        daily_log_id TEXT NOT NULL,
        food_id TEXT NOT NULL,
        food_name TEXT NOT NULL,
        brand_name TEXT,
        quantity REAL NOT NULL,
        unit TEXT NOT NULL,
        meal_type TEXT NOT NULL,
        timestamp TEXT NOT NULL,
        calories REAL NOT NULL,
        protein REAL NOT NULL,
        carbs REAL NOT NULL,
        fat REAL NOT NULL,
        fiber REAL DEFAULT 0,
        sugar REAL DEFAULT 0,
        sodium REAL DEFAULT 0,
        image_url TEXT,
        notes TEXT,
        metadata TEXT,
        FOREIGN KEY (daily_log_id) REFERENCES $_dailyLogsTable (id) ON DELETE CASCADE
      )
    ''');

    // Water entries table
    await db.execute('''
      CREATE TABLE $_waterEntriesTable (
        id TEXT PRIMARY KEY,
        daily_log_id TEXT NOT NULL,
        amount REAL NOT NULL,
        timestamp TEXT NOT NULL,
        container TEXT,
        notes TEXT,
        FOREIGN KEY (daily_log_id) REFERENCES $_dailyLogsTable (id) ON DELETE CASCADE
      )
    ''');

    // Exercise entries table
    await db.execute('''
      CREATE TABLE $_exerciseEntriesTable (
        id TEXT PRIMARY KEY,
        daily_log_id TEXT NOT NULL,
        name TEXT NOT NULL,
        type TEXT NOT NULL,
        duration_minutes INTEGER NOT NULL,
        calories_burned REAL,
        intensity REAL,
        timestamp TEXT NOT NULL,
        notes TEXT,
        metadata TEXT,
        FOREIGN KEY (daily_log_id) REFERENCES $_dailyLogsTable (id) ON DELETE CASCADE
      )
    ''');

    // Weight entries table
    await db.execute('''
      CREATE TABLE $_weightEntriesTable (
        id TEXT PRIMARY KEY,
        daily_log_id TEXT NOT NULL,
        weight REAL NOT NULL,
        timestamp TEXT NOT NULL,
        notes TEXT,
        FOREIGN KEY (daily_log_id) REFERENCES $_dailyLogsTable (id) ON DELETE CASCADE
      )
    ''');

    // Mood entries table
    await db.execute('''
      CREATE TABLE $_moodEntriesTable (
        id TEXT PRIMARY KEY,
        daily_log_id TEXT NOT NULL,
        level TEXT NOT NULL,
        emotions TEXT,
        timestamp TEXT NOT NULL,
        notes TEXT,
        triggers TEXT,
        FOREIGN KEY (daily_log_id) REFERENCES $_dailyLogsTable (id) ON DELETE CASCADE
      )
    ''');

    // Symptom entries table
    await db.execute('''
      CREATE TABLE $_symptomEntriesTable (
        id TEXT PRIMARY KEY,
        daily_log_id TEXT NOT NULL,
        name TEXT NOT NULL,
        severity INTEGER NOT NULL,
        timestamp TEXT NOT NULL,
        notes TEXT,
        possible_causes TEXT,
        FOREIGN KEY (daily_log_id) REFERENCES $_dailyLogsTable (id) ON DELETE CASCADE
      )
    ''');

    // Create indexes for better query performance
    await db.execute('CREATE INDEX idx_daily_logs_user_date ON $_dailyLogsTable (user_id, date)');
    await db.execute('CREATE INDEX idx_daily_logs_date ON $_dailyLogsTable (date)');
    await db.execute('CREATE INDEX idx_food_entries_meal_type ON $_foodEntriesTable (meal_type)');
    await db.execute('CREATE INDEX idx_food_entries_timestamp ON $_foodEntriesTable (timestamp)');
    await db.execute('CREATE INDEX idx_water_entries_timestamp ON $_waterEntriesTable (timestamp)');
    await db.execute('CREATE INDEX idx_exercise_entries_type ON $_exerciseEntriesTable (type)');
    await db.execute('CREATE INDEX idx_weight_entries_timestamp ON $_weightEntriesTable (timestamp)');
  }

  Future<void> _upgradeTables(Database db, int oldVersion, int newVersion) async {
    // Handle database migrations here
    if (oldVersion < 2) {
      // Add new columns or tables for version 2
    }
  }

  Future<StorageResult<DailyLog>> create(DailyLog item) async {
    try {
      final db = _database!;
      
      await db.transaction((txn) async {
        // Insert main daily log
        await txn.insert(_dailyLogsTable, _dailyLogToMap(item));
        
        // Insert related entries
        for (final foodEntry in item.foodEntries) {
          await txn.insert(_foodEntriesTable, _foodEntryToMap(foodEntry, item.id));
        }
        
        for (final waterEntry in item.waterEntries) {
          await txn.insert(_waterEntriesTable, _waterEntryToMap(waterEntry, item.id));
        }
        
        for (final exerciseEntry in item.exerciseEntries) {
          await txn.insert(_exerciseEntriesTable, _exerciseEntryToMap(exerciseEntry, item.id));
        }
        
        if (item.weightEntry != null) {
          await txn.insert(_weightEntriesTable, _weightEntryToMap(item.weightEntry!, item.id));
        }
        
        for (final moodEntry in item.moodEntries) {
          await txn.insert(_moodEntriesTable, _moodEntryToMap(moodEntry, item.id));
        }
        
        for (final symptomEntry in item.symptomEntries) {
          await txn.insert(_symptomEntriesTable, _symptomEntryToMap(symptomEntry, item.id));
        }
      });
      
      return StorageResult.success(item);
    } catch (e) {
      return StorageResult.failure('Failed to create daily log: $e');
    }
  }

  
  Future<StorageResult<DailyLog?>> read(String id) async {
    try {
      final db = _database!;
      
      // Get main daily log
      final dailyLogResult = await db.query(
        _dailyLogsTable,
        where: 'id = ?',
        whereArgs: [id],
      );
      
      if (dailyLogResult.isEmpty) {
        return StorageResult.success(null);
      }
      
      final dailyLogMap = dailyLogResult.first;
      
      // Get all related entries
      final foodEntries = await _getFoodEntries(db, id);
      final waterEntries = await _getWaterEntries(db, id);
      final exerciseEntries = await _getExerciseEntries(db, id);
      final weightEntry = await _getWeightEntry(db, id);
      final moodEntries = await _getMoodEntries(db, id);
      final symptomEntries = await _getSymptomEntries(db, id);
      
      final dailyLog = _mapToDailyLog(
        dailyLogMap,
        foodEntries,
        waterEntries,
        exerciseEntries,
        weightEntry,
        moodEntries,
        symptomEntries,
      );
      
      return StorageResult.success(dailyLog);
    } catch (e) {
      return StorageResult.failure('Failed to read daily log: $e');
    }
  }

  
  Future<StorageResult<DailyLog>> update(DailyLog item) async {
    try {
      final db = _database!;
      
      final updatedItem = item.copyWith(updatedAt: DateTime.now());
      
      await db.transaction((txn) async {
        // Update main daily log
        await txn.update(
          _dailyLogsTable,
          _dailyLogToMap(updatedItem),
          where: 'id = ?',
          whereArgs: [item.id],
        );
        
        // Delete existing entries
        await txn.delete(_foodEntriesTable, where: 'daily_log_id = ?', whereArgs: [item.id]);
        await txn.delete(_waterEntriesTable, where: 'daily_log_id = ?', whereArgs: [item.id]);
        await txn.delete(_exerciseEntriesTable, where: 'daily_log_id = ?', whereArgs: [item.id]);
        await txn.delete(_weightEntriesTable, where: 'daily_log_id = ?', whereArgs: [item.id]);
        await txn.delete(_moodEntriesTable, where: 'daily_log_id = ?', whereArgs: [item.id]);
        await txn.delete(_symptomEntriesTable, where: 'daily_log_id = ?', whereArgs: [item.id]);
        
        // Insert updated entries
        for (final foodEntry in updatedItem.foodEntries) {
          await txn.insert(_foodEntriesTable, _foodEntryToMap(foodEntry, item.id));
        }
        
        for (final waterEntry in updatedItem.waterEntries) {
          await txn.insert(_waterEntriesTable, _waterEntryToMap(waterEntry, item.id));
        }
        
        for (final exerciseEntry in updatedItem.exerciseEntries) {
          await txn.insert(_exerciseEntriesTable, _exerciseEntryToMap(exerciseEntry, item.id));
        }
        
        if (updatedItem.weightEntry != null) {
          await txn.insert(_weightEntriesTable, _weightEntryToMap(updatedItem.weightEntry!, item.id));
        }
        
        for (final moodEntry in updatedItem.moodEntries) {
          await txn.insert(_moodEntriesTable, _moodEntryToMap(moodEntry, item.id));
        }
        
        for (final symptomEntry in updatedItem.symptomEntries) {
          await txn.insert(_symptomEntriesTable, _symptomEntryToMap(symptomEntry, item.id));
        }
      });
      
      return StorageResult.success(updatedItem);
    } catch (e) {
      return StorageResult.failure('Failed to update daily log: $e');
    }
  }

  
  Future<StorageResult<bool>> delete(String id) async {
    try {
      final db = _database!;
      
      final deletedCount = await db.delete(
        _dailyLogsTable,
        where: 'id = ?',
        whereArgs: [id],
      );
      
      return StorageResult.success(deletedCount > 0);
    } catch (e) {
      return StorageResult.failure('Failed to delete daily log: $e');
    }
  }

  
  Future<StorageResult<List<DailyLog>>> list({
    PaginationParams? pagination,
    Map<String, dynamic>? filters,
  }) async {
    try {
      final db = _database!;
      
      String whereClause = '1=1';
      List<dynamic> whereArgs = [];
      
      // Apply filters
      if (filters != null) {
        if (filters['userId'] != null) {
          whereClause += ' AND user_id = ?';
          whereArgs.add(filters['userId']);
        }
        
        if (filters['dateRange'] != null) {
          final dateRange = filters['dateRange'] as DateRange;
          whereClause += ' AND date BETWEEN ? AND ?';
          whereArgs.add(dateRange.start.toIso8601String().split('T')[0]);
          whereArgs.add(dateRange.end.toIso8601String().split('T')[0]);
        }
        
        if (filters['date'] != null) {
          final date = filters['date'] as DateTime;
          whereClause += ' AND date = ?';
          whereArgs.add(date.toIso8601String().split('T')[0]);
        }
      }
      
      // Apply pagination
      if (pagination != null) {
      }
      
      final dailyLogResults = await db.query(
        _dailyLogsTable,
        where: whereClause,
        whereArgs: whereArgs,
        orderBy: 'date DESC, created_at DESC',
        limit: pagination?.limit,
        offset: pagination != null ? (pagination.page - 1) * pagination.limit : null,
      );
      
      final dailyLogs = <DailyLog>[];
      for (final dailyLogMap in dailyLogResults) {
        final id = dailyLogMap['id'] as String;
        
        final foodEntries = await _getFoodEntries(db, id);
        final waterEntries = await _getWaterEntries(db, id);
        final exerciseEntries = await _getExerciseEntries(db, id);
        final weightEntry = await _getWeightEntry(db, id);
        final moodEntries = await _getMoodEntries(db, id);
        final symptomEntries = await _getSymptomEntries(db, id);
        
        final dailyLog = _mapToDailyLog(
          dailyLogMap,
          foodEntries,
          waterEntries,
          exerciseEntries,
          weightEntry,
          moodEntries,
          symptomEntries,
        );
        
        dailyLogs.add(dailyLog);
      }
      
      return StorageResult.success(dailyLogs);
    } catch (e) {
      return StorageResult.failure('Failed to list daily logs: $e');
    }
  }

  
  Future<StorageResult<void>> clear() async {
    try {
      final db = _database!;
      
      await db.transaction((txn) async {
        await txn.delete(_symptomEntriesTable);
        await txn.delete(_moodEntriesTable);
        await txn.delete(_weightEntriesTable);
        await txn.delete(_exerciseEntriesTable);
        await txn.delete(_waterEntriesTable);
        await txn.delete(_foodEntriesTable);
        await txn.delete(_dailyLogsTable);
      });
      
      return StorageResult.success(null);
    } catch (e) {
      return StorageResult.failure('Failed to clear daily logs store: $e');
    }
  }

  
  Future<StorageResult<bool>> exists(String id) async {
    try {
      final db = _database!;
      
      final result = await db.query(
        _dailyLogsTable,
        columns: ['id'],
        where: 'id = ?',
        whereArgs: [id],
      );
      
      return StorageResult.success(result.isNotEmpty);
    } catch (e) {
      return StorageResult.failure('Failed to check daily log existence: $e');
    }
  }

  /// Get daily log by user and date
  Future<StorageResult<DailyLog?>> getByDate(String userId, DateTime date) async {
    try {
      final results = await list(filters: {
        'userId': userId,
        'date': date,
      });
      
      if (!results.isSuccess || results.data!.isEmpty) {
        return StorageResult.success(null);
      }
      
      return StorageResult.success(results.data!.first);
    } catch (e) {
      return StorageResult.failure('Failed to get daily log by date: $e');
    }
  }

  /// Get nutrition trends over time
  Future<StorageResult<List<Map<String, dynamic>>>> getNutritionTrends(
    String userId, 
    DateRange dateRange
  ) async {
    try {
      final db = _database!;
      
      final results = await db.query(
        _dailyLogsTable,
        columns: [
          'date',
          'total_calories',
          'total_protein',
          'total_carbs',
          'total_fat',
          'total_water',
        ],
        where: 'user_id = ? AND date BETWEEN ? AND ?',
        whereArgs: [
          userId,
          dateRange.start.toIso8601String().split('T')[0],
          dateRange.end.toIso8601String().split('T')[0],
        ],
        orderBy: 'date ASC',
      );
      
      return StorageResult.success(results);
    } catch (e) {
      return StorageResult.failure('Failed to get nutrition trends: $e');
    }
  }

  /// Get weekly summary
  Future<StorageResult<Map<String, dynamic>>> getWeeklySummary(
    String userId,
    DateTime weekStart
  ) async {
    try {
      final weekEnd = weekStart.add(const Duration(days: 7));
      final trendsResult = await getNutritionTrends(
        userId, 
        DateRange(start: weekStart, end: weekEnd)
      );
      
      if (!trendsResult.isSuccess) {
        return StorageResult.failure(trendsResult.error!);
      }
      
      final data = trendsResult.data!;
      if (data.isEmpty) {
        return StorageResult.success({
          'averageCalories': 0.0,
          'averageProtein': 0.0,
          'averageCarbs': 0.0,
          'averageFat': 0.0,
          'averageWater': 0.0,
          'daysLogged': 0,
        });
      }
      
      final summary = {
        'averageCalories': data.map((d) => d['total_calories'] as double).reduce((a, b) => a + b) / data.length,
        'averageProtein': data.map((d) => d['total_protein'] as double).reduce((a, b) => a + b) / data.length,
        'averageCarbs': data.map((d) => d['total_carbs'] as double).reduce((a, b) => a + b) / data.length,
        'averageFat': data.map((d) => d['total_fat'] as double).reduce((a, b) => a + b) / data.length,
        'averageWater': data.map((d) => d['total_water'] as double).reduce((a, b) => a + b) / data.length,
        'daysLogged': data.length,
      };
      
      return StorageResult.success(summary);
    } catch (e) {
      return StorageResult.failure('Failed to get weekly summary: $e');
    }
  }

  // Helper methods for database operations
  Map<String, dynamic> _dailyLogToMap(DailyLog dailyLog) {
    return {
      'id': dailyLog.id,
      'user_id': dailyLog.userId,
      'date': dailyLog.date.toIso8601String().split('T')[0],
      'total_calories': dailyLog.nutritionSummary.totalCalories,
      'total_protein': dailyLog.nutritionSummary.totalProtein,
      'total_carbs': dailyLog.nutritionSummary.totalCarbs,
      'total_fat': dailyLog.nutritionSummary.totalFat,
      'total_fiber': dailyLog.nutritionSummary.totalFiber,
      'total_sugar': dailyLog.nutritionSummary.totalSugar,
      'total_sodium': dailyLog.nutritionSummary.totalSodium,
      'total_water': dailyLog.nutritionSummary.totalWater,
      'total_exercise_minutes': dailyLog.nutritionSummary.totalExerciseMinutes,
      'total_calories_burned': dailyLog.nutritionSummary.totalCaloriesBurned,
      'updated_at': dailyLog.updatedAt.toIso8601String(),
      'created_at': dailyLog.createdAt.toIso8601String(),
      'sync_status': dailyLog.syncStatus.name,
      'metadata': dailyLog.metadata != null ? jsonEncode(dailyLog.metadata) : null,
    };
  }

  Map<String, dynamic> _foodEntryToMap(FoodEntry entry, String dailyLogId) {
    return {
      'id': entry.id,
      'daily_log_id': dailyLogId,
      'food_id': entry.foodId,
      'food_name': entry.foodName,
      'brand_name': entry.brandName,
      'quantity': entry.quantity,
      'unit': entry.unit,
      'meal_type': entry.mealType.name,
      'timestamp': entry.timestamp.toIso8601String(),
      'calories': entry.nutrition.calories,
      'protein': entry.nutrition.protein,
      'carbs': entry.nutrition.carbs,
      'fat': entry.nutrition.fat,
      'fiber': entry.nutrition.fiber,
      'sugar': entry.nutrition.sugar,
      'sodium': entry.nutrition.sodium,
      'image_url': entry.imageUrl,
      'notes': entry.notes,
      'metadata': entry.metadata != null ? jsonEncode(entry.metadata) : null,
    };
  }

  Map<String, dynamic> _waterEntryToMap(WaterEntry entry, String dailyLogId) {
    return {
      'id': entry.id,
      'daily_log_id': dailyLogId,
      'amount': entry.amount,
      'timestamp': entry.timestamp.toIso8601String(),
      'container': entry.container,
      'notes': entry.notes,
    };
  }

  Map<String, dynamic> _exerciseEntryToMap(ExerciseEntry entry, String dailyLogId) {
    return {
      'id': entry.id,
      'daily_log_id': dailyLogId,
      'name': entry.name,
      'type': entry.type.name,
      'duration_minutes': entry.durationMinutes,
      'calories_burned': entry.caloriesBurned,
      'intensity': entry.intensity,
      'timestamp': entry.timestamp.toIso8601String(),
      'notes': entry.notes,
      'metadata': entry.metadata != null ? jsonEncode(entry.metadata) : null,
    };
  }

  Map<String, dynamic> _weightEntryToMap(WeightEntry entry, String dailyLogId) {
    return {
      'id': entry.id,
      'daily_log_id': dailyLogId,
      'weight': entry.weight,
      'timestamp': entry.timestamp.toIso8601String(),
      'notes': entry.notes,
    };
  }

  Map<String, dynamic> _moodEntryToMap(MoodEntry entry, String dailyLogId) {
    return {
      'id': entry.id,
      'daily_log_id': dailyLogId,
      'level': entry.level.name,
      'emotions': jsonEncode(entry.emotions),
      'timestamp': entry.timestamp.toIso8601String(),
      'notes': entry.notes,
      'triggers': entry.triggers != null ? jsonEncode(entry.triggers) : null,
    };
  }

  Map<String, dynamic> _symptomEntryToMap(SymptomEntry entry, String dailyLogId) {
    return {
      'id': entry.id,
      'daily_log_id': dailyLogId,
      'name': entry.name,
      'severity': entry.severity,
      'timestamp': entry.timestamp.toIso8601String(),
      'notes': entry.notes,
      'possible_causes': entry.possibleCauses != null ? jsonEncode(entry.possibleCauses) : null,
    };
  }

  // Helper methods to read related entries
  Future<List<FoodEntry>> _getFoodEntries(Database db, String dailyLogId) async {
    final results = await db.query(
      _foodEntriesTable,
      where: 'daily_log_id = ?',
      whereArgs: [dailyLogId],
      orderBy: 'timestamp ASC',
    );
    
    return results.map((map) => _mapToFoodEntry(map)).toList();
  }

  Future<List<WaterEntry>> _getWaterEntries(Database db, String dailyLogId) async {
    final results = await db.query(
      _waterEntriesTable,
      where: 'daily_log_id = ?',
      whereArgs: [dailyLogId],
      orderBy: 'timestamp ASC',
    );
    
    return results.map((map) => _mapToWaterEntry(map)).toList();
  }

  Future<List<ExerciseEntry>> _getExerciseEntries(Database db, String dailyLogId) async {
    final results = await db.query(
      _exerciseEntriesTable,
      where: 'daily_log_id = ?',
      whereArgs: [dailyLogId],
      orderBy: 'timestamp ASC',
    );
    
    return results.map((map) => _mapToExerciseEntry(map)).toList();
  }

  Future<WeightEntry?> _getWeightEntry(Database db, String dailyLogId) async {
    final results = await db.query(
      _weightEntriesTable,
      where: 'daily_log_id = ?',
      whereArgs: [dailyLogId],
      limit: 1,
    );
    
    if (results.isEmpty) return null;
    return _mapToWeightEntry(results.first);
  }

  Future<List<MoodEntry>> _getMoodEntries(Database db, String dailyLogId) async {
    final results = await db.query(
      _moodEntriesTable,
      where: 'daily_log_id = ?',
      whereArgs: [dailyLogId],
      orderBy: 'timestamp ASC',
    );
    
    return results.map((map) => _mapToMoodEntry(map)).toList();
  }

  Future<List<SymptomEntry>> _getSymptomEntries(Database db, String dailyLogId) async {
    final results = await db.query(
      _symptomEntriesTable,
      where: 'daily_log_id = ?',
      whereArgs: [dailyLogId],
      orderBy: 'timestamp ASC',
    );
    
    return results.map((map) => _mapToSymptomEntry(map)).toList();
  }

  // Helper methods to convert maps to objects
  DailyLog _mapToDailyLog(
    Map<String, dynamic> map,
    List<FoodEntry> foodEntries,
    List<WaterEntry> waterEntries,
    List<ExerciseEntry> exerciseEntries,
    WeightEntry? weightEntry,
    List<MoodEntry> moodEntries,
    List<SymptomEntry> symptomEntries,
  ) {
    final nutritionSummary = DailyNutritionSummary(
      totalCalories: map['total_calories'] as double,
      totalProtein: map['total_protein'] as double,
      totalCarbs: map['total_carbs'] as double,
      totalFat: map['total_fat'] as double,
      totalFiber: map['total_fiber'] as double,
      totalSugar: map['total_sugar'] as double,
      totalSodium: map['total_sodium'] as double,
      totalWater: map['total_water'] as double,
      totalExerciseMinutes: map['total_exercise_minutes'] as int,
      totalCaloriesBurned: map['total_calories_burned'] as double?,
    );

    return DailyLog(
      id: map['id'] as String,
      userId: map['user_id'] as String,
      date: DateTime.parse(map['date'] as String),
      foodEntries: foodEntries,
      waterEntries: waterEntries,
      exerciseEntries: exerciseEntries,
      weightEntry: weightEntry,
      moodEntries: moodEntries,
      symptomEntries: symptomEntries,
      nutritionSummary: nutritionSummary,
      updatedAt: DateTime.parse(map['updated_at'] as String),
      createdAt: DateTime.parse(map['created_at'] as String),
      syncStatus: SyncStatus.values.byName(map['sync_status'] as String),
      metadata: map['metadata'] != null ? jsonDecode(map['metadata'] as String) : null,
    );
  }

  FoodEntry _mapToFoodEntry(Map<String, dynamic> map) {
    final nutrition = NutritionInfo(
      calories: map['calories'] as double,
      protein: map['protein'] as double,
      carbs: map['carbs'] as double,
      fat: map['fat'] as double,
      fiber: map['fiber'] as double,
      sugar: map['sugar'] as double,
      sodium: map['sodium'] as double,
    );

    return FoodEntry(
      id: map['id'] as String,
      foodId: map['food_id'] as String,
      foodName: map['food_name'] as String,
      brandName: map['brand_name'] as String?,
      quantity: map['quantity'] as double,
      unit: map['unit'] as String,
      mealType: MealType.values.byName(map['meal_type'] as String),
      timestamp: DateTime.parse(map['timestamp'] as String),
      nutrition: nutrition,
      imageUrl: map['image_url'] as String?,
      notes: map['notes'] as String?,
      metadata: map['metadata'] != null ? jsonDecode(map['metadata'] as String) : null,
    );
  }

  WaterEntry _mapToWaterEntry(Map<String, dynamic> map) {
    return WaterEntry(
      id: map['id'] as String,
      amount: map['amount'] as double,
      timestamp: DateTime.parse(map['timestamp'] as String),
      container: map['container'] as String?,
      notes: map['notes'] as String?,
    );
  }

  ExerciseEntry _mapToExerciseEntry(Map<String, dynamic> map) {
    return ExerciseEntry(
      id: map['id'] as String,
      name: map['name'] as String,
      type: ExerciseType.values.byName(map['type'] as String),
      durationMinutes: map['duration_minutes'] as int,
      caloriesBurned: map['calories_burned'] as double?,
      intensity: map['intensity'] as double?,
      timestamp: DateTime.parse(map['timestamp'] as String),
      notes: map['notes'] as String?,
      metadata: map['metadata'] != null ? jsonDecode(map['metadata'] as String) : null,
    );
  }

  WeightEntry _mapToWeightEntry(Map<String, dynamic> map) {
    return WeightEntry(
      id: map['id'] as String,
      weight: map['weight'] as double,
      timestamp: DateTime.parse(map['timestamp'] as String),
      notes: map['notes'] as String?,
    );
  }

  MoodEntry _mapToMoodEntry(Map<String, dynamic> map) {
    return MoodEntry(
      id: map['id'] as String,
      level: MoodLevel.values.byName(map['level'] as String),
      emotions: List<String>.from(jsonDecode(map['emotions'] as String)),
      timestamp: DateTime.parse(map['timestamp'] as String),
      notes: map['notes'] as String?,
      triggers: map['triggers'] != null ? List<String>.from(jsonDecode(map['triggers'] as String)) : null,
    );
  }

  SymptomEntry _mapToSymptomEntry(Map<String, dynamic> map) {
    return SymptomEntry(
      id: map['id'] as String,
      name: map['name'] as String,
      severity: map['severity'] as int,
      timestamp: DateTime.parse(map['timestamp'] as String),
      notes: map['notes'] as String?,
      possibleCauses: map['possible_causes'] != null ? List<String>.from(jsonDecode(map['possible_causes'] as String)) : null,
    );
  }
}