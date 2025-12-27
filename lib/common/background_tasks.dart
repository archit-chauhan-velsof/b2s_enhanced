import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:sqflite/sqflite.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import '../database/dynamic_inventory_tables.dart';
import '../database/dynamic_tables.dart';
import '../database/table_inventory_sheets_columns.dart';
import '../database/table_sheet_columns.dart';
import '../helper/local_shared_preferences.dart';
import 'package:firebase_database/firebase_database.dart';
import 'package:firebase_core/firebase_core.dart';

class ImportData {
  static const String PROGRESS_KEY = 'progress';
  static const String TOTAL_KEY = 'total';
  static const String CURRENT_KEY = 'current';
  static const String STATUS_KEY = 'status';
  static const String NOTIFICATION_CHANNEL_ID = 'import_progress';
  static const String NOTIFICATION_CHANNEL_NAME = 'Import Progress';
  static const int NOTIFICATION_ID = 1;

  static final FlutterLocalNotificationsPlugin _notificationsPlugin = FlutterLocalNotificationsPlugin();

  // Add a field to store the root isolate token
  static RootIsolateToken? _rootIsolateToken;

  static Future<void> initializeNotifications() async {
    const AndroidInitializationSettings initializationSettingsAndroid =
        AndroidInitializationSettings('@mipmap/ic_launcher');
    
    const InitializationSettings initializationSettings =
        InitializationSettings(android: initializationSettingsAndroid);
    
    await _notificationsPlugin.initialize(initializationSettings);

    // Create notification channel for Android
    await _notificationsPlugin
        .resolvePlatformSpecificImplementation<
            AndroidFlutterLocalNotificationsPlugin>()
        ?.createNotificationChannel(
          const AndroidNotificationChannel(
            NOTIFICATION_CHANNEL_ID,
            NOTIFICATION_CHANNEL_NAME,
            importance: Importance.high,
          ),
        );
  }

  static Future<void> _showProgressNotification(int progress, String status) async {
    final AndroidNotificationDetails androidDetails = AndroidNotificationDetails(
      NOTIFICATION_CHANNEL_ID,
      NOTIFICATION_CHANNEL_NAME,
      channelShowBadge: false,
      importance: Importance.high,
      priority: Priority.high,
      onlyAlertOnce: true,
      showProgress: true,
      maxProgress: 100,
      progress: progress,
    );

    await _notificationsPlugin.show(
      NOTIFICATION_ID,
      'Importing Data',
      status,
      NotificationDetails(android: androidDetails),
    );
  }

  static Future<void> importDataInBackground({
    required Database db,
    required String sheetId,
    required List<List<String>> data,
    required Function(Map<String, dynamic>) onProgress,
    required bool isInventory,
    bool isEnterprise = false,
  }) async {
    try {
      // Get the root isolate token
      _rootIsolateToken = RootIsolateToken.instance;
      bool useIsolate = _rootIsolateToken != null && !isEnterprise;

      await initializeNotifications();
      
      // For enterprise sheets, we'll process in the main isolate to avoid Firebase initialization issues
      if (isEnterprise) {
        // Ensure Firebase is initialized in the main isolate
        if (Firebase.apps.isEmpty) {
          try {
            await Firebase.initializeApp();
          } catch (e) {
            onProgress({
              PROGRESS_KEY: -1,
              STATUS_KEY: 'Error: Failed to initialize Firebase',
            });
            return;
          }
        }
      }
      
      final int batchSize = 1000; // Increased batch size for better performance
      final int totalRecords = data.length;
      int processedRecords = 0;

      // Process data in batches
      for (int i = 0; i < data.length; i += batchSize) {
        final int end = (i + batchSize < data.length) ? i + batchSize : data.length;
        final batch = data.sublist(i, end);

        try {
          if (useIsolate) {
            await compute(_processBatch, {
              'batch': batch,
              'sheetId': sheetId,
              'isInventory': isInventory,
              'db': db,
              'rootIsolateToken': _rootIsolateToken,
              'isEnterprise': isEnterprise,
            });
          } else {
            // Process in the main isolate
            if (isEnterprise) {
              await _processEnterpriseData(batch, sheetId);
            } else {
              await _processBatchInMainIsolate(batch, sheetId, isInventory, db);
            }
          }
        } catch (e) {
          // If we encounter an isolate error, fall back to the main isolate
          if (useIsolate) {
            useIsolate = false;
            if (isEnterprise) {
              await _processEnterpriseData(batch, sheetId);
            } else {
              await _processBatchInMainIsolate(batch, sheetId, isInventory, db);
            }
          }
        }

        processedRecords += batch.length;
        final int progress = (processedRecords / totalRecords * 100).round();
        final String status = 'Processing records $processedRecords of $totalRecords';

        // Update both notification and callback
        await _showProgressNotification(progress, status);
        onProgress({
          PROGRESS_KEY: progress,
          TOTAL_KEY: totalRecords,
          CURRENT_KEY: processedRecords,
          STATUS_KEY: status,
        });
      }

      // Show completion notification
      await _showProgressNotification(100, 'Import completed successfully');
      onProgress({
        PROGRESS_KEY: 100,
        TOTAL_KEY: totalRecords,
        CURRENT_KEY: totalRecords,
        STATUS_KEY: 'Import completed successfully',
      });

      // Remove the notification after a delay
      await Future.delayed(const Duration(seconds: 2));
      await _notificationsPlugin.cancel(NOTIFICATION_ID);

    } catch (e) {
      await _showProgressNotification(-1, 'Error during import');
      onProgress({
        PROGRESS_KEY: -1,
        STATUS_KEY: 'Error during import',
      });
      rethrow;
    }
  }

  // Add a method to verify the table structure exists
  static Future<bool> _verifyTableExists(Database db, String tableName) async {
    try {
      // Check if the table exists by querying the sqlite_master table
      final result = await db.rawQuery(
        "SELECT name FROM sqlite_master WHERE type='table' AND name=?",
        [tableName]
      );
      return result.isNotEmpty;
    } catch (e) {
      print('Error verifying table $tableName: $e');
      return false;
    }
  }

  // Add a method to get the actual column names from the table schema
  static Future<List<String>> _getTableColumns(Database db, String tableName) async {
    try {
      final List<Map<String, dynamic>> result = await db.rawQuery('PRAGMA table_info($tableName)');
      return result.map((col) => col['name'] as String).toList();
    } catch (e) {
      print('Error getting columns for table $tableName: $e');
      return [];
    }
  }

  static Future<void> _processBatch(Map<String, dynamic> params) async {
    // Initialize the binary messenger for the background isolate with the token
    final rootIsolateToken = params['rootIsolateToken'] as RootIsolateToken;
    BackgroundIsolateBinaryMessenger.ensureInitialized(rootIsolateToken);
    
    final List<List<String>> batch = params['batch'];
    final String sheetId = params['sheetId'];
    final bool isInventory = params['isInventory'];
    final Database db = params['db'];
    final bool isEnterprise = params['isEnterprise'] ?? false;

    if (isEnterprise) {
      // For Enterprise sheets, we need to use Firebase
      try {
        // Initialize Firebase in the background isolate
        if (Firebase.apps.isEmpty) {
          await Firebase.initializeApp();
        }
        await _processEnterpriseData(batch, sheetId);
      } catch (e) {
        // If Firebase initialization fails, we can't process the data
        return;
      }
      return;
    }

    // Verify the table exists before proceeding
    final String tableName = isInventory ? 'Inventory_$sheetId' : 'Sheet_$sheetId';
    final bool tableExists = await _verifyTableExists(db, tableName);
    if (!tableExists) {
      return;
    }

    // Get the actual column names from the table schema
    final List<String> tableColumns = await _getTableColumns(db, tableName);
    if (tableColumns.isEmpty) {
      return;
    }
    
    // Filter out the _id column (primary key)
    final List<String> dataColumns = tableColumns.where((col) => col != '_id').toList();

    // Fetch the actual column IDs from the database
    List<int> columnIds = [];
    try {
      if (isInventory) {
        // Get the actual column IDs for inventory tables
        final columns = await TableInventorySheetsColumns.fetchAllSheetColumnsOfSheet(db, sheetId);
        columnIds = columns.map((col) => int.parse(col.id)).toList();
      } else {
        // Get the actual column IDs for standard tables
        final columns = await TableSheetColumns.fetchAllSheetColumnsOfSheet(db, sheetId);
        columnIds = columns.map((col) => int.parse(col.id)).toList();
      }
      
      if (columnIds.isEmpty) {
        // Extract column IDs from the column names (e.g., "field_123" -> 123)
        columnIds = dataColumns.map((col) {
          if (col.startsWith('field_')) {
            final idStr = col.substring('field_'.length);
            return int.tryParse(idStr) ?? 0;
          }
          return 0;
        }).where((id) => id > 0).toList();
        
        if (columnIds.isEmpty) {
          // Fall back to using sequential IDs if we can't extract IDs from column names
          columnIds = List.generate(batch.isNotEmpty ? batch[0].length : 0, (i) => i + 1);
        }
      }
    } catch (e) {
      // Extract column IDs from the column names (e.g., "field_123" -> 123)
      columnIds = dataColumns.map((col) {
        if (col.startsWith('field_')) {
          final idStr = col.substring('field_'.length);
          return int.tryParse(idStr) ?? 0;
        }
        return 0;
      }).where((id) => id > 0).toList();
      
      if (columnIds.isEmpty) {
        // Fall back to using sequential IDs if we can't extract IDs from column names
        columnIds = List.generate(batch.isNotEmpty ? batch[0].length : 0, (i) => i + 1);
      }
    }

    // Process records in batch
    for (final record in batch) {
      try {
        if (record.isEmpty) {
          continue;
        }
        
        // Make sure we don't try to access more columns than exist in the record or the table
        final int columnCount = [record.length, columnIds.length, dataColumns.length]
            .reduce((a, b) => a < b ? a : b);
        
        List<FieldIds> fieldIds = [];
        for (int i = 0; i < columnCount; i++) {
          // Use the actual column IDs from the database
          fieldIds.add(FieldIds(
            sheetId,
            columnIds[i],
            record[i].trim(), // Trim whitespace from data
          ));
        }

        if (isInventory) {
          try {
            await DynamicInventoryTables.insertAllFormDataToDatabase(
              db,
              sheetId,
              fieldIds,
            );
          } catch (e) {
            // Continue with next record even if this one fails
          }
        } else {
          try {
            await DynamicTables.insertAllFormDataToDatabase(
              db,
              fieldIds,
              DateTime.now().toString(),
            );
          } catch (e) {
            // Continue with next record even if this one fails
          }
        }
      } catch (e) {
        // Continue with next record
      }
    }
  }

  // Add a method to process enterprise data
  static Future<void> _processEnterpriseData(List<List<String>> batch, String sheetId) async {
    try {
      // Ensure Firebase is initialized
      if (Firebase.apps.isEmpty) {
        try {
          await Firebase.initializeApp();
        } catch (e) {
          return;
        }
      }
      
      // Get the Firebase references
      final prefs = LocalSharedPreference();
      final firebaseEnterpriseId = await prefs.getFirebaseEnterpriseId();
      
      if (firebaseEnterpriseId.isEmpty) {
        return;
      }
      
      final dbSheetValues = FirebaseDatabase.instance.ref().child('sheet_values').child(firebaseEnterpriseId).child(sheetId);
      final dbColumns = FirebaseDatabase.instance.ref().child('sheet_columns').child(firebaseEnterpriseId).child(sheetId);
      
      // Get the columns
      final columnsSnapshot = await dbColumns.get();
      if (!columnsSnapshot.exists) {
        // Check if the sheet exists
        final dbSheet = FirebaseDatabase.instance.ref().child('sheets').child(firebaseEnterpriseId).child(sheetId);
        final sheetSnapshot = await dbSheet.get();
        if (!sheetSnapshot.exists) {
          // Sheet doesn't exist
          return;
        }
        // Sheet exists but columns don't
        return;
      }
      
      // Extract column data from the snapshot
      final columnsData = columnsSnapshot.value;
      if (columnsData == null || columnsData is! Map) {
        return;
      }
      
      final Map<dynamic, dynamic> columnsMap = columnsData as Map<dynamic, dynamic>;
      
      // Create a list of column objects with their IDs and creation dates
      final List<Map<String, dynamic>> columnsList = [];
      
      columnsMap.forEach((key, value) {
        if (value is Map) {
          final columnId = key.toString();
          final columnName = value.containsKey('columnName') ? value['columnName'].toString() : '';
          final createdDate = value.containsKey('createdDate') ? value['createdDate'].toString() : '';
          final columnOrder = value.containsKey('columnOrder') ? value['columnOrder'] as int? : null;
          
          columnsList.add({
            'id': columnId,
            'name': columnName,
            'createdDate': createdDate,
            'order': columnOrder,
          });
        }
      });
      
      // Sort columns by order if available, otherwise by createdDate
      columnsList.sort((a, b) {
        // First try to sort by columnOrder if available
        if (a['order'] != null && b['order'] != null) {
          return (a['order'] as int).compareTo(b['order'] as int);
        }
        
        // Fall back to createdDate
        return a['createdDate'].compareTo(b['createdDate']);
      });
      
      // Extract sorted column IDs and names
      final List<String> columnIds = columnsList.map((col) => col['id'] as String).toList();
      final Map<String, String> columnNames = {
        for (var col in columnsList) col['id'] as String: col['name'] as String
      };
      
      if (columnIds.isEmpty) {
        return;
      }
      
      // Process each record
      int successCount = 0;
      int errorCount = 0;
      
      // Prepare user metadata once to avoid repeated async calls
      final emailId = await prefs.getEmailId();
      final userName = await prefs.getUserName();
      final currentDateTime = DateTime.now().toString();
      
      // Prepare batch updates for better performance
      final Map<String, Map<String, dynamic>> batchUpdates = {};
      
      // First row of batch contains headers, so we need to map them to column IDs
      List<String> headers = [];
      Map<int, String> columnIndexToId = {};
      
      if (batch.isNotEmpty && batch[0].isNotEmpty) {
        headers = batch[0];
        
        // Create a mapping from header index to column ID
        for (int i = 0; i < headers.length; i++) {
          final String headerName = headers[i].trim();
          
          // Find the column ID that matches this header name
          for (var column in columnsList) {
            if (column['name'].toString().trim() == headerName) {
              columnIndexToId[i] = column['id'].toString();
              break;
            }
          }
        }
        
        // Skip the header row for processing
        batch = batch.sublist(1);
      }
      
      for (final record in batch) {
        try {
          if (record.isEmpty) {
            continue;
          }
          
          // Create a map for the record
          final String entryId = dbSheetValues.push().key ?? '';
          if (entryId.isEmpty) {
            errorCount++;
            continue;
          }
          
          final Map<String, dynamic> data = {};
          
          // If we have header mapping, use it to map values to the correct columns
          if (columnIndexToId.isNotEmpty) {
            for (int i = 0; i < record.length; i++) {
              if (columnIndexToId.containsKey(i)) {
                final String columnId = columnIndexToId[i]!;
                final String value = record[i].trim();
                data[columnId] = value;
              }
            }
          } else {
            // Fall back to sequential mapping if headers don't match
            final int columnCount = record.length < columnIds.length ? record.length : columnIds.length;
            for (int i = 0; i < columnCount; i++) {
              final String columnId = columnIds[i];
              final String value = record[i].trim();
              data[columnId] = value;
            }
          }
          
          // Add metadata
          data['is_locked'] = 'false';
          data['locked_by_user'] = '';
          data['updated_by_id'] = emailId;
          data['modified_date'] = currentDateTime;
          data['updated_by_user'] = userName;
          
          // Add to batch updates
          batchUpdates[entryId] = data;
          successCount++;
        } catch (e) {
          errorCount++;
          // Continue with next record
        }
      }
      
      // Perform batch update to Firebase for better performance
      if (batchUpdates.isNotEmpty) {
        await dbSheetValues.update(batchUpdates);
      }
    } catch (e) {
      // Silent error handling
    }
  }

  // Add a method to process the batch in the main isolate as a fallback
  static Future<void> _processBatchInMainIsolate(
      List<List<String>> batch, String sheetId, bool isInventory, Database db) async {
    // Verify the table exists before proceeding
    final String tableName = isInventory ? 'Inventory_$sheetId' : 'Sheet_$sheetId';
    final bool tableExists = await _verifyTableExists(db, tableName);
    if (!tableExists) {
      return;
    }

    // Get the actual column names from the table schema
    final List<String> tableColumns = await _getTableColumns(db, tableName);
    if (tableColumns.isEmpty) {
      return;
    }
    
    // Filter out the _id column (primary key)
    final List<String> dataColumns = tableColumns.where((col) => col != '_id').toList();

    // Fetch the actual column IDs from the database
    List<int> columnIds = [];
    try {
      if (isInventory) {
        // Get the actual column IDs for inventory tables
        final columns = await TableInventorySheetsColumns.fetchAllSheetColumnsOfSheet(db, sheetId);
        columnIds = columns.map((col) => int.parse(col.id)).toList();
      } else {
        // Get the actual column IDs for standard tables
        final columns = await TableSheetColumns.fetchAllSheetColumnsOfSheet(db, sheetId);
        columnIds = columns.map((col) => int.parse(col.id)).toList();
      }
      
      if (columnIds.isEmpty) {
        // Extract column IDs from the column names (e.g., "field_123" -> 123)
        columnIds = dataColumns.map((col) {
          if (col.startsWith('field_')) {
            final idStr = col.substring('field_'.length);
            return int.tryParse(idStr) ?? 0;
          }
          return 0;
        }).where((id) => id > 0).toList();
        
        if (columnIds.isEmpty) {
          // Fall back to using sequential IDs if we can't extract IDs from column names
          columnIds = List.generate(batch.isNotEmpty ? batch[0].length : 0, (i) => i + 1);
        }
      }
    } catch (e) {
      // Extract column IDs from the column names (e.g., "field_123" -> 123)
      columnIds = dataColumns.map((col) {
        if (col.startsWith('field_')) {
          final idStr = col.substring('field_'.length);
          return int.tryParse(idStr) ?? 0;
        }
        return 0;
      }).where((id) => id > 0).toList();
      
      if (columnIds.isEmpty) {
        // Fall back to using sequential IDs if we can't extract IDs from column names
        columnIds = List.generate(batch.isNotEmpty ? batch[0].length : 0, (i) => i + 1);
      }
    }
    
    // This is the same logic as _processBatch but runs in the main isolate
    for (final record in batch) {
      try {
        if (record.isEmpty) {
          continue;
        }
        
        // Make sure we don't try to access more columns than exist in the record or the table
        final int columnCount = [record.length, columnIds.length, dataColumns.length]
            .reduce((a, b) => a < b ? a : b);
        
        List<FieldIds> fieldIds = [];
        for (int i = 0; i < columnCount; i++) {
          // Use the actual column IDs from the database
          fieldIds.add(FieldIds(
            sheetId,
            columnIds[i],
            record[i].trim(), // Trim whitespace from data
          ));
        }

        if (isInventory) {
          try {
            await DynamicInventoryTables.insertAllFormDataToDatabase(
              db,
              sheetId,
              fieldIds,
            );
          } catch (e) {
            // Continue with next record even if this one fails
          }
        } else {
          try {
            await DynamicTables.insertAllFormDataToDatabase(
              db,
              fieldIds,
              DateTime.now().toString(),
            );
          } catch (e) {
            // Continue with next record even if this one fails
          }
        }
      } catch (e) {
        // Continue with next record
      }
    }
  }
}