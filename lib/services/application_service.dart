import 'package:cloud_firestore/cloud_firestore.dart';
import '../models/booth_application.dart';

class ApplicationService {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  Stream<List<BoothApplication>> getApplicationsForUser(String uid) {
    return _firestore
        .collection('booth_applications')
        .where('exhibitorUid', isEqualTo: uid)
        .orderBy('submittedAt', descending: true)
        .snapshots()
        .map((snapshot) {
      return snapshot.docs
          .map((doc) => BoothApplication.fromMap(doc.id, doc.data()))
          .toList();
    });
  }

  Future<void> submitApplication(BoothApplication application) async {
    await _firestore.collection('booth_applications').add(application.toMap());
  }

  // Update application status with optional reason
  Future<void> updateApplicationStatus(String applicationId, ApplicationStatus newStatus, {String? reason}) async {
    final updates = {
      'status': newStatus.name,
      'reviewedAt': FieldValue.serverTimestamp(),
    };
    if (reason != null && (newStatus == ApplicationStatus.rejected || newStatus == ApplicationStatus.cancelled)) {
      updates['rejectionReason'] = reason;
    }
    await _firestore.collection('booth_applications').doc(applicationId).update(updates);
  }

// Get applications for an event (for organizer)
  Stream<List<BoothApplication>> getApplicationsForEvent(String eventId) {
    return _firestore
        .collection('booth_applications')
        .where('eventId', isEqualTo: eventId)
        .orderBy('submittedAt', descending: true)
        .snapshots()
        .map((snapshot) => snapshot.docs
        .map((doc) => BoothApplication.fromMap(doc.id, doc.data()))
        .toList());
  }

  Future<void> deleteApplication(String applicationId) async {
    await _firestore.collection('booth_applications').doc(applicationId).delete();
  }

  Future<BoothApplication?> getApplication(String id) async {
    final doc = await _firestore.collection('booth_applications').doc(id).get();
    if (doc.exists) {
      return BoothApplication.fromMap(doc.id, doc.data()!);
    }
    return null;
  }

  Future<void> updateApplication(BoothApplication application) async {
    await _firestore
        .collection('booth_applications')
        .doc(application.id)
        .update(application.toMap());
  }

  Stream<List<BoothApplication>> getAllApplications() {
    return _firestore.collection('booth_applications').orderBy('submittedAt', descending: true).snapshots().map(
          (snapshot) => snapshot.docs.map((doc) => BoothApplication.fromMap(doc.id, doc.data())).toList(),
    );
  }
}