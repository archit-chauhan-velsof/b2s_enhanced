import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:intl/intl.dart';
import 'package:open_file/open_file.dart';
import 'package:share_plus/share_plus.dart';
import '../provider/export_provider.dart';
import '../model/export_file.dart';

class ExportedFilesScreen extends StatefulWidget {
  static const String routeName = '/exported-files';

  const ExportedFilesScreen({Key? key}) : super(key: key);

  @override
  State<ExportedFilesScreen> createState() => _ExportedFilesScreenState();
}

class _ExportedFilesScreenState extends State<ExportedFilesScreen> {
  String? _selectedFilter;
  final List<String> _filters = ['.xlsx', '.csv', '.xml'];

  @override
  void initState() {
    super.initState();
    Future.microtask(() {
      context.read<ExportProvider>().loadExportedFiles();
    });
  }

  String _formatFileSize(int size) {
    const int kb = 1024;
    const int mb = kb * 1024;

    if (size >= mb) {
      return '${(size / mb).toStringAsFixed(1)} MB';
    } else if (size >= kb) {
      return '${(size / kb).toStringAsFixed(1)} KB';
    } else {
      return '$size B';
    }
  }

  Future<void> _openFile(ExportFile file) async {
    try {
      final result = await OpenFile.open(file.filePath);
      if (result.type != ResultType.done) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text('Could not open file: ${result.message}')),
          );
        }
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Error opening file')),
        );
      }
    }
  }

  Future<void> _shareFile(ExportFile file) async {
    try {
      await Share.shareXFiles(
        [XFile(file.filePath)],
        text: 'Sharing ${file.fileName}',
      );
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Error sharing file')),
        );
      }
    }
  }

  Future<void> _deleteFile(ExportFile file) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Delete File'),
        content: Text('Are you sure you want to delete ${file.fileName}?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(true),
            child: const Text('Delete'),
          ),
        ],
      ),
    );

    if (confirmed == true && mounted) {
      await context.read<ExportProvider>().deleteExportedFile(file);
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('File deleted successfully')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Consumer<ExportProvider>(
      builder: (context, provider, child) {
        if (provider.isLoading) {
          return const Center(child: CircularProgressIndicator());
        }

        final allFiles = provider.exportedFiles;
        final filteredFiles = _selectedFilter == null
            ? allFiles
            : allFiles
                .where((file) =>
                    file.fileType.toLowerCase() ==
                    _selectedFilter!.toLowerCase())
                .toList();

        if (allFiles.isEmpty) {
          return Center(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(
                  Icons.folder_open,
                  size: 64,
                  color: Colors.grey,
                ),
                const SizedBox(height: 16),
                const Text(
                  'No exported files found',
                  style: TextStyle(
                    fontSize: 16,
                    color: Colors.grey,
                  ),
                ),
                const SizedBox(height: 8),
                const Text(
                  'Export files from your sheets to see them here',
                  style: TextStyle(
                    fontSize: 14,
                    color: Colors.grey,
                  ),
                ),
              ],
            ),
          );
        }

        return Column(
          children: [
            Padding(
              padding: const EdgeInsets.all(8.0),
              child: Row(
                children: [
                  const Text('Filter: '),
                  const SizedBox(width: 8),
                  ...List.generate(
                    _filters.length,
                    (index) => Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 4),
                      child: FilterChip(
                        label: Text(_filters[index]),
                        selected: _selectedFilter == _filters[index],
                        onSelected: (selected) {
                          setState(() {
                            _selectedFilter = selected ? _filters[index] : null;
                          });
                        },
                      ),
                    ),
                  ),
                ],
              ),
            ),
            Expanded(
              child: RefreshIndicator(
                onRefresh: () => provider.loadExportedFiles(),
                child: ListView.builder(
                  itemCount: filteredFiles.length,
                  itemBuilder: (context, index) {
                    final file = filteredFiles[index];
                    return Card(
                      margin: const EdgeInsets.symmetric(
                          horizontal: 8, vertical: 4),
                      child: ListTile(
                        leading: Icon(
                          file.fileType.toLowerCase() == '.xlsx'
                              ? Icons.table_chart
                              : file.fileType.toLowerCase() == '.csv'
                                  ? Icons.view_list
                                  : Icons.insert_drive_file,
                          color: Theme.of(context).primaryColor,
                        ),
                        title: Text(file.fileName),
                        subtitle: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text('Size: ${_formatFileSize(file.fileSize)}'),
                            Text(
                              'Exported: ${DateFormat('MMM dd, yyyy HH:mm').format(file.exportDate)}',
                            ),
                          ],
                        ),
                        trailing: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            IconButton(
                              icon: const Icon(Icons.open_in_new),
                              onPressed: () => _openFile(file),
                              tooltip: 'Open',
                            ),
                            IconButton(
                              icon: const Icon(Icons.share),
                              onPressed: () => _shareFile(file),
                              tooltip: 'Share',
                            ),
                            IconButton(
                              icon: const Icon(Icons.delete),
                              onPressed: () => _deleteFile(file),
                              tooltip: 'Delete',
                            ),
                          ],
                        ),
                      ),
                    );
                  },
                ),
              ),
            ),
          ],
        );
      },
    );
  }
}
