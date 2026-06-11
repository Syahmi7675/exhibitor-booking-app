class Booth {
  final int row;
  final int col;
  final String label;
  double price;      // was final
  String size;       // was final
  String category;   // was final
  String status;     // was final

  Booth({
    required this.row,
    required this.col,
    required this.label,
    required this.price,
    required this.size,
    required this.category,
    required this.status,
  });

  factory Booth.fromMap(Map<String, dynamic> map) {
    return Booth(
      row: map['row'] ?? 0,
      col: map['col'] ?? 0,
      label: map['label'] ?? '',
      price: (map['price'] ?? 0).toDouble(),
      size: map['size'] ?? '',
      category: map['category'] ?? '',
      status: map['status'] ?? 'available',
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'row': row,
      'col': col,
      'label': label,
      'price': price,
      'size': size,
      'category': category,
      'status': status,
    };
  }
}