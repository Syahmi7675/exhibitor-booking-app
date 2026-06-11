class AddOnItem {
  final String id;
  final String name;
  final double price;
  final String description;

  AddOnItem({
    required this.id,
    required this.name,
    required this.price,
    required this.description,
  });

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'name': name,
      'price': price,
      'description': description,
    };
  }

  factory AddOnItem.fromMap(Map<String, dynamic> map) {
    return AddOnItem(
      id: map['id'] ?? '',
      name: map['name'] ?? '',
      price: (map['price'] ?? 0).toDouble(),
      description: map['description'] ?? '',
    );
  }
}

// Predefined add-ons (can be fetched from Firestore later)
List<AddOnItem> getDefaultAddOns() {
  return [
    AddOnItem(id: 'table', name: 'Table', price: 50, description: 'Folding table 6ft'),
    AddOnItem(id: 'chairs', name: 'Chairs (2)', price: 30, description: 'Two chairs'),
    AddOnItem(id: 'wifi', name: 'Premium WiFi', price: 100, description: 'Dedicated high-speed internet'),
    AddOnItem(id: 'electrical', name: 'Electrical outlet', price: 75, description: 'Standard 110V outlet'),
    AddOnItem(id: 'spotlight', name: 'Promotional Spotlight', price: 200, description: 'Spotlight on booth'),
  ];
}