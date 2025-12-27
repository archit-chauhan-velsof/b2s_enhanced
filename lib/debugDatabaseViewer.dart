import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:path/path.dart';
import 'package:sqflite/sqflite.dart';

/// ===========================================================================
/// DEBUG DATABASE VIEWER
/// PURPOSE: View entire SQLite DB inside app (NO adb needed)
/// SAFE: Debug only (kDebugMode)
/// REMOVE: Delete this file + navigation entry
/// ===========================================================================

class DebugDatabaseViewer extends StatefulWidget {
  const DebugDatabaseViewer({super.key});

  @override
  State<DebugDatabaseViewer> createState() => _DebugDatabaseViewerState();
}

class _DebugDatabaseViewerState extends State<DebugDatabaseViewer>
    with SingleTickerProviderStateMixin {
  late Future<_DbContext> _dbContextFuture;
  TabController? _tabController;

  @override
  void initState() {
    super.initState();
    _dbContextFuture = _loadDb();
  }

  Future<_DbContext> _loadDb() async {
    final dbPath = join(
      await getDatabasesPath(),
      'barcode_to_sheet.db',
    );

    final db = await openDatabase(dbPath);

    final tableResult = await db.rawQuery(
      "SELECT name FROM sqlite_master WHERE type='table' AND name NOT LIKE 'sqlite_%'",
    );

    final tables = tableResult.map((e) => e['name'] as String).toList();
    _tabController = TabController(length: tables.length, vsync: this);

    return _DbContext(db: db, tables: tables);
  }

  @override
  Widget build(BuildContext context) {
    if (!kDebugMode) {
      return const Scaffold(
        body: Center(
          child: Text('Debug DB Viewer disabled in release build'),
        ),
      );
    }

    return FutureBuilder<_DbContext>(
      future: _dbContextFuture,
      builder: (context, snapshot) {
        if (!snapshot.hasData) {
          return const Scaffold(
            body: Center(child: CircularProgressIndicator()),
          );
        }

        final ctx = snapshot.data!;

        return Scaffold(
          appBar: AppBar(
            title: const Text('Debug Database Viewer'),
            bottom: TabBar(
              isScrollable: true,
              controller: _tabController,
              tabs: ctx.tables.map((t) => Tab(text: t)).toList(),
            ),
          ),
          body: TabBarView(
            controller: _tabController,
            children: ctx.tables
                .map((t) => _TableViewer(db: ctx.db, table: t))
                .toList(),
          ),
        );
      },
    );
  }
}

/// ===========================================================================
/// INTERNAL DATA HOLDER
/// ===========================================================================
class _DbContext {
  final Database db;
  final List<String> tables;

  _DbContext({required this.db, required this.tables});
}

/// ===========================================================================
/// TABLE VIEWER
/// ===========================================================================
class _TableViewer extends StatelessWidget {
  final Database db;
  final String table;

  const _TableViewer({
    required this.db,
    required this.table,
  });

  Future<List<Map<String, dynamic>>> _fetch() async {
    return await db.rawQuery('SELECT * FROM $table LIMIT 100');
  }

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<List<Map<String, dynamic>>>(
      future: _fetch(),
      builder: (context, snapshot) {
        if (!snapshot.hasData) {
          return const Center(child: CircularProgressIndicator());
        }

        final rows = snapshot.data!;

        if (rows.isEmpty) {
          return Center(child: Text('No data in $table'));
        }

        final columns = rows.first.keys.toList();

        return SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: SingleChildScrollView(
            child: DataTable(
              columns: columns
                  .map((c) => DataColumn(label: Text(c)))
                  .toList(),
              rows: rows
                  .map(
                    (row) => DataRow(
                  cells: columns
                      .map(
                        (c) => DataCell(
                      SizedBox(
                        width: 160,
                        child: Text(
                          '${row[c]}',
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                    ),
                  )
                      .toList(),
                ),
              )
                  .toList(),
            ),
          ),
        );
      },
    );
  }
}
