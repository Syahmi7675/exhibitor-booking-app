import 'package:flutter/material.dart';
import '../models/booth.dart';
import '../widgets/booth_grid.dart';

class BoothGrid extends StatelessWidget {
  final List<Booth> booths;
  final int rows;
  final int columns;
  final Function(Booth) onBoothTap;

  const BoothGrid({
    super.key,
    required this.booths,
    required this.rows,
    required this.columns,
    required this.onBoothTap,
  });

  @override
  Widget build(BuildContext context) {
    // Build a matrix
    List<List<Booth?>> matrix =
    List.generate(rows, (i) => List.generate(columns, (j) => null));
    for (var booth in booths) {
      if (booth.row < rows && booth.col < columns) {
        matrix[booth.row][booth.col] = booth;
      }
    }

    return Column(
      children: List.generate(rows, (rowIndex) {
        return Row(
          children: List.generate(columns, (colIndex) {
            final booth = matrix[rowIndex][colIndex];
            return Expanded(
              child: Container(
                margin: const EdgeInsets.all(4),
                child: booth != null
                    ? _BoothCard(
                  booth: booth,
                  onTap: () => onBoothTap(booth),
                )
                    : Container(
                  decoration: BoxDecoration(
                    border: Border.all(color: Colors.grey.shade300),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: const Center(
                    child: Icon(Icons.block, color: Colors.grey),
                  ),
                ),
              ),
            );
          }),
        );
      }),
    );
  }
}

class _BoothCard extends StatelessWidget {
  final Booth booth;
  final VoidCallback onTap;

  const _BoothCard({
    required this.booth,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.all(8),
        decoration: BoxDecoration(
          border: Border.all(
            color: booth.status == 'available' ? Colors.green : Colors.red,
            width: 2,
          ),
          borderRadius: BorderRadius.circular(8),
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Text(
              booth.label,
              style: const TextStyle(fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 4),
            Text(
              '\$${booth.price.toStringAsFixed(0)}',
              style: const TextStyle(fontSize: 12),
            ),
            Text(
              booth.size,
              style: const TextStyle(fontSize: 10, color: Colors.grey),
            ),
          ],
        ),
      ),
    );
  }
}