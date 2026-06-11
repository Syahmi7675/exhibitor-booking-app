import 'package:cloud_firestore/cloud_firestore.dart';
import '../models/booth.dart';
import '../models/event.dart';
import '../models/booth_application.dart';

class BoothService {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  // Check if a booth is available (not booked by any approved application)
  Future<bool> isBoothAvailable(String eventId, String boothLabel) async {
    final applications = await _firestore
        .collection('booth_applications')
        .where('eventId', isEqualTo: eventId)
        .where('status', isEqualTo: 'approved')
        .get();
    for (var doc in applications.docs) {
      final app = BoothApplication.fromMap(doc.id, doc.data());
      if (app.selectedBoothIds.contains(boothLabel)) {
        return false;
      }
    }
    return true;
  }

  // Check if selecting a new booth violates adjacent rule with existing approved or pending applications by other exhibitors
  Future<bool> canSelectBooth(
      String eventId,
      Booth newBooth,
      List<Booth> currentlySelectedBooths, // booths in current cart
      bool preventAdjacent,
      ExhibitionEvent event,
      ) async {
    if (!preventAdjacent) return true;
    // Get all booths that are already taken (approved applications) or pending by others
    final applications = await _firestore
        .collection('booth_applications')
        .where('eventId', isEqualTo: eventId)
        .where('status', whereIn: ['approved', 'pending'])
        .get();

    Set<String> takenBoothLabels = {};
    for (var doc in applications.docs) {
      final app = BoothApplication.fromMap(doc.id, doc.data());
      takenBoothLabels.addAll(app.selectedBoothIds);
    }
    // Remove booths that the current user is selecting (they can select adjacent to themselves)
    // But requirement says "prevent selection of adjacent booths by competitors" – different companies.
    // So we allow same company to select adjacent? Usually not, but we'll allow same exhibitor to select adjacent.
    // However, to simplify, we treat any booth not in current user's cart as "taken by others".
    // We'll pass the current exhibitor UID later.
    // For now, skip checking against own cart.

    // Check adjacent to any taken booth
    for (var takenLabel in takenBoothLabels) {
      final takenBooth = event.booths.firstWhere(
            (b) => b.label == takenLabel,
        orElse: () => throw Exception('Booth not found'),
      );
      if (areAdjacent(newBooth, takenBooth)) {
        return false;
      }
    }
    return true;
  }

  bool areAdjacent(Booth a, Booth b) {
    // Adjacent if row same and col diff 1, or col same and row diff 1
    return (a.row == b.row && (a.col - b.col).abs() == 1) ||
        (a.col == b.col && (a.row - b.row).abs() == 1);
  }
}