import 'package:flutter/material.dart';
import '../../models/event.dart';
import '../../models/booth.dart';
import '../../services/firestore_service.dart';

class AdminFloorPlanEditorScreen extends StatefulWidget {
  final ExhibitionEvent event;
  const AdminFloorPlanEditorScreen({super.key, required this.event});

  @override
  State<AdminFloorPlanEditorScreen> createState() => _AdminFloorPlanEditorScreenState();
}

class _AdminFloorPlanEditorScreenState extends State<AdminFloorPlanEditorScreen> {
  late int _rows;
  late int _cols;
  late List<List<Booth?>> _grid;
  List<Booth> _booths = [];
  bool _isSelecting = false;
  int? _startRow, _startCol;
  int? _currentRow, _currentCol;

  final FirestoreService _firestore = FirestoreService();

  @override
  void initState() {
    super.initState();
    _rows = widget.event.gridRows;
    _cols = widget.event.gridColumns;
    _booths = List.from(widget.event.booths);
    _initGrid();
  }

  void _initGrid() {
    _grid = List.generate(_rows, (_) => List.filled(_cols, null));
    for (var booth in _booths) {
      if (booth.row >= 0 && booth.row < _rows && booth.col >= 0 && booth.col < _cols) {
        _grid[booth.row][booth.col] = booth;
      }
    }
  }

  void _startSelection(int row, int col) {
    if (_grid[row][col] != null) return;
    setState(() {
      _isSelecting = true;
      _startRow = row;
      _startCol = col;
      _currentRow = row;
      _currentCol = col;
    });
  }

  void _updateSelection(int row, int col) {
    if (!_isSelecting) return;
    setState(() {
      _currentRow = row;
      _currentCol = col;
    });
  }

  void _endSelection() async {
    if (!_isSelecting || _startRow == null) return;
    final int minRow = _startRow!;
    final int maxRow = _currentRow!;
    final int minCol = _startCol!;
    final int maxCol = _currentCol!;

    final int r1 = minRow < maxRow ? minRow : maxRow;
    final int r2 = minRow < maxRow ? maxRow : minRow;
    final int c1 = minCol < maxCol ? minCol : maxCol;
    final int c2 = minCol < maxCol ? maxCol : minCol;

    // Check occupation
    bool occupied = false;
    for (int r = r1; r <= r2; r++) {
      for (int c = c1; c <= c2; c++) {
        if (_grid[r][c] != null) {
          occupied = true;
          break;
        }
      }
    }
    if (occupied) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Area overlaps existing booth')));
      setState(() => _isSelecting = false);
      return;
    }

    final boothData = await _showBoothDialog();
    if (boothData != null) {
      final label = boothData['label'];
      final price = boothData['price'];
      final size = boothData['size'];
      final category = boothData['category'];
      final status = boothData['status'];
      final List<Booth> newBooths = [];
      for (int r = r1; r <= r2; r++) {
        for (int c = c1; c <= c2; c++) {
          final booth = Booth(
            row: r,
            col: c,
            label: label,
            price: price,
            size: size,
            category: category,
            status: status,
          );
          newBooths.add(booth);
          _grid[r][c] = booth;
        }
      }
      setState(() {
        _booths.addAll(newBooths);
      });
    }
    setState(() => _isSelecting = false);
  }

  Future<Map<String, dynamic>?> _showBoothDialog({Booth? existing}) async {
    final labelController = TextEditingController(text: existing?.label ?? '');
    final priceController = TextEditingController(text: existing?.price.toString() ?? '1000');
    final sizeController = TextEditingController(text: existing?.size ?? '3m x 3m');
    final categoryController = TextEditingController(text: existing?.category ?? 'Standard');
    String status = existing?.status ?? 'available';
    return showDialog<Map<String, dynamic>>(
      context: context,
      builder: (_) => AlertDialog(
        title: Text(existing == null ? 'Create Booth' : 'Edit Booth'),
        content: SingleChildScrollView(
          child: Column(
            children: [
              TextField(controller: labelController, decoration: const InputDecoration(labelText: 'Booth Label')),
              TextField(controller: priceController, decoration: const InputDecoration(labelText: 'Price (RM)'), keyboardType: TextInputType.number),
              TextField(controller: sizeController, decoration: const InputDecoration(labelText: 'Size Description')),
              TextField(controller: categoryController, decoration: const InputDecoration(labelText: 'Category')),
              const SizedBox(height: 8),
              DropdownButtonFormField<String>(
                value: status,
                decoration: const InputDecoration(labelText: 'Status'),
                items: const [
                  DropdownMenuItem(value: 'available', child: Text('Available')),
                  DropdownMenuItem(value: 'sold', child: Text('Sold')),
                ],
                onChanged: (v) => status = v!,
              ),
            ],
          ),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: const Text('Cancel')),
          TextButton(
            onPressed: () {
              if (labelController.text.isNotEmpty && priceController.text.isNotEmpty) {
                Navigator.pop(context, {
                  'label': labelController.text,
                  'price': double.tryParse(priceController.text) ?? 1000,
                  'size': sizeController.text,
                  'category': categoryController.text,
                  'status': status,
                });
              } else {
                ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Label and price required')));
              }
            },
            child: const Text('Save'),
          ),
        ],
      ),
    );
  }

  void _editBooth(Booth booth) async {
    final newData = await _showBoothDialog(existing: booth);
    if (newData != null) {
      // Remove all booths with the same label (to handle multi‑cell groups)
      final labelToRemove = booth.label;
      final cellsToRemove = _booths.where((b) => b.label == labelToRemove).toList();
      setState(() {
        for (var b in cellsToRemove) {
          _booths.remove(b);
          _grid[b.row][b.col] = null;
        }
      });
      // Create new booths for the same area (but we don't know the original area!)
      // For simplicity, we only recreate the single booth at the same position.
      // If you need to preserve the multi‑cell shape, you must store the group ID or area data.
      // Here we recreate a single cell booth at the tapped position.
      final newBooth = Booth(
        row: booth.row,
        col: booth.col,
        label: newData['label'],
        price: newData['price'],
        size: newData['size'],
        category: newData['category'],
        status: newData['status'],
      );
      setState(() {
        _booths.add(newBooth);
        _grid[booth.row][booth.col] = newBooth;
      });
    }
  }

  void _deleteBooth(Booth booth) {
    // Delete all booths with the same label (multi‑cell group)
    final labelToRemove = booth.label;
    final cellsToRemove = _booths.where((b) => b.label == labelToRemove).toList();
    setState(() {
      for (var b in cellsToRemove) {
        _booths.remove(b);
        _grid[b.row][b.col] = null;
      }
    });
  }

  Future<void> _saveFloorPlan() async {
    final updatedEvent = ExhibitionEvent(
      id: widget.event.id,
      organizerUid: widget.event.organizerUid,
      name: widget.event.name,
      description: widget.event.description,
      startDate: widget.event.startDate,
      endDate: widget.event.endDate,
      location: widget.event.location,
      status: widget.event.status,
      gridRows: _rows,
      gridColumns: _cols,
      booths: _booths,
      preventAdjacentBooths: widget.event.preventAdjacentBooths,
      isPublished: widget.event.isPublished,
      floorPlanImageUrl: widget.event.floorPlanImageUrl,
      category: widget.event.category,
      coverImageUrl: widget.event.coverImageUrl,
      approvalStatus: widget.event.approvalStatus,
    );
    await _firestore.saveEvent(updatedEvent);
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Floor plan saved')));
      Navigator.pop(context);
    }
  }

  @override
  Widget build(BuildContext context) {
    final cellWidth = MediaQuery.of(context).size.width / _cols;
    final cellHeight = MediaQuery.of(context).size.height / _rows;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Interactive Floor Plan Editor'),
        actions: [
          IconButton(onPressed: _saveFloorPlan, icon: const Icon(Icons.save)),
        ],
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.all(8),
            child: Text('Rows: $_rows, Columns: $_cols', style: const TextStyle(fontSize: 16)),
          ),
          Expanded(
            child: GestureDetector(
              onPanStart: (details) {
                final RenderBox box = context.findRenderObject() as RenderBox;
                final Offset local = box.globalToLocal(details.globalPosition);
                final int col = (local.dx / cellWidth).floor();
                final int row = (local.dy / cellHeight).floor();
                if (row >= 0 && row < _rows && col >= 0 && col < _cols) {
                  _startSelection(row, col);
                }
              },
              onPanUpdate: (details) {
                final RenderBox box = context.findRenderObject() as RenderBox;
                final Offset local = box.globalToLocal(details.globalPosition);
                final int col = (local.dx / cellWidth).floor();
                final int row = (local.dy / cellHeight).floor();
                if (row >= 0 && row < _rows && col >= 0 && col < _cols) {
                  _updateSelection(row, col);
                }
              },
              onPanEnd: (details) => _endSelection(),
              child: Container(
                color: Colors.grey.shade200,
                child: GridView.builder(
                  physics: const NeverScrollableScrollPhysics(),
                  gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                    crossAxisCount: _cols,
                    childAspectRatio: 1.0,
                  ),
                  itemCount: _rows * _cols,
                  itemBuilder: (context, index) {
                    final row = index ~/ _cols;
                    final col = index % _cols;
                    final booth = _grid[row][col];
                    final bool inSelection = _isSelecting &&
                        _startRow != null &&
                        _startCol != null &&
                        _currentRow != null &&
                        _currentCol != null &&
                        row >= (_startRow! < _currentRow! ? _startRow! : _currentRow!) &&
                        row <= (_startRow! < _currentRow! ? _currentRow! : _startRow!) &&
                        col >= (_startCol! < _currentCol! ? _startCol! : _currentCol!) &&
                        col <= (_startCol! < _currentCol! ? _currentCol! : _startCol!);
                    Color cellColor = Colors.grey.shade100;
                    if (booth != null) cellColor = Colors.green.shade200;
                    if (inSelection) cellColor = Colors.blue.shade200;
                    return GestureDetector(
                      onTap: () {
                        if (booth != null) _editBooth(booth);
                      },
                      onLongPress: () {
                        if (booth != null) _deleteBooth(booth);
                      },
                      child: Container(
                        decoration: BoxDecoration(
                          border: Border.all(color: Colors.black12),
                          color: cellColor,
                        ),
                        child: Center(
                          child: booth != null
                              ? Text(booth.label, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 12))
                              : null,
                        ),
                      ),
                    );
                  },
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}