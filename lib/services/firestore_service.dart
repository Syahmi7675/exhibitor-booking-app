import 'package:cloud_firestore/cloud_firestore.dart';
import '../models/event.dart';

class FirestoreService {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  // Get events for a specific organizer
  Stream<List<ExhibitionEvent>> getEventsByOrganizer(String organizerUid) {
    return _firestore
        .collection('events')
        .where('organizerUid', isEqualTo: organizerUid)
        .orderBy('startDate')
        .snapshots()
        .map((snapshot) => snapshot.docs
        .map((doc) => ExhibitionEvent.fromFirestore(doc))
        .toList());
  }

  Stream<List<ExhibitionEvent>> getPublishedEvents() {
    return _firestore
        .collection('events')
        .where('isPublished', isEqualTo: true)
        .orderBy('startDate')
        .snapshots()
        .map((snapshot) => snapshot.docs
        .map((doc) => ExhibitionEvent.fromFirestore(doc))
        .toList());
  }

// Create or update event
  Future<void> saveEvent(ExhibitionEvent event) async {
    final data = event.toMap();
    if (event.id.isEmpty) {
      await _firestore.collection('events').add(data);
    } else {
      await _firestore.collection('events').doc(event.id).update(data);
    }
  }

// Delete event
  Future<void> deleteEvent(String eventId) async {
    await _firestore.collection('events').doc(eventId).delete();
  }

  Future<ExhibitionEvent> getEventById(String eventId) async {
    final doc = await _firestore.collection('events').doc(eventId).get();
    return ExhibitionEvent.fromFirestore(doc);
  }

  Stream<List<ExhibitionEvent>> getAllEvents() {
    return _firestore.collection('events').orderBy('startDate').snapshots().map(
          (snapshot) => snapshot.docs.map((doc) => ExhibitionEvent.fromFirestore(doc)).toList(),
    );
  }
}