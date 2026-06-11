import 'package:cloud_firestore/cloud_firestore.dart';
import 'add_on_item.dart';

enum ApplicationStatus {
  pending,
  approved,
  rejected,
  cancelled,
}

class BoothApplication {
  final String id;
  final String eventId;
  final String exhibitorUid;
  final String companyName;
  final String companyDescription;
  final String exhibitProfile;
  final List<String> selectedBoothIds;
  final double boothPrice;          // NEW
  final String boothSize;           // NEW
  final List<AddOnItem> selectedAddOns;
  final ApplicationStatus status;
  final DateTime submittedAt;
  final DateTime? reviewedAt;
  final String? rejectionReason;
  final String contactName;         // NEW
  final String contactEmail;        // NEW
  final String contactPhone;        // NEW
  final String contactDesignation;  // NEW

  BoothApplication({
    required this.id,
    required this.eventId,
    required this.exhibitorUid,
    required this.companyName,
    required this.companyDescription,
    required this.exhibitProfile,
    required this.selectedBoothIds,
    required this.boothPrice,
    required this.boothSize,
    required this.selectedAddOns,
    required this.status,
    required this.submittedAt,
    this.reviewedAt,
    this.rejectionReason,
    required this.contactName,
    required this.contactEmail,
    required this.contactPhone,
    required this.contactDesignation,
  });

  Map<String, dynamic> toMap() {
    return {
      'eventId': eventId,
      'exhibitorUid': exhibitorUid,
      'companyName': companyName,
      'companyDescription': companyDescription,
      'exhibitProfile': exhibitProfile,
      'selectedBoothIds': selectedBoothIds,
      'boothPrice': boothPrice,
      'boothSize': boothSize,
      'selectedAddOns': selectedAddOns.map((a) => a.toMap()).toList(),
      'status': status.name,
      'submittedAt': submittedAt,
      'reviewedAt': reviewedAt,
      'rejectionReason': rejectionReason,
      'contactName': contactName,
      'contactEmail': contactEmail,
      'contactPhone': contactPhone,
      'contactDesignation': contactDesignation,
    };
  }

  factory BoothApplication.fromMap(String id, Map<String, dynamic> map) {
    return BoothApplication(
      id: id,
      eventId: map['eventId'] ?? '',
      exhibitorUid: map['exhibitorUid'] ?? '',
      companyName: map['companyName'] ?? '',
      companyDescription: map['companyDescription'] ?? '',
      exhibitProfile: map['exhibitProfile'] ?? '',
      selectedBoothIds: List<String>.from(map['selectedBoothIds'] ?? []),
      boothPrice: (map['boothPrice'] ?? 0).toDouble(),
      boothSize: map['boothSize'] ?? '',
      selectedAddOns: (map['selectedAddOns'] as List?)
          ?.map((a) => AddOnItem.fromMap(a))
          .toList() ??
          [],
      status: ApplicationStatus.values.firstWhere(
            (e) => e.name == map['status'],
        orElse: () => ApplicationStatus.pending,
      ),
      submittedAt: (map['submittedAt'] as Timestamp).toDate(),
      reviewedAt: (map['reviewedAt'] as Timestamp?)?.toDate(),
      rejectionReason: map['rejectionReason'],
      contactName: map['contactName'] ?? '',
      contactEmail: map['contactEmail'] ?? '',
      contactPhone: map['contactPhone'] ?? '',
      contactDesignation: map['contactDesignation'] ?? '',
    );
  }
}