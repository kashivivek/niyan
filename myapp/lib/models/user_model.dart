import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

enum AppRole { superAdmin, societyAdmin, treasurer, guard, resident, tenant, owner }

class UserModel {
  final String uid;
  final String? email;
  final String? name;
  final String? photoUrl;
  final String? phone;
  final String plan;
  final String currency;
  final bool notificationsEnabled;
  final String notificationTime;
  final String notificationTimezone;
  final String notificationFrequency;
  final List<String> societyIds;
  final String? activeSocietyId;
  final AppRole currentRole;
  final String? activeMode; // 'standalone' | 'society' — stored in Firestore for cross-device persistence
  final bool isDarkMode;
  final String language;
  final String? region; // ISO country code; drives date order and default rent frequency
  final String? upiId; // Landlord's UPI ID for free pay links (India)
  final bool tourCompleted; // false only for accounts created with the app guide pending

  UserModel({
    required this.uid,
    this.email,
    this.name,
    this.photoUrl,
    this.phone,
    this.plan = 'free',
    this.currency = 'USD',
    this.notificationsEnabled = false,
    this.notificationTime = '09:00',
    this.notificationTimezone = 'UTC',
    this.notificationFrequency = 'Daily',
    this.societyIds = const [],
    this.activeSocietyId,
    this.currentRole = AppRole.resident,
    this.activeMode,
    this.isDarkMode = false,
    this.language = 'en',
    this.region,
    this.upiId,
    this.tourCompleted = true,
  });

  factory UserModel.fromFirebaseAuthUser(User user) {
    return UserModel(
      uid: user.uid,
      email: user.email,
      name: user.displayName,
      photoUrl: user.photoURL,
      phone: user.phoneNumber,
    );
  }

  factory UserModel.fromFirestore(DocumentSnapshot doc) {
    Map<String, dynamic> data = doc.data() as Map<String, dynamic>;
    return UserModel(
      uid: doc.id,
      email: data['email'],
      name: data['name'],
      photoUrl: data['photoUrl'],
      phone: data['phone'],
      plan: data['plan'] ?? 'free',
      currency: data['currency'] ?? 'USD',
      notificationsEnabled: data['notificationsEnabled'] ?? false,
      notificationTime: data['notificationTime'] ?? '09:00',
      notificationTimezone: data['notificationTimezone'] ?? 'UTC',
      notificationFrequency: data['notificationFrequency'] ?? 'Daily',
      societyIds: List<String>.from(data['societyIds'] ?? []),
      activeSocietyId: data['activeSocietyId'],
      currentRole: AppRole.values.firstWhere(
        (e) => e.toString() == data['currentRole'],
        orElse: () => AppRole.resident,
      ),
      activeMode: data['activeMode'],
      isDarkMode: data['isDarkMode'] ?? false,
      language: data['language'] ?? 'en',
      region: data['region'] as String?,
      upiId: data['upiId'] as String?,
      tourCompleted: data['tourCompleted'] as bool? ?? true,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'email': email,
      'name': name,
      'photoUrl': photoUrl,
      'phone': phone,
      'plan': plan,
      'currency': currency,
      'notificationsEnabled': notificationsEnabled,
      'notificationTime': notificationTime,
      'notificationTimezone': notificationTimezone,
      'notificationFrequency': notificationFrequency,
      'societyIds': societyIds,
      'activeSocietyId': activeSocietyId,
      'currentRole': currentRole.toString(),
      'activeMode': activeMode,
      'isDarkMode': isDarkMode,
      'language': language,
      'region': region,
      'upiId': upiId,
      'tourCompleted': tourCompleted,
    };
  }

  UserModel copyWith({
    String? name,
    String? email,
    String? photoUrl,
    String? phone,
    String? plan,
    String? currency,
    bool? notificationsEnabled,
    String? notificationTime,
    String? notificationTimezone,
    String? notificationFrequency,
    List<String>? societyIds,
    String? activeSocietyId,
    AppRole? currentRole,
    String? activeMode,
    bool? isDarkMode,
    String? language,
    String? region,
    String? upiId,
    bool? tourCompleted,
  }) {
    return UserModel(
      uid: uid,
      photoUrl: photoUrl ?? this.photoUrl,
      name: name ?? this.name,
      email: email ?? this.email,
      phone: phone ?? this.phone,
      plan: plan ?? this.plan,
      currency: currency ?? this.currency,
      notificationsEnabled: notificationsEnabled ?? this.notificationsEnabled,
      notificationTime: notificationTime ?? this.notificationTime,
      notificationTimezone: notificationTimezone ?? this.notificationTimezone,
      notificationFrequency: notificationFrequency ?? this.notificationFrequency,
      societyIds: societyIds ?? this.societyIds,
      activeSocietyId: activeSocietyId ?? this.activeSocietyId,
      currentRole: currentRole ?? this.currentRole,
      activeMode: activeMode ?? this.activeMode,
      isDarkMode: isDarkMode ?? this.isDarkMode,
      language: language ?? this.language,
      region: region ?? this.region,
      upiId: upiId ?? this.upiId,
      tourCompleted: tourCompleted ?? this.tourCompleted,
    );
  }
}
