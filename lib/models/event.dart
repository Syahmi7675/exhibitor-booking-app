import 'package:cloud_firestore/cloud_firestore.dart';
import 'booth.dart';

class ExhibitionEvent {
  final String id;
  final String organizerUid;
  final String name;
  final String description;
  final DateTime startDate;
  final DateTime endDate;
  final String location;
  final String status;
  final int gridRows;
  final int gridColumns;
  final List<Booth> booths;
  final bool preventAdjacentBooths;
  final bool isPublished;
  final String? floorPlanImageUrl;
  final String category;// new field
  final String? imageUrl;
  final String? coverImageUrl;
  final String approvalStatus; // 'pending', 'approved', 'rejected'
  final String? rejectionReason;

  ExhibitionEvent({
    required this.id,
    required this.organizerUid,
    required this.name,
    required this.description,
    required this.startDate,
    required this.endDate,
    required this.location,
    required this.status,
    required this.gridRows,
    required this.gridColumns,
    required this.booths,
    required this.preventAdjacentBooths,
    this.isPublished = false,
    this.floorPlanImageUrl,
    this.category = 'General',   // default value
    this.imageUrl,
    this.coverImageUrl,
    this.approvalStatus = 'pending',
    this.rejectionReason,
  });

  // Computed status based on current date
  String get computedStatus {
    final now = DateTime.now();
    if (now.isBefore(startDate)) return 'Upcoming';
    if (now.isAfter(endDate)) return 'Completed';
    return 'Ongoing';
  }

  factory ExhibitionEvent.fromFirestore(DocumentSnapshot doc) {
    final data = doc.data() as Map<String, dynamic>;
    final boothsData = List<Map<String, dynamic>>.from(data['booths'] ?? []);
    return ExhibitionEvent(
      id: doc.id,
      organizerUid: data['organizerUid'] ?? '',
      name: data['name'] ?? '',
      description: data['description'] ?? '',
      startDate: (data['startDate'] as Timestamp).toDate(),
      endDate: (data['endDate'] as Timestamp).toDate(),
      location: data['location'] ?? '',
      status: data['status'] ?? 'Upcoming',
      gridRows: data['gridRows'] ?? 0,
      gridColumns: data['gridColumns'] ?? 0,
      booths: boothsData.map((b) => Booth.fromMap(b)).toList(),
      preventAdjacentBooths: data['preventAdjacentBooths'] ?? true,
      isPublished: data['isPublished'] ?? false,
      floorPlanImageUrl: data['floorPlanImageUrl'],
      category: data['category'] ?? 'General',
      imageUrl: data['imageUrl'],
      coverImageUrl: data['coverImageUrl'],
      approvalStatus: data['approvalStatus'] ?? 'pending',
      rejectionReason: data['rejectionReason'],
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'organizerUid': organizerUid,
      'name': name,
      'description': description,
      'startDate': startDate,
      'endDate': endDate,
      'location': location,
      'status': status,
      'gridRows': gridRows,
      'gridColumns': gridColumns,
      'booths': booths.map((b) => b.toMap()).toList(),
      'preventAdjacentBooths': preventAdjacentBooths,
      'isPublished': isPublished,
      'floorPlanImageUrl': floorPlanImageUrl,
      'category': category,
      'imageUrl': imageUrl,
      'coverImageUrl': coverImageUrl,
      'approvalStatus': approvalStatus,
      'rejectionReason': rejectionReason,
    };
  }

  bool get isActive {
    return computedStatus != 'Completed' && approvalStatus != 'cancelled';
  }
}

