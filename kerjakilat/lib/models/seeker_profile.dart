/// Satu pengalaman kerja, contoh:
/// "Asisten rumah tangga" · "Keluarga Pak Hasan" · "2024–sekarang".
class WorkExperience {
  final String title;
  final String place;
  final String period;

  const WorkExperience({
    required this.title,
    required this.place,
    required this.period,
  });

  factory WorkExperience.fromMap(Map<String, dynamic> map) {
    return WorkExperience(
      title: (map['title'] ?? '') as String,
      place: (map['place'] ?? '') as String,
      period: (map['period'] ?? '') as String,
    );
  }

  Map<String, dynamic> toMap() => {
        'title': title,
        'place': place,
        'period': period,
      };
}

/// Data profil Pencari Kerja (dokumen "users/{uid}" di Firestore).
///
/// Selain data akun (nama, nomor HP, email), dokumen yang sama
/// menyimpan data tambahan untuk halaman Profil:
/// headline, kota, daftar keahlian, dan pengalaman kerja.
class SeekerProfile {
  final String uid;
  final String fullName;
  final String phone;
  final String email;
  final String headline; // contoh: "Pekerja serabutan"
  final String city; // contoh: "Gowa"
  final List<String> skills;
  final List<WorkExperience> experiences;

  const SeekerProfile({
    required this.uid,
    required this.fullName,
    required this.phone,
    required this.email,
    this.headline = '',
    this.city = '',
    this.skills = const [],
    this.experiences = const [],
  });

  factory SeekerProfile.fromMap(String uid, Map<String, dynamic> map) {
    final rawSkills = map['skills'];
    final rawExperiences = map['experiences'];

    return SeekerProfile(
      uid: uid,
      fullName: (map['fullName'] ?? '') as String,
      phone: (map['phone'] ?? '') as String,
      email: (map['email'] ?? '') as String,
      headline: (map['headline'] ?? '') as String,
      city: (map['city'] ?? '') as String,
      skills: rawSkills is List ? rawSkills.whereType<String>().toList() : [],
      experiences: rawExperiences is List
          ? rawExperiences
              .whereType<Map>()
              .map((e) => WorkExperience.fromMap(Map<String, dynamic>.from(e)))
              .toList()
          : [],
    );
  }

  /// Baris kecil di bawah nama, contoh: "Pekerja serabutan · Gowa".
  String get subtitle {
    final parts = [headline, city].where((p) => p.trim().isNotEmpty);
    return parts.isEmpty ? 'Pencari kerja' : parts.join(' · ');
  }
}
